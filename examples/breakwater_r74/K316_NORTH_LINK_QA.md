# K3-16 North Link, closed QA

Open **BreakwaterR74K316NorthQAPreview.tscn** directly. This inherits the
existing R7.4 K3-16 construction scene and changes no live map selection.
The main 3.5 m wide paved route keeps X −230 from Z 168 to 217.5:
**12 new connected metres, 49.5 m total**. The new north tip stops before
the planned bend at Z 167.5, west of the original H03 excavation edge.

- Retains the 37.5 m old path plane exactly on the south side of Z 180.
  The two large north triangles pass through the R7.1 source heights
  +0.813133 m at Z 168 and +0.805124 m at Z 180. Approximate southward fall
  is 0.06674%, west crossfall 1.5%, and maximum north grade deviation from
  recorded intermediate source samples 0.703 mm. Finished drainage and
  accessibility suitability are not certified.
- Replaces (does not stack on) the old end cap and extends the exact cut
  south-to-north through Z 166.75. No changes inside the hero pit. The
  visible physical guard extends to the new taper. HA-H03-1/2 and
  independent pit transitions are still unopened, not treated as crossings.
- Footprint screening against R7.1 items finds only K3-16 and zero-area
  boundary contact with H03. Old K3-16 scene, E01, H07 and global movement
  remain unchanged.

## Test

    godot --headless --path . --disable-render-loop -s tests/breakwater_r74_k316_north_geometry_gate.gd

Headless geometry passed 6,917 checks including 6,014 dense columns
and 90 direct old-terminus weld checks. Worst new weld sample difference
across Z 180 was 0.0024 mm and all outer seam samples <=0.146 mm.
The independent 18-trial native rider envelope passed with no ground losses
and no missing visible-wheel support rays. A wider diagnostic at
different northbound starts exposed isolated sub-1 mm capsule floor flags;
keep the new section as closed QA. No release, real device, public access,
or complete excavation claims.
