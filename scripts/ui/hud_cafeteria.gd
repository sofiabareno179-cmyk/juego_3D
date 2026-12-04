extends CanvasLayer

@onready var clock_label: Label = $MarginContainer/TopBar/Clock
@onready var money_label: Label = $MarginContainer/TopBar/Money
@onready var stars_label: Label = $MarginContainer/TopBar/Stars
@onready var day_label: Label = $MarginContainer/TopBar/Day
@onready var shop_menu: Control = $MenuMejoras


func _ready() -> void:
	CafeManager.money_changed.connect(_refresh)
	CafeManager.shift_time_changed.connect(_update_clock)
	CafeManager.reputation_changed.connect(_refresh)
	CafeManager.shift_finished.connect(_on_shift_finished)
	CafeManager.day_started.connect(_on_day_started)
	shop_menu.get_node("Panel/VBoxContainer/UnlockTerrace").pressed.connect(Callable(shop_menu, "_on_unlock_terrace_pressed"))
	shop_menu.get_node("Panel/VBoxContainer/UpgradeMachines").pressed.connect(Callable(shop_menu, "_on_upgrade_machines_pressed"))
	shop_menu.get_node("Panel/VBoxContainer/NextDay").pressed.connect(Callable(shop_menu, "_on_next_day_pressed"))
	_refresh()
	_update_clock(CafeManager.seconds_left)
	shop_menu.hide()


func _refresh(_value: Variant = null) -> void:
	money_label.text = "$ %d" % CafeManager.money
	stars_label.text = "★ %.1f" % CafeManager.reputation
	day_label.text = "Día %d" % CafeManager.current_day


func _update_clock(seconds: float) -> void:
	var total_seconds: int = int(ceil(seconds))
	clock_label.text = "%02d:%02d" % [total_seconds / 60, total_seconds % 60]


func _on_shift_finished() -> void:
	shop_menu.show_summary()


func _on_day_started(_day: int) -> void:
	shop_menu.hide()


func _on_shop_pressed() -> void:
	shop_menu.show()
