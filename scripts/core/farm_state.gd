class_name FarmState
extends RefCounted

const SAVE_PATH := "user://mygame03_save.json"
const SAVE_GRID_VERSION := 2
const DEMOLISH_REFUND := 0.5

var gold: int = 180
var day: int = 1
var level: int = 1
var xp: int = 0
var time_minutes: float = 480.0
var energy: int = 100
var max_energy: int = 100
var selected_tool: String = "hoe"
var weather: String = "sunny"

var inventory: Dictionary = {}
var plots: Dictionary = {}
var animals: Array[Dictionary] = []
var orders: Array[Dictionary] = []
var grid: WorldGrid


func _init() -> void:
	reset_new_game()


func reset_new_game() -> void:
	gold = 180
	day = 1
	level = 1
	xp = 0
	time_minutes = 480.0
	energy = 100
	max_energy = 100
	selected_tool = "hoe"
	weather = "sunny"

	inventory = {
		"seed_wheat": 6,
		"seed_carrot": 3,
		"seed_strawberry": 1,
		"wheat_feed": 4,
	}

	grid = WorldGrid.new()
	grid.build_default_objects()

	plots.clear()
	for gy in range(10, 12):
		for gx in range(8, 11):
			var k := plot_key(gx, gy)
			var crop := "wheat" if (gy == 10 and gx < 10) else ""
			plots[k] = {
				"gx": gx,
				"gy": gy,
				"tilled": true,
				"watered": crop != "",
				"crop_id": crop,
				"days_grown": 1 if (gy == 10 and gx == 8) else 0,
				"stage": 3 if (gy == 10 and gx == 8) else (1 if crop != "" else 0),
			}
			grid.set_tilled(Vector2i(gx, gy), true)

	animals = [
		{
			"id": "chicken_1",
			"kind": "chicken",
			"name": "小黄鸡",
			"pos": Vector2(18.6, 6.6),
			"target": Vector2(18.2, 7.4),
			"fed_today": false,
			"produce_ready": true,
			"produce_item": "egg",
		},
		{
			"id": "chicken_2",
			"kind": "chicken",
			"name": "芦花鸡",
			"pos": Vector2(17.4, 8.4),
			"target": Vector2(16.4, 8.6),
			"fed_today": false,
			"produce_ready": false,
			"produce_item": "egg",
		},
		{
			"id": "cow_1",
			"kind": "cow",
			"name": "奶糖牛",
			"pos": Vector2(20.6, 10.4),
			"target": Vector2(21.6, 10.5),
			"fed_today": false,
			"produce_ready": false,
			"produce_item": "milk",
		},
	]

	orders = ItemCatalog.generate_orders(day, 3)


static func plot_key(gx: int, gy: int) -> String:
	return "%d,%d" % [gx, gy]


func get_item_count(item_id: String) -> int:
	return int(inventory.get(item_id, 0))


func add_item(item_id: String, qty: int) -> void:
	if qty <= 0:
		return
	inventory[item_id] = get_item_count(item_id) + qty


func consume_item(item_id: String, qty: int) -> bool:
	var cur := get_item_count(item_id)
	if cur < qty:
		return false
	var rem := cur - qty
	if rem <= 0:
		inventory.erase(item_id)
	else:
		inventory[item_id] = rem
	return true


func add_xp(amount: int) -> bool:
	xp += amount
	var leveled := false
	while xp >= xp_to_next_level():
		xp -= xp_to_next_level()
		level += 1
		max_energy = mini(160, max_energy + 10)
		energy = max_energy
		leveled = true
	return leveled


func xp_to_next_level() -> int:
	return 80 + (level - 1) * 45


func get_clock_text() -> String:
	var total := int(floor(time_minutes)) % 1440
	var hh := floori(float(total) / 60.0)
	var mm := total % 60
	return "%02d:%02d" % [hh, mm]


func advance_time(minutes: float) -> void:
	time_minutes += minutes


func till_plot(gx: int, gy: int) -> Dictionary:
	var chk := grid.can_till(Vector2i(gx, gy))
	if not bool(chk["ok"]):
		return chk
	var k := plot_key(gx, gy)
	if energy < 2:
		return {"ok": false, "msg": "体力不足，请回农舍休息"}
	energy -= 2
	grid.set_tilled(Vector2i(gx, gy), true)
	plots[k] = {
		"gx": gx,
		"gy": gy,
		"tilled": true,
		"watered": false,
		"crop_id": "",
		"days_grown": 0,
		"stage": 0,
	}
	return {"ok": true, "msg": "已翻土开垦"}


func plant_seed(gx: int, gy: int, crop_id: String) -> Dictionary:
	var crop := ItemCatalog.get_crop_info(crop_id)
	if crop.is_empty():
		return {"ok": false, "msg": "未知作物"}
	var k := plot_key(gx, gy)
	if not plots.has(k) or not bool(plots[k]["tilled"]):
		return {"ok": false, "msg": "请先用锄头开垦土地"}
	var p: Dictionary = plots[k]
	if String(p["crop_id"]) != "":
		return {"ok": false, "msg": "这块地已经有作物了"}
	var seed_id := String(crop["seed_id"])
	if not consume_item(seed_id, 1):
		return {"ok": false, "msg": "%s不足，请去商店购买" % String(crop["seed_name"])}
	p["crop_id"] = crop_id
	p["days_grown"] = 0
	p["stage"] = 0
	return {"ok": true, "msg": "种下了 %s" % String(crop["name"])}


func water_plot(gx: int, gy: int) -> Dictionary:
	var k := plot_key(gx, gy)
	if not plots.has(k) or not bool(plots[k]["tilled"]):
		return {"ok": false, "msg": "只能给耕地浇水"}
	var p: Dictionary = plots[k]
	if bool(p["watered"]):
		return {"ok": false, "msg": "这块地今天已经浇过水了"}
	if energy < 1:
		return {"ok": false, "msg": "体力不足，请回农舍休息"}
	energy -= 1
	p["watered"] = true
	return {"ok": true, "msg": "已浇水"}


func harvest_plot(gx: int, gy: int) -> Dictionary:
	var k := plot_key(gx, gy)
	if not plots.has(k):
		return {"ok": false, "msg": "没有耕地"}
	var p: Dictionary = plots[k]
	var crop_id := String(p["crop_id"])
	if crop_id == "" or int(p["stage"]) < 3:
		return {"ok": false, "msg": "作物尚未成熟"}
	var crop := ItemCatalog.get_crop_info(crop_id)
	var quality := ItemCatalog.roll_crop_quality(level)
	var qty := 2 if quality == 2 else 1
	var sell_p := int(crop.get("sell_price", 20))
	var bonus_gold := int(round(float(sell_p) * (0.50 if quality == 2 else (0.30 if quality == 1 else 0.0))))
	add_item(crop_id, qty)
	if bonus_gold > 0:
		gold += bonus_gold
	var xp_gain := int(crop["xp"]) + quality * 8
	var leveled := add_xp(xp_gain)

	var regrow_days := int(crop.get("regrow_days", 0))
	var regrows := regrow_days > 0
	if regrows:
		# Multi-harvest crop stays rooted and regrows!
		var total_days := maxi(1, int(crop.get("days", 3)))
		p["days_grown"] = maxi(0, total_days - regrow_days)
		p["stage"] = 2
	else:
		p["crop_id"] = ""
		p["days_grown"] = 0
		p["stage"] = 0

	return {
		"ok": true,
		"crop_id": crop_id,
		"crop_name": String(crop["name"]),
		"quality": quality,
		"qty": qty,
		"bonus_gold": bonus_gold,
		"regrows": regrows,
		"leveled": leveled,
	}


func collect_animal(idx: int) -> Dictionary:
	if idx < 0 or idx >= animals.size():
		return {"ok": false, "msg": "未找到动物"}
	var a: Dictionary = animals[idx]
	if not bool(a["produce_ready"]):
		return {"ok": false, "msg": "还没产出"}
	var prod := String(a["produce_item"])
	a["produce_ready"] = false
	add_item(prod, 1)
	add_xp(14)
	var item_name := String(ItemCatalog.get_item_info(prod)["name"])
	return {"ok": true, "item_id": prod, "item_name": item_name}


func feed_animal(idx: int) -> Dictionary:
	if idx < 0 or idx >= animals.size():
		return {"ok": false, "msg": "未找到动物"}
	var a: Dictionary = animals[idx]
	if bool(a["fed_today"]):
		return {"ok": false, "msg": "%s今天已经吃饱啦" % String(a["name"])}
	if not consume_item("wheat_feed", 1):
		return {"ok": false, "msg": "干草饲料不足，可用小麦制作或商店购买"}
	a["fed_today"] = true
	add_xp(6)
	return {"ok": true, "msg": "喂食 %s 成功" % String(a["name"])}


func buy_item(item_id: String, qty: int = 1) -> Dictionary:
	var info := ItemCatalog.get_item_info(item_id)
	var price := int(info.get("buy_price", 0))
	if price <= 0 or qty <= 0:
		return {"ok": false, "msg": "无法购买该物品"}
	var total := price * qty
	if gold < total:
		return {"ok": false, "msg": "金币不足"}
	gold -= total
	add_item(item_id, qty)
	return {"ok": true, "msg": "购买 %s x%d" % [String(info["name"]), qty]}


func buy_animal(kind: String) -> Dictionary:
	if not ItemCatalog.ANIMAL_TYPES.has(kind):
		return {"ok": false, "msg": "未知动物类型"}
	var cfg: Dictionary = ItemCatalog.ANIMAL_TYPES[kind]
	var count_kind := 0
	for a in animals:
		if String(a["kind"]) == kind:
			count_kind += 1
	var cap := get_animal_capacity(kind)
	if cap <= 0:
		return {"ok": false, "msg": "需要先建造%s" % ("鸡舍" if kind == "chicken" else "牛棚")}
	if count_kind >= cap:
		return {"ok": false, "msg": "栏位已满（最多 %d 只），可建造更多%s扩容" % [cap, "鸡舍" if kind == "chicken" else "牛棚"]}
	var price := int(cfg["price"])
	if gold < price:
		return {"ok": false, "msg": "金币不足，需要 %dG" % price}
	gold -= price
	var base_pos := Vector2(17.5, 8.5) if kind == "chicken" else Vector2(20.5, 10.5)
	for _i in range(8):
		var cand := Vector2(randf_range(15.6, 18.8), randf_range(7.2, 10.6)) if kind == "chicken" else Vector2(randf_range(18.8, 22.6), randf_range(6.2, 10.6))
		if grid.is_walkable(cand.x, cand.y):
			base_pos = cand
			break
	animals.append({
		"id": "%s_%d" % [kind, animals.size() + 1],
		"kind": kind,
		"name": "%s#%d" % [String(cfg["name"]), count_kind + 1],
		"pos": base_pos,
		"target": base_pos,
		"fed_today": false,
		"produce_ready": false,
		"produce_item": String(cfg["produce"]),
	})
	return {"ok": true, "msg": "迎来了新伙伴：%s" % String(cfg["name"])}


func get_animal_capacity(kind: String) -> int:
	if kind == "chicken":
		return grid.count_of("chicken_coop") * 6
	return grid.count_of("cow_barn") * 4


func can_afford_building(def_id: String) -> bool:
	return gold >= int(PlaceableCatalog.get_def(def_id).get("price", 0))


func build_building(def_id: String, origin: Vector2i) -> Dictionary:
	var def := PlaceableCatalog.get_def(def_id)
	if def.is_empty() or String(def["category"]) != "building":
		return {"ok": false, "msg": "无法建造该物体"}
	if bool(def["unique"]) and grid.count_of(def_id) > 0:
		return {"ok": false, "msg": "%s只能有一座，可以移动它" % String(def["name"])}
	var price := int(def["price"])
	if gold < price:
		return {"ok": false, "msg": "金币不足，需要 %dG" % price}
	var chk := grid.check_placement(def_id, origin)
	if not bool(chk["ok"]):
		return chk
	var uid := grid.place(def_id, origin)
	gold -= price
	add_xp(20)
	return {"ok": true, "uid": uid, "msg": "建造了 %s（-%dG）" % [String(def["name"]), price]}


func move_building(uid: int, origin: Vector2i) -> Dictionary:
	var obj := grid.get_object(uid)
	if obj.is_empty():
		return {"ok": false, "msg": "建筑不存在"}
	var def := PlaceableCatalog.get_def(String(obj["def_id"]))
	if not bool(def.get("movable", false)):
		return {"ok": false, "msg": "%s不能移动" % String(def["name"])}
	var res := grid.move_object(uid, origin)
	if bool(res["ok"]):
		res["msg"] = "已将 %s 移到新位置" % String(def["name"])
	return res


func demolish_building(uid: int) -> Dictionary:
	var obj := grid.get_object(uid)
	if obj.is_empty():
		return {"ok": false, "msg": "建筑不存在"}
	var def_id := String(obj["def_id"])
	var def := PlaceableCatalog.get_def(def_id)
	if not bool(def.get("removable", false)):
		return {"ok": false, "msg": "%s不能拆除" % String(def["name"])}
	var kind := "chicken" if def_id == "chicken_coop" else ("cow" if def_id == "cow_barn" else "")
	if kind != "":
		var count_kind := 0
		for a in animals:
			if String(a["kind"]) == kind:
				count_kind += 1
		var cap_after := get_animal_capacity(kind) - (6 if kind == "chicken" else 4)
		if count_kind > cap_after:
			return {"ok": false, "msg": "拆除后栏位不够安置现有的动物"}
	grid.remove_object(uid)
	var refund := int(round(float(def["price"]) * DEMOLISH_REFUND))
	gold += refund
	return {"ok": true, "msg": "拆除了 %s（返还 %dG）" % [String(def["name"]), refund]}


func sell_item(item_id: String, qty: int = 1) -> Dictionary:
	var info := ItemCatalog.get_item_info(item_id)
	var price := int(info.get("sell_price", 0))
	if price <= 0 or qty <= 0:
		return {"ok": false, "msg": "无法出售"}
	if not consume_item(item_id, qty):
		return {"ok": false, "msg": "库存不足"}
	var earned := price * qty
	gold += earned
	return {"ok": true, "gold": earned, "msg": "卖出 %s x%d (+%dG)" % [String(info["name"]), qty, earned]}


func craft_feed() -> Dictionary:
	if not consume_item("wheat", 2):
		return {"ok": false, "msg": "制作饲料需要 2 份小麦"}
	add_item("wheat_feed", 2)
	return {"ok": true, "msg": "用 2 小麦磨制了 2 份干草饲料"}


func mine_ore(uid: int) -> Dictionary:
	var obj := grid.get_object(uid)
	if obj.is_empty() or String(PlaceableCatalog.get_def(String(obj["def_id"])).get("category", "")) != "ore":
		return {"ok": false, "msg": "未找到矿石"}
	var node: Dictionary = obj["data"]
	if int(node["hp"]) <= 0:
		return {"ok": false, "msg": "该矿脉今日已采空，明天会重新长出"}
	if energy < 4:
		return {"ok": false, "msg": "体力不足，点击农舍或“睡觉 +1天”恢复体力"}
	energy -= 4
	node["hp"] = int(node["hp"]) - 1
	var kind := String(obj["def_id"])
	var info := ItemCatalog.get_item_info(kind)
	var qty := 2 if int(node["hp"]) == 0 else 1
	add_item(kind, qty)
	add_xp(14 if int(node["hp"]) == 0 else 6)
	return {
		"ok": true,
		"broken": int(node["hp"]) == 0,
		"kind": kind,
		"qty": qty,
		"msg": "采得 %s x%d!" % [String(info["name"]), qty],
	}


func can_craft_recipe(recipe_idx: int) -> bool:
	if recipe_idx < 0 or recipe_idx >= ItemCatalog.RECIPES.size():
		return false
	var reqs: Dictionary = ItemCatalog.RECIPES[recipe_idx]["reqs"]
	for k in reqs.keys():
		if get_item_count(String(k)) < int(reqs[k]):
			return false
	return true


func craft_recipe(recipe_idx: int) -> Dictionary:
	if not can_craft_recipe(recipe_idx):
		return {"ok": false, "msg": "原料不足，请先种植/采矿/捕鱼收集材料"}
	var rec: Dictionary = ItemCatalog.RECIPES[recipe_idx]
	var reqs: Dictionary = rec["reqs"]
	for k in reqs.keys():
		consume_item(String(k), int(reqs[k]))
	var out_id := String(rec["out_id"])
	var out_qty := int(rec["out_qty"])
	add_item(out_id, out_qty)
	add_xp(int(rec["xp"]))
	var out_name := String(ItemCatalog.get_item_info(out_id)["name"])
	return {"ok": true, "msg": "生产完成：%s x%d！" % [out_name, out_qty]}


func can_fulfill_order(order_idx: int) -> bool:
	if order_idx < 0 or order_idx >= orders.size():
		return false
	var reqs: Dictionary = orders[order_idx]["reqs"]
	for k in reqs.keys():
		if get_item_count(String(k)) < int(reqs[k]):
			return false
	return true


func fulfill_order(order_idx: int) -> Dictionary:
	if not can_fulfill_order(order_idx):
		return {"ok": false, "msg": "所需农产品或鱼类不足"}
	var ord_data: Dictionary = orders[order_idx]
	var reqs: Dictionary = ord_data["reqs"]
	for k in reqs.keys():
		consume_item(String(k), int(reqs[k]))
	var reward_gold := int(ord_data["gold"])
	var reward_xp := int(ord_data["xp"])
	gold += reward_gold
	add_xp(reward_xp)
	orders.remove_at(order_idx)
	if orders.is_empty():
		orders = ItemCatalog.generate_orders(day, 3)
	return {"ok": true, "gold": reward_gold, "xp": reward_xp, "msg": "完成 %s 的订单 (+%dG)" % [String(ord_data["customer"]), reward_gold]}


func add_fish(fish_id: String) -> void:
	add_item(fish_id, 1)
	add_xp(18)


func advance_day() -> Dictionary:
	day += 1
	time_minutes = 480.0
	for obj in grid.objects.values():
		var od: Dictionary = obj["data"]
		if od.has("max_hp"):
			od["hp"] = int(od["max_hp"])
	energy = max_energy
	var grown_count := 0
	var produce_count := 0

	weather = "rainy" if randf() < 0.30 else "sunny"

	for k in plots.keys():
		var p: Dictionary = plots[k]
		var crop_id := String(p["crop_id"])
		if crop_id != "" and bool(p["watered"]):
			var crop := ItemCatalog.get_crop_info(crop_id)
			var req_days := maxi(1, int(crop.get("days", 1)))
			if int(p["stage"]) < 3:
				p["days_grown"] = int(p["days_grown"]) + 1
				var ratio := float(p["days_grown"]) / float(req_days)
				if ratio >= 1.0:
					p["stage"] = 3
					grown_count += 1
				elif ratio >= 0.5:
					p["stage"] = 2
				else:
					p["stage"] = 1
		# Rainy days automatically water every tilled plot!
		p["watered"] = (weather == "rainy")

	for a in animals:
		if bool(a["fed_today"]):
			a["produce_ready"] = true
			a["fed_today"] = false
			produce_count += 1

	while orders.size() < 3:
		var extra := ItemCatalog.generate_orders(day + orders.size(), 1)
		orders.append(extra[0])

	return {"day": day, "mature_crops": grown_count, "new_produce": produce_count, "weather": weather}


func save_game() -> bool:
	var ser_animals: Array = []
	for a in animals:
		var cp := a.duplicate()
		var p: Vector2 = cp["pos"]
		var t: Vector2 = cp["target"]
		cp["pos"] = [p.x, p.y]
		cp["target"] = [t.x, t.y]
		ser_animals.append(cp)

	var payload := {
		"gold": gold,
		"day": day,
		"level": level,
		"xp": xp,
		"time_minutes": time_minutes,
		"energy": energy,
		"max_energy": max_energy,
		"selected_tool": selected_tool,
		"inventory": inventory,
		"plots": plots,
		"animals": ser_animals,
		"orders": orders,
		"grid_version": SAVE_GRID_VERSION,
		"objects": grid.serialize_objects(),
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	return true


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = parsed
	gold = int(d.get("gold", 180))
	day = int(d.get("day", 1))
	level = int(d.get("level", 1))
	xp = int(d.get("xp", 0))
	time_minutes = float(d.get("time_minutes", 480.0))
	energy = int(d.get("energy", 100))
	max_energy = int(d.get("max_energy", 100))
	selected_tool = String(d.get("selected_tool", "hoe"))
	inventory = d.get("inventory", {}).duplicate()
	grid = WorldGrid.new()
	if int(d.get("grid_version", 1)) >= SAVE_GRID_VERSION and d.has("objects"):
		grid.load_objects(d["objects"])
	else:
		grid.build_default_objects()
	plots.clear()
	var raw_plots: Dictionary = d.get("plots", {})
	for k in raw_plots.keys():
		var p: Dictionary = raw_plots[k].duplicate(true)
		var c := Vector2i(int(p.get("gx", 0)), int(p.get("gy", 0)))
		if not grid.object_at(c).is_empty() or grid.is_water(c):
			continue
		p["gx"] = c.x
		p["gy"] = c.y
		plots[plot_key(c.x, c.y)] = p
		grid.set_tilled(c, true)
	animals.clear()
	for raw_a in d.get("animals", []):
		var ca: Dictionary = raw_a.duplicate()
		var pa: Array = ca.get("pos", [16.0, 6.0])
		var ta: Array = ca.get("target", [16.0, 6.0])
		ca["pos"] = Vector2(float(pa[0]), float(pa[1]))
		ca["target"] = Vector2(float(ta[0]), float(ta[1]))
		animals.append(ca)
	orders.clear()
	for raw_o in d.get("orders", []):
		orders.append(raw_o.duplicate(true))
	return true
