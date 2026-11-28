# Filewise promo video

`index.html` is the whole video as one animated page (1920×1080, 28.5 s). Open it in a
browser to watch it live; add `?t=12.5` to the address to freeze on a moment.

To make the MP4 (needs ffmpeg):

```sh
cd video-src
swiftc -O -parse-as-library "$PWD/render.swift" -o .build/render
.build/render .build/frames 30
ffmpeg -framerate 30 -i .build/frames/f%05d.png -c:v libx264 -preset slow -crf 18 \
       -pix_fmt yuv420p -movflags +faststart .build/filewise-promo.mp4
```

`assets/` holds the app screenshots and demo photos it uses (made-up "My Files" folder).

## Music version (for Instagram and WhatsApp)

Music: "Minimal Tech" by Paul Yudin, from Pixabay (file `paulyudin-minimal-tech-151890.mp3`,
kept in Downloads, not in this repo). It runs at 125 BPM; starting it 0.6 s in puts its
first energy lift (song 15.6 s) on the "Moved to Trash." scene at 16.2 s.

```sh
ffmpeg -i .build/filewise-promo.mp4 -i ~/Downloads/paulyudin-minimal-tech-151890.mp3 \
  -filter_complex "[1:a]adelay=600|600,atrim=0:28.5,asetpts=N/SR/TB,afade=t=in:st=0.6:d=0.4,afade=t=out:st=25.3:d=3.2,loudnorm=I=-14:TP=-1.5:LRA=11,aresample=48000[a]" \
  -map 0:v -map "[a]" -c:v copy -c:a aac -b:a 192k -shortest -movflags +faststart .build/filewise-promo-music.mp4
```

The website uses the silent version (browsers autoplay only muted video).
