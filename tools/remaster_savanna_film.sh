#!/bin/sh
# Supply the two --grounded capture directories, old then new.
set -eu
old=${1:?baseline frames}
new=${2:?new frames}
work=$(mktemp -d)
trap 'rm -f "$work"/sav-*.mp4 "$work"/sav-list.txt && rmdir "$work"' EXIT
: >$work/sav-list.txt
for species in lion giraffe zebra;do
 for clip in idle walk eat rest run;do
 case $clip in idle|rest) n=49;; run) n=17;; *) n=25;; esac
 key=${species}_${clip}
 ffmpeg -loglevel error -y -framerate 288/$n -i "$old/${key}_%02d.png" -framerate 288/$n -i "$new/${key}_%02d.png" -filter_complex "[0:v][1:v]hstack,pad=768:270:0:30:0x11292b,drawtext=text='da4dbda  /  $species  /  $clip':x=12:y=6:fontsize=16:fontcolor=white,drawtext=text='V2 WIP  /  $species  /  $clip':x=396:y=6:fontsize=16:fontcolor=white,fps=24" -pix_fmt yuv420p -threads 1 -crf 16 $work/sav-$key.mp4
 echo "file $work/sav-$key.mp4" >>$work/sav-list.txt
 done
done
file=docs/remaster/savanna/compare.mp4
ffmpeg -loglevel error -y -f concat -safe 0 -i $work/sav-list.txt -c copy -movflags faststart $file
ffmpeg -loglevel error -y -i $file -vf 'select=eq(mod(n\,165)\,0)+eq(mod(n\,165)\,55)+eq(mod(n\,165)\,80)+eq(mod(n\,165)\,110)+eq(mod(n\,165)\,155),scale=384:-2,tile=5x3' -frames:v 1 docs/remaster/savanna/preview.png
ffprobe -loglevel error -show_entries stream=duration,nb_frames $file
