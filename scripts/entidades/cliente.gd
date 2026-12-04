extends CharacterBody3D

signal customer_left(customer: Node)

@export var requested_recipe: StringName = &"cappuccino"
@export var is_vip: bool = false
@export var patience_seconds: float = 65.0

@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D
@onready var patience_label: Label3D = $PatienceLabel
@onready var order_label: Label3D = $OrderLabel

var _remaining_patience: float
var _served: bool = false


func _ready() -> void:
	add_to_group(&"customers")
	_remaining_patience = patience_seconds
	order_label.text = String(requested_recipe).replace("_", " ").capitalize()
	navigation_agent.path_desired_distance = 0.35
	navigation_agent.target_desired_distance = 0.35


func set_destination(destination: Vector3) -> void:
	navigation_agent.target_position = destination


func _physics_process(delta: float) -> void:
	if _served:
		return
	_remaining_patience = maxf(_remaining_patience - delta, 0.0)
	var ratio: float = _remaining_patience / patience_seconds
	patience_label.text = "♥ " + str(int(_remaining_patience))
	patience_label.modulate = Color(0.3, 0.85, 0.42).lerp(Color(0.95, 0.2, 0.22), 1.0 - ratio)
	if is_zero_approx(_remaining_patience):
		_leave_unhappy()
		return
	if navigation_agent.is_navigation_finished():
		velocity = Vector3.ZERO
		return
	var next_position: Vector3 = navigation_agent.get_next_path_position()
	var direction: Vector3 = global_position.direction_to(next_position)
	velocity.x = direction.x * 2.0
	velocity.z = direction.z * 2.0
	velocity.y -= 24.0 * delta
	move_and_slide()


func interact(barista: Node) -> void:
	if _served or StringName(barista.get(&"held_item")) != requested_recipe:
		return
	_served = true
	var recipe: Dictionary = CafeManager.recipes.get(requested_recipe, {})
	var base_price: int = int(recipe.get("price", 0))
	var ratio: float = _remaining_patience / patience_seconds
	var tip_rate: float = 0.2 if ratio >= 0.55 else 0.0
	if is_vip:
		tip_rate *= 2.0
	CafeManager.add_sale(base_price + int(round(float(base_price) * tip_rate)))
	CafeManager.change_reputation(0.08)
	barista.call(&"set_held_item", &"")
	queue_free()


func _leave_unhappy() -> void:
	if _served:
		return
	_served = true
	CafeManager.change_reputation(-0.2)
	customer_left.emit(self)
	queue_free()
