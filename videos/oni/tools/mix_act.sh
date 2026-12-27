#!/bin/sh
# One act with its music, the music about 16 dB under the voice: tools/mix_act.sh IN.mp4 BED.wav OUT.mp4
ffmpeg -y -v error -i "$1" -i "$2" -filter_complex "[0:a]aresample=async=1:min_hard_comp=0.003:first_pts=0,asplit=2[v][k];[1:a]volume=${BED_DB:-0.5}dB[b];[b][k]sidechaincompress=threshold=0.02:ratio=${DUCK:-2}:attack=40:release=600[bd];[bd]asplit=2[bd1][bd2];[v][bd1]amix=inputs=2:normalize=0:duration=first,alimiter=limit=0.89:level=false[a]" -map 0:v -map "[a]" -c:v copy -c:a aac -b:a 256k -movflags +faststart "$3" -map "[bd2]" "${3%.mp4}_bed.wav"
