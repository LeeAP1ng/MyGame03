class_name WorldGrid
extends RefCounted

enum Terrain { DEEP_WATER, WATER, BEACH, GRASS, PATH, RANCH, PIER }

const WIDTH := IsoMath.MAP_W
const HEIGHT := IsoMath.MAP_H

var terrain := PackedByteArray()
var soil := PackedByteArray()
## Cell -> object uid (0 = empty)
var occupant := PackedInt32Array()
## uid -> {"uid", "def_id", "cell": Vector2i, "data": Dictionary}
var objects: Dictionary = {}
var next_uid: int = 1


func _init() -> void:
	generate_terrain()


func generate_terrain() -> void:
	var n := WIDTH * HEIGHT
	terrain.resize(n)
	soil.resize(n)
	occupant.resize(n)
	soil.fill(0)
	occupant.fill(0)
	for gy in range(HEIGHT):
		for gx in range(WIDTH):
			terrain[gy * WIDTH + gx] = IsoMath.generate_terrain(gx, gy)
	objects.clear()
	next_uid = 1


func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < WIDTH and c.y < HEIGHT


func _idx(c: Vector2i) -> int:
	return c.y * WIDTH + c.x


static func cell_of(gpos: Vector2) -> Vector2i:
	return Vector2i(int(floor(gpos.x)), int(floor(gpos.y)))


# --- Terrain ---------------------------------------------------------------

func get_terrain(c: Vector2i) -> int:
	if not in_bounds(c):
		return Terrain.DEEP_WATER
	return terrain[_idx(c)]


func set_terrain(c: Vector2i, t: int) -> void:
	if in_bounds(c):
		terrain[_idx(c)] = t


func is_water(c: Vector2i) -> bool:
	var t := get_terrain(c)
	return t == Terrain.WATER or t == Terrain.DEEP_WATER


func is_land(c: Vector2i) -> bool:
	return not is_water(c)


func is_tilled(c: Vector2i) -> bool:
	return in_bounds(c) and soil[_idx(c)] != 0


func set_tilled(c: Vector2i, v: bool) -> void:
	if in_bounds(c):
		soil[_idx(c)] = 1 if v else 0


func is_near_water(gx: float, gy: float, radius: float = 2.8) -> bool:
	var min_x := int(floor(gx - radius))
	var max_x := int(ceil(gx + radius))
	var min_y := int(floor(gy - radius))
	var max_y := int(ceil(gy + radius))
	for ty in range(min_y, max_y + 1):
		for tx in range(min_x, max_x + 1):
			var c := Vector2i(tx, ty)
			if is_water(c) and Vector2(gx, gy).distance_to(IsoMath.cell_center(c)) <= radius:
				return true
	return false


# --- Objects ---------------------------------------------------------------

func get_object(uid: int) -> Dictionary:
	return objects.get(uid, {})


func object_at(c: Vector2i) -> Dictionary:
	if not in_bounds(c):
		return {}
	var uid := occupant[_idx(c)]
	if uid == 0:
		return {}
	return objects.get(uid, {})


## Picks the object under a world point, including the part of tall sprites drawn above the footprint.
func pick_object(gpos: Vector2) -> Dictionary:
	var c := cell_of(gpos)
	for dy in range(0, 4):
		var obj := object_at(c + Vector2i(0, dy))
		if obj.is_empty():
			continue
		if dy == 0:
			return obj
		var origin: Vector2i = obj["cell"]
		var rows := int(PlaceableCatalog.get_def(String(obj["def_id"])).get("visual_rows", 0))
		if c.y >= origin.y - rows:
			return obj
	return {}


func objects_of(def_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for obj in objects.values():
		if String(obj["def_id"]) == def_id:
			out.append(obj)
	return out


func count_of(def_id: String) -> int:
	return objects_of(def_id).size()


func footprint_cells(def_id: String, origin: Vector2i) -> Array[Vector2i]:
	var size: Vector2i = PlaceableCatalog.get_def(def_id).get("size", Vector2i.ONE)
	var cells: Array[Vector2i] = []
	for dy in range(size.y):
		for dx in range(size.x):
			cells.append(origin + Vector2i(dx, dy))
	return cells


func object_rect(obj: Dictionary) -> Rect2:
	var size: Vector2i = PlaceableCatalog.get_def(String(obj["def_id"])).get("size", Vector2i.ONE)
	var origin: Vector2i = obj["cell"]
	return Rect2(Vector2(origin), Vector2(size))


## Distance (in cells) from a world grid point to the nearest edge of an object's footprint.
func distance_to_object(obj: Dictionary, p: Vector2) -> float:
	var r := object_rect(obj)
	var q := Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y))
	return p.distance_to(q)


func check_placement(def_id: String, origin: Vector2i, ignore_uid: int = 0) -> Dictionary:
	var def := PlaceableCatalog.get_def(def_id)
	if def.is_empty():
		return {"ok": false, "msg": "未知建筑", "bad_cells": []}
	var allowed := PlaceableCatalog.allowed_terrain(def_id)
	var bad: Array[Vector2i] = []
	var msg := ""
	for c in footprint_cells(def_id, origin):
		if not in_bounds(c):
			bad.append(c)
			msg = "超出地图范围"
			continue
		var i := _idx(c)
		if not allowed.has(int(terrain[i])):
			bad.append(c)
			if msg == "":
				msg = "这里的地形不能建造（需要草地、小路或牧场）"
		elif soil[i] != 0:
			bad.append(c)
			if msg == "":
				msg = "不能建在耕地上"
		elif occupant[i] != 0 and occupant[i] != ignore_uid:
			bad.append(c)
			if msg == "":
				msg = "与其他建筑或物体重叠"
	return {"ok": bad.is_empty(), "msg": msg, "bad_cells": bad}


func _stamp(def_id: String, origin: Vector2i, value: int) -> void:
	for c in footprint_cells(def_id, origin):
		if in_bounds(c):
			occupant[_idx(c)] = value


func place(def_id: String, origin: Vector2i, data: Dictionary = {}, uid: int = 0) -> int:
	if not bool(check_placement(def_id, origin)["ok"]):
		return 0
	if uid <= 0:
		uid = next_uid
	next_uid = maxi(next_uid, uid + 1)
	var d := data.duplicate(true)
	var max_hp := int(PlaceableCatalog.get_def(def_id).get("max_hp", 0))
	if max_hp > 0 and not d.has("hp"):
		d["hp"] = max_hp
		d["max_hp"] = max_hp
	objects[uid] = {"uid": uid, "def_id": def_id, "cell": origin, "data": d}
	_stamp(def_id, origin, uid)
	return uid


func move_object(uid: int, origin: Vector2i) -> Dictionary:
	var obj := get_object(uid)
	if obj.is_empty():
		return {"ok": false, "msg": "物体不存在"}
	var def_id := String(obj["def_id"])
	var chk := check_placement(def_id, origin, uid)
	if not bool(chk["ok"]):
		return chk
	_stamp(def_id, obj["cell"], 0)
	obj["cell"] = origin
	_stamp(def_id, origin, uid)
	return {"ok": true, "msg": ""}


func remove_object(uid: int) -> Dictionary:
	var obj := get_object(uid)
	if obj.is_empty():
		return {}
	_stamp(String(obj["def_id"]), obj["cell"], 0)
	objects.erase(uid)
	return obj


func build_default_objects() -> void:
	objects.clear()
	occupant.fill(0)
	next_uid = 1
	for entry in PlaceableCatalog.DEFAULT_LAYOUT:
		var uid := place(String(entry[0]), Vector2i(int(entry[1]), int(entry[2])))
		if uid == 0:
			push_warning("WorldGrid: default %s at (%d, %d) could not be placed" % [entry[0], entry[1], entry[2]])


# --- Movement --------------------------------------------------------------

func is_walkable(gx: float, gy: float) -> bool:
	if gx < 0.8 or gy < 0.8 or gx > float(WIDTH) - 0.8 or gy > float(HEIGHT) - 0.8:
		return false
	var c := cell_of(Vector2(gx, gy))
	var t := get_terrain(c)
	if t == Terrain.WATER or t == Terrain.DEEP_WATER:
		return false
	if t != Terrain.PIER and IsoMath.island_signed_distance(gx, gy) > -0.04:
		return false
	return occupant[_idx(c)] == 0


func can_till(c: Vector2i) -> Dictionary:
	if get_terrain(c) != Terrain.GRASS:
		return {"ok": false, "msg": "这里不能开垦耕地（只能开垦草地）"}
	if is_tilled(c):
		return {"ok": false, "msg": "已经是耕地了"}
	if occupant[_idx(c)] != 0:
		return {"ok": false, "msg": "这里被建筑或物体占用了"}
	return {"ok": true, "msg": ""}


# --- Save / load -----------------------------------------------------------

func serialize_objects() -> Array:
	var out: Array = []
	for obj in objects.values():
		var c: Vector2i = obj["cell"]
		out.append({"uid": int(obj["uid"]), "def_id": String(obj["def_id"]), "x": c.x, "y": c.y, "data": obj["data"]})
	return out


func load_objects(arr: Array) -> void:
	objects.clear()
	occupant.fill(0)
	next_uid = 1
	for raw in arr:
		var d: Dictionary = raw
		var uid := place(String(d.get("def_id", "")), Vector2i(int(d.get("x", 0)), int(d.get("y", 0))), d.get("data", {}), int(d.get("uid", 0)))
		if uid == 0:
			push_warning("WorldGrid: saved object %s could not be restored" % str(d))
