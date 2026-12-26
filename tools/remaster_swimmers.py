"""Reel of native swimming clips. Args: baseline side, current side, current front, output.mp4."""
import csv
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory


def reel(before, after, front, output, dorsal=False):
    captures = (before, after, front)
    reports = []
    for source in captures:
        with (source / "clips.csv").open() as stream:
            reports.append({(row['species'], row['clip']): row for row in csv.DictReader(stream)})
    segments = []
    with TemporaryDirectory() as temp:
        folder = Path(temp)
        for pair, current in reports[1].items():
            species, clip = pair
            if not all(name.replace('_', '').isalnum() for name in pair):
                raise ValueError(pair)
            if reports[2][pair]['duration_s'] != current['duration_s']:
                raise ValueError(f"view timing mismatch for {pair}")
            segment = folder / f"{len(segments)}.mp4"
            cmd = ["ffmpeg", "-loglevel", "error"]
            # Align the original to the new cycle. Never alter the new clip's duration.
            ticks = round(float(current['duration_s']) * 24)
            for source, report in zip(captures, reports):
                frames = int(report[pair]['frames'])
                pattern = source / f"{species}_{clip}_%02d.png"
                for i in range(frames):
                    Path(str(pattern) % i).resolve(strict=True)
                cmd.extend(["-threads", "1", "-framerate", f"{frames*24}/{ticks}", "-i", str(pattern)])
            filters = "[0:v][1:v][2:v]hstack=inputs=3,pad=1152:276:0:36:0x102728"
            angles = ("dorsal","side") if dorsal else ("side","front")
            for x, label in enumerate(["Before / phase matched", f"V2 {angles[0]} / {species}", f"V2 {angles[1]} / {clip}"]):
                filters += f",drawtext=text='{label}':x={x*384+14}:y=10:fontsize=16:fontcolor=white"
            filters += ",fps=24"
            cmd.extend(["-filter_complex_threads", "1", "-filter_complex", filters,
                        "-pix_fmt", "yuv420p", "-threads", "2", "-crf", "16", str(segment)])
            subprocess.run(cmd, check=True)
            segments.append(f"file {segment.name}\n")
        playlist = folder / "clips.txt"
        playlist.write_text(''.join(segments))
        subprocess.run(["ffmpeg", "-loglevel", "error", "-n", "-f", "concat", "-i", str(playlist),
                        "-c", "copy", "-movflags", "faststart", str(output)], check=True)


if __name__ == '__main__':
    reel(*map(Path, sys.argv[1:5]), dorsal="--dorsal" in sys.argv[5:])
