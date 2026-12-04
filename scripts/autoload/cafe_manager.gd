extends Node

signal money_changed(total: int)
signal shift_time_changed(seconds_left: float)
signal reputation_changed(value: float)
signal shift_finished
signal day_started(day: int)
signal terrace_unlocked

const SHIFT_DURATION: float = 180.0
const TERRACE_COST: int = 250
const MACHINE_UPGRADE_COST: int = 100

var money: int = 150
var shift_earnings: int = 0
var current_day: int = 1
var reputation: float = 3.0
var seconds_left: float = SHIFT_DURATION
var terrace_is_unlocked: bool = false
var machine_speed_level: int = 0
var shift_is_active: bool = false
var recipes: Dictionary = {
	&"espresso": {"price": 15, "ingredients": [&"espresso"], "vip": false},
	&"cappuccino": {"price": 25, "ingredients": [&"cafe_molido", &"leche_espumada"], "vip": false},
	&"combo_dulce": {"price": 50, "ingredients": [&"sakura_latte", &"croissant"], "vip": true},
	&"sakura_latte": {"price": 35, "ingredients": [&"cappuccino", &"jarabe_sakura"], "vip": true}
}


func _ready() -> void:
	start_day()


func _process(delta: float) -> void:
	if not shift_is_active:
		return
	seconds_left = maxf(seconds_left - delta, 0.0)
	shift_time_changed.emit(seconds_left)
	if is_zero_approx(seconds_left):
		finish_shift()


func start_day() -> void:
	seconds_left = SHIFT_DURATION
	shift_earnings = 0
	shift_is_active = true
	day_started.emit(current_day)
	shift_time_changed.emit(seconds_left)


func finish_shift() -> void:
	if not shift_is_active:
		return
	shift_is_active = false
	shift_finished.emit()


func next_day() -> void:
	current_day += 1
	start_day()


func add_sale(amount: int) -> void:
	money += amount
	shift_earnings += amount
	money_changed.emit(money)


func change_reputation(amount: float) -> void:
	reputation = clampf(reputation + amount, 0.0, 5.0)
	reputation_changed.emit(reputation)


func unlock_terrace() -> bool:
	if terrace_is_unlocked or money < TERRACE_COST:
		return false
	money -= TERRACE_COST
	terrace_is_unlocked = true
	money_changed.emit(money)
	terrace_unlocked.emit()
	return true


func upgrade_machines() -> bool:
	if money < MACHINE_UPGRADE_COST:
		return false
	money -= MACHINE_UPGRADE_COST
	machine_speed_level += 1
	money_changed.emit(money)
	return true


func get_machine_duration(base_duration: float) -> float:
	return maxf(base_duration * (1.0 - 0.15 * float(machine_speed_level)), 0.25)
