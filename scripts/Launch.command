#!/bin/bash
set -u
BASE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$BASE/rootfs"
ELF="$BASE/elfuse/build/elfuse"
VIEWER='/Applications/TigerVNC.app/Contents/MacOS/vncviewer'
LOG="$BASE/sastudio-launch.log"
server_pid=""
app_pid=""
cleanup() {
  [[ -z "$app_pid" ]] || kill "$app_pid" 2>/dev/null || true
  [[ -z "$server_pid" ]] || kill "$server_pid" 2>/dev/null || true
}
trap cleanup EXIT
if [[ ! -x "$ELF" || ! -x "$VIEWER" || ! -f "$ROOT/opt/sastudio/SAStudio4/bin/SAStudio4" ]]; then
  echo 'SAStudio components or TigerVNC not found. Run setup.sh first.'
  read -r -p 'Press Enter to exit.'
  exit 1
fi
if [[ "$(uname -m)" != arm64 ]]; then
  echo 'This setup requires an Apple Silicon Mac.'
  read -r -p 'Press Enter to exit.'
  exit 1
fi
mkdir -p "$ROOT/opt/htra/CalFile" "$ROOT/opt/sastudio/SAStudio4/bin/CalFile"
chmod 700 "$ROOT/opt/htra/CalFile" "$ROOT/opt/sastudio/SAStudio4/bin/CalFile"
found=0
for cal in /Volumes/*/CalFile; do
  if [[ -d "$cal" ]] && compgen -G "$cal/*_rfacal.txt" >/dev/null; then
    cp -p "$cal"/* "$ROOT/opt/htra/CalFile/"
    cp -p "$cal"/* "$ROOT/opt/sastudio/SAStudio4/bin/CalFile/"
    found=1
  fi
done
if ! compgen -G "$ROOT/opt/sastudio/SAStudio4/bin/CalFile/*_rfacal.txt" >/dev/null; then
  echo 'No calibration files found. Connect the calibration USB drive for your own instrument.'
  read -r -p 'Press Enter to exit.'
  exit 1
fi
if ! /usr/sbin/lsof -nP -iTCP:5903 -sTCP:LISTEN 2>/dev/null | /usr/bin/grep -q Xtigervnc; then
  mkdir -p "$ROOT/tmp/.X11-unix" "$ROOT/tmp/runtime-htra"
  chmod 1777 "$ROOT/tmp/.X11-unix"
  chmod 700 "$ROOT/tmp/runtime-htra"
  for stale in "$ROOT/tmp/.ef=2e58332d6c6f636b" "$ROOT/tmp/.X3-lock" "$ROOT/tmp/.X11-unix/.ef=5833" "$ROOT/tmp/sastudio4_84d2bdd125f879b4"*; do
    if [[ -e "$stale" || -S "$stale" ]]; then /bin/rm "$stale"; fi
  done
  /usr/bin/nohup "$ELF" --sysroot "$ROOT" /usr/bin/Xtigervnc :3 -localhost -SecurityTypes None -geometry 1440x900 -depth 24 -fp /usr/share/fonts/X11/misc -ac >>"$LOG" 2>&1 &
  server_pid=$!
  for i in {1..30}; do
    if /usr/sbin/lsof -nP -iTCP:5903 -sTCP:LISTEN 2>/dev/null | /usr/bin/grep -q Xtigervnc; then break; fi
    sleep 1
  done
  if ! /usr/sbin/lsof -nP -iTCP:5903 -sTCP:LISTEN 2>/dev/null | /usr/bin/grep -q Xtigervnc; then
    echo "Could not start the local display server. See $LOG."
    exit 1
  fi
fi
if ! /usr/bin/pgrep -f "$ELF --fork-child" >/dev/null; then
  for stale in "$ROOT/tmp/sastudio4_84d2bdd125f879b4"*; do
    if [[ -e "$stale" || -S "$stale" ]]; then /bin/rm "$stale"; fi
  done
  /usr/bin/nohup "$ELF" --sysroot "$ROOT" /usr/bin/env DISPLAY=:3 TMPDIR=/tmp HOME=/opt/htra XDG_RUNTIME_DIR=/tmp/runtime-htra QT_OPENGL=software LIBGL_ALWAYS_SOFTWARE=1 LD_LIBRARY_PATH=/opt/sastudio/SAStudio4/lib:/opt/htra /bin/sh -c 'cd /opt/sastudio/SAStudio4/bin && ./SAStudio4' >>"$LOG" 2>&1 &
  app_pid=$!
fi
echo 'Starting SAStudio in TigerVNC; leave this Terminal window open until you finish.'
"$VIEWER" 127.0.0.1:5903 >>"$LOG" 2>&1
