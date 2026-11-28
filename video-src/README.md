# Filewise promo video

`index.html` is the whole video as one animated page (1920×1080, 28.5 s). Open it in a
browser to watch it live; add `?t=12.5` to the address to freeze on a moment.

To make both videos (needs ffmpeg):

```sh
cd video-src && ./make.sh            # optional: ./make.sh path/to/music.mp3
```

That renders the frames (`render.swift`), writes `.build/filewise-promo.mp4` (silent, for the
website), synthesises the sound effects from the `CUES` list in `index.html` (`sfx.swift`:
tick, pop, ting, whoosh, trash, restore, click, impact, scan; all generated, nothing to
license), and mixes them with the music into `.build/filewise-promo-music.mp4`.

`assets/` holds the app screenshots and demo photos it uses (made-up "My Files" folder).

## Music

"Minimal Tech" by Paul Yudin, from Pixabay (`paulyudin-minimal-tech-151890.mp3`, kept in
Downloads, not in this repo). It runs at 126.15 BPM (measured with the promo-video skill's beats.py). Starting it 0.12 s in
puts its beats at `B(n) = 0.98 + 0.4756 n` seconds, which is the grid every cut and pop in `index.html` uses,
and its first energy lift on the Clean Up scene (`B(32)`). The mix is set to -14 LUFS for
social apps. The website uses the silent version (browsers autoplay only muted video).
