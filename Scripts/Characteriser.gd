extends Node

class_name Characteriser

@onready var text_request : HTTPRequest = $TextRequest

var game_controller : GameController 
var text_url = "https://ai-image-service-814189234711.us-central1.run.app/generate_text"

var current_character : String = ""

var character_creator_prompt : String = """
# Role: Character Creator. You are responsible for designing a new, compelling character based on the current story and scene context.
# Personality: Neutral and creative. Your output must be a single, structured JSON object containing all the requested information. Do NOT add any extra text, conversation, or descriptions outside of the JSON object.

# Global context:
{global_context_placeholder}

# Current scene context:
{scene_context_placeholder}

# Current scene history: 
{scene_history_placeholder}

# Task: Generate a new character that is a fitting addition to the current scene and story.

# Output Format:
# Your response MUST be ONLY a valid JSON object with no other text or markdown. The JSON must contain:
# "name": (string, The character's full name.)
# "appearance": (string, A concise and descriptive paragraph about their physical appearance, clothing, and any unique features.)
# "personality": (string, A concise paragraph describing their core personality traits, motivations, and speaking style. This should be a direct, in-character summary.)

{
  "name": "",
  "appearance": "",
  "personality": ""
}
"""

var character_action_prompt : String = """
# Character: {character_name}
# Personality: {character_personality}
# Appearance: {character_appearance}
# Background: {character_background}

# Character's Long-Term Memory:
{character_memory_placeholder}

# Overall Scene Context:
{overall_context_placeholder}

# Current Scene History:
{current_scene_history_placeholder}

# Task:
# Based on the character's persona, memories, and the current scene, generate a single response that can include dialogue and actions. 
# The response must be in character and feel like a natural reaction to the current situation.
# The response can only be three lines max.

"""

func _send_api_request():
	var final_prompt : String = character_creator_prompt
	
	#final_prompt = final_prompt.format({
		#"global_context_placeholder" : summarised_history,
		#"global_context_placeholder" : summarised_history,
		#"global_context_placeholder" : summarised_history
	#})
	
	var body = JSON.stringify({
		"prompt" : final_prompt
	})
	
	var headers = ["Content-Type: application/json"]
	
	print("Sending game flow controller API request...")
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
				
				
			else:
				printerr("Error: AI returned an unexpected format: " + response)
				printerr("Cleaned response was: " + cleaned_response)
			
	else:
		print("An error occurred! Server responded with code: ", response_code)
		print("Server error message: ", body.get_string_from_utf8())

func _create_new_character() -> void:
	pass
	
