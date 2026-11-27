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
