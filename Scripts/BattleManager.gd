extends Node

@onready var action_request = $ActionRequest

@onready var character_name_text = get_node("../WordGenerator/CanvasLayer/DialogueBox/CharacterName/Label")
@onready var dialogue_box_text = get_node("../WordGenerator/CanvasLayer/DialogueBox/TextBox/Label")

var blue_team : Array 
var red_team : Array
	
var action_url = "https://ai-image-service-814189234711.us-central1.run.app/generate_action"

var battle_log : Array[String]

var last_active_troop : Control
		
func choose_active_troop() -> Control:
	blue_team.clear()
	red_team.clear()
	
	for troop in $TeamsContainer/BlueTeam.get_children():
		blue_team.append(troop)
	for troop in $TeamsContainer/RedTeam.get_children():
		red_team.append(troop)
		
	var active_troop : Control
	if last_active_troop == null:
		active_troop = blue_team[randi_range(0, len(blue_team) - 1)]
		last_active_troop = active_troop
		return active_troop
	
	if last_active_troop in red_team:
		active_troop = blue_team[randi_range(0, len(blue_team) - 1)]
		last_active_troop = active_troop
		return active_troop
	else:
		active_troop = red_team[randi_range(0, len(red_team) - 1)]
		last_active_troop = active_troop
		return active_troop
		
func request_battle_action():		
	var battle_prompt_template = """
You are a creative and dramatic combat narrator for a bizarre fighting game.
Your task is to invent a single, contextual battle action for an attacker, based on its stats and the state of the battlefield.

CONTEXT:
	- Attacker: "{attacker_name}"
	- Attacker's Health: {attacker_health}
	- Attacker's Damage: {attacker_damage}
	- Attacker's Allies: [{allies_string}] Each opponent is seperated by a .
	- Opponents: [{opponents_string}] Each opponent is seperated by a .
	- Battle Log: {battle_log}.

YOUR TASK:
Based on the attacker's stats and the context, generate one logical action. Use the battle log to help inform your decision.

Your response MUST be ONLY a valid JSON object with no other text or markdown. The JSON must contain:
- "attacker_name": The name of the attacker (string).
- "move_name": A short, creative name for the action (string).
- "dialogue_quip": A short, in-character line the attacker says. It should ideally mention its target by name and refer to a recent event from the Battle History (string).
- "target": Who the action targets. MUST be either an enemy, an ally, or itself. Make sure to say the name of the target with the exact spelling and capitalisation it has. (string).
- "effect_type": What the action does. MUST be either "damage" or "heal" (string).
- "power": An integer representing the move's strength, logically based on the attacker's stats.
"""
	var attacker_node : Control = choose_active_troop()
	
	print("Requesting new battle action for: {attacker_description}")
	
	var attacker_squad : Array
	var opponent_squad : Array
	
	if attacker_node in red_team:
		attacker_squad = red_team
		opponent_squad = blue_team
	else:
		attacker_squad = blue_team
		opponent_squad = red_team
		
	var ally_names: Array[String] = []
	
	for ally in attacker_squad:
		if ally != attacker_node:
			ally_names.append(ally.character_name)
	
	var allies_string : String = "None"
	
	if !ally_names.is_empty():
		allies_string = ", ".join(ally_names)
	
	# Get the names of all opponents
	var opponent_names: Array[String] = []
	
	for opponent in opponent_squad:
		opponent_names.append(opponent.character_name)
	
	var opponents_string : String = "None"
	
	if !opponent_names.is_empty():
		opponents_string = ". ".join(opponent_names)
	
	var battle_log_string : String = "None"
	
	if !battle_log.is_empty():
		battle_log_string = ", ".join(battle_log)
	
	var final_prompt = battle_prompt_template.format({
		"attacker_name": attacker_node.character_name,
		"attacker_health": attacker_node.health,
		"attacker_damage": attacker_node.damage, 
		"allies_string": allies_string,
		"opponents_string": opponents_string,
		"battle_log": battle_log_string
	})
	
	#print(final_prompt)
	
	# 2. Create the JSON payload with the final prompt
	var body = JSON.stringify({
		"battle_prompt": final_prompt
	})
	
	var headers = ["Content-Type: application/json"]
	
	# 3. Make the request using the DEDICATED action_request node and action_url
	action_request.request(action_url, headers, HTTPClient.METHOD_POST, body)

func _on_action_request_completed(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	if response_code == 200:
		print("--- Battle Action Received! ---")
		var json_data = JSON.parse_string(body.get_string_from_utf8())
		#print(json_data)
		
		if json_data:
			var action = json_data.get("action")
			var duration = json_data.get("duration_ms")
			
			print("Attacker: '%s'" % action.attacker_name)
			#print("Move Name: '%s'" % action.move_name)
			#print("Attacker Quip: '%s'" % action.dialogue_quip)
			#print("Base Power: %d" % action.power)
			print("Target: '%s'" % action.target)
			#print("Effect Type: '%s'" % action.effect_type)
			print("Generation Time: %d ms" % duration)
			
			character_name_text.text = action.attacker_name
			dialogue_box_text.text = action.dialogue_quip
			dialogue_box_text.text += "\n" + action.move_name
			
			
			var target : Control 
			
			if $TeamsContainer/BlueTeam.get_node(action.target):
				target = $TeamsContainer/BlueTeam.get_node(action.target)
			elif $TeamsContainer/RedTeam.get_node(action.target):
				target = $TeamsContainer/RedTeam.get_node(action.target)
			else:
				print("Error: Target does not exist: " + action.target)
				return
			
			if action.effect_type == "damage":
				target.health -= int(action.power)
				target.update_character_stats()
				
				var new_log_entry : String = "%s attacked %s with '%s'" % [action.attacker_name, action.target, action.move_name]
				
				if target.health <= 0:
					new_log_entry = "%s killed %s with '%s'" % [action.attacker_name, action.target, action.move_name]
				
				battle_log.append(new_log_entry)
				if battle_log.size() > 5:
					battle_log.pop_front()
				print("Battle Log: ", battle_log)
			
			if action.effect_type == "heal":
				target.health += int(action.power)
				target.update_character_stats()
				
				var new_log_entry : String = "%s healed %s with '%s'" % [action.attacker_name, action.target, action.move_name]
				battle_log.append(new_log_entry)
				if battle_log.size() > 5:
					battle_log.pop_front()
				print("Battle Log: ", battle_log)
				
			
		else:
			print("Error: Could not parse battle action JSON.")
	else:
		print("Error fetching battle action. Server responded with code: ", response_code)
		print("Server error message: ", body.get_string_from_utf8())
