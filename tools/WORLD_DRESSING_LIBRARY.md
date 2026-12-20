# Breakwater world dressing library
Supplement the existing 315-type register; deduplicate against existing assets before acquisition. R7.4 coordinate reservations and QA holds remain authoritative.
## Asset families
- Industrial/architecture (150 suggested library entries): external pipes, ventilation ducts, electrical cabinets, extraction fans, cable trays, gas meters, ladders, loading equipment, security cameras, roof machinery, gutters, downpipes, vents, shutters, doors, structural brackets, fencing.
- Street/marine (100): drain covers, utility panels, bollards, grit bins, bus shelters, cycle racks, pedestrian barriers, utility poles, lighting, mooring ropes, chains, buoys, fenders, lifebuoys, winches, gangways, dock ladders, hose reels, marine safety equipment.
- Working-yard clutter (100): pallet stacks, cable drums, crates, skips, IBC tanks, scaffolding, toolboxes, scrap metal, barrels, spare machinery, bins, packaging.
- Materials/decals (150): tyre marks, cracks, patches, faded paint, rust, oil, grease, welding marks, salt, algae, waterlines, damp, peeling paint, damaged brick, leaves, rubbish, gravel, safety notices, warehouse numbers, warnings, original graffiti, stickers, wax marks, board scratches, worn coping, wet concrete, asphalt, cobbles, metal.
- Vegetation (50): weeds, moss, brambles, wildflowers, reeds, coastal grasses, pavement-crack plants.
- Audio (100): wind, water, gulls, machinery, ventilation, distant traffic, freight activity, surface-specific wheels, impacts, grinds, slides.
- Interactive props (50): concrete barriers, angled supports, low walls, beams, cable drums, benches, loading plates, movable ramps, rails, platforms, pallets, cones, crates.
Total suggested capacity 700 entries including existing assets and variants, not 700 mandatory new downloads.
## Sources
https://polyhaven.com/
https://ambientcg.com/
https://sketchfab.com/
https://www.blenderkit.com/
https://www.fab.com/
https://kenney.nl/assets
https://quaternius.com/
https://opengameart.org/
https://freesound.org/
https://openverse.org/
Prefer CC0 and verified commercial-use/modification/distribution terms; reject unclear, NC, ND or editorial licences. Check Fab and BlenderKit terms individually, including restrictions on redistribution of source assets in Git. No paid assets. Record source URL, author, licence, hash, dimensions, materials, LOD and collision. Use existing asset coverage ledger and FREE_ASSET_ACQUISITION.md.
## Placement system
Seeded reproducible district-specific dressing, baked where practical. Warehouses: loading equipment, ventilation, utility details; waterfront: mooring and marine weathering; service yards: freight clutter; roads: compliant infrastructure; abandoned margins: vegetation and weathering. Preserve road, footway, crossing, parking, access, service and stunt approach/landing/runout reservations. No arbitrary blocking or opening held geometry. Use spatial MultiMesh for repeated static props, shared materials, trim sheets, texture atlases and distance LOD. Separate decorative visual meshes from collision; skateable props require accurate collision and surface tags. Manually author hero spots. Validate footprints, slope, support, orientation, overlap, clearances, density, draw calls and memory. Pilot one district before scaling. Keep placement seeds and overrides in versioned data. Benchmark on Galaxy A15 5G Compatibility renderer. 
## Status
Specification only: no new models, textures, audio, placement code or downloads are included by this commit. Acquire and integrate in reviewed batches.
