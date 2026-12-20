"""Build test-only subclass with observation around the unmodified native move_and_slide."""
import argparse
import hashlib
from pathlib import Path

SHA='2eff883e5260c981266b8da6756f7c2a61a28a412431473b661b13d5ff737407'
p=argparse.ArgumentParser(description=__doc__)
p.add_argument('target',type=Path);a=p.parse_args()
raw=Path('scripts/rider.gd').read_bytes()
assert hashlib.sha256(raw).hexdigest()==SHA
text=raw.decode()
fn=text.split('func _physics_process(delta: float) -> void:\n',1)[1]
# Script may gain other methods under a different source SHA; current pinned
# version's last method is _physics_process.
fn=fn.split('\nfunc ',1)[0]
old='''	move_and_slide()
	floor_snap_length=snap
'''
new='''	var observer_prior_floor:=is_on_floor()
	var observer_prior_floor_y:=prior_normal.y
	var observer_incoming_y:=velocity.y
	var observer_snap:=floor_snap_length
	move_and_slide()
	set_meta("w402_probe",{"before_floor":observer_prior_floor,
		"incoming_y":observer_incoming_y,"previous_normal_y":observer_prior_floor_y,
		"after_move_floor":is_on_floor(),"after_move_wall":is_on_wall(),"slide_count":get_slide_collision_count(),
		"snap_length":observer_snap,"popped":popped})
	floor_snap_length=snap
'''
assert fn.count(old)==1
a.target.write_text('extends "res://scripts/rider.gd"\n\nfunc _physics_process(delta: float) -> void:\n'+fn.replace(old,new))
