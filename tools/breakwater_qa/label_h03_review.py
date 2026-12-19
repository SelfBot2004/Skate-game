"""Two views of actual closed H03 & fixed guard geometry. No simulated textures."""
from PIL import Image, ImageDraw, ImageFont
from pathlib import Path
import argparse
import json

parser=argparse.ArgumentParser()
parser.add_argument("out",type=Path)
parser.add_argument("--depth",type=float,required=True)
parser.add_argument("--deep-x",type=float,required=True)
parser.add_argument("--deep-z",type=float,required=True)
args=parser.parse_args()
out=args.out
sheet=Image.new("RGB",(1290,2245),"#18242c")
d=ImageDraw.Draw(sheet)
def font(px,b=False):
    return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans"+("-Bold" if b else "")+".ttf",px)
def t(at,s,px=21,c="#ebf1f5",b=False):
    d.text(at,s,font=font(px,b),fill=c)
def panel(name):
    im=Image.open(out/f"{name}.png").convert("RGBA")
    return Image.alpha_composite(Image.new("RGBA",im.size,"#294456"),im).convert("RGB")

t((35,24),"Breakwater Docks / H03 bowl",44,b=True)
t((37,88),"Offline geometry review • Actual Godot mesh, simplified shaders • Closed, not gameplay",20,"#adc1c9")

top=panel("rim")
sheet.paste(top,(35,124))
def loc(x,z):
    return 35+top.width/2+(x+194)*top.width/84,124+top.height/2+(z-194)*top.width/84
# Intersect actual mesh triangles with fixed datum planes. These contrast-only
# overlays are QA contour lines, not modeled seams or invented floor geometry.
contours=ImageDraw.Draw(sheet,"RGBA")
levels=(0.2,-0.75,-1.6,-2.5,-3.5,-4.5)
for line in (out/"approx.ndjson").open():
    row=json.loads(line)
    if row["path"].split("/")[-1]!="H03Bowl":
        continue
    verts, ix=row["v"],row["ix"]
    for i in range(0,len(ix),3):
        a,b,c=(verts[j] for j in ix[i:i+3])
        ylo=min(a[1],b[1],c[1]);yhi=max(a[1],b[1],c[1])
        for level in levels:
            if not ylo<level<yhi:
                continue
            crossings=[]
            for u,v in [(a,b),(b,c),(c,a)]:
                if (u[1]>=level)==(v[1]>=level):
                    continue
                mix=(level-u[1])/(v[1]-u[1])
                crossings.append(loc(u[0]+mix*(v[0]-u[0]),u[2]+mix*(v[2]-u[2])))
            if len(crossings)==2:
                contours.line(crossings,fill=(32,94,96,115),width=2)
d.rounded_rectangle((939,1028,1237,1060),4,fill="#18242c")
t((948,1032),"Mesh elevation contours",19,"#a8ecdb",True)

def label(x,z,anchor,txt,color):
    sx,sy=loc(x,z); tx,ty=anchor
    width=d.textlength(txt,font=font(20,True))
    d.line((sx,sy,tx,ty+11),fill=color,width=3)
    d.ellipse((sx-6,sy-6,sx+6,sy+6),fill=color,outline="#18242c",width=2)
    d.rounded_rectangle((tx-6,ty-5,tx+width+8,ty+28),radius=4,fill="#18242c")
    t((tx,ty),txt,20,color,True)

label(-226,166,(68,181),"North-west approach held","#f0d080")
label(-226,216,(62,944),"West spur remains guarded","#f0d080")
label(args.deep_x,args.deep_z,(819,173),f"Lowest mesh point {args.depth:.2f} m datum","#a8ecdb")
d.line((95,1045,240,1045),fill="#e8eef1",width=4)
for x in (95,240): d.line((x,1039,x,1051),fill="#e8eef1",width=3)
t((97,1016),"0                 10 m",17,b=True)

t((35,1102),"Oblique profile / closed bowl and rim",28,b=True)
t((36,1144),"The terrain mesh is shown as assembled. H03D is separate and remains unbuilt.",18,"#adc1c9")
sheet.paste(panel("profile"),(35,1180))
t((35,1874),"Measured mesh section / Z = 194 m",28,b=True)
t((36,1914),"Actual shell vertices, height relative to quay datum. No track or invisible geometry added.",18,"#adc1c9")
xs={}
for line in (out/"approx.ndjson").open():
    row=json.loads(line)
    if row["path"].split("/")[-1]!="H03Bowl":
        continue
    for x,y,z in row["v"]:
        if abs(z-194)<.0001:
            xs[x]=y
if not xs:
    raise ValueError("No measured section vertices")
d.rounded_rectangle((35,1950,1255,2197),8,fill="#243843")
def mapxy(x,y):
    return 101+(x+226)*17.4,1971+(1.0-y)*27
for y in (1,0,-2,-4,-6):
    a=mapxy(-226,y);b=mapxy(-162,y)
    d.line((a,b),fill="#42616b",width=1)
    t((51,a[1]-9),f"{y:+g}",16,"#abc0c8")
d.line([mapxy(x,y) for x,y in sorted(xs.items())],fill="#aaf0d4",width=4)
deepx=min(xs,key=xs.get)
sx,sy=mapxy(deepx,xs[deepx])
d.ellipse((sx-5,sy-5,sx+5,sy+5),fill="#ffdb8a")
t((sx+10,sy+6),f"{xs[deepx]:.2f} m",18,"#ffdb8a",True)
for x in (-226,-210,-194,-178,-162):
    a=mapxy(x,-6)
    t((a[0]-18,2174),str(x),16,"#abc0c8")
t((35,2209),"Review illustration only. No public access, hardware or ride certification.",17,"#adc1c9")
sheet.save(out/"Breakwater-H03-Bowl-Offline-Review.png")
