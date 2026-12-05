
import bpy, os, sys, json
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import hallgen as H
import lordgen as G
out = {}
for mod in ("Roof_RoundTiles_6x4","Roof_RoundTiles_6x6","Roof_RoundTiles_6x8",
            "Roof_RoundTiles_6x10","Roof_RoundTiles_6x12","Roof_Front_Brick6",
            "Wall_UnevenBrick_Straight","Wall_UnevenBrick_Door_Round",
            "Wall_Plaster_Straight","DoorFrame_Round_Brick","Door_2_Round",
            "Corner_Exterior_Wood","Corner_Exterior_Brick","Prop_Wagon",
            "WindowShutters_Wide_Round_Open","Wall_UnevenBrick_Window_Wide_Round",
            "Window_Wide_Round1","Wall_Plaster_Window_Thin_Round",
            "Window_Thin_Round1","WindowShutters_Thin_Round_Closed",
            "WindowShutters_Thin_Round_Open","Wall_UnevenBrick_Window_Thin_Round"):
    G.purge(); H._PROTO.clear()
    made = H.place(mod, (0.0,0.0,0.0), 0.0, None)
    bpy.context.view_layer.update()
    mn, mx, _ = G.world_bounds(made)
    out[mod] = {"lo":[round(v,4) for v in mn], "hi":[round(v,4) for v in mx],
                "tris": sum(len(o.data.polygons) for o in made if o.type=='MESH')}
p = os.path.join(HERE, "_granary_probe.json")
open(p,"w").write(json.dumps(out, indent=1))
print("PROBE_DONE")
