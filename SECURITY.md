# Security Policy

## Supported Versions

| Version | Supported |
|---|---|
| `1.0.x` | Yes |
| `< 1.0` | No |

---

## Security & Network Architecture Notes

ApexDrive is designed for **local network (LAN / Wi-Fi / USB tethering / ADB reverse)** operation between your Android phone and Windows PC:

- **Transport (`ws://`):** Control frames and telemetry travel over plain WebSocket (`ws://<host>:9731/apex`). If you use ApexDrive outside a trusted home Wi-Fi network (for example via port forwarding or Remote / DDNS), run it inside a trusted VPN tunnel (such as WireGuard or Tailscale) rather than exposing port `9731` directly to the public internet.
- **Optional Session Token (`--token`):** `windows_hub` supports launching with `--token <secret>` so only pairing requests presenting that matching token are accepted.
- **Stale Control Safety Failsafe:** If no valid `controlState` frame arrives within `1.0` second (`STALE_CONTROL_TIMEOUT_S`) or the heartbeat times out after `5.0` seconds (`HEARTBEAT_TIMEOUT_S`), the Windows Hub automatically resets all virtual axes and buttons to neutral.
- **Privacy:** Neither the mobile app nor the Windows Hub includes analytics SDKs, ad trackers, or cloud accounts. Camera access on Android is optional and used solely to scan the hub's QR pairing code.

---

## Reporting a Vulnerability

If you discover a security vulnerability (for example: buffer/parsing crash in the UDP telemetry listener, WebSocket DoS/auth bypass, or unsafe deserialization):

1. **Do not open a public GitHub issue with exploit details.**
2. Contact the maintainer privately via GitHub Security Advisories (**Security -> Report a vulnerability**) on this repository.
3. Include steps to reproduce, affected component (`mobile/` or `windows_hub/`), and potential impact.

Reports are reviewed promptly, and confirmed vulnerabilities will be patched with credit given unless anonymity is requested.
