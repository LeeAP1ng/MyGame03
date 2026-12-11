import os
import shutil
import math
from PIL import Image, ImageEnhance

ROOT = "/Users/liaping/Documents/MyProjects/MyGame03"
ASSETS = os.path.join(ROOT, "assets")
BACKUP = os.path.join(ROOT, "assets_backup_orig")

if not os.path.exists(BACKUP):
    shutil.copytree(ASSETS, BACKUP)
    print("Backed up original assets to assets_backup_orig/")


def in_iso_diamond(x: int, y: int, w: int = 64, h: int = 32) -> bool:
    dx = abs((x + 0.5) - w / 2.0) / (w / 2.0)
    dy = abs((y + 0.5) - h / 2.0) / (h / 2.0)
    return (dx + dy) <= 1.0


def diamond_edge_dist(x: int, y: int, w: int = 64, h: int = 32) -> float:
    dx = abs((x + 0.5) - w / 2.0) / (w / 2.0)
    dy = abs((y + 0.5) - h / 2.0) / (h / 2.0)
    return 1.0 - (dx + dy)


TILE_PX = 32


def make_tile(fn):
    # Square top-down pixel tile (32x32 -> drawn at 64x64 world cell)
    img = Image.new("RGBA", (TILE_PX, TILE_PX), (0, 0, 0, 0))
    px = img.load()
    for y in range(TILE_PX):
        for x in range(TILE_PX):
            px[x, y] = fn(x, y)
    return img


def hash2(x: int, y: int, seed: int = 0) -> int:
    n = (x * 374761393 + y * 668265263 + seed * 1442695041) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return (n ^ (n >> 16)) & 0xFF


def generate_dave_tiles():
    tiles_dir = os.path.join(ASSETS, "tiles")

    # 1. Tropical Ocean Water (4 crisp animated frames)
    for frame in range(4):
        def water_fn(x, y, f=frame):
            # Diagonal wave bands in bright Dave the Diver turquoise
            wave = ((x + y * 2 + f * 4) % 16)
            wave2 = ((x - y * 2 + f * 3) % 20)
            if wave in (0, 1) and ((x + f * 3) % 7 < 4):
                return (182, 245, 255, 255)  # crisp white-cyan sparkle
            if wave in (2, 3, 4):
                return (62, 206, 232, 255)   # bright turquoise crest
            if wave2 in (0, 1):
                return (34, 180, 216, 255)   # mid tropical cyan
            if ((x + y) % 8 == 0) and (hash2(x, y, f) < 40):
                return (18, 138, 184, 255)   # deep caustic accent
            return (24, 162, 204, 255)       # vibrant tropical ocean base
        make_tile(water_fn).save(os.path.join(tiles_dir, f"tile_water_{frame}.png"))

    # 2. Sunlit Tropical Beach Sand
    def beach_fn(x, y):
        h = hash2(x, y, 11)
        ripple = ((x + y * 3) % 12)
        if ripple == 0 and (x % 5 < 3):
            return (255, 240, 190, 255)      # sunlit sand highlight
        if ripple == 1 and (x % 5 < 3):
            return (232, 190, 112, 255)      # warm sand shadow
        if h < 12:
            return (255, 166, 138, 255)      # tiny coral shell fleck
        if h < 26:
            return (218, 174, 102, 255)      # pebble
        return (248, 218, 144, 255)          # bright golden beach base
    make_tile(beach_fn).save(os.path.join(tiles_dir, "tile_beach.png"))

    # 3. Lush Island Grass (0, 1, flower)
    for variant in (0, 1):
        def grass_fn(x, y, v=variant):
            h = hash2(x, y, 20 + v * 7)
            base = (78, 200, 96, 255) if v == 0 else (70, 190, 90, 255)
            # Crisp pixel grass blades
            if ((x + v * 3) % 9 == 0 and (y + v * 2) % 5 == 0):
                return (132, 232, 114, 255)  # sunlit blade tip
            if ((x + v * 3) % 9 == 0 and (y + v * 2) % 5 == 1):
                return (48, 154, 76, 255)    # blade shadow
            if h < 24:
                return (98, 214, 104, 255)
            if h > 234:
                return (56, 168, 82, 255)
            return base
        make_tile(grass_fn).save(os.path.join(tiles_dir, f"tile_grass_{variant}.png"))

    # Grass with bright tropical flowers
    flower_img = Image.open(os.path.join(tiles_dir, "tile_grass_0.png")).convert("RGBA")
    fpx = flower_img.load()
    flowers = [
        (8, 8, (255, 116, 136, 255), (255, 236, 112, 255)),    # coral pink
        (23, 13, (255, 224, 78, 255), (255, 255, 240, 255)),   # sunny yellow
        (14, 24, (248, 252, 255, 255), (255, 166, 72, 255)),   # tropical white/orange
    ]
    for fx, fy, petal, center in flowers:
        for ox, oy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
            if 0 <= fx + ox < TILE_PX and 0 <= fy + oy < TILE_PX:
                fpx[fx + ox, fy + oy] = petal
        fpx[fx, fy] = center
    flower_img.save(os.path.join(tiles_dir, "tile_grass_flower.png"))

    # 4. Sunlit Island Stone/Boardwalk Path (clean rectangular cobblestones)
    def path_fn(x, y):
        bx = x % 8
        by = y % 8
        if bx == 0 or by == 0:
            return (176, 146, 104, 255)      # crisp stone seam
        if bx == 1 or by == 1:
            return (252, 236, 198, 255)      # sunlit bevel
        return (234, 212, 166, 255)
    make_tile(path_fn).save(os.path.join(tiles_dir, "tile_path.png"))

    # 5. Tropical Wooden Pier (horizontal planks)
    def pier_fn(x, y):
        plank = y % 8
        if plank == 0:
            return (82, 54, 46, 255)         # dark marine-brown seam
        if plank == 1:
            return (242, 196, 134, 255)      # bright sunlit plank edge
        if plank == 7:
            return (174, 118, 68, 255)       # plank shadow
        if plank == 4 and (x % 12 == 2):
            return (64, 52, 58, 255)         # nail pixel
        return (214, 156, 94, 255)           # warm tropical wood
    make_tile(pier_fn).save(os.path.join(tiles_dir, "tile_pier.png"))

    # 6. Ranch Pasture
    def ranch_fn(x, y):
        h = hash2(x, y, 55)
        if h < 18:
            return (236, 212, 126, 255)      # sunny straw fleck
        if h < 45:
            return (124, 218, 102, 255)
        if h > 230:
            return (74, 178, 86, 255)
        return (98, 198, 94, 255)
    make_tile(ranch_fn).save(os.path.join(tiles_dir, "tile_ranch.png"))

    # 7. Tilled Soil (dry & wet) with crisp horizontal 3/4 farm furrows
    for wet in (False, True):
        def soil_fn(x, y, is_wet=wet):
            if x <= 1 or x >= TILE_PX - 2 or y <= 1 or y >= TILE_PX - 2:
                return (92, 60, 44, 255) if not is_wet else (42, 46, 56, 255)
            furrow = y % 5
            if not is_wet:
                if furrow in (0, 1):
                    return (196, 134, 82, 255)   # sunlit ridge
                if furrow == 2:
                    return (158, 100, 58, 255)   # mid soil
                return (116, 70, 42, 255)        # furrow groove
            else:
                if furrow == 0 and (x % 7 == 0):
                    return (116, 206, 232, 255)  # crisp water glint
                if furrow in (0, 1):
                    return (104, 74, 62, 255)    # wet ridge
                if furrow == 2:
                    return (76, 54, 50, 255)
                return (52, 40, 46, 255)         # deep moist groove
        make_tile(soil_fn).save(os.path.join(tiles_dir, "tile_soil_wet.png" if wet else "tile_soil_dry.png"))

    print("Generated 13 crisp Dave-the-Diver style tiles.")


def restyle_sprite_file(src_path: str, dst_path: str, colors: int = 20, add_outline: bool = True):
    img = Image.open(src_path).convert("RGBA")
    w, h = img.size

    # 1. Clean alpha (eliminate blurry AI semi-transparent halo)
    r, g, b, a = img.split()
    a_clean = a.point(lambda v: 255 if v >= 135 else 0)

    # 2. Vibrant Dave-the-Diver tropical color grading
    rgb = Image.merge("RGB", (r, g, b))
    rgb = ImageEnhance.Color(rgb).enhance(1.22)
    rgb = ImageEnhance.Contrast(rgb).enhance(1.12)
    rgb = ImageEnhance.Brightness(rgb).enhance(1.05)

    # 3. Crisp pixel quantization (no dithering -> clean pixel color bands)
    q_rgb = rgb.quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")

    # 4. Re-assemble with clean alpha
    out = Image.merge("RGBA", (*q_rgb.split(), a_clean))

    # 5. Optional crisp 1px dark marine-navy outline on outer silhouette
    if add_outline:
        px = out.load()
        outline_col = (26, 36, 58, 255)
        to_outline = []
        for y in range(h):
            for x in range(w):
                if px[x, y][3] == 0:
                    # Check 4-neighbors
                    for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                        if 0 <= nx < w and 0 <= ny < h and px[nx, ny][3] == 255:
                            to_outline.append((x, y))
                            break
        for x, y in to_outline:
            px[x, y] = outline_col

    out.save(dst_path)


def restyle_all_sprites():
    src_sprites = os.path.join(BACKUP, "sprites")
    dst_sprites = os.path.join(ASSETS, "sprites")

    for root_dir, _, files in os.walk(src_sprites):
        rel = os.path.relpath(root_dir, src_sprites)
        out_dir = os.path.join(dst_sprites, rel) if rel != "." else dst_sprites
        os.makedirs(out_dir, exist_ok=True)
        for fn in files:
            if not fn.endswith(".png"):
                continue
            src_p = os.path.join(root_dir, fn)
            dst_p = os.path.join(out_dir, fn)
            is_tool = "tools" in root_dir
            is_sheet = "_sheet" in fn
            # Use 16 colors for tools/sheets, 24 for large buildings
            n_col = 16 if (is_tool or is_sheet) else 24
            restyle_sprite_file(src_p, dst_p, colors=n_col, add_outline=(not is_tool))

    print("Restyled all sprites into crisp quantized Dave-the-Diver pixel art.")


if __name__ == "__main__":
    import sys
    generate_dave_tiles()
    if "--tiles-only" not in sys.argv:
        restyle_all_sprites()
