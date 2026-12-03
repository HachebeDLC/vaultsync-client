import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vaultsync_client/core/crypto/key_wrap.dart';
import 'package:vaultsync_client/core/services/api_client.dart';
import 'package:vaultsync_client/features/auth/data/auth_repository.dart';
import 'package:vaultsync_client/features/auth/domain/auth_provider.dart';
import 'package:vaultsync_client/features/auth/presentation/add_device_screen.dart';
import 'package:vaultsync_client/features/auth/presentation/forgot_password_screen.dart';
import 'package:vaultsync_client/features/auth/presentation/recovery_code_screen.dart';
import 'package:vaultsync_client/l10n/generated/app_localizations.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class _FakeRecoveryCode extends Fake implements RecoveryCode {}

void main() {
  late MockAuthRepository repo;

  setUpAll(() => registerFallbackValue(_FakeRecoveryCode()));
  setUp(() => repo = MockAuthRepository());

  Widget app(Widget home) => ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: home,
        ),
      );

  group('ForgotPasswordScreen', () {
    testWidgets('asks for a code, then for the code and the new password', (tester) async {
      when(() => repo.requestPasswordReset(any())).thenAnswer((_) async {});
      await tester.pumpWidget(app(const ForgotPasswordScreen()));

      await tester.enterText(find.byType(TextField), 'u@x.com');
      await tester.tap(find.text('SEND CODE'));
      await tester.pumpAndSettle();

      verify(() => repo.requestPasswordReset('u@x.com')).called(1);
      expect(find.textContaining('u@x.com has an account'), findsOneWidget);
      expect(find.byType(TextField), findsNWidgets(4));
    });

    testWidgets('says so when the server cannot send e-mail', (tester) async {
      when(() => repo.requestPasswordReset(any())).thenThrow(ApiException(503, 'no smtp'));
      await tester.pumpWidget(app(const ForgotPasswordScreen()));
      await tester.enterText(find.byType(TextField), 'u@x.com');
      await tester.tap(find.text('SEND CODE'));
      await tester.pumpAndSettle();
      expect(find.textContaining("can't send e-mail"), findsOneWidget);
    });

    testWidgets('refuses passwords that do not match', (tester) async {
      when(() => repo.requestPasswordReset(any())).thenAnswer((_) async {});
      await tester.pumpWidget(app(const ForgotPasswordScreen()));
      await tester.enterText(find.byType(TextField), 'u@x.com');
      await tester.tap(find.text('SEND CODE'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(1), 'ABCD2345');
      await tester.enterText(fields.at(2), 'one');
      await tester.enterText(fields.at(3), 'two');
      await tester.tap(find.text('SET NEW PASSWORD'));
      await tester.pumpAndSettle();

      expect(find.text("The passwords don't match"), findsOneWidget);
      verifyNever(() => repo.resetPassword(any(), any(), any()));
    });
  });

  group('RecoveryCodeScreen', () {
    testWidgets('stores a new code before showing it, once', (tester) async {
      when(() => repo.keyInfo()).thenAnswer((_) async => {'has_recovery_code': false});
      when(() => repo.setRecoveryCode(any())).thenAnswer((_) async {});
      await tester.pumpWidget(app(const RecoveryCodeScreen()));
      await tester.pumpAndSettle();
      expect(find.text('No recovery code is set up.'), findsOneWidget);

      await tester.tap(find.text('CREATE RECOVERY CODE'));
      await tester.pumpAndSettle();

      final stored = verify(() => repo.setRecoveryCode(captureAny())).captured.single as RecoveryCode;
      final shown = tester.widget<SelectableText>(find.byKey(const Key('recoveryCode'))).data;
      expect(shown, stored.display);

      // Done only once the user says it is saved.
      expect(tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'DONE')).onPressed, isNull);
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      expect(tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'DONE')).onPressed, isNotNull);
    });

    testWidgets('offers to replace or remove an existing code', (tester) async {
      when(() => repo.keyInfo()).thenAnswer((_) async => {'has_recovery_code': true});
      when(() => repo.removeRecoveryCode()).thenAnswer((_) async {});
      await tester.pumpWidget(app(const RecoveryCodeScreen()));
      await tester.pumpAndSettle();
      expect(find.text('CREATE A NEW CODE'), findsOneWidget);
      await tester.tap(find.text('Remove recovery code'));
      await tester.pumpAndSettle();
      verify(() => repo.removeRecoveryCode()).called(1);
      expect(find.text('No recovery code is set up.'), findsOneWidget);
    });
  });

  group('AddDeviceScreen', () {
    testWidgets('says when no device is waiting', (tester) async {
      when(() => repo.pendingKeyTransfer()).thenAnswer((_) async => null);
      await tester.pumpWidget(app(const AddDeviceScreen()));
      await tester.pumpAndSettle();
      expect(find.textContaining('No device is waiting'), findsOneWidget);
    });

    testWidgets('sends the key with the typed code', (tester) async {
      final pending = {'id': 't1', 'public_key': 'P', 'device_name': 'Steam Deck'};
      when(() => repo.pendingKeyTransfer()).thenAnswer((_) async => pending);
      when(() => repo.answerKeyTransfer(any(), any())).thenAnswer((_) async {});
      await tester.pumpWidget(app(const AddDeviceScreen()));
      await tester.pumpAndSettle();
      expect(find.textContaining('Steam Deck is waiting'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'abcd-efgh-ijkl-mnop');
      await tester.tap(find.text('SEND KEY'));
      await tester.pumpAndSettle();
      verify(() => repo.answerKeyTransfer(pending, 'abcd-efgh-ijkl-mnop')).called(1);
    });

    testWidgets('a malformed code is reported on the field', (tester) async {
      when(() => repo.pendingKeyTransfer()).thenAnswer((_) async => {'id': 't1', 'public_key': 'P'});
      when(() => repo.answerKeyTransfer(any(), any())).thenThrow(const FormatException('Bad code'));
      await tester.pumpWidget(app(const AddDeviceScreen()));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'abc');
      await tester.tap(find.text('SEND KEY'));
      await tester.pumpAndSettle();
      expect(find.textContaining("isn't complete"), findsOneWidget);
    });
  });
}
