"""What is dark outside the window of each page; the worst ones as pictures."""
import pypdfium2 as P, numpy as np, json
from PIL import Image, ImageDraw, ImageFilter
from multiprocessing import Pool
K='C:/Users/Admin/Music/Aqeedah/kitab/'; W=json.load(open('win.json'))
def work(a):
    k,lo,hi=a; d=P.PdfDocument(K+k+'.pdf'); r=[]
    for i in range(lo,hi):
        pg=d[i]; w,h=pg.get_size(); g=np.asarray(pg.render(scale=400/w,grayscale=True).to_pil().convert('L')).astype(int); H,X=g.shape
        l,t,a_,b_=W[k]['pages'][i]; x0,x1,y0,y1=int(l*X),int((l+a_)*X),int(t*H),int((t+b_)*H)
        ink=g<120; m=ink.copy(); m[max(y0,0):y1,max(x0,0):x1]=False
        m[:int(.012*H)]=False; m[-int(.012*H):]=False; m[:,:int(.012*X)]=False; m[:,-int(.012*X):]=False
        # right at the window's edge something is cut through
        cut=0
        for s in (ink[max(y0,0):y1,min(max(x0,0),X-1)] if x0>3 else [], ink[max(y0,0):y1,min(x1,X-1)] if x1<X-3 else [], ink[min(max(y0,0),H-1),max(x0,0):x1] if y0>3 else [], ink[min(y1,H-1),max(x0,0):x1] if y1<H-3 else []): cut+=int(np.sum(s))
        r.append((k,i+1,int(m.sum()),cut))
    return r
def pic(k,n,w=210):
    pg=P.PdfDocument(K+k+'.pdf')[n-1]; X,H=pg.get_size(); im=pg.render(scale=w/X).to_pil().convert('RGB')
    o=Image.new('RGB',(w+24,im.height+24),(255,200,255)); o.paste(im,(12,12)); l,t,a,b=W[k]['pages'][n-1]; d=ImageDraw.Draw(o)
    d.rectangle((12+l*w,12+t*im.height,12+(l+a)*w,12+(t+b)*im.height),outline=(0,90,255),width=2); d.text((2,0),f'{k[:6]} {n}',fill=(220,0,0)); return o
def sheet(L,out,cols=9):
    ims=[pic(k,n) for k,n in L]; h=max(i.height for i in ims); o=Image.new('RGB',(cols*234,-(-len(ims)//cols)*h),(255,255,255))
    for i,im in enumerate(ims): o.paste(im,(i%cols*234,i//cols*h))
    o.save(out)
if __name__=='__main__':
    jobs=[(k,a,min(len(W[k]['pages']),a+30)) for k in W for a in range(0,len(W[k]['pages']),30)]
    with Pool(5) as p: rows=[r for x in p.imap(work,jobs) for r in x]
    json.dump(rows,open('out.json','w')); L=[]
    for k in W:
        R=[r for r in rows if r[0]==k and r[1]>1]; z=sorted(R,key=lambda r:-r[2]); c=sorted(R,key=lambda r:-r[3])
        print(k,'outside',[(r[1],r[2]) for r in z[:9]],'| cut',[(r[1],r[3]) for r in c[:8]], 'pages with >15:',sum(r[2]>15 for r in R))
        pick=list(dict.fromkeys([r[1] for r in z[:6]]+[r[1] for r in c[:5]]))[:9]; L+=[(k,n) for n in pick]
    sheet(L[:45],'o1.png'); sheet(L[45:],'o2.png')
