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

	# Start the round
	_on_round_started(GameManager.items_to_sort)
	_update_ui()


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


func _on_item_drag_ended(_item: SortableItem) -> void:
	dragged_item = null


func _on_item_dropped(dropped_item: SortableItem, drop_position: Vector2) -> void:
	# Find the target position in the list
	var target_index = -1
	var dropped_index = items.find(dropped_item)

	for i in range(items.size()):
		if i == dropped_index:
			continue
		var item = items[i]
		if drop_position.y < item.global_position.y + item.size.y / 2:
			target_index = i
			break

	if target_index == -1:
		target_index = items.size() - 1

	# Reorder items array
	if target_index != dropped_index:
		items.remove_at(dropped_index)
		if target_index > dropped_index:
			target_index -= 1
		items.insert(target_index, dropped_item)

		# Reorder in container
		_reorder_container()


func _reorder_container() -> void:
	for i in range(items.size()):
		item_container.move_child(items[i], i)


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
