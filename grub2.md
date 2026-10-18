# grub2 for carbonian-x86: the quiet boot

Debian's grub2 source already carries Ubuntu's `maybe-quiet.patch` (no "GRUB loading",
no "Welcome to GRUB!", no cursor, no kernel/initrd messages; hold Shift for them), but
`debian/rules` enables it (`--enable-quiet-boot`) only for Ubuntu-derived vendors, together
with the rest of the flicker-free set. Carbonian enables that one option alone.

Built in the carbonian-dev VM (docs/vbox-vms.md), version `<debian>+carbonian1`:

    apt-get source grub2 && cd grub2-2.12
    # debian/rules, after the vendor block (DEFAULT_CMDLINE := quiet ... endif):
    #   confflags += --enable-quiet-boot
    dch -v 2.12-9+deb13u2+carbonian1 -D carbonian-x86 --force-distribution "Carbonian: --enable-quiet-boot"
    sudo mk-build-deps -i -r debian/control
    DEB_BUILD_OPTIONS='nocheck parallel=12' dpkg-buildpackage -b -us -uc

All the binary packages go to carbonian-x86 (branding/build-x86.sh <debs>): they must share
one version. Caveat: Secure Boot. Debian's signed grub-efi-amd64-signed depends on its own
grub-efi-amd64-bin version; our unsigned build does not boot with Secure Boot on.
