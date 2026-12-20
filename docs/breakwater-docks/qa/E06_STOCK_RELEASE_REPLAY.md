# E06 workshop stock-only release replay

The mounted workshop scene and stock rider source are unchanged. This replay isolates the stock control from the historical diagnostic that runs stock and the optional rolling-contact helper. Both replay arms leave `rolling_contact_surface` unset. It does not test the proposed normal-gravity candidate or approve riding on the closed workshop road.

At fixed 60 Hz the gate inputs exercise eight mounted ollies, at survey s16 and s29, offsets −1.25 and +1.25 m, both directions. The genuine drop is a separate two-slab test in the same process, not a natural E06 gap; the slabs share a collider owner so ownership changes cannot account for release.

From an already imported disposable checkout of `f9239a491c8d6c6ee834f0c526c1433c5ec0d471`, with official Godot 4.8.stable.official.6b1d9928d:

```sh
b=tests/breakwater_r74_rolling_contact_negative_gate.gd
f=tests/diagnostics/e06_stock_release_replay.gd
sed -e 's/origin,side,direction,true)/origin,side,direction,false)/' \
    -e 's/await drop(ledge,true)/await drop(ledge,false)/' "$b" > "$f"
godot --headless --disable-render-loop --fixed-fps 60 --path . \
    -s "$f" -- --e06-workshop
```

The stock-only gate exited 0. All eight jumps landed with exactly 59 airborne ticks; the separate drop landed on the lower slab after 11 airborne ticks. Both stock repetitions of every trajectory matched byte-for-byte. The whole decoded result matched `negative_controls` in [the prior E06 observations](e06-contact-observations.json). SHA-256 of the `E06_NEGATIVE_CONTROLS ` marker line excluding its newline: `cf9be2b93d101c3ae3ac811f760eba74781d1937167ae6ae9ae3d98af5e92714`.

Remove the generated test copy when finished; no source or settings changes are needed.
