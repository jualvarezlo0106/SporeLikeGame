extends Control

var _selected_diet: GameState.DietType = GameState.DietType.OMNIVORE

@onready var herb_btn: Button = %HerbivoreButton
@onready var carn_btn: Button = %CarnivoreButton
@onready var omni_btn: Button = %OmnivoreButton
@onready var diet_desc: Label = %DietDescription
@onready var start_btn: Button = %StartButton
@onready var quit_btn: Button = %QuitButton


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	herb_btn.pressed.connect(_select_diet.bind(GameState.DietType.HERBIVORE))
	carn_btn.pressed.connect(_select_diet.bind(GameState.DietType.CARNIVORE))
	omni_btn.pressed.connect(_select_diet.bind(GameState.DietType.OMNIVORE))
	start_btn.pressed.connect(_on_start_pressed)
	quit_btn.pressed.connect(_on_quit_pressed)

	_select_diet(GameState.DietType.OMNIVORE)
	start_btn.grab_focus()


func _select_diet(diet: GameState.DietType) -> void:
	_selected_diet = diet
	herb_btn.button_pressed = diet == GameState.DietType.HERBIVORE
	carn_btn.button_pressed = diet == GameState.DietType.CARNIVORE
	omni_btn.button_pressed = diet == GameState.DietType.OMNIVORE
	match diet:
		GameState.DietType.HERBIVORE:
			diet_desc.text = "Herbívoro: consume microalgas (verdes). Inicio pacífico y tendencia al rasgo Verde (Armonioso / Social)."
		GameState.DietType.CARNIVORE:
			diet_desc.text = "Carnívoro: consume carne (terracota) y caza otras células. Mayor ataque y tendencia al rasgo Rojo (Depredador)."
		GameState.DietType.OMNIVORE:
			diet_desc.text = "Omnívoro: come flora y carne por igual. Máxima adaptabilidad y tendencia al rasgo Azul (Adaptable)."


func _on_start_pressed() -> void:
	GameState.start_new_run(_selected_diet)
	get_tree().change_scene_to_file("res://src/era_cell/cell_world.tscn")


func _on_quit_pressed() -> void:
	get_tree().quit()
