extends Node3D

const BARISTA_SCENE: PackedScene = preload("res://scenes/entidades/barista.tscn")
const STATION_SCENE: PackedScene = preload("res://scenes/entidades/estacion_trabajo.tscn")
const CUSTOMER_SCENE: PackedScene = preload("res://scenes/entidades/cliente.tscn")
const HUD_SCENE: PackedScene = preload("res://scenes/ui/hud_cafeteria.tscn")

var _customer_timer: float = 0.0
var _spawned_customers: int = 0
var _reserved_seats: Dictionary = {}
var _terrace_barrier: MeshInstance3D
var _terrace_stations: Array[Node3D] = []
var _interior_seats: Array[Vector3] = [
	Vector3(-5.5, 0.0, 1.0), Vector3(-2.5, 0.0, 1.0),
	Vector3(-1.5, 0.0, 1.0), Vector3(1.5, 0.0, 1.0),
	Vector3(2.5, 0.0, 1.0), Vector3(5.5, 0.0, 1.0)
]
var _terrace_seats: Array[Vector3] = [
	Vector3(-5.5, 0.0, 10.0), Vector3(-1.5, 0.0, 10.0),
	Vector3(2.5, 0.0, 10.0), Vector3(-5.5, 0.0, 14.0),
	Vector3(5.5, 0.0, 14.0)
]


func _ready() -> void:
	_build_environment()
	_build_cafe()
	_spawn_barista()
	_add_child_instance(HUD_SCENE, Vector3.ZERO)
	CafeManager.terrace_unlocked.connect(_unlock_terrace)
	CafeManager.day_started.connect(_on_day_started)
	CafeManager.shift_finished.connect(_clear_customers)
	_apply_terrace_state()


func _process(delta: float) -> void:
	if not CafeManager.shift_is_active:
		return
	_customer_timer += delta
	if _customer_timer >= 9.0 and _spawned_customers < 14:
		_customer_timer = 0.0
		_spawn_customer()


func _build_environment() -> void:
	var world_environment: WorldEnvironment = WorldEnvironment.new()
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.82, 0.89, 0.87)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.83, 0.88, 0.87)
	environment.ambient_light_energy = 0.7
	environment.ssao_enabled = true
	environment.ssao_radius = 1.5
	environment.ssao_intensity = 0.5
	environment.glow_enabled = true
	environment.glow_intensity = 0.25
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_environment.environment = environment
	add_child(world_environment)
	var sunlight: DirectionalLight3D = DirectionalLight3D.new()
	sunlight.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sunlight.light_color = Color(1.0, 0.87, 0.72)
	sunlight.light_energy = 1.15
	add_child(sunlight)
	var camera: Camera3D = Camera3D.new()
	camera.position = Vector3(0.0, 14.0, 18.0)
	camera.rotation_degrees = Vector3(-35.0, 0.0, 0.0)
	camera.current = true
	add_child(camera)


func _build_cafe() -> void:
	_add_box("InteriorFloor", Vector3(0, -0.15, 0), Vector3(16, 0.3, 14), Color(0.78, 0.61, 0.43), true, 0.45)
	_add_box("TerraceFloor", Vector3(0, -0.15, 12), Vector3(16, 0.3, 10), Color(0.80, 0.84, 0.75), true, 0.65)
	_add_back_wall_with_windows()
	_add_box("LeftWall", Vector3(-8.0, 2.0, 0), Vector3(0.35, 4.0, 14), Color(0.94, 0.86, 0.72), true)
	_add_box("RightWall", Vector3(8.0, 2.0, 0), Vector3(0.35, 4.0, 14), Color(0.94, 0.86, 0.72), true)
	_add_box("FrontBeam", Vector3(0, 3.5, 6.8), Vector3(16, 0.3, 0.35), Color(0.30, 0.16, 0.10), false)
	for beam_x: float in [-7.0, -3.5, 0.0, 3.5, 7.0]:
		_add_box("WoodBeam", Vector3(beam_x, 3.85, 0), Vector3(0.25, 0.25, 14.0), Color(0.31, 0.17, 0.12), false)
	for table_position: Vector3 in [Vector3(-4, 0, 1), Vector3(0, 0, 1), Vector3(4, 0, 1), Vector3(-4, 0, 4)]:
		_add_table(table_position, false)
	for terrace_table: Vector3 in [Vector3(-4, 0, 10), Vector3(0, 0, 10), Vector3(4, 0, 10), Vector3(-4, 0, 14), Vector3(4, 0, 14)]:
		_add_table(terrace_table, true)
	_add_terrace_rails()
	_add_lanterns()
	_add_cafe_stations()
	_create_navigation_region()


func _add_table(at: Vector3, terrace: bool) -> void:
	var table_color: Color = Color(0.45, 0.27, 0.17) if not terrace else Color(0.48, 0.73, 0.69)
	_add_box("TableTop", at + Vector3(0, 0.85, 0), Vector3(2.2, 0.15, 1.2), table_color, false)
	for leg_offset: Vector3 in [Vector3(-0.8, 0.4, -0.4), Vector3(0.8, 0.4, -0.4), Vector3(-0.8, 0.4, 0.4), Vector3(0.8, 0.4, 0.4)]:
		_add_box("TableLeg", at + leg_offset, Vector3(0.12, 0.8, 0.12), table_color.darkened(0.2), false)
	if terrace:
		for seat_offset: Vector3 in [Vector3(-1.5, 0.45, 0), Vector3(1.5, 0.45, 0)]:
			_add_box("PinkSeat", at + seat_offset, Vector3(0.65, 0.8, 0.65), Color(0.96, 0.65, 0.73), false)
	else:
		for seat_offset: Vector3 in [Vector3(-1.5, 0.3, 0), Vector3(1.5, 0.3, 0)]:
			_add_box("WoodBench", at + seat_offset, Vector3(0.6, 0.55, 1.0), table_color.darkened(0.15), false)


func _add_terrace_rails() -> void:
	for x: float in [-7.5, -5.0, -2.5, 0.0, 2.5, 5.0, 7.5]:
		_add_box("MintPost", Vector3(x, 0.85, 17.0), Vector3(0.18, 1.7, 0.18), Color("#76C7C0"), false)
	_add_box("MintRail", Vector3(0, 1.45, 17.0), Vector3(16, 0.18, 0.18), Color("#76C7C0"), false)
	for z: float in [9.0, 11.0, 13.0, 15.0, 17.0]:
		for x: float in [-7.5, 7.5]:
			_add_box("MintSidePost", Vector3(x, 0.85, z), Vector3(0.18, 1.7, 0.18), Color("#76C7C0"), false)
	for x: float in [-7.5, 7.5]:
		_add_box("MintSideRail", Vector3(x, 1.45, 13.0), Vector3(0.18, 0.18, 8.0), Color("#76C7C0"), false)
	for x: float in [-6.0, -1.0, 5.0]:
		_add_box("TurquoisePot", Vector3(x, 0.45, 15.5), Vector3(0.8, 0.9, 0.8), Color("#76C7C0"), false)
		_add_box("CherryTree", Vector3(x, 2.1, 15.5), Vector3(0.3, 3.0, 0.3), Color(0.39, 0.25, 0.18), false)
		var blossoms: MeshInstance3D = _add_sphere("SakuraBlossoms", Vector3(x, 3.5, 15.5), 1.1, Color(0.95, 0.62, 0.74))
		_add_petals(blossoms.position)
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


func _add_lanterns() -> void:
	for x: float in [-4.5, 0.0, 4.5]:
		var lantern: MeshInstance3D = _add_sphere("PinkLantern", Vector3(x, 3.0, -1.5), 0.42, Color(0.97, 0.67, 0.78))
		lantern.scale = Vector3(0.8, 1.3, 0.8)
		var light: OmniLight3D = OmniLight3D.new()
		light.position = Vector3(x, 2.8, -1.5)
		light.light_color = Color(1.0, 0.66, 0.55)
		light.light_energy = 0.7
		light.omni_range = 5.0
		add_child(light)


func _add_cafe_stations() -> void:
	_add_box("Counter", Vector3(0, 0.5, -4.8), Vector3(10, 1.0, 1.4), Color(0.45, 0.27, 0.17), false)
	_create_station("Granos", StationModeProvider, &"grano_cafe", &"", &"", Vector3(-4.0, 0.5, -4.8))
	_create_station("Leche", StationModeProvider, &"leche", &"", &"", Vector3(-2.2, 0.5, -4.8))
	_create_station("Croissants", StationModeProvider, &"croissant", &"", &"", Vector3(-0.4, 0.5, -4.8))
	_create_station("Jarabe Sakura", StationModeProvider, &"jarabe_sakura", &"", &"", Vector3(1.4, 0.5, -4.8))
	_create_station("Molino", StationModeProcessor, &"", &"grano_cafe", &"cafe_molido", Vector3(3.2, 0.5, -4.8))
	_create_station("Vaporizador", StationModeProcessor, &"", &"leche", &"leche_espumada", Vector3(5.0, 0.5, -4.8))
	_create_station("Cafetera espresso", StationModeProcessor, &"", &"cafe_molido", &"espresso", Vector3(6.6, 0.5, -4.8))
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
	if at.z > 7.0:
		_terrace_stations.append(station)


func _spawn_barista() -> void:
	var barista: Node3D = BARISTA_SCENE.instantiate()
	barista.position = Vector3(0, 0.2, 3.5)
	add_child(barista)


func _spawn_customer() -> void:
	var wants_vip: bool = CafeManager.terrace_is_unlocked and _spawned_customers % 3 == 2
	var seat_pool: Array[Vector3] = _terrace_seats if wants_vip else _interior_seats
	var free_seats: Array[Vector3] = _find_free_seats(seat_pool)
	if free_seats.is_empty() and wants_vip:
		wants_vip = false
		free_seats = _find_free_seats(_interior_seats)
	if free_seats.is_empty():
		return
	var seat: Vector3 = free_seats[randi_range(0, free_seats.size() - 1)]
	_reserved_seats[seat] = true
	var customer: Node3D = CUSTOMER_SCENE.instantiate()
	customer.set(&"is_vip", wants_vip)
	var recipes: Array[StringName] = [&"espresso", &"cappuccino"]
	if wants_vip:
		recipes = [&"sakura_latte", &"combo_dulce"]
	customer.set(&"requested_recipe", recipes[randi_range(0, recipes.size() - 1)])
	customer.position = Vector3(0, 0.2, 6.0)
	customer.tree_exited.connect(_release_seat.bind(seat))
	add_child(customer)
	customer.call(&"set_destination", seat)
	_spawned_customers += 1


func _find_free_seats(seats: Array[Vector3]) -> Array[Vector3]:
	var free_seats: Array[Vector3] = []
	for seat: Vector3 in seats:
		if not _reserved_seats.has(seat):
			free_seats.append(seat)
	return free_seats


func _release_seat(seat: Vector3) -> void:
	_reserved_seats.erase(seat)


func _on_day_started(_day: int) -> void:
	_customer_timer = 0.0
	_spawned_customers = 0
	_reserved_seats.clear()


func _clear_customers() -> void:
	for customer: Node in get_tree().get_nodes_in_group(&"customers"):
		customer.queue_free()
	_reserved_seats.clear()


func _add_petals(at: Vector3) -> void:
	var particles: GPUParticles3D = GPUParticles3D.new()
	particles.position = at
	particles.amount = 36
	particles.lifetime = 5.0
	particles.emitting = true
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
	if is_instance_valid(_terrace_barrier):
		_terrace_barrier.visible = not CafeManager.terrace_is_unlocked
		var barrier_body: StaticBody3D = get_node_or_null("TerraceBarrierCollision") as StaticBody3D
		if barrier_body != null:
			barrier_body.collision_layer = 1 if not CafeManager.terrace_is_unlocked else 0
	for station: Node3D in _terrace_stations:
		station.visible = CafeManager.terrace_is_unlocked


func _unlock_terrace() -> void:
	_apply_terrace_state()


func _add_box(label: String, at: Vector3, dimensions: Vector3, color: Color, collision: bool, roughness: float = 0.7) -> MeshInstance3D:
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
	add_child(mesh_instance)
	if collision:
		var body: StaticBody3D = StaticBody3D.new()
		body.name = label + "Collision"
		body.position = at
		var shape: CollisionShape3D = CollisionShape3D.new()
		var box_shape: BoxShape3D = BoxShape3D.new()
		box_shape.size = dimensions
		shape.shape = box_shape
		body.add_child(shape)
		add_child(body)
	return mesh_instance


func _add_sphere(label: String, at: Vector3, radius: float, color: Color) -> MeshInstance3D:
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
	add_child(mesh_instance)
	return mesh_instance


func _add_child_instance(scene: PackedScene, at: Vector3) -> Node:
	var instance: Node = scene.instantiate()
	if instance is Node3D:
		(instance as Node3D).position = at
	add_child(instance)
	return instance
