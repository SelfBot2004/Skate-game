"""Screen actual relocated W402 macro retention, without editing game geometry."""
import argparse
import base64
import hashlib
import json
from pathlib import Path
import zlib

import w402_east_physical_conforming_screen as conforming


def run(native, deck, mouth):
    raw=zlib.decompress(base64.b85decode(native['payload']))
    assert len(raw)==native['bytes'] and hashlib.sha256(raw).hexdigest()==native['sha256']
    faces=deck['triangles']
    def old(keys):
        return conforming.union([
            conforming.from_xyz([vert['xyz'] for vert in face['v']])
            for key in keys for face in faces[key]])
    conforming.source_projection=old
    return conforming.run(json.loads(raw),mouth)


if __name__=='__main__':
    cli=argparse.ArgumentParser(description=__doc__)
    for key in ('native','deck','mouth'):
        cli.add_argument(key,type=Path)
    a=cli.parse_args()
    report=run(*(json.loads(getattr(a,k).read_text()) for k in ('native','deck','mouth')))
    print(json.dumps(report,indent=2))
    raise SystemExit(int(not report['strict_projection']))
