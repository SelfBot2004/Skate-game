#!/usr/bin/python3
import json, sys
from pathlib import Path
from osgeo import ogr
from collections import Counter

P=Path(sys.argv[1]); f=json.load(open(sys.argv[2]))
master=json.load(open(P/'Breakwater_Docks_Masterplan_R7_1.json'))
r72=json.load(open(P/'R7_2_Traffic_and_Detail_Register.json'))
r73=json.load(open(P/'R7_3_Whole_Map_Corrections.json'))
pc=next(e for e in r72['physical_crossing_candidates'] if e['id']=='PC37')
acc=next(e for e in master['items'] if e['id']=='ACC-B10')
items={e['id']:e for e in master['items']}
def polygon(p):
    q=ogr.Geometry(ogr.wkbLinearRing)
    for x,z in p+[p[0]]: q.AddPoint_2D(x,z)
    g=ogr.Geometry(ogr.wkbPolygon);g.AddGeometry(q)
    return g
def rect(b):
    l,t,r,d=b
    return polygon([(l,t),(r,t),(r,d),(l,d)])
def line(pts):
    g=ogr.Geometry(ogr.wkbLineString)
    for p in pts:g.AddPoint_2D(*p)
    return g
def triangles(flat):
    return [flat[i:i+3] for i in range(0,len(flat),3)]
def merged(tris):
    multi=ogr.Geometry(ogr.wkbMultiPolygon)
    raw=0
    for t in tris:
        g=polygon([(x,z) for x,_,z in t])
        area=g.GetArea()
        if area<1e-10:continue
        raw+=area
        multi.AddGeometry(g)
    out=multi.UnionCascaded()
    assert out is not None and not out.IsEmpty()
    return out,raw
def canon(fs):
    return Counter(tuple(sorted(tuple(p) for p in t)) for t in triangles(fs))
def rect_contain(p,b):
    return b[0]<=p[0]<=b[2] and b[1]<=p[2]<=b[3]
def area(a,b):return a.Intersection(b).GetArea()

base,cand=f['base'],f['candidate']
new=sorted(set(cand)-set(base))
yard,deck,land=('Y08WeighHardstand/Collision','Y08WeighDeck/Collision','B10EastLanding/Collision')
assert new==sorted([yard,deck,land]),new
for n in base:
    if n!='MacroFormationCollision':assert base[n]==cand[n],n
yard_r=rect(items['Y08']['bounds'])
b10_r=rect(items['B10']['bounds'])
land_r=rect([-185,156.1,-183.5,157.9]).Union(rect([-185.48,156.3,-185,157.7]))
deck_r=rect([-178.5,157.1,-160.5,160.1])
A,A_tot=merged(triangles(cand[yard]))
B,B_tot=merged(triangles(cand[deck]))
C,C_tot=merged(triangles(cand[land]))
built=A.Union(B).Union(C)
assert abs(A_tot+B_tot-253)<.002 and abs(C_tot-3.372)<.002
assert A.Union(B).SymmetricDifference(yard_r).GetArea()<.002
assert B.SymmetricDifference(deck_r).GetArea()<.002
assert C.SymmetricDifference(land_r).GetArea()<.002
assert abs(B_tot-54)<.002
assert abs(A_tot-A.GetArea())<1e-6 and abs(B_tot-B.GetArea())<1e-6 and abs(C_tot-C.GetArea())<1e-6
assert area(A,B)<1e-6 and area(A,C)<1e-6 and area(B,C)<1e-6
assert abs(area(built,b10_r)-.672)<.0001
road,_=merged([t for k,v in cand.items() if k.startswith('N02') for t in triangles(v)])
assert area(built,road)<1e-8 and built.Distance(road)>0
pc_strip=line(*pc['ends']).Buffer(.5)
assert area(built,pc_strip)<1e-8 and built.Distance(pc_strip)>0
M=canon(cand['MacroFormationCollision']); O=canon(base['MacroFormationCollision'])
removed=O-M; added=M-O
assert removed and added
R,_=merged([t for t,n in removed.items() for i in range(n)])
F,_=merged([t for t,n in added.items() for i in range(n)])
assert area(built,F)<.002
assert R.SymmetricDifference(F.Union(built)).GetArea()<.002
print(json.dumps({'native_road_distance_m':built.Distance(road), 'N02_overlap_m2':area(built,road),
    'PC37_buffered_centerline_clearance_m':built.Distance(pc_strip),
    'ACC_B10_reservation_overlap_m2_expected_for_local_landing':area(built,line(acc['points']).Buffer(acc['width']*.5)),
    'Y08_hardstand_m2':A.GetArea(),'Y08_deck_m2':B.GetArea(),'B10_landing_m2':C.GetArea(),
    'unchanged_exact_macro_triangles':sum((M&O).values()),'old_macro_triangles_localized':sum(removed.values()),
    'new_macro_triangles_localized':sum(added.values()),'repartition_symmetric_difference_m2':R.SymmetricDifference(F.Union(built)).GetArea(),
    'r73_y08_hold_requirement':r73['other_corrections']['Y08']},indent=2))
