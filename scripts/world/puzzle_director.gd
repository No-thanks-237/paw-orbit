extends Node3D
class_name PuzzleDirector
## Spawns and wires all 6 unique stray cat rescue puzzles, interactive props,
## glowing cables, PatrolBot, sewer water valves, counterweight bridge, and finale celebration.

var cats_by_id: Dictionary = {}
var doors_by_id: Dictionary = {}
var city_roam_points: Array[Vector3] = [
	Vector3(0.0, 0.4, 4.5),
	Vector3(-5.5, 0.4, 1.5),
	Vector3(5.5, 0.4, -4.0),
	Vector3(-14.0, 0.4, 2.0),
	Vector3(11.5, 0.4, -2.5),
	Vector3(15.5, 0.4, -14.5),
	Vector3(-3.5, 0.4, -8.0),
	Vector3(8.0, 0.4, 4.0),
]

static func get_cat_definitions() -> Array[Dictionary]:
	return [
		{
			"id": "marmalade",
			"role": "lounger",
			"primary": Color(0.96, 0.56, 0.20),
			"secondary": Color(1.0, 0.94, 0.82),
			"eyes": Color(0.28, 0.86, 0.44),
			"collar": Color(0.22, 0.72, 0.96),
			"pitch": 0.95,
			"fluffy": false,
			"start_pos": Vector3(18.5, 0.35, 2.0),
			"initially_unlocked": false,
		},
		{
			"id": "shadow",
			"role": "scout",
			"primary": Color(0.15, 0.14, 0.22),
			"secondary": Color(0.26, 0.24, 0.34),
			"eyes": Color(1.0, 0.80, 0.16),
			"collar": Color(0.98, 0.30, 0.42),
			"pitch": 1.12,
			"fluffy": false,
			"start_pos": Vector3(-19.5, 4.55, 6.4),
			"initially_unlocked": false,
			"trapped_chase_laser": true,
			"leash_radius": 4.4,
		},
		{
			"id": "calico",
			"role": "diva",
			"primary": Color(0.99, 0.95, 0.88),
			"secondary": Color(0.95, 0.50, 0.20),
			"eyes": Color(0.26, 0.76, 0.94),
			"collar": Color(0.96, 0.44, 0.76),
			"pitch": 1.22,
			"fluffy": false,
			"start_pos": Vector3(1.5, 8.75, -15.5),
			"initially_unlocked": true,
		},
		{
			"id": "biscuit",
			"role": "pathfinder",
			"primary": Color(0.20, 0.22, 0.30),
			"secondary": Color(0.99, 0.98, 0.96),
			"eyes": Color(0.46, 0.90, 0.36),
			"collar": Color(0.98, 0.78, 0.18),
			"pitch": 0.88,
			"fluffy": false,
			"start_pos": Vector3(0.0, -3.45, 12.5),
			"initially_unlocked": false,
		},
		{
			"id": "luna",
			"role": "acrobat",
			"primary": Color(0.94, 0.87, 0.74),
			"secondary": Color(0.36, 0.26, 0.22),
			"eyes": Color(0.22, 0.66, 1.0),
			"collar": Color(0.64, 0.36, 0.98),
			"pitch": 1.18,
			"fluffy": false,
			"start_pos": Vector3(24.5, 0.35, -22.5),
			"initially_unlocked": false,
		},
		{
			"id": "nimbus",
			"role": "cloud",
			"primary": Color(0.70, 0.74, 0.82),
			"secondary": Color(0.96, 0.97, 0.99),
			"eyes": Color(0.98, 0.74, 0.26),
			"collar": Color(0.26, 0.94, 0.62),
			"pitch": 0.84,
			"fluffy": true,
			"start_pos": Vector3(-0.8, 12.55, -21.7),
			"initially_unlocked": false,
		},
	]

func build_puzzles(city: CityBuilder, cat_defs: Array[Dictionary]) -> void:
	# Spawn all 6 stray cats with their sanctuary cushions & city roam points
	for i in range(cat_defs.size()):
		var cfg := cat_defs[i].duplicate()
		cfg["sanctuary_pos"] = city.sanctuary_positions[i] if i < city.sanctuary_positions.size() else Vector3(0, 0.6, 0)
		cfg["roam_points"] = city_roam_points
		var cat := StrayCat.new()
		cat.name = "Cat_" + cfg["id"]
		add_child(cat)
		cat.setup(cfg)
		cats_by_id[cfg["id"]] = cat

	_setup_puzzle_1_marmalade(city)
	_setup_puzzle_2_shadow()
	_setup_puzzle_3_mochi()
	_setup_puzzle_4_biscuit(city)
	_setup_puzzle_5_luna()
	_setup_puzzle_6_nimbus(city)
	_spawn_sandbox_toys(city)

	GameManager.all_cats_rescued.connect(_spawn_finale_celebration)

func _spawn_prop(kind: String, pos: Vector3, city: CityBuilder = null, rot_y: float = 0.0) -> GrabbableProp:
	var p := GrabbableProp.new()
	add_child(p)
	p.setup(kind, pos, rot_y)
	if city != null:
		p.set_water_level_getter(Callable(city, "get_sewer_water_y"))
	return p

func _add_cable(points: Array[Vector3], col: Color) -> PowerCable:
	var c := PowerCable.new()
	add_child(c)
	c.setup(points, col)
	return c

func _setup_puzzle_1_marmalade(city: CityBuilder) -> void:
	# Barred Shed Gate at X=15, Z=2.0 -> opened by Dumpster Lever at (18.5, 2.0, -2.5)
	var gate := PoweredDoor.new()
	add_child(gate)
	gate.setup(
		Vector3(15.0, 0.0, 2.0),
		Vector3(2.8, 2.8, 0.24),
		Vector3(0, 2.85, 0),
		["shed_lever"],
		Color(0.28, 0.34, 0.44),
		PI * 0.5,
		true,
		true
	)
	doors_by_id["marmalade_gate"] = gate

	var lever := ComicLever.new()
	add_child(lever)
	lever.setup(Vector3(18.5, 2.0, -2.5), 0.0, false)

	var cable := _add_cable([
		Vector3(18.5, 2.1, -2.5),
		Vector3(15.0, 2.1, -2.5),
		Vector3(15.0, 3.0, 2.0),
	], Color(1.0, 0.62, 0.16))
	lever.add_cable(cable)

	lever.toggled.connect(func(on: bool):
		gate.set_input("shed_lever", on)
	)
	gate.opened_changed.connect(func(is_open: bool):
		if is_open and cats_by_id.has("marmalade"):
			(cats_by_id["marmalade"] as StrayCat).unlock_rescue()
	)

	# Fresh fish props on the Fish Market Stall + helper crate near dumpster
	_spawn_prop("fish", Vector3(12.5, 1.35, -5.5), city, 0.2)
	_spawn_prop("fish", Vector3(13.6, 1.35, -5.5), city, -0.3)
	_spawn_prop("fish", Vector3(14.6, 1.35, -5.5), city, 0.5)
	_spawn_prop("crate", Vector3(13.8, 0.6, -1.8), city)

func _setup_puzzle_2_shadow() -> void:
	# 2nd-Floor Café Glass Storage Door at (-15.2, 4.2, 6.0)
	# Needs: BatterySocket outside (-14.95, 5.2, 3.6) + Interior PressurePlate (-18.5, 4.2, 4.8)
	var door := PoweredDoor.new()
	add_child(door)
	door.setup(
		Vector3(-15.2, 4.2, 6.0),
		Vector3(2.4, 2.8, 0.22),
		Vector3(0, 2.7, 0),
		["cafe_battery", "inner_plate"],
		Color(0.24, 0.58, 0.72),
		PI * 0.5,
		false,
		true
	)
	doors_by_id["shadow_door"] = door

	var socket := BatterySocket.new()
	add_child(socket)
	socket.setup(Vector3(-14.92, 5.25, 3.5), PI * 0.5)
	var cable_bat := _add_cable([
		Vector3(-14.92, 5.25, 3.5),
		Vector3(-14.92, 7.15, 3.5),
		Vector3(-14.92, 7.15, 5.8),
	], Color(0.24, 0.98, 0.62))
	socket.add_cable(cable_bat)
	socket.powered_changed.connect(func(on: bool):
		door.set_input("cafe_battery", on)
	)

	# Battery cell hidden behind downstairs Café counter!
	_spawn_prop("battery", Vector3(-18.0, 0.55, 7.6))

	# Interior Pressure Plate inside Shadow's glass room (guide Shadow onto it with Red Laser Eye OR tuck through cat-vent!)
	var plate := PressurePlate.new()
	add_child(plate)
	plate.setup(Vector3(-18.5, 4.2, 4.8), 0.85, Vector2(1.6, 1.6))
	var cable_plate := _add_cable([
		Vector3(-18.5, 4.28, 4.8),
		Vector3(-15.35, 4.28, 4.8),
		Vector3(-15.35, 7.15, 6.2),
	], Color(1.0, 0.58, 0.20))
	plate.add_cable(cable_plate)
	plate.state_changed.connect(func(on: bool):
		door.set_input("inner_plate", on)
	)

	door.opened_changed.connect(func(is_open: bool):
		if is_open and cats_by_id.has("shadow"):
			(cats_by_id["shadow"] as StrayCat).unlock_rescue()
	)

func _setup_puzzle_3_mochi() -> void:
	# Wooden Plank lying on Café Roof ready to bridge gap to Apartment A Roof!
	_spawn_prop("plank", Vector3(-16.5, 8.65, -5.2), null, PI * 0.5)
	# Also a second spare plank on Apartment A Roof
	_spawn_prop("plank", Vector3(-16.5, 8.65, -13.0), null, 0.0)

	# Rooftop Counterweight Drawbridge spanning from Apt A Roof (-10.0, 8.4, -16.5) -> Greenhouse Roof (-3.6, 8.4, -16.5)!
	var bridge := CounterweightBridge.new()
	add_child(bridge)
	bridge.setup(
		Vector3(-10.0, 8.42, -16.5),
		6.4,
		2.5,
		Vector3(-2.5, 0.0, 2.8),
		1.6,
		0.0
	)
	# Heavy crates on Apt A Roof to drop into the golden counterweight basket (or use a rescued cat!)
	_spawn_prop("crate", Vector3(-14.6, 9.0, -14.8))
	_spawn_prop("crate", Vector3(-15.2, 9.0, -18.5))

func _setup_puzzle_4_biscuit(city: CityBuilder) -> void:
	# Floating wooden raft crate bobbing in the flooded sewer canal!
	_spawn_prop("crate", Vector3(5.2, -2.9, 12.5), city)
	_spawn_prop("plank", Vector3(6.8, -2.9, 10.2), city, 0.3)

	# Red Drain Valve on East Sewer Walkway -> drains water so Biscuit's island is dry & unlocks Biscuit!
	var valve := PipeValve.new()
	add_child(valve)
	valve.setup(Vector3(9.5, -2.55, 17.55), PI, Color(0.96, 0.26, 0.24), false)

	var cable := _add_cable([
		Vector3(9.5, -2.55, 17.6),
		Vector3(9.5, -4.6, 17.6),
		Vector3(3.0, -4.6, 17.6),
		Vector3(3.0, -4.6, 12.5),
	], Color(0.24, 0.88, 1.0))
	valve.add_cable(cable)

	valve.valve_changed.connect(func(is_open: bool):
		city.set_sewer_water_level(-4.92 if is_open else -3.15)
		if is_open and cats_by_id.has("biscuit"):
			(cats_by_id["biscuit"] as StrayCat).unlock_rescue()
	)

func _setup_puzzle_5_luna() -> void:
	# Patrol-Bot roaming the Construction Courtyard (can be distracted by Mochi/yarn OR disabled by grabbing its back battery!)
	var bot := PatrolBot.new()
	add_child(bot)
	bot.setup([
		Vector3(16.0, 0.05, -13.5),
		Vector3(24.0, 0.05, -13.5),
		Vector3(24.0, 0.05, -17.5),
		Vector3(16.0, 0.05, -17.5),
	], self)

	# Luna's Barred Construction Pen Door at (21.5, 0.0, -22.6)
	var gate := PoweredDoor.new()
	add_child(gate)
	gate.setup(
		Vector3(21.5, 0.0, -22.6),
		Vector3(2.8, 3.2, 0.24),
		Vector3(0, 3.2, 0),
		["yard_plate", "crane_lever"],
		Color(0.95, 0.72, 0.18),
		PI * 0.5,
		true,
		true
	)
	doors_by_id["luna_gate"] = gate

	# Input 1: Courtyard PressurePlate at (17.2, 0.0, -17.5)
	var plate := PressurePlate.new()
	add_child(plate)
	plate.setup(Vector3(17.2, 0.0, -17.5), 0.9, Vector2(1.7, 1.7))
	var cable_p := _add_cable([
		Vector3(17.2, 0.08, -17.5),
		Vector3(21.2, 0.08, -17.5),
		Vector3(21.2, 3.4, -22.3),
	], Color(1.0, 0.64, 0.18))
	plate.add_cable(cable_p)
	plate.state_changed.connect(func(on: bool):
		gate.set_input("yard_plate", on)
	)

	# Input 2: Scaffolding Crane Lever at (15.5, 3.6, -24.2)
	var lever := ComicLever.new()
	add_child(lever)
	lever.setup(Vector3(15.5, 3.6, -24.2), 0.0, false)
	var cable_l := _add_cable([
		Vector3(15.5, 3.7, -24.2),
		Vector3(21.2, 3.7, -24.2),
		Vector3(21.2, 3.4, -22.9),
	], Color(0.28, 0.96, 0.54))
	lever.add_cable(cable_l)
	lever.toggled.connect(func(on: bool):
		gate.set_input("crane_lever", on)
	)

	gate.opened_changed.connect(func(is_open: bool):
		if is_open and cats_by_id.has("luna"):
			(cats_by_id["luna"] as StrayCat).unlock_rescue()
	)

	# Helper crates & yarn ball in Construction Courtyard
	_spawn_prop("crate", Vector3(14.5, 0.6, -12.2))
	_spawn_prop("yarn", Vector3(19.5, 0.4, -12.0))

func _setup_puzzle_6_nimbus(_city: CityBuilder) -> void:
	# Grand Glass Sky-Conservatory Door at (2.6, 12.2, -21.7) driven by 3 city-wide cables!
	var door := PoweredDoor.new()
	add_child(door)
	door.setup(
		Vector3(2.6, 12.2, -21.7),
		Vector3(2.6, 3.2, 0.24),
		Vector3(0, 3.2, 0),
		["sewer_pump", "balcony_vent", "roof_pad"],
		Color(0.98, 0.78, 0.26),
		PI * 0.5,
		false,
		true
	)
	doors_by_id["nimbus_door"] = door

	# Cable 1 (YELLOW): Deep Underground Sewer Pump Valve at (16.5, -3.5, 2.15)
	var pump_valve := PipeValve.new()
	add_child(pump_valve)
	pump_valve.setup(Vector3(16.5, -3.45, 2.2), 0.0, Color(0.98, 0.84, 0.16), false)
	var cable_yellow := _add_cable([
		Vector3(16.5, -3.45, 2.2),
		Vector3(16.5, -0.3, 2.2),
		Vector3(9.2, 0.1, -12.0),
		Vector3(9.2, 12.4, -12.0),
		Vector3(9.2, 12.4, -21.2),
		Vector3(2.8, 15.6, -21.2),
	], Color(1.0, 0.88, 0.20))
	pump_valve.add_cable(cable_yellow)
	pump_valve.valve_changed.connect(func(on: bool):
		door.set_input("sewer_pump", on)
	)

	# Cable 2 (BLUE): 2nd-Floor Apartment Balcony Cat-Vent Lever at (-8.1, 4.2, -14.8)
	var vent_lever := ComicLever.new()
	add_child(vent_lever)
	vent_lever.setup(Vector3(-8.1, 4.2, -14.8), 0.0, false)
	var cable_blue := _add_cable([
		Vector3(-8.1, 4.35, -14.8),
		Vector3(-4.2, 4.35, -14.8),
		Vector3(-4.2, 12.6, -14.8),
		Vector3(-4.2, 15.6, -21.7),
		Vector3(2.6, 15.6, -21.7),
	], Color(0.24, 0.72, 1.0))
	vent_lever.add_cable(cable_blue)
	vent_lever.toggled.connect(func(on: bool):
		door.set_input("balcony_vent", on)
	)

	# Cable 3 (GREEN): Dual-Weight Rooftop Pressure Plate outside Conservatory at (5.0, 12.2, -21.7)
	var roof_plate := PressurePlate.new()
	add_child(roof_plate)
	roof_plate.setup(Vector3(5.0, 12.2, -21.7), 1.65, Vector2(2.0, 2.0))
	var cable_green := _add_cable([
		Vector3(5.0, 12.28, -21.7),
		Vector3(2.8, 12.28, -21.7),
		Vector3(2.8, 15.6, -22.2),
	], Color(0.24, 0.98, 0.52))
	roof_plate.add_cable(cable_green)
	roof_plate.state_changed.connect(func(on: bool):
		door.set_input("roof_pad", on)
	)

	# Rooftop crate on Greenhouse Deck ready to carry up the ramp onto the dual plate (or bring a cat!)
	_spawn_prop("crate", Vector3(5.2, 9.0, -14.2))

	door.opened_changed.connect(func(is_open: bool):
		if is_open and cats_by_id.has("nimbus"):
			(cats_by_id["nimbus"] as StrayCat).unlock_rescue()
	)

func _spawn_sandbox_toys(city: CityBuilder) -> void:
	# Playful interactive props scattered around Plaza & Café for cats to bat and players to toss!
	_spawn_prop("yarn", Vector3(-3.2, 0.4, 4.8), city)
	_spawn_prop("yarn", Vector3(4.5, 0.4, 2.5), city)
	_spawn_prop("can", Vector3(-15.5, 1.35, 5.5), city)
	_spawn_prop("can", Vector3(-16.2, 1.35, 5.5), city)
	_spawn_prop("can", Vector3(-8.4, 1.15, -4.5), city)
	_spawn_prop("fish", Vector3(-15.0, 1.35, 5.4), city)

func _spawn_finale_celebration() -> void:
	# Vibrant 3D comic celebration confetti & floating glowing stars above Central Fountain (ZERO text!)
	var colors := [
		Color(1.0, 0.32, 0.48),
		Color(1.0, 0.84, 0.20),
		Color(0.26, 0.94, 0.62),
		Color(0.32, 0.76, 1.0),
		Color(0.98, 0.56, 0.22),
	]
	for i in range(36):
		var star := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.34, 0.34, 0.34)
		star.mesh = sm
		var c: Color = colors[i % colors.size()]
		star.material_override = ComicMaterials.make_toon(c, 0.015, null, Vector2.ONE, c, 2.0)
		var ang := randf() * TAU
		var rad := randf_range(1.2, 5.8)
		star.position = Vector3(cos(ang) * rad, 4.2, -1.0 + sin(ang) * rad)
		add_child(star)
		var tw := star.create_tween().set_loops(4)
		tw.set_parallel(true)
		tw.tween_property(star, "position:y", randf_range(6.8, 10.5), randf_range(1.2, 2.2)).set_ease(Tween.EASE_OUT)
		tw.tween_property(star, "rotation_degrees", Vector3(360, 540, 180), 2.0)
		tw.chain().tween_property(star, "position:y", 3.6, 1.6).set_ease(Tween.EASE_IN)
