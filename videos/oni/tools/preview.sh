#!/bin/sh
# The whole film from the drafts, with its music, as a light 720p preview: tools/preview.sh OUT.mp4   (after . ./env.sh)
set -e
for n in 0 1 2 3 4 5; do echo "file '$PWD/out/draft/act$n.mp4'"; done > out/draft/acts.txt
python3 film_score.py bed out/score
ffmpeg -y -v error -f concat -safe 0 -i out/draft/acts.txt -i out/score/bed.wav -filter_complex "[0:a]aresample=async=1:min_hard_comp=0.003:first_pts=0,asplit=2[v][k];[1:a]volume=0.5dB[b];[b][k]sidechaincompress=threshold=0.02:ratio=2:attack=40:release=600[bd];[v][bd]amix=inputs=2:normalize=0:duration=first,alimiter=limit=0.89:level=false[a];[0:v]scale=1280:-2:flags=lanczos[p]" -map "[p]" -map "[a]" -c:v libx264 -preset faster -crf 24 -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart "$1"
echo previewed
