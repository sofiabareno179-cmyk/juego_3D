extends Control

@onready var level_list: VBoxContainer = $Panel/VBoxContainer/LevelList
@onready var status_label: Label = $Panel/VBoxContainer/Status


func _ready() -> void:
	$Panel/VBoxContainer/Close.pressed.connect(hide)
	CafeManager.day_started.connect(_on_day_started)
	CafeManager.shift_finished.connect(_refresh)
	_refresh()


func open_selection() -> void:
	_refresh()
	show()


func _refresh() -> void:
	for child: Node in level_list.get_children():
		level_list.remove_child(child)
		child.queue_free()
	for index: int in range(CafeManager.LEVELS.size()):
		var level: Dictionary = CafeManager.get_level(index)
		var unlocked: bool = CafeManager.is_level_unlocked(index)
		var completed: bool = CafeManager.completed_levels[index]
		var marker: String = "✓" if completed else ("▶" if unlocked else "🔒")
		var status: String = "completado" if completed else ("desbloqueado" if unlocked else "bloqueado")
		var button: Button = Button.new()
		button.custom_minimum_size = Vector2(500.0, 52.0)
		button.text = "%s  NIVEL %d · %s\n%s" % [marker, index + 1, String(level.get("name", "")), status]
		button.disabled = not unlocked
		button.pressed.connect(_on_level_selected.bind(index))
		level_list.add_child(button)
	var current_level: Dictionary = CafeManager.get_level()
	status_label.text = "Progreso: %d / %d capítulos · En curso: %s" % [
		_get_completed_count(), CafeManager.LEVELS.size(), String(current_level.get("name", ""))
	]


func _get_completed_count() -> int:
	var total: int = 0
	for completed: bool in CafeManager.completed_levels:
		if completed:
			total += 1
	return total


func _on_level_selected(index: int) -> void:
	if CafeManager.start_level(index):
		hide()


func _on_day_started(_day: int) -> void:
	hide()
