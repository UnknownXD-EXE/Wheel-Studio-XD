<h1 align="center"><img src="docs/wordmark.svg" alt="Wheel Studio — Sim racing controls for Windows" width="100%"></h1>

<p align="center">
  Connect a homemade steering wheel, calibrate your pedals and set up a profile for each game.<br>
  <strong>Test the wheel with your mouse or keyboard before you plug anything in.</strong>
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
  <a href="https://github.com/UnknownXD-EXE/HomeMade-Sim-Racing-Control-App/releases/latest"><img src="https://img.shields.io/github/v/release/UnknownXD-EXE/HomeMade-Sim-Racing-Control-App?label=release&amp;color=34c7b4" alt="Latest version"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-39bf90" alt="MIT license"></a>
</p>

![Wheel Studio 3 showing a steering wheel, moving road, four pedal meters and live switch assignments](docs/drive.gif)

<p align="center"><a href="docs/dashboard.png">Drive screenshot</a> &nbsp;·&nbsp; <a href="#first-drive">First drive</a> &nbsp;·&nbsp; <a href="#choose-your-rig">Choose your rig</a> &nbsp;·&nbsp; <a href="docs/guide.md#troubleshooting">Troubleshooting</a></p>

## First drive

1. **Open Wheel Studio** with the [Windows installer](https://github.com/UnknownXD-EXE/HomeMade-Sim-Racing-Control-App/releases/latest/download/WheelStudioSetup.exe) or [portable EXE](https://github.com/UnknownXD-EXE/HomeMade-Sim-Racing-Control-App/releases/latest/download/WheelStudio.exe). Both run on Windows x64 without Python.
2. **Try Drive → Practice.** Steer with <kbd>A</kbd> and <kbd>D</kbd>. Use <kbd>W</kbd> for throttle, <kbd>S</kbd> for brake, <kbd>C</kbd> for clutch and <kbd>Space</kbd> for the handbrake. <kbd>Esc</kbd> returns the controls to neutral.
3. **Connect your wheel.** Upload the [sketch](firmware/WheelStudio/WheelStudio.ino), close Serial Monitor and choose **USB wheel** on Drive. Click **Calibrate** and record full left, full right and center.
4. **Choose how to steer.** Use **Wheel axis** for [vJoy](docs/guide.md#drivers), **Mouse steering** for games with mouse input, or **Variable-rate taps** for keys. Choose a running game or browse to its executable. Save with <kbd>Ctrl</kbd> + <kbd>S</kbd>.
5. **Check the preview.** Confirm the wheel moves in the right direction. Click **Enable game input**, switch to your game and bind steering and pedals in its controls menu.

> [!IMPORTANT]
> Wheel Studio starts in preview. **F7 releases all outputs and pauses.** F8 resumes and F9 centers an encoder wheel. Keep focus protection enabled. Closing the window normally keeps the app in the system tray.

[Wheel moves in preview but the game ignores it? Check the steering and pedal bindings.](docs/guide.md#troubleshooting)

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
| **13 modes** with adjustable response, smoothing and 180°–2160° travel. | **19 actions** including layers, sequences, double taps and precision steering. | **7 mappings** with calibration, idle noise tests and combined axes. |

- **Eight presets** cover GT, rally, truck, keyboard, mouse, twin paddles, gamepad and classic wheels. Keep calibration on matching inputs when starting a new profile. [Compare presets](docs/guide.md#pick-a-starting-profile)
- **Record and replay** up to two minutes of inputs. Revisit a run at ¼× to 2× speed or export a CSV from Telemetry.
- **See inputs in-game** with the click-through F6 HUD. Set the corner, opacity, accent color and motion preferences in Themes.

## Make it yours

Pick **Alpine dusk**, Night race, Glacier, Daylight, Sunset, Evergreen, Redline or Graphite. Each changes the landscape, wheel trim and controls. Choose your own accent, set an image or video background, and adjust motion or turn it off.

| [![Eight live color presets](docs/themes.png)](docs/themes.png) | [![Profile and game setup](docs/profiles.png)](docs/profiles.png) |
|:---:|:---:|
| Themes and button styles | Profiles and game matching |

**New in 3.0** · The Drive screen brings USB, steering and game selection together. Open **Instruments** for the configurable four-panel view. [Read the release notes](docs/release.md)

Keyboard and mouse mappings work without a virtual driver. Xbox 360 and vJoy output require [separate drivers](docs/guide.md#drivers). The Windows builds are unsigned. [SHA-256 checksums](https://github.com/UnknownXD-EXE/HomeMade-Sim-Racing-Control-App/releases/latest/download/SHA256SUMS.txt) are available for each release.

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
