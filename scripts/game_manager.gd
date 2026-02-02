extends Node

signal round_started(items: Array)
signal round_completed(score: int)
signal hint_used(position: int, correct_item: String)

var current_round: int = 0
var score: int = 0
var hints_remaining: int = 3
var items_to_sort: Array = []
var correct_order: Array = []

# Configuration
var items_per_round: int = 5
var hint_penalty: int = 10
var correct_bonus: int = 100


func _ready() -> void:
	pass


func start_new_game(num_items: int = 5) -> void:
	current_round = 0
	score = 0
	hints_remaining = 3
	items_per_round = num_items
	start_new_round()


func start_new_round() -> void:
	current_round += 1
	hints_remaining = 3

	# Generate items to sort (can be customized with different content types)
	correct_order = _generate_items()
	items_to_sort = correct_order.duplicate()
	items_to_sort.shuffle()

	# Ensure shuffled order is different from correct order
	while items_to_sort == correct_order and items_to_sort.size() > 1:
		items_to_sort.shuffle()

	round_started.emit(items_to_sort)


func _generate_items() -> Array:
	# Default: generate numbers to sort
	var items: Array = []
	for i in range(items_per_round):
		items.append(str(i + 1))
	return items


func check_solution(player_order: Array) -> bool:
	if player_order == correct_order:
		var round_score = correct_bonus + (hints_remaining * 10)
		score += round_score
		round_completed.emit(round_score)
		return true
	return false


func use_hint(position: int) -> Dictionary:
	if hints_remaining <= 0:
		return {"success": false, "message": "No hints remaining!"}

	if position < 0 or position >= correct_order.size():
		return {"success": false, "message": "Invalid position!"}

	hints_remaining -= 1
	score = max(0, score - hint_penalty)

	var correct_item = correct_order[position]
	hint_used.emit(position, correct_item)

	return {
		"success": true,
		"position": position,
		"correct_item": correct_item,
		"hints_remaining": hints_remaining
	}


func get_correct_item_at(position: int) -> String:
	if position >= 0 and position < correct_order.size():
		return correct_order[position]
	return ""
