<h1 align="center"><img src="docs/wordmark.svg" alt="Wheel Studio — Sim racing controls for Windows" width="100%"></h1>

<p align="center">
  Turn a DIY Arduino wheel or an XInput gamepad into controls for Windows racing games.<br>
  <strong>Try the simulator with just your keyboard.</strong>
</p>

<p align="center">
  <a href="https://github.com/UnknownXD-EXE/HomeMade-Sim-Racing-Control-App/releases/latest/download/WheelStudioSetup.exe"><img src="docs/install.svg" width="255" alt="Download Windows x64 installer"></a>
  &nbsp;
  <a href="https://github.com/UnknownXD-EXE/HomeMade-Sim-Racing-Control-App/releases/latest/download/WheelStudio.exe"><img src="docs/portable.svg" width="255" alt="Download portable Windows x64 EXE"></a>
</p>

<p align="center">
  <a href="https://github.com/UnknownXD-EXE/HomeMade-Sim-Racing-Control-App/releases/latest">Release notes</a> &nbsp;·&nbsp;
  <a href="https://github.com/UnknownXD-EXE/HomeMade-Sim-Racing-Control-App/releases/latest/download/SHA256SUMS.txt">Checksums</a> &nbsp;·&nbsp;
  <a href="docs/guide.md">Setup guide</a> &nbsp;·&nbsp;
  <a href="https://github.com/UnknownXD-EXE/HomeMade-Sim-Racing-Control-App/releases/latest/download/WheelStudio-Firmware.zip">Arduino firmware</a>
</p>

<p align="center">
  <a href="https://github.com/UnknownXD-EXE/HomeMade-Sim-Racing-Control-App/actions/workflows/windows.yml"><img src="https://github.com/UnknownXD-EXE/HomeMade-Sim-Racing-Control-App/actions/workflows/windows.yml/badge.svg?branch=main" alt="Windows and Arduino checks"></a>
  <a href="https://github.com/UnknownXD-EXE/HomeMade-Sim-Racing-Control-App/releases/latest"><img src="https://img.shields.io/github/v/release/UnknownXD-EXE/HomeMade-Sim-Racing-Control-App?label=release&amp;color=ff703d" alt="Latest version"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-39bf90" alt="MIT license"></a>
</p>

![Simulator driving the live wheel, throttle, brake, clutch, handbrake and switch panel](docs/drive.gif)

<p align="center"><a href="docs/dashboard.png">Static dashboard</a> &nbsp;·&nbsp; <a href="#first-drive">First drive</a> &nbsp;·&nbsp; <a href="#choose-your-rig">Choose your rig</a> &nbsp;·&nbsp; <a href="docs/guide.md#troubleshooting">Troubleshooting</a></p>

## First drive

1. **Download** the [installer](https://github.com/UnknownXD-EXE/HomeMade-Sim-Racing-Control-App/releases/latest/download/WheelStudioSetup.exe) for a Start menu shortcut, or [run the portable EXE](https://github.com/UnknownXD-EXE/HomeMade-Sim-Racing-Control-App/releases/latest/download/WheelStudio.exe) directly. Both are Windows x64 builds. Neither requires Python.
2. **Open Dashboard → Practice.** Use <kbd>A</kbd> <kbd>D</kbd> to steer, <kbd>W</kbd> for throttle, <kbd>S</kbd> for brake, <kbd>C</kbd> for clutch and <kbd>Space</kbd> for the handbrake. Press <kbd>Esc</kbd> to return to neutral.
3. **Create a profile** for your game. Choose a preset, select the game’s executable and save with <kbd>Ctrl</kbd> + <kbd>S</kbd>. Check the inputs in preview before arming.

> [!IMPORTANT]
> Wheel Studio starts in preview. **F7 releases all outputs and pauses.** Use F8 to resume and F9 to center an encoder wheel. Closing the window normally keeps the app in the system tray.

## Choose your rig

| What you have | Where to start |
|---|---|
| A keyboard and a little curiosity | Open **Run demo** or **Practice**. The simulator works without a driver or a game. |
| An Uno or classic Nano with an encoder | Follow the [wiring and pin table](docs/guide.md#wiring-and-firmware), upload the [sketch](firmware/WheelStudio/WheelStudio.ino) and run **Setup guide**. |
| A potentiometer wheel | Use **Classic** for steering on A3 and combined throttle and brake. Record both stops and the center. |
| Two steering switches | Choose **Twin paddles** and tune how fast the steering returns when released. |
| An Xbox-compatible controller | Select **Settings → Use gamepad**, then create the [Gamepad profile](docs/guide.md#xinput) for keyboard output. |

## Tune the controls

| Steering | Switches | Pedals |
|:---|:---|:---|
| [![Steering setup and response curve](docs/steering.png)](docs/steering.png) | [![Switch mapping editor](docs/switches.png)](docs/switches.png) | [![Lever calibration and travel](docs/pedals.png)](docs/pedals.png) |
| **12 modes** with adjustable response, smoothing and 180°–2160° travel. | **19 actions** including layers, sequences, double taps and precision steering. | **7 mappings** with calibration, idle noise tests and combined axes. |

- **Eight presets** cover GT, rally, truck, keyboard, mouse, twin paddles, gamepad and classic wheels. [Compare presets](docs/guide.md#pick-a-starting-profile)
- **Record and replay** up to two minutes of inputs. Revisit a run at ¼× to 2× speed or export a CSV from Diagnostics.
- **See inputs in-game** with the click-through F6 HUD. Set the corner, opacity, accent color and motion preferences in Appearance.

Keyboard and mouse mappings work without a virtual controller. Xbox 360 and vJoy output require [separate drivers](docs/guide.md#drivers). The Windows builds are unsigned. [SHA-256 checksums](https://github.com/UnknownXD-EXE/HomeMade-Sim-Racing-Control-App/releases/latest/download/SHA256SUMS.txt) are available for each release.

<details>
<summary><strong>Build from source</strong></summary>

On Windows, install 64-bit Python 3.12 or 3.13 and run these commands from the repository root.

```powershell
.\setup.cmd
.\launch.cmd
```

Run `.\build.cmd` to test and package the app. The [developer guide](docs/guide.md#build-and-project-layout) covers verification, firmware builds and the optional Inno Setup installer.

</details>

[Full guide](docs/guide.md) · [Report a bug or request a feature](https://github.com/UnknownXD-EXE/HomeMade-Sim-Racing-Control-App/issues/new/choose) · [MIT license](LICENSE)
