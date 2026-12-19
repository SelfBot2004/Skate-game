"""Mark the built N03 portions only, not planned connections."""
import sys
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
o=Path(sys.argv[1]); page=Image.new("RGB",(1800,2020),"#1a2b2f"); d=ImageDraw.Draw(page)
def font(z,b=False): return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans"+("-Bold" if b else "")+".ttf",z)
def tx(x,y,s,z=24,b=False,c="#f5f4ea"): d.text((x,y),s,font=font(z,b),fill=c)
def img(name,y):
    im=Image.open(o/(name+".png")).convert("RGBA")
    page.paste(im,(30,y),im)
def closed(x,z,dx,dy,word):
    px=round(900+(x+159)*1740/418); py=round(648+(z-244)*1740/418)
    a,b=px+dx,py+dy
    w=round(d.textlength(word,font=font(23,True)))+24
    d.line([(px,py),(a+w/2,b+18)],fill="#eff7ee",width=3)
    d.ellipse((px-5,py-5,px+5,py+5),fill="#98e5d2")
    d.rounded_rectangle((a,b,a+w,b+39),radius=7,fill="#1c3338")
    tx(a+12,b+5,word,23,True)
tx(31,22,"BREAKWATER DOCKS / SOUTH PERIMETER / CLOSED CONSTRUCTION REVIEW",24,True,"#94dfd2")
tx(28,61,"Five new N03 road sections",49,True)
tx(32,132,"Actual Godot meshes with representative Blender materials. Sections are not continuous; shader-only paint is omitted.",24)
img("n03-context",178)
closed(-333.4,216.15,-116,-95,"1   /   65 m")
closed(-324.64,264.81,-137,47,"2   /   14 m")
closed(-258.37,326.31,-89,-111,"3   /   52 m")
closed(-115.46,329.61,-100,-77,"4   /   36 m")
closed(-19.73,327.68,59,-70,"5   /   67 m")
closed(-199.1,144.06,68,38,"Previously built N02")
img("n03-bend",1136)
d.rounded_rectangle((51,1155,483,1205),radius=8,fill="#1c3338")
tx(68,1165,"WESTERN TURN / SECTION 3",25,True)
tx(30,1990,"Offline review, not a screenshot. Unbuilt gaps, junctions and crossings have not been opened.",23,True,"#94dfd2")
page.save(o/"Breakwater-N03-Offline-Review.png")
