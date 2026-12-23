#!/bin/bash
# Joins out/final/act0..30.mp4, lays the score (film_score.py) under the voice and writes out/final/film.mp4.
# The picture is copied. The bed sits about 15 dB under the voice, and dips a little while it speaks; the chapter
# cards' own music plays at full level (no voice there).      bash tools/final_mix.sh [FILM BED CARDS OUT]
set -e
cd "$(dirname "$0")/.."
F=${1:-out/final/full.mp4}; B=${2:-out/score/bed.wav}; C=${3:-out/score/cards.wav}; O=${4:-out/final/film.mp4}
if [ -z "$1" ]; then
  for n in $(seq 0 30); do echo "file '$PWD/out/final/act$n.mp4'"; done > out/final/acts.txt
  ffmpeg -y -v error -f concat -safe 0 -i out/final/acts.txt -c copy "$F"
fi
ffmpeg -y -v error -i "$F" -i "$B" -i "$C" -filter_complex "[0:a]asplit=2[v][k];[1:a]volume=-1.5dB[b];[b][k]sidechaincompress=threshold=0.02:ratio=3:attack=40:release=600[bd];[v][bd][2:a]amix=inputs=3:normalize=0:duration=first,alimiter=limit=0.89:level=false[a]" \
  -map 0:v -map "[a]" -c:v copy -c:a aac -b:a 320k -movflags +faststart "$O"
