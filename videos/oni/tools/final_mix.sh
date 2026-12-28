#!/bin/sh
# Joins out/final/act0..5.mp4 without encoding the picture again, with the score at the approved level: out/final/film.mp4
set -e
for n in 0 1 2 3 4 5; do echo "file '$PWD/out/final/act$n.mp4'"; done > out/final/acts.txt
python3 film_score.py bed out/score
ffmpeg -y -v error -f concat -safe 0 -i out/final/acts.txt -i out/score/bed.wav -filter_complex "[0:a]aresample=async=1:min_hard_comp=0.003:first_pts=0,asplit=2[v][k];[1:a]volume=0.5dB[b];[b][k]sidechaincompress=threshold=0.02:ratio=2:attack=40:release=600[bd];[v][bd]amix=inputs=2:normalize=0:duration=first,alimiter=limit=0.89:level=false,asplit=2[a][s]" \
  -map 0:v -map "[a]" -c:v copy -c:a aac -b:a 320k -movflags +faststart out/final/film.mp4 -map "[s]" -c:a aac -b:a 320k out/final/film_sound.m4a
echo mixed
