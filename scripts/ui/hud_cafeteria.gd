extends CanvasLayer

@onready var clock_label: Label = $MarginContainer/TopBar/Clock
@onready var money_label: Label = $MarginContainer/TopBar/Money
@onready var stars_label: Label = $MarginContainer/TopBar/Stars
@onready var day_label: Label = $MarginContainer/TopBar/Day
@onready var level_name_label: Label = $MarginContainer/TopBar/LevelName
@onready var objective_label: Label = $Objective
@onready var special_order_label: Label = $SpecialOrder
@onready var shop_menu: Control = $MenuMejoras
@onready var levels_menu: Control = $MenuNiveles


func _ready() -> void:
	CafeManager.money_changed.connect(_refresh)
	CafeManager.shift_earnings_changed.connect(_refresh)
	CafeManager.shift_time_changed.connect(_update_clock)
	CafeManager.reputation_changed.connect(_refresh)
	CafeManager.shift_finished.connect(_on_shift_finished)
	CafeManager.day_started.connect(_on_day_started)
	shop_menu.get_node("Panel/VBoxContainer/UpgradeMachines").pressed.connect(Callable(shop_menu, "_on_upgrade_machines_pressed"))
	shop_menu.get_node("Panel/VBoxContainer/NextDay").pressed.connect(Callable(shop_menu, "_on_next_day_pressed"))
	$MarginContainer/TopBar/LevelsButton.pressed.connect(_on_levels_pressed)
	_refresh()
	_update_clock(CafeManager.seconds_left)
	_update_special_order()
	shop_menu.hide()


func _refresh(_value: Variant = null) -> void:
	money_label.text = "$ %d" % CafeManager.money
	stars_label.text = "★ %.1f" % CafeManager.reputation
	day_label.text = "Día %d" % CafeManager.current_day
	var level: Dictionary = CafeManager.get_level()
	level_name_label.text = "Nivel %d · %s" % [CafeManager.current_level_index + 1, String(level.get("name", ""))]
	var goal_text: String = "Meta $%d · ingresos $%d" % [int(level.get("goal", 0)), CafeManager.shift_earnings]
	var required_stars: float = float(level.get("stars", 0.0))
	if required_stars > 0.0:
		goal_text += " · ★ %.1f / %.1f" % [CafeManager.reputation, required_stars]
	if bool(level.get("both_spaces", false)):
		goal_text += " · Salón %s / Terraza %s" % [
			"✓" if CafeManager.interior_customers_served > 0 else "—",
			"✓" if CafeManager.terrace_customers_served > 0 else "—"
		]
	if bool(level.get("no_angry_vips", false)):
		goal_text += " · VIP enfadados %d" % CafeManager.vip_departures_this_level
	objective_label.text = goal_text


func _update_clock(seconds: float) -> void:
	var total_seconds: int = int(ceil(seconds))
	clock_label.text = "%02d:%02d" % [total_seconds / 60, total_seconds % 60]
	_update_special_order()


func _update_special_order() -> void:
	special_order_label.visible = CafeManager.special_order_active
	if not CafeManager.special_order_active:
		return
	var total_seconds: int = int(ceil(CafeManager.special_order_seconds_left))
	var order_name: String = String(CafeManager.special_order_recipe).replace("_", " ").capitalize()
	special_order_label.text = "✦ Pedido especial: %s · %02d:%02d" % [
		order_name, total_seconds / 60, total_seconds % 60
	]


func _on_shift_finished() -> void:
	shop_menu.show_summary()


func _on_day_started(_day: int) -> void:
	shop_menu.hide()
	_refresh()
	_update_clock(CafeManager.seconds_left)


func _on_shop_pressed() -> void:
	shop_menu.show()


func _on_levels_pressed() -> void:
	levels_menu.call(&"open_selection")
