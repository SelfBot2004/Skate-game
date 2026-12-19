"""Label simplified off-line visuals without drawing any proposed through route."""
from PIL import Image, ImageDraw, ImageFont
from pathlib import Path
import sys

out=Path(sys.argv[1])
board=Image.new("RGB",(1470,1844),"#19262f")
d=ImageDraw.Draw(board)
def ft(sz,bold=False):
    return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans"+("-Bold" if bold else "")+".ttf",sz)
def text(at,s,sz,fill="#edf2f4",b=False): d.text(at,s,font=ft(sz,b),fill=fill)
def panel(name):
    im=Image.open(out/f"{name}.png").convert("RGBA")
    return Image.alpha_composite(Image.new("RGBA",im.size,"#253e51"),im).convert("RGB")
text((39,26),"Breakwater Docks / Guarded north bend",46,b=True)
text((40,90),"Offline review from actual Godot meshes • Shaders approximated, not gameplay capture",23,"#a9c0cb")
top=panel("top")
board.paste(top,(40,130))
def loc(x,z):
    return 40+top.width/2+(x+221)*top.width/45,130+top.height/2+(z-163)*top.width/45
def call(anchor, x, z, label, green=False):
    color="#bef1de" if green else "#f5cd82"
    tx,ty=anchor
    px,py=loc(x,z)
    d.line((px,py,tx,ty+12),fill=color,width=3)
    d.ellipse((px-6,py-6,px+6,py+6),fill=color,outline="#19262f",width=2)
    txw=d.textlength(label,font=ft(21,True))
    d.rounded_rectangle((tx-7,ty-6,tx+txw+10,ty+29),4,fill="#19262f")
    text((tx,ty),label,21,color,True)
call((80,850),-230,168,"Z=168 · Existing-to-new paving weld",True)
call((92,367),-225,161.5,"K3-16 · Closed bend paving",True)
call((854,793),-222,167,"H03 · Excavation remains held")
call((1046,193),-211.3,153.8,"Cap before N02 / PC12")
text((1254,996),"North ↑",19,"#eef3f6",True)
d.line((85,1003,239,1003),fill="#f3f8fa",width=3)
d.line((85,997,85,1009),fill="#f3f8fa",width=3)
d.line((239,997,239,1009),fill="#f3f8fa",width=3)
text((85,968),"0                     5 m",17)
text((40,1069),"Oblique view · closed test geometry",24,b=True)
board.paste(panel("detail"),(40,1108))
board.save(out/"Breakwater-Guarded-Bend-Offline-Review.png")
