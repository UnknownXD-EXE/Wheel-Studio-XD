# Wheel Studio guide

[Home](../README.md) · [Profiles](#pick-a-starting-profile) · [XInput](#xinput) · [Wiring](#wiring-and-firmware) · [Controls](#controls-and-assumptions) · [Drivers](#drivers) · [Troubleshooting](#troubleshooting) · [Build](#build-and-project-layout)

## First drive

1. Install **WheelStudioSetup.exe** or open **WheelStudio.exe** directly. Both Windows x64 builds start on **Drive** in the simulator. You can test the app without a board, driver or game.
2. Try **Run demo** or drag the wheel. Double-click the wheel to reset. **Practice** accepts A/D for steering, W/S for throttle and brake, C for clutch, Space for handbrake and Q/E/H/P for D5–D8. Press Esc to return to neutral.
3. Open **Profiles** to choose a starting profile or keep Road. **Keep calibration** copies limits and inversion for matching sensors. A preset uses its own rotation range, actions and response settings. Gamepad uses its fixed hardware ranges.
4. On **Drive**, choose **USB wheel** after [uploading the sketch](#wiring-and-firmware) and closing Serial Monitor. Use **Options** for a specific port. Select a steering method and **Calibrate**. Record left stop, right stop and straight ahead.
5. Choose **Wheel axis** for a game that binds [vJoy](#drivers). To drive without an extra driver, select **Mouse steering**, **Hold left or right** or **Variable-rate taps**. Check pedal and button mappings as well. A profile with analog or virtual button mappings can still require a driver.
6. Click **Choose game** on Drive. Select the running game, browse to the executable or type its filename with the .exe extension. Wheel Studio keeps only the filename. Keep focus protection on. Check the preview and use **Ctrl+S** to save. **Ctrl+Z** and **Ctrl+Y** undo and redo edits outside text fields.
7. Choose **Enable game input**, confirm, switch to the game and center the wheel. Set steering and pedal bindings inside the game. **F7** releases all controls and pauses, **F8** toggles pause and **F9** centers an encoder wheel. The window normally closes to the tray. The app starts in preview every time.

## Themes and motion

Select **Themes** in the header to switch between Alpine dusk, Night race, Glacier, Daylight, Sunset, Evergreen, Redline and Graphite. Each profile stores its own colors, motion, HUD position and switch artwork. **Reduce motion** disables decorative animation and transitions while keeping live readings available. The road responds to steering and throttle input. It does not read speed or other game data.

The unmodified 2.x default theme opens with the Alpine dusk accent. Custom themes and existing steering methods are preserved. Choose **Drive → Instruments** for four configurable panels and a live graph. Return to **Drive** for the wheel and setup controls.

## Pick a starting profile

| Preset | Controls |
|---|---|
| GT sprint | 540° wheel axis, analog pedals, Q/E shifts and P for pit limiter |
| Rally | 720° steering and an analog handbrake |
| Truck | 1800° travel, custom curve, indicators and range switch |
| Keyboard | Proportional A/D and W/S for games with digital controls |
| Mouse | Relative mouse steering and a hold-to-look switch |
| Twin paddles | Hold D5 or D6 to steer with adjustable return speed |
| Gamepad | Left stick steers with A/D, triggers drive W/S, no virtual driver needed |
| Classic | A3 steering potentiometer, throttle and brake on opposite halves of vJoy Y |

New installations start with Road, linear vJoy X steering and accelerator, brake and clutch in monitor mode. Assign them in Pedals or create a preset with analog pedals. D5/D6 tap Q/E, D7 holds H, D8 reduces steering sensitivity, D9 toggles L, D10 holds Space, D11 taps C and D12 holds Left Shift. Confirm each mapping in your game. Creating a preset keeps your other profiles. Back up your profile library before opening it with an older release, which may reject new fields.

## Test, tune and replay

- **Steering** offers 13 methods and lock ranges from 180° to 2160°. Choose encoder or potentiometer input, then calibrate. Under Response, try Linear, Gentle or Sharp. You can also edit a power, S-shaped or three-point custom curve. Use the two-second idle noise test at center to suggest a deadzone. Apply the suggestion only after checking the reading.
- **Pedals** supports idle tests, inversion, deadzone, saturation, smoothing and response tuning per channel. Drag the simulator bars to test each input through its calibration range. When choosing an analog mode, the editor picks a free axis or pairs a combined pedal with its opposite direction.
- **Buttons** offers 19 actions. Use Detect pin to select the next physical press. Right-click a switch on Drive to edit it. Review conflicts under Profiles. Shortcuts assigned to a pin take priority.
- **Record** captures up to two minutes or 8,000 preview frames in memory. Telemetry can export a numeric CSV or replay the last run in Simulator at ¼× to 2×. Recording again replaces the run. Replay evaluates sampled input against current mappings and ignores Studio commands from switches. Brief events between GUI frames can be missed. Use it to compare tuning changes.

## XInput

Select controller slot 1–4 in Settings. The left stick overrides the steering sensor. It has a fixed center with an inner deadzone of 4096 units. RT and LT feed A1 and A2. Right stick down feeds A0 and up feeds A3. In order, D5–D12 map A, B, X, Y, LB, RB, Back, Start. B9–B14 map the two stick clicks and D-pad up, down, left and right. A game may also read the physical pad directly.

Wheel Studio blocks virtual Xbox output while XInput is the source to avoid feedback. Choose Gamepad for keyboard control or configure vJoy. Reconnects require manual re-arming. The simulator and Practice never arm native output.

[Wiring and firmware](#wiring-and-firmware) · [Controls](#controls-and-assumptions) · [Drivers](#drivers) · [Build](#build-and-project-layout) · [License](../LICENSE)

## Run from source

Use 64-bit Python 3.12 or 3.13. If you downloaded the [Windows release](https://github.com/UnknownXD-EXE/HomeMade-Sim-Racing-Control-App/releases/latest), you can skip this section.

In PowerShell, open the repository root containing main.py and run

```powershell
.\setup.cmd
.\launch.cmd
```

The first command creates .venv, installs dependencies, runs the tests and starts an offscreen GUI interaction test and a simulator smoke test. Internet access to PyPI or a compatible wheel cache is required. The second starts the app. If Windows opens the Microsoft Store for python, put the installed interpreter first on PATH. For a visible error trace, run the following in PowerShell.

```powershell
.\.venv\Scripts\python.exe main.py
```

Manual equivalent for a fresh environment

```powershell
py -3.12 -m venv .venv
$env:VGAMEPAD_SKIP_VIGEMBUS_INSTALL = 'true'
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\Activate.ps1
python -m unittest discover -v
python main.py --smoke
python main.py
```

Activation is optional. If PowerShell blocks activation, use .\.venv\Scripts\python.exe in place of python. No driver, Arduino, admin access or game is needed for preview. All launches start in simulator mode with real output disarmed. Only one instance should run at a time.

## Development checks

Run from the project root with the virtual environment active.

| Phase | Commands | Expected checks |
|---|---|---|
| 1 · Core | `python -m unittest discover -v` then `python console.py --demo` then `python console.py` | All 13 steering modes print. Type `24 4 1000 0 0 0` and press Enter. Expect 90°, D7 holding H and one Space pulse. Type `mute`, wait one second and check that held keys clear. Type `live`, `recenter`, then `quit`. Compile both boards as below. |
| 2 · Controls | `python main.py` | Drag the wheel and all four analog bars. Hold D7 on Drive. Change D7 to a combo, test the layer, search for shiftleft, capture a key. Duplicate a profile. Adjust axis offset without moving the wheel. Try every steering and lever mode. |
| 3 · Themes | `python main.py` | Choose a preset, local image or video, test gradients and particles, skin D7, swap instrument panels in Themes, save and reopen. F6 shows the HUD. Close to tray, restore and exit. |
| 4 · Integration | `python main.py --smoke` then `python main.py` then `.\build.cmd` | Smoke exits 0 after visiting all nine pages. Try both wizards. Check Telemetry → Drop serial and clear it. Perform the hardware checklist below. Build tests the single executable in simulator mode. |

The interactive console takes six space-separated integers in order of position, button mask, A0, A1, A2, A3. It also accepts system action names, `raw Position: 17` and other raw lines. Use `python console.py --profile examples/BusSim.json` to try a profile. The console always monitors. Global shortcuts and multiple profiles belong to the desktop service.

## Wiring and firmware

Use a 5 V ATmega328P Uno or classic Nano, 16 MHz. Disconnect power before wiring. Connect all switch grounds to Arduino GND. The sketch uses internal pull-ups. Keep analog inputs within the board's supply rails.

| Connection | Function |
|---|---|
| D2, D3, D4 | Encoder CLK, DT and SW respectively. Connect the module's power and ground. |
| D5–D12 | Eight switches to GND. D5 is bit 0 and D12 is bit 7. |
| A0 | Handbrake potentiometer wiper. Outer terminals to 5 V and GND. |
| A1, A2, A3 | Optional throttle, brake and clutch wipers, wired in the same way. |
| D13 | Onboard LED. D0 and D1 are reserved for serial. |

For an absolute steering wheel, use a potentiometer on a free analog channel instead of D2/D3. Choose that channel in Steering, disable its pedal action and calibrate the two stops and physical center. Classic uses A3. A potentiometer keeps its measured center. F9 cannot move that center.

**Optional extra switches.** With a PCF8574 at address 0x20, connect SDA to A4, SCL to A5 and share ground. Use a module with suitable power and I²C pull-ups for the board. Wire P0–P7 switches to ground. Set `WHEEL_EXPANDER` to 1 in the sketch before upload for B9–B16. Leave it at 0 without the module. The expanded build waits for the device and reports a fault if it stops responding. Both builds retain the original serial protocol.

Open firmware/WheelStudio/WheelStudio.ino in Arduino IDE. Install Arduino AVR Boards, select the correct board, processor and COM port, then Upload. On older Nano boards choose the matching old bootloader option. Close Serial Monitor before connecting Wheel Studio. Alternatively, compile with Arduino CLI.

```powershell
arduino-cli core install arduino:avr
arduino-cli compile --fqbn arduino:avr:uno firmware/WheelStudio
arduino-cli compile --fqbn arduino:avr:nano firmware/WheelStudio
```

Timer1 samples the two encoder bits every 500 μs and accepts transitions after three identical samples. The signed wire value wraps modulo 65536. The PC unwraps it and rejects steps larger than 400 counts. An invalid two-bit transition increments Lost. Neither this statistic nor a jump detector can measure every missed physical step. Fast rotation can outrun the stable-state filter. Buttons and SW have 15 ms debounce. Timer1 is reserved. Unconnected analog channels can float. Leave their mappings off and connect unused analog inputs to GND when appropriate.

**Protocol** • 115200 baud, 8N1, ASCII lines terminated by LF or CRLF. A resetting board announces `HELLO wheelstudio 2.0`. PING requests another banner and refreshed readings. Position, Btn and analog channels refresh at least every 250 ms under normal load. Position is sent on change at up to 500 Hz. Btn is an unsigned decimal mask. The parser accepts 16 bits. B9–B16 use bits 8–15 from an extended sender or simulator. The default firmware uses eight switches.

```text
HELLO wheelstudio 2.0
Position: -20
Btn: 132
Analog: 0 732
Hand: 732
Press
Lost: 0
```

Hand mirrors A0 for older consumers. Press is an SW edge. The firmware accepts PING, R and LED 13 0 or LED 13 1. R zeros the firmware counter. Use it only while disconnected from the app. F9 uses a PC reference so it avoids an artificial serial jump. Automatic discovery requires HELLO. Legacy-only firmware must be updated for USB discovery.

## Hardware acceptance

1. In Settings, enter the exact COM port or Auto, then Connect USB. Auto opens USB serial candidates and sends PING. Choose a specific port if other hardware is connected. A reset during USB open is normal. Confirm the banner in Telemetry and check D13. No handshake means no outputs.
2. Center the wheel. In Steering → Calibrate select the **known total physical sweep** before recording full left, full right and straight. The wizard estimates counts per turn as 360 × absolute count span / degrees and infers inversion. A 240-count sweep over 900° gives 96 counts per turn and 120 counts to one lock. Center must be within 12% of the span from the midpoint. The reference is relative. Center after every startup or physical slip.
3. In Pedals, select a channel and Calibrate. Record released then fully engaged. Example readings 12 and 1003 become the raw limits. Direction is inferred. Reverse only if needed. Repeat for pedals. Wizards and key capture disarm real outputs.
4. Use Choose game on Drive to select the game executable, for example BusSimulator.exe. Save. Hardware mode switches to a matching profile when its window gains focus. When no match is found the current profile stays selected. Keep focus-only enabled. Disabling it permits output to other applications.
5. Check bindings in preview. Choose the desired steering method on Drive, then Enable game input and confirm. Focus the game, center the wheel and press F9. Verify a held key releases on Alt+Tab, pause, panic and unplug. Reconnect is automatic. Re-arm manually after a disconnect, reset or output fault. Steering waits for center or F9 after focus changes. Release and press physical buttons again. A lever that was already raised on arrival must return below release before a new hold.
6. Test the matching process names with two profiles. Ensure the foreground label and active profile agree. If an elevated game ignores input, prefer running both normally. Settings → Application → Restart as admin prompts through Windows UAC and starts in simulator mode.

## Controls and assumptions

| Default | Function |
|---|---|
| F6 | Toggle the transparent, click-through, topmost HUD |
| F7 | Panic, release and pause |
| F8 | Pause / resume |
| F9 or SW | Recenter |
| F10 / F11 | Decrease / increase axis offset by 250 |

Settings → Shortcuts supports every system action, a physical pin and a Windows global shortcut. Shortcuts are registered unmodified and with Shift, Alt or both. Windows can reserve combinations. Check the unavailable-shortcuts list before play. Avoid binding an output key to a registered shortcut. Clear a system pin before using the same pin as a regular button. System pins take priority over the active layer.

### Steering

The range is the total sweep, one of 12 ranges from 180° through 2160°. Counts at one lock equal counts per turn × sweep / 720. The center band is removed before rescaling. Sensitivity scales travel before the curve exponent. Smoothing uses exponential time constants. Live steering shows normalized demand and the response graph. Test in preview before arming. The angle on Drive is the measured relative angle, even beyond configured lock.

| Mode | Mapping and recenter |
|---|---|
| mouse | Relative integer moves, default 30 px/count. Pending motion decays with 25 ms tau and retains fractional carry. Clamp the target with Lock px, or use 0 for no additional pixel clamp. At center command, unwind sends the opposite of the net dispatched pixels while active. Disable unwind to discard the reference. In-game acceleration or clipping can break the correspondence. |
| stick | The selected wheel axis (default vJoy X, internally LX) is exactly zero at center. Nonzero output starts at the configured offset plus scaled travel over the remaining range. Start at zero, then use F10/F11 to find the smallest offset that responds to one click. Center zeros the axis. |
| keys_hold | Press left or right at the selected effective counts or degrees, release at the lower threshold. Effective travel includes the curve and smoothing. Center releases steering. |
| keys_tap | Every N raw counts beyond the greater of center band or threshold creates a tap. Return taps are optional. Uses unfiltered steps so detents stay countable. Center cancels the bounded backlog of 128 taps. |
| keys_repeat | Variable-rate taps. The rate interpolates from 2 taps per second at center to the selected maximum (2–25 per second). The press threshold suppresses taps near center. Tap duration is capped at 75% of the shortest cycle. Full lock holds the key. Center and reversal release the previous key immediately. |
| keys_pwm | Duty follows curved magnitude. Period range 20–150 ms, default 60 ms. Center releases. Full lock continuously holds. |
| zones | Three equal bands of mapped magnitude. Set each pair of keys and rate. Pulse length is capped at 70% of the interval. Center stops pulses. |
| rate | Deflection integrates into the selected steering axis. The accumulator stays where it is when released. Center zeros the accumulator and axis. |
| cursor | Absolute primary-screen X with Y at midpoint. Center places the cursor in the middle when active. |
| spring | Limit axis travel per second and independently set how fast it returns when released. |
| paddles | Hold either assigned switch to steer. Both held means return to center. Clear normal actions on the two switches for steering only. |
| split | Send left and right deflection to LT and RT respectively. Both triggers must be free. |
| monitor | Show wheel travel without game steering. Other mappings stay active. |

Switching profiles or using next/previous mode releases prior outputs and establishes a fresh reference. A direct mode selection from Steering preserves the current measured angle. Only explicit recenter unwinds mouse motion. Focus loss, pause and panic never inject corrective pointer moves.

### Analog inputs and buttons

- The newest reading per channel wins each tick. First observation seeds the digital state without sending a key. Click fires once on a rising engagement, optionally again at release. Legacy both-ends uses the top threshold and a separate bottom end, default 10%. Hold uses the normal engage/release thresholds. Analog maps a 0–1 curve to a trigger or positive half-axis. Combined mode lets two pedals share an axis with opposite signs. All other axes require a single source. Proportional key mode adjusts the fraction of a cycle held. Pad button mode uses the engage and release thresholds.
- Click a board pin, choose an action and test it. Holding a layer button changes subsequent mappings until released. Release uses the original owner even after a layer change. Shared keys release only when the last owner lets go.
- Long selects the short or alternate tap on release according to duration. Double delays the single tap until its window expires. Toggle persists until the next press or safety reset. Combo holds a chord such as ctrlleft+shiftleft+x. Macro JSON is a sequence of [key, hold ms, delay ms] rows, for example `[["q",50,150],["e",45,0]]`. Retriggering replaces the current sequence. Turbo repeats while held. Mouse supports left, right, middle and signed scroll detents.
- Tap on release, held mouse buttons, latched controller buttons and alternating key taps support additional switch types. Precision reduces mapped steering while held. Raw movement taps ignore sensitivity.
- Monitor mode lists intended keys and axes. Native keyboard and mouse use Windows SendInput, including physical scan codes and extended-key flags. Key labels use US physical positions. Some games reject simulated input. Respect game rules.

## Drivers

Setup suppresses the vgamepad package's driver installer. The package and kernel driver are separate. Keyboard and mouse modes work without a virtual bus if no virtual-pad mappings are active.

- Xbox 360 output uses [vgamepad](https://github.com/yannbouteiller/vgamepad) and [ViGEmBus releases](https://github.com/nefarius/ViGEmBus/releases/latest). ViGEmBus is retired. Review its maintenance status and use only a trusted signed release compatible with your Windows installation. Install the bus separately and restart if requested. The service check is preliminary. An actual device is created on first live pad use. To verify with joy.cpl, ensure your focus rule allows the test window and keep keyboard mappings disabled during that test.
- **Wheel axis** uses [vJoy](https://github.com/jshafer817/vJoy/releases). Configure device 1 with X, Y, Z, Rx, Ry, Rz and at least 14 buttons. Those axes correspond to LX, LY, LT, RX, RY, RT. Button order follows the gamepad picker from A through DPAD_RIGHT. Driver failure disarms output. Do not disable Windows protections to install a driver.

## Storage, diagnostics and safety

Profiles live at %APPDATA%\Wheel Studio\profiles.json. Save writes a temporary file, a previous-version .bak when available, then atomically replaces the JSON. Invalid data falls back to backup or defaults in preview. Schema 2 migrates versionless or v1 profiles, including legacy full_lock_counts and theme names. Profiles and themes are separate JSON exports. Import the examples through Profiles. Use unique names and executable matches. Media references are local file URLs. Re-select the media if moved. Inspect macros and bindings before arming imported profiles.

The engine is a separate spawned process, with a 1 ms target, bounded telemetry and independent USB discovery. The GUI polls about every 16 ms. Telemetry graphs maximum loop interval per telemetry period. Process time measures the engine tick and data age measures time since a valid report. These are host metrics. Hardware-to-game latency and 60 fps depend on scheduling, hardware and game behavior.

Disconnect, one second without valid telemetry or a missing heartbeat on a previously seen USB channel, focus changes, pause, panic, normal exit and handled errors clear owners, queued taps, macros and pad state. Parent and worker monitor each other. A shared key ledger lets the surviving process attempt key-up on worker failure. No user-space process can guarantee releases if Windows denies input, both processes are forcibly killed, a driver hangs or power is lost. Stop safely before changing mappings. The simulator never calls native output injection.

## Troubleshooting

| Symptom | What to check |
|---|---|
| The wheel moves on Drive but the game ignores it | Verify **USB wheel**, check the .exe under **Choose game** and confirm **Enable game input**. Focus the game and center the wheel with F9. If you changed a mapping, enable game input again. |
| The game asks for a steering binding | Use **Wheel axis** and turn the physical wheel left and right while the game listens for the axis. With default settings the game should see vJoy device 1, X axis. For mouse steering, enable the game's mouse steering option. For key modes, bind the same left and right keys in both apps. |
| The wheel turns the wrong way | Open **Steering → Setup** and try **Invert wheel**. If the preview turns correctly and only the game is reversed, check the game's axis inversion. |
| Pedals move in preview but do nothing in the game | Road starts with the throttle, brake and clutch in Monitor only. Select each pedal in **Pedals** and choose **Use axis** or the suggested key. Calibrate and save before enabling input again. |
| The serial connection stays offline | Close Serial Monitor. Check the selected COM port, upload the matching sketch and look for the HELLO banner in Telemetry. Leave the optional expander disabled unless connected. |
| Wheel axis is unavailable | Check vJoy device 1 and close other mappers using it. Choose **Settings → Connection → Check driver again**. Mouse and keyboard profiles can run without the driver. |
| Small turns produce no movement | Check the center deadzone in Steering and the deadzone in the game. Use F10 and F11 to tune the virtual axis offset. |
| A released pedal flickers | Calibrate it and use the idle noise test. Leave unwired channels in Monitor mode. |
| A hotkey is unavailable | Check for another copy in the tray or a conflicting global shortcut. Review Settings → Shortcuts. |
| Output stops after changing mappings | Review the new settings, confirm the target executable and re-arm. Check the connection and focus status. |

## Build and project layout

Run `.\build.cmd` to install dependencies, run tests, freeze with WheelStudio.spec and smoke-test dist\WheelStudio.exe. The optional per-user installer dist\WheelStudioSetup.exe is built if Inno Setup 6.3+ is installed in the standard Program Files (x86) location. Otherwise compile WheelStudio.iss manually after the executable build. Neither installs a kernel driver. Sign and test release binaries on a clean Windows machine before distributing. Review Qt and third-party distribution licenses.

- main.py and qml/ implement PySide6, Qt Quick, the HUD and tray.
- studio/engine.py is the deterministic input state machine. studio/runtime.py owns process control and interlocks. studio/transport.py handles serial and simulation. studio/windows.py contains native adapters.
- studio/config.py and studio/session.py handle validation, migration, persistence and editor operations.
- tests/ covers deterministic streams, mock Windows output, USB handshake and the actual Windows worker. .github/workflows/windows.yml checks Windows packaging and both AVR targets when the project is placed at the repository root.
- [firmware/WheelStudio/WheelStudio.ino](../firmware/WheelStudio/WheelStudio.ino) is the Arduino sketch. Compile it for your board using Arduino IDE or Arduino CLI.

### Verification

Run `python -m unittest discover -v`, `python tests/gui_check.py` and `python main.py --smoke` from the virtual environment. The Qt suite uses a temporary profile and offscreen input. To review all nine pages, run `python tests/render.py 1380x900 960x600` and inspect `build/screens`. Windows CI builds a standalone executable and verifies simulator startup. Use the hardware checklist above for physical wiring, output drivers, focus behavior and game integration.

### Publishing a Windows release

1. Update the matching version numbers in `WheelStudio.iss` and `studio/__init__.py` and write the release notes in `docs/release.md`. Check that any version-specific guide links match the new tag.
2. Use an unused version and make the tip commit on `main` with the exact subject `Release vX.Y.Z`, substituting the version from the installer. Push that commit to GitHub.
3. The release job checks for successful Windows and AVR builds, packages the firmware and publishes both Windows executables plus checksums. Ordinary pushes and pull requests only run verification.
4. Verify both download buttons on the repository home page. Compare the downloads with the release checksums before distribution. Running the portable build with `--smoke` exercises all pages in preview.

## Contributing

Run the unit tests and the offscreen GUI checks before opening a pull request. For input changes, describe the expected behavior on pause, focus loss and disconnect. Remove personal paths, profiles and unrelated window titles from diagnostic reports.

## License

Wheel Studio's original source and firmware are provided under the [MIT License](../LICENSE). Third-party libraries and drivers retain their respective licenses.
