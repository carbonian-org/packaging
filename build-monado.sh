#!/bin/sh
# Build Carbonian's Monado packages (monado-service, libopenxr1-monado, monado-cli) from carbonian-org/monado at
# the commit pinned here, with the packaging in monado/debian: the Rift CV1 driver (constellation tracking through
# Ceres), no X11, XCB, SDL2 or OpenCV, no systemd units (carbonian-vr runs the service). They take the place of
# Debian's monado (25.0, the Rift S driver only, X11 and OpenCV linked): the version sorts above it.
#   build-monado.sh [workdir]      -> monado_*.dsc, .tar.xz, *.deb in workdir
#   build-monado.sh --version      -> the version the pin makes (the factory's sync compares it with the archive)
#   build-monado.sh --source DIR   -> the source package only, monado_<version>.dsc in DIR (its path printed): the
#                                     factory's sync builds it in the ports' sbuild chroots (packaging/monado/ARCHES)
# The source: $MONADO_SRC (a clone of carbonian-org/monado; default ~/dev/carbonian/monado), else cloned from
# github (a private repository: the factory's key reads it). A new pin: the commit and the base version
# (libmonado.so's, the CMake project version in CMakeLists.txt) below, then REVISION when only the packaging changes.
set -eu
COMMIT=3c127389bb5e686695aa854bfba35138df07f311   # main: Carbonian's commits up to the phone's recording tap and flat view
BASE=25.1.0
REVISION=1
HERE=$(cd "$(dirname "$0")" && pwd)
MODE=build
case ${1:-} in --version) MODE=version ;; --source) MODE=source; shift ;; esac
W=${1:-$HOME/build/monado-carbonian}
SRC=${MONADO_SRC:-$HOME/dev/carbonian/monado}
if ! git -C "$SRC" cat-file -e "$COMMIT^{commit}" 2>/dev/null; then
	# a bare clone of the fork kept between runs (the factory's), fetched when it lacks the pin
	SRC=${MONADO_CACHE:-$HOME/.cache/carbonian/monado.git}
	[ -d "$SRC" ] || git clone --bare -q git@github.com:carbonian-org/monado.git "$SRC" >&2
	git -C "$SRC" cat-file -e "$COMMIT^{commit}" 2>/dev/null || git -C "$SRC" fetch -q origin main >&2
fi
# the commit's date and time (committer's, UTC): it only grows along main, so two pins of the same day still sort in order (by
# date alone the short hashes decided: 3c127389b sorted below 0440765cf and the archive refused it, 03/11)
DATE=$(TZ=UTC git -C "$SRC" show -s --format=%cd --date=format-local:%Y%m%d%H%M%S "$COMMIT")
SHORT=$(echo $COMMIT | cut -c1-9)
V=$BASE+git$DATE.$SHORT+carbonian$REVISION
[ $MODE = version ] && { echo "$V"; exit 0; }
mkdir -p "$W"; cd "$W"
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
if [ $MODE = source ]; then
	cd .. && dpkg-source -b "monado-$V" >/dev/null && rm -rf "monado-$V" && echo "$W/monado_$V.dsc"; exit
fi
dpkg-buildpackage -us -uc
cd ..
ls -1 monado_"$V"* *_"$V"_*.deb 2>/dev/null
# the service and the runtime must be there, and nothing of X
for d in *_"$V"_*.deb; do
	dpkg-deb -c "$d" | grep -E 'monado-service$|libopenxr_monado.so$|openxr_monado.json$' || true
done
