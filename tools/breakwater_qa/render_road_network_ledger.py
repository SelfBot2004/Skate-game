#!/usr/bin/env python3
"""Render the planning ledger as a mobile-readable map, not a game screenshot."""
import argparse
import json
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

p=argparse.ArgumentParser()
p.add_argument('ledger',type=Path)
p.add_argument('output',type=Path)
args=p.parse_args()
d=json.loads(args.ledger.read_text())
im=Image.new('RGB',(1440,1450),'#101e27')
draw=ImageDraw.Draw(im)
fonts=Path('/usr/share/fonts/truetype/dejavu')
def font(n, bold=False):
    return ImageFont.truetype(str(fonts/('DejaVuSans-Bold.ttf' if bold else 'DejaVuSans.ttf')),n)
def msg(pos,s,n,fill='#ecf4f5',bold=False,anchor=None):
    draw.text(pos,s,font=font(n,bold),fill=fill,anchor=anchor)
def tag(xy,s,accent='#4be0c6'):
    x,z=xy
    l,t,r,b=draw.textbbox((x,z),s,font=font(15,True),anchor='mm')
    draw.rounded_rectangle((l-7,t-5,r+7,b+5),radius=6,fill='#152b34')
    msg((x,z),s,15,accent,True,'mm')
def dot(x,y,r,fill,outline=None,w=1):
    draw.ellipse((x-r,y-r,x+r,y+r),fill=fill,outline=outline,width=w)
msg((43,32),'BREAKWATER DOCKS  /  ROAD NETWORK',22,'#73dace',True)
msg((43,74),'Whole-map road layout',48,bold=True)
msg((45,146),'Survey, built sections and the junctions still to resolve',24,fill='#becbd3')
total=d['totals']
for x,num,desc in [(43,str(total['road_count']),'surveyed roads'),(490,f"{total['staged_held_centreline_m']:,.0f} / {total['survey_centreline_m']:,.0f} m",'staged / surveyed'),(937,'0','open junctions')]:
    draw.rounded_rectangle((x,197,x+410,316),radius=15,fill='#1b303a')
    msg((x+22,211),num,42,'#7de1d3',True)
    msg((x+24,269),desc,21,fill='#b3c5ca')
lo_x,lo_z,hi_x,hi_z=d['envelope_xz']
x0,y0=66.,376.
scale=min(1290/(hi_x-lo_x),970/(hi_z-lo_z))
def project(point):
    return (x0+(point[0]-lo_x)*scale,y0+(point[1]-lo_z)*scale)
draw.rounded_rectangle((42,350,1398,1334),radius=19,fill='#0d2634')
draw.polygon([project(x) for x in d['land_polygon_xz']],fill='#2c4045',outline='#506b70',width=2)
for row in d['roads']:
    line=[project(p) for p in row['planned_alignment_xz']]
    draw.line(line,fill='#84969a',width=3,joint='curve')
def clip(rows,a,b):
    def at(s):
        for i in range(1,len(rows)):
            s0,x0,z0,_=rows[i-1]
            s1,x1,z1,_=rows[i]
            if s<=s1:
                t=(s-s0)/(s1-s0)
                return [x0+(x1-x0)*t,z0+(z1-z0)*t]
        return rows[-1][1:3]
    return [at(a)]+[y[1:3] for y in rows if a<y[0]<b]+[at(b)]
for row in d['roads']:
    for x in row['stage']:
        points=[project(p) for p in clip(row['profile_stations_m_x_z_y'],*x['s_m'])]
        draw.line(points,fill='#53e4c9',width=9,joint='curve')
        for p in [points[0],points[-1]]:
            dot(*p,3,'#b6fff4')
for cx in d['crossings']:
    x,y=project(cx['point_xz'])
    dot(x,y,4,'#192a2e','#e5b766',2)
for j in d['junctions']:
    x,y=project(j['point_xz'])
    draw.rectangle((x-4,y-4,x+4,y+4),fill='#d28267',outline='#3e302e',width=1)
# Intentional fixed tag positions, not derived vehicle instructions.
for label,point in {'N01':(-316,79),'N02':(-179,141),'N03':(-202,317),'N04':(-65,255),
                    'N05':(-245,-43),'N06':(-337,114),'N07':(-214,82),'N08':(-102,83),
                    'E01':(-104,-45),'E02':(47,58),'E03':(-79,34),'E05':(-21,96),
                    'R401':(-398,129),'R405':(-412,244)}.items():
    tag(project(point),label)
x=50
for color,desc,block in [('#53e4c9','Staged pavement (closed)',324),('#84969a','Surveyed alignment',282),('#d28267','Held junction',228),('#e5b766','Crossing reservation',315)]:
    draw.line((x,1380,x+28,1380),fill=color,width=6)
    msg((x+41,1367),desc,20)
    x+=block
msg((50,1411),'Lengths are survey centreline, not playable coverage. Controls shown are reservations, not built connections.',17,fill='#a9bcc1')
im.save(args.output,optimize=True)
