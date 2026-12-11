extends Node2D


func _ready() -> void:
	var world := $FarmWorld as FarmWorld
	var hud := $FarmHud as FarmHud
	hud.bind_world(world)
