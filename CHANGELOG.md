# Changelog

## 1.40.0-3

qui 1.40.0 ([upstream release notes](https://github.com/autobrr/qui/releases/tag/v1.40.0)).

### Fixes

- The setting "Desktop icon opens" is removed: FygoOS may not apply a change of it. The desktop icon always opens the FygoOS window. If yours opened a browser tab, use `http://<NAS IP>:<port>` with External access on. ([bacae1a](https://github.com/ValentinDoche/qui-fygoos/commit/bacae1a))
- An update leaves the port and External access settings untouched. ([fa7f9a6](https://github.com/ValentinDoche/qui-fygoos/commit/fa7f9a6))

### Core

- Security update of the shared gateway: gateway-fygoos v1.2.1. ([4a42d6b](https://github.com/ValentinDoche/qui-fygoos/commit/4a42d6b))
- Shared gateway gateway-fygoos v1.3.0: in a browser, the waiting page reloads by itself until qui answers. ([93fafca](https://github.com/ValentinDoche/qui-fygoos/commit/93fafca))

## 1.40.0-2

qui 1.40.0 ([upstream release notes](https://github.com/autobrr/qui/releases/tag/v1.40.0)).

### Core

- Security update of the shared gateway: gateway-fygoos v1.2.1. ([4a42d6b](https://github.com/ValentinDoche/qui-fygoos/commit/4a42d6b))

## 1.40.0-1

qui 1.40.0 ([upstream release notes](https://github.com/autobrr/qui/releases/tag/v1.40.0)).

### Core

- qui updated from 1.39.0 to 1.40.0. ([ac5a15a](https://github.com/ValentinDoche/qui-fygoos/commit/ac5a15a))

## 1.39.0-4

qui 1.39.0 ([upstream release notes](https://github.com/autobrr/qui/releases/tag/v1.39.0)).

### Features

- Other apps on the NAS can use the qui API at `http://127.0.0.1:<port>`, even with External access off. ([c30c6d4](https://github.com/ValentinDoche/qui-fygoos/commit/c30c6d4))
- The desktop icon can open a new browser tab instead of a FygoOS window. ([67d9316](https://github.com/ValentinDoche/qui-fygoos/commit/67d9316))
- Data is stored in a `qui` shared folder, visible in Files. ([95e41a8](https://github.com/ValentinDoche/qui-fygoos/commit/95e41a8))

### Fixes

- Installation on FygoOS 1.2.1010, which refused the package. ([89b5619](https://github.com/ValentinDoche/qui-fygoos/commit/89b5619))
- External access is shown as off in the install form when it is off. ([89b5619](https://github.com/ValentinDoche/qui-fygoos/commit/89b5619))
- Files written by the package can no longer be redirected through symbolic links. ([9489248](https://github.com/ValentinDoche/qui-fygoos/commit/9489248))

### Core

- Shared gateway gateway-fygoos v1.1.3. ([71b23f6](https://github.com/ValentinDoche/qui-fygoos/commit/71b23f6))
- Content-Security-Policy enforced in the FygoOS window. ([71fb017](https://github.com/ValentinDoche/qui-fygoos/commit/71fb017))

### CI/CD

- Automated lint, build, integration tests and publishing from a version tag. ([59affe7](https://github.com/ValentinDoche/qui-fygoos/commit/59affe7))
- Releases are published only after an install, an upgrade and a new install on FygoOS. ([39980df](https://github.com/ValentinDoche/qui-fygoos/commit/39980df))
- gateway-fygoos is pinned and kept up to date automatically. ([39980df](https://github.com/ValentinDoche/qui-fygoos/commit/39980df))
