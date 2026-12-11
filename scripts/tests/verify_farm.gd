extends SceneTree


var _failed := false


func _fail(msg: String) -> void:
	_failed = true
	printerr("MYGAME03_VERIFY_FAILED: " + msg)


func _init() -> void:
	# 1. IsoMath round-trip accuracy
	var orig := Vector2(8.5, 11.25)
	var iso := IsoMath.grid_to_iso(orig.x, orig.y)
	var back := IsoMath.iso_to_grid(iso)
	if orig.distance_to(back) > 0.001:
		_fail("IsoMath round-trip mismatch: %s vs %s" % [str(orig), str(back)])

	var g := WorldGrid.new()
	if not g.is_water(Vector2i(22, 24)) or g.is_water(Vector2i(8, 10)):
		_fail("WorldGrid water/land classification failed")
	if g.get_terrain(Vector2i(21, 19)) != WorldGrid.Terrain.PIER:
		_fail("WorldGrid pier terrain missing")

	# 1.5 Grid placement rules
	g.build_default_objects()
	if g.objects.size() != PlaceableCatalog.DEFAULT_LAYOUT.size():
		_fail("default layout placed %d of %d objects" % [g.objects.size(), PlaceableCatalog.DEFAULT_LAYOUT.size()])
	var house: Dictionary = g.objects_of("farmhouse")[0]
	if g.object_at(Vector2i(6, 3)).get("uid", -1) != house["uid"]:
		_fail("farmhouse footprint not stamped into occupancy")
	if bool(g.check_placement("chicken_coop", Vector2i(5, 3))["ok"]):
		_fail("overlapping placement should be rejected")
	if bool(g.check_placement("chicken_coop", Vector2i(21, 22))["ok"]):
		_fail("placement on water should be rejected")
	var free_spot := Vector2i(10, 13)
	if not bool(g.check_placement("chicken_coop", free_spot)["ok"]):
		_fail("valid grass placement rejected: " + String(g.check_placement("chicken_coop", free_spot)["msg"]))
	if g.is_walkable(6.5, 3.5):
		_fail("building footprint should block movement")
	if not bool(g.move_object(int(house["uid"]), Vector2i(8, 14))["ok"]) or not g.object_at(Vector2i(6, 3)).is_empty():
		_fail("move_object failed to relocate footprint")
	if not bool(g.can_till(Vector2i(6, 3))["ok"]) or bool(g.can_till(Vector2i(9, 15))["ok"]):
		_fail("can_till should follow occupancy after a move")

	# 2. Crop lifecycle: till -> plant wheat -> water -> advance_day -> harvest
	var st := FarmState.new()
	var till_res := st.till_plot(7, 10)
	if not bool(till_res["ok"]):
		_fail("till_plot failed: " + String(till_res["msg"]))
	var plant_res := st.plant_seed(7, 10, "wheat")
	if not bool(plant_res["ok"]):
		_fail("plant_seed failed: " + String(plant_res["msg"]))
	var water_res := st.water_plot(7, 10)
	if not bool(water_res["ok"]):
		_fail("water_plot failed: " + String(water_res["msg"]))

	# 3. Ranch lifecycle: feed chicken #1 -> advance_day -> collect_animal -> grants egg
	var feed_res := st.feed_animal(1)
	if not bool(feed_res["ok"]):
		_fail("feed_animal failed: " + String(feed_res["msg"]))

	st.advance_day()

	var wheat_before := st.get_item_count("wheat")
	var harv_res := st.harvest_plot(7, 10)
	if not bool(harv_res["ok"]) or st.get_item_count("wheat") != wheat_before + int(harv_res["qty"]):
		_fail("harvest_plot after advance_day failed")

	var eggs_before := st.get_item_count("egg")
	var col_res := st.collect_animal(1)
	if not bool(col_res["ok"]) or st.get_item_count("egg") != eggs_before + 1:
		_fail("collect_animal after advance_day failed")

	# 4. Shop & Order fulfillment
	var gold_before := st.gold
	var seed_before := st.get_item_count("seed_wheat")
	var buy_res := st.buy_item("seed_wheat", 2)
	if not bool(buy_res["ok"]) or st.gold != gold_before - 20 or st.get_item_count("seed_wheat") != seed_before + 2:
		_fail("buy_item failed")

	# Stock enough items to satisfy order 0 and verify fulfillment reward
	var reqs: Dictionary = st.orders[0]["reqs"]
	for rk in reqs.keys():
		st.add_item(String(rk), int(reqs[rk]))
	var expected_reward := int(st.orders[0]["gold"])
	var g_pre_ord := st.gold
	var ord_res := st.fulfill_order(0)
	if not bool(ord_res["ok"]) or st.gold != g_pre_ord + expected_reward:
		_fail("fulfill_order failed")

	# 4.5 Mining & Workshop Crafting
	var copper_uid := int(st.grid.objects_of("copper_ore")[0]["uid"])
	var mres := st.mine_ore(copper_uid)
	if not bool(mres["ok"]) or st.get_item_count("copper_ore") < 1:
		_fail("mine_ore failed")
	st.add_item("copper_ore", 2)
	var cres := st.craft_recipe(2)
	if not bool(cres["ok"]) or st.get_item_count("copper_bar") < 1:
		_fail("craft_recipe failed")

	# 4.6 Building economy: build, block tilling, demolish refund
	st.gold = 5000
	var bres := st.build_building("chicken_coop", Vector2i(10, 13))
	if not bool(bres["ok"]) or st.gold != 4400 or st.get_animal_capacity("chicken") != 12:
		_fail("build_building failed: " + String(bres.get("msg", "")))
	if bool(st.till_plot(10, 13)["ok"]):
		_fail("tilling under a building should fail")
	if bool(st.build_building("farmhouse", Vector2i(2, 15))["ok"]):
		_fail("unique farmhouse should not be built twice")
	var dres := st.demolish_building(int(bres["uid"]))
	if not bool(dres["ok"]) or st.gold != 4700:
		_fail("demolish_building refund failed")

	# 4.7 Save round-trip and legacy save migration
	var saved_objects := st.grid.serialize_objects()
	var st2 := FarmState.new()
	st2.grid.load_objects(saved_objects)
	if st2.grid.objects.size() != st.grid.objects.size():
		_fail("grid object save round-trip mismatch")
	var legacy := FileAccess.open(FarmState.SAVE_PATH, FileAccess.WRITE)
	legacy.store_string(JSON.stringify({"gold": 99, "plots": {"7,10": {"gx": 7, "gy": 10, "tilled": true, "watered": false, "crop_id": "", "days_grown": 0, "stage": 0}}}))
	legacy.close()
	var st3 := FarmState.new()
	if not st3.load_game() or st3.grid.count_of("farmhouse") != 1 or not st3.grid.is_tilled(Vector2i(7, 10)):
		_fail("legacy save migration failed")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FarmState.SAVE_PATH))

	# 5. Scene instantiation + cleanup
	var scene: PackedScene = load("res://scenes/Main.tscn")
	if scene == null:
		_fail("Failed to load res://scenes/Main.tscn")
	var inst := scene.instantiate()
	if inst == null:
		_fail("Failed to instantiate Main.tscn")
	get_root().add_child(inst)
	inst.queue_free()

	if _failed:
		quit(1)
		return
	print("MYGAME03_VERIFY_OK: IsoMath, WorldGrid, PlaceableCatalog, FarmState, SpriteLoader, Main.tscn passed.")
	quit(0)
