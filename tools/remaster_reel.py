"""Join unretouched Godot frames at 12 equal phases per clip. Requires FFmpeg."""
import csv
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory

before, after, output = map(Path, sys.argv[1:])
with (after / "clips.csv").open() as stream:
    clips = list(csv.DictReader(stream))
assert len(clips) == 460 and len({r['species'] for r in clips}) == 115
with TemporaryDirectory() as tmp:
    folder = Path(tmp)
    captions = []
    for sec, row in enumerate(clips):
        name = row["species"] + "  /  " + row["clip"]
        captions.append(f"{sec+1}\n00:{sec//60:02}:{sec%60:02},000 --> 00:{(sec+1)//60:02}:{(sec+1)%60:02},000\n{name}\n")
        for src, prefix in [(before, 'old'), (after, 'new')]:
            for phase in range(12):
                frame = src / f"{row['species']}_{row['clip']}_{phase:02}.png"
                (folder / f"{prefix}{sec*12+phase:05}.png").symlink_to(frame.resolve(strict=True))
    (folder / "names.srt").write_text("\n".join(captions))
    subprocess.run(["ffmpeg","-loglevel","error","-y","-threads","1","-framerate","12","-i","old%05d.png",
                    "-threads","1","-framerate","12","-i","new%05d.png","-filter_complex_threads","1",
                    "-filter_complex", "[0:v][1:v]hstack,pad=768:300:0:28:0x11292b,drawtext=text='V1.6':x=14:y=6:fontsize=15:fontcolor=white,drawtext=text='V2 WIP':x=398:y=6:fontsize=15:fontcolor=white,subtitles=names.srt:force_style='FontSize=17,MarginV=4'",
                    "-pix_fmt","yuv420p","-c:v","libx264","-preset","veryfast","-crf","18","-threads","2","-movflags","+faststart",str(output.resolve())],cwd=folder,check=True)
