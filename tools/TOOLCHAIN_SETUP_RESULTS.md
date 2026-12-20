# Breakwater R7.4 toolchain setup: first cloud pass
Verified against `6cdb3af598ec461c0600d48ab7b1e5fee80c98a2` on Debian 13 x86-64, 2026-12-20 UTC. The game, production map and export settings were not changed. No APK or physical Android test.

- **Blender 4.3.2:** enabled the packaged Node Wrangler (reports 3.55) in an isolated Blender profile and verified two node operators remained registered after restart. The official registry exposed matching Blender 4.3.2 package records for F2, LoopTools and Bool Tool; archive downloads returned HTTP 403 and none were installed.
- **Godot 4.8:** official MIT Debug Draw 3D 1.7.3 archive verified against its upstream SHA-256. Isolated Compatibility test project opened with exit 0 and registered the native singleton; `draw_line` ran successfully. This is API/desktop smoke evidence, not rendered pixel or Android validation. No project dependency added.
- **gltfpack 1.3:** Linux CLI verified against the official MIT release digest. Test crate: 141,080 → 133,288 bytes with `-noq -kn -km -ke`; Godot imported one mesh, one surface and 1,538 triangles. The smaller default result (82,632 bytes) was rejected by Godot 4.8 because it required `KHR_mesh_quantization`. Do not bulk-convert. Verify materials, transforms, bounds and render parity before replacing any model, and keep skate collision independent.
- **QA:** ran production discovery with both Python interpreters; system Python already exposes GDAL bindings, NumPy and SciPy. The Python suite passed 51 tests. The native N04 standalone asphalt/closure fixture passed 11,203 checks. Full combined CP22 gate timed out after 75 seconds without a result; no blanket native pass claimed. ADB and Android SDK command-line tools were not found on PATH. No physical A15 evidence.

Package evidence: [toolchain setup lock](toolchain-setup-lock.json). Reuse the official archive checksums with [the setup quickstart](SETUP_QUICKSTART.md). Next: resolve official registry downloads, apply Debug Draw 3D in an opt-in stock-rider contact fixture, and test asset visual parity before selecting any optimisation for production. No cost incurred.

## Second setup pass
- The exact Godot 4.8.stable export-template archive is cached in the cloud. Its full 1,351,038,273 bytes and publisher SHA-256 matched; the embedded version is 4.8.stable and both Android template entries are present. The archive was not extracted or activated globally. No SDK/NDK was found in the checked locations; no Android export or device test.
- The official Khronos Validator npm package was staged and checked against its registry integrity digest. Both input and optimised crate GLBs reported zero errors and warnings. This does not establish visual parity.
- Phantom Camera 0.12.1.1 reached the exact target position in an isolated desktop Compatibility test after its initial tween. The package was pinned to the upstream commit and kept out of the game. No collision, render or Android claim.
- The Blender registry tests still returned 403 for F2, LoopTools and Bool Tool. No fallback package was installed. Bundled Node Wrangler remains available.
- The new asset intake CLI passed three tests and is the approval step for new staged assets only. Existing game assets and exporters were not modified.

## Extra download pass
Eight free tools are cached off-repo: Ucupaint and Texel Density Checker release packages; UniV and ND pinned Blender sources; Godot State Charts and ProtonScatter pinned sources; the official LimboAI 1.9.0 GDExtension package built for Godot 4.8; and KTX-Software 4.4.2. See the lock's `extra_downloads` entries for official URLs, exact versions/commits, licence evidence and integrity checks. Source archive digests are locally computed for the specified upstream commits rather than publisher-supplied release digests. ProtonScatter is a source candidate only; its Compatibility/Android behavior is unverified.

Only KTX was executed in this pass, in isolation: it generated and validated a synthetic 16×16 KTX2 with five mip levels. The other seven are staged, not installed or enabled. F2, LoopTools and Bool Tool remain unstaged. No game dependencies, changes to playable assets, APK or spending.

## Blender shortlist expansion
Twenty-two more downloads were verified for the separate Blender cache: nineteen official Registry packages, two author commit-pinned source archives (UV Squares and Sverchok), and one official Mesh Align Plus release candidate. The [Blender extension cache lock](blender/EXTENSION_CACHE_LOCK.json) records the full list, URLs, version pins and checksums. Earlier F2, LoopTools and Bool Tool archive failures resolved on the official registry and all three are now cached. Source and release-candidate entries are not production approvals. The 22 downloads were not installed or enabled.

Bundled Rigify 0.6.10 registered successfully in a throwaway headless Blender session, so no duplicate download was needed. Copy Global Transform was already present. The current CAD Sketcher stable Linux package declares Blender 5.0 or newer; the development host remains Blender 4.3.2. No engine upgrade, game dependency, phone install or cost.
