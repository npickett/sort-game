extends Control

@export var sortable_item_scene: PackedScene

@onready var item_container: VBoxContainer = $ItemContainer
@onready var round_label: Label = $TopBar/RoundLabel
@onready var score_label: Label = $TopBar/ScoreLabel
@onready var hint_button: Button = $BottomBar/HintButton
@onready var check_button: Button = $BottomBar/CheckButton
@onready var menu_button: Button = $BottomBar/MenuButton
@onready var hint_dialog: Panel = $HintDialog
@onready var position_container: HBoxContainer = $HintDialog/VBox/PositionContainer
@onready var cancel_hint_button: Button = $HintDialog/VBox/CancelHint
@onready var result_dialog: Panel = $ResultDialog
@onready var result_title: Label = $ResultDialog/VBox/ResultTitle
@onready var result_score: Label = $ResultDialog/VBox/ResultScore
@onready var next_round_button: Button = $ResultDialog/VBox/NextRoundButton

var items: Array[SortableItem] = []
var dragged_item: SortableItem = null
var drop_indicator: ColorRect = null
var current_drop_index: int = -1


func _ready() -> void:
	# Connect buttons
	hint_button.pressed.connect(_on_hint_pressed)
	check_button.pressed.connect(_on_check_pressed)
	menu_button.pressed.connect(_on_menu_pressed)
	cancel_hint_button.pressed.connect(_on_cancel_hint)
	next_round_button.pressed.connect(_on_next_round)

	# Connect to GameManager signals
	GameManager.round_started.connect(_on_round_started)
	GameManager.hint_used.connect(_on_hint_used)

	# Create drop indicator
	_create_drop_indicator()

	# Start the round
	_on_round_started(GameManager.items_to_sort)
	_update_ui()


func _create_drop_indicator() -> void:
	drop_indicator = ColorRect.new()
	drop_indicator.custom_minimum_size = Vector2(280, 6)
	drop_indicator.size = Vector2(280, 6)
	drop_indicator.color = Color(0.3, 0.8, 0.5, 0.9)
	drop_indicator.visible = false
	add_child(drop_indicator)


func _process(_delta: float) -> void:
	if dragged_item:
		_update_drop_indicator()


func _update_drop_indicator() -> void:
	if not dragged_item:
		drop_indicator.visible = false
		return

	var drag_y = dragged_item.global_position.y + dragged_item.size.y / 2
	var new_drop_index = _calculate_drop_index(drag_y)

	# Check if drag is within valid bounds
	var container_rect = item_container.get_global_rect()
	var margin = 100  # Allow some margin outside
	if drag_y < container_rect.position.y - margin or drag_y > container_rect.end.y + margin:
		drop_indicator.visible = false
		current_drop_index = -1
		return

	current_drop_index = new_drop_index
	drop_indicator.visible = true

	# Position the indicator
	if items.size() == 0:
		drop_indicator.global_position = item_container.global_position
	elif new_drop_index >= items.size():
		var last_item = items[items.size() - 1]
		drop_indicator.global_position = Vector2(
			last_item.global_position.x,
			last_item.global_position.y + last_item.size.y + 5
		)
	else:
		var target_item = items[new_drop_index]
		drop_indicator.global_position = Vector2(
			target_item.global_position.x,
			target_item.global_position.y - 8
		)


func _calculate_drop_index(drag_y: float) -> int:
	var dragged_index = items.find(dragged_item)

	for i in range(items.size()):
		if i == dragged_index:
			continue
		var item = items[i]
		var item_center_y = item.global_position.y + item.size.y / 2
		if drag_y < item_center_y:
			return i
	return items.size()


func _on_round_started(item_values: Array) -> void:
	# Clear existing items
	for item in items:
		item.queue_free()
	items.clear()

	# Create new items
	for value in item_values:
		var item = sortable_item_scene.instantiate() as SortableItem
		item_container.add_child(item)
		item.setup(value)
		item.drag_started.connect(_on_item_drag_started)
		item.drag_ended.connect(_on_item_drag_ended)
		item.dropped.connect(_on_item_dropped)
		items.append(item)

	_update_ui()


func _update_ui() -> void:
	round_label.text = "Round: %d" % GameManager.current_round
	score_label.text = "Score: %d" % GameManager.score
	hint_button.text = "Hint (%d)" % GameManager.hints_remaining
	hint_button.disabled = GameManager.hints_remaining <= 0


func _on_item_drag_started(item: SortableItem) -> void:
	dragged_item = item
	current_drop_index = items.find(item)


func _on_item_drag_ended(_item: SortableItem) -> void:
	drop_indicator.visible = false
	dragged_item = null
	current_drop_index = -1
	# Snap all items back to their container positions
	_snap_items_to_positions()


func _on_item_dropped(dropped_item: SortableItem, _drop_position: Vector2) -> void:
	var dropped_index = items.find(dropped_item)

	# Use the tracked drop index, or stay in place if invalid
	var target_index = current_drop_index
	if target_index < 0 or target_index > items.size():
		target_index = dropped_index

	# Adjust target_index since we're removing and reinserting
	if target_index != dropped_index:
		items.remove_at(dropped_index)
		if target_index > dropped_index:
			target_index -= 1
		if target_index > items.size():
			target_index = items.size()
		items.insert(target_index, dropped_item)

		# Reorder in container
		_reorder_container()

	# Snap all items to proper positions
	_snap_items_to_positions()


func _reorder_container() -> void:
	for i in range(items.size()):
		item_container.move_child(items[i], i)


func _snap_items_to_positions() -> void:
	# Force container to recalculate layout
	item_container.queue_sort()
	# Reset any position offsets from dragging
	await get_tree().process_frame
	for item in items:
		item.position = Vector2.ZERO


func _on_hint_pressed() -> void:
	if GameManager.hints_remaining <= 0:
		return

	# Clear previous position buttons
	for child in position_container.get_children():
		child.queue_free()

	# Create position buttons
	for i in range(items.size()):
		var btn = Button.new()
		btn.text = str(i + 1)
		btn.custom_minimum_size = Vector2(40, 40)
		btn.pressed.connect(_on_position_selected.bind(i))
		position_container.add_child(btn)

	hint_dialog.visible = true


func _on_position_selected(position: int) -> void:
	hint_dialog.visible = false
	var result = GameManager.use_hint(position)
	if result.success:
		_update_ui()


func _on_hint_used(position: int, correct_item: String) -> void:
	# Find the item with correct value and move it to correct position
	var correct_item_node: SortableItem = null
	var current_index = -1

	for i in range(items.size()):
		if items[i].item_value == correct_item:
			correct_item_node = items[i]
			current_index = i
			break

	if correct_item_node and current_index != position:
		# Move item to correct position
		items.remove_at(current_index)
		items.insert(position, correct_item_node)
		_reorder_container()

	# Lock the item in place
	if items[position]:
		items[position].lock_in_place()


func _on_cancel_hint() -> void:
	hint_dialog.visible = false


func _on_check_pressed() -> void:
	var player_order: Array = []
	for item in items:
		player_order.append(item.item_value)

	if GameManager.check_solution(player_order):
		# Show success dialog
		result_title.text = "Correct!"
		result_score.text = "+%d points" % (GameManager.correct_bonus + GameManager.hints_remaining * 10)
		result_dialog.visible = true
		_update_ui()
	else:
		# Show wrong feedback (shake or flash)
		_shake_items()


func _shake_items() -> void:
	var tween = create_tween()
	for item in items:
		if not item.is_locked:
			var original_x = item.position.x
			tween.tween_property(item, "position:x", original_x + 10, 0.05)
			tween.tween_property(item, "position:x", original_x - 10, 0.05)
			tween.tween_property(item, "position:x", original_x, 0.05)


func _on_next_round() -> void:
	result_dialog.visible = false
	GameManager.start_new_round()


func _on_menu_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main.tscn")
