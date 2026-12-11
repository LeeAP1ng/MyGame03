class_name IsoMath
extends RefCounted

const TILE_W := 64.0
const TILE_H := 64.0
const MAP_W := 80
const MAP_H := 52

const PIER_RECT := Rect2i(20, 18, 4, 3)

const OUTER_ISLANDS: Array[Array] = [
	[44.5, 9.8, 6.2, 4.6],
	[66.0, 12.6, 6.6, 4.8],
	[16.0, 32.8, 6.6, 4.8],
	[41.5, 28.8, 6.8, 5.0],
	[67.0, 32.0, 6.0, 4.5],
	[56.0, 43.0, 6.2, 4.5],
]


static func grid_to_iso(gx: float, gy: float) -> Vector2:
	return Vector2(gx * TILE_W, gy * TILE_H)


static func iso_to_grid(pos: Vector2) -> Vector2:
	return Vector2(pos.x / TILE_W, pos.y / TILE_H)


static func cell_center(cell: Vector2i) -> Vector2:
	return Vector2(float(cell.x) + 0.5, float(cell.y) + 0.5)


static func get_cell_rect(cx: int, cy: int, w: int = 1, h: int = 1, shrink: float = 0.0) -> PackedVector2Array:
	var x0 := (float(cx) + shrink) * TILE_W
	var y0 := (float(cy) + shrink) * TILE_H
	var x1 := (float(cx + w) - shrink) * TILE_W
	var y1 := (float(cy + h) - shrink) * TILE_H
	return PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)])


static func _smin(a: float, b: float, k: float = 2.0) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return minf(a, b) - h * h * k * 0.25


static func _ellipse_sd(gx: float, gy: float, cx: float, cy: float, rx: float, ry: float) -> float:
	var dx := (gx - cx) / rx
	var dy := (gy - cy) / ry
	return (sqrt(dx * dx + dy * dy) - 1.0) * minf(rx, ry)


## Signed distance in tile units: < 0 on land/beach, 0 at coastline, > 0 in ocean
static func island_signed_distance(gx: float, gy: float) -> float:
	var d_farm := _ellipse_sd(gx, gy, 12.5, 10.5, 12.0, 9.2)
	var d_nw := _ellipse_sd(gx, gy, 6.5, 5.2, 6.2, 4.6)
	var d_head := _ellipse_sd(gx, gy, 21.5, 14.2, 8.4, 4.8)
	var d_mine := _ellipse_sd(gx, gy, 31.0, 6.8, 9.2, 6.2)
	var d := _smin(_smin(_smin(d_farm, d_nw, 2.2), d_head, 2.4), d_mine, 2.2)
	for isl in OUTER_ISLANDS:
		d = minf(d, _ellipse_sd(gx, gy, float(isl[0]), float(isl[1]), float(isl[2]), float(isl[3])))
	var wobble := 0.68 * sin(gx * 0.37 + gy * 0.29) + 0.42 * cos(gx * 0.74 - gy * 0.61) + 0.24 * sin(gx * 1.35 + gy * 1.12)
	return d + wobble


static func get_beach_width(gx: float, gy: float) -> float:
	return 1.85 + 0.55 * sin(gx * 0.35 + gy * 0.28) + 0.25 * cos(gx * 0.78 - gy * 0.64)


static func _is_generated_path(gx: int, gy: int) -> bool:
	return (gy == 6 and gx >= 5 and gx <= 14) or (gx == 14 and gy >= 6 and gy <= 16) or (gy == 17 and gx >= 14 and gx <= 20) or (gx == 5 and gy >= 5 and gy <= 7) or (gy == 7 and gx >= 14 and gx <= 18) or (gx == 9 and gy >= 5 and gy <= 6)


static func _is_generated_ranch(gx: int, gy: int) -> bool:
	return gx >= 15 and gx <= 22 and gy >= 3 and gy <= 10


## Procedural terrain used once to seed WorldGrid; gameplay queries go through WorldGrid.
static func generate_terrain(gx: int, gy: int) -> int:
	if gx < 0 or gy < 0 or gx >= MAP_W or gy >= MAP_H:
		return WorldGrid.Terrain.DEEP_WATER
	if PIER_RECT.has_point(Vector2i(gx, gy)):
		return WorldGrid.Terrain.PIER
	var cx := float(gx) + 0.5
	var cy := float(gy) + 0.5
	var sd := island_signed_distance(cx, cy)
	if sd > 2.5:
		return WorldGrid.Terrain.DEEP_WATER
	if sd > 0.0:
		return WorldGrid.Terrain.WATER
	if sd > -get_beach_width(cx, cy):
		return WorldGrid.Terrain.BEACH
	if _is_generated_path(gx, gy):
		return WorldGrid.Terrain.PATH
	if _is_generated_ranch(gx, gy):
		return WorldGrid.Terrain.RANCH
	return WorldGrid.Terrain.GRASS
