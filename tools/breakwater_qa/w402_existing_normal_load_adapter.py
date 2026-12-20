"""Adapt existing isolated E03 normal-load variant to the typed W402 test interface only."""
import hashlib
from pathlib import Path

stock=Path('scripts/rider.gd').read_bytes()
assert hashlib.sha256(stock).hexdigest()=='2eff883e5260c981266b8da6756f7c2a61a28a412431473b661b13d5ff737407'
candidate=Path('tests/diagnostics/e03_normal_load_candidate.gd').read_text()
heading='func _physics_process(delta: float) -> void:\n'
method=candidate.split(heading,1)[1].split('\nfunc ',1)[0]
assert method.count('normal_load_shallow_witness')==2 and method.count('move_and_slide()')==1
Path('tests/diagnostics/w402_normal_load_generated.gd').write_text('extends "res://scripts/rider.gd"\n\n'+heading+method)
