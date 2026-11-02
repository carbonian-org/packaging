# Carbonian packaging

The Debian packages [Carbonian](https://github.com/carbonian-org/carbonian) changes, and how.
Carbonian keeps them few: a patch here lives until upstream or Debian has the change.

    patches/<source>/          applied by the factory when it rebuilds <source>
        *.patch                upstream code, added as quilt patches
        *.debian.patch         packaging (debian/), applied with patch -p1
        REVISION               N in <version>+carbonian<N>: bump it when the patches change
        TAG                    (optional) the suffix instead of +carbonian<N>, when the archive already
                               has a build that sorts above it (tmux: +obsian1+carbonian3; the X11
                               removal: +carbonian+wl1, above the Pi's +carbonian+b1 rebuilds)
        ARCHES                 the Debian architectures it is built for (default: armhf amd64)
        ARCHALL                (optional) yes|no: build the Architecture: all half or not, over the
                               port's archall (factory/build.sh); no for documentation-only halves
    neovim/debian/             neovim, kept recent: the packaging, built by build-neovim.sh with
                               the dependencies trixie lacks bundled offline
    monado/debian/             Monado from Carbonian's fork (carbonian-org/monado: the Rift CV1 driver, no
                               X11, XCB, SDL2 or OpenCV), built by build-monado.sh at the commit it pins, as
                               monado-service, libopenxr1-monado and monado-cli above Debian's 25.0
    grub2.md                   notes on GRUB in Carbonian

A directory with only `REVISION` and `ARCHES` (no patches) rebuilds the Debian source unchanged, as
<version>+carbonian<N>, for the architectures in `ARCHES`: what the Pi's archive needs of Debian packages it
never had (`task`, taskwarrior, for the TODO widget).

What each patch does is said at its top. The patched sources are published next to their
binaries in the Carbonian archive, so `apt-get source` gives exactly what was built.

Wayland only (31/10): cairo, pulseaudio, gst-plugins-good1.0, pillow, matplotlib, r-base and libinput are
rebuilt without what links the X client libraries, so a fresh install pulls none on the Pi and as few as
Debian's GTK 3 and Mesa allow on the PC ports. `carbonian/factory/x11-closure.sh` checks it (the doctor, hourly)
against `carbonian/factory/x11-allow.conf`; the reasons are in each patch's README.

The patches take the licence of the package they apply to; the rest is MIT (`LICENSE`).
