# TEMPORARY timers round suspect functions: MeshMerge.stats["T_name"] += microseconds. Restore with git checkout scripts/.
import re,sys
PLAN={"town.gd":["_process","show_level","_begin_delve","chat_line","_viewer_muster","_lod_pass","crowd_push","route"],
 "raids.gd":["raid","_process"],"delve.gd":["_next_floor","start","_process","_loot","_finish_now"],
 "universal_body.gd":["build","hero","person","dress","_animate"],"townsfolk.gd":["wear_universal"],
 "monster.gd":["_ready"],"dungeon_hd.gd":["build"],"mesh_merge.gd":["tick","weld_body","_attach_body"],
 "twitch_eventsub.gd":["handle_event"],"snapshot_pub.gd":["build","snapshot","_publish"],"sfx.gd":["play","at"],
 "spells.gd":["fx","fx_bb","cast"],"gear.gd":["equip","dress_hero"],"spotlight.gd":["_process"],"wildlife.gd":["_process"],
 "hero_body.gd":["refresh"],"daylight.gd":["_process"],"feed_hud.gd":["_process"]}
for f,names in PLAN.items():
    p="scripts/"+f
    try: s=open(p,"rb").read().decode()
    except OSError: continue
    nl="\r\n" if "\r\n" in s else "\n"
    for n in names:
        m=re.search(r"^(static )?func "+n+r"\(([^\n]*)\)( -> [\w\[\]\.]+)?:[ \t]*(#[^\r\n]*)?\r?$",s,re.M)
        if not m: continue
        static=m.group(1) or ""; args=m.group(2); ret=m.group(3) or ""
        call=", ".join(a.split(":")[0].split("=")[0].strip() for a in re.split(r",(?![^\[\(\{]*[\]\)\}])",args) if a.strip())
        body=s[m.end():]; nxt=re.search(r"^(static )?func ",body,re.M); body=body[:nxt.start()] if nxt else body
        void=ret.strip()=="-> void" or (ret=="" and not re.search(r"^\s+return\s+\S",body,re.M))
        ind="    " if re.search(r"^    \S",body,re.M) else "\t"
        tag=f.split(".")[0]+"."+n
        w=[f"{static}func {n}({args}){ret}:",ind+"var _t := Time.get_ticks_usec()",ind+("" if void else "var r = ")+f"zz_{n}({call})",
           ind+f'MeshMerge.stats["T_{tag}"] = int(MeshMerge.stats.get("T_{tag}", 0)) + Time.get_ticks_usec() - _t']
        if not void: w.append(ind+"return r")
        w+=["","",f"{static}func zz_{n}({args}){ret}:"]
        s=s[:m.start()]+nl.join(w)+s[m.end():]
    open(p,"wb").write(s.encode())
print("instrumented")
