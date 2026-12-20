"""Held-only guard plan for the relocated W402 wider exact owner fixture."""
import argparse,json
from pathlib import Path
import w402_east_guard_plan as schema

schema.BOXES=(
  ("StemStop",7.88,8.06,-7.50,-4.50),
  ("OuterFence",7.88,17.25,-7.50,-7.32),
  ("InnerFence",7.88,14.43,-4.68,-4.50),
  ("NearReturn",14.25,14.43,-4.68,-1.50025),
  ("FarReturn",17.07,17.25,-7.50,-1.50025),
  ("MouthStop",14.25,17.25,-1.68025,-1.50025),
)
schema.TURNS=(
  ("StemOuter",(8.50,-7.00),(7.40,-8.00),["StemStop","OuterFence"]),
  ("StemInner",(8.50,-5.00),(7.40,-4.00),["StemStop","InnerFence"]),
  ("OuterFar",(16.70,-6.90),(17.80,-8.00),["OuterFence","FarReturn"]),
  ("InnerNear",(14.98,-5.10),(13.78,-4.08),["InnerFence","NearReturn"]),
  ("NearMouth",(14.75,-2.05),(13.75,-1.00),["NearReturn","MouthStop"]),
  ("FarMouth",(16.75,-2.05),(17.75,-1.00),["FarReturn","MouthStop"]),
)

if __name__=="__main__":
    c=argparse.ArgumentParser(description=__doc__)
    c.add_argument("--audit",type=Path)
    a=c.parse_args()
    out=schema.audit(json.loads(a.audit.read_text())) if a.audit else schema.plan()
    print(json.dumps(out,indent=2))
    raise SystemExit(int(not out.get("passed", True)))
