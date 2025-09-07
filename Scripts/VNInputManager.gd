extends Node

var player_can_input : bool = false

signal zoomOut 
signal leftClick

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("Submit") and player_can_input:
		
