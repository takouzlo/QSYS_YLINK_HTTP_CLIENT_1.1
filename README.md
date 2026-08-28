# QSYS Yealink AVHub HTTP Client Plugin

> **Version :** 1.1  
> **Platform :** Q-SYS Designer  
> **Protocol :** HTTPS REST API  
> **Device :** Yealink AVHub (Central Control API)

<div align="center">
  <img width="auto" height="auto" alt="YLink_Http_Client_01" src="https://github.com/user-attachments/assets/a4a6eae0-b53b-45a4-8cc1-89e2749bc3ae" />
</div>

## Overview

A Q-SYS plugin that provides full control of **Yealink AVHub** devices via the
Central Control REST API over HTTPS. Manage cameras, presets, PTZ movements,
and zoom — all from your Q-SYS design.

## Features

- 🔐 **Token-based authentication** (Bearer token via `/centralcontrol/authentication`)
- 📷 **Camera selection** with serial-number mapping
- 🎯 **Preset recall** (up to 4 presets)
- 🔄 **PTZ control** (Up / Down / Left / Right / Home)
- 🔍 **Zoom control** (In / Out / Stop with auto-stop on release)
- ℹ️ **System info retrieval** (model, firmware, MAC, serial)
- 📋 **Camera list discovery**

## Requirements

| Component         | Version / Detail               |
|-------------------|--------------------------------|
| Q-SYS Designer    | 9.x or later                   |
| Yealink AVHub     | Firmware with Central Control API enabled |
| Network           | HTTPS access on port 443       |

## Installation

1. Clone or download this repository.
2. Open Q-SYS Designer.
3. Import `_yearlink_hub_plugin_1.1.qsys` as a **User Control Plugin (UCI)** or
   add the `.qsys.lua` file to your design's **Scripting** component.
4. Wire the controls as shown in the screenshots.
<div align="center">
  <img width="auto" height="auto" alt="YLink_Http_Client_02" src="https://github.com/user-attachments/assets/9c2b30c9-b1ad-4ca1-bc51-124c03500ddd" />
</div>

## Configuration

| Control             | Type   | Description                              |
|---------------------|--------|------------------------------------------|
| `setterTextBox[1]`  | String | AVHub IP address (e.g. `192.168.0.23`)  |
| `setterTextBox[2]`  | String | AVHub password                           |

> ⚠️ **Security Notice:** Credentials are stored in Q-SYS controls. Ensure your
> Q-SYS Core is secured and network-access controlled.

## Controls Reference

### Buttons

| Control Name       | Function                    |
|--------------------|-----------------------------|
| `MuteButton`       | System mute (reserved)      |
| `PresetButton[1-4]`| Recall camera preset 1–4    |
| `CamButton[1-3]`   | Select camera 1–3           |
| `CtrlButton[1]`    | PTZ Up                      |
| `CtrlButton[2]`    | PTZ Right                   |
| `CtrlButton[3]`    | PTZ Down                    |
| `CtrlButton[4]`    | PTZ Left                    |
| `CtrlButton[5]`    | PTZ Home                    |
| `zoomButton[1]`    | Zoom In                     |
| `zoomButton[2]`    | Zoom Out                    |
| `zoomButton[3]`    | Zoom Stop                   |

### Text Displays

| Control Name        | Function                          |
|---------------------|-----------------------------------|
| `InfoTextBox[1]`    | System info (model, fw, mac, sn)  |
| `InfoTextBox[2]`    | Discovered camera serial numbers  |
| `lockTextBox`       | Validation / error messages       |

## API Endpoints Used

| Method | Endpoint                                | Description           |
|--------|-----------------------------------------|-----------------------|
| POST   | `/centralcontrol/authentication`        | Obtain Bearer token   |
| GET    | `/centralcontrol/system/version`        | System information    |
| GET    | `/centralcontrol/camera/list`           | List connected cameras|
| POST   | `/centralcontrol/camera/preset`         | Recall a preset       |
| POST   | `/centralcontrol/camera/zoom`           | Zoom control          |
| POST   | `/centralcontrol/camera/move`           | PTZ movement          |
| POST   | `/centralcontrol/camera/position`       | PTZ home / reset      |

## License

MIT License — see [LICENSE](LICENSE) for details.

## Contributing

Pull requests are welcome. Please follow the existing code style and add
comments for any new functionality.

---

*Maintained by takouzlo / [erabytse]( https://erabytse.github.io).*
