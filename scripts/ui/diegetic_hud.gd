extends CanvasLayer
class_name DiegeticHUD
## 100% ZERO-TEXT comic HUD.
## Renders only purely graphical elements:
## - Morphing comic reticle (dot / grab ring / gear-use / heart-pet / red laser dot)
## - Top-left 6 minimalist cat-head silhouette badges that light up as each cat is rescued
## - Subtle alien eyelid blink vignette when rolling/blinking
## - Subtle glowing red eye indicator when laser is active

var _canvas: Control
var _reticle_mode: String = "dot"
var _laser_on: bool = false
var _blink_alpha: float = 0.0
var _cat_badges: Array[Dictionary] = [] # {id, color, rescued, pop}
var _celebrate_time: float = 0.0

func _ready() -> void:
	layer = 5
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_on_draw)
	add_child(_canvas)

	GameManager.cat_registered.connect(_on_cat_registered)
	GameManager.cat_rescued.connect(_on_cat_rescued)
	GameManager.all_cats_rescued.connect(_on_all_rescued)

func bind_player(player: PlayerOrb) -> void:
	player.reticle_changed.connect(func(m: String):
		if _reticle_mode != m:
			_reticle_mode = m
			_canvas.queue_redraw()
	)
	player.laser_state_changed.connect(func(on: bool):
		_laser_on = on
		_canvas.queue_redraw()
	)
	player.blink_pulse.connect(func(_amt: float):
		_blink_alpha = 1.0
	)

func _on_cat_registered(cat_id: String, color: Color) -> void:
	for b in _cat_badges:
		if b["id"] == cat_id:
			return
	_cat_badges.append({"id": cat_id, "color": color, "rescued": false, "pop": 0.0})
	_canvas.queue_redraw()

func _on_cat_rescued(cat_id: String, _node: Node3D) -> void:
	for b in _cat_badges:
		if b["id"] == cat_id:
			b["rescued"] = true
			b["pop"] = 1.0
	_canvas.queue_redraw()

func _on_all_rescued() -> void:
	_celebrate_time = 6.0

func _process(delta: float) -> void:
	var dirty := false
	if _blink_alpha > 0.0:
		_blink_alpha = maxf(0.0, _blink_alpha - delta * 4.2)
		dirty = true
	for b in _cat_badges:
		if b["pop"] > 0.0:
			b["pop"] = maxf(0.0, b["pop"] - delta * 2.5)
			dirty = true
	if _celebrate_time > 0.0:
		_celebrate_time = maxf(0.0, _celebrate_time - delta)
		dirty = true
	if dirty:
		_canvas.queue_redraw()

func _on_draw() -> void:
	var sz := _canvas.size
	var center := sz * 0.5
	var ink := Color(0.08, 0.06, 0.14, 0.92)

	# 1. Alien eyelid blink curve (purely organic subtle vignette)
	if _blink_alpha > 0.01:
		var lid_h := sin(_blink_alpha * PI) * sz.y * 0.24
		_canvas.draw_rect(Rect2(0, 0, sz.x, lid_h), Color(0.06, 0.05, 0.11, 0.72))
		_canvas.draw_rect(Rect2(0, sz.y - lid_h, sz.x, lid_h), Color(0.06, 0.05, 0.11, 0.72))

	# 2. Morphing Zero-Text Reticle
	match _reticle_mode:
		"grab":
			_canvas.draw_arc(center, 15.0, 0.0, TAU, 28, ink, 5.0)
			_canvas.draw_arc(center, 15.0, 0.0, TAU, 28, Color(0.36, 0.96, 1.0), 2.5)
			_canvas.draw_circle(center, 3.5, Color(1.0, 0.96, 0.65))
		"use":
			_canvas.draw_arc(center, 13.0, 0.0, TAU, 24, ink, 5.0)
			_canvas.draw_arc(center, 13.0, 0.0, TAU, 24, Color(1.0, 0.86, 0.24), 2.8)
			for i in range(4):
				var a := float(i) * PI * 0.5
				var p0 := center + Vector2(cos(a), sin(a)) * 10.0
				var p1 := center + Vector2(cos(a), sin(a)) * 18.0
				_canvas.draw_line(p0, p1, Color(1.0, 0.86, 0.24), 3.0)
		"pet":
			# Tiny heart icon reticle!
			var hcol := Color(1.0, 0.36, 0.54)
			_canvas.draw_circle(center + Vector2(-5.5, -3.0), 6.2, ink)
			_canvas.draw_circle(center + Vector2(5.5, -3.0), 6.2, ink)
			_canvas.draw_colored_polygon(PackedVector2Array([
				center + Vector2(-11.0, -1.0), center + Vector2(11.0, -1.0), center + Vector2(0, 12.0)
			]), ink)
			_canvas.draw_circle(center + Vector2(-5.0, -3.0), 4.6, hcol)
			_canvas.draw_circle(center + Vector2(5.0, -3.0), 4.6, hcol)
			_canvas.draw_colored_polygon(PackedVector2Array([
				center + Vector2(-9.0, -1.0), center + Vector2(9.0, -1.0), center + Vector2(0, 9.5)
			]), hcol)
		"laser":
			_canvas.draw_circle(center, 8.0, Color(1.0, 0.16, 0.20, 0.35))
			_canvas.draw_circle(center, 4.5, ink)
			_canvas.draw_circle(center, 3.0, Color(1.0, 0.18, 0.22))
		_:
			_canvas.draw_circle(center, 4.8, ink)
			_canvas.draw_circle(center, 2.8, Color(1.0, 0.99, 0.94))

	# 3. Top-left 6 Minimalist Cat-Head Silhouette Badges (ZERO numbers, ZERO text!)
	var start_x := 36.0
	var start_y := 38.0
	for i in range(_cat_badges.size()):
		var b := _cat_badges[i]
		var pos := Vector2(start_x + float(i) * 44.0, start_y)
		var sc := 1.0 + sin(b["pop"] * PI) * 0.42
		var fill_col: Color = b["color"] if b["rescued"] else Color(0.18, 0.17, 0.24, 0.58)
		var r := 13.0 * sc
		# Ears
		_canvas.draw_colored_polygon(PackedVector2Array([
			pos + Vector2(-r * 0.85, -r * 0.25),
			pos + Vector2(-r * 0.72, -r * 1.25),
			pos + Vector2(-r * 0.10, -r * 0.72),
		]), ink)
		_canvas.draw_colored_polygon(PackedVector2Array([
			pos + Vector2(r * 0.85, -r * 0.25),
			pos + Vector2(r * 0.72, -r * 1.25),
			pos + Vector2(r * 0.10, -r * 0.72),
		]), ink)
		# Head outline + fill
		_canvas.draw_circle(pos, r + 2.4, ink)
		_canvas.draw_circle(pos, r, fill_col)
		# Inner ears
		_canvas.draw_colored_polygon(PackedVector2Array([
			pos + Vector2(-r * 0.72, -r * 0.35),
			pos + Vector2(-r * 0.62, -r * 1.02),
			pos + Vector2(-r * 0.22, -r * 0.68),
		]), fill_col)
		_canvas.draw_colored_polygon(PackedVector2Array([
			pos + Vector2(r * 0.72, -r * 0.35),
			pos + Vector2(r * 0.62, -r * 1.02),
			pos + Vector2(r * 0.22, -r * 0.68),
		]), fill_col)
		# Cute dot eyes when rescued
		if b["rescued"]:
			_canvas.draw_circle(pos + Vector2(-4.2 * sc, -1.5 * sc), 2.1 * sc, ink)
			_canvas.draw_circle(pos + Vector2(4.2 * sc, -1.5 * sc), 2.1 * sc, ink)
			_canvas.draw_circle(pos + Vector2(0, 3.0 * sc), 1.8 * sc, Color(1.0, 0.55, 0.65))

	# 4. Laser Eye Active Subtle Corner Icon (bottom-right)
	if _laser_on:
		var lpos := Vector2(sz.x - 42.0, sz.y - 42.0)
		_canvas.draw_circle(lpos, 18.0, Color(1.0, 0.18, 0.22, 0.25))
		_canvas.draw_circle(lpos, 11.0, ink)
		_canvas.draw_circle(lpos, 8.0, Color(1.0, 0.18, 0.22))
		_canvas.draw_circle(lpos + Vector2(-2.5, -2.5), 2.5, Color.WHITE)
