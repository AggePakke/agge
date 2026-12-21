from PIL import Image
import math
N=32
O=(24,14,10,255)      # outline
def new(): return Image.new('RGBA',(N,N),(0,0,0,0))
def shade(base, k):   # k -1 dark .. +1 light
    r,g,b=base
    if k>=0: return tuple(int(c+(255-c)*k*0.55) for c in (r,g,b))+(255,)
    return tuple(int(c*(1+k*0.55)) for c in (r,g,b))+(255,)
def outline(img):
    px=img.load(); out=img.copy(); po=out.load()
    for y in range(N):
        for x in range(N):
            if px[x,y][3]==0:
                for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
                    X,Y=x+dx,y+dy
                    if 0<=X<N and 0<=Y<N and px[X,Y][3]>0 and px[X,Y][:3]!=O[:3]:
                        po[x,y]=O;break
    return out
def light(x,y,cx,cy,r):
    # light from top-left; returns -1..1
    v=((cx-x)+(cy-y))/(r*1.6)
    return max(-1,min(1,v))
def q(k):  # quantize shading to 4 steps for pixel look
    return round(k*2)/2

def heart():
    img=new(); px=img.load(); base=(196,38,44)
    for y in range(N):
        for x in range(N):
            X=(x+0.5-16)/12.5; Y=-(y+0.5-15)/12.5
            if (X*X+Y*Y-0.55)**3 - X*X*Y**3 <= 0 and 3<=y<=29:
                k=q(light(x,y,12,10,16))
                px[x,y]=shade(base,k)
    img=outline(img); px=img.load()
    for p in [(8,8),(9,8),(8,9),(10,7),(11,7),(7,10),(7,11)]: px[p]=(255,236,228,255)
    return img
def drop():
    img=new(); px=img.load(); base=(54,132,214)
    for y in range(N):
        for x in range(N):
            cx,cy,r=16,20,9.5
            d=math.hypot(x+0.5-cx,y+0.5-cy)
            inside = d<=r or (y+0.5<cy and abs(x+0.5-cx) <= (y+0.5-2)/(cy-2)*r*0.98 and y>=2)
            if inside:
                k=q(light(x,y,13,15,12)); px[x,y]=shade(base,k)
    img=outline(img); px=img.load()
    for p in [(11,17),(11,18),(11,19),(12,16),(12,21),(13,22)]: px[p]=(228,246,255,255)
    return img
def can():
    img=new(); px=img.load()
    metal=(170,170,166); lab=(214,120,46)
    x0,x1,y0,y1=7,24,6,27
    for y in range(y0,y1+1):
        for x in range(x0,x1+1):
            t=(x-x0)/(x1-x0)
            k=q(0.8-1.6*abs(t-0.3)*1.4)
            col=metal
            if 11<=y<=22: col=lab
            if y in (y0,y0+1,y1,y1-1,10,23): col=(120,120,116)
            px[x,y]=shade(col,k)
    # top ellipse lid
    for x in range(x0,x1+1):
        for y in range(3,8):
            if ((x+0.5-16)/9)**2+((y+0.5-6)/2.6)**2<=1: px[x,y]=shade((190,190,186),0.4 if y<6 else -0.2)
    # label band print: a little fish
    for y in range(13,21):
        for x in range(10,23):
            if ((x+0.5-15)/4.2)**2+((y+0.5-17)/2.6)**2<=1: px[x,y]=(244,226,184,255)
            if 19<=x<=22 and abs(y+0.5-17) <= (x-18)*0.9: px[x,y]=(244,226,184,255)
    px[12,16]=(40,30,20,255)
    img=outline(img); return img
def therm():
    img=new(); px=img.load(); glass=(220,224,228); red=(210,40,36)
    for y in range(N):
        for x in range(N):
            bulb=math.hypot(x+0.5-16,y+0.5-24)<=6.6
            tube=(12<=x<=19 and 2<=y<=24) and not ((x in (12,19)) and y==2)
            if bulb or tube:
                k=q(light(x,y,14,10,14))
                c=glass
                if bulb or (14<=x<=17 and 7<=y<=24): c=red
                px[x,y]=shade(c,k*0.8)
    img=outline(img); px=img.load()
    for y in (6,10,14,18):
        for x in (20,21,22): px[x,y]=O
    px[13,22]=(255,220,210,255); px[13,23]=(255,220,210,255)
    return img
def jerry():
    img=new(); px=img.load(); red=(186,44,34)
    for y in range(6,29):
        for x in range(6,27):
            if (x,y) in [(6,6),(26,6),(6,28),(26,28)]: continue
            k=q(light(x,y,10,10,18))
            px[x,y]=shade(red,k)
    # embossed X
    for i in range(14):
        for (x,y) in [(9+i,11+i*13//13),(10+i,11+i*13//13),(22-i,11+i*13//13),(23-i,11+i*13//13)]:
            if 6<x<26 and y<28: px[x,y]=shade(red,-0.85)
    # handle and spout
    for x in range(9,19):
        for y in range(2,6):
            if y==2 or x in (9,18) or y==5: px[x,y]=shade((150,30,24),0)
    for x in range(21,26):
        for y in range(2,6): px[x,y]=shade((120,120,116),0.2)
    img=outline(img); px=img.load()
    for p in [(8,8),(9,8),(8,9)]: px[p]=(255,190,170,255)
    return img
def sun():
    n=20; img=Image.new('RGBA',(n,n),(0,0,0,0)); px=img.load()
    for y in range(n):
        for x in range(n):
            d=math.hypot(x+0.5-10,y+0.5-10)
            if d<=5.5:
                k=q(light(x,y,8,8,8)); px[x,y]=shade((240,190,70),k)
            a=math.atan2(y+0.5-10,x+0.5-10)
            if 7<=d<=9.4 and (abs(math.sin(a*4))<0.28): px[x,y]=(246,206,96,255)
    return outlinep(img)
def moon():
    n=20; img=Image.new('RGBA',(n,n),(0,0,0,0)); px=img.load()
    for y in range(n):
        for x in range(n):
            if math.hypot(x+0.5-10,y+0.5-10)<=7 and math.hypot(x+0.5-13.5,y+0.5-7.5)>6:
                px[x,y]=shade((214,222,236),q(light(x,y,7,7,9)))
    return outlinep(img)
def outlinep(img):
    n=img.size[0]; px=img.load(); out=img.copy(); po=out.load()
    for y in range(n):
        for x in range(n):
            if px[x,y][3]==0:
                for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
                    X,Y=x+dx,y+dy
                    if 0<=X<n and 0<=Y<n and px[X,Y][3]>0 and px[X,Y][:3]!=O[:3]: po[x,y]=O;break
    return out
import sys,os
out=sys.argv[1]; os.makedirs(out,exist_ok=True)
for name,f in [("hud_heart",heart),("hud_can",can),("hud_drop",drop),("hud_therm",therm),("hud_jerry",jerry),("hud_sun",sun),("hud_moon",moon)]:
    f().save(f"{out}/{name}.png")
