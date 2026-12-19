# Closed weighbridge, detailed construction review
Open `review/BreakwaterWeighbridgeDetailReview.tscn` in Godot 4.8 and use
**B10 Close** and **Y08 Detail**. The eleven previous review stops remain.
There is still no entry in the live game or playable map picker.

Six coordinated original detail kits are installed in the CP17 child scene:
1. B10 paired closed glazed panes, cream frame/seals, aluminium blind,
   sill, closed transfer tray/cabinet and intercom. The visual jamb is
   split to see the room; the original physical wall and locked door stay.
2. B10 mono-pitch roof standing seams, coated eaves, bracketed gutter and
   two capped downpipes. They do not represent working drainage.
3. B10 dispatch interior with draft worktop, inactive readout, keyboard,
   printer, docket, chair, records, staff WC partition and light diffusers.
   It adds no interior collision or access. Equipment stays behind the
   frontage and off the held staff entrance.
4. B10 north service access panel, slatted grille and identification plate.
   This kit adds no structural collision and does not affect PC37.
5. Y08 isolated cabinet, sealed junction case, enclosed cable duct, chest
   and two corner blocks in the side strip. Native collision is limited to
   these original hardware pieces. Nothing sits in the checked straight lane.
6. Y08 inactive deck surface with flush access plates, fasteners, seams,
   skirt and repairs. Shader only: true deck triangles remain untouched.

No new imported third-party assets were required this pass. The inherited
supplied Tevy CC0 process mast and credited materials are still in place.
Original authored detail is intentionally not counted by screws or tiny
mesh parts as though each were a standalone placed asset.

PC37, N02, B10 entry and freight operation stay held. Neither the runtime
GPU look nor Android performance was measured. Offline previews use exported
Godot meshes but approximate materials/glazing/lighting; deck shader microdetail
is not represented in them.
