import 'dart:io';

/// Where the app may talk to a server over plain HTTP.
///
/// VaultSync servers usually run on a home network, often without a TLS
/// certificate, so plain HTTP has to work there. Anywhere else the tokens and
/// the encrypted saves would cross the internet in the clear, so HTTPS is
/// required. Android has no way to say "cleartext only for private ranges" in
/// its network security config, so the manifest allows cleartext and this
/// policy is what limits it.
///
/// A host counts as local when it is
/// - an IP literal in a loopback, private (RFC 1918), link-local, CGNAT
///   (100.64.0.0/10, used by Tailscale) or IPv6 unique-local range; or
/// - a name with no dot (`apollo`, `localhost`) or under a suffix that only
///   resolves on a LAN: `.local`, `.lan`, `.home`, `.home.arpa`, `.internal`.
class ServerUrlPolicy {
  static const _localSuffixes = [
    '.local',
    '.lan',
    '.home',
    '.home.arpa',
    '.internal',
  ];

  static bool isLocalHost(String host) {
    var h = host.toLowerCase().trim();
    if (h.startsWith('[') && h.endsWith(']')) h = h.substring(1, h.length - 1);
    if (h.isEmpty) return false;

    final ip = InternetAddress.tryParse(h.split('%').first);
    if (ip != null) return _isLocalAddress(ip);

    if (!h.contains('.')) return true;
    return _localSuffixes.any(h.endsWith);
  }

  static bool _isLocalAddress(InternetAddress ip) {
    final b = ip.rawAddress;
    if (ip.type == InternetAddressType.IPv4) {
      return b[0] == 127 || // loopback
          b[0] == 10 ||
          (b[0] == 172 && b[1] >= 16 && b[1] <= 31) ||
          (b[0] == 192 && b[1] == 168) ||
          (b[0] == 169 && b[1] == 254) || // link-local
          (b[0] == 100 && b[1] >= 64 && b[1] <= 127); // CGNAT / Tailscale
    }
    // IPv4-mapped IPv6 (::ffff:a.b.c.d)
    final mapped = b.sublist(0, 10).every((x) => x == 0) && b[10] == 0xff && b[11] == 0xff;
    if (mapped) {
      return _isLocalAddress(InternetAddress.fromRawAddress(b.sublist(12)));
    }
    final loopback = b.sublist(0, 15).every((x) => x == 0) && b[15] == 1;
    return loopback ||
        (b[0] & 0xfe) == 0xfc || // fc00::/7 unique local
        (b[0] == 0xfe && (b[1] & 0xc0) == 0x80); // fe80::/10 link-local
  }

  /// Null when [uri] may be used as the server address, else the reason not.
  static String? rejection(Uri uri) {
    if (uri.scheme == 'http' && !isLocalHost(uri.host)) {
      return 'Plain http:// is only allowed for servers on your local network. '
          'Use https:// for ${uri.host}.';
    }
    return null;
  }

  /// The scheme to assume when the user typed an address without one: http
  /// for a local server (which rarely has a certificate), https otherwise.
  static String defaultScheme(String hostAndRest) {
    final host = Uri.tryParse('http://$hostAndRest')?.host ?? '';
    return isLocalHost(host) ? 'http' : 'https';
  }
}
