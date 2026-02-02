extends Control
class_name SortableItem

signal drag_started(item: SortableItem)
signal drag_ended(item: SortableItem)
signal dropped(item: SortableItem, target_position: Vector2)

@onready var panel: Panel = $Panel
@onready var label: Label = $Label

var item_value: String = ""
var is_dragging: bool = false
var drag_offset: Vector2 = Vector2.ZERO
var original_position: Vector2 = Vector2.ZERO
var is_locked: bool = false  # When hint reveals correct position

# Colors
var normal_color: Color = Color(0.3, 0.4, 0.6, 1)
var drag_color: Color = Color(0.4, 0.5, 0.8, 1)
var locked_color: Color = Color(0.2, 0.7, 0.3, 1)
var hover_color: Color = Color(0.35, 0.45, 0.7, 1)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_update_panel_color(normal_color)


func setup(value: String) -> void:
	item_value = value
	label.text = value


func _update_panel_color(color: Color) -> void:
	var style = StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	panel.add_theme_stylebox_override("panel", style)


func lock_in_place() -> void:
	is_locked = true
	_update_panel_color(locked_color)


func _gui_input(event: InputEvent) -> void:
	if is_locked:
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			is_dragging = true
			drag_offset = get_local_mouse_position()
			original_position = global_position
			z_index = 100
			_update_panel_color(drag_color)
			drag_started.emit(self)
			accept_event()


func _input(event: InputEvent) -> void:
	if not is_dragging:
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			is_dragging = false
			z_index = 0
			_update_panel_color(normal_color)
			dropped.emit(self, global_position)
			drag_ended.emit(self)

	elif event is InputEventMouseMotion:
		global_position = get_global_mouse_position() - drag_offset


func reset_position() -> void:
	global_position = original_position


func _on_mouse_entered() -> void:
	if not is_dragging and not is_locked:
		_update_panel_color(hover_color)


func _on_mouse_exited() -> void:
	if not is_dragging and not is_locked:
		_update_panel_color(normal_color)
