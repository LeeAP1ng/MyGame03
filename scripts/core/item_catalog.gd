class_name ItemCatalog
extends RefCounted

const CROPS: Dictionary = {
	"wheat": {
		"id": "wheat",
		"name": "小麦",
		"seed_id": "seed_wheat",
		"seed_name": "小麦种子",
		"days": 1,
		"regrow_days": 0,
		"seed_price": 10,
		"sell_price": 25,
		"xp": 12,
		"color": Color(0.95, 0.78, 0.24),
	},
	"carrot": {
		"id": "carrot",
		"name": "胡萝卜",
		"seed_id": "seed_carrot",
		"seed_name": "胡萝卜种子",
		"days": 2,
		"regrow_days": 0,
		"seed_price": 20,
		"sell_price": 55,
		"xp": 22,
		"color": Color(0.96, 0.48, 0.16),
	},
	"strawberry": {
		"id": "strawberry",
		"name": "草莓",
		"seed_id": "seed_strawberry",
		"seed_name": "草莓种子",
		"days": 3,
		"regrow_days": 2,
		"seed_price": 45,
		"sell_price": 135,
		"xp": 40,
		"color": Color(0.92, 0.22, 0.30),
	},
}

const ITEMS: Dictionary = {
	"seed_wheat": {"id": "seed_wheat", "name": "小麦种子", "category": "seed", "buy_price": 10, "sell_price": 5, "color": Color(0.92, 0.80, 0.36)},
	"seed_carrot": {"id": "seed_carrot", "name": "胡萝卜种子", "category": "seed", "buy_price": 20, "sell_price": 10, "color": Color(0.96, 0.52, 0.22)},
	"seed_strawberry": {"id": "seed_strawberry", "name": "草莓种子", "category": "seed", "buy_price": 45, "sell_price": 22, "color": Color(0.92, 0.28, 0.36)},
	"wheat": {"id": "wheat", "name": "小麦", "category": "crop", "buy_price": 0, "sell_price": 25, "color": Color(0.95, 0.78, 0.24)},
	"carrot": {"id": "carrot", "name": "胡萝卜", "category": "crop", "buy_price": 0, "sell_price": 55, "color": Color(0.96, 0.48, 0.16)},
	"strawberry": {"id": "strawberry", "name": "草莓", "category": "crop", "buy_price": 0, "sell_price": 135, "color": Color(0.92, 0.22, 0.30)},
	"wheat_feed": {"id": "wheat_feed", "name": "干草饲料", "category": "feed", "buy_price": 15, "sell_price": 8, "color": Color(0.76, 0.68, 0.30)},
	"egg": {"id": "egg", "name": "新鲜鸡蛋", "category": "ranch", "buy_price": 0, "sell_price": 40, "color": Color(0.98, 0.94, 0.82)},
	"milk": {"id": "milk", "name": "香浓鲜奶", "category": "ranch", "buy_price": 0, "sell_price": 75, "color": Color(0.94, 0.97, 1.0)},
	"sardine": {"id": "sardine", "name": "沙丁鱼", "category": "fish", "buy_price": 0, "sell_price": 25, "color": Color(0.56, 0.74, 0.88)},
	"clownfish": {"id": "clownfish", "name": "小丑鱼", "category": "fish", "buy_price": 0, "sell_price": 45, "color": Color(0.98, 0.48, 0.18)},
	"sea_bass": {"id": "sea_bass", "name": "海鲈鱼", "category": "fish", "buy_price": 0, "sell_price": 70, "color": Color(0.38, 0.64, 0.60)},
	"red_snapper": {"id": "red_snapper", "name": "红鲷鱼", "category": "fish", "buy_price": 0, "sell_price": 95, "color": Color(0.92, 0.30, 0.32)},
	"golden_carp": {"id": "golden_carp", "name": "金鳞锦鲤", "category": "fish", "buy_price": 0, "sell_price": 150, "color": Color(0.98, 0.76, 0.20)},
	"tuna": {"id": "tuna", "name": "蓝鳍金枪鱼", "category": "fish", "buy_price": 0, "sell_price": 220, "color": Color(0.18, 0.40, 0.74)},
	# Mining ores
	"copper_ore": {"id": "copper_ore", "name": "铜矿石", "category": "ore", "buy_price": 0, "sell_price": 18, "color": Color(0.90, 0.48, 0.22)},
	"iron_ore": {"id": "iron_ore", "name": "铁矿石", "category": "ore", "buy_price": 0, "sell_price": 32, "color": Color(0.70, 0.80, 0.90)},
	"gold_ore": {"id": "gold_ore", "name": "金矿石", "category": "ore", "buy_price": 0, "sell_price": 65, "color": Color(0.98, 0.80, 0.20)},
	# Workshop crafted products
	"flour": {"id": "flour", "name": "小麦面粉", "category": "craft", "buy_price": 0, "sell_price": 62, "color": Color(0.98, 0.95, 0.82)},
	"cheese": {"id": "cheese", "name": "海岛奶酪", "category": "craft", "buy_price": 0, "sell_price": 175, "color": Color(0.99, 0.82, 0.28)},
	"copper_bar": {"id": "copper_bar", "name": "铜锭", "category": "craft", "buy_price": 0, "sell_price": 52, "color": Color(0.94, 0.54, 0.24)},
	"iron_bar": {"id": "iron_bar", "name": "铁锭", "category": "craft", "buy_price": 0, "sell_price": 92, "color": Color(0.76, 0.86, 0.96)},
	"gold_bar": {"id": "gold_bar", "name": "金锭", "category": "craft", "buy_price": 0, "sell_price": 185, "color": Color(1.0, 0.86, 0.24)},
	"seafood_platter": {"id": "seafood_platter", "name": "海鲜拼盘", "category": "craft", "buy_price": 0, "sell_price": 145, "color": Color(1.0, 0.48, 0.36)},
}

const RECIPES: Array[Dictionary] = [
	{"id": "flour", "name": "小麦面粉", "reqs": {"wheat": 2}, "out_id": "flour", "out_qty": 1, "xp": 14},
	{"id": "cheese", "name": "海岛奶酪", "reqs": {"milk": 2}, "out_id": "cheese", "out_qty": 1, "xp": 24},
	{"id": "copper_bar", "name": "冶炼铜锭", "reqs": {"copper_ore": 2}, "out_id": "copper_bar", "out_qty": 1, "xp": 16},
	{"id": "iron_bar", "name": "冶炼铁锭", "reqs": {"iron_ore": 2}, "out_id": "iron_bar", "out_qty": 1, "xp": 26},
	{"id": "gold_bar", "name": "冶炼金锭", "reqs": {"gold_ore": 2}, "out_id": "gold_bar", "out_qty": 1, "xp": 42},
	{"id": "seafood_platter", "name": "海鲜拼盘", "reqs": {"sardine": 1, "wheat": 1}, "out_id": "seafood_platter", "out_qty": 1, "xp": 28},
]

const FISH_POOL: Array[Dictionary] = [
	{"id": "sardine", "weight": 34.0, "min_dist": 0.0},
	{"id": "clownfish", "weight": 26.0, "min_dist": 0.0},
	{"id": "sea_bass", "weight": 18.0, "min_dist": 0.2},
	{"id": "red_snapper", "weight": 12.0, "min_dist": 0.3},
	{"id": "golden_carp", "weight": 7.0, "min_dist": 0.45},
	{"id": "tuna", "weight": 3.0, "min_dist": 0.6},
]

const ANIMAL_TYPES: Dictionary = {
	"chicken": {"kind": "chicken", "name": "小母鸡", "price": 120, "produce": "egg", "produce_name": "新鲜鸡蛋"},
	"cow": {"kind": "cow", "name": "花斑奶牛", "price": 260, "produce": "milk", "produce_name": "香浓鲜奶"},
}

const CUSTOMER_NAMES: Array[String] = [
	"面包师安娜", "码头老周", "旅店老板娘", "杂货铺小李", "灯塔守望者", "海风餐厅主厨"
]


static func get_item_info(item_id: String) -> Dictionary:
	return ITEMS.get(item_id, {"id": item_id, "name": item_id, "category": "misc", "buy_price": 0, "sell_price": 10, "color": Color.WHITE})


static func get_crop_info(crop_id: String) -> Dictionary:
	return CROPS.get(crop_id, {})


static func roll_crop_quality(farmer_level: int) -> int:
	# 0 = 普通, 1 = ★银星, 2 = ★★金星
	var gold_chance := clampf(0.08 + float(farmer_level - 1) * 0.03, 0.08, 0.35)
	var silver_chance := clampf(0.24 + float(farmer_level - 1) * 0.04, 0.24, 0.45)
	var r := randf()
	if r < gold_chance:
		return 2
	if r < gold_chance + silver_chance:
		return 1
	return 0


static func get_seed_crop_id(seed_id: String) -> String:
	for crop_id in CROPS.keys():
		if String(CROPS[crop_id]["seed_id"]) == seed_id:
			return String(crop_id)
	return ""


static func get_all_sellables() -> Array[String]:
	var out: Array[String] = []
	for k in [
		"wheat", "carrot", "strawberry", "egg", "milk",
		"sardine", "clownfish", "sea_bass", "red_snapper", "golden_carp", "tuna",
		"copper_ore", "iron_ore", "gold_ore",
		"flour", "cheese", "copper_bar", "iron_bar", "gold_bar", "seafood_platter",
	]:
		out.append(k)
	return out


static func pick_random_fish(charge_ratio: float = 0.5) -> Dictionary:
	var candidates: Array[Dictionary] = []
	var total_w := 0.0
	for entry in FISH_POOL:
		if charge_ratio >= float(entry["min_dist"]) - 0.15:
			var w := float(entry["weight"])
			if charge_ratio > 0.65 and float(entry["min_dist"]) >= 0.4:
				w *= 1.8
			candidates.append({"id": String(entry["id"]), "w": w})
			total_w += w
	var roll := randf() * total_w
	var acc := 0.0
	for c in candidates:
		acc += float(c["w"])
		if roll <= acc:
			return get_item_info(String(c["id"]))
	return get_item_info("sardine")


static func generate_orders(day: int, count: int = 3) -> Array[Dictionary]:
	var pool: Array[String] = ["wheat", "carrot", "egg", "sardine", "clownfish", "sea_bass"]
	if day >= 2:
		pool.append("milk")
		pool.append("strawberry")
		pool.append("red_snapper")
	var orders: Array[Dictionary] = []
	for i in range(count):
		var seed_v := day * 37 + i * 19
		var customer := CUSTOMER_NAMES[(seed_v) % CUSTOMER_NAMES.size()]
		var reqs: Dictionary = {}
		var base_val := 0
		var num_items := 1 if (i == 0 and day == 1) else 2
		for j in range(num_items):
			var idx := (seed_v + j * 11 + j * j) % pool.size()
			var item_id := pool[idx]
			var qty := 1 + ((seed_v + j * 5) % 2)
			if item_id == "wheat":
				qty += 1
			reqs[item_id] = int(reqs.get(item_id, 0)) + qty
			base_val += int(get_item_info(item_id)["sell_price"]) * qty
		var bonus_gold := int(round(float(base_val) * 1.35))
		var xp_reward := 15 + num_items * 12 + day * 3
		orders.append({
			"id": "ord_%d_%d" % [day, i],
			"customer": customer,
			"reqs": reqs,
			"gold": bonus_gold,
			"xp": xp_reward,
		})
	return orders
