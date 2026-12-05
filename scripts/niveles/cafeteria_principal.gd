extends Node3D

const BARISTA_SCENE: PackedScene = preload("res://scenes/entidades/barista.tscn")
const STATION_SCENE: PackedScene = preload("res://scenes/entidades/estacion_trabajo.tscn")
const CUSTOMER_SCENE: PackedScene = preload("res://scenes/entidades/cliente.tscn")
const HUD_SCENE: PackedScene = preload("res://scenes/ui/hud_cafeteria.tscn")

var _customer_timer: float = 0.0
var _spawned_customers: int = 0
var _reserved_seats: Dictionary = {}
var _terrace_barrier: MeshInstance3D
var _interior_tables: Array[Node3D] = []
var _terrace_tables: Array[Node3D] = []
var _cafe_stations: Array[Node3D] = []
var _terrace_decoration: Array[Node3D] = []
var _terrace_colliders: Array[Dictionary] = []
var _terrace_tiles: Array[MeshInstance3D] = []
var _petal_emitters: Array[GPUParticles3D] = []
var _lantern_meshes: Array[MeshInstance3D] = []
var _lantern_lights: Array[OmniLight3D] = []
var _sky_stars: Array[MeshInstance3D] = []
var _garden_ground: MeshInstance3D
var _terrace_floor: MeshInstance3D
var _environment: Environment
var _sunlight: DirectionalLight3D
var _building_terrace_decoration: bool = false
var _interior_seats: Array[Vector3] = [
	Vector3(-5.5, 0.0, 1.0), Vector3(-2.5, 0.0, 1.0),
	Vector3(-1.5, 0.0, 1.0), Vector3(1.5, 0.0, 1.0),
	Vector3(2.5, 0.0, 1.0), Vector3(5.5, 0.0, 1.0),
	Vector3(-5.5, 0.0, 4.0), Vector3(-2.5, 0.0, 4.0)
]
var _terrace_seats: Array[Vector3] = [
	Vector3(-5.5, 0.0, 10.0), Vector3(-2.5, 0.0, 10.0),
	Vector3(-1.5, 0.0, 10.0), Vector3(1.5, 0.0, 10.0),
	Vector3(2.5, 0.0, 10.0), Vector3(5.5, 0.0, 10.0),
	Vector3(-5.5, 0.0, 14.0), Vector3(-2.5, 0.0, 14.0),
	Vector3(2.5, 0.0, 14.0), Vector3(5.5, 0.0, 14.0)
]


func _ready() -> void:
	_build_environment()
	_build_cafe()
	_spawn_barista()
	_add_child_instance(HUD_SCENE, Vector3.ZERO)
	CafeManager.day_started.connect(_on_day_started)
	CafeManager.shift_finished.connect(_clear_customers)
	_apply_level_visuals()


func _process(delta: float) -> void:
	if not CafeManager.shift_is_active:
		return
	_customer_timer += delta
	var max_customers: int = int(CafeManager.get_level().get("max_customers", 4))
	if _customer_timer >= float(CafeManager.get_level().get("spawn_interval", 9.0)) and _get_active_customer_count() < max_customers:
		_customer_timer = 0.0
		var arrivals: int = int(CafeManager.get_level().get("customers_per_arrival", 1))
		for _arrival: int in range(arrivals):
			if _get_active_customer_count() >= max_customers:
				break
			_spawn_customer()


func _build_environment() -> void:
	var world_environment: WorldEnvironment = WorldEnvironment.new()
	_environment = Environment.new()
	_environment.background_mode = Environment.BG_COLOR
	_environment.background_color = Color(0.69, 0.80, 0.75)
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.ambient_light_color = Color(0.74, 0.81, 0.77)
	_environment.ambient_light_energy = 0.62
	_environment.ssao_enabled = true
	_environment.ssao_radius = 1.5
	_environment.ssao_intensity = 0.5
	_environment.glow_enabled = true
	_environment.glow_intensity = 0.25
	_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_environment.environment = _environment
	add_child(world_environment)
	_sunlight = DirectionalLight3D.new()
	_sunlight.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	_sunlight.light_color = Color(1.0, 0.87, 0.72)
	_sunlight.light_energy = 1.0
	_sunlight.shadow_enabled = true
	add_child(_sunlight)
	var camera: Camera3D = Camera3D.new()
	camera.position = Vector3(12.5, 15.0, 22.5)
	camera.fov = 45.0
	add_child(camera)
	camera.look_at(Vector3(0.0, 1.5, 4.5))
	camera.current = true


func _build_cafe() -> void:
	_garden_ground = _add_box("GardenGround", Vector3(0, -0.45, 5), Vector3(100, 0.3, 100), Color("#A9C3AD"), true, 1.0)
	_add_box("InteriorFloor", Vector3(0, -0.15, 0), Vector3(16, 0.3, 14), Color(0.36, 0.21, 0.14), true, 0.7)
	_terrace_floor = _add_box("TerraceFloor", Vector3(0, -0.15, 12), Vector3(16, 0.3, 10), Color(0.57, 0.62, 0.54), true, 0.8)
	_terrace_decoration.append(_terrace_floor)
	var terrace_floor_body: StaticBody3D = get_node_or_null("TerraceFloorCollision") as StaticBody3D
	if terrace_floor_body != null:
		_terrace_colliders.append({"body": terrace_floor_body, "layer": 1})
	_add_floor_details()
	_add_back_wall_with_windows()
	_add_side_wall_with_windows(-8.0)
	_add_side_wall_with_windows(8.0)
	_add_cafe_roof()
	_add_front_facade()
	_add_background_blossoms()
	for table_position: Vector3 in [Vector3(-4, 0, 1), Vector3(0, 0, 1), Vector3(4, 0, 1), Vector3(-4, 0, 4)]:
		_add_table(table_position, false)
	for terrace_table: Vector3 in [Vector3(-4, 0, 10), Vector3(0, 0, 10), Vector3(4, 0, 10), Vector3(-4, 0, 14), Vector3(4, 0, 14)]:
		_add_table(terrace_table, true)
	_building_terrace_decoration = true
	_add_terrace_rails()
	_building_terrace_decoration = false
	_add_lanterns()
	_add_starry_sky()
	_add_cafe_stations()
	_create_navigation_region()


func _add_table(at: Vector3, terrace: bool) -> void:
	var table: Node3D = Node3D.new()
	table.name = "TerraceTable" if terrace else "InteriorTable"
	table.position = at
	add_child(table)
	if terrace:
		_terrace_tables.append(table)
	else:
		_interior_tables.append(table)
	var table_color: Color = Color(0.45, 0.27, 0.17) if not terrace else Color(0.48, 0.73, 0.69)
	_add_box("TableTop", Vector3(0, 0.85, 0), Vector3(2.2, 0.15, 1.2), table_color, true, 0.7, 2, table)
	for leg_offset: Vector3 in [Vector3(-0.8, 0.4, -0.4), Vector3(0.8, 0.4, -0.4), Vector3(-0.8, 0.4, 0.4), Vector3(0.8, 0.4, 0.4)]:
		_add_box("TableLeg", leg_offset, Vector3(0.12, 0.8, 0.12), table_color.darkened(0.2), false, 0.7, 1, table)
	if terrace:
		for seat_offset: Vector3 in [Vector3(-1.5, 0.45, 0), Vector3(1.5, 0.45, 0)]:
			_add_box("PinkSeat", seat_offset, Vector3(0.65, 0.8, 0.65), Color(0.96, 0.65, 0.73), true, 0.7, 2, table)
	else:
		for seat_offset: Vector3 in [Vector3(-1.5, 0.3, 0), Vector3(1.5, 0.3, 0)]:
			_add_box("WoodBench", seat_offset, Vector3(0.6, 0.55, 1.0), table_color.darkened(0.15), true, 0.7, 2, table)
	_add_sphere("TableVase", Vector3(0, 0.98, 0), 0.11, Color("#77A982"), table)
	for petal_offset: Vector3 in [Vector3(-0.09, 1.05, 0), Vector3(0.09, 1.05, 0), Vector3(0, 1.14, 0)]:
		_add_sphere("TableBlossom", petal_offset, 0.09, Color("#ECA9B7"), table)


func _add_terrace_rails() -> void:
	for x: float in [-7.5, -5.0, -2.5, 0.0, 2.5, 5.0, 7.5]:
		_add_box("MintPost", Vector3(x, 0.85, 17.0), Vector3(0.18, 1.7, 0.18), Color("#76C7C0"), true, 0.7, 2)
	_add_box("MintRail", Vector3(0, 1.45, 17.0), Vector3(16, 0.18, 0.18), Color("#76C7C0"), true, 0.7, 2)
	for z: float in [9.0, 11.0, 13.0, 15.0, 17.0]:
		for x: float in [-7.5, 7.5]:
			_add_box("MintSidePost", Vector3(x, 0.85, z), Vector3(0.18, 1.7, 0.18), Color("#76C7C0"), true, 0.7, 2)
	for x: float in [-7.5, 7.5]:
		_add_box("MintSideRail", Vector3(x, 1.45, 13.0), Vector3(0.18, 0.18, 8.0), Color("#76C7C0"), true, 0.7, 2)
	for x: float in [-7.0, 7.0]:
		_add_box("TurquoisePot", Vector3(x, 0.45, 15.5), Vector3(0.8, 0.9, 0.8), Color("#76C7C0"), false)
		_add_box("CherryTree", Vector3(x, 2.1, 15.5), Vector3(0.3, 3.0, 0.3), Color(0.39, 0.25, 0.18), false)
		var blossom_center: Vector3 = Vector3(x, 3.35, 15.5)
		for blossom_offset: Vector3 in [
			Vector3(-0.35, 0.0, 0.0), Vector3(0.35, 0.0, 0.0),
			Vector3(0.0, 0.35, 0.0), Vector3(0.0, 0.0, -0.3),
			Vector3(0.0, 0.0, 0.3), Vector3(0.0, -0.15, 0.0)
		]:
			_add_sphere("SakuraBlossom", blossom_center + blossom_offset, 0.4, Color(0.95, 0.62, 0.74))
		_add_petals(blossom_center)
	_building_terrace_decoration = false
	_terrace_barrier = _add_box("TerraceBarrier", Vector3(0, 1.0, 7.0), Vector3(2.2, 2.0, 0.18), Color("#76C7C0"), true)


func _add_windows() -> void:
	for x: float in [-5.0, -2.5, 0.0, 2.5, 5.0]:
		_add_box("WindowGlass", Vector3(x, 2.0, -6.75), Vector3(2.1, 1.8, 0.04), Color(0.70, 0.88, 0.90, 0.45), false)
		_add_box("WindowMullionV", Vector3(x, 2.0, -6.7), Vector3(0.06, 1.9, 0.08), Color(0.35, 0.22, 0.15), false)
		_add_box("WindowMullionH", Vector3(x, 2.0, -6.7), Vector3(2.1, 0.06, 0.08), Color(0.35, 0.22, 0.15), false)


func _add_back_wall_with_windows() -> void:
	var cream: Color = Color(0.94, 0.86, 0.72)
	_add_box("BackWallLower", Vector3(0, 0.5, -7.0), Vector3(16, 1.0, 0.35), cream, true)
	_add_box("BackWallUpper", Vector3(0, 3.5, -7.0), Vector3(16, 1.0, 0.35), cream, true)
	for x: float in [-7.0, -3.75, -1.25, 1.25, 3.75, 7.0]:
		var width: float = 1.9 if absf(x) == 7.0 else 0.4
		_add_box("BackWallPier", Vector3(x, 2.0, -7.0), Vector3(width, 2.0, 0.35), cream, true)
	_add_windows()


func _add_side_wall_with_windows(at_x: float) -> void:
	var cream: Color = Color(0.94, 0.86, 0.72)
	var frame: Color = Color(0.35, 0.22, 0.15)
	_add_box("SideWallLower", Vector3(at_x, 0.5, 0), Vector3(0.35, 1.0, 14.0), cream, true)
	_add_box("SideWallUpper", Vector3(at_x, 3.5, 0), Vector3(0.35, 1.0, 14.0), cream, true)
	for z: float in [-6.5, -3.25, 0.0, 3.25, 6.5]:
		_add_box("SideWallPier", Vector3(at_x, 2.0, z), Vector3(0.35, 2.0, 0.45), cream, true)
	for z: float in [-4.85, -1.6, 1.6, 4.85]:
		_add_box("SideWindowGlass", Vector3(at_x, 2.0, z), Vector3(0.04, 1.8, 2.65), Color(0.70, 0.88, 0.90, 0.38), true)
		_add_box("SideWindowMullionV", Vector3(at_x, 2.0, z), Vector3(0.08, 1.9, 0.07), frame, false)
		_add_box("SideWindowMullionH", Vector3(at_x, 2.0, z), Vector3(0.08, 0.07, 2.7), frame, false)


func _add_cafe_roof() -> void:
	var wood: Color = Color(0.30, 0.16, 0.10)
	_add_box("FrontBeam", Vector3(0, 4.0, 0.5), Vector3(16, 0.3, 0.35), wood, false)
	_add_box("BackBeam", Vector3(0, 4.0, -6.8), Vector3(16, 0.3, 0.35), wood, false)
	_add_box("LeftEave", Vector3(-7.8, 4.0, -3.15), Vector3(0.3, 0.3, 7.65), wood, false)
	_add_box("RightEave", Vector3(7.8, 4.0, -3.15), Vector3(0.3, 0.3, 7.65), wood, false)
	for beam_x: float in [-7.0, -3.5, 0.0, 3.5, 7.0]:
		_add_box("WoodBeam", Vector3(beam_x, 4.05, -3.15), Vector3(0.25, 0.25, 7.65), wood, false)
	for pane_x: float in [-5.25, -1.75, 1.75, 5.25]:
		var pane: MeshInstance3D = _add_box("GlassRoofPane", Vector3(pane_x, 3.98, -3.15), Vector3(3.2, 0.08, 7.25), Color(0.70, 0.85, 0.79, 0.16), false, 0.3)
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_front_facade() -> void:
	var wood: Color = Color(0.34, 0.19, 0.12)
	var cream: Color = Color(0.94, 0.86, 0.72)
	for x: float in [-7.7, -2.0, 2.0, 7.7]:
		_add_box("FrontTimberPost", Vector3(x, 2.0, 6.8), Vector3(0.32, 4.0, 0.4), wood, true)
	for x: float in [-5.0, 5.0]:
		_add_box("FrontSill", Vector3(x, 0.5, 6.8), Vector3(5.1, 1.0, 0.34), cream, true)
		_add_box("FrontWindowGlass", Vector3(x, 2.15, 6.8), Vector3(5.0, 2.3, 0.05), Color(0.70, 0.88, 0.90, 0.24), false)
		for mullion_x: float in [x - 1.65, x, x + 1.65]:
			_add_box("FrontWindowMullion", Vector3(mullion_x, 2.15, 6.75), Vector3(0.08, 2.3, 0.12), wood, false)
		_add_box("FrontWindowRail", Vector3(x, 2.1, 6.75), Vector3(5.0, 0.08, 0.12), wood, false)
	_add_box("CafeSignBoard", Vector3(0, 3.45, -6.76), Vector3(3.2, 0.64, 0.14), wood, false)
	var sign_text: Label3D = Label3D.new()
	sign_text.name = "CafeSignText"
	sign_text.text = "SAKURA CAFE"
	sign_text.position = Vector3(0, 3.45, -6.65)
	sign_text.font_size = 30
	sign_text.outline_size = 5
	sign_text.modulate = Color("#F7DEB8")
	add_child(sign_text)


func _add_background_blossoms() -> void:
	for x: float in [-9.0, -5.0, 0.0, 5.0, 9.0]:
		_add_box("GardenTreeTrunk", Vector3(x, 2.0, -9.0), Vector3(0.28, 4.6, 0.28), Color("#704735"), false)
		_add_box("GardenTreeBranch", Vector3(x, 3.8, -9.0), Vector3(1.0, 0.16, 0.16), Color("#704735"), false)
		var center: Vector3 = Vector3(x, 4.75, -9.0)
		_add_sphere("BackgroundSakura", center, 0.7, Color("#ECA9B7"))
		_add_sphere("BackgroundSakura", center + Vector3(0.5, 0.12, 0.0), 0.5, Color("#F3C1C9"))
		_add_sphere("BackgroundSakura", center + Vector3(-0.5, 0.08, 0.0), 0.48, Color("#F3C1C9"))


func _add_floor_details() -> void:
	var wood_tones: Array[Color] = [
		Color("#895337"), Color("#9C6240"), Color("#A56B48"), Color("#825037")
	]
	for row: int in range(27):
		var plank: Color = wood_tones[row % wood_tones.size()]
		_add_box("WoodFloorboard", Vector3(0, 0.008, -6.75 + float(row) * 0.5), Vector3(15.96, 0.035, 0.47), plank, false, 0.82)
	for row: int in range(5):
		for column: int in range(4):
			var offset_x: float = -6.0 + float(column) * 4.0 + (2.0 if row % 2 == 1 else 0.0)
			if offset_x > 7.0:
				continue
			var tile_color: Color = Color("#D1D0B9") if (row + column) % 2 == 0 else Color("#C7C7AF")
			var tile: MeshInstance3D = _add_box("TerraceStoneTile", Vector3(offset_x, 0.012, 8.0 + float(row) * 1.8), Vector3(3.75, 0.04, 1.72), tile_color, false, 0.9)
			_terrace_tiles.append(tile)
			_terrace_decoration.append(tile)


func _add_lanterns() -> void:
	for x: float in [-4.5, 0.0, 4.5]:
		var lantern: MeshInstance3D = _add_sphere("PinkLantern", Vector3(x, 3.0, -1.5), 0.42, Color(0.97, 0.67, 0.78))
		lantern.scale = Vector3(0.8, 1.3, 0.8)
		lantern.visible = false
		_lantern_meshes.append(lantern)
		var light: OmniLight3D = OmniLight3D.new()
		light.position = Vector3(x, 2.8, -1.5)
		light.light_color = Color(1.0, 0.66, 0.55)
		light.light_energy = 0.7
		light.omni_range = 5.0
		light.visible = false
		_lantern_lights.append(light)
		add_child(light)


func _add_starry_sky() -> void:
	for index: int in range(64):
		var star_position: Vector3 = Vector3(
			-28.0 + fmod(float(index) * 7.31, 56.0),
			8.0 + fmod(float(index) * 3.17, 12.0),
			-18.0 - fmod(float(index) * 4.03, 14.0)
		)
		var star: MeshInstance3D = _add_sphere("NightStar", star_position, 0.055, Color("#FFF3D1"))
		var star_material: StandardMaterial3D = star.material_override as StandardMaterial3D
		star_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		star_material.emission_enabled = true
		star_material.emission = Color("#FFF3D1")
		star.visible = false
		_sky_stars.append(star)
	var moon: MeshInstance3D = _add_sphere("NightMoon", Vector3(-12.0, 18.0, -24.0), 1.15, Color("#FFE6C9"))
	var moon_material: StandardMaterial3D = moon.material_override as StandardMaterial3D
	moon_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	moon_material.emission_enabled = true
	moon_material.emission = Color("#F7CFA8")
	moon.visible = false
	_sky_stars.append(moon)


func _add_cafe_stations() -> void:
	_add_box("Counter", Vector3(0, 0.5, -4.8), Vector3(15.5, 1.0, 1.4), Color(0.45, 0.27, 0.17), true, 0.7, 2)
	_create_station("Granos", StationModeProvider, &"grano_cafe", &"", &"", Vector3(-4.0, 1.0, -4.8))
	_create_station("Leche", StationModeProvider, &"leche", &"", &"", Vector3(-2.2, 1.0, -4.8))
	_create_station("Croissants", StationModeProvider, &"croissant", &"", &"", Vector3(-0.4, 1.0, -4.8))
	_create_station("Jarabe Sakura", StationModeProvider, &"jarabe_sakura", &"", &"", Vector3(1.4, 1.0, -4.8))
	_create_station("Molino", StationModeProcessor, &"", &"grano_cafe", &"cafe_molido", Vector3(3.2, 1.0, -4.8))
	_create_station("Vaporizador", StationModeProcessor, &"", &"leche", &"leche_espumada", Vector3(5.0, 1.0, -4.8))
	_create_station("Cafetera espresso", StationModeProcessor, &"", &"cafe_molido", &"espresso", Vector3(6.6, 1.0, -4.8))
	_create_station("Ensamblaje", StationModeAssembly, &"", &"", &"", Vector3(0, 0.5, -2.9))
	_create_station("Basurero", StationModeTrash, &"", &"", &"", Vector3(-6.3, 0.5, -4.8))


const StationModeProvider: int = 0
const StationModeProcessor: int = 1
const StationModeAssembly: int = 2
const StationModeTrash: int = 3


func _create_station(label_text: String, station_mode: int, item: StringName, input_item: StringName, output_item: StringName, at: Vector3) -> void:
	var station: Node3D = STATION_SCENE.instantiate()
	station.set(&"station_name", label_text)
	station.set(&"mode", station_mode)
	station.set(&"provided_item", item)
	station.set(&"processor_input", input_item)
	station.set(&"processor_output", output_item)
	station.position = at
	add_child(station)
	_cafe_stations.append(station)


func _spawn_barista() -> void:
	var barista: Node3D = BARISTA_SCENE.instantiate()
	barista.position = Vector3(0, 0.2, 3.5)
	add_child(barista)


func _spawn_customer() -> void:
	var level: Dictionary = CafeManager.get_level()
	var wants_vip: bool = bool(level.get("vip_customers", false)) and _spawned_customers % 3 == 2
	var seat_pool: Array[Vector3] = _terrace_seats if wants_vip else _interior_seats
	var active_tables: int = 5 if wants_vip else int(level.get("interior_tables", 2))
	var free_seats: Array[Vector3] = _find_free_seats(seat_pool, active_tables)
	if free_seats.is_empty() and wants_vip:
		wants_vip = false
		free_seats = _find_free_seats(_interior_seats, int(level.get("interior_tables", 2)))
	if free_seats.is_empty():
		return
	var seat: Vector3 = free_seats[randi_range(0, free_seats.size() - 1)]
	_reserved_seats[seat] = true
	var customer: Node3D = CUSTOMER_SCENE.instantiate()
	customer.set(&"is_vip", wants_vip)
	if wants_vip:
		customer.set(&"is_terrace_customer", true)
	customer.set(&"patience_seconds", float(level.get("patience", 65.0)))
	var special_order: Dictionary = CafeManager.claim_special_order()
	if not special_order.is_empty():
		customer.set(&"requested_recipe", special_order["recipe"])
		customer.set(&"is_special_order", true)
		customer.set(&"special_order_id", int(special_order["id"]))
		customer.set(&"patience_seconds", CafeManager.SPECIAL_ORDER_DURATION)
	else:
		var recipes: Array[StringName] = []
		var recipe_pool: Array[StringName] = [&"espresso", &"croissant", &"cappuccino"]
		if wants_vip:
			recipe_pool = [&"sakura_latte", &"combo_dulce"]
		for recipe: StringName in recipe_pool:
			if CafeManager.is_recipe_unlocked(recipe):
				recipes.append(recipe)
		if recipes.is_empty():
			CafeManager.cancel_special_order(int(special_order.get("id", -1)))
			_reserved_seats.erase(seat)
			return
		customer.set(&"requested_recipe", recipes[randi_range(0, recipes.size() - 1)])
	customer.position = Vector3(0, 0.2, 6.0)
	customer.tree_exited.connect(_release_seat.bind(seat))
	add_child(customer)
	customer.call(&"set_destination", seat)
	_spawned_customers += 1


func _find_free_seats(seats: Array[Vector3], active_tables: int) -> Array[Vector3]:
	var free_seats: Array[Vector3] = []
	var active_seat_count: int = mini(active_tables * 2, seats.size())
	for index: int in range(active_seat_count):
		var seat: Vector3 = seats[index]
		if not _reserved_seats.has(seat):
			free_seats.append(seat)
	return free_seats


func _get_active_customer_count() -> int:
	return get_tree().get_nodes_in_group(&"customers").size()


func _release_seat(seat: Vector3) -> void:
	_reserved_seats.erase(seat)


func _on_day_started(_day: int) -> void:
	_customer_timer = 0.0
	_spawned_customers = 0
	_reserved_seats.clear()
	_clear_customers()
	var barista: Node = get_node_or_null("Barista")
	if barista != null:
		barista.call(&"set_held_item", &"")
	for station: Node3D in _cafe_stations:
		station.call(&"reset_for_level")
	_apply_level_visuals()


func _clear_customers() -> void:
	for customer: Node in get_tree().get_nodes_in_group(&"customers"):
		customer.queue_free()
	_reserved_seats.clear()


func _add_petals(at: Vector3) -> void:
	var particles: GPUParticles3D = GPUParticles3D.new()
	particles.position = at
	particles.amount = 36
	particles.lifetime = 5.0
	particles.emitting = false
	var process_material: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process_material.direction = Vector3(0.0, -1.0, 0.0)
	process_material.initial_velocity_min = 0.2
	process_material.initial_velocity_max = 0.8
	process_material.gravity = Vector3(0.0, -0.25, 0.0)
	process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process_material.emission_box_extents = Vector3(2.0, 1.0, 2.0)
	particles.process_material = process_material
	var petals_mesh: SphereMesh = SphereMesh.new()
	petals_mesh.radius = 0.05
	petals_mesh.height = 0.04
	particles.draw_pass_1 = petals_mesh
	add_child(particles)
	_petal_emitters.append(particles)
	if _building_terrace_decoration:
		_terrace_decoration.append(particles)


func _create_navigation_region() -> void:
	var region: NavigationRegion3D = NavigationRegion3D.new()
	var navigation_mesh: NavigationMesh = NavigationMesh.new()
	navigation_mesh.vertices = PackedVector3Array([
		Vector3(-7.3, 0.0, -6.3), Vector3(-7.3, 0.0, 16.3),
		Vector3(7.3, 0.0, 16.3), Vector3(7.3, 0.0, -6.3)
	])
	navigation_mesh.add_polygon(PackedInt32Array([0, 1, 2, 3]))
	region.navigation_mesh = navigation_mesh
	add_child(region)


func _apply_terrace_state() -> void:
	_apply_level_visuals()


func _apply_level_visuals() -> void:
	var level: Dictionary = CafeManager.get_level()
	var terrace_open: bool = bool(level.get("terrace", false))
	if is_instance_valid(_terrace_barrier):
		_terrace_barrier.visible = not terrace_open
		var barrier_body: StaticBody3D = get_node_or_null("TerraceBarrierCollision") as StaticBody3D
		if barrier_body != null:
			barrier_body.collision_layer = 1 if not terrace_open else 0
	var active_interior_tables: int = int(level.get("interior_tables", 2))
	for index: int in range(_interior_tables.size()):
		_set_table_active(_interior_tables[index], index < active_interior_tables)
	for table: Node3D in _terrace_tables:
		_set_table_active(table, terrace_open)
	for station: Node3D in _cafe_stations:
		var station_name: String = String(station.get(&"station_name"))
		var station_unlocked: bool = true
		match station_name:
			"Leche", "Vaporizador", "Ensamblaje":
				station_unlocked = CafeManager.current_level_index >= 1
			"Jarabe Sakura":
				station_unlocked = CafeManager.current_level_index >= 2
		station.call(&"set_level_unlocked", station_unlocked)
	for decoration: Node3D in _terrace_decoration:
		decoration.visible = terrace_open
	for collider_info: Dictionary in _terrace_colliders:
		var body: StaticBody3D = collider_info["body"] as StaticBody3D
		if is_instance_valid(body):
			body.collision_layer = int(collider_info["layer"]) if terrace_open else 0
	var night: bool = bool(level.get("night", false))
	if is_instance_valid(_environment):
		_environment.background_color = Color("#171B35") if night else Color(0.69, 0.80, 0.75)
		_environment.ambient_light_color = Color("#657093") if night else Color(0.74, 0.81, 0.77)
		_environment.ambient_light_energy = 0.42 if night else 0.62
	if is_instance_valid(_sunlight):
		_sunlight.light_color = Color("#7386C2") if night else Color(1.0, 0.87, 0.72)
		_sunlight.light_energy = 0.28 if night else 1.0
	if is_instance_valid(_garden_ground):
		var ground_material: StandardMaterial3D = _garden_ground.material_override as StandardMaterial3D
		ground_material.albedo_color = Color("#283345") if night else Color("#A9C3AD")
	if is_instance_valid(_terrace_floor):
		var terrace_material: StandardMaterial3D = _terrace_floor.material_override as StandardMaterial3D
		terrace_material.albedo_color = Color("#555166") if night else Color("#C7C7AF")
	for index: int in range(_terrace_tiles.size()):
		var tile_material: StandardMaterial3D = _terrace_tiles[index].material_override as StandardMaterial3D
		tile_material.albedo_color = Color("#4A4960") if night else (Color("#D1D0B9") if index % 2 == 0 else Color("#C7C7AF"))
	for light: OmniLight3D in _lantern_lights:
		light.visible = night
		light.light_energy = 1.55 if night else 0.7
	for lantern: MeshInstance3D in _lantern_meshes:
		lantern.visible = night
	for star: MeshInstance3D in _sky_stars:
		star.visible = night
	for emitter: GPUParticles3D in _petal_emitters:
		emitter.amount = 160 if bool(level.get("spring_event", false)) else 36
		emitter.emitting = terrace_open


func _set_table_active(table: Node3D, active: bool) -> void:
	table.visible = active
	for child: Node in table.get_children():
		if child is StaticBody3D:
			(child as StaticBody3D).collision_layer = 2 if active else 0


func _add_box(label: String, at: Vector3, dimensions: Vector3, color: Color, collision: bool, roughness: float = 0.7, collision_layer: int = 1, parent: Node3D = null) -> MeshInstance3D:
	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	mesh_instance.name = label
	mesh_instance.position = at
	var box: BoxMesh = BoxMesh.new()
	box.size = dimensions
	mesh_instance.mesh = box
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if color.a < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
	mesh_instance.material_override = material
	var target_parent: Node3D = self if parent == null else parent
	target_parent.add_child(mesh_instance)
	if _building_terrace_decoration:
		_terrace_decoration.append(mesh_instance)
	if collision:
		var body: StaticBody3D = StaticBody3D.new()
		body.name = label + "Collision"
		body.position = at
		body.collision_layer = collision_layer
		var shape: CollisionShape3D = CollisionShape3D.new()
		var box_shape: BoxShape3D = BoxShape3D.new()
		box_shape.size = dimensions
		shape.shape = box_shape
		body.add_child(shape)
		target_parent.add_child(body)
		if _building_terrace_decoration:
			_terrace_colliders.append({"body": body, "layer": collision_layer})
	return mesh_instance


func _add_sphere(label: String, at: Vector3, radius: float, color: Color, parent: Node3D = null) -> MeshInstance3D:
	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	mesh_instance.name = label
	mesh_instance.position = at
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	mesh_instance.mesh = sphere
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	mesh_instance.material_override = material
	var target_parent: Node3D = self if parent == null else parent
	target_parent.add_child(mesh_instance)
	if _building_terrace_decoration:
		_terrace_decoration.append(mesh_instance)
	return mesh_instance


func _add_child_instance(scene: PackedScene, at: Vector3) -> Node:
	var instance: Node = scene.instantiate()
	if instance is Node3D:
		(instance as Node3D).position = at
	add_child(instance)
	return instance
