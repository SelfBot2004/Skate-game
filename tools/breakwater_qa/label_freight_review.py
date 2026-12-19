"""Make a labelled QA contact sheet, not a gameplay screenshot."""
from PIL import Image, ImageDraw, ImageFont
from pathlib import Path
import sys

out=Path(sys.argv[1])
sheet=Image.new("RGB",(1470,2480),"#16222b")
d=ImageDraw.Draw(sheet)
def font(px,b=False):
    return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans"+("-Bold" if b else "")+".ttf",px)
def t(at,s,px=21,c="#edf2f4",b=False):
    d.text(at,s,font=font(px,b),fill=c)
def panel(name):
    im=Image.open(out/f"{name}.png").convert("RGBA")
    return Image.alpha_composite(Image.new("RGBA",im.size,"#263f50"),im).convert("RGB")

t((40,25),"Breakwater Docks / Closed work areas",45,b=True)
t((40,91),"Offline render from actual Godot meshes • Simplified lighting and shaders • No live map change",22,"#afc4ce")
panel_specs=(
   ("freight","LU02 · Locked dispatch pad","Site-mounted deck and retained cargo props; no vehicle connection."),
   ("scaffold","Y04 · Staged workshop scaffolds","Two static stored scaffold bays. Not climbable."),
   ("footway","W6 · Footway and road join","Reproduced in the same terrain assembly. No crossing or route opening."),
   ("stock","Y04 · Painted stock bays","Weathered paint follows existing yard contours. No new collider.")
)
for i,(name,title,caption) in enumerate(panel_specs):
    y=135+i*574
    d.rounded_rectangle((35,y,1433,y+49),5,fill="#253d43")
    t((51,y+7),title,28,"#c9f0e2",True)
    sheet.paste(panel(name),(40,y+61))
    t((40,y+549),caption,19,"#adc1c9")
sheet.save(out/"Breakwater-Closed-Freight-Offline-Review.png")
