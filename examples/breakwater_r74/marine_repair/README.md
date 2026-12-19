# Y44 Marine Repair Terrace
On Y44 south of the closed graving dock (Y43/H03D), a RIB sits hauled out on two timber-and-steel cribs with keel bearing pads. A welding trolley, gear cart, spare crate and open tool chest occupy an offset service strip. The planned working apron remains clear of display pieces.

Instance MarineRepairTerrace.tscn at identity. MarineRepairTerraceQA.tscn is the opt-in standalone entry based on Pass 3. No launch/boarding interaction, usable boat, new terrain, lights, default changes or new access. Static supports and hull sections keep solids local to equipment.

Run Godot's editor import, then:
    godot --headless --disable-render-loop --fixed-fps 60 --path . -s tests/marine_repair_terrace_gate.gd > /tmp/y44-native.log
    /usr/bin/python3 tools/breakwater_qa/marine_repair_terrace_audit.py /tmp/y44-native.log
Source and licensing: [Y44 credits](../../../art/bd04/quayside/Y44-MARINE-REPAIR-CREDITS.md).
