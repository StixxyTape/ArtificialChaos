extends TextEdit

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("Submit") and text != "":
		var convo_entry : String = "PlayerResponse: " + text
				
		var game_controller : GameController = get_parent().get_parent().get_parent()
		game_controller._update_scene_history(convo_entry)
		game_controller._save_story_file()
		get_parent().get_parent().queue_free()
