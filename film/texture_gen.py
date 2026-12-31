from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
p=Path(__file__).resolve().parents[1]/'assets'; p.mkdir(exist_ok=True)
W,H=1024,512
rng=np.random.default_rng(42)
y,x=np.mgrid[0:H,0:W]; a=x/W*2*np.pi; lat=y/H*np.pi
def noise(seed):
    r=np.random.default_rng(seed); out=np.zeros((H,W),np.float32)
    for k,amp in [(4,.48),(9,.24),(22,.15),(49,.08),(100,.04),(220,.02)]:
        ar=r.random((k,max(k*2,2))); ar=np.concatenate([ar,ar[:,:1]],1)
        im=Image.fromarray(np.uint8(ar*255)).resize((W,H),Image.Resampling.BICUBIC)
        out+=np.array(im)/255*amp
    return (out-out.min())/(out.max()-out.min())
def mix(a,b,t): return np.array(a)[None,None,:]*(1-t[...,None])+np.array(b)[None,None,:]*t[...,None]
def save(n,rgb): Image.fromarray(np.uint8(np.clip(rgb,0,255))).save(p/f'planet_{n}.jpg',quality=91,subsampling=0)
for i in range(11):
    n=noise(i+1); small=noise(i+91)
    if i==0:
        rgb=mix([255,82,7],[255,242,135],np.clip((n*.8+small*.5)**1.5,0,1))
    elif i in [1,4,9,10]:
        palette={1:([65,60,59],[177,170,151]),4:([95,38,26],[233,155,90]),9:([55,51,58],[175,158,143]),10:([57,52,58],[193,169,141])}
        low,high=palette[i]; rgb=mix(low,high,n)
        cr=Image.new('L',(W,H),128); d=ImageDraw.Draw(cr); rr=np.random.default_rng(i+51)
        for _ in range(170 if i==1 else 90):
            xx,yy=rr.integers(0,W),rr.integers(0,H); r=int(rr.integers(3,27))
            d.ellipse((xx-r,yy-r,xx+r,yy+r),outline=195,width=max(1,r//7));d.ellipse((xx-r+2,yy-r+2,xx+r-2,yy+r-2),outline=56,width=max(1,r//5))
        v=(np.array(cr.filter(ImageFilter.GaussianBlur(1.3)),dtype=float)-128)/4
        rgb+=v[...,None]
        if i==4:
            polar=(np.abs(y-H/2)/(H/2))**18
            rgb=mix([0,0,0],[210,202,182],polar)+rgb*(1-polar[...,None])
    elif i==2:
        t=.5+.5*np.sin(lat*13+2.6*n+0.9*small)
        rgb=mix([180,115,53],[254,226,157],.25+.75*t)
    elif i==3:
        mask=Image.new('L',(W,H)); d=ImageDraw.Draw(mask)
        # Stylized equirectangular outlines of continents.
        def poly(coords):d.polygon([((lo+180)/360*W,(90-la)/180*H) for lo,la in coords],fill=255)
        poly([(-168,66),(-128,72),(-78,72),(-51,50),(-65,30),(-84,23),(-100,14),(-116,30),(-130,50),(-158,61)])
        poly([(-82,12),(-53,9),(-35,-7),(-53,-32),(-70,-55),(-76,-25),(-81,-8)])
        poly([(-11,36),(5,47),(29,58),(43,68),(90,72),(143,62),(180,65),(177,48),(125,26),(111,8),(80,12),(69,23),(42,30),(36,41),(25,36),(6,36)])
        poly([(-17,35),(35,33),(51,11),(39,-25),(19,-36),(2,-21),(-11,1)])
        poly([(112,-11),(153,-10),(155,-42),(132,-39),(113,-25)])
        poly([(-53,59),(-25,68),(-18,83),(-56,82)])
        land=np.array(mask.filter(ImageFilter.GaussianBlur(2)))/255
        land=np.clip((land-.45+(n-.5)*.24)*5+.5,0,1)
        ocean=mix([9,33,81],[29,112,171],n)
        grass=mix([56,94,53],[159,132,78],np.clip(n*.9+np.sin(lat)**6*.25,0,1))
        rgb=ocean*(1-land[...,None])+grass*land[...,None]
        clouds=np.clip((small-.59)*3,0,.8); polar=np.clip((abs(y-H/2)/(H/2)-.82)*6,0,1)
        q=np.maximum(clouds,polar);rgb=rgb*(1-q[...,None])+np.array([226,239,247])*q[...,None]
    else:
        palette={5:([113,70,53],[244,219,182]),6:([163,124,80],[242,224,177]),7:([78,153,163],[171,224,223]),8:([34,68,143],[104,165,216])}
        low,high=palette[i]; t=.5+.5*np.sin(lat*(25 if i<7 else 9)+2.3*n+small*.9)
        rgb=mix(low,high,np.clip(.18+.64*t+.15*n,0,1))
        if i==5:
            f=((x-W*.63)/(W*.087))**2+((y-H*.62)/(H*.043))**2
            q=np.clip((1.1-f)*2,0,.84)
            rgb=rgb*(1-q[...,None])+np.array([185,88,57])*q[...,None]
    save(i,rgb)
