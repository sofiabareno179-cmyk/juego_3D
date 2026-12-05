extends CharacterBody3D

@export var move_speed: float = 4.5
@export var acceleration: float = 18.0
@export var rotation_speed: float = 10.0

const MOUSE_SENSITIVITY: float = 0.003
const INTERACTION_OFFSET: Vector3 = Vector3(0.0, 0.85, -1.05)

@onready var camera_pivot: Node3D = $PivoteCamara
@onready var camera_spring_arm: SpringArm3D = $PivoteCamara/SpringArm3D
@onready var model: Node3D = $Modelo
@onready var interaction_area: Area3D = $InteractionArea
@onready var hand_marker: Marker3D = $Modelo/HandMarker
@onready var carried_item: MeshInstance3D = $Modelo/HandMarker/CarriedItem

var held_item: StringName = &""
var _item_material: StandardMaterial3D


func _ready() -> void:
	camera_spring_arm.add_excluded_object(get_rid())
	_item_material = StandardMaterial3D.new()
	_item_material.albedo_color = Color(0.72, 0.38, 0.22)
	carried_item.material_override = _item_material
	_update_carried_visual()


func _physics_process(delta: float) -> void:
	var input_vector: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_backward")
	var camera_basis: Basis = camera_pivot.global_transform.basis
	var camera_forward: Vector3 = -camera_basis.z
	var camera_right: Vector3 = camera_basis.x
	camera_forward.y = 0.0
	camera_right.y = 0.0
	camera_forward = camera_forward.normalized()
	camera_right = camera_right.normalized()
	var direction: Vector3 = camera_right * input_vector.x - camera_forward * input_vector.y
	if direction.length_squared() > 0.01:
		direction = direction.normalized()
	velocity.x = move_toward(velocity.x, direction.x * move_speed, acceleration * delta)
	velocity.z = move_toward(velocity.z, direction.z * move_speed, acceleration * delta)
	velocity.y -= 24.0 * delta
	move_and_slide()
	if direction.length_squared() > 0.01:
		var target_angle: float = atan2(direction.x, -direction.z)
		model.rotation.y = lerp_angle(model.rotation.y, target_angle, rotation_speed * delta)
	interaction_area.position = model.position + model.basis * INTERACTION_OFFSET
	interaction_area.rotation.y = model.rotation.y
	if Input.is_action_just_pressed(&"interact"):
		interact_with_nearest()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		camera_pivot.rotation.y -= event.relative.x * MOUSE_SENSITIVITY
		camera_pivot.rotation.x = clampf(
			camera_pivot.rotation.x - event.relative.y * MOUSE_SENSITIVITY,
			deg_to_rad(-45.0),
			deg_to_rad(10.0)
		)


func interact_with_nearest() -> void:
	var nearest: Node3D
	var nearest_distance: float = INF
	for area: Area3D in interaction_area.get_overlapping_areas():
		var candidate: Node3D = area.get_parent() as Node3D
		if candidate == null or not candidate.has_method(&"interact"):
			continue
		var distance: float = global_position.distance_squared_to(candidate.global_position)
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	if nearest != null:
		nearest.call(&"interact", self)


func set_held_item(item: StringName) -> void:
	held_item = item
	_update_carried_visual()


func _update_carried_visual() -> void:
	var has_item: bool = not held_item.is_empty()
	carried_item.visible = has_item
	if not has_item:
		return
	var color_by_item: Dictionary = {
		&"grano_cafe": Color(0.34, 0.17, 0.09),
		&"cafe_molido": Color(0.46, 0.26, 0.14),
		&"espresso": Color(0.25, 0.11, 0.07),
		&"leche": Color(0.96, 0.92, 0.82),
		&"leche_espumada": Color(1.0, 0.94, 0.85),
		&"croissant": Color(0.85, 0.52, 0.20),
		&"jarabe_sakura": Color(0.91, 0.45, 0.63),
		&"cappuccino": Color(0.72, 0.53, 0.37),
		&"sakura_latte": Color(0.92, 0.57, 0.70),
		&"combo_dulce": Color(0.92, 0.66, 0.34)
	}
	_item_material.albedo_color = color_by_item.get(held_item, Color.WHITE)
