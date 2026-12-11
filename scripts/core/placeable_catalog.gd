class_name PlaceableCatalog
extends RefCounted

const BUILD_TERRAIN: Array[int] = [WorldGrid.Terrain.GRASS, WorldGrid.Terrain.PATH, WorldGrid.Terrain.RANCH]
const NATURE_TERRAIN: Array[int] = [WorldGrid.Terrain.GRASS, WorldGrid.Terrain.PATH, WorldGrid.Terrain.RANCH, WorldGrid.Terrain.BEACH]

## size: footprint in cells (origin = top-left cell)
## fill: sprite width relative to footprint width
## visual_rows: rows above the footprint covered by the sprite (for click picking)
const DEFS: Dictionary = {
	"farmhouse": {
		"name": "农舍", "category": "building", "size": Vector2i(3, 2),
		"sprite": "farmhouse.png", "fill": 1.10, "visual_rows": 2, "shadow": Vector2i(150, 50),
		"unique": true, "movable": true, "removable": false, "price": 0, "interact": "sleep",
		"desc": "点击睡觉进入下一天",
	},
	"workshop": {
		"name": "生产工坊", "category": "building", "size": Vector2i(3, 2),
		"sprite": "workshop.png", "fill": 1.00, "visual_rows": 2, "shadow": Vector2i(140, 46),
		"unique": true, "movable": true, "removable": false, "price": 0, "interact": "workshop",
		"desc": "冶炼矿石、加工农产品",
	},
	"order_board": {
		"name": "订单板", "category": "building", "size": Vector2i(2, 1),
		"sprite": "order_board.png", "fill": 0.80, "visual_rows": 1, "shadow": Vector2i(80, 26),
		"unique": true, "movable": true, "removable": false, "price": 0, "interact": "orders",
		"desc": "查看并交付订单",
	},
	"chicken_coop": {
		"name": "鸡舍", "category": "building", "size": Vector2i(2, 2),
		"sprite": "chicken_coop.png", "fill": 1.05, "visual_rows": 1, "shadow": Vector2i(110, 40),
		"unique": false, "movable": true, "removable": true, "price": 600, "interact": "",
		"desc": "每座鸡舍可饲养 6 只鸡",
	},
	"cow_barn": {
		"name": "牛棚", "category": "building", "size": Vector2i(3, 2),
		"sprite": "cow_barn.png", "fill": 0.95, "visual_rows": 2, "shadow": Vector2i(150, 50),
		"unique": false, "movable": true, "removable": true, "price": 1200, "interact": "",
		"desc": "每座牛棚可饲养 4 头牛",
	},
	"tree": {
		"name": "果树", "category": "nature", "size": Vector2i(1, 1),
		"sprite": "farm_tree.png", "fill": 1.60, "visual_rows": 1, "shadow": Vector2i(90, 36),
		"unique": false, "movable": false, "removable": false, "price": 0, "interact": "shake",
	},
	"copper_ore": {
		"name": "铜矿石", "category": "ore", "size": Vector2i(1, 1),
		"sprite": "ore_copper.png", "fill": 1.05, "visual_rows": 0, "shadow": Vector2i(54, 20),
		"unique": false, "movable": false, "removable": false, "price": 0, "interact": "mine", "max_hp": 3,
	},
	"iron_ore": {
		"name": "铁矿石", "category": "ore", "size": Vector2i(1, 1),
		"sprite": "ore_iron.png", "fill": 1.05, "visual_rows": 0, "shadow": Vector2i(54, 20),
		"unique": false, "movable": false, "removable": false, "price": 0, "interact": "mine", "max_hp": 3,
	},
	"gold_ore": {
		"name": "金矿石", "category": "ore", "size": Vector2i(1, 1),
		"sprite": "ore_gold.png", "fill": 1.05, "visual_rows": 0, "shadow": Vector2i(54, 20),
		"unique": false, "movable": false, "removable": false, "price": 0, "interact": "mine", "max_hp": 3,
	},
}

const BUILD_MENU: Array[String] = ["chicken_coop", "cow_barn", "farmhouse", "workshop", "order_board"]

const DEFAULT_LAYOUT: Array[Array] = [
	["farmhouse", 5, 2], ["workshop", 9, 3], ["order_board", 11, 6],
	["chicken_coop", 16, 5], ["cow_barn", 20, 8],
	["tree", 3, 5], ["tree", 4, 8], ["tree", 3, 12], ["tree", 6, 13],
	["tree", 13, 2], ["tree", 24, 6], ["tree", 24, 3], ["tree", 25, 8],
	["tree", 13, 13], ["tree", 26, 12], ["tree", 42, 8], ["tree", 64, 11],
	["tree", 14, 31], ["tree", 39, 27], ["tree", 65, 30], ["tree", 54, 41],
	["copper_ore", 26, 4], ["copper_ore", 28, 5], ["copper_ore", 31, 4],
	["iron_ore", 33, 6], ["iron_ore", 35, 5], ["copper_ore", 30, 8], ["iron_ore", 34, 9],
	["iron_ore", 43, 10], ["gold_ore", 46, 9], ["gold_ore", 65, 13], ["gold_ore", 67, 12],
	["iron_ore", 15, 33], ["gold_ore", 17, 32], ["iron_ore", 40, 29], ["gold_ore", 43, 28],
	["gold_ore", 67, 32], ["gold_ore", 56, 43],
]


static func get_def(def_id: String) -> Dictionary:
	return DEFS.get(def_id, {})


static func allowed_terrain(def_id: String) -> Array[int]:
	var cat := String(get_def(def_id).get("category", ""))
	return BUILD_TERRAIN if cat == "building" else NATURE_TERRAIN
