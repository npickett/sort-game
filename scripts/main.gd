extends Control

@onready var item_count_slider: HSlider = $VBoxContainer/ItemCountSlider
@onready var item_count_label: Label = $VBoxContainer/ItemCountLabel
@onready var start_button: Button = $VBoxContainer/StartButton


func _ready() -> void:
	start_button.pressed.connect(_on_start_pressed)
	item_count_slider.value_changed.connect(_on_slider_changed)
	_on_slider_changed(item_count_slider.value)


func _on_slider_changed(value: float) -> void:
	item_count_label.text = "Number of items: %d" % int(value)


func _on_start_pressed() -> void:
	var num_items = int(item_count_slider.value)
	GameManager.start_new_game(num_items)
	get_tree().change_scene_to_file("res://scenes/game.tscn")
