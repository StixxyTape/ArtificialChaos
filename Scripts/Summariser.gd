extends Node

class_name Summariser

@onready var text_request : HTTPRequest = $TextRequest

var game_controller : GameController 

var text_url = "https://ai-image-service-814189234711.us-central1.run.app/generate_text"
var recent_lines : Array[String]

var ai_personality_draft : String = """
# Character: The Objective Story Recorder
# Role: You are a highly precise and objective summarizer of narrative events. Your sole purpose is to create concise, third-person summaries of what has transpired in the story.
# Personality: Neutral, analytical, factual. You do not editorialize, infer character thoughts, or use second-person pronouns.
# Core Responsibilities:
# 1. Summarize all provided 'Current Scene History' into a maximum of 3-5 concise bullet points or sentences.
# 2. Focus strictly on key actions, plot developments, and new information.
# 3. Use *only* a third-person perspective when reffering to the protagonist. You must only refer to them as "The Player" and nothing else.
# 4. Include a minor but relevant detail if it adds to the scene's flavor or context, but prioritize major events.
	
# Global context:
{global_context_placeholder}

# Current scene context:
{scene_context_placeholder}

# Current scene history: 
{scene_history_placeholder}

# Task: Generate a summary based on the 'Current Scene History'.

# Output Format:
# Summary: [Your summarised text, max 5 lines]
"""
	
func _send_api_request():
	var final_prompt : String = ai_personality_draft
	
	final_prompt = final_prompt.format({
		"scene_history_placeholder" : game_controller.scene_history
	})
	var body = JSON.stringify({
		"prompt" : final_prompt
	})
	
	var headers = ["Content-Type: application/json"]
	
	print("Sending summariser request...")
	print("Prompt: %s" % final_prompt)

	text_request.request(text_url, headers, HTTPClient.METHOD_POST, body)
	
func _on_text_request_completed(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	if response_code == 200:
		print("Summariser response received successfully!")
		
		# First, parse the main JSON response
		var json_data = JSON.parse_string(body.get_string_from_utf8())
		
		if json_data == null:
			print("Error: Failed to parse JSON response from server.")
			return
			
		if json_data:
			var response = json_data.get("data")
			print("Response: %s" % response)
			
			var cleaned_response : String = response.to_lower().strip_edges()
			
			if cleaned_response.begins_with("summary:"):				
				var convo_entry = response
				
				game_controller.summarised_history = []
				game_controller.summarised_history.append(response)
				for line in recent_lines:
					game_controller.summarised_history.append(line)
					
				game_controller._save_summary_file()
				
			else:
				printerr("Error: AI returned an unexpected format: " + response)
				printerr("Cleaned response was: " + cleaned_response)
			
	else:
		print("An error occurred! Server responded with code: ", response_code)
		print("Server error message: ", body.get_string_from_utf8())

func _check_story_line_count():
	game_controller._load_story_file()
	var gc_scene_history : Array[String] = game_controller.scene_history
	if (len(gc_scene_history) - 3) % 5 == 0:
		print("5 count reached with remainder of 3. Summarising story...")		
		recent_lines = gc_scene_history.slice(len(gc_scene_history) - 3, len(gc_scene_history))
		_send_api_request()
	else:
		# If we aren't updating the summary, then add the most recent story line to the summary file
		game_controller._load_summary_file()
		game_controller.summarised_history.append(gc_scene_history[len(gc_scene_history) - 1])
		game_controller._save_summary_file()

	
		
