extends TextureButton

@onready var troopSpawner : Node = get_node("../../../TroopSpawner")

# This variable will track if we are currently dragging the button
var is_dragging: bool = false

# This stores the button's starting position so we can reset it
var original_position: Vector2

# This makes the dragging feel natural by accounting for where you clicked on the button
var drag_offset: Vector2


# The _ready function runs once when the node enters the scene tree.
func _ready():
	# 1. Save our starting position.
	original_position = self.global_position
	
	# 2. Connect the button's built-in signals to our functions.
	# We don't have to write any code to detect clicks, Godot does it for us!
	self.button_down.connect(_on_button_down)
	self.button_up.connect(_on_button_up)


# The _process function runs on every single frame.
func _process(delta):
	# If we are in the "dragging" state, make the button follow the mouse.
	if is_dragging:
		self.global_position = get_global_mouse_position() - drag_offset


# This function is called automatically when the mouse button is pressed down on this button.
func _on_button_down():
	is_dragging = true
	# Calculate the difference between the mouse position and the button's top-left corner.
	# This prevents the button from "snapping" to the mouse cursor.
	drag_offset = get_global_mouse_position() - self.global_position
	print("Drag started!")


# This function is called automatically when the mouse button is released.
func _on_button_up():
	# If we weren't dragging, do nothing.
	if not is_dragging:
		return
		
	is_dragging = false
	
	# 1. Get the mouse position in raw screen coordinates (relative to the viewport)
	var screen_position = get_viewport().get_mouse_position()
	
	# 2. Convert the screen position to the 2D game world position
	var world_position = get_viewport().get_canvas_transform().affine_inverse() * screen_position
	
	# 3. Call your custom function with the correct WORLD position
	handle_drop_logic(world_position)
	
	# --- Reset the button's position back to where it started ---
	self.global_position = original_position
	print("Drag released!")

func handle_drop_logic(drop_position: Vector2):
	print("Button was dropped at global position: ", drop_position)
	troopSpawner.GenerateTroop(drop_position)
