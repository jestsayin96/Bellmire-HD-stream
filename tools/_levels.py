import subprocess,pathlib,re
from concurrent.futures import ThreadPoolExecutor
files=[p for p in pathlib.Path("assets/audio").rglob("*") if p.suffix.lower() in (".ogg",".wav",".mp3")]
def lv(p):
    r=subprocess.run(["ffmpeg","-hide_banner","-nostats","-i",str(p),"-af","volumedetect","-f","null","-"],capture_output=True,text=True,errors="replace").stderr
    mx=re.search(r"max_volume: (-?[\d.]+)",r); mn=re.search(r"mean_volume: (-?[\d.]+)",r); full=re.search(r"histogram_0db: (\d+)",r)
    return (p.as_posix(), float(mx.group(1)) if mx else None, float(mn.group(1)) if mn else None, int(full.group(1)) if full else 0)
with ThreadPoolExecutor(8) as ex: rows=list(ex.map(lv,files))
bad=[r for r in rows if r[1] is None]
silent=[r for r in rows if r[1] is not None and (r[1]<-35 or r[2]<-55)]
clip=[r for r in rows if r[1] is not None and r[1]>=0.0 and r[3]>40]
print("files",len(rows),"unreadable",len(bad),"near-silent",len(silent),"clipped",len(clip))
for r in (bad+silent)[:12]: print("  SILENT",r)
for r in sorted(clip,key=lambda r:-r[3])[:15]: print("  CLIP",r)
