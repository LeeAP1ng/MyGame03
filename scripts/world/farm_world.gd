class_name FarmWorld
extends Node2D

signal state_changed
signal status_message(msg: String)
signal open_modal_requested(modal_name: String)
signal build_mode_changed

class GroundCanvas extends Node2D:
	var world: FarmWorld

	func _draw() -> void:
		if world == null:
			return
		world._draw_ground_and_water(self)


class FxOverlay extends Node2D:
	var world: FarmWorld

	func _draw() -> void:
		if world == null:
			return
		world._draw_fx_overlay(self)


class CropVisual extends Node2D:
	var anim: AnimatedSprite2D
	var sway_mat: ShaderMaterial
	var crop_id: String = ""
	var stage: int = 0
	var rustle_timer: float = 0.0
	var step_cooldown: float = 0.0

	func _init() -> void:
		anim = AnimatedSprite2D.new()
		anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var sh: Shader = load("res://assets/shaders/foliage_sway.gdshader")
		if sh != null:
			sway_mat = ShaderMaterial.new()
			sway_mat.shader = sh
			sway_mat.set_shader_parameter("sway_strength", 1.8)
			sway_mat.set_shader_parameter("sway_speed", 2.1)
			sway_mat.set_shader_parameter("phase_offset", randf_range(0.0, TAU))
			anim.material = sway_mat
		var names := ["wheat", "carrot", "strawberry"]
		var sheet := SpriteLoader.load_sprite("crops_sheet.png")
		var sf := SpriteFrames.new()
		if sf.has_animation("default"):
			sf.remove_animation("default")
		for r in range(names.size()):
			for st in range(4):
				var aname := "%s_%d" % [names[r], st]
				sf.add_animation(aname)
				sf.set_animation_speed(aname, 2.4 + float(st) * 0.35)
				sf.set_animation_loop(aname, true)
				for sub in range(2):
					var at := AtlasTexture.new()
					at.atlas = sheet
					at.region = Rect2(float((st * 2 + sub) * 32), float(r * 32), 32.0, 32.0)
					sf.add_frame(aname, at)
		anim.sprite_frames = sf
		anim.scale = Vector2(2.0, 2.0)
		anim.position = Vector2(0, -20)
		add_child(anim)

	func set_crop(cid: String, st_val: int) -> void:
		if crop_id != cid or stage != st_val:
			crop_id = cid
			stage = st_val
			var key := "%s_%d" % [cid, clampi(st_val, 0, 3)]
			if anim.sprite_frames.has_animation(key):
				anim.play(key)
			if sway_mat != null:
				sway_mat.set_shader_parameter("sway_strength", 0.6 + float(clampi(st_val, 0, 3)) * 0.65)

	func trigger_rustle() -> void:
		rustle_timer = 0.34

	func _process(dt: float) -> void:
		if step_cooldown > 0.0:
			step_cooldown -= dt
		if rustle_timer > 0.0:
			rustle_timer = maxf(0.0, rustle_timer - dt)
			var t := rustle_timer / 0.34
			var sx := 2.0 * (1.0 + sin(t * PI * 3.0) * 0.14)
			var sy := 2.0 * (1.0 - sin(t * PI * 3.0) * 0.10)
			anim.scale = Vector2(sx, sy)
			if sway_mat != null:
				sway_mat.set_shader_parameter("shake_intensity", t * 0.65)
				sway_mat.set_shader_parameter("hit_flash", t * 0.45)
		else:
			anim.scale = anim.scale.lerp(Vector2(2.0, 2.0), minf(1.0, dt * 14.0))
			if sway_mat != null:
				sway_mat.set_shader_parameter("shake_intensity", 0.0)
				sway_mat.set_shader_parameter("hit_flash", 0.0)


class PixelParticle extends Node2D:
	var vel: Vector2
	var grav: float
	var life: float
	var max_life: float
	var col: Color
	var px_size: float = 5.0

	func _ready() -> void:
		z_index = 18

	func _process(dt: float) -> void:
		life -= dt
		vel.y += grav * dt
		position += vel * dt
		queue_redraw()
		if life <= 0.0:
			queue_free()

	func _draw() -> void:
		var a := clampf(life / (max_life * 0.4), 0.0, 1.0)
		draw_rect(Rect2(-px_size * 0.5, -px_size * 0.5, px_size, px_size), Color(col.r, col.g, col.b, a))


class FloatingPopup extends Node2D:
	var text: String = ""
	var color: Color = Color(1.0, 0.96, 0.72)
	var life: float = 1.25
	var elapsed: float = 0.0
	var lbl: Label

	func _ready() -> void:
		z_index = 25
		scale = Vector2(0.65, 0.65)
		lbl = Label.new()
		var ui_font := SpriteLoader.get_ui_font()
		if ui_font != null:
			lbl.add_theme_font_override("font", ui_font)
		lbl.text = text
		lbl.position = Vector2(-95, -20)
		lbl.custom_minimum_size = Vector2(190, 28)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 16)
		lbl.add_theme_color_override("font_color", color)
		lbl.add_theme_color_override("font_outline_color", Color(0.18, 0.11, 0.06))
		lbl.add_theme_constant_override("outline_size", 5)
		add_child(lbl)

	func _process(dt: float) -> void:
		elapsed += dt
		life -= dt
		position.y -= dt * (44.0 if elapsed < 0.22 else 30.0)
		if elapsed < 0.14:
			var p := elapsed / 0.14
			var s := lerpf(0.65, 1.12, 1.0 - pow(1.0 - p, 3.0))
			scale = Vector2(s, s)
		else:
			scale = scale.lerp(Vector2.ONE, minf(1.0, dt * 14.0))
		modulate.a = clampf(life / 0.35, 0.0, 1.0)
		if life <= 0.0:
			queue_free()


var state: FarmState = FarmState.new()
var farmer_grid: Vector2 = Vector2(8.0, 8.2)
var hover_grid: Vector2i = Vector2i(-1, -1)
var input_blocked: bool = false

var _sim_time: float = 0.0
var _action_timer: float = 0.0
var _action_dur: float = 0.38
var _active_tool_anim: String = ""
var _water_stream_timer: float = 0.0
var _action_target_iso: Vector2 = Vector2.ZERO
var _farmer_facing_left: bool = false

var _cam: Camera2D
var _zoom_val: float = 0.78
var _pan_offset: Vector2 = Vector2.ZERO
var _is_panning: bool = false
var _is_drag_farming: bool = false
var _last_drag_grid: Vector2i = Vector2i(-99, -99)

var fishing_phase: String = "idle"
var fishing_charge: float = 0.1
var fishing_charge_dir: float = 1.0
var fishing_aim_grid: Vector2 = Vector2(22.0, 17.5)
var fishing_bobber_grid: Vector2 = Vector2.ZERO
var fishing_wait_timer: float = 0.0
var fishing_bite_timer: float = 0.0
var fishing_reel_progress: float = 0.38
var fish_shadow_grid: Vector2 = Vector2(21.5, 18.2)

var _tiles: Dictionary = {}
var _canvas_mod: CanvasModulate
var _atmosphere_layer: CanvasLayer
var _atmosphere_mat: ShaderMaterial
var _ground: GroundCanvas
var _fx_overlay: FxOverlay
var _ysort: Node2D
var _farmer: FarmerActor
var _crop_nodes: Dictionary = {}
var _animal_nodes: Array[AnimalActor] = []
var _trees: Array[Dictionary] = []
var _order_badge: Label
var _fish_shadows: Array[Dictionary] = []
var _ambient_motes: Array[Dictionary] = []

var boat_grid: Vector2 = Vector2(22.5, 22.0)
var is_sailing: bool = false
var _boat_node: Node2D
var _boat_sprite: Sprite2D
var _boat_prompt: Label
var _boat_wake_timer: float = 0.0
var _object_nodes: Dictionary = {}

var build_mode: bool = false
var build_def_id: String = ""
var build_move_uid: int = 0
var build_demolish: bool = false
var _build_ghost: Sprite2D

var _shake_trauma: float = 0.0
var _shake_t: float = 0.0
var _footstep_timer: float = 0.0
var _day_warmth: float = 0.25
var _night_factor: float = 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ensure_input_actions()
	_load_tile_textures()

	_canvas_mod = CanvasModulate.new()
	_canvas_mod.color = Color.WHITE
	add_child(_canvas_mod)

	_setup_atmosphere_overlay()
	_setup_seamless_ocean()

	_ground = GroundCanvas.new()
	_ground.world = self
	_ground.z_index = -10
	_ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_ground)

	_ysort = Node2D.new()
	_ysort.y_sort_enabled = true
	_ysort.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_ysort)

	_fx_overlay = FxOverlay.new()
	_fx_overlay.world = self
	_fx_overlay.z_index = 15
	_fx_overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_fx_overlay)

	_cam = Camera2D.new()
	_cam.position = IsoMath.grid_to_iso(farmer_grid.x, farmer_grid.y)
	_cam.zoom = Vector2.ONE * _zoom_val
	_cam.position_smoothing_enabled = true
	_cam.position_smoothing_speed = 8.0
	add_child(_cam)

	_build_ghost = Sprite2D.new()
	_build_ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_build_ghost.z_index = 16
	_build_ghost.visible = false
	add_child(_build_ghost)

	_sync_objects()
	_build_boat()
	_build_farmer()
	_sync_crops()
	_sync_animals()
	_init_fish_shadows()
	_init_ambient_motes()
	emit_signal("state_changed")


func _setup_atmosphere_overlay() -> void:
	_atmosphere_layer = CanvasLayer.new()
	_atmosphere_layer.layer = 1
	add_child(_atmosphere_layer)

	var overlay := ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh: Shader = load("res://assets/shaders/warm_vignette.gdshader")
	if sh != null:
		_atmosphere_mat = ShaderMaterial.new()
		_atmosphere_mat.shader = sh
		overlay.material = _atmosphere_mat
	else:
		overlay.color = Color(0, 0, 0, 0)
	_atmosphere_layer.add_child(overlay)


func _build_shore_sdf_texture() -> ImageTexture:
	var w := 352
	var h := 240
	var img := Image.create(w, h, false, Image.FORMAT_R8)
	var min_x := -4.0
	var min_y := -4.0
	var size_x := float(IsoMath.MAP_W) + 8.0
	var size_y := float(IsoMath.MAP_H) + 8.0

	for py in range(h):
		var gy := min_y + (float(py) + 0.5) / float(h) * size_y
		for px in range(w):
			var gx := min_x + (float(px) + 0.5) / float(w) * size_x
			var signed_d := IsoMath.island_signed_distance(gx, gy)
			var enc := clampf(0.5 + signed_d / 8.0, 0.0, 1.0)
			img.set_pixel(px, py, Color(enc, enc, enc, 1.0))

	return ImageTexture.create_from_image(img)


func _setup_seamless_ocean() -> void:
	var sdf_tex := _build_shore_sdf_texture()
	var sdf_min := Vector2(-4.0, -4.0)
	var sdf_size := Vector2(float(IsoMath.MAP_W) + 8.0, float(IsoMath.MAP_H) + 8.0)

	var ocean := ColorRect.new()
	ocean.position = Vector2(-1400.0, -1000.0)
	ocean.size = Vector2(9200.0, 5200.0)
	ocean.z_index = -20
	ocean.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ocean.color = Color(0.09, 0.68, 0.86, 1.0)
	var ocean_sh: Shader = load("res://assets/shaders/tropical_ocean.gdshader")
	if ocean_sh != null:
		var mat := ShaderMaterial.new()
		mat.shader = ocean_sh
		mat.set_shader_parameter("shore_sdf_tex", sdf_tex)
		mat.set_shader_parameter("sdf_grid_min", sdf_min)
		mat.set_shader_parameter("sdf_grid_size", sdf_size)
		mat.set_shader_parameter("tile_size", Vector2(IsoMath.TILE_W, IsoMath.TILE_H))
		ocean.material = mat
	add_child(ocean)

	# Seamless curved organic grass & winding sandy beaches (replaces square beach/grass tile edges)
	var terrain := ColorRect.new()
	terrain.position = Vector2(-1400.0, -1000.0)
	terrain.size = Vector2(9200.0, 5200.0)
	terrain.z_index = -12
	terrain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	terrain.color = Color(0.45, 0.78, 0.30, 1.0)
	var terr_sh: Shader = load("res://assets/shaders/island_terrain.gdshader")
	if terr_sh != null:
		var tmat := ShaderMaterial.new()
		tmat.shader = terr_sh
		tmat.set_shader_parameter("shore_sdf_tex", sdf_tex)
		tmat.set_shader_parameter("sdf_grid_min", sdf_min)
		tmat.set_shader_parameter("sdf_grid_size", sdf_size)
		tmat.set_shader_parameter("tile_size", Vector2(IsoMath.TILE_W, IsoMath.TILE_H))
		terrain.material = tmat
	add_child(terrain)

	# World-space shoreline surf & animated pixel foam overlaying every island's beach-ocean border
	var foam := ColorRect.new()
	foam.position = Vector2(-1400.0, -1000.0)
	foam.size = Vector2(9200.0, 5200.0)
	foam.z_index = -9
	foam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foam.color = Color(1.0, 1.0, 1.0, 0.0)
	var foam_sh: Shader = load("res://assets/shaders/shoreline_foam.gdshader")
	if foam_sh != null:
		var fmat := ShaderMaterial.new()
		fmat.shader = foam_sh
		fmat.set_shader_parameter("shore_sdf_tex", sdf_tex)
		fmat.set_shader_parameter("sdf_grid_min", sdf_min)
		fmat.set_shader_parameter("sdf_grid_size", sdf_size)
		fmat.set_shader_parameter("tile_size", Vector2(IsoMath.TILE_W, IsoMath.TILE_H))
		fmat.set_shader_parameter("pier_rect", Vector4(
			float(IsoMath.PIER_RECT.position.x),
			float(IsoMath.PIER_RECT.position.y),
			float(IsoMath.PIER_RECT.size.x),
			float(IsoMath.PIER_RECT.size.y)
		))
		foam.material = fmat
	add_child(foam)


func _init_ambient_motes() -> void:
	_ambient_motes.clear()
	for i in range(26):
		_ambient_motes.append({
			"grid": Vector2(randf_range(2.5, 22.5), randf_range(2.5, 16.5)),
			"vel": Vector2(randf_range(-0.18, 0.24), randf_range(-0.14, 0.14)),
			"phase": randf_range(0.0, TAU),
			"height": randf_range(18.0, 92.0),
			"size": randf_range(2.5, 4.5),
		})


func _add_trauma(amount: float) -> void:
	_shake_trauma = clampf(_shake_trauma + amount, 0.0, 1.0)


func _step_camera_shake(dt: float) -> void:
	if _cam == null:
		return
	if _shake_trauma <= 0.0:
		_cam.offset = Vector2.ZERO
		return
	var real_dt := dt / maxf(Engine.time_scale, 0.0001)
	_shake_trauma = maxf(_shake_trauma - 2.4 * real_dt, 0.0)
	var shake := _shake_trauma * _shake_trauma
	_shake_t += real_dt * 32.0
	_cam.offset = Vector2(
		9.0 * shake * sin(_shake_t * 1.7),
		6.0 * shake * sin(_shake_t * 2.3)
	)
	if _shake_trauma == 0.0:
		_cam.offset = Vector2.ZERO


func _load_tile_textures() -> void:
	for k in ["grass_0", "grass_1", "grass_flower", "path", "ranch", "beach", "pier", "soil_dry", "soil_wet", "water_0", "water_1", "water_2", "water_3"]:
		_tiles[k] = SpriteLoader.load_tile("tile_%s.png" % k)


func _ensure_input_actions() -> void:
	var bindings := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"interact": [KEY_E, KEY_SPACE],
	}
	for act in bindings.keys():
		if not InputMap.has_action(act):
			InputMap.add_action(act)
		if InputMap.action_get_events(act).is_empty():
			for kc in bindings[act]:
				var ev := InputEventKey.new()
				ev.physical_keycode = kc
				InputMap.action_add_event(act, ev)


func _object_anchor(def_id: String, origin: Vector2i) -> Vector2:
	var size: Vector2i = PlaceableCatalog.get_def(def_id).get("size", Vector2i.ONE)
	return IsoMath.grid_to_iso(float(origin.x) + float(size.x) * 0.5, float(origin.y) + float(size.y) - 0.12)


func _object_sprite_scale(def_id: String, tex: Texture2D) -> float:
	var def := PlaceableCatalog.get_def(def_id)
	var size: Vector2i = def.get("size", Vector2i.ONE)
	return float(size.x) * IsoMath.TILE_W * float(def.get("fill", 1.0)) / maxf(1.0, float(tex.get_width()))


func _create_object_node(obj: Dictionary) -> Node2D:
	var def_id := String(obj["def_id"])
	var def := PlaceableCatalog.get_def(def_id)
	var cell: Vector2i = obj["cell"]
	var holder := Node2D.new()
	holder.set_meta("def_id", def_id)
	_ysort.add_child(holder)

	var sh_size: Vector2i = def.get("shadow", Vector2i(64, 24))
	var shadow := Sprite2D.new()
	shadow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shadow.texture = SpriteLoader.get_shadow_texture(sh_size.x, sh_size.y)
	shadow.position = Vector2(0, 2)
	holder.add_child(shadow)

	var sp := Sprite2D.new()
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.texture = SpriteLoader.load_sprite(String(def["sprite"]))
	var sc := _object_sprite_scale(def_id, sp.texture)
	if def_id == "tree":
		sc *= 1.0 + float((cell.x * 7 + cell.y * 13) % 4) * 0.05
	sp.scale = Vector2.ONE * sc
	sp.position = Vector2(0, -float(sp.texture.get_height()) * sc * 0.45)
	holder.add_child(sp)

	if def_id == "tree":
		var phase := fmod(float(cell.x) * 1.1 + float(cell.y) * 0.7, TAU)
		var mat: ShaderMaterial = null
		var foliage_shader: Shader = load("res://assets/shaders/foliage_sway.gdshader")
		if foliage_shader != null:
			mat = ShaderMaterial.new()
			mat.shader = foliage_shader
			mat.set_shader_parameter("sway_strength", 2.8 + float((cell.x + cell.y) % 3) * 0.55)
			mat.set_shader_parameter("sway_speed", 1.55 + float(cell.x % 3) * 0.18)
			mat.set_shader_parameter("phase_offset", phase)
			sp.material = mat
		_trees.append({"uid": int(obj["uid"]), "holder": holder, "sprite": sp, "mat": mat, "grid": IsoMath.cell_center(cell), "shake": 0.0, "cooldown": 0.0, "phase": phase})
	elif def_id == "order_board":
		_order_badge = Label.new()
		_order_badge.text = "!"
		_order_badge.position = Vector2(14, -float(sp.texture.get_height()) * sc - 20.0)
		_order_badge.add_theme_font_size_override("font_size", 22)
		_order_badge.add_theme_color_override("font_color", Color(1.0, 0.88, 0.20))
		_order_badge.add_theme_color_override("font_outline_color", Color(0.58, 0.14, 0.08))
		_order_badge.add_theme_constant_override("outline_size", 5)
		_order_badge.set_meta("base_y", _order_badge.position.y)
		holder.add_child(_order_badge)
	return holder


func _sync_objects() -> void:
	var grid := state.grid
	for uid in _object_nodes.keys():
		var node: Node2D = _object_nodes[uid]
		var obj := grid.get_object(uid)
		if obj.is_empty() or String(node.get_meta("def_id")) != String(obj["def_id"]):
			if String(node.get_meta("def_id")) == "order_board":
				_order_badge = null
			node.queue_free()
			_object_nodes.erase(uid)
	_trees = _trees.filter(func(t: Dictionary) -> bool: return _object_nodes.has(int(t["uid"])))

	for uid in grid.objects.keys():
		var obj: Dictionary = grid.objects[uid]
		var node: Node2D = _object_nodes.get(uid, null)
		if node == null:
			node = _create_object_node(obj)
			_object_nodes[uid] = node
		node.position = _object_anchor(String(obj["def_id"]), obj["cell"])
		node.modulate = Color(1, 1, 1, 0.35) if int(uid) == build_move_uid else Color.WHITE
		var data: Dictionary = obj["data"]
		if data.has("max_hp"):
			var hp := int(data["hp"])
			node.visible = hp > 0
			if hp > 0:
				var s := 0.85 + (float(hp) / maxf(1.0, float(data["max_hp"]))) * 0.15
				node.scale = Vector2(s, s)


func _first_object(def_id: String) -> Dictionary:
	var objs := state.grid.objects_of(def_id)
	return objs[0] if not objs.is_empty() else {}


func _build_boat() -> void:
	_boat_node = Node2D.new()
	_boat_node.position = IsoMath.grid_to_iso(boat_grid.x, boat_grid.y)
	_ysort.add_child(_boat_node)

	var shadow := Sprite2D.new()
	shadow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shadow.texture = SpriteLoader.get_shadow_texture(86, 26)
	shadow.position = Vector2(0, 12)
	_boat_node.add_child(shadow)

	_boat_sprite = Sprite2D.new()
	_boat_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_boat_sprite.texture = SpriteLoader.load_sprite("boat.png")
	_boat_sprite.scale = Vector2(1.85, 1.85)
	_boat_sprite.position = Vector2(0, -10)
	_boat_node.add_child(_boat_sprite)

	_boat_prompt = Label.new()
	var ui_font := SpriteLoader.get_ui_font()
	if ui_font != null:
		_boat_prompt.add_theme_font_override("font", ui_font)
	_boat_prompt.position = Vector2(-95, -82)
	_boat_prompt.custom_minimum_size = Vector2(190, 24)
	_boat_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boat_prompt.add_theme_font_size_override("font_size", 14)
	_boat_prompt.add_theme_color_override("font_color", Color(1.0, 0.96, 0.56))
	_boat_prompt.add_theme_color_override("font_outline_color", Color(0.08, 0.15, 0.26))
	_boat_prompt.add_theme_constant_override("outline_size", 5)
	_boat_prompt.visible = false
	_boat_node.add_child(_boat_prompt)


func _find_nearby_landing_spot(origin: Vector2) -> Vector2:
	var best := Vector2(-1.0, -1.0)
	var best_d := 999.0
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var tx := int(floor(origin.x)) + dx
			var ty := int(floor(origin.y)) + dy
			var cand := Vector2(float(tx) + 0.5, float(ty) + 0.5)
			if state.grid.is_walkable(cand.x, cand.y):
				var d := origin.distance_to(cand)
				if d < best_d and d <= 2.35:
					best_d = d
					best = cand
	return best


func _board_boat() -> void:
	is_sailing = true
	farmer_grid = boat_grid
	_farmer.actor_state = WorldActor.ActorState.SAILING
	_farmer.set_tool_visible(false)
	var b_iso := IsoMath.grid_to_iso(boat_grid.x, boat_grid.y)
	_spawn_pixel_burst(b_iso, [Color(0.88, 0.99, 1.0), Color(0.28, 0.88, 0.94)], 10, 68.0)
	_spawn_popup(b_iso, "扬帆出海！WASD 划船", Color(0.58, 0.98, 1.0))
	emit_signal("status_message", "正在划船出海！WASD 控制方向，靠近任意海岛按 E 或点击岸边即可登岛")


func _disembark_boat(landing: Vector2) -> void:
	is_sailing = false
	farmer_grid = landing
	_farmer.actor_state = WorldActor.ActorState.IDLE
	_farmer.set_tool_visible(true)
	_farmer.position = IsoMath.grid_to_iso(farmer_grid.x, farmer_grid.y)
	var l_iso := IsoMath.grid_to_iso(landing.x, landing.y)
	_spawn_pixel_burst(l_iso, [Color(0.98, 0.88, 0.56), Color(0.88, 0.99, 1.0)], 8, 56.0)
	_spawn_popup(l_iso, "成功登岛！", Color(1.0, 0.94, 0.45))
	emit_signal("status_message", "已靠岸登岛，小船停泊在岸边随时可再次登船")


func _is_water_at(gx: float, gy: float) -> bool:
	return state.grid.is_water(Vector2i(int(floor(gx)), int(floor(gy))))


func _build_farmer() -> void:
	_farmer = FarmerActor.new()
	_farmer.position = IsoMath.grid_to_iso(farmer_grid.x, farmer_grid.y)
	_ysort.add_child(_farmer)
	_farmer.set_tool(state.selected_tool, false)


func _init_fish_shadows() -> void:
	_fish_shadows.clear()
	for i in range(6):
		_fish_shadows.append({
			"pos": Vector2(12.0 + float(i) * 2.5, 18.8 + sin(float(i)) * 1.4),
			"vel": Vector2(0.55 if i % 2 == 0 else -0.55, 0.18),
		})


func _sync_crops() -> void:
	var active_keys := {}
	for k in state.plots.keys():
		var p: Dictionary = state.plots[k]
		var crop_id := String(p["crop_id"])
		if crop_id == "":
			continue
		active_keys[k] = true
		var cv: CropVisual
		if _crop_nodes.has(k):
			cv = _crop_nodes[k]
		else:
			cv = CropVisual.new()
			cv.position = IsoMath.grid_to_iso(float(p["gx"]) + 0.5, float(p["gy"]) + 0.5)
			_ysort.add_child(cv)
			_crop_nodes[k] = cv
		cv.set_crop(crop_id, int(p["stage"]))

	for k in _crop_nodes.keys():
		if not active_keys.has(k):
			var old: Node = _crop_nodes[k]
			old.queue_free()
			_crop_nodes.erase(k)


func _sync_animals() -> void:
	if _animal_nodes.size() != state.animals.size():
		for av in _animal_nodes:
			av.queue_free()
		_animal_nodes.clear()
		for a in state.animals:
			var av := AnimalActor.new(String(a["kind"]))
			_ysort.add_child(av)
			_animal_nodes.append(av)

	for i in range(state.animals.size()):
		var a: Dictionary = state.animals[i]
		var av := _animal_nodes[i]
		var apos: Vector2 = a["pos"]
		av.position = IsoMath.grid_to_iso(apos.x, apos.y)
		if bool(a["produce_ready"]):
			av.badge.text = "蛋!" if String(a["kind"]) == "chicken" else "奶!"
			av.badge.add_theme_color_override("font_color", Color(1.0, 0.90, 0.25))
		elif bool(a["fed_today"]):
			av.badge.text = "已喂"
			av.badge.add_theme_color_override("font_color", Color(1.0, 0.56, 0.68))
		else:
			av.badge.text = "饿"
			av.badge.add_theme_color_override("font_color", Color(0.95, 0.95, 0.92))


func _process(dt: float) -> void:
	_sim_time += dt
	state.advance_time(dt * 3.2)

	_step_movement(dt)
	if _water_stream_timer > 0.0:
		_water_stream_timer = maxf(0.0, _water_stream_timer - dt)
	_step_animals(dt)
	_step_trees_and_crop_interactions(dt)
	_step_fishing(dt)
	_step_fish_shadows(dt)
	_step_ambient_motes(dt)
	_step_camera_shake(dt)
	_update_daylight()
	_update_order_badge()

	if _farmer != null:
		_farmer.set_energy_ratio(float(state.energy) / maxf(1.0, float(state.max_energy)))
		_farmer.set_fishing_state(fishing_phase, fishing_charge)
		var move_v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		var is_walking := (not is_sailing and fishing_phase == "idle" and move_v.length() >= 0.05)
		_farmer.step_actor(dt, is_walking, move_v)
		if is_walking:
			_footstep_timer -= dt
			if _footstep_timer <= 0.0:
				_footstep_timer = 0.24
				var f_iso := IsoMath.grid_to_iso(farmer_grid.x, farmer_grid.y)
				_spawn_pixel_burst(f_iso + Vector2(0.0, 2.0), [Color(0.92, 0.88, 0.74, 0.85), Color(0.80, 0.76, 0.62, 0.75)], 2, 18.0)

	var mpos := get_global_mouse_position()
	var mg := IsoMath.iso_to_grid(mpos)
	hover_grid = Vector2i(int(floor(mg.x)), int(floor(mg.y)))

	var target_cam := IsoMath.grid_to_iso(farmer_grid.x, farmer_grid.y) + _pan_offset
	_cam.position = _cam.position.lerp(target_cam, minf(1.0, dt * 8.0))
	_cam.zoom = _cam.zoom.lerp(Vector2.ONE * _zoom_val, minf(1.0, dt * 10.0))

	_update_build_ghost()
	_ground.queue_redraw()
	_fx_overlay.queue_redraw()


func _step_movement(dt: float) -> void:
	if _action_timer > 0.0:
		_action_timer = maxf(0.0, _action_timer - dt)

	# Gentle wave bobbing on the wooden boat
	var boat_bob := sin(_sim_time * 3.2) * 3.2
	if _boat_node != null:
		_boat_node.position = IsoMath.grid_to_iso(boat_grid.x, boat_grid.y) + Vector2(0.0, boat_bob)

	if fishing_phase != "idle":
		return

	# Handle boat boarding / disembarking via E / Space
	if not input_blocked and Input.is_action_just_pressed("interact"):
		if is_sailing:
			var land := _find_nearby_landing_spot(boat_grid)
			if land.x >= 0.0:
				_disembark_boat(land)
				return
			else:
				emit_signal("status_message", "请先划到海岛沙滩或木码头附近再靠岸登岛！")
		elif farmer_grid.distance_to(boat_grid) <= 2.6:
			_board_boat()
			return

	# Update floating boat interaction prompt
	if _boat_prompt != null:
		if is_sailing:
			var can_land := _find_nearby_landing_spot(boat_grid).x >= 0.0
			_boat_prompt.visible = can_land
			if can_land:
				_boat_prompt.text = "按 E / 点击 靠岸登岛"
		else:
			var near_boat := farmer_grid.distance_to(boat_grid) <= 2.6
			_boat_prompt.visible = near_boat
			if near_boat:
				_boat_prompt.text = "按 E / 点击 登船出海"

	var move := Input.get_vector("move_left", "move_right", "move_up", "move_down")

	# Sailing mode: row across the entire archipelago ocean!
	if is_sailing:
		if move.length() >= 0.05:
			var sdir := move.normalized()
			var boat_speed := 8.2 * (_farmer.get_speed_multiplier() if _farmer != null else 1.0)
			var bnx := clampf(boat_grid.x + sdir.x * boat_speed * dt, 1.0, float(IsoMath.MAP_W) - 1.0)
			var bny := clampf(boat_grid.y + sdir.y * boat_speed * dt, 1.0, float(IsoMath.MAP_H) - 1.0)
			var cur_in_water := _is_water_at(boat_grid.x, boat_grid.y)
			if _is_water_at(bnx, boat_grid.y) or (not cur_in_water and IsoMath.island_signed_distance(bnx, boat_grid.y) > IsoMath.island_signed_distance(boat_grid.x, boat_grid.y)):
				boat_grid.x = bnx
			if _is_water_at(boat_grid.x, bny) or (not cur_in_water and IsoMath.island_signed_distance(boat_grid.x, bny) > IsoMath.island_signed_distance(boat_grid.x, boat_grid.y)):
				boat_grid.y = bny
			if absf(move.x) > 0.08:
				_farmer_facing_left = move.x < 0.0
			if _farmer != null:
				_farmer.set_facing_left(_farmer_facing_left)
			if _boat_sprite != null:
				_boat_sprite.flip_h = _farmer_facing_left
			_pan_offset = _pan_offset.lerp(Vector2.ZERO, minf(1.0, dt * 4.5))
			_boat_wake_timer -= dt
			if _boat_wake_timer <= 0.0:
				_boat_wake_timer = 0.09
				var b_iso := IsoMath.grid_to_iso(boat_grid.x, boat_grid.y) + Vector2(0.0, 8.0)
				_spawn_pixel_burst(b_iso, [Color(0.92, 0.99, 1.0), Color(0.32, 0.90, 0.96)], 2, 24.0)
		farmer_grid = boat_grid
		_boat_node.position = IsoMath.grid_to_iso(boat_grid.x, boat_grid.y) + Vector2(0.0, boat_bob)
		if _farmer != null:
			_farmer.position = _boat_node.position + Vector2(0.0, -8.0)
		return

	if move.length() < 0.05:
		return

	var dir := move.normalized()
	var speed := 4.8 * (_farmer.get_speed_multiplier() if _farmer != null else 1.0)
	var nx := farmer_grid.x + dir.x * speed * dt
	var ny := farmer_grid.y + dir.y * speed * dt
	if state.grid.is_walkable(nx, farmer_grid.y):
		farmer_grid.x = nx
	if state.grid.is_walkable(farmer_grid.x, ny):
		farmer_grid.y = ny

	if absf(move.x) > 0.08:
		_farmer_facing_left = move.x < 0.0
	if _farmer != null:
		_farmer.set_facing_left(_farmer_facing_left)
		_farmer.position = IsoMath.grid_to_iso(farmer_grid.x, farmer_grid.y)
	_pan_offset = _pan_offset.lerp(Vector2.ZERO, minf(1.0, dt * 4.5))


func on_tool_switched(tool_id: String) -> void:
	if _farmer != null:
		_farmer.set_tool(tool_id, true)
	var names := {
		"hoe": "铁锄头",
		"water_can": "海蓝水壶",
		"seed_wheat": "小麦种子",
		"seed_carrot": "胡萝卜种子",
		"seed_strawberry": "草莓种子",
		"wheat_feed": "干草饲料",
		"rod": "海钓竹竿",
		"pickaxe": "采矿铁镐",
	}
	var t_iso := IsoMath.grid_to_iso(farmer_grid.x, farmer_grid.y)
	_spawn_pixel_burst(t_iso + Vector2(0, -68), [Color(1.0, 0.90, 0.35), Color(0.85, 0.98, 1.0)], 4, 48.0)
	_spawn_popup(t_iso + Vector2(0, -18), "装备：%s" % String(names.get(tool_id, tool_id)), Color(1.0, 0.95, 0.62))


func _step_animals(dt: float) -> void:
	for i in range(state.animals.size()):
		var a: Dictionary = state.animals[i]
		var pos: Vector2 = a["pos"]
		var tgt: Vector2 = a["target"]
		var delta := tgt - pos

		if i >= _animal_nodes.size():
			continue
		var av := _animal_nodes[i]
		if av.react_cooldown > 0.0:
			av.react_cooldown -= dt

		# Farmer proximity cute reaction
		if farmer_grid.distance_to(pos) < 1.15 and av.react_cooldown <= 0.0:
			av.react_cooldown = 2.6
			av.trigger_happy(0.75)
			_spawn_pixel_burst(av.position + Vector2(0, -34), [Color(1.0, 0.42, 0.60), Color(1.0, 0.72, 0.80)], 4, 52.0)

		var moving_now := false
		if av.actor_state != WorldActor.ActorState.HAPPY:
			if delta.length() < 0.12:
				av.ai_timer -= dt
				if av.ai_timer <= 0.0:
					var r := randf()
					if r < 0.48:
						a["target"] = _pick_animal_target(String(a["kind"]), pos)
						av.ai_mode = "walk"
						av.ai_timer = randf_range(1.4, 2.8)
					elif r < 0.78:
						av.ai_mode = "peck" if String(a["kind"]) == "chicken" else "graze"
						av.ai_timer = randf_range(1.6, 2.8)
					else:
						av.ai_mode = "idle"
						av.ai_timer = randf_range(1.2, 2.4)
			else:
				var step := delta.normalized() * (1.05 if String(a["kind"]) == "chicken" else 0.68) * dt
				pos += step
				a["pos"] = pos
				if absf(step.x) > 0.001:
					av.set_facing_left(step.x < 0.0)
				moving_now = true

		av.position = IsoMath.grid_to_iso(pos.x, pos.y)
		av.step_actor(dt, moving_now)


func _pick_animal_target(kind: String, fallback: Vector2) -> Vector2:
	var min_x := 15.6 if kind == "chicken" else 18.8
	var max_x := 18.8 if kind == "chicken" else 22.6
	for _i in range(8):
		var cand := Vector2(randf_range(min_x, max_x), randf_range(5.8, 10.6))
		if state.grid.is_walkable(cand.x, cand.y) and state.grid.get_terrain(WorldGrid.cell_of(cand)) == WorldGrid.Terrain.RANCH:
			return cand
	return fallback


func _step_trees_and_crop_interactions(dt: float) -> void:
	# Trees: shader-anchored wind sway + interactive shake & falling apple/leaf particles when farmer approaches
	for tree_item in _trees:
		var sp: Sprite2D = tree_item["sprite"]
		var mat: ShaderMaterial = tree_item.get("mat", null)
		var gp: Vector2 = tree_item["grid"]
		var ph: float = float(tree_item["phase"])
		if float(tree_item["cooldown"]) > 0.0:
			tree_item["cooldown"] = float(tree_item["cooldown"]) - dt
		if farmer_grid.distance_to(gp) < 1.25 and float(tree_item["cooldown"]) <= 0.0:
			tree_item["cooldown"] = 1.6
			tree_item["shake"] = 0.48
			_add_trauma(0.10)
			_spawn_pixel_burst(IsoMath.grid_to_iso(gp.x, gp.y) + Vector2(0, -68), [Color(0.32, 0.80, 0.28), Color(0.94, 0.24, 0.24), Color(0.56, 0.88, 0.36)], 6, 30.0)
		var sh: float = float(tree_item["shake"])
		if sh > 0.0:
			sh = maxf(0.0, sh - dt)
			tree_item["shake"] = sh
			if mat != null:
				mat.set_shader_parameter("shake_intensity", clampf(sh / 0.48, 0.0, 1.0))
			else:
				sp.rotation = sin(sh * 38.0) * 0.07
		else:
			if mat != null:
				mat.set_shader_parameter("shake_intensity", 0.0)
				sp.rotation = 0.0
			else:
				sp.rotation = sin(_sim_time * 1.6 + ph) * 0.025

	# Crops: interactive rustle when farmer brushes through them
	for k in _crop_nodes.keys():
		var cv: CropVisual = _crop_nodes[k]
		var parts := String(k).split(",")
		if parts.size() == 2:
			var cgrid := Vector2(float(parts[0]) + 0.5, float(parts[1]) + 0.5)
			if farmer_grid.distance_to(cgrid) < 0.72 and cv.step_cooldown <= 0.0:
				cv.step_cooldown = 0.75
				cv.trigger_rustle()
				_spawn_pixel_burst(cv.position + Vector2(0, -14), [Color(0.42, 0.84, 0.34), Color(0.94, 0.84, 0.32)], 3, 42.0)


func _step_fishing(dt: float) -> void:
	if fishing_phase == "charging":
		fishing_charge += fishing_charge_dir * dt * 1.15
		if fishing_charge >= 1.0:
			fishing_charge = 1.0
			fishing_charge_dir = -1.0
		elif fishing_charge <= 0.10:
			fishing_charge = 0.10
			fishing_charge_dir = 1.0
		emit_signal("state_changed")
	elif fishing_phase == "waiting":
		fishing_wait_timer -= dt
		fish_shadow_grid = fish_shadow_grid.lerp(fishing_bobber_grid, minf(1.0, dt * 1.4))
		if fishing_wait_timer <= 0.0:
			fishing_phase = "bite"
			fishing_bite_timer = 2.0
			var b_iso := IsoMath.grid_to_iso(fishing_bobber_grid.x, fishing_bobber_grid.y)
			_spawn_pixel_burst(b_iso, [Color(0.88, 0.98, 1.0), Color(0.32, 0.86, 0.90)], 10, 85.0)
			_spawn_popup(b_iso, "咬钩了! 快点左键收竿!", Color(1.0, 0.92, 0.28))
			emit_signal("state_changed")
	elif fishing_phase == "bite":
		fishing_bite_timer -= dt
		if Input.is_action_just_pressed("interact"):
			fishing_phase = "reeling"
			fishing_reel_progress = 0.42
			emit_signal("state_changed")
		elif fishing_bite_timer <= 0.0:
			fishing_phase = "idle"
			emit_signal("status_message", "鱼儿溜走了，再试一次吧！")
			emit_signal("state_changed")
	elif fishing_phase == "reeling":
		var pulling := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_action_pressed("interact")
		if pulling:
			fishing_reel_progress += dt * 0.62
		else:
			fishing_reel_progress -= dt * 0.28
		fishing_reel_progress = clampf(fishing_reel_progress, 0.0, 1.0)
		emit_signal("state_changed")
		if fishing_reel_progress >= 1.0:
			var fish := ItemCatalog.pick_random_fish(fishing_charge)
			state.add_fish(String(fish["id"]))
			fishing_phase = "idle"
			var b_iso := IsoMath.grid_to_iso(fishing_bobber_grid.x, fishing_bobber_grid.y)
			_add_trauma(0.38)
			if _farmer != null:
				_farmer.trigger_squash(0.84, 1.22)
			_spawn_pixel_burst(b_iso, [Color(0.88, 0.98, 1.0), Color(0.98, 0.78, 0.28), Color(0.26, 0.84, 0.90)], 16, 120.0)
			_spawn_popup(b_iso, "钓到 %s!" % String(fish["name"]), Color(0.55, 0.96, 1.0))
			emit_signal("status_message", "成功钓上 %s（可去订单板交付或仓库卖出 %dG）" % [String(fish["name"]), int(fish["sell_price"])])
			emit_signal("state_changed")
		elif fishing_reel_progress <= 0.02:
			fishing_phase = "idle"
			emit_signal("status_message", "鱼线松脱了，按住左键或空格持续拉竿！")
			emit_signal("state_changed")


func _step_fish_shadows(dt: float) -> void:
	for s in _fish_shadows:
		var np: Vector2 = Vector2(s["pos"]) + Vector2(s["vel"]) * dt
		if not _is_water_at(np.x, np.y) or np.x < 3.0 or np.x > 25.0 or np.y > 22.0:
			s["vel"] = -Vector2(s["vel"])
		else:
			s["pos"] = np


func _step_ambient_motes(dt: float) -> void:
	for m in _ambient_motes:
		var gp: Vector2 = m["grid"]
		var vel: Vector2 = m["vel"]
		gp += vel * dt
		if gp.x < 1.5:
			gp.x = 23.0
		elif gp.x > 23.5:
			gp.x = 2.0
		if gp.y < 1.5:
			gp.y = 17.0
		elif gp.y > 17.5:
			gp.y = 2.0
		m["grid"] = gp


func _update_daylight() -> void:
	var m := fmod(state.time_minutes, 1440.0)
	var col := Color(1.0, 1.0, 1.0)
	var warmth := 0.25
	var night := 0.0
	var glow_col := Color(1.0, 0.93, 0.74, 1.0)

	if m < 480.0:
		# Crisp bright tropical dawn -> morning
		var t := clampf((m - 360.0) / 120.0, 0.0, 1.0)
		col = Color(0.92, 0.95, 1.0).lerp(Color(1.0, 1.02, 1.03), t)
		warmth = lerpf(0.45, 0.20, t)
		night = lerpf(0.22, 0.0, t)
		glow_col = Color(1.0, 0.92, 0.72, 1.0)
	elif m < 960.0:
		# Crystal-clear Dave-the-Diver tropical noon
		col = Color(1.01, 1.03, 1.04)
		warmth = 0.16
		night = 0.0
		glow_col = Color(0.96, 1.0, 0.92, 1.0)
	elif m < 1140.0:
		# Vibrant coral-orange tropical sunset
		var t := (m - 960.0) / 180.0
		col = Color(1.01, 1.03, 1.04).lerp(Color(1.04, 0.86, 0.76), t)
		warmth = lerpf(0.16, 0.90, t)
		night = lerpf(0.0, 0.36, t)
		glow_col = Color(1.0, 0.70, 0.46, 1.0)
	else:
		# Deep marine-blue island night
		var t2 := clampf((m - 1140.0) / 180.0, 0.0, 1.0)
		col = Color(1.04, 0.86, 0.76).lerp(Color(0.68, 0.80, 0.98), t2)
		warmth = lerpf(0.90, 0.12, t2)
		night = lerpf(0.36, 0.88, t2)
		glow_col = Color(0.62, 0.88, 1.0, 1.0)

	_day_warmth = warmth
	_night_factor = night
	if state.weather == "rainy":
		col = col.lerp(Color(0.82, 0.90, 0.98), 0.36)
	_canvas_mod.color = col
	if _atmosphere_mat != null:
		_atmosphere_mat.set_shader_parameter("warmth", warmth)
		_atmosphere_mat.set_shader_parameter("vignette_strength", lerpf(0.09, 0.24, night))
		_atmosphere_mat.set_shader_parameter("sun_glow_strength", lerpf(0.10, 0.04, night))
		_atmosphere_mat.set_shader_parameter("sun_glow_color", glow_col)


func _update_order_badge() -> void:
	var has_ready_order := false
	for i in range(state.orders.size()):
		if state.can_fulfill_order(i):
			has_ready_order = true
			break
	if _order_badge == null:
		return
	_order_badge.visible = has_ready_order
	if has_ready_order:
		_order_badge.position.y = float(_order_badge.get_meta("base_y")) + sin(_sim_time * 5.0) * 4.0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and build_mode and not input_blocked:
		var ek := event as InputEventKey
		if ek.pressed and not ek.echo:
			if ek.keycode == KEY_ESCAPE:
				cancel_build_step()
				get_viewport().set_input_as_handled()
				return
			if ek.keycode == KEY_X or ek.keycode == KEY_DELETE:
				_demolish_object(state.grid.pick_object(IsoMath.iso_to_grid(get_global_mouse_position())))
				return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_zoom_val = clampf(_zoom_val + 0.08, 0.22, 1.5)
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_zoom_val = clampf(_zoom_val - 0.08, 0.22, 1.5)
			return
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_is_panning = mb.pressed
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_is_drag_farming = true
				_last_drag_grid = Vector2i(-99, -99)
				_on_left_press()
			else:
				_is_drag_farming = false
				_last_drag_grid = Vector2i(-99, -99)
				_on_left_release()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _is_panning:
			_pan_offset -= mm.relative / _zoom_val
		elif _is_drag_farming and not input_blocked and not build_mode and not is_sailing and fishing_phase == "idle":
			var mg := IsoMath.iso_to_grid(get_global_mouse_position())
			var dtx := int(floor(mg.x))
			var dty := int(floor(mg.y))
			var cur_g := Vector2i(dtx, dty)
			if cur_g != _last_drag_grid:
				_last_drag_grid = cur_g
				_try_farm_tile_action(dtx, dty, true)


func _play_farmer_action(target_grid: Vector2, anim_kind: String = "hoe") -> void:
	_farmer_facing_left = target_grid.x < farmer_grid.x
	_active_tool_anim = anim_kind
	_action_dur = 0.44 if anim_kind == "water_can" else 0.36
	_action_timer = _action_dur
	if _farmer != null:
		_farmer.set_facing_left(_farmer_facing_left)
		var dir_to_tgt := (target_grid - farmer_grid).normalized()
		_farmer.play_action(anim_kind, _action_dur, dir_to_tgt)
	if anim_kind == "hoe" or anim_kind == "pickaxe":
		_add_trauma(0.16)
	elif anim_kind == "harvest":
		_add_trauma(0.22)
	elif anim_kind == "water_can":
		_add_trauma(0.08)


func _on_left_press() -> void:
	if input_blocked:
		return
	if build_mode:
		_on_build_click()
		return
	if fishing_phase == "bite":
		fishing_phase = "reeling"
		fishing_reel_progress = 0.42
		emit_signal("state_changed")
		return
	if fishing_phase == "reeling":
		return
	if fishing_phase == "waiting":
		fishing_phase = "idle"
		emit_signal("status_message", "收起了鱼线")
		emit_signal("state_changed")
		return

	var wpos := get_global_mouse_position()
	var gpos := IsoMath.iso_to_grid(wpos)
	var tx := int(floor(gpos.x))
	var ty := int(floor(gpos.y))

	# 0. Boat boarding & disembarking on click
	if is_sailing:
		if state.grid.is_walkable(gpos.x, gpos.y) and boat_grid.distance_to(gpos) <= 3.0:
			_disembark_boat(Vector2(float(tx) + 0.5, float(ty) + 0.5))
		else:
			var near_land := _find_nearby_landing_spot(boat_grid)
			if near_land.x >= 0.0 and gpos.distance_to(boat_grid) <= 1.8:
				_disembark_boat(near_land)
			else:
				emit_signal("status_message", "正在划船中：WASD 划向其他海岛，靠岸后按 E 或点击沙滩登岛")
		return
	if gpos.distance_to(boat_grid) < 1.35:
		if farmer_grid.distance_to(boat_grid) <= 3.0:
			_board_boat()
		else:
			emit_signal("status_message", "走到木码头或小船附近再登船出海吧！")
		return

	# 1. Grid objects: buildings, ores, trees
	var picked := state.grid.pick_object(gpos)
	if not picked.is_empty() and _interact_with_object(picked):
		return

	# 3. Animals
	for i in range(state.animals.size()):
		var a: Dictionary = state.animals[i]
		var apos: Vector2 = a["pos"]
		if gpos.distance_to(apos) < 1.05:
			if farmer_grid.distance_to(apos) > 5.0:
				emit_signal("status_message", "走近牧场些再照料小动物吧！")
				return
			if bool(a["produce_ready"]):
				_play_farmer_action(apos, "harvest")
				var res := state.collect_animal(i)
				if bool(res["ok"]):
					if i < _animal_nodes.size():
						_animal_nodes[i].trigger_happy(1.1)
					var aiso := IsoMath.grid_to_iso(apos.x, apos.y)
					_spawn_pixel_burst(aiso + Vector2(0, -34), [Color(1.0, 0.94, 0.40), Color(1.0, 0.52, 0.68)], 10, 75.0)
					_spawn_popup(aiso, "+1 %s" % String(res["item_name"]), Color(1.0, 0.94, 0.40))
					_sync_animals()
					emit_signal("state_changed")
			else:
				_play_farmer_action(apos, "feed")
				var fres := state.feed_animal(i)
				var aiso := IsoMath.grid_to_iso(apos.x, apos.y)
				if bool(fres["ok"]):
					if i < _animal_nodes.size():
						_animal_nodes[i].trigger_happy(1.1)
					_spawn_pixel_burst(aiso + Vector2(0, -34), [Color(1.0, 0.42, 0.60), Color(1.0, 0.78, 0.86)], 8, 70.0)
				_spawn_popup(aiso, String(fres["msg"]), Color(1.0, 0.65, 0.72) if bool(fres["ok"]) else Color(1.0, 0.55, 0.45))
				emit_signal("status_message", String(fres["msg"]))
				_sync_animals()
				emit_signal("state_changed")
			return

	# 4. Mature crop direct harvest
	var pk := FarmState.plot_key(tx, ty)
	if state.plots.has(pk) and int(state.plots[pk]["stage"]) >= 3:
		_last_drag_grid = Vector2i(tx, ty)
		_try_farm_tile_action(tx, ty, false)
		return

	# 5. Fishing water cast
	if state.grid.is_water(Vector2i(tx, ty)) and (state.selected_tool == "rod" or state.grid.is_near_water(farmer_grid.x, farmer_grid.y, 3.3)):
		if not state.grid.is_near_water(farmer_grid.x, farmer_grid.y, 3.3):
			emit_signal("status_message", "请先走到沙滩或木码头边再抛竿钓鱼！")
			return
		var dir := Vector2(tx + 0.5, ty + 0.5) - farmer_grid
		if dir.length() < 0.2:
			dir = Vector2(0.0, 1.0)
		fishing_aim_grid = dir.normalized()
		_farmer_facing_left = fishing_aim_grid.x < 0.0
		if _farmer != null:
			_farmer.set_facing_left(_farmer_facing_left)
		fishing_phase = "charging"
		fishing_charge = 0.12
		fishing_charge_dir = 1.0
		emit_signal("state_changed")
		return

	# 6. Farm tile tool action (also supports hold-and-drag!)
	_last_drag_grid = Vector2i(tx, ty)
	_try_farm_tile_action(tx, ty, false)


func _interact_with_object(obj: Dictionary) -> bool:
	var def := PlaceableCatalog.get_def(String(obj["def_id"]))
	match String(def.get("interact", "")):
		"sleep":
			trigger_sleep_next_day()
			return true
		"workshop":
			emit_signal("open_modal_requested", "workshop")
			return true
		"orders":
			emit_signal("open_modal_requested", "orders")
			return true
		"mine":
			_mine_object(obj)
			return true
		"shake":
			for tree_item in _trees:
				if int(tree_item["uid"]) == int(obj["uid"]):
					var gp: Vector2 = tree_item["grid"]
					tree_item["shake"] = 0.50
					_spawn_pixel_burst(IsoMath.grid_to_iso(gp.x, gp.y) + Vector2(0, -68), [Color(0.32, 0.80, 0.28), Color(0.94, 0.24, 0.24)], 7, 36.0)
			return true
	return false


func _mine_object(obj: Dictionary) -> void:
	var data: Dictionary = obj["data"]
	if int(data.get("hp", 0)) <= 0:
		return
	var ogp := IsoMath.cell_center(obj["cell"])
	if state.grid.distance_to_object(obj, farmer_grid) > 3.6:
		emit_signal("status_message", "走近矿石些再挥镐开采！")
		return
	_play_farmer_action(ogp, "pickaxe")
	_add_trauma(0.24)
	var kind := String(obj["def_id"])
	var mres := state.mine_ore(int(obj["uid"]))
	var oiso := IsoMath.grid_to_iso(ogp.x, ogp.y)
	if bool(mres["ok"]):
		var pcols := [Color(0.75, 0.80, 0.88), Color(0.95, 0.56, 0.24)]
		if kind == "gold_ore":
			pcols = [Color(1.0, 0.88, 0.28), Color(1.0, 0.98, 0.78)]
		elif kind == "iron_ore":
			pcols = [Color(0.80, 0.90, 0.98), Color(0.55, 0.65, 0.78)]
		_spawn_pixel_burst(oiso + Vector2(0, -14), pcols, 12 if bool(mres["broken"]) else 7, 78.0)
		_spawn_popup(oiso, String(mres["msg"]), Color(1.0, 0.92, 0.36))
		_sync_objects()
		emit_signal("state_changed")
	else:
		emit_signal("status_message", String(mres["msg"]))


func _try_farm_tile_action(tx: int, ty: int, is_drag: bool) -> void:
	if farmer_grid.distance_to(Vector2(tx + 0.5, ty + 0.5)) > 4.6:
		if not is_drag:
			emit_signal("status_message", "离地块太远了，请用 WASD 走近一点")
		return

	var pk := FarmState.plot_key(tx, ty)
	# Priority: harvest mature crop even during drag sweep!
	if state.plots.has(pk) and int(state.plots[pk]["stage"]) >= 3:
		var hres := state.harvest_plot(tx, ty)
		if bool(hres["ok"]):
			_play_farmer_action(Vector2(tx + 0.5, ty + 0.5), "harvest")
			var ciso := IsoMath.grid_to_iso(tx + 0.5, ty + 0.5)
			var q := int(hres.get("quality", 0))
			var qty := int(hres.get("qty", 1))
			var bgold := int(hres.get("bonus_gold", 0))
			var cols := [Color(0.98, 0.84, 0.26), Color(0.44, 0.88, 0.36), Color(1.0, 0.96, 0.72)]
			var pop_txt := "+%d %s" % [qty, String(hres["crop_name"])]
			var pop_col := Color(0.55, 1.0, 0.58)
			if q == 2:
				cols = [Color(1.0, 0.90, 0.20), Color(1.0, 1.0, 0.82), Color(1.0, 0.72, 0.16)]
				pop_txt = "[金星] +%d %s (+%dG)!" % [qty, String(hres["crop_name"]), bgold]
				pop_col = Color(1.0, 0.92, 0.28)
			elif q == 1:
				pop_txt = "[银星] +%d %s (+%dG)" % [qty, String(hres["crop_name"]), bgold]
				pop_col = Color(0.84, 0.96, 1.0)
			if bool(hres.get("regrows", false)):
				pop_txt += " (可连收)"
			_spawn_pixel_burst(ciso + Vector2(0, -14), cols, 16 if q == 2 else 11, 90.0)
			_spawn_popup(ciso, pop_txt, pop_col)
			_sync_crops()
			emit_signal("state_changed")
		return

	var tool := state.selected_tool
	var result := {"ok": false, "msg": ""}
	var burst_cols := [Color(0.62, 0.40, 0.24), Color(0.46, 0.28, 0.16)]
	if tool == "hoe":
		result = state.till_plot(tx, ty)
	elif tool == "water_can":
		result = state.water_plot(tx, ty)
		burst_cols = [Color(0.28, 0.78, 0.96), Color(0.76, 0.96, 1.0)]
	elif tool.begins_with("seed_"):
		var cid := ItemCatalog.get_seed_crop_id(tool)
		result = state.plant_seed(tx, ty, cid)
		burst_cols = [Color(0.92, 0.82, 0.44), Color(0.54, 0.82, 0.34)]
	elif tool == "wheat_feed":
		if not is_drag:
			emit_signal("status_message", "请到牧场点击小鸡或奶牛喂食饲料")
		return
	elif tool == "rod":
		if not is_drag:
			emit_signal("status_message", "请到海滩或码头点击海面蓄力抛竿")
		return
	elif tool == "pickaxe":
		if not is_drag:
			emit_signal("status_message", "请到东北矿区或外海矿岛点击矿石开采")
		return

	if bool(result.get("ok", false)):
		var akind := "seed" if tool.begins_with("seed_") else tool
		_play_farmer_action(Vector2(tx + 0.5, ty + 0.5), akind)
		var tiso := IsoMath.grid_to_iso(tx + 0.5, ty + 0.5)
		if akind == "water_can":
			_water_stream_timer = 0.42
			_action_target_iso = tiso
		_spawn_pixel_burst(tiso, burst_cols, 9, 68.0)
		_spawn_popup(tiso, String(result["msg"]), Color(0.95, 0.98, 0.72))
		_sync_crops()
		if _crop_nodes.has(pk):
			_crop_nodes[pk].trigger_rustle()
		emit_signal("state_changed")
	elif not is_drag and String(result.get("msg", "")) != "":
		emit_signal("status_message", String(result["msg"]))


func _on_left_release() -> void:
	if fishing_phase != "charging":
		return
	var dist := lerpf(1.8, 5.2, clampf(fishing_charge, 0.0, 1.0))
	var landing := farmer_grid + fishing_aim_grid * dist
	var ltx := int(floor(landing.x))
	var lty := int(floor(landing.y))
	if not state.grid.is_water(Vector2i(ltx, lty)):
		fishing_phase = "idle"
		emit_signal("status_message", "鱼漂落到了陆地上，请朝海面抛竿")
		emit_signal("state_changed")
		return
	fishing_bobber_grid = landing
	fish_shadow_grid = landing + Vector2(randf_range(-1.4, 1.4), randf_range(0.6, 1.6))
	fishing_phase = "waiting"
	fishing_wait_timer = randf_range(1.4, 2.7)
	_spawn_pixel_burst(IsoMath.grid_to_iso(landing.x, landing.y), [Color(0.86, 0.98, 1.0), Color(0.24, 0.80, 0.88)], 9, 72.0)
	emit_signal("status_message", "鱼漂已入水，等待鱼儿上钩...")
	emit_signal("state_changed")


# --- Build mode ------------------------------------------------------------

func enter_build_mode(def_id: String = "") -> void:
	if is_sailing:
		emit_signal("status_message", "请先靠岸登岛再建造")
		return
	build_mode = true
	build_def_id = def_id
	build_move_uid = 0
	build_demolish = false
	fishing_phase = "idle"
	if def_id != "":
		var def := PlaceableCatalog.get_def(def_id)
		emit_signal("status_message", "放置 %s：移动鼠标选位置，绿色可放、红色不可放，左键确认，ESC 取消" % String(def["name"]))
	else:
		emit_signal("status_message", "建造模式：点击建筑把它搬起来移动，按 X 拆除，ESC 退出")
	_sync_objects()
	emit_signal("build_mode_changed")


func begin_move_object(uid: int) -> void:
	enter_build_mode("")
	var obj := state.grid.get_object(uid)
	if not obj.is_empty():
		build_move_uid = uid
		_sync_objects()
		emit_signal("build_mode_changed")


func set_build_demolish(on: bool) -> void:
	if not build_mode:
		enter_build_mode("")
	build_demolish = on
	build_def_id = ""
	build_move_uid = 0
	_sync_objects()
	emit_signal("status_message", "拆除模式：点击可拆除的建筑（返还一半金币）" if on else "建造模式：点击建筑把它搬起来移动")
	emit_signal("build_mode_changed")


func exit_build_mode() -> void:
	build_mode = false
	build_def_id = ""
	build_move_uid = 0
	build_demolish = false
	_build_ghost.visible = false
	_sync_objects()
	emit_signal("build_mode_changed")


func cancel_build_step() -> void:
	if build_def_id != "" or build_move_uid != 0 or build_demolish:
		build_def_id = ""
		build_move_uid = 0
		build_demolish = false
		_sync_objects()
		emit_signal("status_message", "已取消，仍在建造模式（再按 ESC 退出）")
		emit_signal("build_mode_changed")
	else:
		exit_build_mode()


func get_build_active_def() -> String:
	if build_move_uid != 0:
		var obj := state.grid.get_object(build_move_uid)
		return String(obj.get("def_id", ""))
	return build_def_id


func _build_origin_at(def_id: String, gpos: Vector2) -> Vector2i:
	var size: Vector2i = PlaceableCatalog.get_def(def_id).get("size", Vector2i.ONE)
	return Vector2i(int(floor(gpos.x - float(size.x) * 0.5 + 0.5)), int(floor(gpos.y - float(size.y) * 0.5 + 0.5)))


func _check_build_at(def_id: String, origin: Vector2i) -> Dictionary:
	var chk := state.grid.check_placement(def_id, origin, build_move_uid)
	var farmer_cell := WorldGrid.cell_of(farmer_grid)
	if state.grid.footprint_cells(def_id, origin).has(farmer_cell):
		var bad: Array = chk["bad_cells"]
		bad.append(farmer_cell)
		chk["ok"] = false
		if String(chk["msg"]) == "":
			chk["msg"] = "角色站在这里，先走开一点"
	return chk


func _on_build_click() -> void:
	var gpos := IsoMath.iso_to_grid(get_global_mouse_position())
	if build_demolish:
		_demolish_object(state.grid.pick_object(gpos))
		return
	var def_id := get_build_active_def()
	if def_id == "":
		var obj := state.grid.pick_object(gpos)
		var def := PlaceableCatalog.get_def(String(obj.get("def_id", "")))
		if obj.is_empty() or String(def.get("category", "")) != "building":
			emit_signal("status_message", "点击一座建筑来移动它，或在“建造”菜单里选择新建筑")
			return
		if not bool(def.get("movable", false)):
			emit_signal("status_message", "%s不能移动" % String(def["name"]))
			return
		build_move_uid = int(obj["uid"])
		_sync_objects()
		emit_signal("status_message", "正在移动 %s：选好位置后左键放下，ESC 取消" % String(def["name"]))
		emit_signal("build_mode_changed")
		return

	var origin := _build_origin_at(def_id, gpos)
	var chk := _check_build_at(def_id, origin)
	if not bool(chk["ok"]):
		emit_signal("status_message", String(chk["msg"]))
		return
	var res: Dictionary
	if build_move_uid != 0:
		res = state.move_building(build_move_uid, origin)
		build_move_uid = 0
	else:
		res = state.build_building(def_id, origin)
		var def := PlaceableCatalog.get_def(def_id)
		if bool(def.get("unique", false)) or not state.can_afford_building(def_id):
			build_def_id = ""
	if not bool(res["ok"]):
		emit_signal("status_message", String(res["msg"]))
		return
	var size: Vector2i = PlaceableCatalog.get_def(def_id)["size"]
	var center := IsoMath.grid_to_iso(float(origin.x) + float(size.x) * 0.5, float(origin.y) + float(size.y) * 0.5)
	_add_trauma(0.30)
	_spawn_pixel_burst(center, [Color(0.98, 0.88, 0.56), Color(0.86, 0.74, 0.52), Color(1.0, 1.0, 0.9)], 18, 90.0)
	_spawn_popup(center, String(res["msg"]), Color(1.0, 0.94, 0.45))
	emit_signal("status_message", String(res["msg"]))
	_sync_objects()
	emit_signal("state_changed")
	emit_signal("build_mode_changed")


func _demolish_object(obj: Dictionary) -> void:
	if obj.is_empty():
		return
	var center := IsoMath.grid_to_iso(state.grid.object_rect(obj).get_center().x, state.grid.object_rect(obj).get_center().y)
	var res := state.demolish_building(int(obj["uid"]))
	emit_signal("status_message", String(res["msg"]))
	if bool(res["ok"]):
		_add_trauma(0.35)
		_spawn_pixel_burst(center, [Color(0.62, 0.40, 0.24), Color(0.80, 0.76, 0.66)], 20, 100.0)
		_spawn_popup(center, String(res["msg"]), Color(1.0, 0.75, 0.55))
		_sync_objects()
		emit_signal("state_changed")
		emit_signal("build_mode_changed")


func _update_build_ghost() -> void:
	var def_id := get_build_active_def() if build_mode else ""
	if def_id == "":
		_build_ghost.visible = false
		return
	var def := PlaceableCatalog.get_def(def_id)
	var tex := SpriteLoader.load_sprite(String(def["sprite"]))
	var origin := _build_origin_at(def_id, IsoMath.iso_to_grid(get_global_mouse_position()))
	var ok := bool(_check_build_at(def_id, origin)["ok"])
	var sc := _object_sprite_scale(def_id, tex)
	_build_ghost.texture = tex
	_build_ghost.scale = Vector2.ONE * sc
	_build_ghost.position = _object_anchor(def_id, origin) + Vector2(0, -float(tex.get_height()) * sc * 0.45)
	_build_ghost.modulate = Color(0.75, 1.0, 0.75, 0.72) if ok else Color(1.0, 0.55, 0.55, 0.62)
	_build_ghost.visible = true


func trigger_sleep_next_day() -> void:
	var summary := state.advance_day()
	_sync_crops()
	_sync_animals()
	_sync_objects()
	_spawn_popup(IsoMath.grid_to_iso(farmer_grid.x, farmer_grid.y), "早安! 第 %d 天" % int(summary["day"]), Color(1.0, 0.94, 0.45))
	var w_note := " | [雨天] 今日降雨，所有农田已自动浇水！" if String(summary.get("weather", "sunny")) == "rainy" else ""
	emit_signal("status_message", "新的一天（第 %d 天）：%d 株作物成熟，%d 只动物新产出%s" % [int(summary["day"]), int(summary["mature_crops"]), int(summary["new_produce"]), w_note])
	emit_signal("state_changed")


func get_hover_plot_info() -> Dictionary:
	if build_mode:
		return {}
	var pk := FarmState.plot_key(hover_grid.x, hover_grid.y)
	if not state.plots.has(pk):
		return {}
	return state.plots[pk]


func notify_external_state_change() -> void:
	_sync_crops()
	_sync_animals()
	emit_signal("state_changed")


func pan_to_grid(gx: float, gy: float) -> void:
	var target := IsoMath.grid_to_iso(clampf(gx, 0.0, float(IsoMath.MAP_W)), clampf(gy, 0.0, float(IsoMath.MAP_H)))
	var farmer_pos := IsoMath.grid_to_iso(farmer_grid.x, farmer_grid.y)
	_pan_offset = target - farmer_pos


func _spawn_pixel_burst(iso_pos: Vector2, colors: Array, count: int, speed_y: float) -> void:
	for _i in range(count):
		var p := PixelParticle.new()
		p.position = iso_pos + Vector2(randf_range(-8.0, 8.0), randf_range(-6.0, 4.0))
		p.vel = Vector2(randf_range(-56.0, 56.0), -randf_range(speed_y * 0.65, speed_y * 1.2))
		p.grav = 220.0
		p.life = randf_range(0.38, 0.68)
		p.max_life = p.life
		p.col = colors[randi() % colors.size()]
		p.px_size = float(randi_range(4, 6))
		add_child(p)


func _spawn_popup(iso_pos: Vector2, txt: String, col: Color) -> void:
	var p := FloatingPopup.new()
	p.position = iso_pos + Vector2(0, -52)
	p.text = txt
	p.color = col
	add_child(p)


func _draw_ground_and_water(canvas: CanvasItem) -> void:
	# Camera frustum culling for locked 60 FPS across the Civ VI-scale 80x52 archipelago
	var min_gx := 0
	var max_gx := IsoMath.MAP_W - 1
	var min_gy := 0
	var max_gy := IsoMath.MAP_H - 1
	if _cam != null:
		var vp_size := get_viewport_rect().size
		var half_w := (vp_size.x * 0.5) / maxf(_cam.zoom.x, 0.15) + IsoMath.TILE_W * 3.0
		var half_h := (vp_size.y * 0.5) / maxf(_cam.zoom.y, 0.15) + IsoMath.TILE_H * 3.0
		var cpos := _cam.position
		min_gx = maxi(0, int(floor((cpos.x - half_w) / IsoMath.TILE_W)))
		max_gx = mini(IsoMath.MAP_W - 1, int(ceil((cpos.x + half_w) / IsoMath.TILE_W)))
		min_gy = maxi(0, int(floor((cpos.y - half_h) / IsoMath.TILE_H)))
		max_gy = mini(IsoMath.MAP_H - 1, int(ceil((cpos.y + half_h) / IsoMath.TILE_H)))

	var grid := state.grid
	for gy in range(min_gy, max_gy + 1):
		for gx in range(min_gx, max_gx + 1):
			# Ocean, grass and curved beaches are rendered by world-space shaders
			var tex: Texture2D = null
			match grid.get_terrain(Vector2i(gx, gy)):
				WorldGrid.Terrain.PIER:
					tex = _tiles["pier"]
				WorldGrid.Terrain.PATH:
					tex = _tiles["path"]
				WorldGrid.Terrain.RANCH:
					tex = _tiles["ranch"]
			if tex == null:
				continue
			var top_pt := IsoMath.grid_to_iso(float(gx), float(gy))
			canvas.draw_texture_rect(tex, Rect2(top_pt.x, top_pt.y, IsoMath.TILE_W, IsoMath.TILE_H), false)

	# Ranch wooden fences (with warm grounded shadows)
	var fence_col := Color(0.58, 0.35, 0.18)
	var fence_sh := Color(0.14, 0.10, 0.06, 0.28)
	for rx in range(15, 23):
		if grid.get_terrain(Vector2i(rx, 3)) == WorldGrid.Terrain.RANCH:
			var p0 := IsoMath.grid_to_iso(float(rx), 3.05)
			var p1 := IsoMath.grid_to_iso(float(rx + 1), 3.05)
			canvas.draw_line(p0 + Vector2(2, 2), p1 + Vector2(2, 2), fence_sh, 5.0)
			canvas.draw_line(p0 + Vector2(0, -14), p1 + Vector2(0, -14), fence_col, 4.0)
			canvas.draw_line(p0, p0 + Vector2(0, -18), fence_col.darkened(0.2), 5.0)
		if grid.get_terrain(Vector2i(rx, 10)) == WorldGrid.Terrain.RANCH:
			var b0 := IsoMath.grid_to_iso(float(rx), 10.95)
			var b1 := IsoMath.grid_to_iso(float(rx + 1), 10.95)
			canvas.draw_line(b0 + Vector2(2, 2), b1 + Vector2(2, 2), fence_sh, 5.0)
			canvas.draw_line(b0 + Vector2(0, -14), b1 + Vector2(0, -14), fence_col, 4.0)
			canvas.draw_line(b0, b0 + Vector2(0, -18), fence_col.darkened(0.2), 5.0)
	for ry in range(3, 11):
		if ry != 7 and grid.get_terrain(Vector2i(15, ry)) == WorldGrid.Terrain.RANCH:
			var w0 := IsoMath.grid_to_iso(15.05, float(ry))
			var w1 := IsoMath.grid_to_iso(15.05, float(ry + 1))
			canvas.draw_line(w0 + Vector2(2, 2), w1 + Vector2(2, 2), fence_sh, 5.0)
			canvas.draw_line(w0 + Vector2(0, -14), w1 + Vector2(0, -14), fence_col, 4.0)
			canvas.draw_line(w0, w0 + Vector2(0, -18), fence_col.darkened(0.2), 5.0)
		if grid.get_terrain(Vector2i(22, ry)) == WorldGrid.Terrain.RANCH:
			var e0 := IsoMath.grid_to_iso(22.95, float(ry))
			var e1 := IsoMath.grid_to_iso(22.95, float(ry + 1))
			canvas.draw_line(e0 + Vector2(2, 2), e1 + Vector2(2, 2), fence_sh, 5.0)
			canvas.draw_line(e0 + Vector2(0, -14), e1 + Vector2(0, -14), fence_col, 4.0)
			canvas.draw_line(e0, e0 + Vector2(0, -18), fence_col.darkened(0.2), 5.0)

	# Tilled pixel soil plots
	for p in state.plots.values():
		var px := int(p["gx"])
		var py := int(p["gy"])
		var top_pt := IsoMath.grid_to_iso(float(px), float(py))
		var dst_rect := Rect2(top_pt.x, top_pt.y, IsoMath.TILE_W, IsoMath.TILE_H)
		canvas.draw_texture_rect(_tiles["soil_wet"] if bool(p["watered"]) else _tiles["soil_dry"], dst_rect, false)

	# Pixel fish shadows
	for fs in _fish_shadows:
		var fpos := IsoMath.grid_to_iso(float(fs["pos"].x), float(fs["pos"].y))
		canvas.draw_rect(Rect2(fpos - Vector2(8, 3), Vector2(16, 6)), Color(0.04, 0.22, 0.34, 0.42))
		canvas.draw_rect(Rect2(fpos + Vector2(8, -2), Vector2(5, 4)), Color(0.04, 0.22, 0.34, 0.36))

	if build_mode:
		_draw_build_grid(canvas, min_gx, max_gx, min_gy, max_gy)
	elif grid.in_bounds(hover_grid):
		# Hover highlight: whole footprint for interactable objects, single cell otherwise
		var pulse := 0.5 + 0.5 * sin(_sim_time * 5.2)
		var hovered := grid.pick_object(IsoMath.iso_to_grid(get_global_mouse_position()))
		var hpts: PackedVector2Array
		if not hovered.is_empty() and String(PlaceableCatalog.get_def(String(hovered["def_id"])).get("interact", "")) != "":
			var r := grid.object_rect(hovered)
			hpts = IsoMath.get_cell_rect(int(r.position.x), int(r.position.y), int(r.size.x), int(r.size.y), 0.04)
		else:
			hpts = IsoMath.get_cell_rect(hover_grid.x, hover_grid.y, 1, 1, 0.04)
		canvas.draw_colored_polygon(hpts, Color(1.0, 0.94, 0.56, 0.14 + pulse * 0.08))
		_draw_rect_outline(canvas, hpts, Color(1.0, 0.96, 0.52, 0.78 + pulse * 0.20), 2.8)

	# Fishing line & bobber
	if fishing_phase == "charging":
		var dist := lerpf(1.8, 5.2, clampf(fishing_charge, 0.0, 1.0))
		var target_iso := IsoMath.grid_to_iso(farmer_grid.x + fishing_aim_grid.x * dist, farmer_grid.y + fishing_aim_grid.y * dist)
		canvas.draw_rect(Rect2(target_iso - Vector2(12, 6), Vector2(24, 12)), Color(1.0, 0.95, 0.45, 0.32))
		canvas.draw_arc(target_iso, 16.0, 0.0, TAU, 16, Color(1.0, 0.95, 0.45, 0.95), 3.0)
	elif fishing_phase == "waiting" or fishing_phase == "bite" or fishing_phase == "reeling":
		var hand_iso := IsoMath.grid_to_iso(farmer_grid.x, farmer_grid.y) + Vector2(24 if not _farmer_facing_left else -24, -52)
		var bob_iso := IsoMath.grid_to_iso(fishing_bobber_grid.x, fishing_bobber_grid.y)
		if fishing_phase == "bite":
			bob_iso.y += sin(_sim_time * 28.0) * 5.0
		canvas.draw_line(hand_iso, bob_iso, Color(0.95, 0.98, 1.0, 0.90), 2.0)
		var r1 := fmod(_sim_time * 24.0, 26.0) + 6.0
		canvas.draw_arc(bob_iso, r1, 0.0, TAU, 16, Color(1.0, 1.0, 1.0, 0.50 * (1.0 - r1 / 32.0)), 2.0)
		canvas.draw_rect(Rect2(bob_iso - Vector2(5, 5), Vector2(10, 10)), Color(0.96, 0.24, 0.22))
		canvas.draw_rect(Rect2(bob_iso - Vector2(4, 6), Vector2(8, 4)), Color.WHITE)
		if fishing_phase == "waiting" or fishing_phase == "bite":
			var fs_iso := IsoMath.grid_to_iso(fish_shadow_grid.x, fish_shadow_grid.y)
			canvas.draw_rect(Rect2(fs_iso - Vector2(9, 4), Vector2(18, 8)), Color(0.02, 0.16, 0.28, 0.50))


func _draw_rect_outline(canvas: CanvasItem, pts: PackedVector2Array, col: Color, width: float) -> void:
	canvas.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), col, width)


func _draw_build_grid(canvas: CanvasItem, min_gx: int, max_gx: int, min_gy: int, max_gy: int) -> void:
	var grid := state.grid
	var line_col := Color(1.0, 1.0, 1.0, 0.30)
	for gx in range(min_gx, max_gx + 2):
		canvas.draw_line(IsoMath.grid_to_iso(float(gx), float(min_gy)), IsoMath.grid_to_iso(float(gx), float(max_gy + 1)), line_col, 2.0)
	for gy in range(min_gy, max_gy + 2):
		canvas.draw_line(IsoMath.grid_to_iso(float(min_gx), float(gy)), IsoMath.grid_to_iso(float(max_gx + 1), float(gy)), line_col, 2.0)
	# Dim cells that can never hold a building
	for gy in range(min_gy, max_gy + 1):
		for gx in range(min_gx, max_gx + 1):
			var c := Vector2i(gx, gy)
			if grid.is_land(c) and not PlaceableCatalog.BUILD_TERRAIN.has(grid.get_terrain(c)):
				canvas.draw_colored_polygon(IsoMath.get_cell_rect(gx, gy), Color(0.10, 0.12, 0.20, 0.16))
			elif grid.is_tilled(c):
				canvas.draw_colored_polygon(IsoMath.get_cell_rect(gx, gy), Color(0.10, 0.12, 0.20, 0.22))


func _draw_build_overlay(canvas: CanvasItem) -> void:
	var grid := state.grid
	var mouse_g := IsoMath.iso_to_grid(get_global_mouse_position())
	var hovered := grid.pick_object(mouse_g)
	for obj in grid.objects.values():
		var def := PlaceableCatalog.get_def(String(obj["def_id"]))
		if String(def.get("category", "")) != "building" or int(obj["uid"]) == build_move_uid:
			continue
		var r := grid.object_rect(obj)
		var pts := IsoMath.get_cell_rect(int(r.position.x), int(r.position.y), int(r.size.x), int(r.size.y), 0.03)
		var is_hover := not hovered.is_empty() and int(hovered["uid"]) == int(obj["uid"]) and get_build_active_def() == ""
		var col := Color(0.40, 0.78, 1.0)
		if is_hover:
			col = Color(1.0, 0.36, 0.30) if build_demolish else Color(1.0, 0.92, 0.40)
		canvas.draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.24 if is_hover else 0.08))
		_draw_rect_outline(canvas, pts, Color(col.r, col.g, col.b, 0.95 if is_hover else 0.55), 3.0 if is_hover else 2.0)

	var def_id := get_build_active_def()
	if def_id == "":
		return
	var origin := _build_origin_at(def_id, mouse_g)
	var chk := _check_build_at(def_id, origin)
	var bad: Array = chk["bad_cells"]
	for c in grid.footprint_cells(def_id, origin):
		var pts := IsoMath.get_cell_rect(c.x, c.y, 1, 1, 0.05)
		var col := Color(1.0, 0.30, 0.26) if bad.has(c) else Color(0.36, 0.96, 0.46)
		canvas.draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.30))
		_draw_rect_outline(canvas, pts, Color(col.r, col.g, col.b, 1.0), 3.0)


func _draw_fx_overlay(canvas: CanvasItem) -> void:
	if build_mode:
		_draw_build_overlay(canvas)

	# 1. Soft drifting cloud shadows (daytime depth)
	if _night_factor < 0.75:
		var cloud_alpha := (1.0 - _night_factor) * 0.045
		for c_idx in range(3):
			var drift := fmod(_sim_time * (18.0 + float(c_idx) * 6.0) + float(c_idx) * 620.0, 2600.0) - 1100.0
			var cy := 220.0 + float(c_idx) * 280.0
			canvas.draw_circle(Vector2(drift, cy), 170.0 + float(c_idx) * 35.0, Color(0.12, 0.16, 0.24, cloud_alpha))

	# 2. Warm farmhouse window & order-board lantern glow at dusk/twilight
	if _night_factor > 0.12:
		var glow_str := clampf((_night_factor - 0.12) / 0.75, 0.0, 1.0)
		var pulse := 0.90 + 0.10 * sin(_sim_time * 3.4)
		var house := _first_object("farmhouse")
		if not house.is_empty():
			var house_iso := _object_anchor("farmhouse", house["cell"]) + Vector2(18.0, -70.0)
			canvas.draw_circle(house_iso, 96.0 * pulse, Color(1.0, 0.78, 0.36, 0.16 * glow_str))
			canvas.draw_circle(house_iso, 46.0 * pulse, Color(1.0, 0.90, 0.56, 0.22 * glow_str))
		var board := _first_object("order_board")
		if not board.is_empty():
			var board_iso := _object_anchor("order_board", board["cell"]) + Vector2(0.0, -64.0)
			canvas.draw_circle(board_iso, 58.0 * pulse, Color(1.0, 0.80, 0.40, 0.14 * glow_str))

	# 3. Ambient sunlit pollen motes (day) / warm fireflies (evening)
	for m in _ambient_motes:
		var gp: Vector2 = m["grid"]
		var ph: float = float(m["phase"])
		var h: float = float(m["height"]) + sin(_sim_time * 1.8 + ph) * 8.0
		var sz: float = float(m["size"])
		var pos := IsoMath.grid_to_iso(gp.x, gp.y) + Vector2(0.0, -h)
		var tw := 0.45 + 0.55 * sin(_sim_time * 2.6 + ph)
		if _night_factor > 0.35:
			# Evening warm fireflies
			var fa := tw * clampf(_night_factor, 0.35, 1.0)
			canvas.draw_circle(pos, sz * 2.2, Color(1.0, 0.88, 0.42, fa * 0.22))
			canvas.draw_rect(Rect2(pos - Vector2(sz * 0.5, sz * 0.5), Vector2(sz, sz)), Color(1.0, 0.96, 0.68, fa * 0.88))
		else:
			# Daytime sunlit golden pollen
			canvas.draw_rect(Rect2(pos - Vector2(sz * 0.45, sz * 0.45), Vector2(sz * 0.9, sz * 0.9)), Color(1.0, 0.97, 0.78, tw * 0.38))

	# 4. Mature crop golden sparkles + Rainy weather pixel rain streaks
	for k in _crop_nodes.keys():
		var cv: CropVisual = _crop_nodes[k]
		if cv.stage >= 3:
			var sp_t := _sim_time * 3.8 + cv.position.x * 0.05
			var alpha := 0.45 + 0.55 * sin(sp_t)
			var glint_pos := cv.position + Vector2(sin(sp_t * 0.7) * 14.0, -34.0 + cos(sp_t * 0.9) * 6.0)
			canvas.draw_rect(Rect2(glint_pos - Vector2(3.0, 1.0), Vector2(6.0, 2.0)), Color(1.0, 0.96, 0.52, alpha))
			canvas.draw_rect(Rect2(glint_pos - Vector2(1.0, 3.0), Vector2(2.0, 6.0)), Color(1.0, 0.98, 0.76, alpha))

	if state.weather == "rainy" and _cam != null:
		var cpos := _cam.position
		for ri in range(42):
			var rx := fmod(float(ri) * 197.3 - _sim_time * 180.0, 1400.0)
			if rx < 0.0:
				rx += 1400.0
			var ry := fmod(float(ri) * 131.7 + _sim_time * 540.0, 900.0)
			var p0 := cpos + Vector2(rx - 700.0, ry - 450.0)
			canvas.draw_line(p0, p0 + Vector2(-7.0, 18.0), Color(0.76, 0.92, 1.0, 0.48), 2.0)

	# 5. Watering can stream particles
	if _water_stream_timer > 0.0:
		var spout := _farmer.get_tool_tip_global() if _farmer != null else IsoMath.grid_to_iso(farmer_grid.x, farmer_grid.y) + Vector2(24.0, -30.0)
		var phase := 1.0 - (_water_stream_timer / 0.42)
		for i in range(6):
			var t := clampf(phase * 1.4 - float(i) * 0.12, 0.0, 1.0)
			if t <= 0.0 or t >= 1.0:
				continue
			var p := spout.lerp(_action_target_iso + Vector2(sin(float(i) * 2.1) * 10.0, -4.0), t)
			p.y -= sin(t * PI) * 18.0
			var col := Color(0.32, 0.84, 1.0, 0.92) if i % 2 == 0 else Color(0.84, 0.98, 1.0, 0.90)
			canvas.draw_rect(Rect2(p - Vector2(2.5, 2.5), Vector2(5, 5)), col)
