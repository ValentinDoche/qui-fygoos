<div align="center">

<img src="package/ICON_256.PNG" width="96" alt="qui icon">

# qui for FygoOS

[qui](https://getqui.com), the fast qBittorrent web UI, packaged for the FygoOS (fnOS) App Center.

[![Release](https://img.shields.io/github/v/release/ValentinDoche/qui-fygoos?include_prereleases&label=release)](../../releases/latest)

<img src="docs/screenshots/hero.png" width="860" alt="qui running in a FygoOS window">

</div>

## Features

- **Opens in a FygoOS window** through the system gateway: no port to open, FygoOS login required, then qui's own login.
- **API for other apps on the NAS** at `http://127.0.0.1:<port>`, always on.
- **Optional external access** on the same port, for other devices, remote access or a reverse proxy, and the choice to open the desktop icon in a FygoOS window or a new browser tab. Changes apply within 5 seconds.
- **No Docker**: the official qui binary plus the shared FygoOS gateway. One package for ARM64 and x86-64.
- **Follows the FygoOS theme**: with qui's theme mode on **System**, the window switches between light and dark with FygoOS.
- **Updates through the package**: qui's built-in updater is turned off so the App Center version always matches. New qui releases are detected automatically and shipped as new packages.
- **Admin-only** desktop entry.

## Install

1. Download `qui.fpk` from the [latest release](../../releases/latest), or [build it](#build).
2. In FygoOS, open **App Center → Manual install** and pick the file. The package is unsigned, so FygoOS shows a warning.
3. Open **qui** from the desktop and create your qui account.

<div align="center">
<img src="docs/screenshots/app-center-1.39.0-1.png" width="720" alt="qui installed in the FygoOS App Center">
</div>

## Port and external access

The desktop window uses the FygoOS gateway at `/app/qui/`, so it needs no port. qui also has a port (default 7476), set in **App Settings → Settings → Edit**:

- **External access off**: the port only answers on the NAS itself. Other apps on the NAS can use qui's API at `http://127.0.0.1:<port>`.
- **External access on**: other devices, remote access or a reverse proxy can reach qui on the port. You can then choose whether the desktop icon opens a FygoOS window or a new browser tab.

Changes apply within 5 seconds.

<table>
  <tr>
    <td><img src="docs/screenshots/settings.png" alt="External access settings"></td>
    <td><img src="docs/screenshots/settings-general.png" alt="Gateway access path, admin only"></td>
  </tr>
  <tr>
    <td align="center"><sub>External access and port</sub></td>
    <td align="center"><sub>Gateway path, admin only</sub></td>
  </tr>
</table>

### Security

- The FygoOS window runs on the FygoOS origin: a flaw in qui's web UI could act with your FygoOS session. The gateway enforces a Content-Security-Policy that blocks injected scripts, which reduces but does not remove that risk.
- The new browser tab is plain HTTP. Beyond your LAN, put HTTPS in front with a reverse proxy.
- qui's database (`qui.db`, with your instances and their passwords) is in the `qui` shared folder: anyone who can open that folder in Files can read it.

Behind a reverse proxy, point it to `http://<NAS IP>:<port>`, keep the `Host` header (nginx: `proxy_set_header Host $host`) and don't buffer responses (nginx: `proxy_buffering off`) so live updates work. Over HTTPS, you can also turn on secure cookies in qui (`sessionCookieSecure`).

## Updates

qui has a built-in updater that replaces its own binary. In this package it's turned off (`QUI__CHECK_FOR_UPDATES=false`, `QUI__DISABLE_SELF_UPDATE=true`): the binary lives in the package and is replaced when you install a newer package, so the App Center version stays right. A GitHub workflow checks for new qui releases every 8 hours and opens an issue when one is out.

## Build

Requirements: Go, Python 3, curl and [fnpack](https://developer.fnnas.com/docs/cli/fnpack/).

```bash
FNPACK=/path/to/fnpack ./build.sh
```

The script downloads the qui release matching `version` in `package/manifest`, checks it against the release checksums, compiles the gateway and packs `dist/qui.fpk` (unsigned, for local install).

## How it works

qui can't listen on a Unix socket, which the FygoOS gateway needs. So qui listens on `127.0.0.1:47476` with `baseUrl=/app/qui/`, and the shared gateway ([gateway-fygoos](https://github.com/ValentinDoche/gateway-fygoos)) forwards to it from the gateway socket and, when external access is on, from the chosen port. qui itself is never exposed directly.

| Path | Content |
|---|---|
| `src/go.mod` | Pins the [gateway-fygoos](https://github.com/ValentinDoche/gateway-fygoos) version that `build.sh` compiles. |
| `package/manifest` | App metadata. |
| `package/cmd/` | Lifecycle scripts. `main` starts, stops and checks qui and the proxy; the callbacks save the settings; uninstall can delete qui's data. |
| `package/wizard/` | Install, settings and uninstall forms. |
| `package/app/ui/config` | Desktop entry using the FygoOS gateway (`/app/qui`). |
| `tools/fixperms.py` | Sets file owners and modes in the `.fpk` (needed when building on Windows). |

qui's data (account, instances, database, backups, log) is kept in the `qui` shared folder, visible in Files, and survives updates.

## Credits

[qui](https://github.com/autobrr/qui) by autobrr, GPL-2.0. This package ships the unmodified official release binaries; their source is at https://github.com/autobrr/qui. The icon is qui's. This repository adds the FygoOS packaging.
