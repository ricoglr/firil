extends Node
## Klavye, oyun kolu ve dokunmatiği tek bit maskesinde birleştirir.
signal device_changed
const ACTIONS := [["left", "Sola", Hero.L, [KEY_A, KEY_LEFT]], ["right", "Sağa", Hero.R, [KEY_D, KEY_RIGHT]], ["jump", "Zıpla", Hero.JUMP, [KEY_SPACE, KEY_W]], ["down", "Yuvarlan / kay", Hero.DOWN, [KEY_S, KEY_DOWN]], ["dash", "Rüzgâr atılımı", Hero.DASH, [KEY_SHIFT, KEY_K]], ["act", "Etkileşim / süzül", Hero.ACT, [KEY_E, KEY_L]]]
var touch_bits := 0
var touch_mode := false
var held := {}
var latch := 0          ## aynı karede basılıp bırakılan tuşlar da en az bir adım görülsün

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	touch_mode = OS.has_feature("mobile")

func keys_of(a: Array) -> Array:
	var c: Array = Save.opt("keys").get(a[0], a[3])
	return c.map(func(k: Variant) -> int: return int(k))

func _input(e: InputEvent) -> void:
	if e is InputEventKey:
		if e.pressed and not e.echo:
			for a in ACTIONS: if keys_of(a).has(int(e.physical_keycode)) or keys_of(a).has(int(e.keycode)): latch |= a[2]
		if not e.echo: held[int(e.physical_keycode)] = e.pressed; held[int(e.keycode)] = e.pressed
		if touch_mode and e.pressed: touch_mode = false; device_changed.emit()
	elif e is InputEventScreenTouch and not touch_mode: touch_mode = true; device_changed.emit()
	elif e is InputEventJoypadButton and touch_mode: touch_mode = false; device_changed.emit()

func clear() -> void: held.clear(); touch_bits = 0; latch = 0

func bits() -> int:
	var b := touch_bits | latch
	latch = 0
	for a in ACTIONS:
		for k in keys_of(a): if held.get(k, false): b |= a[2]
	for j in Input.get_connected_joypads():
		var x := Input.get_joy_axis(j, JOY_AXIS_LEFT_X)
		if x < -0.35 or Input.is_joy_button_pressed(j, JOY_BUTTON_DPAD_LEFT): b |= Hero.L
		if x > 0.35 or Input.is_joy_button_pressed(j, JOY_BUTTON_DPAD_RIGHT): b |= Hero.R
		if Input.get_joy_axis(j, JOY_AXIS_LEFT_Y) > 0.6 or Input.is_joy_button_pressed(j, JOY_BUTTON_DPAD_DOWN) or Input.is_joy_button_pressed(j, JOY_BUTTON_B): b |= Hero.DOWN
		if Input.is_joy_button_pressed(j, JOY_BUTTON_A): b |= Hero.JUMP
		if Input.is_joy_button_pressed(j, JOY_BUTTON_X) or Input.get_joy_axis(j, JOY_AXIS_TRIGGER_RIGHT) > 0.5: b |= Hero.DASH
		if Input.is_joy_button_pressed(j, JOY_BUTTON_Y): b |= Hero.ACT
	if b & Hero.L and b & Hero.R: b &= ~(Hero.L | Hero.R)
	return b

func label(id: String) -> String:
	for a in ACTIONS:
		if a[0] == id:
			var ks := keys_of(a)
			return key_name(ks[0]) if ks.size() else "—"
	return ""
static func key_name(k: int) -> String:
	return {KEY_SPACE: "Boşluk", KEY_LEFT: "Sol ok", KEY_RIGHT: "Sağ ok", KEY_DOWN: "Aşağı ok", KEY_UP: "Yukarı ok", KEY_ENTER: "Enter", KEY_CTRL: "Ctrl"}.get(k, OS.get_keycode_string(k))

func buzz(ms: int) -> void:
	if touch_mode and Save.opt("haptics"): Input.vibrate_handheld(ms)
