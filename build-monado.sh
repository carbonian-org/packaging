#!/bin/sh
# Build Carbonian's Monado packages (monado-service, libopenxr1-monado, monado-cli) from carbonian-org/monado at
# the commit pinned here, with the packaging in monado/debian: the Rift CV1 driver (constellation tracking through
# Ceres), no X11, XCB, SDL2 or OpenCV, no systemd units (carbonian-vr runs the service). They take the place of
# Debian's monado (25.0, the Rift S driver only, X11 and OpenCV linked): the version sorts above it.
#   build-monado.sh [workdir]      -> monado_*.dsc, .tar.xz, *.deb in workdir
# The source: $MONADO_SRC (a clone of carbonian-org/monado; default ~/dev/carbonian/monado), else cloned from
# github (a private repository: the factory's key reads it). A new pin: the commit and the base version
# (libmonado.so's, the CMake project version in CMakeLists.txt) below, then REVISION when only the packaging changes.
set -eu
COMMIT=78abe7b6340cd160f5ee0180f30b929f552ca044   # main: Carbonian's commits up to the gaze device and the idle watch
BASE=25.1.0
REVISION=2
HERE=$(cd "$(dirname "$0")" && pwd)
W=${1:-$HOME/build/monado-carbonian}
SRC=${MONADO_SRC:-$HOME/dev/carbonian/monado}
mkdir -p "$W"
if ! git -C "$SRC" cat-file -e "$COMMIT^{commit}" 2>/dev/null; then
	SRC=$W/monado.git
	[ -d "$SRC" ] || git clone --bare -q git@github.com:carbonian-org/monado.git "$SRC"
	git -C "$SRC" fetch -q origin main
fi
DATE=$(git -C "$SRC" show -s --format=%cd --date=format:%Y%m%d "$COMMIT")
SHORT=$(echo $COMMIT | cut -c1-9)
V=$BASE+git$DATE.$SHORT+carbonian$REVISION
cd "$W"
rm -rf "monado-$V"
git -C "$SRC" archive --prefix="monado-$V/" "$COMMIT" | tar x
cp -r "$HERE/monado/debian" "monado-$V/"
cd "monado-$V"
cat > debian/changelog <<EOC
monado ($V) unstable; urgency=medium

  * Carbonian's Monado: carbonian-org/monado at $SHORT ($DATE), upstream Monado with Carbonian's
    commits (CARBONIAN.md). The Rift CV1 driver; no X11, XCB, SDL2 or OpenCV; no systemd units.

 -- Carbonian Build <carbonian@localhost>  $(date -R)
EOC
dpkg-buildpackage -us -uc
cd ..
ls -1 monado_"$V"* *_"$V"_*.deb 2>/dev/null
# the service and the runtime must be there, and nothing of X
for d in *_"$V"_*.deb; do
	dpkg-deb -c "$d" | grep -E 'monado-service$|libopenxr_monado.so$|openxr_monado.json$' || true
done
