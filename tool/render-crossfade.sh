#!/usr/bin/env bash
set -euo pipefail

die() {
  echo "render-crossfade: $*" >&2
  exit 1
}

usage() {
  cat <<'EOF'
Usage: tool/render-crossfade.sh <clip-a> <clip-b> <output.mp4> [fade-seconds] [fps] [lut-file]

Pre-renders a 1920x1080 H.264 crossfade between two clips. Both inputs are
scaled and padded to the target, normalized to 24fps, and joined with
FFmpeg xfade. Audio is joined with acrossfade when both clips have audio.

This is the video-clip-editor style offline transition. The result is one
stream, so high-resolution or 4K sources do not need two live decoders.

The fade is clamped to half of the shorter clip. Source files are never
modified.
EOF
}

[[ $# -ge 3 ]] || {
  usage
  exit 1
}

command -v ffmpeg >/dev/null 2>&1 || die "ffmpeg is not on PATH."
command -v ffprobe >/dev/null 2>&1 || die "ffprobe is not on PATH."

a="$1"
b="$2"
output="$3"
fade="${4:-1.5}"
width=1920
height=1080
fps="${5:-24}"
lut="${6:-}"

[[ -f "$a" ]] || die "missing file: $a"
if ! [[ "$fps" =~ ^[0-9]+$ ]] || (( fps <= 0 )); then
  die "fps must be a positive integer."
fi
[[ -f "$b" ]] || die "missing file: $b"
if [[ -n "$lut" ]]; then
  [[ -f "$lut" ]] || die "missing LUT: $lut"
fi
[[ "$output" != "$a" && "$output" != "$b" ]] || die "output must not overwrite an input."

duration() {
  ffprobe -v error -show_entries format=duration \
    -of default=noprint_wrappers=1:nokey=1 "$1" | head -n 1
}

has_audio() {
  [[ -n "$(ffprobe -v error -select_streams a:0 \
    -show_entries stream=index -of csv=p=0 "$1" | head -n 1)" ]]
}

duration_a="$(duration "$a")"
duration_b="$(duration "$b")"
[[ -n "$duration_a" && -n "$duration_b" ]] || die "could not read clip durations."

fade="$(awk -v f="$fade" -v a="$duration_a" -v b="$duration_b" 'BEGIN {
  limit = (a < b ? a : b) / 2;
  if (f > limit) f = limit;
  if (f < 0) f = 0;
  printf "%.3f", f;
}')"
offset="$(awk -v a="$duration_a" -v f="$fade" 'BEGIN { printf "%.3f", a - f }')"

scale_chain="scale=${width}:${height}:force_original_aspect_ratio=decrease:flags=lanczos,pad=${width}:${height}:(ow-iw)/2:(oh-ih)/2:color=black,setsar=1,fps=${fps},settb=AVTB"
if [[ -n "$lut" ]]; then
  scale_chain="${scale_chain},lut3d=file=${lut}"
fi

filters="[0:v]${scale_chain}[v0];[1:v]${scale_chain}[v1];[v0][v1]xfade=transition=fade:duration=${fade}:offset=${offset},format=yuv420p[v]"

audio_a=0
audio_b=0
has_audio "$a" && audio_a=1
has_audio "$b" && audio_b=1

map_audio=()
if (( audio_a == 1 && audio_b == 1 )); then
  filters+=";[0:a]aresample=async=1,asetpts=PTS-STARTPTS[a0];[1:a]aresample=async=1,asetpts=PTS-STARTPTS[a1];[a0][a1]acrossfade=d=${fade}:c1=tri:c2=tri[a]"
  map_audio=(-map "[a]" -c:a aac -b:a 160k -ar 48000 -ac 2)
fi

ffmpeg -hide_banner -y -i "$a" -i "$b" \
  -filter_complex "$filters" \
  -map "[v]" "${map_audio[@]}" \
  -r "$fps" -c:v libx264 -preset medium -profile:v high -level 4.0 \
  -b:v 6M -maxrate 8M -bufsize 12M -g $((fps * 2)) -pix_fmt yuv420p \
  -movflags +faststart \
  "$output"

echo "render-crossfade: wrote $output (${fade}s fade, ${width}x${height} ${fps}fps, lut=${lut:-none})"
