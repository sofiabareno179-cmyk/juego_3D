extends StaticBody3D

enum StationMode { PROVIDER, PROCESSOR, ASSEMBLY, TRASH }

@export var mode: StationMode = StationMode.PROVIDER
@export var station_name: String = "Estación"
@export var provided_item: StringName = &""
@export var processor_input: StringName = &""
@export var processor_output: StringName = &""
@export_range(0.25, 10.0, 0.25) var processing_seconds: float = 2.0

@onready var station_label: Label3D = $Label3D
@onready var progress_label: Label3D = $ProgressLabel
@onready var interaction_area: Area3D = $InteractionArea

var _busy: bool = false
var _assembly_inventory: Dictionary = {}
var _processing_id: int = 0
var is_unlocked: bool = true


func _ready() -> void:
	station_label.text = station_name
	progress_label.visible = false
	var station_material: StandardMaterial3D = StandardMaterial3D.new()
	match mode:
		StationMode.PROVIDER:
			station_material.albedo_color = Color(0.75, 0.85, 0.76)
		StationMode.PROCESSOR:
			station_material.albedo_color = Color(0.69, 0.76, 0.86)
		StationMode.ASSEMBLY:
			station_material.albedo_color = Color(0.95, 0.77, 0.62)
		StationMode.TRASH:
			station_material.albedo_color = Color(0.48, 0.50, 0.53)
	$MeshInstance3D.material_override = station_material


func interact(barista: Node) -> void:
	if not is_unlocked or _busy or not barista.has_method(&"set_held_item"):
		return
	var held_item: StringName = StringName(barista.get(&"held_item"))
	match mode:
		StationMode.PROVIDER:
			if held_item.is_empty():
				barista.call(&"set_held_item", provided_item)
				_play_scale_effect()
		StationMode.PROCESSOR:
			if held_item == processor_input:
				barista.call(&"set_held_item", &"")
				_start_processing(barista)
		StationMode.ASSEMBLY:
			_assemble(barista, held_item)
		StationMode.TRASH:
			if not held_item.is_empty():
				barista.call(&"set_held_item", &"")
				_play_scale_effect()


func _assemble(barista: Node, held_item: StringName) -> void:
	if held_item.is_empty():
		return
	_assembly_inventory[held_item] = int(_assembly_inventory.get(held_item, 0)) + 1
	barista.call(&"set_held_item", &"")
	var recipe_result: StringName = _try_assemble_recipe()
	if not recipe_result.is_empty():
		barista.call(&"set_held_item", recipe_result)
	station_label.text = String(recipe_result).replace("_", " ").capitalize() if not recipe_result.is_empty() else station_name
	_play_scale_effect()


func _try_assemble_recipe() -> StringName:
	var recipes: Array[Array] = [
		[&"cafe_molido", &"leche_espumada", &"cappuccino"],
		[&"espresso", &"leche_espumada", &"cappuccino"],
		[&"cappuccino", &"jarabe_sakura", &"sakura_latte"],
		[&"cappuccino", &"croissant", &"combo_dulce"]
	]
	for recipe: Array in recipes:
		if not CafeManager.is_recipe_unlocked(StringName(recipe[2])):
			continue
		var first: StringName = StringName(recipe[0])
		var second: StringName = StringName(recipe[1])
		if int(_assembly_inventory.get(first, 0)) > 0 and int(_assembly_inventory.get(second, 0)) > 0:
			_remove_ingredient(first)
			_remove_ingredient(second)
			return StringName(recipe[2])
	return &""


func _remove_ingredient(item: StringName) -> void:
	var count: int = int(_assembly_inventory.get(item, 0)) - 1
	if count <= 0:
		_assembly_inventory.erase(item)
	else:
		_assembly_inventory[item] = count


func _start_processing(barista: Node) -> void:
	_busy = true
	_processing_id += 1
	var current_processing_id: int = _processing_id
	progress_label.visible = true
	_play_scale_effect()
	var duration: float = CafeManager.get_machine_duration(processing_seconds)
	var elapsed: float = 0.0
	while elapsed < duration:
		await get_tree().create_timer(0.05).timeout
		if not is_inside_tree() or current_processing_id != _processing_id:
			return
		elapsed += 0.05
		progress_label.text = "%d%%" % int(minf(elapsed / duration, 1.0) * 100.0)
	if is_instance_valid(barista) and StringName(barista.get(&"held_item")).is_empty():
		barista.call(&"set_held_item", processor_output)
	_busy = false
	progress_label.visible = false
	_play_scale_effect()


func reset_for_level() -> void:
	_processing_id += 1
	_busy = false
	_assembly_inventory.clear()
	progress_label.visible = false
	station_label.text = station_name


func set_level_unlocked(unlocked: bool) -> void:
	is_unlocked = unlocked
	visible = unlocked
	collision_layer = 2 if unlocked else 0
	$CollisionShape3D.disabled = not unlocked
	interaction_area.monitoring = unlocked
	interaction_area.monitorable = unlocked


func _play_scale_effect() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(self, "scale", Vector3(1.08, 1.08, 1.08), 0.1)
	tween.tween_property(self, "scale", Vector3.ONE, 0.12)
