# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.1.0] - 2026-07-20

### Added
- Full HTTPS support for Yealink AVHub Central Control API.
- Token-based authentication with Bearer token.
- Camera selection via serial number mapping.
- Preset recall (1–4).
- PTZ control (Up / Down / Left / Right / Home).
- Zoom control (In / Out / Stop) with auto-stop on release.
- System info retrieval (model, firmware, MAC, serial).
- Camera list discovery via `/centralcontrol/camera/list`.
- Input validation for IP address and password.
- Structured code with professional comments and sections.

### Fixed
- Global variable pollution (`url`, `body`, `dchunk`) — now all `local`.
- Missing HTTPS port in URL construction for GET/POST.
- JSON keys with trailing spaces (`"id "`, `"sn "`) causing API rejections.
- `isAuthenticating` flag not reset after successful authentication.
- Faulty Lua condition `("127.0.0.1" or "")` always evaluating to `"127.0.0.1"`.
- `tabler_cams` loop overwriting `infoCam.Choices` at every iteration.

### Changed
- Replaced hardcoded serial number `if/elseif` chain with `CAMERA_SN_MAP` table.
- Added `pcall` around all `JSON.decode` calls to prevent runtime crashes.
- Added guard checks for `selected_sn` before preset/zoom/PTZ commands.
- Improved error logging with prefixed tags (`[AUTH]`, `[HTTP]`, `[CAM]`, etc.).

## [1.0.0] - 2026-06-01

### Added
- Initial release.
- Basic HTTP GET/POST/PATCH wrappers.
- Authentication endpoint integration.
- Camera preset, zoom, and PTZ movement support.