class_name TouchPad extends Control
## Çoklu dokunmatik kontroller. Parmak kaydırınca düğme değişir; konum/boyut kişiselleştirilebilir.
const DEF := {"left": Vector2(96, 104), "right": Vector2(246, 104), "jump": Vector2(-104, 116), "dash": Vector2(-250, 92), "down": Vector2(-226, 232), "act": Vector2(-92, 268)}
const RAD := {"left": 68.0, "right": 68.0, "jump": 76.0, "dash": 58.0, "down": 58.0, "act": 50.0}
const BIT := {"left": Hero.L, "right": Hero.R, "jump": Hero.JUMP, "dash": Hero.DASH, "down": Hero.DOWN, "act": Hero.ACT}
var fingers := {}
var edit := false
var drag := ""
var dash_on := true
var act_on := false
var _bits := 0

func _ready() -> void: set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; resized.connect(queue_redraw)

func pos(n: String) -> Vector2:
	var vp := size; var s := Kit.safe(vp)
	var p: Vector2 = DEF[n]; var k: float = Save.opt("tscale")
	if vp.y / vp.x > 0.68: p += Vector2(0, 70)             # tablet: başparmaklar daha yukarıda
	p *= Vector2(lerpf(1.0, k, 0.8), lerpf(1.0, k, 0.8))
	var o: Variant = Save.opt("tpos").get(n)
	if o is Array: p += Vector2(o[0], o[1])
	var x := s.x + p.x if DEF[n].x > 0 else vp.x - s.z + p.x
	if Save.opt("lefty"): x = vp.x - x
	return Vector2(clampf(x, 40, vp.x - 40), clampf(vp.y - s.w * 0.6 - p.y, 40, vp.y - 40))
func rad(n: String) -> float: return RAD[n] * float(Save.opt("tscale"))
func shown(n: String) -> bool: return edit or ((n != "dash" or dash_on) and (n != "act" or act_on))

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if e is InputEventScreenTouch:
		if e.pressed: fingers[e.index] = e.position
		else: fingers.erase(e.index); if edit and drag: drag = ""; Save.flush()
		if edit and e.pressed: drag = hit(e.position)
	elif e is InputEventScreenDrag:
		fingers[e.index] = e.position
		if edit and drag:
			var o: Array = Save.opt("tpos").get(drag, [0.0, 0.0])
			var d: Vector2 = e.relative; if Save.opt("lefty"): d.x = -d.x
			Save.opt("tpos")[drag] = [float(o[0]) + d.x, float(o[1]) - d.y]
	elif edit and e is InputEventMouseButton: drag = hit(e.position) if e.pressed else ""
	elif edit and e is InputEventMouseMotion and drag:
		var o: Array = Save.opt("tpos").get(drag, [0.0, 0.0]); var d: Vector2 = e.relative; if Save.opt("lefty"): d.x = -d.x
		Save.opt("tpos")[drag] = [float(o[0]) + d.x, float(o[1]) - d.y]
	else: return
	_calc(); queue_redraw()

func hit(p: Vector2) -> String:
	var best := ""; var bd := 1.0
	for n: String in DEF:
		if not shown(n): continue
		var d := p.distance_to(pos(n)) / (rad(n) * 1.28)
		if d < bd: bd = d; best = n
	return best
func _calc() -> void:
	var b := 0
	if not edit:
		for f in fingers.values():
			var n := hit(f)
			if n: b |= BIT[n]
	if b & ~_bits: Ctl.buzz(8); Ctl.latch |= b & ~_bits
	_bits = b; Ctl.touch_bits = b
func release() -> void: fingers.clear(); _bits = 0; Ctl.touch_bits = 0; queue_redraw()

func _draw() -> void:
	var al: float = Save.opt("talpha") if not edit else 0.9
	for n: String in DEF:
		if not shown(n): continue
		var on: bool = _bits & BIT[n] or drag == n
		var p := pos(n); var r := rad(n) * (0.93 if on else 1.0)
		draw_circle(p, r, Color(Kit.INK, al * (0.75 if on else 0.42)), true, -1.0, true)
		draw_arc(p, r, 0, TAU, 48, Color(Kit.GOLD if on else Kit.CREAM, al), 3.5, true)
		var c := Color(Kit.CREAM, minf(al + 0.25, 1.0)); var q := r * 0.42
		match n:
			"left", "right":
				var s := -1.0 if n == "left" else 1.0
				draw_polyline(PackedVector2Array([p + Vector2(-q * 0.45 * s, -q), p + Vector2(q * 0.55 * s, 0), p + Vector2(-q * 0.45 * s, q)]), c, 9.0, true)
			"jump": draw_polyline(PackedVector2Array([p + Vector2(-q, q * 0.1), p + Vector2(0, -q * 0.8), p + Vector2(q, q * 0.1)]), c, 9.0, true); draw_line(p + Vector2(-q * 0.7, q * 0.85), p + Vector2(q * 0.7, q * 0.85), c, 7.0, true)
			"dash":
				for k in 2: draw_polyline(PackedVector2Array([p + Vector2(-q * 0.9 + k * q * 0.85, -q * 0.8), p + Vector2(k * q * 0.85, 0), p + Vector2(-q * 0.9 + k * q * 0.85, q * 0.8)]), c, 8.0, true)
			"down": 
				var sp := PackedVector2Array()
				for k in 26: sp.append(p + Vector2.from_angle(k * 0.42) * q * (0.12 + k * 0.038))
				draw_polyline(sp, c, 7.0, true)
			"act": draw_string(Kit.head, p + Vector2(-13, 15), "E", HORIZONTAL_ALIGNMENT_CENTER, -1, 42, c)
