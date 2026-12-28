.pragma library
var modes={
    stick:["Wheel axis","Bind the steering axis in your game by turning the wheel left and right. Leave offset at zero unless small turns are ignored."],
    mouse:["Mouse steering","Turn to move the mouse sideways. Center sends the opposite movement if unwind is on."],
    keys_hold:["Hold left or right","Hold A or D past the turn threshold. A lower release point stops the key from flickering."],
    keys_tap:["Tap per movement","Send a key tap every few encoder steps. Use return taps to steer back as you unwind."],
    keys_pwm:["Pulsed steering","Hold the steering key for part of each cycle. A larger turn means a longer hold."],
    keys_repeat:["Variable-rate taps","Turn a little for slow taps, farther for faster taps. At full lock the key stays down. Center releases it immediately."],
    zones:["Three steering zones","Use different keys and repeat speeds for light, medium and full turns."],
    rate:["Steering speed","Turn farther to change the steering angle faster. The last position stays until you steer back or center."],
    cursor:["Cursor position","Place the pointer across the main screen. Straight ahead puts it at the screen center."],
    spring:["Spring return","Limit steering speed and tune how quickly steering returns to center."],
    paddles:["Two switches","Hold either switch to steer. Release both to return. Clear their normal bindings for steering only."],
    split:["Split triggers","Left turns drive LT and right turns drive RT. Keep both triggers free."],
    monitor:["Monitor only","Read the wheel without sending steering. Pedal and button actions stay active."]
}
var actions={
    none:["Unassigned","Pick an action to make this switch do something."],
    hold:["Hold a key","Keep the key down for as long as this switch is held."],
    tap:["Tap a key","Send one short press when the switch goes down."],
    toggle:["Toggle a key","Press once to hold. Press again to release. Panic also clears it."],
    long:["Long press","A quick press and a long press send different keys when you let go."],
    double:["Double tap","Tap twice in the time window for the alternate key. A single tap waits for the window to end."],
    combo:["Key combination","Hold the whole chord together. Release the switch to release the chord."],
    macro:["Key sequence","Run a list of taps and waits. Each row sets the key, hold time and delay before the next step."],
    mouse:["Mouse click","Click the selected mouse button once."],
    scroll:["Scroll wheel","Use a positive number to scroll up or a negative number to scroll down."],
    pad:["Gamepad button","Hold a virtual controller button while the switch is down."],
    turbo:["Repeat while held","Repeat the key at the selected rate while holding the switch."],
    layer:["Layer shift","Hold this button to use alternate bindings on the other switches. Assign it on the main layer."],
    system:["Studio control","Run a Wheel Studio command, such as centering the wheel or switching profiles."],
    precision:["Precision steering","Hold to scale steering response by the percentage set in Steering. Movement taps use raw encoder steps."],
    release:["Tap on release","Send a short press when the switch opens."],
    mouse_hold:["Hold mouse button","Keep a mouse button down until the switch opens."],
    pad_toggle:["Latch pad button","Press once to hold a controller button and again to release it."],
    alternate:["Alternate keys","Send the first key, then the second on the next press. Pausing resets the order."]
}
var system={
    pause:["Pause or resume","Stop all output and clear held inputs. Use again to resume."],
    panic:["Release all","Immediately release every output, stop sequences and pause. Use Resume when safe."],
    recenter:["Center wheel","Treat the current wheel position as straight ahead. Mouse mode can also undo previous movement."],
    next_mode:["Next steering mode","Change steering method and reset the center reference."],
    prev_mode:["Previous steering mode","Return to the previous method and reset the center reference."],
    next_profile:["Next profile","Load the next set of bindings and release current outputs."],
    prev_profile:["Previous profile","Load the previous profile and release current outputs."],
    dz_down:["Lower axis offset","Reduce the first nonzero axis movement by 250. Use this if the first turn jumps."],
    dz_up:["Raise axis offset","Increase the first nonzero axis movement by 250. Use this if small turns are ignored."],
    sens_down:["Lower sensitivity","Reduce steering response by 0.05."],
    sens_up:["Raise sensitivity","Increase steering response by 0.05."],
    overlay:["Show or hide HUD","Toggle the floating display of wheel angle, switches and connection status."]
}
var explanations={
    counts_per_turn:"Encoder counts for one full revolution. Use calibration if you do not know this value.",
    center_deadzone_counts:"Ignore small movements around straight ahead. Increase if the wheel jitters at rest.",
    smoothing_ms:"Higher values soften quick changes but add delay. Zero gives a direct response.",
    curve:"1 is linear. Above 1 makes small movements gentler. Below 1 makes them stronger.",
    sensitivity:"Turn up for a stronger response from less wheel travel. Start at 1.",
    offset:"Minimum steering output after the wheel leaves center. Start at zero. Increase gradually if the game ignores small turns.",
    rate:"How many full center-to-lock moves the steering axis can make per second.",
    pixels_per_count:"Mouse travel in pixels per encoder step. Start at 30.",
    tau_ms:"How quickly queued mouse movement is sent. Start at 25 ms. Zero sends it immediately.",
    game_full_lock_px:"Stop sending pixels past the game’s lock. Zero disables the extra limit.",
    press:"Start steering at this distance from center in the selected units.",
    release:"Stop steering here. Keep this smaller than the press threshold.",
    every:"Number of steps beyond the threshold needed for a single tap.",
    max_taps_hz:"Tap frequency near full lock. Starts at 2 taps per second. Tap duration is capped at 75% of the shortest cycle.",
    pwm_period_ms:"Shorter cycles repeat faster. A 60 ms cycle is a useful starting point.",
    tap_ms:"Duration of a simulated press. Increase if the game misses short taps.",
    hz:"How many taps are sent in a second.",
    minimum:"Lowest raw value measured during calibration. It must be below the maximum.",
    maximum:"Highest raw value measured during calibration. It must be above the minimum.",
    engage_pct:"Start the action when the lever reaches this percentage.",
    release_pct:"Release or re-arm after dropping to this percentage. Keep it below engagement.",
    low_end_pct:"Send a second tap only on reaching the bottom of travel.",
    return_speed:"Return speed in center-to-lock distances per second.",
    precision_pct:"Percentage of normal response when a Precision steering switch is held.",
    deadzone:"Ignore this percentage at the released end of the calibrated range.",
    saturation:"Reach full output here. Reduce if a pedal cannot reach its calibrated maximum.",
    period_ms:"Pulse cycle length. Longer cycles are easier for some games to register.",
    speed:"Controls visual transitions and background movement. It does not change steering."
}
var tips={
    "Center":system.recenter[1],"Pause":system.pause[1],"Resume":system.pause[1],"Release all":system.panic[1],
    "HUD":system.overlay[1],"Save": "Save every profile and appearance change on this PC. The previous save becomes a backup.",
    "Save changes":"Keep these settings for the next launch. The previous save becomes a backup.",
    "Setup guide":"Follow the steps to connect a wheel, calibrate and enable game output.",
    "Calibrate":"Measure the full physical range. This disables real output while you work.",
    "Simulator":"Disconnect USB and try the controls without sending input to Windows.",
    "Connect USB":"Search for compatible firmware on the selected serial port. Outputs stay off.",
    "Arm outputs":"Enable real game controls after confirmation. Requires a connected board.",
    "Disarm":"Stop sending game input and keep monitoring the hardware.",
    "Capture":"Press a key on your keyboard to assign it. This disables real output.",
    "Cancel":"Close without applying this step.","Close":"Return to the current page.",
    "Import profile":"Read a profile JSON file. Existing profiles are preserved.",
    "Export profile":"Write this profile to a JSON file you can share.",
    "Import theme":"Load colors, background and button styles from a JSON file.",
    "Export theme":"Save the current visual settings to JSON.",
    "Duplicate":"Copy the current settings under a new name. The game match starts empty.",
    "Delete":"Remove the active profile after confirmation. Save to keep the change.",
    "Restart as admin":"Request Windows elevation if the game also runs as administrator. Settings are saved first.",
    "Exit Wheel Studio":"Stop the engine, release held keys and leave the tray.",
    "Choose local media":"Choose an image or silent video file from this PC.",
    "Accent color":"Choose a highlight color for the whole profile."
}
var titles=["Drive","Buttons","Steering","Pedals","Profiles","Themes","Telemetry","Settings","Setup guide"]
var descriptions=[
    "Try the wheel, pedals and switches. Preview mode keeps game input off.",
    "Pick a switch, assign its action, then hold Test to check it.",
    "Choose how the wheel steers and see how the output responds.",
    "Match each lever to an analog pin, then set its travel and action.",
    "Keep different controls for each game. Changes apply immediately.",
    "Customize the scenery, wheel trim and controls for this profile.",
    "Check serial data, signal quality and engine timing.",
    "Connect hardware, choose an output and assign shortcuts.",
    "Follow the steps in order. You can practice without a board."
]
var labels={pwm:"Proportional key",combined:"Combined axis",pad:"Pad button",analog:"Analog axis",off:"Off",click:"Tap once",hold:"Hold",vjoy:"vJoy",xbox:"Xbox 360",SW:"Knob press",LT:"Left trigger",RT:"Right trigger",LX:"Left stick X",LY:"Left stick Y",RX:"Right stick X",RY:"Right stick Y",shiftleft:"Left Shift",shiftright:"Right Shift",ctrlleft:"Left Ctrl",ctrlright:"Right Ctrl",altleft:"Left Alt",altright:"Right Alt"}
function name(v){
    if (!v) return "Unassigned"
    if(modes[v])return modes[v][0]
    if(system[v])return system[v][0]
    if(labels[v])return labels[v]
    if(v.length===1||/^f[0-9]+$/.test(v))return v.toUpperCase()
    return v[0].toUpperCase()+v.slice(1).replace(/_/g," ")
}
function tip(t){return tips[t]||""}
function explain(t){return explanations[t]||"Adjust this setting for the active profile."}
