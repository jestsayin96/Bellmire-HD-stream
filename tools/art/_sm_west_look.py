
import bpy,math,sys
out=sys.argv[sys.argv.index("--")+1]
az=float(sys.argv[sys.argv.index("--")+2]) if len(sys.argv)>sys.argv.index("--")+2 else 0
W=r"C:\hd adventure\bellmire-art"
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
sc.render.engine="BLENDER_EEVEE"
def imp(name,dy):
    before=set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=W+r"\assets\buildings\%s.glb"%name)
    for o in set(bpy.data.objects)-before:
        if o.parent is None: o.location.y+=dy
imp("town_sawmill_t1",-16)
imp("town_sawmill_t2",0)
imp("town_sawmill_t3",17)
bpy.ops.mesh.primitive_plane_add(size=80,location=(0,0,-0.01))
bpy.data.objects["Plane"].data.materials.append(bpy.data.materials.new("g"))
bpy.data.materials["g"].diffuse_color=(0.55,0.55,0.55,1)
w=bpy.data.worlds.new("w"); w.use_nodes=True; w.node_tree.nodes["Background"].inputs[1].default_value=1.2
w.node_tree.nodes["Background"].inputs[0].default_value=(0.9,0.9,0.9,1); sc.world=w
sun=bpy.data.lights.new("s","SUN"); sun.energy=3
so=bpy.data.objects.new("s",sun); sc.collection.objects.link(so); so.rotation_euler=(0.8,0.2,-0.6)
cam=bpy.data.cameras.new("c"); cam.type="ORTHO"; cam.ortho_scale=58
co=bpy.data.objects.new("c",cam); sc.collection.objects.link(co)
co.location=(-40,0,3); co.rotation_euler=(math.radians(86),0,math.radians(-90)); sc.camera=co
sc.render.resolution_x=2400; sc.render.resolution_y=800
sc.render.filepath=out; bpy.ops.render.render(write_still=True)
