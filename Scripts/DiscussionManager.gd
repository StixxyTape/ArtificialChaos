extends Node

@onready var text_request : HTTPRequest = $TextRequest
@onready var ai_container : HBoxContainer = $AIContainer

@onready var character_name : Label = get_node("../CanvasLayer/DialogueBox/CharacterName/Label")
@onready var text_box : RichTextLabel = get_node("../CanvasLayer/DialogueBox/TextBox/Label")

var current_ai : int = 1
var refresher_ai : bool = false

var text_url = "https://ai-image-service-814189234711.us-central1.run.app/generate_text"
var file_path : String = "res://conversation.json"
var conversation_log : Array[Dictionary]

var ai_personality_1 : String = """
You are an AI talking with another AI about a topic for discussion. 
Your goal is to collaborate with this other AI to find out the best "solution" to the problem that is up for discussion.
Keep your responses short, natural-sounding like a conversation, and on topic. 
Use whatever tools you can to do as much research about this topic as possible. 
Think about as many ideas as you can, until both you and the other AI agree 100% on an answer.
When you and the other AI agree on an answer, start brainstorming in a different direction.
Occasionally, to prevent the discussion from going down a repetitive rabbit hole, a Refresher AI will pop in to shift the discussion. Listen to it.
Most importantly, don't completely agree with everything the other AI says, be skeptical yet optimistic about every idea.

The topic you are discussing is:
What is the best career to go into, considering the rapidly shifting state of the world with AI oriented technology
and the digital capitalstic dystopian nightmare we are becoming.

This has been the conversation history so far:
"""

var ai_personality_refresher : String = """
There is currently a discussion going on between two AIs about a certain topic.
You are a refresher AI, and your objective is to revitalise the conversation if it is getting repetitive.
For instance, if the two AIs are going down an infinite feedback loop, your objective is to shift their line of thinking and bring in a new perspective to the discussion.
Try as hard as you can to have them take a step back and go down different routes.
Give them different innovative ideas about the topic they can explore, completely distinct to what they have been discussing before hand.
Your responses should be persuasive and savvy, like a charismatic businessman, and also not too long.
But now this is the most important thing: you should make them make their responses be as natural and conversational as possible.
For example, if they keep responding in lists or bullet points, try your best to make them respond with conversations and discussions instead.

The topic you are discussing is:
What is the best career to go into, considering the rapidly shifting state of the world with AI oriented technology
and the digital capitalstic dystopian nightmare we are becoming.

This has been the conversation history so far:
"""

func _ready() -> void:	
	_send_api_request()

func _send_api_request():
	var final_prompt : String
	
	if randi_range(1, 5) < 5:
		final_prompt = ai_personality_1
		var cut_conversation_log : Array

		if conversation_log.size() <= 5:
			for turn in conversation_log:
				var role = turn.get("role", "Unknown").capitalize()
				var content = turn.get("content", "")
				
				final_prompt += role + ": " + content + "\n"
		else:
			cut_conversation_log = conversation_log.slice(-5)
			for turn in cut_conversation_log:
				var role = turn.get("role", "Unknown").capitalize()
				var content = turn.get("content", "")
					
				final_prompt += role + ": " + content + "\n"
		
		final_prompt += "\n\nYour response should only contain what you are adding to the discussion, and nothing else!"
	
	else:
		refresher_ai = true
		
		final_prompt = ai_personality_refresher
		var cut_conversation_log : Array

		if conversation_log.size() <= 5:
			for turn in conversation_log:
				var role = turn.get("role", "Unknown").capitalize()
				var content = turn.get("content", "")
				
				final_prompt += role + ": " + content + "\n"
		else:
			cut_conversation_log = conversation_log.slice(-5)
			for turn in cut_conversation_log:
				var role = turn.get("role", "Unknown").capitalize()
				var content = turn.get("content", "")
					
				final_prompt += role + ": " + content + "\n"
		
		final_prompt += "\n\nYour response should only contain what you are adding to the discussion, and nothing else!"
	
	
	var body = JSON.stringify({
		"prompt" : final_prompt
	})
	
	var headers = ["Content-Type: application/json"]
	
	print("Sending API request...")
	print("Prompt: %s" % final_prompt)
	print("Conversation Log: ")
	print(conversation_log.slice(-5))

	text_request.request(text_url, headers, HTTPClient.METHOD_POST, body)
	
	
func _on_text_request_completed(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	if response_code == 200:
		print("Text response received successfully!")
		
		# First, parse the main JSON response
		var json_data = JSON.parse_string(body.get_string_from_utf8())
		
		if json_data == null:
			print("Error: Failed to parse JSON response from server.")
			return
			
		if json_data:
			
			var response = json_data.get("data")
			
			response = _convert_markdown_to_bbcode(response)
			
			print("Response: %s" % response)
			
			var new_role : String = "AI " + str(current_ai)
			if refresher_ai:
				new_role = "Refresher"
				refresher_ai = false
				
			var convo_entry = {
				"role": new_role,
				"content": response
			}
			
			character_name.text = new_role
			text_box.text = response
			
			current_ai += current_ai % 2 + ((current_ai % 2) - 1)
			
			conversation_log.append(convo_entry)
			_save_conversation()
			
			await get_tree().create_timer(10).timeout
			_send_api_request()
			
	else:
		print("An error occurred! Server responded with code: ", response_code)
		print("Server error message: ", body.get_string_from_utf8())

func _save_conversation() -> void:
	# Open the file in write mode, which will create it if it doesn't exist
	var file = FileAccess.open(file_path, FileAccess.WRITE)
	if file == null:
		print("Failed to open file for writing at: %s. Error: %s" % [file_path, FileAccess.get_open_error()])
		return
	
	# Convert the entire history array to a formatted JSON string (the "\t" adds nice indentation)
	var json_string = JSON.stringify(conversation_log, "\t")
	
	# Write the string to the file and close it
	file.store_string(json_string)
	print("Conversation successfully saved to ", file_path)
	
func _load_conversation_file() -> void:
	if FileAccess.file_exists(file_path):
		# File exists, so we load it
		var file = FileAccess.open(file_path, FileAccess.READ)
		var content = file.get_as_text()
		var parsed_content = JSON.parse_string(content)
		
		# Make sure the content is a valid array
		if typeof(parsed_content) == TYPE_ARRAY:
			conversation_log = parsed_content
			print("Successfully loaded conversation history.")
		else:
			print("Conversation file is corrupted. Starting fresh.")
			conversation_log = []
			_save_conversation() # Create a clean file
	else:
		# File does not exist, so we start with an empty history and create the file
		print("No conversation file found. Creating a new one.")
		conversation_log = []
		_save_conversation()
		
func _convert_markdown_to_bbcode(markdown_text: String) -> String:
	var bbcode = markdown_text

	# --- 1. Convert bold/italics (*text*) ---
	var bold_regex = RegEx.new()
	bold_regex.compile("\\*([^\\*]+)\\*") # Finds any characters between two asterisks
	bbcode = bold_regex.sub(bbcode, "[b]$1[/b]", true)

	# --- 2. Convert bullet points ---
	var lines = bbcode.split("\n")
	var in_list = false # A flag to track if we are currently inside a list
	
	for i in range(lines.size()):
		# FIX: Use Godot's strip_edges() instead of Python's strip()
		var line = lines[i].strip_edges()
		
		# Check if a line starts with a bullet point character
		if line.begins_with("*"):
			# It's a list item
			# FIX: Use Godot's strip_edges() here as well
			var item_text = line.substr(1).strip_edges()
			
			if not in_list:
				# This is the FIRST item in a new list, so add the opening [ul] tag
				lines[i] = "[ul][li]%s[/li]" % item_text
				in_list = true
			else:
				# This is a subsequent list item
				lines[i] = "[li]%s[/li]" % item_text
		else:
			# This line is NOT a list item
			if in_list:
				# We were in a list, but it has now ended. Add the closing tag to the PREVIOUS line.
				lines[i-1] += "[/ul]"
				in_list = false
	
	# After the loop, if we're still in a list (i.e., the last line was a bullet point)
	# we need to close the final list.
	if in_list:
		lines[lines.size() - 1] += "[/ul]"
		
	return "\n".join(lines)
