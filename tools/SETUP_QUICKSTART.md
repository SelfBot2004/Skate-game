# Setup quickstart
Run from repository root on the actual development host (Python 3.9+).
```sh
python3 tools/breakwater_qa/production_preflight.py
python3 tools/stage_plugin_downloads.py --catalog > setup-catalog.json
```
Review official release metadata, actual OS/CPU, Blender/Godot version, Android ABI and license. Select only compatible free assets. Example selection schema (placeholders, not a real download):
```json
[{"repo":"zeux/meshoptimizer","tag":"REPLACE","name":"REPLACE","compatibility_reviewed":true,"license_reviewed":true,"license":"MIT","sha256":"REPLACE_WITH_TRUSTED_DIGEST"}]
```
Save reviewed selection outside tracked source and run:
```sh
python3 tools/stage_plugin_downloads.py --selection setup-selection.json
```
Cache defaults to ~/.cache/skatelab/setup. The lock records staged packages for the current selection. No automatic extraction or execution. Inspect archives and license notices before installation. If release digest is absent, obtain trusted upstream checksum or hold package.
Blender: use installed Blender's official extension registry CLI (inspect blender --command extension --help), resolve exact compatible IDs from tools/plugin_setup_sources.json and install through registry. Do not guess IDs. External Python tools: use isolated venv and pinned compatible wheels; pip download before installation. Godot native plugins: verify editor and Android ABI binaries. See PLUGIN_DOWNLOADS.md and BREAKWATER_TOOLCHAIN_OVERRIDE.md for remaining tools. Do not install redundant terrain/road/physics tools. Keep setup cache and generated selection/catalog outside commits.
Status: utility committed, not executed; no downloaded binaries, verified licenses or installation claimed.

First cloud pass: [verified setup results and package lock](TOOLCHAIN_SETUP_RESULTS.md).
