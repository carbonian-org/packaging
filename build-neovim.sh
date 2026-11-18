#!/bin/sh
# Build Carbonian's neovim package (x86) on the dev VM: upstream source plus the packaging in
# neovim/debian, with the dependencies trixie lacks bundled offline.
#   build-neovim.sh [workdir]      -> neovim_*.deb, .dsc, .debian.tar.xz in workdir
# Other ports (riscv64 on 18/11): the same steps up to dpkg-source -b, then on the factory
#   sbuild --arch=riscv64 -d trixie --no-source neovim_*.dsc  (trixie has LuaJIT on riscv64: no change)
# and reprepro includedeb carbonian-<port>.
set -eu
V=0.12.4
HERE=$(cd "$(dirname "$0")" && pwd)
W=${1:-$HOME/build/neovim-carbonian}
mkdir -p "$W" && cd "$W"
ORIG=neovim_$V.orig.tar.gz
[ -f "$ORIG" ] || curl -fsSL -o "$ORIG" "https://github.com/neovim/neovim/archive/refs/tags/v$V.tar.gz"
rm -rf "neovim-$V" && tar xf "$ORIG"
cp -r "$HERE/neovim/debian" "neovim-$V/"
cd "neovim-$V"
# the bundled dependencies' tarballs, at the URLs and hashes cmake.deps pins (deps.txt)
mkdir -p debian/deps
grep -E '^(TREESITTER[A-Z_]*|UTF8PROC|LUV|LUA_COMPAT53)_URL ' cmake.deps/deps.txt | while read -r name url; do
	dir=$(echo "${name%_URL}" | tr 'A-Z' 'a-z')
	mkdir -p "debian/deps/$dir"
	curl -fsSL -o "debian/deps/$dir/$(basename "$url")" "$url"
done
find debian/deps -type f | sort > debian/source/include-binaries
dpkg-buildpackage -us -uc
cd .. && ls -1 neovim_* | grep -v orig
deb=$(ls neovim_*_amd64.deb | grep -v dbgsym | tail -1)
# the parsers Neovim needs at startup must be in the package (the real check, nvim loading
# them, needs it installed: see docs/decisions.md)
for l in c lua markdown markdown_inline query vim vimdoc; do
	dpkg-deb -c "$deb" | grep -q "/nvim/parser/$l.so$" || { echo "missing parser: $l"; exit 1; }
done
echo "$deb: nvim and its parsers"
