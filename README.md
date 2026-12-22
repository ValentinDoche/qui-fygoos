<div align="center">

<img src="package/ICON_256.PNG" width="96" alt="qui icon">

# qui for FygoOS

[qui](https://getqui.com) is a fast web interface for qBittorrent. It can manage several qBittorrent installs in one place. This package installs it on FygoOS (fnOS), without Docker.

[![Release](https://img.shields.io/github/v/release/ValentinDoche/qui-fygoos?label=release)](../../releases/latest)
[![Support me on Ko-fi](https://img.shields.io/badge/Ko--fi-Support_me-FF5E5B?logo=kofi&logoColor=white)](https://ko-fi.com/valentindoche/donate)

<img src="docs/screenshots/hero-1.39.0-4.png" width="860" alt="qui running in a FygoOS window">

</div>

## Features

- Opens in a window on the FygoOS desktop, for administrators.
- Closed to your network by default.
- Can be opened to other devices if you want.
- Follows the light or dark theme of FygoOS, when qui's theme mode is on **System**.
- Works on ARM64 and x86-64 NAS, with the same package.
- Keeps its data in a `qui` shared folder, visible in Files.

## Install

You need **FygoOS 1.2.1010 or later** (System Settings → Device Information shows your version).

1. Download `qui.fpk` from the [latest release](../../releases/latest).
2. In FygoOS, open **App Center → Manual install** and pick the file. FygoOS shows a warning because the package is not signed.
3. Open **qui** from the desktop and create your account.

<table>
  <tr>
    <td width="50%"><img src="docs/screenshots/install-1.39.0-4.png" alt="Install form"></td>
    <td width="50%"><img src="docs/screenshots/app-center-1.39.0-4.png" alt="qui in the App Center"></td>
  </tr>
  <tr>
    <td align="center"><sub>Install form</sub></td>
    <td align="center"><sub>qui in the App Center</sub></td>
  </tr>
</table>

## Who can open qui

After the install, only FygoOS administrators can open qui, from the desktop. Nothing is open on your network.

To open it from other devices, turn on **External access** in **App Settings → Settings → Edit**. Then go to `http://<NAS IP>:7476`, for example `http://192.168.1.20:7476`, and sign in to qui.

| | External access off | External access on |
|---|---|---|
| FygoOS desktop | Yes | Yes |
| Other apps on the NAS, at `http://127.0.0.1:7476` | Yes | Yes |
| Other devices on your network | No | Yes |

<table>
  <tr>
    <td width="50%"><img src="docs/screenshots/settings-1.39.0-4.png" alt="External access and port"></td>
    <td width="50%"><img src="docs/screenshots/settings-general-1.39.0-4.png" alt="Address in FygoOS, no port"></td>
  </tr>
  <tr>
    <td align="center"><sub>External access and port</sub></td>
    <td align="center"><sub>Address in FygoOS, no port</sub></td>
  </tr>
</table>

### Other settings

You find these in **App Settings → Settings → Edit** too:

- **Port**: 7476 by default. Change it if another app already uses it.
- **Desktop icon opens**: a FygoOS window, or a new browser tab. The tab only works with External access on.

### Connecting qBittorrent

If you use [qbittorrent-fygoos](https://github.com/ValentinDoche/qbittorrent-fygoos), add it in qui with the address `http://127.0.0.1:8080`. This is the default port. Use yours if you changed it.

### Reverse proxy

To use qui from the internet, put a reverse proxy with HTTPS in front of it:

- Turn on External access and point the proxy to `http://<NAS IP>:7476`.
- Keep the `Host` header (nginx: `proxy_set_header Host $host`).
- Turn off buffering, so that the page updates live (nginx: `proxy_buffering off`).
- You can also turn on qui's secure cookies (`sessionCookieSecure`).

### Security

- Port 7476 uses HTTP, without encryption. On the internet, only use it through a reverse proxy with HTTPS.
- The FygoOS window shares its address with FygoOS, so a security flaw in qui could reach your FygoOS session. The package blocks injected scripts to reduce this risk. Opening qui in a new browser tab avoids it.
- The `qui` shared folder contains your qBittorrent addresses and passwords. Only share it with people you trust.

## Updates

Install the new `.fpk` over the old one: your data stays. qui's own updater is turned off. This repository checks for new qui versions every 8 hours.

## For developers

### Build

You need Go, Python 3, curl and [fnpack](https://developer.fnnas.com/docs/cli/fnpack/).

```bash
FNPACK=/path/to/fnpack ./build.sh
```

The result is `dist/qui.fpk`. The script downloads the official qui version set in `package/manifest`, checks it and adds the gateway.

### How it works

Two programs run on the NAS:

1. **qui**, on port 47476. This port only answers on the NAS itself, even with External access on.
2. **The gateway** ([gateway-fygoos](https://github.com/ValentinDoche/gateway-fygoos)), which receives the visits from the FygoOS window and from the qui port, and passes them to qui.

FygoOS serves the app under `/app/qui`, which is set as qui's base URL. On port 7476, the gateway adds `/app/qui` by itself.

| Path | Content |
|---|---|
| `package/` | What FygoOS installs: app details, start and stop scripts, settings forms, icons. |
| `src/go.mod` | The gateway version. |
| `tests/integration.sh` | Installs and runs the package, then checks it. |
| `tools/` | Scripts used by `build.sh`. |

## Credits

[qui](https://github.com/autobrr/qui) is made by autobrr (GPL-2.0 license), and so is the icon. This package contains the unmodified official release; its source code is at https://github.com/autobrr/qui. This repository only adds what FygoOS needs.
