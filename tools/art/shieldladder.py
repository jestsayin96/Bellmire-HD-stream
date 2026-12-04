"""shieldladder.py - Shield Tier Ladder: 5 tiers side by side on a knight.

  blender -b -noaudio -P tools/art/shieldladder.py -- --repo <repo> [--px 1024]

ART lane, 29 Nov 2026 23:xx CST. The work plan (TTN #9, ART row): "Continue tier
mesh work or pivot to hero gear visuals." Tier mesh work for all 17 building
families is done. Pivoting to hero gear visuals: the shield tier ladder.

WHAT I CHECKED FOR FIRST
------------------------
1. gearmodels.py SHIELDS dict: 5 tiers, 2 packs (DUN t1-3, ADV t4-5).
2. gear.gd offhand_scale: DUN shields 1.2, ADV shields default (1.0).
3. gear.gd hand_scale: 0.62 for KIT paths, varies for DUN.
4. The knight's left hand bone (handslot.l) is the shield parent.
5. All shield models are CC0 (KayKit Dungeon, KayKit Adventurers).

SHIELD TIER LADDER
------------------
  Tier 1: shield_common   (KayKit Dungeon, CC0) - battered wooden
  Tier 2: shield_uncommon (KayKit Dungeon, CC0) - reinforced
  Tier 3: shield_rare     (KayKit Dungeon, CC0) - bossed metal
  Tier 4: shield_round    (KayKit Adventurers, CC0) - round steel
  Tier 5: shield_spikes   (KayKit Adventurers, CC0) - spiked legendary
"""
import bpy, bmesh, sys, os, math, json, struct
import numpy as np
from mathutils import Vector, Matrix

# ---------------------------------------------------------------- args
def _args():
    return sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
def arg(n, d=None):
    a = _args(); return a[a.index(n)+1] if n in a else d

REPO = arg("--repo", r"C:\hd adventure\bellmire-art")
PX   = int(arg("--px", "1024"))

RDIR = os.path.join(REPO, "renders", "art", "gear", "shields")
os.makedirs(RDIR, exist_ok=True)

# Paths
DUN = os.path.join(REPO, "assets", "gear", "dungeon")
ADV = os.path.join(REPO, "addons", "kaykit_character_pack_adventures", "Assets", "gltf")
HERO_PATH = os.path.join(REPO, "addons", "kaykit_character_pack_adventures",
                         "Characters", "gltf", "Knight.glb")

BODY_PARTS = {"Knight_Body", "Knight_Head", "Knight_Helmet", "Knight_ArmLeft",
              "Knight_ArmRight", "Knight_LegLeft", "Knight_LegRight", "Knight_Cape"}

# Shield tier models
TIERS = [
    {"tier": 1, "name": "shield_common",   "path": os.path.join(DUN, "shield_common.glb"),   "scale": 1.2, "label": "T1 Common"},
    {"tier": 2, "name": "shield_uncommon", "path": os.path.join(DUN, "shield_uncommon.glb"), "scale": 1.2, "label": "T2 Uncommon"},
    {"tier": 3, "name": "shield_rare",     "path": os.path.join(DUN, "shield_rare.glb"),     "scale": 1.2, "label": "T3 Rare"},
    {"tier": 4, "name": "shield_round",    "path": os.path.join(ADV, "shield_round.gltf"),   "scale": 1.0, "label": "T4 Round"},
    {"tier": 5, "name": "shield_spikes",   "path": os.path.join(ADV, "shield_spikes.gltf"),  "scale": 1.0, "label": "T5 Spikes"},
]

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
    for a in list(bpy.data.actions):
        if a.users == 0: bpy.data.actions.remove(a)
    for arm in list(bpy.data.armatures):
        if arm.users == 0: bpy.data.armatures.remove(arm)

def load_knight(x_offset=0.0):
    """Import the knight hero and return (armature, mesh_objects, all_objects)."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=HERO_PATH)
    new_objs = [o for o in bpy.data.objects if o not in before]
    
    arm = next((o for o in new_objs if o.type == 'ARMATURE'), None)
    meshes = [o for o in new_objs if o.type == 'MESH']
    
    # Pose: idle frame 1
    if arm and "Idle" in bpy.data.actions:
        if arm.animation_data is None:
            arm.animation_data_create()
        arm.animation_data.action = bpy.data.actions["Idle"]
        bpy.context.scene.frame_set(1)
    
    # Hide non-body meshes
    for o in meshes:
        base = o.name.split(".")[0]
        if base not in BODY_PARTS:
            o.hide_render = True
    
    # Offset
    for o in [o for o in new_objs if o.parent is None]:
        o.location.x += x_offset
    
    bpy.context.view_layer.update()
    return arm, meshes, new_objs

def find_handslot_l(arm):
    """Find the left hand bone for shield parenting."""
    if arm is None:
        return None
    for bone_name in ["handslot.l", "HandSlot.L", "Hand.L", "hand.l"]:
        if bone_name in arm.pose.bones:
            return bone_name
    # Fallback: search
    for b in arm.pose.bones:
        if "hand" in b.name.lower() and ("l" in b.name.lower() or "left" in b.name.lower()):
            return b.name
    return None

def load_shield(path, arm, hand_bone_name, scale=1.0, x_offset=0.0):
    """Import shield and parent to the knight's left hand."""
    before = set(bpy.data.objects)
    
    if path.endswith('.glb') or path.endswith('.gltf'):
        bpy.ops.import_scene.gltf(filepath=path)
    elif path.endswith('.fbx'):
        bpy.ops.import_scene.fbx(filepath=path)
    
    new_objs = [o for o in bpy.data.objects if o not in before]
    shield_meshes = [o for o in new_objs if o.type == 'MESH']
    
    if not shield_meshes:
        print(f"WARNING: no meshes loaded from {path}")
        return new_objs
    
    # Join all shield meshes if multiple
    if len(shield_meshes) > 1:
        bpy.ops.object.select_all(action='DESELECT')
        for o in shield_meshes:
            o.select_set(True)
        bpy.context.view_layer.objects.active = shield_meshes[0]
        bpy.ops.object.join()
        shield_obj = bpy.context.active_object
    else:
        shield_obj = shield_meshes[0]
    
    # Apply scale
    shield_obj.scale *= scale
    bpy.ops.object.select_all(action='DESELECT')
    shield_obj.select_set(True)
    bpy.context.view_layer.objects.active = shield_obj
    bpy.ops.object.transform_apply(scale=True)
    
    # Parent to hand bone
    if arm and hand_bone_name:
        shield_obj.parent = arm
        shield_obj.parent_type = 'BONE'
        shield_obj.parent_bone = hand_bone_name
        # Reset location relative to bone
        shield_obj.location = Vector((0, 0, 0))
        shield_obj.rotation_euler = (0, 0, 0)
    
    # Offset
    if x_offset != 0:
        for o in new_objs:
            if o.parent is None or o.parent not in set(bpy.data.objects):
                o.location.x += x_offset
    
    bpy.context.view_layer.update()
    return new_objs

def setup_render(px=1024, h=None):
    bpy.context.scene.render.engine = 'BLENDER_EEVEE'
    bpy.context.scene.render.resolution_x = px
    bpy.context.scene.render.resolution_y = h or px
    bpy.context.scene.render.film_transparent = True
    bpy.context.scene.render.image_settings.file_format = 'PNG'
    bpy.context.scene.render.image_settings.color_mode = 'RGBA'

def setup_light():
    light = bpy.data.lights.get("Sun")
    if light is None:
        light = bpy.data.lights.new("Sun", 'SUN')
    light.energy = 3.0
    obj = bpy.data.objects.get("Sun")
    if obj is None:
        obj = bpy.data.objects.new("Sun", light)
        bpy.context.scene.collection.objects.link(obj)
    obj.rotation_euler = (math.radians(50), math.radians(10), math.radians(30))

def aim_camera(target, distance=6.0, az=22, el=15):
    cam = bpy.data.cameras.get("Camera")
    if cam is None:
        cam = bpy.data.cameras.new("Camera")
    obj = bpy.data.objects.get("Camera")
    if obj is None:
        obj = bpy.data.objects.new("Camera", cam)
        bpy.context.scene.collection.objects.link(obj)
    bpy.context.scene.camera = obj
    az_r, el_r = math.radians(az), math.radians(el)
    cx, cy, cz = target
    dx = distance * math.cos(el_r) * math.sin(az_r)
    dy = distance * math.cos(el_r) * math.cos(az_r)
    dz = distance * math.sin(el_r)
    obj.location = (cx + dx, cy + dy, cz + dz)
    direction = Vector(target) - obj.location
    rot_quat = direction.to_track_quat('-Z', 'Y')
    obj.rotation_euler = rot_quat.to_euler()
    cam.type = 'PERSP'
    cam.lens = 50
    return obj

def render_to(path):
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    # Verify
    final = path if path.endswith(".png") else path + ".png"
    img = bpy.data.images.load(final)
    px_arr = np.array(img.pixels[:]).reshape(-1, 4)
    alpha = px_arr[:, 3]
    opaque = int(np.sum(alpha > 0.01))
    w, h = img.size
    # Border check
    border_opaque = 0
    for y_idx in range(h):
        for x_idx in range(w):
            if x_idx == 0 or x_idx == w-1 or y_idx == 0 or y_idx == h-1:
                idx = y_idx * w + x_idx
                if alpha[idx] > 0.01:
                    border_opaque += 1
    bpy.data.images.remove(img)
    print(f"RENDER: {final}")
    print(f"  opaque: {opaque:,} / {w*h:,} ({100*opaque/(w*h):.1f}%)")
    print(f"  border opaque: {border_opaque}")
    assert opaque > 100, f"BLANK CHECK FAILED: only {opaque} opaque pixels in {final}"
    assert border_opaque == 0, f"BORDER CHECK FAILED: {border_opaque} opaque border pixels in {final}"
    return opaque

def measure_bounds(objects):
    """Get world-space bounding box of visible mesh objects."""
    mins = [999]*3
    maxs = [-999]*3
    for o in objects:
        if o.type != 'MESH' or o.hide_render:
            continue
        for c in o.bound_box:
            wc = o.matrix_world @ Vector(c)
            for i in range(3):
                mins[i] = min(mins[i], wc[i])
                maxs[i] = max(maxs[i], wc[i])
    centre = [(maxs[i] + mins[i]) / 2 for i in range(3)]
    dims = [maxs[i] - mins[i] for i in range(3)]
    return centre, dims

# ---------------------------------------------------------------- main

def main():
    setup_render(PX)
    setup_light()
    
    results = []
    
    # Phase 1: Individual shield renders per tier
    for t in TIERS:
        print(f"\n{'='*60}")
        print(f"SHIELD TIER {t['tier']}: {t['label']}")
        print(f"{'='*60}")
        
        if not os.path.exists(t["path"]):
            print(f"  ERROR: {t['path']} NOT FOUND")
            continue
        
        clear_scene()
        
        # Load knight
        arm, meshes, knight_objs = load_knight()
        hand_bone = find_handslot_l(arm)
        print(f"  hand bone: {hand_bone}")
        
        # Load shield
        shield_objs = load_shield(t["path"], arm, hand_bone, scale=t["scale"])
        
        bpy.context.view_layer.update()
        
        # Measure
        all_vis = [o for o in bpy.data.objects if o.type == 'MESH' and not o.hide_render]
        centre, dims = measure_bounds(all_vis)
        print(f"  bounds: {dims[0]:.2f} x {dims[1]:.2f} x {dims[2]:.2f}")
        print(f"  centre: ({centre[0]:.2f}, {centre[1]:.2f}, {centre[2]:.2f})")
        
        # Render front
        aim_camera(centre, distance=5.0, az=0, el=12)
        rpath = os.path.join(RDIR, f"shield_t{t['tier']}_front.png")
        try:
            opaque = render_to(rpath)
            print(f"  front: {opaque:,} opaque px ✓")
        except AssertionError as e:
            print(f"  front FAILED: {e}")
        
        # Render side (left side shows shield)
        aim_camera(centre, distance=5.0, az=-90, el=12)
        rpath = os.path.join(RDIR, f"shield_t{t['tier']}_side.png")
        try:
            opaque = render_to(rpath)
            print(f"  side: {opaque:,} opaque px ✓")
        except AssertionError as e:
            print(f"  side FAILED: {e}")
        
        # Render back
        aim_camera(centre, distance=5.0, az=180, el=12)
        rpath = os.path.join(RDIR, f"shield_t{t['tier']}_back.png")
        try:
            opaque = render_to(rpath)
            print(f"  back: {opaque:,} opaque px ✓")
        except AssertionError as e:
            print(f"  back FAILED: {e}")
        
        results.append({"tier": t["tier"], "name": t["name"], "dims": dims})
    
    # Phase 2: Side-by-side tier comparison
    print(f"\n{'='*60}")
    print("SIDE-BY-SIDE TIER COMPARISON")
    print(f"{'='*60}")
    
    clear_scene()
    SPACING = 2.5  # metres between knights
    
    all_objects = []
    for i, t in enumerate(TIERS):
        if not os.path.exists(t["path"]):
            continue
        x_off = (i - 2) * SPACING  # Centre the 5 knights
        arm, meshes, knight_objs = load_knight(x_offset=x_off)
        hand_bone = find_handslot_l(arm)
        shield_objs = load_shield(t["path"], arm, hand_bone, scale=t["scale"])
        all_objects.extend(knight_objs)
        all_objects.extend(shield_objs)
    
    bpy.context.view_layer.update()
    
    # Measure total bounds
    all_vis = [o for o in bpy.data.objects if o.type == 'MESH' and not o.hide_render]
    centre, dims = measure_bounds(all_vis)
    print(f"  total bounds: {dims[0]:.2f} x {dims[1]:.2f} x {dims[2]:.2f}")
    
    # Render wide side-by-side from front
    setup_render(PX * 2, PX)  # 2:1 aspect for 5-across
    aim_camera(centre, distance=10.0, az=0, el=12)
    rpath = os.path.join(RDIR, "_shield_tiers_side_by_side.png")
    try:
        opaque = render_to(rpath)
        print(f"  side-by-side front: {opaque:,} opaque px ✓")
    except AssertionError as e:
        print(f"  side-by-side FAILED: {e}")
    
    # Render from the shield side (left)
    aim_camera(centre, distance=18.0, az=-45, el=12)
    rpath = os.path.join(RDIR, "_shield_tiers_three_quarter.png")
    try:
        opaque = render_to(rpath)
        print(f"  three-quarter: {opaque:,} opaque px ✓")
    except AssertionError as e:
        print(f"  three-quarter FAILED: {e}")
    
    print(f"\n{'='*60}")
    print("SHIELD TIER LADDER COMPLETE")
    for r in results:
        print(f"  T{r['tier']} {r['name']}: {r['dims'][0]:.2f} x {r['dims'][1]:.2f} x {r['dims'][2]:.2f}")
    print(f"{'='*60}")

if __name__ == "__main__":
    main()
