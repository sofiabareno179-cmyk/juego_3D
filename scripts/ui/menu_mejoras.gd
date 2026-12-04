extends Control

@onready var summary_label: Label = $Panel/VBoxContainer/Summary
@onready var terrace_button: Button = $Panel/VBoxContainer/UnlockTerrace
@onready var upgrade_button: Button = $Panel/VBoxContainer/UpgradeMachines
@onready var next_day_button: Button = $Panel/VBoxContainer/NextDay


func _ready() -> void:
	CafeManager.money_changed.connect(_refresh)
	CafeManager.terrace_unlocked.connect(_refresh)
	_refresh()


func show_summary() -> void:
	summary_label.text = "Fin del día %d  ·  Ingresos: $%d" % [CafeManager.current_day, CafeManager.shift_earnings]
	show()
	_refresh()


func _refresh(_value: Variant = null) -> void:
	terrace_button.disabled = CafeManager.terrace_is_unlocked or CafeManager.money < CafeManager.TERRACE_COST
	terrace_button.text = "Terraza Sakura: %s" % ("Desbloqueada" if CafeManager.terrace_is_unlocked else "$250")
	upgrade_button.disabled = CafeManager.money < CafeManager.MACHINE_UPGRADE_COST
	upgrade_button.text = "Mejorar máquinas ($100) · Nivel %d" % CafeManager.machine_speed_level
	next_day_button.disabled = CafeManager.shift_is_active


func _on_unlock_terrace_pressed() -> void:
	if CafeManager.unlock_terrace():
		_refresh()


func _on_upgrade_machines_pressed() -> void:
	if CafeManager.upgrade_machines():
		_refresh()


func _on_next_day_pressed() -> void:
	CafeManager.next_day()
	hide()
