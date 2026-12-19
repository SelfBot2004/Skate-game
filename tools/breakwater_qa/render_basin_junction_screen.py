#!/usr/bin/env python3
"""Render surveyed approaches and reserved junctions, never invented pavement."""
import argparse,json,math
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
p=argparse.ArgumentParser()
for k in ('source','fit','out'):p.add_argument(k,type=Path)
a=p.parse_args()
d=json.loads((a.source/'Breakwater_Docks_Masterplan_R7_1.json').read_text())
s=json.loads(a.fit.read_text())
traffic=json.loads((a.source/'R7_2_Traffic_and_Detail_Register.json').read_text())
roads={r['id']:r for r in d['items'] if r.get('layer')=='roads'}
image=Image.new('RGB',(1600,1090),'#101e27')
draw=ImageDraw.Draw(image)
fonts=Path('/usr/share/fonts/truetype/dejavu')
def msg(x,y,string,size,fill='#e8f3f5',bold=False):
    f=fonts/('DejaVuSans-Bold.ttf' if bold else 'DejaVuSans.ttf')
    draw.text((x,y),string,font=ImageFont.truetype(str(f),size),fill=fill)
msg(44,37,'BREAKWATER DOCKS / BASIN ROAD JUNCTIONS',24,'#78dace',True)
msg(44,79,'Where N04 is planned to connect',53,bold=True)
msg(47,154,'Surveyed alignments only. Existing pavement is not joined here.',25,'#b8cbd2')
for x,id,hint in [(43,'J05','N02 + N04, beside the P75 court'),(810,'J08','N03 + N04 + N12, compound junction')]:
    record=s['nodes'][id]
    ox,oz=record['point_xz_m']
    scale=8.15
    t=221;b=858;w=744
    draw.rounded_rectangle((x,t,x+w,b),18,fill='#1d333e')
    tile=Image.new('RGB',(708,477),'#243d46')
    pen=ImageDraw.Draw(tile)
    def loc(q):return (354+(q[0]-ox)*scale,239+(q[1]-oz)*scale)
    colors={'N02':'#a4b4b9','N03':'#a4b4b9','N04':'#58d6c4','N12':'#dacc95'}
    for rid in record['roads']:
        row=roads[rid]
        pts=[loc(q) for q in row['points']]
        pen.line(pts,fill=colors[rid],width=max(2,round(row['width']*scale*.65)),joint='curve')
        pen.line(pts,fill='#536b72',width=2,joint='curve')
    for c in traffic['physical_crossing_candidates']:
        if c['road']=='N04':
            u,v=loc(c['point_xz'])
            if 15<u<693 and 15<v<462:
                pen.ellipse((u-8,v-8,u+8,v+8),fill='#1d333e',outline='#f1bc73',width=3)
                side=-1 if c['id']=='PC20' else 1
                pen.line([(u+6*side,v),(u+32*side,v-11)],fill='#f1bc73',width=2)
                q=fonts/'DejaVuSans-Bold.ttf'; f=ImageFont.truetype(str(q),19)
                pen.text((u+35 if side>0 else u-91,v-23),c['id'],font=f,fill='#f3cb8e')
    ex,ez=loc([ox,oz]); pen.rounded_rectangle((ex-12,ez-12,ex+12,ez+12),4,outline='#f3a37c',width=3,fill='#623e36')
    image.paste(tile,(x+18,t+104))
    msg(x+23,t+15,id,43,'#81e0d0',True);msg(x+25,t+67,hint,21,'#c1d1d6')
    if id=='J05': msg(x+23,b-52,'PC20 and PC30 are 2.36 m apart in plan.',20,'#f1cb8f',True)
    else: msg(x+23,b-52,'N12 and west N03 approach just 19.6° apart.',20,'#f1cb8f',True)
for i,(k,col) in enumerate([('Basin road N04','#58d6c4'),('Main road survey','#a4b4b9'),('Freight spur N12','#dacc95'),('Crossing hold','#f1bc73')]):
    x=48+i*376
    draw.line((x,920,x+34,920),fill=col,width=8)
    msg(x+45,906,k,22)
msg(48,979,'J05 needs one coordinated crossing design. J08 needs a single compound junction footprint.',23,'#e4eff2',True)
msg(48,1023,'Distances and angle describe the survey, not an approved turn or playable connection.',18,'#abc1c9')
image.save(a.out,optimize=True)
