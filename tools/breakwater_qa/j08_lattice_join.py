"""Choose disjoint exact coupons; retain the other eleven original coupons' witnesses."""
import json
import sys
from collections import Counter
from itertools import product
from pathlib import Path
from j08_macro_source_cut import area,flatten,poly

r=json.loads(Path(sys.argv[1]).read_text())
raw=json.loads(Path(sys.argv[2]).read_text())
exact={w:[int(i) for i,v in raw.items() if w in v["exact"]] for w in (76,77)}
both=sorted(set(exact[76])&set(exact[77]))
if both: chosen=[both[0]]
else:
    proj={i:poly(flatten(r["cases"][i]["face"])) for i in set(exact[76]+exact[77])}
    chosen=next(([i,j] for i,j in product(exact[76],exact[77])
                 if not area(proj[i].Intersection(proj[j]))),[])
faces=r["fixed"]+[r["cases"][i]["face"] for i in chosen]
g=[poly(flatten(t)) for t in faces]
out={"faces":faces,"chosen":chosen,"single_exact_counts":{w:len(v) for w,v in exact.items()},
     "single_hit_counts":dict(Counter(w for v in raw.values() for w in v["hit"])),
     "projected_pair_overlap_m2":sum(area(a.Intersection(b)) for i,a in enumerate(g) for b in g[i+1:])}
print(json.dumps(out,separators=(",",":")))
