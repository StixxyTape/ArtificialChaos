extends Node

@onready var troopPrefab : PackedScene = preload("res://Scenes/Troop.tscn")
@onready var spawnParticles : PackedScene = preload("res://Scenes/SpawnParticles.tscn")

@onready var red_team : VBoxContainer = get_node("../BattleManager/TeamsContainer/RedTeam")
@onready var blue_team : VBoxContainer = get_node("../BattleManager/TeamsContainer/BlueTeam")

func GenerateTroop(pos : Vector2):
	var newSpawnParticles : CPUParticles2D = spawnParticles.instantiate()
	newSpawnParticles.position = pos
	newSpawnParticles.emitting = true
	add_child(newSpawnParticles)
	
	print("Spawning troop")
	
	var new_troop : Control = troopPrefab.instantiate()
	new_troop.position = pos
	
	if len(blue_team.get_children()) > len(red_team.get_children()):
		red_team.add_child(new_troop)
	else:
		blue_team.add_child(new_troop)

			
	
