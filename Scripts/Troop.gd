extends Control

@onready var asset_request = $AssetRequest
@onready var word_generator = get_node("../../../../WordGenerator")
@onready var cam : Camera2D = get_node("../../../../Camera2D")

@onready var sprite_container = $Sprite
@onready var texture_rect = $Sprite/ImageDisplay
@onready var health_bar = $Sprite/StatBox/StatList/HealthBar
@onready var damage_bar = $Sprite/StatBox/StatList/DamageBar
@onready var speed_bar = $Sprite/StatBox/StatList/SpeedBar
@onready var cloud_particles = $Sprite/CloudParticles

var image_url = "https://ai-image-service-814189234711.us-central1.run.app/generate_image"
var text_url = "https://ai-image-service-814189234711.us-central1.run.app/generate_text"

var image_size : int = 256

var character_name : String = ""
var health : int = 0
var damage : int = 0
var speed : int = 0

var description : Array = []

var llm_prompt_template = """
You are a data-focused video game balance designer. Your task is to analyze an abstract character concept and generate its core statistics as a JSON object, following a strict set of rules.

---
THE SYSTEM:

**Logical Stat Allocation:**
	- "health": Should be based on size, toughness, or material. A stone golem is high, a glass figurine is low.
	- "damage": Should be based on inherent danger. A chainsaw is high, a soggy napkin is low.
	- "speed": Should be based on perceived agility. A racecar is high, a filing cabinet is low.
	- "size": Should be based on the real-world object's scale, from 1 (tiny) to 100 (enormous).

---
OUTPUT FORMAT:
Your response MUST be ONLY the raw JSON object, with no other text or markdown. The JSON must contain exactly four integer keys: "health", "damage", "speed", and "size".

---
EXAMPLES OF YOUR THOUGHT PROCESS:

Input: "ancient dragon"
Internal Thought: This is a classic boss monster. Threat Level 10. Budget = 100 + (10*10) = 200. It should be slow, but have massive health and damage. Size should be huge.
Output:
{
  "health": 1000,
  "damage": 250,
  "speed": 200,
  "size": 90
}

Input: "chipped teacup"
Internal Thought: This is a harmless, fragile object. Threat Level 1. Budget = 100 + (1*10) = 110. It should have very low health and damage, but maybe it's surprisingly quick because it's small. Size is tiny.
Output:
{
  "health": 5,
  "damage": 5,
  "speed": 10,
  "size": 5
}

Input: "corporate filing cabinet"
Internal Thought: This is a mundane, non-threatening object. Threat Level 2. Budget = 100 + (2*10) = 120. It's made of metal, so health should be high. It can't really attack, so damage is minimal. It's a heavy, static object, so speed is abysmal. Size is large.
Output:
{
  "health": 95,
  "damage": 20,
  "speed": 20,
  "size": 20
}
---

Input: "{descriptor} {subject}"
Output:
"""

func _ready() -> void:
	send_api_request()

func send_api_request():
	description = word_generator.generate_sprite_prompt()
	if description.is_empty():
		print("Prompt is empty!")
		return
	
	character_name = description[1] + description[2]
	name = character_name
	
	#request_battle_action("a " + description[1] + description[2], "a rusty forklift")
	
	var image_prompt = "Concept art, full frame picture, game character sprite, "
	image_prompt += description[0] + ", " + description[1] + description[2]
	image_prompt += ", pure white background"
	
	var stats_prompt = llm_prompt_template.format({
		"descriptor": description[1],
		"subject": description[2]
	})
	
	var negative_prompt_text : String = """
	cropped, low quality, bad quality, blurry, text, watermark, 
	close-up, headshot, deformed, upper body
	"""
	
	image_prompt = "Anime school rooftop background at sunset, with a dramatic, colorful sky (pinks, oranges, purples), a gentle breeze, railings visible, maybe a distant cityscape or mountains. Focus on a sense of quiet reflection or anticipation, with beautiful lighting."
	
	print("Sending request to server for prompt: ", image_prompt)
	print("Sending image size: ", str(image_size))
	print("Sending descriptor: ", description)
		
	# --- UPDATED LINE ---
	# Add the "image_size" key to the dictionary
	var body = JSON.stringify({
		"image_provider": "replicate",
		"image_prompt": image_prompt,
		"image_size": image_size,
		"negative_prompt": negative_prompt_text,
		"remove_bg": "false",
		"aspect_ratio": "16:9"
	})
	
	var headers = ["Content-Type: application/json"]
	
	asset_request.request(image_url, headers, HTTPClient.METHOD_POST, body)

func _on_asset_request_completed(result, response_code, headers, body):
	if response_code == 200:
		print("Asset data received successfully!")
		
		# First, parse the main JSON response
		var json_data = JSON.parse_string(body.get_string_from_utf8())
		
		if json_data == null:
			print("Error: Failed to parse JSON response from server.")
			return

		# --- HANDLE THE STATS ---
		var stats = json_data.get("stats")
		if stats != null:
			print("Received Stats -- Health: %d, Damage: %d, Speed: %d, Size: %d" % [stats.health, stats.damage, stats.speed, stats.size])
		
		# --- HANDLE THE IMAGE ---
		var image_base64_string = json_data.get("image_base64")
		if image_base64_string != null:
			# Godot has built-in tools to convert Base64 back to raw bytes
			var image_bytes = Marshalls.base64_to_raw(image_base64_string)

			var image = Image.new()
			var error = image.load_png_from_buffer(image_bytes)

			if error == OK:
				var texture = ImageTexture.create_from_image(image)
				texture_rect.texture = texture
				sprite_container.visible = true

				print("Texture updated.")
				
				var timestamp_msec = Time.get_ticks_msec() # Milliseconds since engine start (very unique)
				
				var file_name = "ai_image_" + str(timestamp_msec) + ".png"
				var file_path = "user://generated_images/" + file_name # You can change the file name and path
				var save_error = image.save_png(file_path)

				if save_error == OK:
					print("Image saved successfully to: " + file_path)
				else:
					print("Error saving image: " + str(save_error))
			else:
				print("Error: Could not load image from Base64 data.")
		#update_character(stats)
		
	else:
		print("An error occurred! Server responded with code: ", response_code)
		print("Server error message: ", body.get_string_from_utf8())

func update_character(stats):
	sprite_container.visible = true
	
	sprite_container.scale = Vector2(1 + (stats.size / 100), 1 + (stats.size / 100)) 
	
	cloud_particles.scale_amount_min = sprite_container.scale.x
	cloud_particles.scale_amount_max = sprite_container.scale.x
	cloud_particles.emitting = true

	await cloud_particles.finished
	
	health_bar.max_value = stats.health
	health = stats.health
	damage = stats.damage
	speed = stats.speed
	
	update_character_stats()
	
func update_character_stats():
	var tween : Tween = get_tree().create_tween()
	tween.set_parallel(true)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.set_trans(Tween.TRANS_QUAD)
	
	var camPos : Vector2 = Vector2(get_global_rect().position.x, get_global_rect().position.y + 2048)
	
	tween.tween_property(cam, "position", camPos, 1.0)
	
	tween.tween_property(health_bar, "value", int(health), 3.0)
	tween.tween_property(damage_bar, "value", int(damage), 3.0)
	tween.tween_property(speed_bar, "value", int(speed), 3.0)
	
	await tween.finished
	
	if health <= 0:
		queue_free()
