extends Control

@onready var summary_label: Label = $Panel/VBoxContainer/Summary
@onready var upgrade_button: Button = $Panel/VBoxContainer/UpgradeMachines
@onready var next_day_button: Button = $Panel/VBoxContainer/NextDay


func _ready() -> void:
	CafeManager.money_changed.connect(_refresh)
	summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_refresh()


func show_summary() -> void:
	var level: Dictionary = CafeManager.get_level()
	var result: String = "¡Capítulo completado!" if CafeManager.level_completed else "Capítulo no completado"
	var target_stars: float = float(level.get("stars", 0.0))
	var stars_text: String = "★ %.1f / %.1f" % [CafeManager.reputation, target_stars] if target_stars > 0.0 else "★ %.1f" % CafeManager.reputation
	var requirements: String = ""
	if bool(level.get("both_spaces", false)):
		requirements = "\nSalón: %s · Terraza: %s" % [
			"✓" if CafeManager.interior_customers_served > 0 else "✗",
			"✓" if CafeManager.terrace_customers_served > 0 else "✗"
		]
	if bool(level.get("no_angry_vips", false)):
		requirements += "\nClientes VIP enfadados: %d / 0" % CafeManager.vip_departures_this_level
	summary_label.text = "%s\nNivel %d · %s\nIngresos: $%d / $%d · %s%s" % [
		result, CafeManager.current_level_index + 1, String(level.get("name", "")),
		CafeManager.shift_earnings, int(level.get("goal", 0)), stars_text, requirements
	]
	show()
	_refresh()


func _refresh(_value: Variant = null) -> void:
	upgrade_button.disabled = CafeManager.money < CafeManager.MACHINE_UPGRADE_COST
	upgrade_button.text = "Mejorar máquinas ($100) · Nivel %d" % CafeManager.machine_speed_level
	next_day_button.disabled = CafeManager.shift_is_active
	if not CafeManager.level_completed:
		next_day_button.text = "Reintentar nivel"
	elif CafeManager.current_level_index == CafeManager.LEVELS.size() - 1:
		next_day_button.text = "Volver a elegir nivel"
	else:
		next_day_button.text = "Siguiente nivel"


func _on_upgrade_machines_pressed() -> void:
	if CafeManager.upgrade_machines():
		_refresh()


func _on_next_day_pressed() -> void:
	if CafeManager.level_completed and CafeManager.current_level_index == CafeManager.LEVELS.size() - 1:
		hide()
		get_parent().get_node("MenuNiveles").call(&"open_selection")
		return
	if CafeManager.next_day():
		hide()
