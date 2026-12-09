#!/usr/bin/env bash
# Run INSIDE the booted image (VM or real PC): what video decode the system really has. Prints PASS/FAIL/INFO lines, exit 1 on FAIL.
# Docs: docs/HARDWARE.md. Software decode must work with no GPU; hardware decode is reported, never required.
bad=0
ok()   { echo "PASS $*"; }
no()   { echo "FAIL $*"; bad=1; }
info() { echo "INFO $*"; }

if command -v ffmpeg >/dev/null; then
  d=$(ffmpeg -hide_banner -decoders 2>/dev/null)
  grep -qE 'libdav1d' <<<"$d" && ok "AV1 software decoder libdav1d in ffmpeg" || no "no libdav1d (AV1 would not play without hardware)"
  grep -qE '^ V.* h264 ' <<<"$d" && ok "H.264 decoder in ffmpeg" || no "no H.264 decoder in ffmpeg"
else
  no "ffmpeg is not installed"
fi
command -v mpv >/dev/null && ok "mpv present" || info "mpv not present (Haruna bundles libmpv)"
if command -v mpv >/dev/null && command -v ffmpeg >/dev/null; then
  t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
  ffmpeg -hide_banner -loglevel error -f lavfi -i testsrc=duration=1:size=320x240:rate=15 -c:v libx264 -pix_fmt yuv420p "$t/t.mp4" 2>/dev/null \
    && mpv --no-config --hwdec=no --vo=null --ao=null --length=1 "$t/t.mp4" >/dev/null 2>&1 \
    && ok "mpv plays H.264 with hardware decode off (software path)" || no "mpv software decode failed"
fi
if command -v vainfo >/dev/null; then info "VA-API: $(vainfo 2>&1 | grep -cE 'VAProfile') profiles"; else info "vainfo not installed (hardware decode not checked)"; fi
info "renderer: $(glxinfo -B 2>/dev/null | grep -m1 'OpenGL renderer' | cut -d: -f2)"
exit $bad
