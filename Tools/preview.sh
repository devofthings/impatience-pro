#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p Build/frames Release
xcrun swiftc -O Source/{Drawing,Effects,Motion,Robot,Sound}.swift Tools/Render.swift -o Build/render
Build/render movie
ffmpeg -v error -y -framerate 60 -i 'Build/frames/%d.png' -i Build/effects.wav \
    -i Source/Voices/es-ES-vamos-1.wav -i Source/Voices/de-DE-los-jetzt-1.wav \
    -i Source/Voices/ar-yallah-1.wav -i Source/Voices/it-IT-dai-1.wav -i Source/Voices/nl-NL-kom-op-1.wav \
    -filter_complex "[2:a]adelay=3700[es];[3:a]adelay=5400[de];[4:a]adelay=7100[ar];[5:a]adelay=8800[it];[6:a]adelay=10500[nl];[1:a][es][de][ar][it][nl]amix=inputs=6:duration=first:normalize=0,alimiter=limit=0.90:latency=1:level=0[a]" \
    -map '0:v' -map '[a]' -c:v libx264 -threads 4 -preset fast -crf 17 -pix_fmt yuv420p -movflags +faststart -c:a aac -b:a 160k 'Release/Impatience Pro Demo.mp4'
ffprobe -v error -show_entries stream=codec_name,width,height,r_frame_rate,duration,nb_frames -of default=noprint_wrappers=1 'Release/Impatience Pro Demo.mp4'
ffmpeg -i 'Release/Impatience Pro Demo.mp4' -af 'volumedetect' -f null - 2>&1 | grep -E 'max_volume|mean_volume'
ffmpeg -v error -i 'Release/Impatience Pro Demo.mp4' -vf "select='eq(n,43)+eq(n,267)+eq(n,367)+eq(n,469)+eq(n,570)+eq(n,671)',scale=360:280,tile=3x2" -frames:v 1 -y Build/stills.png
