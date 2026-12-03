# VaultSync Client

High-performance, hardware-encrypted emulator save synchronization for Android.

## Core Technology
- **Hybrid Architecture:** Flutter UI with a Native Kotlin Turbo-Streamer.
- **Hardware Encryption:** Native AES-256-CBC (Convergent) using the device's hardware engine.
- **Zero-RAM Engine:** Sequential 1MB fragment streaming ensures zero OOM crashes even for multi-gigabyte saves.
- **SAF Automation:** Automatic Storage Access Framework permission engine for restricted `Android/data` folders.

## Features
- **Cloudflare Stealth:** Bypasses 5MB proxy limits via mandatory 1MB fragmentation.
- **Bit-Perfect Integrity:** Guaranteed data alignment via native `manualSkip` logic.
- **Zero-Knowledge:** Encryption keys are derived locally and never sent to the server.
- **Auto-Scan:** Intelligent library-first scanning for RetroArch, AetherSX2, Dolphin, and more.

## Setup
1. Install Flutter SDK.
2. Run `flutter pub get`.
3. Build the native components: `flutter build apk --debug`.

## Configuration
On first launch the app asks for your VaultSync server URL; you can change it later in Settings.

- The server's `docker-compose.yaml` publishes it on port **5436**, so on your
  network the address is `http://<server-ip>:5436`. Behind a reverse proxy or
  Cloudflare Tunnel, use the proxy's HTTPS address instead.
- Plain `http://` is accepted only for a server on your local network: a
  private, loopback, link-local or Tailscale (100.64.0.0/10) IP, a name with
  no dot (`http://apollo:5436`), or a name under `.local`, `.lan`, `.home`,
  `.home.arpa` or `.internal`. Any other address must use `https://`. If you
  type an address without a scheme, the app assumes `http://` for a local one
  and `https://` otherwise. This applies to every platform, Android release
  builds included.
