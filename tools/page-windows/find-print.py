"""The printed part of every page, without the dark edges of the scan and without specks."""
import pypdfium2 as P, numpy as np, json, sys
from PIL import Image, ImageDraw, ImageFilter
from multiprocessing import Pool
K='C:/Users/Admin/Music/Aqeedah/kitab/'
IDS='droos thalatha shubuhat usul-sunnah wasitiyya ahbash barbahari jahiliya ubudiyyah fath-majeed tahawiya'.split()
def boxof(g,inside=None):
    H,W=g.shape
    # paper brightness locally: a big blur of the brightest
    im=Image.fromarray(g.astype('uint8')); small=im.resize((W//8,H//8)).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(4)).resize((W,H))
    paper=np.asarray(small).astype(int); ink=(g<paper-45)|(g<90)
    if inside:
        x0,y0,x1,y1=inside; z=np.zeros_like(ink); z[int(y0*H):int(y1*H),int(x0*W):int(x1*W)]=True; ink=ink&z
    m=Image.fromarray((ink*255).astype('uint8')); m2=Image.new('L',(W+2,H+2),255); m2.paste(m,(1,1))
    ImageDraw.floodfill(m2,(0,0),128)              # all that hangs on the edge
    a=np.asarray(m2)[1:-1,1:-1]
    if inside: a=np.where(a==128,128,a)
    text=a==255
    edge=a==128
    # words: join letters, drop lonely dots
    j=np.asarray(Image.fromarray((text*255).astype('uint8')).filter(ImageFilter.BoxBlur(4))).astype(int)
    solid=j>28
    t=text&solid
    r=np.where(t.sum(1)>=3)[0]; c=np.where(t.sum(0)>=2)[0]
    if len(r)<4 or len(c)<4: return None,edge
    return (c[0]/W,r[0]/H,(c[-1]+1)/W,(r[-1]+1)/H),edge
def work(a):
    k,lo,hi=a; d=P.PdfDocument(K+k+'.pdf'); out=[]
    for i in range(lo,hi):
        pg=d[i]; w,h=pg.get_size()
        g=np.asarray(pg.render(scale=500/w,grayscale=True).to_pil().convert('L')).astype(int)
        b,edge=boxof(g); H,W=g.shape
        if k=='shubuhat' and i:       # photographed: the edges of the book are dark
            pap=int(np.percentile(g,70))
            b,_=boxof(g,(.075,.06,.94,.95)); dark=g<pap-70; edge=dark&(np.add.outer(np.zeros(H),np.minimum(np.arange(W),W-np.arange(W)))<.07*W)|dark&(np.add.outer(np.minimum(np.arange(H),H-np.arange(H)),np.zeros(W))<.05*H)
        lim=.12 if k=='shubuhat' else .25
        # the clean paper: from the middle outwards, until a line that is mostly edge
        ex=edge.mean(0)>lim; ey=edge.mean(1)>lim
        l=max([x for x in range(W//4) if ex[x]],default=-1)+1; rr=min([x for x in range(3*W//4,W) if ex[x]],default=W)
        tp=max([y for y in range(H//4) if ey[y]],default=-1)+1; bt=min([y for y in range(3*H//4,H) if ey[y]],default=H)
        out.append(dict(k=k,n=i+1,w=w,h=h,box=b and [round(float(v),4) for v in b],paper=[l/W,tp/H,rr/W,bt/H]))
    return out
if __name__=='__main__':
    jobs=[]
    for k in IDS:
        n=len(P.PdfDocument(K+k+'.pdf')); jobs+=[(k,a,min(n,a+30)) for a in range(0,n,30)]
    with Pool(5) as p: rows=[r for x in p.imap(work,jobs) for r in x]
    json.dump(rows,open('clean.json','w'))
    for k in IDS:
        R=[r for r in rows if r['k']==k and r['box'] and r['n']>1]
        q=np.array([r['h']/r['w'] for r in R]); b=np.array([r['box'] for r in R]); pp=np.array([r['paper'] for r in R])
        ww=b[:,2]-b[:,0]; hh=(b[:,3]-b[:,1])*q
        f=lambda v,ps:np.percentile(v,ps).round(3)
        print(k,len(R),'\n  L',f(b[:,0],[0,1,5,50]),'T',f(b[:,1],[0,1,5,50]),'R',f(b[:,2],[50,95,99,100]),'B',f(b[:,3],[50,95,99,100]),'\n  width',f(ww,[50,95,99,100]),'height/w',f(hh,[50,95,99,100]),'paper',[f(pp[:,0],[50,99,100]),f(pp[:,1],[50,99,100]),f(pp[:,2],[0,1,50]),f(pp[:,3],[0,1,50])])
