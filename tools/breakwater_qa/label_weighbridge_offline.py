"""Compose annotated offline images of the closed native freight mock-up."""
import json
from pathlib import Path
import sys
from PIL import Image, ImageDraw, ImageFont

out = Path(sys.argv[1])
sheet = Image.new("RGB", (1500, 1836), "#1b282c")
pen = ImageDraw.Draw(sheet)
bold = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
reg = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
def t(pos, text, size, fill="#f3f3ea", emphasis=False):
    pen.text(pos, text, font=ImageFont.truetype(bold if emphasis else reg, size), fill=fill)
def frame(name, label, y):
    photo = Image.open(out / (name + ".png")).convert("RGBA")
    sheet.paste(photo, (0, y), photo)
    pen.rounded_rectangle((24,y+22,350,y+65), radius=7, fill="#1d3337")
    t((38, y+28),label,23,emphasis=True)
t((34, 21), "BREAKWATER DOCKS  /  CLOSED ENGINEERING REVIEW", 26, "#89ded6", True)
t((34, 56), "B10 office and Y08 weigh-in", 45, emphasis=True)
t((37, 111), "Actual Godot geometry exported to Blender. Lighting and surface finishes are representative.", 24)
frame("weigh_plan", "01   /   SITE PLAN", 157)
frame("weigh_approach", "02   /   OFFICE & DECK", 960)

def plan_tag(x,z, label, ox,oy):
    px = round(750 + (x+181)*1500/63)
    py = round(157+390 + (z-152)*1500/63)
    lx, ly = px+ox, py+oy
    w = int(pen.textlength(label,font=ImageFont.truetype(bold,21)))+24
    pen.line([(px,py),(lx,ly+16)],fill="#ffffff",width=3)
    pen.ellipse((px-4,py-4,px+4,py+4),fill="#90eadf")
    pen.rounded_rectangle((lx,ly,lx+w,ly+35),radius=6,fill="#1d3337")
    t((lx+11,ly+4),label,21,emphasis=True)
plan_tag(-194,157,"B10 Office", -169, 110)
plan_tag(-171,158.5,"18 m inactive deck",95,91)
plan_tag(-183,147,"PC37 remains held", -255,-104)
t((36, 1774), "No open crossing, freight circulation or ride route is inferred from the preview.", 25, "#a1e7de", True)
sheet.save(out / "Breakwater-B10-Y08-Offline-Review.png")
