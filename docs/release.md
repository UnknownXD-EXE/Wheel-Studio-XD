## Wheel Studio for Windows x64

- **WheelStudioSetup.exe** installs the app for your account with a Start menu shortcut, documentation, sample profiles and the Arduino sketch.
- **WheelStudio.exe** runs directly without installation.
- **WheelStudio-Firmware.zip** contains the Uno and classic Nano sketch. Extract the folder before opening it in Arduino IDE.
- **SHA256SUMS.txt** lists file checksums. Compare a download with `Get-FileHash .\WheelStudio.exe -Algorithm SHA256` in PowerShell.

Both Windows builds are unsigned. Neither installs a controller driver. Preview works without hardware or Python.

### What's included in 2.1

Try **Dashboard → Practice** for a keyboard test drive. Configure an Arduino encoder, potentiometer, two switches or an XInput gamepad. Choose from eight profiles, tune response curves and pedal travel, or record and replay a session.

Real game output starts disabled. **F7** releases all outputs and pauses. Back up existing profiles before switching versions.

[Setup guide and troubleshooting](https://github.com/UnknownXD-EXE/HomeMade-Sim-Racing-Control-App/blob/v2.1.0/docs/guide.md) · [Driver options](https://github.com/UnknownXD-EXE/HomeMade-Sim-Racing-Control-App/blob/v2.1.0/docs/guide.md#drivers)
