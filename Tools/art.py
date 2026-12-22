# /// script
# requires-python = ">=3.12,<3.15"
# dependencies = ["numpy", "pillow", "scipy"]
# ///
"""Rebuild the toy art and flat marks with uv run Tools/art.py.

The dimensional Jade Loop app icon is a separate, hand-selected asset.
"""
from pathlib import Path
import sys
import numpy as np
from scipy.ndimage import gaussian_filter
from PIL import Image, ImageDraw, ImageFilter
from numpy import cos, sin, exp, pi, sqrt, abs, arctan2, maximum as mx, minimum as mn
out = Path(__file__).resolve().parents[1] / 'Fidget' / 'Art'
out.mkdir(parents=True,exist_ok=True)
rng = np.random.default_rng(734)
arms = (.21, .21+2*pi/3, .21-2*pi/3)
def clamp(v): return np.clip(v,0,1)
def rgb(c):
    if type(c)==str: return np.array(list(bytes.fromhex(c)),np.float32)
    return np.asarray(c,np.float32)
def s(v): return np.asarray(v)[...,None]
def mix(a,b,t): return rgb(a)*(1-s(t))+rgb(b)*s(t)
def lit(c,l): return rgb(c)*s(l)
def sq(x,y,w,h,r):
    a,b=abs(x)-w+r,abs(y)-h+r
    return np.hypot(mx(a,0),mx(b,0))+mn(mx(a,b),0)-r
def spot(x,y,w,h): return exp(-(x/w)**2-(y/h)**2)
def smooth(v):
    t=clamp(v)
    return t*t*(3-2*t)
def union(d,e,k): return mn(d,e)-mx(k-abs(d-e),0)**2/(4*k)
def smoothstep(x,start,end): return smooth((x-start)/(end-start))

def loop_mask():
    # One continuous ribbon. Keep the tapered cut open at thumbnail sizes.
    curves = [
        (18,94, 1,80, 1,59),
        (1,33, 34,10, 63,10),
        (86,10, 99,24, 99,44),
        (99,70, 81,86, 44,90),
        (52,84, 53,70, 64,63),
        (73,57, 83,56, 83,44),
        (83,35, 75,29, 64,29),
        (48,29, 18,44, 18,59),
        (18,72, 34,79, 48,72),
        (45,81, 43,87, 36,90),
    ]
    start=np.array([36,90])
    t=np.linspace(0,1,64)[:,None]
    points=[]
    for x1,y1,x2,y2,x3,y3 in curves:
        end=np.array([x3,y3])
        path=((1-t)**3*start + 3*t*(1-t)**2*[x1,y1]
              + 3*t*t*(1-t)*[x2,y2] + t**3*end)
        points.extend(map(tuple,path*10))
        start=end
    mask=Image.new('L',(1000,1000))
    ImageDraw.Draw(mask).polygon(points,fill=255)
    return mask

loop=loop_mask()

class Art:
    def __init__(self,w,h=None,n=3):
        if not h: h=w
        self.n=n
        self.im=Image.new('RGBA',(int(w*n),int(h*n)))
        self.y,self.x=np.mgrid[:h*n,:w*n].astype(np.float32)/n+0.5/n
        self.x-=w/2
        self.y-=h/2
        self.r=np.hypot(self.x,self.y)
        self.a=arctan2(self.y,self.x)
        self.noise=rng.standard_normal(self.r.shape,dtype=np.float32)
    def add(self,d,c,alpha=1):
        mask=(clamp(.5-d*self.n)*alpha*255).astype('uint8')
        layer=Image.fromarray(np.broadcast_to(np.clip(rgb(c),0,255),(*mask.shape,3)).astype('uint8'))
        layer.putalpha(Image.fromarray(mask))
        self.im.alpha_composite(layer)
    def shade(self,d,c,b=3,gloss=1,grain=2,metal=False):
        gy,gx=np.gradient(d*self.n)
        edge=clamp(1+d/b)
        # Curved bevel with a broad top-left softbox, rim light and reflected floor.
        light=(-.45*gx-.89*gy)*edge
        l=1+light*.44-edge**3*.28
        spec=exp(-((light-.61)/.24)**2)*.68+exp(-((light+.83)/.14)**2)*.34
        if metal: spec=spec+(.23+.20*sin(14*arctan2(gx,gy)))*edge
        self.add(d,lit(c,l)+s(gloss*(spec*195+spot(d+b*.68,0,b*.1,1)*19)+self.noise*grain))
    def steel(self,r=None,a=None,warm=0):
        if a is None: a=self.a
        if r is None: r=self.r
        t=a+.81
        light=(.74+.205*cos(t*2)+.086*sin(t*4)+.13*cos(t*8+.5)
               +.047*sin(17*t)+.045*cos(r*7)+.027*cos(r*12.2))
        return lit([226+warm,229,231-warm],light)+s(self.noise*4)
    def shadow(self,d,blur,alpha):
        self.add(-self.r-1,'1c130e',gaussian_filter((d<=0).astype(np.float32),blur*self.n)*alpha)
    def logo(self,r,c,cy=0):
        side=round(2*r*self.n)
        stamp=Image.new('RGBA',(side,side),'#'+c)
        stamp.putalpha(loop.resize(stamp.size,Image.Resampling.LANCZOS))
        self.im.alpha_composite(stamp,((self.im.width-side)//2,
                                     (self.im.height-side)//2+round(cy*self.n)))
    def save(self,name): self.im.save(out/(name+'.png'))

def spin():
    p=Art(400)
    x,y,r=p.x,p.y,p.r
    centers=[(122*sin(a),-122*cos(a)) for a in arms]
    def body(y):
        d=np.hypot(x,y)-83
        for xx,yy in centers:
            d=union(d,np.hypot(x-xx,y-yy)-65,44)
        return d
    d=body(y)
    bottom=body(y-7)
    p.shade(bottom,lit('ae2a08',1-x/460),3,.46)
    p.add(body(y-4),'d63c08')
    color=mix('ff792d','f6410b',clamp(.46+y/360+x/640))
    p.shade(d,color,9,.83,2.9)
    for xx,yy in centers:
        rr=np.hypot(x-xx,y-yy)
        a=arctan2(y-yy,x-xx)
        # Press fit bronze recess, rubber gasket and two turned stainless races.
        p.add(rr-49,lit('c03a09',.93+.62*sin(a+.35)))
        p.shade(rr-47,'292421',2,.51)
        p.shade(rr-44,p.steel(rr,a)*1.13,2.6,1,1,True)
        p.add(rr-38,'171717')
        p.shade(rr-36.8,lit('373738',.88+.19*cos(2*a)),1,.4)
        p.add(abs(rr-34.8)-.42,'19181a')
        p.add(rr-29.7,'111111')
        p.shade(rr-28,p.steel(rr,a+.12)*1.23,1.8,1,1,True)
        p.add(rr-21.5,p.steel(rr,a-.34)*s(.56+.43*sin(a)))
        p.im.paste((0,0,0,0),mask=Image.fromarray((clamp((17-np.hypot(x-xx,y-yy-2.2))*3)*255).astype('uint8')))
    p.add(r-68,lit('963712',1+.29*sin(p.a)))
    p.shade(r-66,'242326',3,.53)
    p.shade(r-62,p.steel()*1.26,3,1,1,True)
    p.add(r-56,'252220')
    p.save('Rotor')
    q=Art(144)
    q.shadow(np.hypot(q.x,q.y-5)-55,4,.75)
    q.shade(q.r-55,'18191b',2,.45)
    q.shade(np.hypot(q.x,q.y+2)-53,lit('343538',1-q.y/154-q.x/303),6,.42,2.7)
    q.add(abs(q.r-44)-.7,'161617')
    q.add(abs(q.r-43)-.36,'606061')
    q.add(q.r-41,lit('303033',1-q.y/190+.041*cos(q.r*6))+s(q.noise*2))
    q.logo(26,'101010',.8)
    q.logo(26,'e2dfd7',-.4)
    q.save('Hub')
    thumb=p.im.copy()
    thumb.alpha_composite(q.im,(384,384))
    thumb.resize((240,240),Image.Resampling.LANCZOS).save(out/'Spin.png')
    mask=thumb.getchannel('A').resize((600,600))
    for name,k in [('Shadow',10),('Near',3)]:
        sh=Image.new('RGBA',mask.size,'#391907')
        sh.putalpha(mask.filter(ImageFilter.GaussianBlur(k)))
        sh.save(out/(name+'.png'))

if __name__=='__main__' and (len(sys.argv)==1 or 'spin' in sys.argv): spin()

def balls():
    p=Art(100,n=4)
    x,y,r=p.x/46,p.y/46,p.r/46
    z=sqrt(clamp(1-r*r))
    light=z*.68-x*.43-y*.62
    for name in ['Steel','Rubber','Glass']:
        if name=='Steel':
            t=2*z*(y-.18*x)
            lum=(.66-.31*t+.18*cos(t*6)-.51*spot(t+.02,0,.22,1)
                 +.25*spot(t-.56,0,.32,1)+.25*spot(x+.42,y+.49,.18,.21))
            lum+=.26*spot(t-.25,0,.08,1)+.14*sin(arctan2(x,y)*9)*r**3
            c=lit('d3dae2',lum)+s(p.noise*1.2)
        if name=='Rubber':
            c=lit('f95122',.72+.38*light-.19*r**6)+s(p.noise*5+spot(x+.38,y+.49,.4,.4)*64)
            c+=s(27*spot(y+.58*x-.2*z,0,.018,1))
        if name=='Glass':
            c=mix('0c4671','38c9ef',.5+.36*y-.2*r**5+.24*x)
            c+=s(spot(x-.33,y-.44,.56,.35)*107-spot(r-.86,0,.1,1)*87+56*r**20)
        if name!='Rubber':
            c=mix(c,'ffffff',.96*exp(-((x+.39)/.26)**4-((y+.5-.4*x)/.086)**4))
            c+=s(175*spot(x+.24,y+.52,.054,.05)+107*spot(r-.92,0,.025,1)*clamp(x+y))
        p.shade(p.r-46,c,.84,.35,0)
        p.save(name)
    b=Art(120,n=2)
    b.add(-b.r-1,'130f16',.68*spot(b.r,0,30,1))
    b.save('BallShade')

def pop():
    p=Art(72,n=4)
    x,y,r=p.x/30,p.y/30,p.r/30
    p.add(r-1.18,'cff6ff',.2)
    p.shadow(np.hypot(x-.04,y-.09)-.92,1.55,.32)
    p.add(r-1.04,'6eb1c3')
    p.shade(p.r-30.4,'c5eff6',2.6,.83)
    c=mix('67b7d9','d2f5ff',.44-.26*x-.32*y)
    c+=s(spot(r-.79,0,.07,1)*27-spot(r-.89,0,.06,1)*29+spot(x-.31,y-.51,.46,.23)*65)
    c+=s(spot(r-.7,0,.079,1)*clamp(-x-y)*110+spot(x+.21,y+.47,.13,.12)*103+p.noise*2)
    p.add(p.r-28,c)
    p.save('Bubble')
    t=p.a
    fold=sin(19*t+4*r)+.8*sin(8*t-4*r)+sin(37*t+5*r)+.5*sin(31*t-12*r)
    p.add(p.r-29,mix('9dc9d4','d0e9ee',.42+y/4)+s(11*fold*r+8*sin(26*r+fold)+p.noise*3))
    p.add(r-.46+.035*fold,'839da5',.28)
    p.save('Spent')

def dial():
    p=Art(340)
    r,a=p.r,p.a
    p.shade(r-166,'252322',6,.5)
    p.shade(r-162,p.steel()*1.07,5,1,2,True)
    p.add(r-155,lit('28292b',1-p.y/450)+s(p.noise*2))
    p.add(r-133,'06080b')
    tick=abs((a+pi/2+pi/48)%(pi/24)-pi/48)
    long=abs((a+pi/2+pi/12)%(pi/6)-pi/12)<.02
    p.add(mx(abs(r-144)-np.where(long,6,3),tick*r-np.where(long,1,.61)), 'eeeadd')
    p.save('Plate')
    p=Art(284)
    r,a=p.r,p.a
    knurl=.68+.34*cos(96*a)+.13*cos(192*a)
    p.shade(r-130+.85*cos(96*a),p.steel()*s(knurl),2,.53,4)
    p.shade(r-120,p.steel()*1.23,4,.66,2,True)
    p.add(r-113,'1d1916')
    p.shade(r-111,lit('39393b',1+.23*cos(2*a)*r/114+.047*sin(r*6)),7,.58,2.7)
    p.shade(r-75,lit('323234',1+.16*sin(2*a)*r/74),2,.27)
    p.add(abs(r-70)-.6,'565453')
    p.logo(29,'19181a')
    p.shade(sq(p.x,p.y+93,4,12,3),'ff6719',1,.47)
    p.save('Wheel')
    q=Art(340,n=1)
    q.shadow(np.hypot(q.x-2,q.y-9)-136,10,.83)
    q.save('WheelShade')

def trays():
    for w,h,name,col in [(332,398,'Film','b4deea'),(332,332,'Keyboard','484844'),
                         (332,384,'Court','35363a'),(332,304,'Bridge','e4e1d7')]:
        p=Art(w,h)
        x,y=p.x,p.y
        d=sq(x,y,w/2-6,h/2-9,29)
        p.shade(sq(x,y-4,w/2-6,h/2-9,29),lit(col,.59),3,.36)
        p.shade(d,lit(col,1-y/1350)+s(p.noise*2),6,.66)
        if name=='Court':
            p.shade(d+6,p.steel(),2,.81,2,True)
            p.add(d+10,'111214')
            p.add(d+13,lit('414349',1-y/1600)+s(p.noise*3-31*exp(-((d+13)/10)**2)))
            p.add(abs(p.r-49)-.56,'66696c')
            p.add(mx(abs(y)-.6,abs(x)-138),'62656b')
            p.add(p.r-3.1,'c8cbc1')
            p.add(abs(d+23)-.64,'676b6e')
        if name=='Bridge':
            p.shade(sq(x,y-21,146,105,15),'323234',6,.28)
            p.add(sq(x,y-21,141,99,11),'1d1e21')
            p.shade(sq(x,y+101,146,21,12),lit('333337',1-y/470),4,.5)
            for xx in (-128,128):
                rr=np.hypot(x-xx,y+101)
                p.shade(rr-7,p.steel(rr,arctan2(y+101,x-xx)),1,.57)
                p.add(sq(x-xx,y+101,3,1,.45),'191919')
            p.logo(12,'e4ded8',-101)
        p.save(name)
        q=Art(w+42,h+42,n=1)
        q.shadow(sq(q.x,q.y,w/2-6,h/2-9,29),10,.34)
        q.save(name+'Shade')

def controls():
    for i,color in enumerate(['ff6829','ffb729','48ba96','409bec','9880d9']):
        p=Art(56,204)
        x,y=p.x,p.y
        d=sq(x,y,24,97,14)
        p.shade(d,p.steel()*1.23,3,1,1,True)
        p.shade(d+3,lit(color,.87+.17*cos(x/10)+.09*sin(y/16))+s(p.noise*2),5,.69)
        for v in (53,59,65):
            p.shade(sq(x,y-v,13,1.34,1),lit(color,.83),1,.53)
        p.shade(np.hypot(x,y+78)-8,'242321',2,.29)
        p.shade(np.hypot(x,y+78)-6,p.steel(p.r,arctan2(y+78,x)),1,.42)
        p.save('Tongue'+str(i))
    for i,c in enumerate(['f5f1e7','ff6b2c','636667','ffc135','5ab8ae','88a7ea']):
        p=Art(100,100)
        x,y=p.x,p.y
        p.shade(sq(x,y+1,47,48,13),lit(c,.55),4,.29)
        p.shade(sq(x,y+3,46,45,12),lit(c,.76-x/481),6,.32)
        p.shade(sq(x,y+7,42,40,10),lit(c,1+.09*y/45-x/839),4,.32,2)
        p.save('Key'+str(i))

def thumbs():
    def get(name,n):
        return Image.open(out/(name+'.png')).resize((n,n),Image.Resampling.LANCZOS)
    for name in ['Pop','Flick','Bounce','Ratchet','Click']:
        im=Image.new('RGBA',(240,240))
        if name=='Pop':
            ImageDraw.Draw(im).rounded_rectangle((16,16,224,224),42,fill='#90c3d4')
            for i in range(4): im.alpha_composite(get('Bubble',101),(19+i%2*101,19+i//2*101))
        if name=='Flick':
            ImageDraw.Draw(im).rounded_rectangle((21,46,219,202),19,fill='#303033')
            for i in range(3):
                im.alpha_composite(Image.open(out/('Tongue'+str(i*2)+'.png')).resize((66,198-29*abs(i-1)),Image.Resampling.LANCZOS),(21+66*i,25))
        if name=='Bounce': im.alpha_composite(get('Glass',226),(7,7))
        if name=='Ratchet':
            im.alpha_composite(get('Plate',223),(8,8))
            im.alpha_composite(get('Wheel',186),(27,27))
        if name=='Click':
            ImageDraw.Draw(im).rounded_rectangle((18,18,222,222),34,fill='#323333')
            for i,k in enumerate([0,1,4,3]): im.alpha_composite(get('Key'+str(k),96),(24+i%2*96,24+i//2*96))
        im.save(out/(name+'.png'))

if __name__=='__main__' and (len(sys.argv)==1 or 'toys' in sys.argv):
    # Match the material textures whether rendering the toys alone or the full set.
    rng = np.random.default_rng(734)
    balls()
    pop()
    dial()
    trays()
    controls()
    thumbs()

if __name__=='__main__' and (len(sys.argv)==1 or 'mark' in sys.argv):
    mark=Art(36,n=6)
    mark.logo(18,'000000')
    mark.im.save(out.parent/'Assets.xcassets'/'FidgetMark.imageset'/'FidgetMark.png')
