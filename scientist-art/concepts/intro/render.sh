#!/usr/bin/env bash
set -eu -o pipefail
cd "$(dirname "$0")"
src="$PWD"
work=$(mktemp -d)
trap 'rm -f "$work"/{bg,logo,menu,frames}; rmdir "$work"' EXIT
cd "$work"
for pair in entrance-v1:bg title-v1:logo menu-v1:menu; do
 ffmpeg -v error -i "$src/${pair%:*}.png" -pix_fmt rgba -f rawvideo "${pair#*:}"
done
g++ -std=c++17 -O3 -fopenmp "$src/intro-motion.cpp" -o frames
if [[ ${1:-} == --game ]]; then
 OMP_NUM_THREADS=5 ./frames --game | ffmpeg -loglevel error -y -f rawvideo -pix_fmt rgba -s 1860x846 -framerate 30 -i - -an -c:v libtheora -q:v 9 -pix_fmt yuv420p "$src/../../../prototype/intro/entrance.ogv"
 exit 0
fi
OMP_NUM_THREADS=5 ./frames | ffmpeg -loglevel error -y -f rawvideo -pix_fmt rgba -s 1860x846 -framerate 30 -i - -an -c:v libx264 -threads 5 -preset fast -crf 14 -pix_fmt yuv420p -movflags +faststart "$src/intro-motion-v1.mp4"
