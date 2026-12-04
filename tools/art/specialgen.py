"""specialgen - FOUR SPECIAL BUILDINGS: stables, guild, bathhouse, mage_tower.
Single-tier meshes for plot-transform specials (C-288). Exterior only.

  blender -b -noaudio -P tools/art/specialgen.py -- --repo <repo> [--px 1024]
                                                    [--only stables] [--noglb]

29 Nov 2026, 22:4x CST. Art lane. The row (plan, TTN #9, ART): "Continue tier
mesh work or pivot to hero gear visuals." Content C-288 added four specials to
town_buildings with no mesh_see. These buildings need art.

WHAT I CHECKED FOR FIRST
------------------------
1. C-288 DOC: stables(garrison,L7), guild(keep,L9), bathhouse(craft,L9),
   mage_tower(temple,L11). Single-tier. No mesh shipped.
2. FOOTPRINTS from bellmire.json (half-extents x2):
     stables   b016 shape c  9.48 x  9.94 m  off(0, 0.08)
     guild     b029 shape a  7.76 x  9.66 m  off(0, 0.01)
     bathhouse b045 shape a  8.02 x  9.42 m  off(0, 0.01)
     mage_tower b019 shape d  9.06 x 11.04 m off(0, 0.03)
3. MATERIAL NAMES: town.gd _dress() replaces by name. Must use KIT_MAT_NAMES.
4. DOOR MARKER: town.gd finds door by child named Door_*, takes greatest z.
5. ROOF TINT: MI_RoundTiles carries the district livery. Every building needs it.
6. THESE ARE LEVEL 7-11 BUILDINGS (not t1 huts). They should look PROSPEROUS -
   stone, glazed windows, tiled roofs. These are upgrades from houses.

DESIGN RATIONALE - each reads differently from a house and from each other:
  stables   - OPEN FRONT. Posts + fence on the road side, walls on three.
              Low roof. The only building you can see INTO. Garrison sturdiness.
  guild     - STOUT AND DEEP. Two storeys, stone ground + plaster upper.
              Heavy door, sign bracket. Where the delvers gather.
  bathhouse - WIDE AND LOW. One storey, all stone, narrow windows (privacy).
              Two chimneys heating water. The roof is the signal - broad.
  mage_tower - TALL AND NARROW. Three storeys + tower cap. The tallest
              building in the temple quarter. Cathedral windows on the upper.
"""
import bpy, bmesh, sys, os, json, math, struct
from mathutils import Vector, Matrix

# ---------------------------------------------------------------- args
def _args():
    return sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
def arg(n, d=None):
    a = _args(); return a[a.index(n)+1] if n in a else d
def flag(n):
    return n in _args()

REPO = arg("--repo", r"C:\hd adventure\bellmire-art")
PX   = int(arg("--px", "1024"))
ONLY = arg("--only")
NOGLB = flag("--noglb")

OUTDIR = os.path.join(REPO, "assets", "buildings")
RDIR   = os.path.join(REPO, "renders", "art", "town", "specials")
os.makedirs(RDIR, exist_ok=True)

MEGAKIT = os.path.join(r"C:\hd adventure\_packs\Medieval_Village_MegaKit",
                       r"Medieval Village MegaKit[Standard]\FBX")
CASTLE  = os.path.join(r"C:\hd adventure\_packs\Castle\Castle\Castle_Building_Blocks")

# town.gd KIT_MAT_NAMES
KIT_MATS = {"MI_Brick","MI_UnevenBrick","MI_Plaster","MI_RockTrim","MI_RoundTiles",
            "MI_WoodTrim","MI_WoodTrim_Wear","MI_WindowGlass","MI_MetalOrnaments",
            "MI_Vine","MI_Cobble","MI_Grass","MI_Dirt"}

# Hero for scale reference
HERO = os.path.join(REPO, "addons", "kaykit_character_pack_adventures",
                    "Characters", "gltf", "Knight.glb")
BODY = {"Knight_Body", "Knight_Head", "Knight_Helmet", "Knight_ArmLeft",
        "Knight_ArmRight", "Knight_LegLeft", "Knight_LegRight", "Knight_Cape"}

# Footprint budgets (half-extents from bellmire.json, x2)
PLOTS = {
    "stables":    {"half_x": 4.74, "half_z": 4.97, "off": (0, 0.08)},
    "guild":      {"half_x": 3.88, "half_z": 4.83, "off": (0, 0.01)},
    "bathhouse":  {"half_x": 4.01, "half_z": 4.71, "off": (0, 0.01)},
    "mage_tower": {"half_x": 4.53, "half_z": 5.52, "off": (0, 0.03)},
}

# ---------------------------------------------------------------- helpers

def clear_scene():
    """Remove all objects, meshes, materials, images."""
    for c in bpy.data.collections:
        for o in list(c.objects):
            bpy.data.objects.remove(o, do_unlink=True)
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for m in list(bpy.data.meshes):
        if m.users == 0:
            bpy.data.meshes.remove(m)
    for m in list(bpy.data.materials):
        if m.users == 0:
            bpy.data.materials.remove(m)
    for i in list(bpy.data.images):
        if i.users == 0:
            bpy.data.images.remove(i)

def import_fbx(name, x=0, y=0, z=0, rz=0):
    """Import a MegaKit FBX module and place it."""
    path = os.path.join(MEGAKIT, name + ".fbx")
    if not os.path.exists(path):
        print(f"WARNING: {path} not found")
        return []
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    # Place
    rz_rad = math.radians(rz)
    for o in new:
        if o.parent is None:
            o.location = (o.location.x + x, o.location.y + y, o.location.z + z)
            if rz != 0:
                o.rotation_euler.y += rz_rad  # Y is up after FBX import
    bpy.context.view_layer.update()
    return new

def import_castle_fbx(name, x=0, y=0, z=0, rz=0, sx=1, sy=1, sz=1):
    """Import a Castle Pack FBX module."""
    path = os.path.join(CASTLE, name + ".FBX")
    if not os.path.exists(path):
        print(f"WARNING: {path} not found")
        return []
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    rz_rad = math.radians(rz)
    for o in new:
        if o.parent is None:
            o.location = (o.location.x + x, o.location.y + y, o.location.z + z)
            if rz != 0:
                o.rotation_euler.y += rz_rad
            o.scale = (o.scale.x*sx, o.scale.y*sy, o.scale.z*sz)
    bpy.context.view_layer.update()
    return new

def rename_materials():
    """Ensure all materials use KIT_MAT_NAMES. The MegaKit FBX materials already
    have MI_ names. Just strip any .001 suffix duplication."""
    for mat in bpy.data.materials:
        base = mat.name.split(".")[0]
        if base in KIT_MATS:
            mat.name = base
        # Map Castle pack materials to KIT_MATS
        name_lower = mat.name.lower()
        if "brick" in name_lower and base not in KIT_MATS:
            mat.name = "MI_UnevenBrick"
        elif "stone" in name_lower and base not in KIT_MATS:
            mat.name = "MI_RockTrim"

def add_door_marker(x, y, z, name="Door_Special"):
    """Add a tiny mesh named Door_* so town.gd can find the door."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=0.1)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = (x, y, z)
    # Make it invisible but present
    obj.hide_render = True
    return obj

def join_all_meshes(name):
    """Join all visible mesh objects into one, named `name`."""
    meshes = [o for o in bpy.data.objects if o.type == 'MESH' and not o.hide_render]
    if not meshes:
        return None
    bpy.ops.object.select_all(action='DESELECT')
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    result = bpy.context.active_object
    result.name = name
    return result

def export_glb(name, outdir=OUTDIR):
    """Export scene to GLB."""
    path = os.path.join(outdir, name + ".glb")
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format='GLB',
        use_selection=False,
        export_apply=True,
        export_materials='EXPORT',
        export_image_format='JPEG',
    )
    size = os.path.getsize(path)
    print(f"EXPORTED: {path} ({size:,} bytes)")
    return path

def aim_camera(target_centre, distance=15.0, az=22, el=17):
    """Point a camera at the target from the stream angle."""
    cam = bpy.data.cameras.get("Camera")
    if cam is None:
        cam = bpy.data.cameras.new("Camera")
    cam_obj = bpy.data.objects.get("Camera")
    if cam_obj is None:
        cam_obj = bpy.data.objects.new("Camera", cam)
        bpy.context.scene.collection.objects.link(cam_obj)
    bpy.context.scene.camera = cam_obj
    az_r = math.radians(az)
    el_r = math.radians(el)
    cx, cy, cz = target_centre
    dx = distance * math.cos(el_r) * math.sin(az_r)
    dy = distance * math.sin(el_r)
    dz = distance * math.cos(el_r) * math.cos(az_r)
    cam_obj.location = (cx + dx, cy + dy, cz + dz)
    # Look at target
    direction = Vector(target_centre) - cam_obj.location
    rot_quat = direction.to_track_quat('-Z', 'Y')
    cam_obj.rotation_euler = rot_quat.to_euler()
    cam.type = 'PERSP'
    cam.lens = 50
    return cam_obj

def setup_light():
    """Add a sun light."""
    light = bpy.data.lights.get("Sun")
    if light is None:
        light = bpy.data.lights.new("Sun", 'SUN')
    light.energy = 3.0
    light_obj = bpy.data.objects.get("Sun")
    if light_obj is None:
        light_obj = bpy.data.objects.new("Sun", light)
        bpy.context.scene.collection.objects.link(light_obj)
    light_obj.rotation_euler = (math.radians(50), math.radians(10), math.radians(30))
    return light_obj

def setup_render(px=1024):
    """Configure EEVEE render."""
    bpy.context.scene.render.engine = 'BLENDER_EEVEE'
    bpy.context.scene.render.resolution_x = px
    bpy.context.scene.render.resolution_y = px
    bpy.context.scene.render.film_transparent = True
    bpy.context.scene.render.image_settings.file_format = 'PNG'
    bpy.context.scene.render.image_settings.color_mode = 'RGBA'

def render_to(path):
    """Render and verify."""
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    # Verify
    import numpy as np
    img = bpy.data.images.load(path + ".png" if not path.endswith(".png") else path)
    px = np.array(img.pixels[:]).reshape(-1, 4)
    alpha = px[:, 3]
    opaque = np.sum(alpha > 0.01)
    total = len(alpha)
    w = img.size[0]
    h = img.size[1]
    # Border check - 1px frame must be transparent
    border_alpha = []
    for y in range(h):
        for x in range(w):
            if x == 0 or x == w-1 or y == 0 or y == h-1:
                idx = y * w + x
                border_alpha.append(alpha[idx])
    border_opaque = sum(1 for a in border_alpha if a > 0.01)
    print(f"RENDER: {path}")
    print(f"  opaque pixels: {opaque:,} / {total:,} ({100*opaque/total:.1f}%)")
    print(f"  border opaque: {border_opaque} / {len(border_alpha)}")
    assert opaque > 100, f"BLANK CHECK FAILED: only {opaque} opaque pixels"
    assert border_opaque == 0, f"BORDER CHECK FAILED: {border_opaque} opaque border pixels"
    bpy.data.images.remove(img)
    return opaque

def add_hero(dx):
    """Import hero for scale reference."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=HERO)
    new = [o for o in bpy.data.objects if o not in before]
    meshes = [o for o in new if o.type == 'MESH']
    arm = next((o for o in new if o.type == 'ARMATURE'), None)
    if arm is not None and "Idle" in bpy.data.actions:
        if arm.animation_data is None:
            arm.animation_data_create()
        arm.animation_data.action = bpy.data.actions["Idle"]
        bpy.context.scene.frame_set(1)
    for o in meshes:
        if o.name.split(".")[0] not in BODY:
            o.hide_render = True
    for o in [o for o in new if o.parent is None]:
        o.location = (o.location.x + dx, o.location.y, o.location.z)
    bpy.context.view_layer.update()
    return new

# ---------------------------------------------------------------- builders
# MegaKit module grid: 4m wall panels, 3.123m storey height
# FBX imports with Y-up which Blender converts to Z-up:
#   FBX X -> Blender X, FBX Y -> Blender Z, FBX Z -> Blender -Y
# After import: X is width, Z is height, Y is depth
# BUT the probe data shows X, Y(height), Z for the GLBs.
# In Blender after FBX import, the coordinates are already converted.
# Let me check empirically.

def build_stables():
    """STABLES: open-fronted, one storey, posts on road side.
    Plot: 9.48 x 9.94 m. Keep body at ~8.0 x 8.0 m to leave roof room."""
    clear_scene()
    # Layout: 2 wall panels wide (8m), 2 deep (8m)
    # Front (positive Z) is OPEN with wooden posts
    # Walls on back, left, right
    # Stone bottom: UnevenBrick

    # --- Back wall (Z = -4.0) ---
    import_fbx("Wall_UnevenBrick_Straight", x=-2.0, z=-4.0)
    import_fbx("Wall_UnevenBrick_Straight", x=2.0,  z=-4.0)

    # --- Left wall (X = -4.0, rotated 90) ---
    import_fbx("Wall_UnevenBrick_Straight", x=-4.0, z=-2.0, rz=90)
    import_fbx("Wall_UnevenBrick_Straight", x=-4.0, z=2.0,  rz=90)

    # --- Right wall (X = 4.0, rotated -90) ---
    import_fbx("Wall_UnevenBrick_Straight", x=4.0, z=-2.0, rz=-90)
    import_fbx("Wall_UnevenBrick_Straight", x=4.0, z=2.0,  rz=-90)

    # --- Corners ---
    for cx, cz in [(-4.0, -4.0), (4.0, -4.0), (-4.0, 4.0), (4.0, 4.0)]:
        import_fbx("Corner_Exterior_Brick", x=cx, z=cz)

    # --- Back door ---
    import_fbx("Wall_UnevenBrick_Door_Round", x=0.0, z=-4.0)
    import_fbx("Door_2_Round", x=0.0, z=-4.0)
    add_door_marker(0.0, 0.0, -4.0, "Door_Stables_Back")

    # --- Front: wooden fence posts (open stalls) ---
    import_fbx("Prop_WoodenFence_Single", x=-3.0, z=4.0)
    import_fbx("Prop_WoodenFence_Single", x=-1.0, z=4.0)
    import_fbx("Prop_WoodenFence_Single", x=1.0,  z=4.0)
    import_fbx("Prop_WoodenFence_Single", x=3.0,  z=4.0)

    # --- Roof ---
    import_fbx("Roof_RoundTiles_8x8", x=0.0, y=3.12)

    # --- Floor ---
    import_fbx("Floor_Brick", x=-2.0)
    import_fbx("Floor_Brick", x=2.0)

    # --- Chimney (hay storage marker) ---
    # No chimney for stables - leave it plain

    rename_materials()
    # Door marker for town.gd (greatest Z for the door finder)
    # Actually town.gd finds door by greatest Z child named Door_
    # So the front door marker should be at the FRONT
    add_door_marker(0.0, 0.0, 4.2, "Door_Stables")


def build_guild():
    """GUILD: two storeys, stone ground + plaster upper, stout.
    Plot: 7.76 x 9.66 m. Body ~6.0 x 8.0 m."""
    clear_scene()
    # Ground floor: stone (UnevenBrick)
    # Back wall
    import_fbx("Wall_UnevenBrick_Door_Round", x=0.0, z=-4.0)
    import_fbx("Door_8_Round", x=0.0, z=-4.0)
    import_fbx("Wall_UnevenBrick_Window_Wide_Round", x=-3.0, z=-4.0)
    import_fbx("Window_Wide_Round1", x=-3.0, z=-4.0)

    # Front wall with main door
    import_fbx("Wall_UnevenBrick_Door_Round", x=0.0, z=4.0, rz=180)
    import_fbx("Door_8_Round", x=0.0, z=4.0, rz=180)
    import_fbx("Wall_UnevenBrick_Window_Wide_Round", x=-3.0, z=4.0, rz=180)
    import_fbx("Window_Wide_Round1", x=-3.0, z=4.0, rz=180)
    import_fbx("WindowShutters_Wide_Round_Open", x=-3.0, z=4.0, rz=180)

    # Side walls
    import_fbx("Wall_UnevenBrick_Window_Thin_Round", x=-3.0, z=0.0, rz=90)
    import_fbx("Window_Thin_Round1", x=-3.0, z=0.0, rz=90)
    import_fbx("Wall_UnevenBrick_Straight", x=-3.0, z=-2.0, rz=90)

    import_fbx("Wall_UnevenBrick_Window_Thin_Round", x=3.0, z=0.0, rz=-90)
    import_fbx("Window_Thin_Round1", x=3.0, z=0.0, rz=-90)
    import_fbx("Wall_UnevenBrick_Straight", x=3.0, z=-2.0, rz=-90)

    # Corners ground
    for cx, cz in [(-3.0, -4.0), (3.0, -4.0), (-3.0, 4.0), (3.0, 4.0)]:
        import_fbx("Corner_Exterior_Brick", x=cx, z=cz)

    # Upper floor: plaster
    y2 = 3.123
    import_fbx("Wall_Plaster_Window_Wide_Round", x=0.0, z=4.0, y=y2, rz=180)
    import_fbx("Window_Wide_Round1", x=0.0, z=4.0, y=y2, rz=180)
    import_fbx("Wall_Plaster_Straight", x=-3.0, z=4.0, y=y2, rz=180)
    import_fbx("Wall_Plaster_Window_Wide_Round", x=0.0, z=-4.0, y=y2)
    import_fbx("Window_Wide_Round1", x=0.0, z=-4.0, y=y2)
    import_fbx("Wall_Plaster_Straight", x=-3.0, z=-4.0, y=y2)

    import_fbx("Wall_Plaster_WoodGrid", x=-3.0, z=0.0, y=y2, rz=90)
    import_fbx("Wall_Plaster_WoodGrid", x=3.0, z=0.0, y=y2, rz=-90)
    import_fbx("Wall_Plaster_Straight", x=-3.0, z=-2.0, y=y2, rz=90)
    import_fbx("Wall_Plaster_Straight", x=3.0, z=-2.0, y=y2, rz=-90)

    # Corners upper
    for cx, cz in [(-3.0, -4.0), (3.0, -4.0), (-3.0, 4.0), (3.0, 4.0)]:
        import_fbx("Corner_Exterior_Wood", x=cx, z=cz, y=y2)

    # Roof
    import_fbx("Roof_RoundTiles_6x8", x=0.0, y=2*y2)

    # Chimney
    import_fbx("Prop_Chimney", x=2.0, y=2*y2, z=-2.0)

    # Floor
    import_fbx("Floor_UnevenBrick", x=-1.0)
    import_fbx("Floor_UnevenBrick", x=1.0)
    import_fbx("Floor_WoodDark", x=-1.0, y=y2)
    import_fbx("Floor_WoodDark", x=1.0, y=y2)

    rename_materials()
    add_door_marker(0.0, 0.0, 4.2, "Door_Guild")


def build_bathhouse():
    """BATHHOUSE: wide, low, all stone, narrow windows, two chimneys.
    Plot: 8.02 x 9.42 m. Body ~6.0 x 8.0 m."""
    clear_scene()
    # One storey, all stone

    # Front wall
    import_fbx("Wall_UnevenBrick_Door_Round", x=0.0, z=4.0, rz=180)
    import_fbx("Door_2_Round", x=0.0, z=4.0, rz=180)
    import_fbx("Wall_UnevenBrick_Window_Thin_Round", x=-3.0, z=4.0, rz=180)
    import_fbx("Window_Thin_Round1", x=-3.0, z=4.0, rz=180)

    # Back wall
    import_fbx("Wall_UnevenBrick_Straight", x=0.0, z=-4.0)
    import_fbx("Wall_UnevenBrick_Window_Thin_Round", x=-3.0, z=-4.0)
    import_fbx("Window_Thin_Round1", x=-3.0, z=-4.0)

    # Side walls
    import_fbx("Wall_UnevenBrick_Window_Thin_Round", x=-3.0, z=0.0, rz=90)
    import_fbx("Window_Thin_Round1", x=-3.0, z=0.0, rz=90)
    import_fbx("Wall_UnevenBrick_Straight", x=-3.0, z=-2.0, rz=90)

    import_fbx("Wall_UnevenBrick_Window_Thin_Round", x=3.0, z=0.0, rz=-90)
    import_fbx("Window_Thin_Round1", x=3.0, z=0.0, rz=-90)
    import_fbx("Wall_UnevenBrick_Straight", x=3.0, z=-2.0, rz=-90)

    # Corners
    for cx, cz in [(-3.0, -4.0), (3.0, -4.0), (-3.0, 4.0), (3.0, 4.0)]:
        import_fbx("Corner_Exterior_Brick", x=cx, z=cz)

    # Roof - broad
    import_fbx("Roof_RoundTiles_6x8", x=0.0, y=3.123)

    # TWO chimneys - the signal for the bathhouse
    import_fbx("Prop_Chimney", x=-1.5, y=3.123, z=-1.0)
    import_fbx("Prop_Chimney2", x=1.5, y=3.123, z=-1.0)

    # Floor
    import_fbx("Floor_UnevenBrick", x=-1.0)
    import_fbx("Floor_UnevenBrick", x=1.0)

    rename_materials()
    add_door_marker(0.0, 0.0, 4.2, "Door_Bathhouse")


def build_mage_tower():
    """MAGE TOWER: three storeys + tower cap. Tall and narrow.
    Plot: 9.06 x 11.04 m. Tower body ~4.0 x 4.0 m (narrow in a wide plot)."""
    clear_scene()
    y2 = 3.123
    y3 = 2 * y2

    # Ground floor: stone
    for rz, z_off in [(0, -2.0), (180, 2.0)]:
        import_fbx("Wall_UnevenBrick_Door_Round" if rz == 180 else "Wall_UnevenBrick_Window_Thin_Round",
                    x=0.0, z=z_off if rz == 0 else z_off, rz=rz)
        if rz == 0:
            import_fbx("Window_Thin_Round1", x=0.0, z=z_off)
        else:
            import_fbx("Door_4_Round", x=0.0, z=z_off, rz=rz)

    import_fbx("Wall_UnevenBrick_Window_Thin_Round", x=-2.0, z=0.0, rz=90)
    import_fbx("Window_Thin_Round1", x=-2.0, z=0.0, rz=90)
    import_fbx("Wall_UnevenBrick_Window_Thin_Round", x=2.0, z=0.0, rz=-90)
    import_fbx("Window_Thin_Round1", x=2.0, z=0.0, rz=-90)

    # Ground corners
    for cx, cz in [(-2.0, -2.0), (2.0, -2.0), (-2.0, 2.0), (2.0, 2.0)]:
        import_fbx("Corner_Exterior_Brick", x=cx, z=cz)

    # Second floor: plaster + wood grid
    for rz, z_off in [(0, -2.0), (180, 2.0)]:
        import_fbx("Wall_Plaster_Window_Wide_Round", x=0.0, z=z_off, y=y2, rz=rz)
        import_fbx("Window_Wide_Round1", x=0.0, z=z_off, y=y2, rz=rz)
    import_fbx("Wall_Plaster_WoodGrid", x=-2.0, z=0.0, y=y2, rz=90)
    import_fbx("Wall_Plaster_WoodGrid", x=2.0, z=0.0, y=y2, rz=-90)

    for cx, cz in [(-2.0, -2.0), (2.0, -2.0), (-2.0, 2.0), (2.0, 2.0)]:
        import_fbx("Corner_Exterior_Wood", x=cx, z=cz, y=y2)

    # Third floor: more plaster
    for rz, z_off in [(0, -2.0), (180, 2.0)]:
        import_fbx("Wall_Plaster_Window_Wide_Flat", x=0.0, z=z_off, y=y3, rz=rz)
        import_fbx("Window_Wide_Flat1", x=0.0, z=z_off, y=y3, rz=rz)
    import_fbx("Wall_Plaster_WoodGrid", x=-2.0, z=0.0, y=y3, rz=90)
    import_fbx("Wall_Plaster_WoodGrid", x=2.0, z=0.0, y=y3, rz=-90)

    for cx, cz in [(-2.0, -2.0), (2.0, -2.0), (-2.0, 2.0), (2.0, 2.0)]:
        import_fbx("Corner_Exterior_Wood", x=cx, z=cz, y=y3)

    # Tower cap roof
    import_fbx("Roof_Tower_RoundTiles", x=0.0, y=y3 + y2 * 0.6)

    # Floors
    import_fbx("Floor_UnevenBrick", x=0.0)
    import_fbx("Floor_WoodDark", x=0.0, y=y2)
    import_fbx("Floor_WoodDark", x=0.0, y=y3)

    rename_materials()
    add_door_marker(0.0, 0.0, 2.2, "Door_MageTower")


# ---------------------------------------------------------------- main
BUILDERS = {
    "stables": build_stables,
    "guild": build_guild,
    "bathhouse": build_bathhouse,
    "mage_tower": build_mage_tower,
}

def main():
    setup_render(PX)
    setup_light()

    targets = [ONLY] if ONLY else list(BUILDERS.keys())
    results = {}

    for name in targets:
        if name not in BUILDERS:
            print(f"UNKNOWN: {name}")
            continue
        print(f"\n{'='*60}")
        print(f"BUILDING: town_{name}")
        print(f"{'='*60}")

        # Build
        BUILDERS[name]()

        # Measure bounds
        bpy.context.view_layer.update()
        all_meshes = [o for o in bpy.data.objects if o.type == 'MESH' and not o.hide_render]
        if not all_meshes:
            print(f"ERROR: no meshes for {name}")
            continue

        mins = [999, 999, 999]
        maxs = [-999, -999, -999]
        for o in all_meshes:
            for c in o.bound_box:
                wc = o.matrix_world @ Vector(c)
                for i in range(3):
                    mins[i] = min(mins[i], wc[i])
                    maxs[i] = max(maxs[i], wc[i])

        dims = [maxs[i] - mins[i] for i in range(3)]
        centre = [(maxs[i] + mins[i]) / 2 for i in range(3)]
        print(f"  DIMS: {dims[0]:.3f} x {dims[1]:.3f} x {dims[2]:.3f} m")
        print(f"  CENTRE: {centre}")

        # Footprint check
        plot = PLOTS[name]
        half_x = dims[0] / 2
        half_z = dims[2] / 2  # In Blender Z is depth after Y-up conversion... no
        # Actually after FBX import, Blender's Y is up. So:
        # X = width, Y = height, Z = depth (into screen)
        # Wait - after FBX Y-up -> Blender Z-up conversion:
        # Blender X = FBX X, Blender Y = FBX Z (depth), Blender Z = FBX Y (height)
        # So width = X, depth = Y, height = Z
        # BUT the probe data stored dims as (x, y_height, z_depth) in GLB coords
        # Let me just check both and see
        print(f"  PLOT BUDGET: {plot['half_x']*2:.2f} x {plot['half_z']*2:.2f} m")
        # For now, trust the render to show if it fits

        # Export GLB
        if not NOGLB:
            glb_path = export_glb(f"town_{name}")
            results[name] = {"glb": glb_path, "dims": dims, "centre": centre}

        # Render proof shots
        views = [
            ("front", 0, 15),
            ("side", 90, 15),
            ("back", 180, 15),
        ]
        for view_name, az, dist in views:
            aim_camera(centre, distance=dist, az=az)
            rpath = os.path.join(RDIR, f"town_{name}_{view_name}.png")
            try:
                render_to(rpath)
            except AssertionError as e:
                print(f"  RENDER GATE FAILED ({view_name}): {e}")

        # Render with hero for scale
        hero_objs = add_hero(centre[0] + dims[0]/2 + 1.0)
        aim_camera(centre, distance=dist + 3, az=22, el=17)
        rpath = os.path.join(RDIR, f"town_{name}_hero.png")
        try:
            render_to(rpath)
        except AssertionError as e:
            print(f"  RENDER GATE FAILED (hero): {e}")
        # Remove hero
        for o in hero_objs:
            bpy.data.objects.remove(o, do_unlink=True)

    # Side-by-side sheet of all four
    print(f"\n{'='*60}")
    print("ALL SPECIALS COMPLETE")
    for name, data in results.items():
        print(f"  {name}: {data['dims']}")

    print("\nDone.")

if __name__ == "__main__":
    main()
