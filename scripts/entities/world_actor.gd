class_name WorldActor
extends Node2D

enum ActorState {
	IDLE,
	WALK,
	ACTION,
	HAPPY,
	SAILING,
}

var actor_state: int = ActorState.IDLE
var facing_left: bool = false
var energy_ratio: float = 1.0
var is_tired: bool = false

var _sim_time: float = 0.0
var _walk_phase: float = 0.0
var _action_timer: float = 0.0
var _action_dur: float = 0.36
var _action_kind: String = ""
var _happy_timer: float = 0.0

var _squash: Vector2 = Vector2.ONE
var _lunge: Vector2 = Vector2.ZERO
var _hop_height: float = 0.0

var shadow: Sprite2D
var body_root: Node2D


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_build_base_nodes()
	_build_rig()


func _build_base_nodes() -> void:
	shadow = Sprite2D.new()
	shadow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shadow.texture = SpriteLoader.get_shadow_texture(_get_shadow_width(), _get_shadow_height())
	shadow.position = Vector2(0.0, 2.0)
	add_child(shadow)

	body_root = Node2D.new()
	body_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(body_root)


func _get_shadow_width() -> int:
	return 42


func _get_shadow_height() -> int:
	return 16


func _build_rig() -> void:
	pass


func set_energy_ratio(ratio: float) -> void:
	energy_ratio = clampf(ratio, 0.0, 1.0)
	is_tired = energy_ratio < 0.25


func get_speed_multiplier() -> float:
	# Low stamina visibly slows down the actor so stamina matches physical feel
	return 0.76 if is_tired else 1.0


func set_facing_left(left: bool) -> void:
	facing_left = left


func trigger_squash(sx: float, sy: float) -> void:
	_squash = Vector2(sx, sy)


func trigger_lunge(dir: Vector2, strength: float = 7.0) -> void:
	if dir.length() > 0.001:
		_lunge = dir.normalized() * strength


func play_action(kind: String, duration: float = 0.36, lunge_dir: Vector2 = Vector2.ZERO) -> void:
	_action_kind = kind
	_action_dur = maxf(0.12, duration)
	_action_timer = _action_dur
	actor_state = ActorState.ACTION
	trigger_squash(1.16, 0.85)
	if lunge_dir.length() > 0.01:
		trigger_lunge(lunge_dir, 7.5)


func trigger_happy(dur: float = 0.95) -> void:
	_happy_timer = maxf(_happy_timer, dur)
	actor_state = ActorState.HAPPY
	trigger_squash(0.86, 1.18)


func step_actor(dt: float, is_moving: bool, move_vec: Vector2 = Vector2.ZERO) -> void:
	_sim_time += dt
	if _action_timer > 0.0:
		_action_timer = maxf(0.0, _action_timer - dt)
	if _happy_timer > 0.0:
		_happy_timer = maxf(0.0, _happy_timer - dt)

	if actor_state != ActorState.SAILING:
		if _action_timer > 0.0:
			actor_state = ActorState.ACTION
		elif _happy_timer > 0.0:
			actor_state = ActorState.HAPPY
		elif is_moving:
			actor_state = ActorState.WALK
		else:
			actor_state = ActorState.IDLE

	var stride_freq := 9.2 if is_tired else 11.8
	if actor_state == ActorState.WALK:
		_walk_phase += dt * stride_freq
		_hop_height = absf(sin(_walk_phase)) * (3.2 if is_tired else 5.2)
	elif actor_state == ActorState.HAPPY:
		_hop_height = absf(sin(_sim_time * 12.0)) * 7.5
	else:
		_walk_phase = lerpf(_walk_phase, round(_walk_phase / PI) * PI, minf(1.0, dt * 10.0))
		_hop_height = lerpf(_hop_height, 0.0, minf(1.0, dt * 14.0))

	_squash = _squash.lerp(Vector2.ONE, minf(1.0, dt * 13.0))
	_lunge = _lunge.lerp(Vector2.ZERO, minf(1.0, dt * 11.0))

	if shadow != null:
		var sh_sc := clampf(1.0 - _hop_height * 0.025, 0.72, 1.0)
		shadow.scale = Vector2(sh_sc, sh_sc)

	if body_root != null:
		body_root.position = Vector2(0.0, -_hop_height) + _lunge
		body_root.scale = _squash

	_animate_rig(dt, move_vec)


func _animate_rig(_dt: float, _move_vec: Vector2) -> void:
	pass
