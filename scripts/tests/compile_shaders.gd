extends SceneTree

func _init() -> void:
	var shaders := [
		"res://assets/shaders/foliage_sway.gdshader",
		"res://assets/shaders/warm_vignette.gdshader",
		"res://assets/shaders/tropical_ocean.gdshader",
		"res://assets/shaders/shoreline_foam.gdshader",
	]
	for path in shaders:
		var sh: Shader = load(path)
		if sh == null:
			printerr("SHADER ERROR: Failed to load " + path)
			quit(1)
			return
		var mat := ShaderMaterial.new()
		mat.shader = sh
		print("SHADER_COMPILED_OK: " + path)
	quit(0)
