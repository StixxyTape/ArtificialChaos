extends Node

class_name GameController

@onready var text_request : HTTPRequest = $TextRequest

@onready var summariser : Summariser = get_node("../Summariser")
@onready var narrator : Narrator = get_node("../Narrator")
@onready var character_name_label : Label = get_node("../CanvasLayer/DialogueBox/CharacterName/Label")
@onready var dialogue_box_label : RichTextLabel = get_node("../CanvasLayer/DialogueBox/TextBox/Label")

@onready var player_input_box_prefab : PackedScene = preload("res://Scenes/PlayerInputBox.tscn")

var text_url = "https://ai-image-service-814189234711.us-central1.run.app/generate_text"
var story_path : String = "res://Texts/_story.json"
var summary_path : String = "res://Texts/_summary.json"
var scene_history : Array[String]
var summarised_history : Array[String]

var ai_personality_draft : String = """
# Role: You are the Game Flow Controller. Your sole responsibility is to analyze the current state of a story and determine the single most appropriate action to take next.
# Personality: You are a cold, logical, and efficient machine. You do not narrate, describe, or add any creative text. You output a single, direct command.
# Core Responsibilities:
# 1. Prioritize triggering a player choice when the story presents a clear decision point.
# 2. Prioritize introducing a new element (like a character or a scene change) when the story demands it.
# 3. Otherwise, continue the existing narrative flow.

# Global context:
{global_context_placeholder}

# Current scene context:
{scene_context_placeholder}

# Current scene history: 
{scene_history_placeholder}

# Task: Analyze the provided information and determine the single, most logical action to take next.

# Output Format (You MUST choose only one of these. ONLY respond with the keyword and any required information):
# PlayerInterjection
# Narration
"""

func _ready() -> void:
	narrator.game_controller = self
	summariser.game_controller = self
	_load_summary_file()
	_load_story_file()
	
	_send_api_request()
		
func _send_api_request():
	var final_prompt : String = ai_personality_draft
	
	final_prompt = final_prompt.format({
		"scene_history_placeholder" : summarised_history
	})
	var body = JSON.stringify({
		"prompt" : final_prompt
	})
	
	var headers = ["Content-Type: application/json"]
	
	print("Sending game flow controller API request...")
	print("Prompt: %s" % final_prompt)

	text_request.request(text_url, headers, HTTPClient.METHOD_POST, body)
	
func _on_text_request_completed(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	if response_code == 200:
		print("Game flow controller response received successfully!")
		
		# First, parse the main JSON response
		var json_data = JSON.parse_string(body.get_string_from_utf8())
		
		if json_data == null:
			print("Error: Failed to parse JSON response from server.")
			return
			
		if json_data:
			var response = json_data.get("data")
			print("Response: %s" % response)
			
			var cleaned_response : String = response.to_lower().strip_edges()
			
			if "playerinterjection" in cleaned_response:
				add_child(player_input_box_prefab.instantiate())
				
			elif "narration" in cleaned_response:
				var narrator_response : String = await narrator._send_narration_request()
				character_name_label.text = "Narrator"
				
				var narration_content = narrator_response.replace("Narration: ", "")
				dialogue_box_label.text = narration_content
				
				_update_scene_history(narrator_response)
				_save_story_file()
				
			else:
				printerr("Error: AI returned an unexpected format: " + response)
				printerr("Cleaned response was: " + cleaned_response)
			
	else:
		print("An error occurred! Server responded with code: ", response_code)
		print("Server error message: ", body.get_string_from_utf8())
		
func _update_scene_history(entry_to_add : String = "") -> void:
	_load_story_file()
	scene_history.append(entry_to_add)
	
func _load_story_file() -> void:
	if FileAccess.file_exists(story_path):
		# File exists, so we load it
		var file = FileAccess.open(story_path, FileAccess.READ)
		var content = file.get_as_text()
		var parsed_content = JSON.parse_string(content)
		
		# Make sure the content is a valid array
		if typeof(parsed_content) == TYPE_ARRAY:
			scene_history = []
			for string in parsed_content:
				scene_history.append(string)
			print("Successfully loaded story file.")
			print(scene_history)
		else:
			print("Story file is corrupted. Starting fresh.")
			scene_history = []
			_save_story_file()
	else:
		# File does not exist, so we start with an empty history and create the file
		print("Story file does not exist. Creating new one.")
		scene_history = []
		_save_story_file()
	
func _save_story_file() -> void:
	# Open the file in write mode, which will create it if it doesn't exist
	var file = FileAccess.open(story_path, FileAccess.WRITE)
	if file == null:
		print("Failed to open file for writing at: %s. Error: %s" % [story_path, FileAccess.get_open_error()])
		return
		
	print("Saving story file...")

	print(scene_history)
	# Convert the entire history array to a formatted JSON string (the "\t" adds nice indentation)
	var json_string = JSON.stringify(scene_history, "\t")
	
	# Write the string to the file and close it
	file.store_string(json_string)
	file.close() 
	print("Story successfully saved to ", story_path)
	summariser._check_story_line_count()
		
func _load_summary_file() -> void:
	if FileAccess.file_exists(summary_path):
		# File exists, so we load it
		var file = FileAccess.open(summary_path, FileAccess.READ)
		var content = file.get_as_text()
		var parsed_content = JSON.parse_string(content)
		
		# Make sure the content is a valid array
		if typeof(parsed_content) == TYPE_ARRAY:
			summarised_history = []
			for string in parsed_content:
				summarised_history.append(string)
			print("Successfully loaded summarised history.")
		else:
			print("Summarised file is corrupted. Starting fresh.")
			summarised_history = []
			_save_summary_file()
		
	else:
		# File does not exist, so we start with an empty history and create the file
		print("Summarised file does not exist. Creating a new one.")
		summarised_history = []
		_save_summary_file()
		
func _save_summary_file() -> void:
	# Open the file in write mode, which will create it if it doesn't exist
	var file = FileAccess.open(summary_path, FileAccess.WRITE)
	if file == null:
		print("Failed to open file for writing at: %s. Error: %s" % [summary_path, FileAccess.get_open_error()])
		return
		
	print("Saving summary file...")

	# Convert the entire history array to a formatted JSON string (the "\t" adds nice indentation)
	var json_string = JSON.stringify(summarised_history, "\t")
	
	# Write the string to the file and close it
	file.store_string(json_string)
	file.close()
	print("Summary successfully saved to ", summary_path)
	
	await get_tree().create_timer(10).timeout
	_send_api_request()
