<p align="center">
  <img src="docs/assets/icon.png" width="128" height="128" alt="Wirelight icon">
</p>

<h1 align="center">Wirelight</h1>

<p align="center">
  A friendly menu bar client for WireGuard® tunnels on macOS.<br>
  Works with a free Apple developer account. No Network Extension needed.
</p>

<p align="center">
  <a href="https://github.com/boatngin/wirelight/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/boatngin/wirelight?sort=semver"></a>
  <a href="https://github.com/boatngin/wirelight/actions/workflows/ci.yml"><img alt="CI" src="https://github.com/boatngin/wirelight/actions/workflows/ci.yml/badge.svg"></a>
  <a href="LICENSE"><img alt="MIT License" src="https://img.shields.io/badge/license-MIT-blue"></a>
  <img alt="macOS 13+" src="https://img.shields.io/badge/macOS-13%2B-black">
</p>

<p align="center">
  <a href="https://github.com/boatngin/wirelight/releases/latest/download/Wirelight.pkg"><b>Download for macOS</b></a> ·
  <a href="https://boatngin.github.io/wirelight/">Website</a> ·
  <a href="https://github.com/boatngin/wirelight/discussions">Discussions</a> ·
  <a href="README.th.md">ภาษาไทย</a>
</p>

---

<p align="center">
  <img src="docs/assets/screenshots/menu.png" width="300" alt="Wirelight menu bar dashboard showing a connected tunnel with live download and upload speed, handshake, uptime and a traffic chart">
  &nbsp;&nbsp;
  <img src="docs/assets/screenshots/dashboard.png" width="520" alt="Wirelight dashboard Overview with two of three tunnels connected, a link quality warning, a switch for each tunnel and a traffic chart">
</p>

## Features

- **Menu bar dashboard**: connect with one switch and watch live download and upload, handshake age, uptime and a 60-second traffic chart.
- **Dashboard window**: the Overview shows what's connected, the network you're on, a switch for every tunnel and traffic for the last minute or hour. Each tunnel has its own page with live stats and settings.
- **QR code import**: drop, choose or paste a QR code image (like the ones the WireGuard mobile apps show) to import a tunnel, decoded on your Mac.
- **Copy your public key**: the tunnel's own public key is one click away when you need to send it to a peer.
- **Split DNS**: send only some domains (like `lan` or `corp.example`) to the tunnel's DNS.
- **Learned routes**: a command you choose runs after connecting (an inventory script, a cloud CLI); the IPs and CIDRs it prints are routed through the tunnel, with the last good list as a fallback.
- **Split tunnel exclusions**: keep chosen CIDRs off the tunnel, even when routing all traffic.
- **Route all traffic**: full-tunnel mode in one click.
- **Link quality** (optional, off by default): latency, packet loss and a Good / Fair / Poor grade per tunnel with a chart, plus a speed test against an HTTPS file you choose.
- **Problems first**: the Overview lists every live problem with its fix, and points out configs worth a check. The log can be searched, filtered, copied and cleared.
- **Your look**: monochrome or status-colored menu bar icon, and an optional status pill beside the notch.
- **AmneziaWG**: configs with AmneziaWG obfuscation keys run on the bundled AmneziaWG engine; pick Automatic, WireGuard or AmneziaWG per tunnel.
- **Shared tunnels**: an administrator can share a tunnel with every user on the Mac. The helper keeps it root-only; others connect or disconnect as allowed and never see its keys.
- **Multi-hop**: chain two tunnels so one carries the other's encrypted traffic; the exit server sees the hop's address, not yours. Chains switch on and off as one.
- **Toolbox**: turn Tailscale or NetBird on or off and pick a Tailscale exit node, keep SSH port forwards (local, remote, SOCKS5) up with automatic reconnects, and wake machines with Wake-on-LAN.
- **Places**: for a Wi-Fi name or Ethernet subnet, switch DNS (Cloudflare, Quad9, Google or your own, with a latency test and automatic fallback), set a manual or PAC proxy, turn tunnels on or off and run a Shortcut. Your own settings come back when you leave, quit, or after a crash. Flush the DNS cache with one button.
- **Network Doctor**: finds other VPNs, routes that steal a tunnel's traffic, AllowedIPs that overlap your LAN or each other, and DNS another app is overriding.
- **Network rules**: per tunnel, connect or disconnect on Wi-Fi by name, any Wi-Fi, Ethernet by subnet or any Ethernet, with an "everywhere else" action. First match wins, and the page shows which rule applies right now.
- **Shortcuts and Siri**: Connect Tunnel, Disconnect Tunnel, Disconnect All, Connect Favorites and Get Connected Tunnels actions (also usable from Raycast through Shortcuts).
- **Several tunnels at once**: run home, office and lab side by side, each with its own switch and live speed.
- **Stays connected**: re-resolves endpoints after sleep, network and local IP changes, and every 2 minutes while the handshake is stale (for DDNS servers). Reconnects a tunnel that drops on its own.
- **Heads-up when something's wrong**: "No answer from server" within 25 seconds, failed connects with a Retry button, and an IPv6 leak warning with a one-click **Block IPv6** fix.
- **Safe by design**: keys stay in your Keychain, and the root helper rejects scripting hooks and runs only allow-listed tools. See [SECURITY.md](SECURITY.md).

## Install

### 1. Install Wirelight

The package includes `wg` and `wireguard-go`, built from pinned upstream sources. Nothing else to install.

With [Homebrew](https://brew.sh):

```bash
brew tap boatngin/tap
brew install --cask wirelight
```

Or manually:

1. Download **[Wirelight.pkg](https://github.com/boatngin/wirelight/releases/latest/download/Wirelight.pkg)** from the [latest release](https://github.com/boatngin/wirelight/releases/latest).
2. Open it and follow the installer. It installs:
   - `Wirelight.app` in `/Applications`
   - the helper daemon `/Library/PrivilegedHelperTools/wgbar-helper` (LaunchDaemon `io.github.boatngin.wirelight.helper`)
   - the CLI `/usr/local/bin/wgbarctl`

> [!NOTE]
> Builds aren't notarized yet. If macOS blocks the installer, right-click it and choose **Open**, or click **Open Anyway** in **System Settings › Privacy & Security**.
> You can verify the download first: `shasum -a 256 -c Wirelight-<version>.pkg.sha256`

### 2. Add a tunnel

1. Open **Wirelight**. The ping icon appears in the menu bar.
2. Choose **Import** and drop in a `.conf` file, for example one exported from OPNsense, pfSense or your VPS.
3. Flip the switch.

When macOS asks for Keychain access, choose **Always Allow** so it won't ask again.

### Check your setup

```bash
wgbarctl doctor
```

### Uninstall

Disconnect all tunnels, then run:

```bash
sudo /usr/local/share/wirelight/uninstall.sh
```

Your configs stay in the login Keychain (service `io.github.boatngin.wirelight`). Delete them in Keychain Access if you want.

## Using it

| Menu bar icon | Meaning |
|---|---|
| Hollow centre with a faint dashed ring | Disconnected |
| Rings pulsing outward | Connecting or disconnecting |
| Solid centre with two steady rings | Connected |
| Hollow centre with steady rings | Connected, but no handshake for over 3 minutes |

- Several tunnels can be up at once, each with its own switch. Only one can route all traffic: turning on a second route-all tunnel disconnects the first.
- **Favorites on** connects every favorite; **All off** disconnects everything.
- Quitting the app leaves the tunnel up on purpose. Reopen the app and it picks up the current state.
- Scripting hooks (`PreUp`, `PostUp`, `PreDown`, `PostDown`) aren't supported. Configs that use them are rejected.

### Command line

```bash
wgbarctl ping
```
```bash
wgbarctl status
```
```bash
wgbarctl list
```
```bash
wgbarctl up <name> <file.conf>
```
```bash
wgbarctl down <name>
```
```bash
wgbarctl refresh
```
```bash
wgbarctl doctor
```
```bash
wgbarctl lint <file.conf>
```
```bash
wgbarctl help
```
```bash
wgbarctl --version
```

## Troubleshooting

| Problem | Fix |
|---|---|
| "Helper not running" banner | Reinstall the package, or run `sudo launchctl kickstart -k system/io.github.boatngin.wirelight.helper` |
| No handshake | Check the endpoint, port forwarding and firewall on the server. Test the same file with `sudo wg-quick up file.conf` to rule out the app. |
| DNS not restored | The helper saves your original DNS in `/Library/Application Support/WGBar/state/` and restores it on its next start |
| Conflicts with `wg-quick` | Run `wg-quick down` before using Wirelight |

Watch the helper log live:

```bash
log stream --predicate 'subsystem == "io.github.boatngin.wirelight"'
```

## How it works

```
Wirelight.app (SwiftUI menu bar)  ──JSON over Unix socket──▶  wgbar-helper (root LaunchDaemon)
                                     /var/run/wgbar.sock         ├─ wireguard-go   creates utun
                                                                 ├─ wg setconf     keys and peers
                                                                 ├─ ifconfig/route addresses and routes
                                                                 ├─ networksetup   DNS (restored on disconnect)
                                                                 └─ /etc/resolver  split DNS
```

Wirelight uses a small root helper instead of a Network Extension, so it runs without a paid Apple Developer Program membership.

## Roadmap

Planned work lives in [issues](https://github.com/boatngin/wirelight/issues). Highlights:

- [x] [Kill switch](https://github.com/boatngin/wirelight/issues/4)
- [x] [On-demand rules by Wi-Fi network](https://github.com/boatngin/wirelight/issues/5)
- [x] [Homebrew cask](https://github.com/boatngin/wirelight/issues/10)
- [x] [Global hotkey](https://github.com/boatngin/wirelight/issues/8)
- [ ] [Notarized releases](https://github.com/boatngin/wirelight/issues/11)
- [x] [Import from a QR code](https://github.com/boatngin/wirelight/issues/21)
- [ ] [Thai localization](https://github.com/boatngin/wirelight/issues/23)

Want to help? Browse [`help wanted`](https://github.com/boatngin/wirelight/labels/help%20wanted) for bigger features or [`good first issue`](https://github.com/boatngin/wirelight/labels/good%20first%20issue) for a gentle start.

Vote for what gets built next: add a 👍 to the [most-wanted features](https://github.com/boatngin/wirelight/issues?q=is%3Aissue+is%3Aopen+label%3Aenhancement+sort%3Areactions-%2B1-desc). We work on the top ones first.

Got an idea? Share it in [Discussions › Ideas](https://github.com/boatngin/wirelight/discussions/categories/ideas) or answer a [poll](https://github.com/boatngin/wirelight/discussions/categories/polls).

## Development

### Requirements

- macOS 13 or later, Xcode 15 or later
- `brew install wireguard-tools wireguard-go xcodegen`

### Layout

| Path | What |
|---|---|
| `Sources/WGCore` | Config parser, validation, IPC models, socket client (shared) |
| `Sources/wgbar-helper` | Root helper daemon |
| `Sources/wgbarctl` | CLI |
| `Tests/WGCoreTests` | Unit tests |
| `App/` | SwiftUI app (XcodeGen `project.yml`) |
| `installer/`, `scripts/` | Package installer, helper install scripts, icon generator |

### Build and test

```bash
swift build && swift test
```

Run the app:

```bash
cd App && xcodegen generate && open Wirelight.xcodeproj
```

The app is signed ad-hoc by default. To sign with your own Apple Development identity, so Keychain "Always Allow" survives rebuilds:

```bash
cp App/Config/Local.xcconfig.example App/Config/Local.xcconfig
```

Then set `DEVELOPMENT_TEAM` in `App/Config/Local.xcconfig`. That file is git-ignored.

Install the helper from source (it asks for your password):

```bash
./scripts/install-helper.sh
```

Build the installer package:

```bash
./scripts/build-pkg.sh 0.1.0
```

Regenerate the app icon:

```bash
swift scripts/make-icons.swift .
```

### Contributing

Read [CONTRIBUTING.md](CONTRIBUTING.md). Issues labelled [good first issue](https://github.com/boatngin/wirelight/labels/good%20first%20issue) are a great place to start.

## Support the project

If Wirelight is useful to you:

- ⭐ Star the repo so more people can find it
- 🗣️ Tell a friend, or share it on your favourite Mac or homelab community
- 🐛 Report bugs and 💡 suggest features
- 🛠️ Pick up a [good first issue](https://github.com/boatngin/wirelight/labels/good%20first%20issue)

### Contributors

Thanks to everyone who has helped build Wirelight 💙

<a href="https://github.com/boatngin/wirelight/graphs/contributors"><img src="https://contrib.rocks/image?repo=boatngin/wirelight" alt="Contributors"></a>

<a href="https://star-history.com/#boatngin/wirelight&Date"><img src="https://api.star-history.com/svg?repos=boatngin/wirelight&type=Date" alt="Star history" width="480"></a>

## License

[MIT](LICENSE). See [NOTICE.md](NOTICE.md) for trademarks and third-party software.

"WireGuard" is a registered trademark of Jason A. Donenfeld. Wirelight is not affiliated with or endorsed by the WireGuard project.
