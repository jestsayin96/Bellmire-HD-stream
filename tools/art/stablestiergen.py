"""stablestiergen - STABLES TIER LADDER: t1, t2, t3.

  blender -b -noaudio -P tools/art/stablestiergen.py -- --repo <repo> [--px 1024]
                                                        [--only stables_t1]

30 Nov 2026, ~00:50 CST. Art lane.

WHAT I CHECKED FOR FIRST
------------------------
1. garrison_works.stable_yard tiers from lore_lines.json:
   t1 "The Tie Rail" - a rail and a water trough. Horses stand in the open.
   t2 "The Stable" - four stalls under a roof, hay in the loft.
   t3 "The Stable Yard" - cobbled yard, a dozen stalls, a farrier on the corner.
2. FOOTPRINT from bellmire.json: stables plot 9.48 x 9.94 m.
3. MATERIAL NAMES: town.gd _dress() replaces by name. Must use KIT_MAT_NAMES.
4. DOOR MARKER: town.gd finds door by child named Door_*, takes greatest z.
5. ROOF TINT: MI_RoundTiles carries the district livery.
6. WEAR IS A VARIABLE (art rule 2):
   t1 = OPEN. Posts, rail, trough. No walls. Maybe a lean-to shelter. POOR.
   t2 = ROOFED. Walls on three sides, wooden fence front, tiled roof. SOUND.
   t3 = PROSPEROUS. Stone walls, cobbled yard, iron fittings, broader. PROUD.

PIVOT CONTRACT: all three tiers share ONE pivot: footprint centre X/Y, ground z=0.
"""
import bpy, bmesh, sys, os, json, math
from mathutils import Vector, Matrix
import numpy as np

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

OUTDIR = os.path.join(REPO, "assets", "buildings")
RDIR   = os.path.join(REPO, "renders", "art", "town", "stables_tiers")
os.makedirs(RDIR, exist_ok=True)

MEGAKIT = os.path.join(r"C:\hd adventure\_packs\Medieval_Village_MegaKit",
                       r"Medieval Village MegaKit[Standard]\FBX")

HERO = os.path.join(REPO, "addons", "kaykit_character_pack_adventures",
                    "Characters", "gltf", "Knight.glb")
BODY = {"Knight_Body", "Knight_Head", "Knight_Helmet", "Knight_ArmLeft",
        "Knight_ArmRight", "Knight_LegLeft", "Knight_LegRight", "Knight_Cape"}

KIT_MATS = {"MI_Brick","MI_UnevenBrick","MI_Plaster","MI_RockTrim","MI_RoundTiles",
            "MI_WoodTrim","MI_WoodTrim_Wear","MI_WindowGlass","MI_MetalOrnaments",
            "MI_Vine","MI_Cobble","MI_Grass","MI_Dirt"}

PLOT = {"half_x": 4.74, "half_z": 4.97}  # stables plot

# ---------------------------------------------------------------- helpers

def clear_scene():
    for c in bpy.data.collections:
        for o in list(c.objects):
            bpy.data.objects.remove(o, do_unlink=True)
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for m in list(bpy.data.meshes):
        if m.users == 0: bpy.data.meshes.remove(m)
    for m in list(bpy.data.materials):
        if m.users == 0: bpy.data.materials.remove(m)
    for i in list(bpy.data.images):
        if i.users == 0: bpy.data.images.remove(i)

def import_fbx(name, x=0, y=0, z=0, rz=0, sx=1, sy=1, sz=1):
    path = os.path.join(MEGAKIT, name + ".fbx")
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
            if sx != 1 or sy != 1 or sz != 1:
                o.scale = (o.scale.x*sx, o.scale.y*sy, o.scale.z*sz)
    bpy.context.view_layer.update()
    return new

def rename_materials():
    for mat in bpy.data.materials:
        base = mat.name.split(".")[0]
        if base in KIT_MATS:
            mat.name = base

def add_door_marker(x, y, z, name="Door_Stables"):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=0.1)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = (x, y, z)
    obj.hide_render = True
    return obj

def aim_camera(target_centre, distance=15.0, az=22, el=17):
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
    direction = Vector(target_centre) - cam_obj.location
    rot_quat = direction.to_track_quat('-Z', 'Y')
    cam_obj.rotation_euler = rot_quat.to_euler()
    cam.type = 'PERSP'
    cam.lens = 50
    return cam_obj

def setup_light():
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
    bpy.context.scene.render.engine = 'BLENDER_EEVEE'
    bpy.context.scene.render.resolution_x = px
    bpy.context.scene.render.resolution_y = px
    bpy.context.scene.render.film_transparent = True
    bpy.context.scene.render.image_settings.file_format = 'PNG'
    bpy.context.scene.render.image_settings.color_mode = 'RGBA'

def render_to(path):
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    img = bpy.data.images.load(path if path.endswith(".png") else path + ".png")
    px_data = np.array(img.pixels[:]).reshape(-1, 4)
    alpha = px_data[:, 3]
    opaque = int(np.sum(alpha > 0.01))
    total = len(alpha)
    w = img.size[0]
    h = img.size[1]
    border_opaque = 0
    for yy in range(h):
        for xx in range(w):
            if xx == 0 or xx == w-1 or yy == 0 or yy == h-1:
                idx = yy * w + xx
                if alpha[idx] > 0.01:
                    border_opaque += 1
    print(f"RENDER: {path}")
    print(f"  opaque pixels: {opaque:,} / {total:,} ({100*opaque/total:.1f}%)")
    print(f"  border opaque: {border_opaque}")
    assert opaque > 100, f"BLANK CHECK FAILED: only {opaque} opaque pixels"
    assert border_opaque == 0, f"BORDER CHECK FAILED: {border_opaque} opaque border pixels"
    bpy.data.images.remove(img)
    return opaque

def add_hero(dx):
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

def make_ground_plane(mat_name, size_x=8.0, size_z=8.0, y_off=-0.01):
    """Add a ground plane with a kit material for context."""
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=1.0)
    mesh = bpy.data.meshes.new("GroundPlane")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new("GroundPlane", mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.scale = (size_x, size_z, 1.0)
    obj.location = (0, y_off, 0)
    obj.rotation_euler = (math.radians(90), 0, 0)
    mat = bpy.data.materials.get(mat_name)
    if mat is None:
        mat = bpy.data.materials.new(mat_name)
        mat.use_nodes = True
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        if bsdf:
            if mat_name == "MI_Dirt":
                bsdf.inputs["Base Color"].default_value = (0.35, 0.25, 0.15, 1.0)
            elif mat_name == "MI_Cobble":
                bsdf.inputs["Base Color"].default_value = (0.45, 0.42, 0.38, 1.0)
            elif mat_name == "MI_Grass":
                bsdf.inputs["Base Color"].default_value = (0.2, 0.35, 0.12, 1.0)
    obj.data.materials.append(mat)
    return obj

def make_post(x, y, z, height=3.0, radius=0.08, mat_name="MI_WoodTrim"):
    """Procedural wooden post."""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=radius, radius2=radius, depth=height)
    mesh = bpy.data.meshes.new(f"Post_{x:.0f}_{z:.0f}")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(f"Post_{x:.0f}_{z:.0f}", mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = (x, y + height/2, z)
    mat = bpy.data.materials.get(mat_name)
    if mat is None:
        mat = bpy.data.materials.new(mat_name)
        mat.use_nodes = True
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        if bsdf:
            bsdf.inputs["Base Color"].default_value = (0.3, 0.2, 0.1, 1.0)
    obj.data.materials.append(mat)
    return obj

def make_rail(x1, z1, x2, z2, y=0.9, mat_name="MI_WoodTrim"):
    """Procedural wooden rail between two points."""
    dx = x2 - x1
    dz = z2 - z1
    length = math.sqrt(dx*dx + dz*dz)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    mesh = bpy.data.meshes.new(f"Rail")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(f"Rail", mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.scale = (length, 0.06, 0.06)
    obj.location = ((x1+x2)/2, y, (z1+z2)/2)
    angle = math.atan2(dz, dx)
    obj.rotation_euler = (0, -angle, 0)
    mat = bpy.data.materials.get(mat_name)
    if mat is None:
        mat = bpy.data.materials.new(mat_name)
        mat.use_nodes = True
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        if bsdf:
            bsdf.inputs["Base Color"].default_value = (0.3, 0.2, 0.1, 1.0)
    obj.data.materials.append(mat)
    return obj

def make_trough(x, y, z, mat_name="MI_WoodTrim"):
    """Procedural water trough - a box with hollowed top."""
    bm = bmesh.new()
    # Outer box
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x *= 1.2
        v.co.y *= 0.4
        v.co.z *= 0.5
    mesh = bpy.data.meshes.new("Trough")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new("Trough", mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = (x, y + 0.3, z)
    mat = bpy.data.materials.get(mat_name)
    if mat is None:
        mat = bpy.data.materials.new(mat_name)
        mat.use_nodes = True
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        if bsdf:
            bsdf.inputs["Base Color"].default_value = (0.3, 0.2, 0.1, 1.0)
    obj.data.materials.append(mat)
    return obj

# ---------------------------------------------------------------- builders

def stables_t1():
    """T1 - THE TIE RAIL. A rail, posts and a water trough. OPEN.
    'Horses stand in the open and the rain does not ask permission.'
    4 posts, 2 rails (one high, one low), a trough. Dirt ground.
    Small lean-to shelter on ONE side (back posts + a sloped roof piece)."""
    clear_scene()

    # Ground: dirt
    make_ground_plane("MI_Dirt", size_x=4.5, size_z=4.5)

    # 4 front posts for the tie rail (the main feature)
    for xp in [-3.0, -1.0, 1.0, 3.0]:
        make_post(xp, 0, 3.5, height=2.0)

    # High rail (tie rail proper)
    make_rail(-3.0, 3.5, 3.0, 3.5, y=1.0)

    # Low rail
    make_rail(-3.0, 3.5, 3.0, 3.5, y=0.5)

    # Water trough near the rail
    make_trough(2.0, 0, 2.5)

    # Back shelter: 4 taller posts + a lean-to roof
    for xp in [-3.0, 3.0]:
        make_post(xp, 0, -3.5, height=3.5)
        make_post(xp, 0, -1.0, height=2.5)

    # Lean-to roof: use a Roof_Wooden_2x1 piece from kit if available, else procedural
    # Try a wooden roof lean-to
    import_fbx("Roof_Wooden_2x1", x=0.0, y=2.5, z=-2.25)

    # Back fence (simple)
    import_fbx("Prop_WoodenFence_Single", x=-2.0, z=-3.5)
    import_fbx("Prop_WoodenFence_Single", x=0.0, z=-3.5)
    import_fbx("Prop_WoodenFence_Single", x=2.0, z=-3.5)

    # Side fences
    import_fbx("Prop_WoodenFence_Single", x=-3.5, z=0.0, rz=90)
    import_fbx("Prop_WoodenFence_Single", x=3.5, z=0.0, rz=90)

    rename_materials()
    add_door_marker(0.0, 0.0, 4.0, "Door_Stables_T1")


def stables_t2():
    """T2 - THE STABLE. Four stalls under a roof, hay in the loft.
    'The captain's horse has the end stall.'
    This is roughly the EXISTING stables mesh: walls on 3 sides, open front,
    tiled roof. Sound construction."""
    clear_scene()

    # This is basically the existing build_stables from specialgen.py
    # Walls on back, left, right. Open front with fence.

    # Back wall
    import_fbx("Wall_UnevenBrick_Straight", x=-2.0, z=-4.0)
    import_fbx("Wall_UnevenBrick_Straight", x=2.0, z=-4.0)

    # Left wall
    import_fbx("Wall_UnevenBrick_Straight", x=-4.0, z=-2.0, rz=90)
    import_fbx("Wall_UnevenBrick_Straight", x=-4.0, z=2.0, rz=90)

    # Right wall
    import_fbx("Wall_UnevenBrick_Straight", x=4.0, z=-2.0, rz=-90)
    import_fbx("Wall_UnevenBrick_Straight", x=4.0, z=2.0, rz=-90)

    # Corners
    for cx, cz in [(-4.0, -4.0), (4.0, -4.0), (-4.0, 4.0), (4.0, 4.0)]:
        import_fbx("Corner_Exterior_Brick", x=cx, z=cz)

    # Back door
    import_fbx("Wall_UnevenBrick_Door_Round", x=0.0, z=-4.0)
    import_fbx("Door_2_Round", x=0.0, z=-4.0)

    # Front: wooden fence (open stalls)
    import_fbx("Prop_WoodenFence_Single", x=-3.0, z=4.0)
    import_fbx("Prop_WoodenFence_Single", x=-1.0, z=4.0)
    import_fbx("Prop_WoodenFence_Single", x=1.0, z=4.0)
    import_fbx("Prop_WoodenFence_Single", x=3.0, z=4.0)

    # Roof - tiled
    import_fbx("Roof_RoundTiles_8x8", x=0.0, y=3.12)

    # Floor
    import_fbx("Floor_Brick", x=-2.0)
    import_fbx("Floor_Brick", x=2.0)

    rename_materials()
    add_door_marker(0.0, 0.0, 4.2, "Door_Stables_T2")


def stables_t3():
    """T3 - THE STABLE YARD. Cobbled yard, a dozen stalls, farrier on corner.
    'The garrison rides out on sound horses.'
    BIGGER footprint, stone walls, cobbled yard, iron fittings, a second wing."""
    clear_scene()

    # Main stable block: same as t2 but stone (UnevenBrick) walls
    # Back wall
    import_fbx("Wall_UnevenBrick_Straight", x=-2.0, z=-4.0)
    import_fbx("Wall_UnevenBrick_Straight", x=2.0, z=-4.0)
    import_fbx("Wall_UnevenBrick_Window_Thin_Round", x=-4.0, z=-4.0)
    import_fbx("Window_Thin_Round1", x=-4.0, z=-4.0)

    # Left wall (longer - main block)
    import_fbx("Wall_UnevenBrick_Straight", x=-4.5, z=-2.0, rz=90)
    import_fbx("Wall_UnevenBrick_Straight", x=-4.5, z=2.0, rz=90)

    # Right wall
    import_fbx("Wall_UnevenBrick_Straight", x=4.5, z=-2.0, rz=-90)
    import_fbx("Wall_UnevenBrick_Straight", x=4.5, z=2.0, rz=-90)

    # Corners - stone
    for cx, cz in [(-4.5, -4.0), (4.5, -4.0), (-4.5, 4.0), (4.5, 4.0)]:
        import_fbx("Corner_Exterior_Brick", x=cx, z=cz)

    # Front: iron fences instead of wooden
    import_fbx("Prop_MetalFence_Simple", x=-3.0, z=4.0)
    import_fbx("Prop_MetalFence_Simple", x=-1.0, z=4.0)
    import_fbx("Prop_MetalFence_Simple", x=1.0, z=4.0)
    import_fbx("Prop_MetalFence_Simple", x=3.0, z=4.0)

    # Roof - tiled, broader
    import_fbx("Roof_RoundTiles_8x8", x=0.0, y=3.12)

    # Floor - cobble (using Floor_UnevenBrick as cobble substitute)
    import_fbx("Floor_UnevenBrick", x=-2.0)
    import_fbx("Floor_UnevenBrick", x=2.0)

    # Cobbled yard in front
    import_fbx("Floor_UnevenBrick", x=-2.0, z=4.0)
    import_fbx("Floor_UnevenBrick", x=2.0, z=4.0)

    # Wagon (farrier's area)
    import_fbx("Prop_Wagon", x=-3.5, z=3.0)

    # Crate (tack storage)
    import_fbx("Prop_Crate", x=3.5, z=3.0)

    # Exterior border (stone edging around yard)
    import_fbx("Prop_ExteriorBorder_Straight1", x=-2.0, z=5.0)
    import_fbx("Prop_ExteriorBorder_Straight1", x=2.0, z=5.0)

    rename_materials()
    add_door_marker(0.0, 0.0, 4.5, "Door_Stables_T3")


# ---------------------------------------------------------------- export & render

def export_glb(name, outdir=OUTDIR):
    # Hide ground plane and door markers for export
    for o in bpy.data.objects:
        if "GroundPlane" in o.name:
            o.hide_render = True
            o.hide_set(True)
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

def measure_bounds():
    all_meshes = [o for o in bpy.data.objects if o.type == 'MESH' and not o.hide_render]
    if not all_meshes:
        return None, None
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
    return dims, centre


BUILDERS = {
    "stables_t1": stables_t1,
    "stables_t2": stables_t2,
    "stables_t3": stables_t3,
}
ORDER = ("stables_t1", "stables_t2", "stables_t3")

def main():
    setup_render(PX)
    setup_light()

    targets = [ONLY] if ONLY else list(ORDER)
    all_results = {}

    for key in targets:
        if key not in BUILDERS:
            print(f"UNKNOWN: {key}")
            continue
        print(f"\n{'='*60}")
        print(f"BUILDING: town_{key}")
        print(f"{'='*60}")

        BUILDERS[key]()
        bpy.context.view_layer.update()

        dims, centre = measure_bounds()
        if dims is None:
            print(f"ERROR: no meshes for {key}")
            continue

        print(f"  DIMS: {dims[0]:.3f} x {dims[1]:.3f} x {dims[2]:.3f} m")
        print(f"  CENTRE: {centre}")
        print(f"  PLOT BUDGET: {PLOT['half_x']*2:.2f} x {PLOT['half_z']*2:.2f} m")

        # Export GLB
        glb_path = export_glb(f"town_{key}")
        all_results[key] = {"glb": glb_path, "dims": dims, "centre": centre}

        # Render proof shots
        for view_name, az in [("front", 0), ("side", 90), ("back", 180)]:
            aim_camera(centre, distance=28.0, az=az, el=17)
            rpath = os.path.join(RDIR, f"town_{key}_{view_name}.png")
            try:
                render_to(rpath)
            except AssertionError as e:
                print(f"  RENDER GATE FAILED ({view_name}): {e}")

        # Hero scale shot
        hero_objs = add_hero(centre[0] + dims[0]/2 + 1.5)
        aim_camera(centre, distance=30.0, az=22, el=17)
        rpath = os.path.join(RDIR, f"town_{key}_hero.png")
        try:
            render_to(rpath)
        except AssertionError as e:
            print(f"  RENDER GATE FAILED (hero): {e}")
        for o in hero_objs:
            bpy.data.objects.remove(o, do_unlink=True)

    # Side-by-side: render all three in one frame
    if len(all_results) == 3:
        print(f"\n{'='*60}")
        print("SIDE-BY-SIDE TIER COMPARISON")
        print(f"{'='*60}")
        clear_scene()
        setup_light()

        spacing = 14.0
        centres = []
        for idx, key in enumerate(ORDER):
            BUILDERS[key]()
            # Move all objects to the right position
            offset_x = (idx - 1) * spacing
            for o in bpy.data.objects:
                if o.type == 'MESH' and "Camera" not in o.name and "Sun" not in o.name:
                    o.location.x += offset_x
            bpy.context.view_layer.update()
            dims_i, centre_i = measure_bounds()
            centres.append(centre_i)

        # Camera for side-by-side
        mid_centre = [0, centres[1][1] if centres[1] else 2.0, centres[1][2] if centres[1] else 0]
        aim_camera(mid_centre, distance=75.0, az=15, el=20)
        rpath = os.path.join(RDIR, "town_stables_tiers_side_by_side.png")
        try:
            render_to(rpath)
            print("SIDE-BY-SIDE RENDER: PASSED")
        except AssertionError as e:
            print(f"SIDE-BY-SIDE RENDER GATE FAILED: {e}")

    print("\n" + "="*60)
    print("STABLES TIER GENERATION COMPLETE")
    for key, data in all_results.items():
        print(f"  {key}: dims={[f'{d:.2f}' for d in data['dims']]}")
    print("Done.")


if __name__ == "__main__":
    main()
