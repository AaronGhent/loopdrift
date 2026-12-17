#!/usr/bin/env bash
set -euo pipefail

die() {
  echo "transcode-1080p: $*" >&2
  exit 1
}

usage() {
  cat <<'EOF'
Usage: tool/transcode-1080p.sh <input-file-or-directory> [output]

Creates 1920x1080 H.264 High playback copies with AAC audio.
For a directory, writes to <input>/1080p unless an output directory is given.
The source files are never modified.

HDR sources need an FFmpeg build with zscale. This build will stop with an
error instead of producing washed-out colors.
EOF
}

[[ $# -ge 1 ]] || {
  usage
  exit 1
}

command -v ffmpeg >/dev/null 2>&1 || die "ffmpeg is not on PATH."
command -v ffprobe >/dev/null 2>&1 || die "ffprobe is not on PATH."

input="$1"
output="${2:-}"

if [[ -d "$input" ]]; then
  outdir="${output:-$input/1080p}"
  mkdir -p "$outdir"
  shopt -s nullglob
  found=0
  for file in "$input"/*.{mp4,m4v,mkv,webm,mov,avi}; do
    found=1
    base="$(basename "${file%.*}")"
    "$0" "$file" "$outdir/$base.1080p.mp4"
  done
  (( found == 1 )) || die "no video files in $input"
  exit 0
fi

[[ -f "$input" ]] || die "missing file: $input"

if [[ -z "$output" ]]; then
  directory="$(dirname "$input")"
  base="$(basename "${input%.*}")"
  output="$directory/$base.1080p.mp4"
fi

[[ "$output" != "$input" ]] || die "output must not overwrite the input."

probe() {
  ffprobe -v error -select_streams v:0 \
    -show_entries "stream=$1" -of default=noprint_wrappers=1:nokey=1 "$input" |
    head -n 1
}

transfer="$(probe color_transfer)"
primaries="$(probe color_primaries)"

is_hdr=0
if [[ "$transfer" == "smpte2084" || "$transfer" == "arib-std-b67" ]]; then
  is_hdr=1
fi
if [[ "$primaries" == "bt2020" && "$transfer" != "bt709" && "$transfer" != "smpte170m" ]]; then
  is_hdr=1
fi

filters="scale=1920:1080:force_original_aspect_ratio=decrease:flags=lanczos,pad=1920:1080:(ow-iw)/2:(oh-ih)/2:color=black,setsar=1"

if (( is_hdr == 1 )); then
  if ! ffmpeg -hide_banner -filters 2>/dev/null | grep -q ' zscale '; then
    die "HDR source needs an FFmpeg build with zscale. Re-encode to SDR first or install a full FFmpeg."
  fi
  filters="zscale=t=linear:npl=100,format=gbrpf32le,zscale=p=bt709,tonemap=tonemap=hable:desat=0,zscale=t=bt709:m=bt709:r=tv,$filters,format=yuv420p"
else
  filters="$filters,format=yuv420p"
fi

ffmpeg -hide_banner -y -i "$input" \
  -map 0:v:0 -map 0:a? \
  -vf "$filters" \
  -c:v libx264 -preset medium -profile:v high -level 4.0 \
  -b:v 6M -maxrate 8M -bufsize 12M -g 48 \
  -pix_fmt yuv420p \
  -c:a aac -b:a 160k -ar 48000 -ac 2 \
  -movflags +faststart \
  "$output"

echo "transcode-1080p: wrote $output"
