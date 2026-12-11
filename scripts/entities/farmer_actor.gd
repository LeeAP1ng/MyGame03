class_name FarmerActor
extends WorldActor

# Articulated Dave-the-Diver style pixel-art protagonist rig
# Real swinging arms, stepping legs, expressive head + straw hat, and hand-mounted tool socket!

var _rig_flip: Node2D
var _leg_back: Node2D
var _leg_front: Node2D
var _torso: Node2D
var _head: Node2D
var _hat: Node2D
var _arm_back: Node2D
var _arm_front: Node2D
var _hand_socket: Node2D
var _held_tool: Sprite2D
var _sweat_node: Node2D

var _equip_timer: float = 0.0
var _tool_id: String = "hoe"
var _is_fishing: bool = false
var _fishing_phase: String = "idle"
var _fishing_charge: float = 0.1


class PixelPart extends Node2D:
	var rects: Array[Dictionary] = []

	func add_px(x: float, y: float, w: float, h: float, col: Color) -> void:
		rects.append({"r": Rect2(x, y, w, h), "c": col})

	func _draw() -> void:
		for item in rects:
			draw_rect(item["r"], item["c"])


func _get_shadow_width() -> int:
	return 44


func _get_shadow_height() -> int:
	return 16


func _build_rig() -> void:
	var navy := Color(0.10, 0.15, 0.24)
	var skin := Color(0.99, 0.80, 0.64)
	var skin_sh := Color(0.88, 0.65, 0.48)
	var shirt := Color(1.0, 0.86, 0.34)
	var shirt_sh := Color(0.90, 0.70, 0.22)
	var denim := Color(0.20, 0.48, 0.78)
	var denim_sh := Color(0.14, 0.35, 0.60)
	var boot := Color(0.42, 0.24, 0.14)
	var hat_l := Color(0.96, 0.80, 0.42)
	var hat_d := Color(0.80, 0.60, 0.24)
	var band := Color(0.92, 0.30, 0.24)

	_rig_flip = Node2D.new()
	body_root.add_child(_rig_flip)

	# 1. Back Arm (swings opposite to front arm)
	_arm_back = Node2D.new()
	_arm_back.position = Vector2(-7.0, -33.0)
	_rig_flip.add_child(_arm_back)
	var ab := PixelPart.new()
	ab.add_px(-4, -2, 8, 16, navy)
	ab.add_px(-2, 0, 4, 6, shirt_sh)
	ab.add_px(-2, 6, 4, 6, skin_sh)
	_arm_back.add_child(ab)

	# 2. Back Leg
	_leg_back = Node2D.new()
	_leg_back.position = Vector2(-5.0, -17.0)
	_rig_flip.add_child(_leg_back)
	var lb := PixelPart.new()
	lb.add_px(-5, -1, 10, 18, navy)
	lb.add_px(-3, 1, 6, 10, denim_sh)
	lb.add_px(-3, 11, 7, 4, boot)
	_leg_back.add_child(lb)

	# 3. Front Leg
	_leg_front = Node2D.new()
	_leg_front.position = Vector2(5.0, -17.0)
	_rig_flip.add_child(_leg_front)
	var lf := PixelPart.new()
	lf.add_px(-5, -1, 10, 18, navy)
	lf.add_px(-3, 1, 6, 10, denim)
	lf.add_px(-3, 11, 7, 4, boot)
	_leg_front.add_child(lf)

	# 4. Torso (tropical sunny shirt + denim overalls)
	_torso = Node2D.new()
	_torso.position = Vector2(0.0, -28.0)
	_rig_flip.add_child(_torso)
	var tr_p := PixelPart.new()
	tr_p.add_px(-11, -11, 22, 24, navy)
	tr_p.add_px(-9, -9, 18, 8, shirt)
	tr_p.add_px(-9, -1, 18, 12, denim)
	tr_p.add_px(-7, -9, 3, 9, denim)
	tr_p.add_px(4, -9, 3, 9, denim)
	tr_p.add_px(-6, -2, 2, 2, Color(1.0, 0.90, 0.36))
	tr_p.add_px(4, -2, 2, 2, Color(1.0, 0.90, 0.36))
	_torso.add_child(tr_p)

	# 5. Head + Straw Hat
	_head = Node2D.new()
	_head.position = Vector2(0.0, -45.0)
	_rig_flip.add_child(_head)
	var hd := PixelPart.new()
	hd.add_px(-10, -10, 20, 19, navy)
	hd.add_px(-8, -8, 16, 15, skin)
	hd.add_px(-8, 3, 16, 4, skin_sh)
	# Crisp eyes facing right (+X)
	hd.add_px(0, -3, 3, 4, navy)
	hd.add_px(5, -3, 3, 4, navy)
	hd.add_px(1, -3, 1, 1, Color.WHITE)
	hd.add_px(6, -3, 1, 1, Color.WHITE)
	# Rosy cheeks
	hd.add_px(-2, 1, 3, 2, Color(0.98, 0.56, 0.52, 0.75))
	hd.add_px(6, 1, 3, 2, Color(0.98, 0.56, 0.52, 0.75))
	_head.add_child(hd)

	_hat = Node2D.new()
	_hat.position = Vector2(0.0, -8.0)
	_head.add_child(_hat)
	var ht := PixelPart.new()
	ht.add_px(-16, -2, 32, 7, navy)
	ht.add_px(-14, 0, 28, 3, hat_l)
	ht.add_px(-10, -10, 20, 10, navy)
	ht.add_px(-8, -8, 16, 7, hat_l)
	ht.add_px(-8, -4, 16, 3, band)
	ht.add_px(-8, -8, 6, 3, hat_d)
	_hat.add_child(ht)

	# Tired sweat drop indicator (shown when stamina < 25%)
	_sweat_node = Node2D.new()
	_sweat_node.position = Vector2(-11.0, -8.0)
	_sweat_node.visible = false
	_head.add_child(_sweat_node)
	var sw := PixelPart.new()
	sw.add_px(-2, -3, 4, 6, Color(0.24, 0.78, 0.98))
	sw.add_px(-1, -2, 2, 2, Color(0.86, 0.98, 1.0))
	_sweat_node.add_child(sw)

	# 6. Front Arm + Real Hand Socket holding the tool!
	_arm_front = Node2D.new()
	_arm_front.position = Vector2(6.0, -33.0)
	_rig_flip.add_child(_arm_front)
	var af := PixelPart.new()
	af.add_px(-4, -2, 8, 17, navy)
	af.add_px(-2, 0, 4, 7, shirt)
	af.add_px(-2, 7, 4, 6, skin)
	_arm_front.add_child(af)

	_hand_socket = Node2D.new()
	_hand_socket.position = Vector2(1.0, 12.0)
	_arm_front.add_child(_hand_socket)

	_held_tool = Sprite2D.new()
	_held_tool.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_held_tool.texture = SpriteLoader.load_tool_icon(_tool_id)
	_held_tool.scale = Vector2(0.95, 0.95)
	_held_tool.position = Vector2(8.0, -8.0)
	_hand_socket.add_child(_held_tool)


func set_tool(tool_id: String, with_pop: bool = true) -> void:
	_tool_id = tool_id
	if _held_tool != null:
		_held_tool.texture = SpriteLoader.load_tool_icon(tool_id)
	if with_pop:
		_equip_timer = 0.26


func set_tool_visible(vis: bool) -> void:
	if _held_tool != null:
		_held_tool.visible = vis


func set_fishing_state(phase: String, charge: float) -> void:
	_fishing_phase = phase
	_is_fishing = phase != "idle"
	_fishing_charge = charge


func get_tool_tip_global() -> Vector2:
	if _held_tool != null:
		return _held_tool.global_position
	return global_position + Vector2(16.0 * (-1.0 if facing_left else 1.0), -30.0)


func _apply_tool_grip(show_id: String, scale_mul: float = 1.0) -> void:
	if _held_tool == null:
		return
	var want_tex := SpriteLoader.load_tool_icon(show_id)
	if _held_tool.texture != want_tex:
		_held_tool.texture = want_tex

	# Per-tool exact hand-grip alignment (when rig faces +X right):
	# Handle always sits at _hand_socket (0, 0), working head always points outward (+X).
	_held_tool.flip_v = false
	_held_tool.rotation = 0.0
	if show_id == "pickaxe":
		# Handle bottom-left, steel head top-right
		_held_tool.flip_h = false
		_held_tool.position = Vector2(9.0, -9.0)
		_held_tool.scale = Vector2(0.95, 0.95) * scale_mul
	elif show_id == "hoe":
		# Original icon has handle top-right & blade bottom-left -> flip both so handle is in hand!
		_held_tool.flip_h = true
		_held_tool.flip_v = true
		_held_tool.position = Vector2(9.0, -9.0)
		_held_tool.scale = Vector2(0.95, 0.95) * scale_mul
	elif show_id == "water_can":
		# Original icon has handle right & spout left -> flip_h so spout points forward (+X)!
		_held_tool.flip_h = true
		_held_tool.position = Vector2(9.0, 2.0)
		_held_tool.scale = Vector2(0.92, 0.92) * scale_mul
	elif show_id == "rod":
		# Handle bottom-left, rod tip & hook top-right
		_held_tool.flip_h = false
		_held_tool.position = Vector2(10.0, -10.0)
		_held_tool.scale = Vector2(1.05, 1.05) * scale_mul
	else:
		# Seeds & feed bags held cleanly in the palm
		_held_tool.flip_h = false
		_held_tool.position = Vector2(5.0, -2.0)
		_held_tool.scale = Vector2(0.76, 0.76) * scale_mul


func _animate_rig(dt: float, move_vec: Vector2) -> void:
	if _rig_flip == null:
		return
	if _equip_timer > 0.0:
		_equip_timer = maxf(0.0, _equip_timer - dt)

	# Flip whole articulated rig cleanly along X
	_rig_flip.scale.x = -1.0 if facing_left else 1.0

	# Show sweat drop when stamina is low
	if _sweat_node != null:
		_sweat_node.visible = is_tired
		if is_tired:
			_sweat_node.position.y = -8.0 + fmod(_sim_time * 14.0, 6.0)

	# Ensure correct tool icon & hand grip alignment
	var show_id := "rod" if _is_fishing else _tool_id
	var pop_mul := 1.0 + sin((_equip_timer / 0.26) * PI) * 0.30 if _equip_timer > 0.0 else 1.0
	_apply_tool_grip(show_id, pop_mul)

	var breath_rate := 5.6 if is_tired else 2.8
	var breath := sin(_sim_time * breath_rate)

	if actor_state == ActorState.SAILING:
		# Seated rowing motion inside the boat
		var row_s := sin(_sim_time * 7.0) if move_vec.length() > 0.05 else sin(_sim_time * 2.2) * 0.25
		_leg_front.rotation = -0.55
		_leg_back.rotation = -0.55
		_torso.rotation = row_s * 0.14
		_head.rotation = -row_s * 0.06
		_arm_front.rotation = -0.65 + row_s * 0.55
		_arm_back.rotation = -0.55 + row_s * 0.55
		_hat.position.y = -8.0 + absf(row_s) * 1.2
		return

	if _is_fishing:
		_leg_front.rotation = 0.0
		_leg_back.rotation = 0.0
		_torso.rotation = -0.08 if _fishing_phase == "charging" else 0.06
		if _fishing_phase == "charging":
			_arm_front.rotation = lerpf(-0.4, -2.2, clampf(_fishing_charge, 0.0, 1.0))
			_arm_back.rotation = -0.35
		elif _fishing_phase == "waiting":
			_arm_front.rotation = -0.55 + sin(_sim_time * 2.6) * 0.05
			_arm_back.rotation = 0.10
		else:
			_arm_front.rotation = -0.95 + sin(_sim_time * 24.0) * 0.35
			_arm_back.rotation = -0.45
		_hand_socket.rotation = 0.35
		return

	if actor_state == ActorState.ACTION:
		var u := 1.0 - (_action_timer / maxf(0.01, _action_dur))
		_leg_front.rotation = 0.22
		_leg_back.rotation = -0.22
		if _action_kind == "hoe" or _action_kind == "pickaxe":
			# 3-phase full-body overhead swing!
			if u < 0.32:
				var p := u / 0.32
				var e := 1.0 - pow(1.0 - p, 2.0)
				_torso.rotation = lerpf(0.0, -0.18, e)
				_arm_front.rotation = lerpf(-0.2, -2.55, e)
				_arm_back.rotation = lerpf(0.0, -1.65, e)
				_hand_socket.rotation = lerpf(0.0, -0.35, e)
			elif u < 0.60:
				var p := (u - 0.32) / 0.28
				var e := 1.0 - pow(1.0 - p, 3.0)
				_torso.rotation = lerpf(-0.18, 0.24, e)
				_arm_front.rotation = lerpf(-2.55, 0.45, e)
				_arm_back.rotation = lerpf(-1.65, 0.30, e)
				_hand_socket.rotation = lerpf(-0.35, 0.42, e)
			else:
				var p := (u - 0.60) / 0.40
				_torso.rotation = lerpf(0.24, 0.0, p)
				_arm_front.rotation = lerpf(0.45, 0.0, p)
				_arm_back.rotation = lerpf(0.30, 0.0, p)
				_hand_socket.rotation = lerpf(0.42, 0.0, p)
		elif _action_kind == "water_can":
			var tilt := sin(minf(1.0, u * 1.35) * PI)
			_torso.rotation = 0.14 * tilt
			_arm_front.rotation = -0.65 - 0.35 * tilt
			_arm_back.rotation = 0.25
			_hand_socket.rotation = 0.55 * tilt
		else:
			# Seed / harvest / feed lively toss
			var sw := sin(u * PI * 2.0)
			_torso.rotation = 0.10 * sw
			_arm_front.rotation = -1.15 + sw * 0.85
			_arm_back.rotation = 0.30 - sw * 0.40
			_hand_socket.rotation = sw * 0.35
		_head.rotation = _torso.rotation * 0.5
		return

	if actor_state == ActorState.WALK:
		# REAL swinging arms and alternating stepping legs!
		var s := sin(_walk_phase)
		var amp := 0.55 if is_tired else 0.78
		_leg_front.rotation = s * amp
		_leg_back.rotation = -s * amp
		_arm_front.rotation = -s * (amp * 0.92) - 0.12
		_arm_back.rotation = s * (amp * 0.92)
		_torso.rotation = 0.10 if is_tired else 0.06
		_head.rotation = -0.04 + sin(_walk_phase * 2.0) * 0.04
		_hat.position.y = -8.0 - absf(s) * 1.8
		_hand_socket.rotation = -0.15 + s * 0.15
	else:
		# Relaxed breathing idle (or heavy panting when tired)
		_leg_front.rotation = lerpf(_leg_front.rotation, 0.0, minf(1.0, dt * 12.0))
		_leg_back.rotation = lerpf(_leg_back.rotation, 0.0, minf(1.0, dt * 12.0))
		_torso.rotation = lerpf(_torso.rotation, 0.08 if is_tired else 0.0, minf(1.0, dt * 10.0))
		_arm_front.rotation = lerpf(_arm_front.rotation, -0.18 + breath * 0.06, minf(1.0, dt * 10.0))
		_arm_back.rotation = lerpf(_arm_back.rotation, 0.08 - breath * 0.05, minf(1.0, dt * 10.0))
		_head.position.y = -45.0 + breath * (1.8 if is_tired else 0.9)
		_head.rotation = breath * 0.03
		_hat.position.y = -8.0 + breath * 0.5
		_hand_socket.rotation = lerpf(_hand_socket.rotation, 0.0, minf(1.0, dt * 10.0))
