#!/bin/zsh
# Builds the promo video: frames → silent MP4 (website) → sound effects → MP4 with music
# and sound effects (Instagram, WhatsApp). Needs ffmpeg and the Swift compiler.
# Usage: ./make.sh [music.mp3]   (default: ~/Downloads/paulyudin-minimal-tech-151890.mp3)
set -e
cd "${0:A:h}"
music=${1:-~/Downloads/paulyudin-minimal-tech-151890.mp3}
sdk=(); [[ -d /Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk ]] && sdk=(-sdk /Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk)
mkdir -p .build
swiftc -O -parse-as-library "${sdk[@]}" "$PWD/render.swift" -o .build/render
swiftc -O "${sdk[@]}" "$PWD/sfx.swift" -o .build/sfx

rm -rf .build/frames
.build/render .build/frames 30
.build/render .build cues
ffmpeg -v error -y -framerate 30 -i .build/frames/f%05d.png -c:v libx264 -preset slow -crf 18 \
       -pix_fmt yuv420p -movflags +faststart .build/filewise-promo.mp4
.build/sfx .build/cues.json .build/sfx.wav

# The music starts 0.12 s in, so its beats line up with the cuts (see B() in index.html).
ffmpeg -v error -y -i .build/filewise-promo.mp4 -i "$music" -i .build/sfx.wav -filter_complex "
  [1:a]adelay=120|120,atrim=0:28.5,asetpts=N/SR/TB,afade=t=in:st=0.12:d=0.4,afade=t=out:st=25.8:d=2.7,volume=0.75,aresample=48000[m];
  [2:a]aresample=48000,volume=2.2[s];
  [m][s]amix=inputs=2:normalize=0,loudnorm=I=-14:TP=-1.5:LRA=11,aresample=48000[a]" \
  -map 0:v -map "[a]" -c:v copy -c:a aac -b:a 192k -shortest -movflags +faststart .build/filewise-promo-music.mp4
echo "Made .build/filewise-promo.mp4 (silent, website) and .build/filewise-promo-music.mp4 (music + effects)"
