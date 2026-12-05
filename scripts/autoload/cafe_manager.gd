extends Node

signal money_changed(total: int)
signal shift_time_changed(seconds_left: float)
signal shift_earnings_changed(total: int)
signal reputation_changed(value: float)
signal shift_finished
signal day_started(day: int)

const MACHINE_UPGRADE_COST: int = 100
const SPECIAL_ORDER_DURATION: float = 150.0
const SAVE_PATH: String = "user://cafe_progress.cfg"
const LEVELS: Array[Dictionary] = [
	{
		"name": "Apertura Matutina",
		"goal": 150,
		"stars": 3.5,
		"patience": 110.0,
		"spawn_interval": 15.0,
		"max_customers": 4,
		"shift_duration": 180.0,
		"interior_tables": 2,
		"terrace": false,
		"recipes": [&"espresso", &"croissant"],
		"vip_customers": false,
		"tip_rate": 0.2,
		"customers_per_arrival": 1,
		"both_spaces": false,
		"spring_event": false,
		"night": false,
		"special_orders": false,
		"no_angry_vips": false
	},
	{
		"name": "Hora Pico del Café",
		"goal": 350,
		"stars": 4.0,
		"patience": 85.0,
		"spawn_interval": 10.0,
		"max_customers": 8,
		"shift_duration": 180.0,
		"interior_tables": 4,
		"terrace": false,
		"recipes": [&"espresso", &"croissant", &"cappuccino"],
		"vip_customers": false,
		"tip_rate": 0.2,
		"customers_per_arrival": 2,
		"both_spaces": false,
		"spring_event": false,
		"night": false,
		"special_orders": false,
		"no_angry_vips": false
	},
	{
		"name": "Jardín de Cerezos",
		"goal": 650,
		"stars": 0.0,
		"patience": 75.0,
		"spawn_interval": 8.0,
		"max_customers": 18,
		"shift_duration": 210.0,
		"interior_tables": 4,
		"terrace": true,
		"recipes": [&"espresso", &"croissant", &"cappuccino", &"sakura_latte"],
		"vip_customers": true,
		"tip_rate": 0.2,
		"customers_per_arrival": 1,
		"both_spaces": true,
		"spring_event": false,
		"night": false,
		"special_orders": false,
		"no_angry_vips": false
	},
	{
		"name": "Festival de Primavera",
		"goal": 1000,
		"stars": 0.0,
		"patience": 45.0,
		"spawn_interval": 5.5,
		"max_customers": 18,
		"shift_duration": 240.0,
		"interior_tables": 4,
		"terrace": true,
		"recipes": [&"espresso", &"croissant", &"cappuccino", &"sakura_latte", &"combo_dulce"],
		"vip_customers": true,
		"tip_rate": 0.2,
		"customers_per_arrival": 2,
		"both_spaces": true,
		"spring_event": true,
		"night": false,
		"special_orders": false,
		"no_angry_vips": true
	},
	{
		"name": "Velada Nocturna de Faroles",
		"goal": 1500,
		"stars": 5.0,
		"patience": 65.0,
		"spawn_interval": 5.0,
		"max_customers": 18,
		"shift_duration": 300.0,
		"interior_tables": 4,
		"terrace": true,
		"recipes": [&"espresso", &"croissant", &"cappuccino", &"sakura_latte", &"combo_dulce"],
		"vip_customers": true,
		"tip_rate": 0.4,
		"special_tip_rate": 0.5,
		"customers_per_arrival": 2,
		"both_spaces": true,
		"spring_event": false,
		"night": true,
		"special_orders": true,
		"no_angry_vips": false
	}
]

var money: int = 150
var shift_earnings: int = 0
var current_day: int = 1
var current_level_index: int = 0
var unlocked_level_index: int = 0
var completed_levels: Array[bool] = [false, false, false, false, false]
var level_completed: bool = false
var reputation: float = 3.0
var seconds_left: float = 180.0
var terrace_is_unlocked: bool = false
var machine_speed_level: int = 0
var shift_is_active: bool = false
var vip_departures_this_level: int = 0
var interior_customers_served: int = 0
var terrace_customers_served: int = 0
var special_order_recipe: StringName = &""
var special_order_seconds_left: float = 0.0
var special_order_active: bool = false
var special_order_assigned: bool = false
var special_order_id: int = 0
var recipes: Dictionary = {
	&"espresso": {"price": 15, "ingredients": [&"espresso"], "vip": false},
	&"croissant": {"price": 20, "ingredients": [&"croissant"], "vip": false},
	&"cappuccino": {"price": 25, "ingredients": [&"cafe_molido", &"leche_espumada"], "vip": false},
	&"sakura_latte": {"price": 35, "ingredients": [&"cappuccino", &"jarabe_sakura"], "vip": true},
	&"combo_dulce": {"price": 50, "ingredients": [&"cappuccino", &"croissant"], "vip": true}
}

var _special_recipe_index: int = 0


func _ready() -> void:
	_load_progress()
	start_level(current_level_index)


func _process(delta: float) -> void:
	if not shift_is_active:
		return
	seconds_left = maxf(seconds_left - delta, 0.0)
	shift_time_changed.emit(seconds_left)
	if special_order_active:
		special_order_seconds_left = maxf(special_order_seconds_left - delta, 0.0)
		if is_zero_approx(special_order_seconds_left):
			_expire_special_order()
	if is_zero_approx(seconds_left):
		finish_shift()


func get_level(index: int = -1) -> Dictionary:
	var selected_index: int = current_level_index if index < 0 else index
	return LEVELS[clampi(selected_index, 0, LEVELS.size() - 1)]


func get_level_name(index: int) -> String:
	return String(get_level(index).get("name", "Nivel"))


func is_level_unlocked(index: int) -> bool:
	return index >= 0 and index < LEVELS.size() and index <= unlocked_level_index


func is_recipe_unlocked(recipe: StringName) -> bool:
	return get_level().get("recipes", []).has(recipe)


func get_unlocked_recipes() -> Array[StringName]:
	var result: Array[StringName] = []
	for recipe: StringName in get_level().get("recipes", []):
		result.append(recipe)
	return result


func start_level(level_index: int) -> bool:
	if not is_level_unlocked(level_index):
		return false
	current_level_index = level_index
	current_day = level_index + 1
	shift_earnings = 0
	level_completed = false
	vip_departures_this_level = 0
	interior_customers_served = 0
	terrace_customers_served = 0
	var level: Dictionary = get_level()
	terrace_is_unlocked = bool(level.get("terrace", false))
	seconds_left = float(level.get("shift_duration", 180.0))
	shift_is_active = true
	_reset_special_order()
	_save_progress()
	day_started.emit(current_day)
	shift_time_changed.emit(seconds_left)
	shift_earnings_changed.emit(shift_earnings)
	return true


func next_day() -> bool:
	if level_completed:
		if current_level_index >= LEVELS.size() - 1:
			return false
		return start_level(current_level_index + 1)
	return start_level(current_level_index)


func finish_shift() -> void:
	if not shift_is_active:
		return
	shift_is_active = false
	var level: Dictionary = get_level()
	var money_reached: bool = shift_earnings >= int(level.get("goal", 0))
	var stars_reached: bool = reputation >= float(level.get("stars", 0.0))
	var served_both: bool = not bool(level.get("both_spaces", false)) or (interior_customers_served > 0 and terrace_customers_served > 0)
	var vip_condition_met: bool = not bool(level.get("no_angry_vips", false)) or vip_departures_this_level == 0
	level_completed = money_reached and stars_reached and served_both and vip_condition_met
	if level_completed:
		completed_levels[current_level_index] = true
		unlocked_level_index = mini(maxi(unlocked_level_index, current_level_index + 1), LEVELS.size() - 1)
	_save_progress()
	shift_finished.emit()


func add_sale(amount: int, served_on_terrace: bool = false) -> void:
	money += amount
	shift_earnings += amount
	if served_on_terrace:
		terrace_customers_served += 1
	else:
		interior_customers_served += 1
	money_changed.emit(money)
	shift_earnings_changed.emit(shift_earnings)
	_save_progress()


func get_tip_rate(is_vip: bool, is_special_order: bool) -> float:
	var level: Dictionary = get_level()
	var rate: float = float(level.get("tip_rate", 0.2))
	if is_special_order:
		rate = maxf(rate, float(level.get("special_tip_rate", rate)))
	if is_vip:
		rate *= 2.0
	return rate


func change_reputation(amount: float) -> void:
	reputation = clampf(reputation + amount, 0.0, 5.0)
	reputation_changed.emit(reputation)
	_save_progress()


func register_customer_loss(is_vip: bool, is_special_order: bool, order_id: int) -> void:
	if is_vip:
		vip_departures_this_level += 1
	change_reputation(-0.2)
	if is_special_order:
		cancel_special_order(order_id)


func claim_special_order() -> Dictionary:
	if not special_order_active or special_order_assigned:
		return {}
	special_order_assigned = true
	return {"recipe": special_order_recipe, "id": special_order_id}


func complete_special_order(order_id: int) -> bool:
	if not special_order_active or order_id != special_order_id:
		return false
	_reset_special_order()
	return true


func cancel_special_order(order_id: int) -> void:
	if special_order_active and order_id == special_order_id:
		special_order_assigned = false


func upgrade_machines() -> bool:
	if money < MACHINE_UPGRADE_COST:
		return false
	money -= MACHINE_UPGRADE_COST
	machine_speed_level += 1
	money_changed.emit(money)
	_save_progress()
	return true


func get_machine_duration(base_duration: float) -> float:
	return maxf(base_duration * (1.0 - 0.15 * float(machine_speed_level)), 0.25)


func _reset_special_order() -> void:
	if not bool(get_level().get("special_orders", false)):
		special_order_active = false
		special_order_assigned = false
		special_order_recipe = &""
		special_order_seconds_left = 0.0
		return
	var special_recipes: Array[StringName] = [&"espresso", &"cappuccino", &"sakura_latte", &"combo_dulce"]
	special_order_recipe = special_recipes[_special_recipe_index % special_recipes.size()]
	_special_recipe_index += 1
	special_order_id += 1
	special_order_active = true
	special_order_assigned = false
	special_order_seconds_left = SPECIAL_ORDER_DURATION


func _expire_special_order() -> void:
	change_reputation(-0.1)
	_reset_special_order()


func _load_progress() -> void:
	var config: ConfigFile = ConfigFile.new()
	var load_error: Error = config.load(SAVE_PATH)
	if load_error == ERR_FILE_NOT_FOUND:
		return
	if load_error != OK:
		push_error("No se pudo cargar el progreso del café: %s" % error_string(load_error))
		return
	money = maxi(0, int(config.get_value("progress", "money", money)))
	reputation = clampf(float(config.get_value("progress", "reputation", reputation)), 0.0, 5.0)
	machine_speed_level = maxi(0, int(config.get_value("progress", "machine_speed_level", machine_speed_level)))
	unlocked_level_index = clampi(int(config.get_value("progress", "unlocked_level_index", unlocked_level_index)), 0, LEVELS.size() - 1)
	current_level_index = clampi(int(config.get_value("progress", "current_level_index", current_level_index)), 0, unlocked_level_index)
	var saved_completed: Array = config.get_value("progress", "completed_levels", [])
	for index: int in range(mini(saved_completed.size(), completed_levels.size())):
		completed_levels[index] = bool(saved_completed[index])


func _save_progress() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("progress", "money", money)
	config.set_value("progress", "reputation", reputation)
	config.set_value("progress", "machine_speed_level", machine_speed_level)
	config.set_value("progress", "unlocked_level_index", unlocked_level_index)
	config.set_value("progress", "current_level_index", current_level_index)
	config.set_value("progress", "completed_levels", completed_levels)
	var save_error: Error = config.save(SAVE_PATH)
	if save_error != OK:
		push_error("No se pudo guardar el progreso del café: %s" % error_string(save_error))
