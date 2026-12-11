class_name AnimalActor
extends WorldActor

var kind: String = "chicken"
var anim: AnimatedSprite2D
var badge: Label
var ai_mode: String = "idle"
var ai_timer: float = 1.5
var react_cooldown: float = 0.0


func _init(k: String = "chicken") -> void:
	kind = k


func _get_shadow_width() -> int:
	return 62 if kind == "cow" else 40


func _get_shadow_height() -> int:
	return 24 if kind == "cow" else 16


func _build_rig() -> void:
	anim = AnimatedSprite2D.new()
	anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if kind == "cow":
		anim.sprite_frames = SpriteLoader.build_sprite_frames("cow_sheet.png", 56, 48, {
			"idle": {"row": 0, "frames": 4, "fps": 3.5, "loop": true},
			"walk": {"row": 1, "frames": 4, "fps": 7.0, "loop": true},
			"graze": {"row": 2, "frames": 4, "fps": 4.5, "loop": true},
			"happy": {"row": 3, "frames": 4, "fps": 8.0, "loop": true},
		})
		anim.scale = Vector2(1.48, 1.48)
		anim.position = Vector2(0, -28)
	else:
		anim.sprite_frames = SpriteLoader.build_sprite_frames("chicken_sheet.png", 36, 40, {
			"idle": {"row": 0, "frames": 4, "fps": 4.0, "loop": true},
			"walk": {"row": 1, "frames": 4, "fps": 8.0, "loop": true},
			"peck": {"row": 2, "frames": 4, "fps": 5.5, "loop": true},
			"happy": {"row": 3, "frames": 4, "fps": 8.5, "loop": true},
		})
		anim.scale = Vector2(1.25, 1.25)
		anim.position = Vector2(0, -20)
	anim.play("idle")
	body_root.add_child(anim)

	badge = Label.new()
	var ui_font := SpriteLoader.get_ui_font()
	if ui_font != null:
		badge.add_theme_font_override("font", ui_font)
	badge.position = Vector2(-24, -68 if kind == "cow" else -54)
	badge.custom_minimum_size = Vector2(48, 22)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 14)
	badge.add_theme_color_override("font_outline_color", Color(0.10, 0.16, 0.26))
	badge.add_theme_constant_override("outline_size", 4)
	body_root.add_child(badge)


func _animate_rig(_dt: float, _move_vec: Vector2) -> void:
	if anim == null:
		return
	anim.flip_h = facing_left
	if actor_state == ActorState.HAPPY:
		if anim.animation != "happy":
			anim.play("happy")
	elif actor_state == ActorState.WALK:
		if anim.animation != "walk":
			anim.play("walk")
		anim.rotation = sin(_walk_phase) * 0.08
	else:
		anim.rotation = 0.0
		var want := ai_mode if ai_mode in ["idle", "peck", "graze"] else "idle"
		if anim.animation != want:
			anim.play(want)
