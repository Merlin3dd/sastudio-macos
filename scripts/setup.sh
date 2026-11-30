#!/bin/bash
# Experimental installer: all Linux files remain under the directory given below.
set -euo pipefail
# Ubuntu package tools drop privileges; preserve archive access modes even if the user has a restrictive umask.
umask 022
here="$(cd "$(dirname "$0")/.." && pwd)"
base="${SASTUDIO_HOME:-$HOME/SAStudio-Mac}"
root="$base/rootfs"
elf="$base/elfuse/build/elfuse"
repo='https://github.com/sysprog21/elfuse.git'
commit='d3c07851c5b290a80aa9c94b3028e5f421d6fc4d'
[[ "$(uname -m)" == arm64 ]] || { echo 'Apple Silicon is required.'; exit 1; }
command -v brew >/dev/null || { echo 'Install Homebrew first: https://brew.sh/'; exit 1; }
command -v python3 >/dev/null || { echo 'Python 3 is required.'; exit 1; }
[[ ! -e "$base" ]] || { echo "Directory already exists: $base; choose another SASTUDIO_HOME."; exit 1; }
mkdir -p "$base" "$root" "$base/stage"
echo 'Installing build tools and TigerVNC through Homebrew...'
HOMEBREW_NO_AUTO_UPDATE=1 brew install binutils
HOMEBREW_NO_AUTO_UPDATE=1 brew install --cask tigervnc
PATH="$(brew --prefix binutils)/bin:$PATH"; export PATH
git clone "$repo" "$base/elfuse"
git -C "$base/elfuse" checkout --detach "$commit"
make -C "$base/elfuse" -j4 elfuse
python3 "$here/scripts/fetch-ubuntu.py" "$base/ubuntu-layer.tar.gz"
tar -xzf "$base/ubuntu-layer.tar.gz" -C "$root"
cp /etc/resolv.conf "$root/etc/resolv.conf"
"$elf" --sysroot "$root" /usr/bin/apt-get update
"$elf" --sysroot "$root" /usr/bin/apt-get --download-only install -y tigervnc-standalone-server python3 libusb-1.0-0 libglib2.0-0 libxcb-xinerama0 libxcb-xkb1 libxkbcommon-x11-0 libxcb-icccm4 libxcb-image0 libxcb-keysyms1 libxcb-render-util0 libxcb-shape0 libpulse0 libasound2 libdbus-1-3 libfontconfig1 libgomp1
# Extract packages without invoking dpkg or requiring root. Preserve Ubuntu's /lib -> usr/lib.
for package in "$root"/var/cache/apt/archives/*.deb; do
  if ar -t "$package" | grep -qx 'data.tar.zst'; then
    ar -p "$package" data.tar.zst | tar --zstd -xf - -C "$base/stage"
  else
    ar -p "$package" data.tar.xz | tar -xJf - -C "$base/stage"
  fi
done
ditto "$base/stage/usr" "$root/usr"
[[ ! -d "$base/stage/lib" ]] || ditto "$base/stage/lib" "$root/usr/lib"
[[ ! -d "$base/stage/etc" ]] || ditto "$base/stage/etc" "$root/etc"
mkdir -p "$root/opt/sastudio" "$root/opt/htra/CalFile" "$root/tmp"
curl --fail --location --output "$base/SAStudio4.tar.gz" 'https://www.harogic.com/wp-content/uploads/2026/10/SAStudio4.tar.gz'
tar -xzf "$base/SAStudio4.tar.gz" -C "$root/opt/sastudio"
[[ -x "$root/opt/sastudio/SAStudio4/bin/SAStudio4" ]] || { echo 'Unexpected vendor archive layout'; exit 1; }
# Vendor public SDK provides its standard USB ID configuration.
curl --fail --location --output "$root/etc/htrausb.conf" 'https://raw.githubusercontent.com/HAROGIC-Technologies/soapy-htra/main/htra_sdk/htraapi/configs/htrausb.conf'
ln -s /opt/htra/CalFile "$root/usr/bin/CalFile"
cp "$here/scripts/Launch.command" "$base/Launch SAStudio.command"
chmod +x "$base/Launch SAStudio.command"
echo "Ready: $base/Launch SAStudio.command"
echo 'Connect the instrument and its own calibration flash drive, then launch.'
