#!/bin/bash
# Joins out/final/act0..30.mp4, lays the score (film_score.py) under the voice and writes out/final/film.mp4.
# The picture is copied. The bed sits about 15 dB under the voice, and dips a little while it speaks; the chapter
# cards' own music plays at full level (no voice there).      bash tools/final_mix.sh [FILM BED CARDS OUT]
# aresample fills the few ms missing at the end of each act: without it the voice runs 0.3 s early by the end.
set -e
cd "$(dirname "$0")/.."
B=${2:-out/score/bed.wav}; C=${3:-out/score/cards.wav}; O=${4:-out/final/film.mp4}
if [ -n "$1" ]; then IN=(-i "$1"); else        # the acts are joined on the fly: no second full-size file on the disk
  for n in $(seq 0 30); do echo "file '$PWD/out/final/act$n.mp4'"; done > out/final/acts.txt
  IN=(-f concat -safe 0 -i out/final/acts.txt)
fi
ffmpeg -y -v error "${IN[@]}" -i "$B" -i "$C" -filter_complex "[0:a]aresample=async=1:min_hard_comp=0.003:first_pts=0,asplit=2[v][k];[1:a]volume=-1.5dB[b];[b][k]sidechaincompress=threshold=0.02:ratio=3:attack=40:release=600[bd];[v][bd][2:a]amix=inputs=3:normalize=0:duration=first,alimiter=limit=0.89:level=false[a]" \
  -map 0:v -map "[a]" -c:v copy -c:a aac -b:a 320k -movflags +faststart "$O"
