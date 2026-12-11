class_name SpriteLoader
extends RefCounted

static var _cache: Dictionary = {}
static var _tile_cache: Dictionary = {}
static var _tool_cache: Dictionary = {}
static var _frames_cache: Dictionary = {}
static var _shadow_cache: Dictionary = {}
static var _ui_font: FontFile = null


static func get_ui_font() -> FontFile:
	if _ui_font != null:
		return _ui_font
	for fp in [
		"/System/Library/Fonts/PingFang.ttc",
		"/System/Library/Fonts/Hiragino Sans GB.ttc",
		"/System/Library/Fonts/STHeiti Light.ttc",
		"/System/Library/Fonts/Supplemental/Songti.ttc",
	]:
		if FileAccess.file_exists(fp):
			var ff := FontFile.new()
			if ff.load_dynamic_font(fp) == OK:
				_ui_font = ff
				return _ui_font
	return null


static func _load_png(res_path: String, fallback_color: Color) -> Texture2D:
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)

	var fb := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	fb.fill(Color(0, 0, 0, 0))
	for y in range(4, 28):
		for x in range(4, 28):
			var edge := (x == 4 or x == 27 or y == 4 or y == 27)
			fb.set_pixel(x, y, fallback_color.darkened(0.45) if edge else fallback_color)
	return ImageTexture.create_from_image(fb)


static func load_sprite(filename: String, fallback_color: Color = Color(0.92, 0.72, 0.34)) -> Texture2D:
	if _cache.has(filename):
		return _cache[filename]
	var tex := _load_png("res://assets/sprites/" + filename, fallback_color)
	_cache[filename] = tex
	return tex


static func load_tile(filename: String, fallback_color: Color = Color(0.44, 0.76, 0.30)) -> Texture2D:
	if _tile_cache.has(filename):
		return _tile_cache[filename]
	var tex := _load_png("res://assets/tiles/" + filename, fallback_color)
	_tile_cache[filename] = tex
	return tex


static func load_tool_icon(tool_id: String) -> Texture2D:
	if _tool_cache.has(tool_id):
		return _tool_cache[tool_id]
	var tex := _load_png("res://assets/sprites/tools/tool_%s.png" % tool_id, Color(0.92, 0.78, 0.42))
	_tool_cache[tool_id] = tex
	return tex


static func build_sprite_frames(sheet_filename: String, frame_w: int, frame_h: int, anim_defs: Dictionary) -> SpriteFrames:
	var cache_key := "%s_%dx%d" % [sheet_filename, frame_w, frame_h]
	if _frames_cache.has(cache_key):
		return _frames_cache[cache_key]

	var sheet_tex := load_sprite(sheet_filename)
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")

	for anim_name in anim_defs.keys():
		var cfg: Dictionary = anim_defs[anim_name]
		var row: int = int(cfg["row"])
		var frames: int = int(cfg["frames"])
		var fps: float = float(cfg.get("fps", 6.0))
		var is_loop: bool = bool(cfg.get("loop", true))

		sf.add_animation(anim_name)
		sf.set_animation_speed(anim_name, fps)
		sf.set_animation_loop(anim_name, is_loop)
		for col in range(frames):
			var at := AtlasTexture.new()
			at.atlas = sheet_tex
			at.region = Rect2(float(col * frame_w), float(row * frame_h), float(frame_w), float(frame_h))
			sf.add_frame(anim_name, at)

	_frames_cache[cache_key] = sf
	return sf


static func get_shadow_texture(w: int = 48, h: int = 20) -> Texture2D:
	var key := "%dx%d" % [w, h]
	if _shadow_cache.has(key):
		return _shadow_cache[key]
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var hw := float(w) * 0.5
	var hh := float(h) * 0.5
	for y in range(h):
		for x in range(w):
			var nx := (float(x) + 0.5 - hw) / hw
			var ny := (float(y) + 0.5 - hh) / hh
			var r := sqrt(nx * nx + ny * ny)
			if r >= 1.0:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			else:
				# Stepped pixel-style shadow alpha
				var a := 0.34 if r < 0.72 else 0.18
				img.set_pixel(x, y, Color(0.08, 0.08, 0.14, a))
	var tex := ImageTexture.create_from_image(img)
	_shadow_cache[key] = tex
	return tex
