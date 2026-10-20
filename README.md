# Carbonian packaging

The Debian packages [Carbonian](https://github.com/carbonian-org/carbonian) changes, and how.
Carbonian keeps them few: a patch here lives until upstream or Debian has the change.

    patches/<source>/          applied by the factory when it rebuilds <source>
        *.patch                upstream code, added as quilt patches
        *.debian.patch         packaging (debian/), applied with patch -p1
        REVISION               N in <version>+carbonian<N>: bump it when the patches change
    neovim/debian/             neovim, kept recent: the packaging, built by build-neovim.sh with
                               the dependencies trixie lacks bundled offline
    grub2.md                   notes on GRUB in Carbonian

A directory with only `REVISION` and `ARCHES` (no patches) rebuilds the Debian source unchanged, as
<version>+carbonian<N>, for the architectures in `ARCHES`: what the Pi's archive needs of Debian packages it
never had (`task`, `vit` and their dependencies, for the TODO widget).

What each patch does is said at its top. The patched sources are published next to their
binaries in the Carbonian archive, so `apt-get source` gives exactly what was built.

The patches take the licence of the package they apply to; the rest is MIT (`LICENSE`).
