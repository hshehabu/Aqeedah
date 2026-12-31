"""One window of the same shape for all pages of a kitab, so that they stand equally high while turning, without the empty
edges and the shadows of the scan. In this folder: find-print.py (clean.json), this (win.json and page_windows.dart),
check.py (what is dark outside the windows, as pictures o1.png, o2.png: look at them)."""
import json, numpy as np, collections
IDS='droos thalatha shubuhat usul-sunnah wasitiyya ahbash barbahari jahiliya ubudiyyah fath-majeed tahawiya'.split()
rows=json.load(open('clean.json')); M=.045
# As high as the page of Bulugh: at this shape it fills the room between the bar and the controls of a usual phone.
SHAPE=1.517
WHOLE={'thalatha'}  # its words need all the width: only blank paper is added above and below
res={}; rep={}
for k in IDS:
    R=[r for r in rows if r['k']==k]; q=np.array([r['h']/r['w'] for r in R])
    if k in WHOLE:
        res[k]=dict(ratio=SHAPE,pages=[[0,0,1,1] if r['n']==1 else [0,round(float((x-SHAPE)/2/x),4),1,round(float(SHAPE/x),4)] for r,x in zip(R,q)]); rep[k]=[]
        print(k,'whole',sorted(set(q.round(3)))[:6]); continue
    G=[(r,x) for r,x in zip(R,q) if r['box'] and r['n']>1]
    b=np.array([r['box'] for r,_ in G]); qq=np.array([x for _,x in G])
    w=b[:,2]-b[:,0]; h=(b[:,3]-b[:,1])*qq
    mw=np.median(w[w>np.median(w)*.8]); full=(abs(w-mw)<.04)
    hh=h[full]; mh=np.percentile(hh,97)
    a=np.percentile(w[full],99)+2*M+.01; H=mh+2*M
    a=min(a,.98); ratio=H/a
    if ratio<SHAPE: H=a*SHAPE
    else: a=H/SHAPE
    ratio=SHAPE
    cx={p:np.median([(r['box'][0]+r['box'][2])/2 for (r,_),f in zip(G,full) if f and r['n']%2==p]) for p in (0,1)}
    tops={p:np.median([r['box'][1]*x for (r,x),f in zip(G,full) if f and r['n']%2==p]) for p in (0,1)}
    out=[]; bad=[]
    by={r['n']:(r,x) for (r,x),f in zip(G,full) if f}
    for r,x in zip(R,q):
        n=r['n']; near=[by[m] for m in range(n-12,n+13) if m in by and m%2==n%2]
        c=np.median([(v['box'][0]+v['box'][2])/2 for v,_ in near]) if near else cx[n%2]
        t=np.median([v['box'][1]*y for v,y in near]) if near else tops[n%2]
        bx=r['box']
        if n in by: c=(bx[0]+bx[2])/2; t=min(t+.02,bx[1]*x) if bx[1]*x>t-.03 else t
        L=c-a/2; T=t-(H-mh)/2
        if bx and n not in by:                      # contain what is printed
            if bx[2]-bx[0]<a: L=min(max(L,bx[2]+.02-a),bx[0]-.02)
        if bx:
            top,bot=bx[1]*x,bx[3]*x
            if bot-top<H-.02: T=min(max(T,bot+.02-H),top-.02)
        P=r['paper']
        if P[2]-P[0]>=a: L=min(max(L,P[0]),P[2]-a)
        if (P[3]-P[1])*x>=H: T=min(max(T,P[1]*x),P[3]*x-H)
        if k=='shubuhat' and H<=x: T=min(max(T,0),x-H)  # a photo: no white paper to go on with
        A,HH=a,H
        if (k,n) in {('barbahari',7),('barbahari',8)}:  # made anew, fuller: smaller rather than cut
            A=(bx[3]*x-bx[1]*x+.03)/ratio; HH=A*ratio; L=(bx[0]+bx[2])/2-A/2; T=(bx[1]+bx[3])/2*x-HH/2
        o=[L,T/x,A,HH/x]
        if n==1 or (k,n)==('barbahari',42): o=[0,0,1,1]
        out.append([round(float(v),4) for v in o])
        if bx:
            lost=max(L-bx[0],bx[2]-(L+a),(T-bx[1]*x),(bx[3]*x-T-H))
            over=max(-L,L+a-1,-T,T+H-x)
            if lost>0: bad.append((round(float(lost),3),n))
    res[k]=dict(ratio=round(float(ratio),4),pages=out)
    ov=[r['n'] for r,o in zip(R,out) if min(o[0],o[1])<-.001 or o[0]+o[2]>1.001 or o[1]+o[3]>1.001]
    bad.sort(reverse=True); rep[k]=[n for _,n in bad]
    print(k,'a',round(a,3),'H',round(H,3),'ratio',round(ratio,3),'median text',round(mw,3),round(mh,3),'| lost',len(bad),bad[:14],'| beyond paper',len(ov),ov[:14])
json.dump(res,open('win.json','w')); json.dump(rep,open('lost.json','w'))

import os
dart=["// Made by tools/page-windows/make-windows.py; not to be changed by hand.","","/// Of each kitab: the shape of its pages (height to width), then for every page of the scan where the part to show begins","/// (left, top) and how wide it is, in ten thousandths of the scan. 0, 0, 0: the page as it is, a cover.","const pageWindows = <String, (double, List<int>)>{"]
for k,v in res.items():
    f=[]
    for l,t,a,b in v['pages']: f+= [0,0,0] if (l,t,a,b)==(0,0,1,1) else [round(l*10000),round(t*10000),round(a*10000)]
    dart+=["  // dart format off",f"  '{k}': ({v['ratio']}, [{','.join(map(str,f))}]),","  // dart format on"]
dart.append("};")
open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../app/lib/features/player/presentation/widgets/page_windows.dart'),'w',encoding='utf8',newline='\n').write('\n'.join(dart)+'\n')
