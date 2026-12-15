import json,sys,math
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Polygon, Rectangle
d=json.load(open(sys.argv[1] if len(sys.argv)>1 else 'data/town/bellmire.json'))
fig,ax=plt.subplots(figsize=(14,8.5),dpi=90)
for r in d['roads']:
    for a,b in zip(r['pts'],r['pts'][1:]):
        L=math.hypot(b[0]-a[0],b[1]-a[1]); u=((b[0]-a[0])/L,(b[1]-a[1])/L); n=(-u[1],u[0]); h=r['width']/2
        pts=[(a[0]+n[0]*h,a[1]+n[1]*h),(b[0]+n[0]*h,b[1]+n[1]*h),(b[0]-n[0]*h,b[1]-n[1]*h),(a[0]-n[0]*h,a[1]-n[1]*h)]
        ax.add_patch(Polygon(pts,fc='#bbb',ec='none'))
s=d['square']['poly']; ax.add_patch(Polygon(s,fc='#d8cfa8',ec='k')); ax.plot(*d['square']['centre'],'b*',ms=14)
col={'market':'#fc6','keep':'#c9f','garrison':'#9cf','temple':'#fff','craft':'#f96','mill':'#9d9','homes_s':'#fca','homes_w':'#cfa'}
H={'a':(4.41,4.85),'b':(2.64,3.55),'c':(4.63,5.5),'d':(4.43,6.05)}
for b in d['buildings']:
    hx,hz=b['half']; hx=hx*1.1+.4; hz=hz*1.1+.4
    y=math.radians(b['yaw']); axv=(math.cos(y),-math.sin(y)); azv=(math.sin(y),math.cos(y))
    off=b['off']; c=(b['pos'][0]+axv[0]*off[0]+azv[0]*off[1], b['pos'][1]+axv[1]*off[0]+azv[1]*off[1])
    pts=[(c[0]+sx*axv[0]*hx+sz*azv[0]*hz, c[1]+sx*axv[1]*hx+sz*azv[1]*hz) for sx,sz in ((-1,-1),(1,-1),(1,1),(-1,1))]
    ax.add_patch(Polygon(pts,fc=col[b['district']],ec='k',lw=.5))
    dx,dz=b['door']; ax.plot(dx,dz,'r.',ms=3)
    if 'landmark' in b: ax.text(c[0],c[1],b['landmark'][3:],fontsize=7,ha='center')
w=d['wall']; import numpy as np
t=np.linspace(0,2*math.pi,400); X=w['ax']*np.sign(np.cos(t))*np.abs(np.cos(t))**(2/w['n']); Z=w['az']*np.sign(np.sin(t))*np.abs(np.sin(t))**(2/w['n'])
ax.plot(X,Z,'g-',lw=2)
for g in w['gates']: ax.plot(*g,'gs',ms=9)
ax.set_xlim(-200,200); ax.set_ylim(120,-120); ax.set_aspect('equal'); ax.grid(alpha=.2)
fig.savefig(sys.argv[2] if len(sys.argv)>2 else '_w/plan.png',bbox_inches='tight')
