#!/bin/bash
# Full-quality render of every act into out/final, 4 at a time; acts already finished are skipped,
# so it can be started again after a stop.   bash tools/final_render.sh
cd "$(dirname "$0")/.." || exit 1
K=/home/user/schoolmaroc/.claude/skills/paper-explainer-video/scripts
export VOX_PROJECT=$PWD VOX_LANG=fr VOX_LOOK=aquarelle PYTHONPATH=$K:$PWD VOX_CRF=12 VOX_PRESET=medium VOX_ABR=320k
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1
one() {
  n=$1; o=out/final/act$n.mp4
  [ -s "$o" ] && exit 0
  mkdir -p out/final/_part
  python3 - "$n" > out/final/_part/act$n.log 2>&1 <<'P' && mv out/final/_part/act$n.mp4 "$o" && echo "$(date +%H:%M) act $n" >> out/final/done.txt || echo "FAILED act $n" >> out/final/done.txt
import sys, importlib, vox
n = sys.argv[1]; m = importlib.import_module('act' + n)
vox.render_video(m.frame, m.END, m.CLIPS, f'out/final/_part/act{n}.mp4', f'out/final/_work_act{n}')
P
}
export -f one
rm -f out/final/done.txt
seq 0 30 | xargs -P 4 -I{} bash -c 'one {}'
echo ALL >> out/final/done.txt
