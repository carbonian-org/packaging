# grub2 for carbonian-x86: not rebuilt any more

Until 2026-10-18 carbonian-x86 carried grub2 rebuilt with `--enable-quiet-boot` (Ubuntu's
maybe-quiet.patch, already in Debian's source: no "Welcome to GRUB!", no "Loading Linux ..."). It
broke Secure Boot: Debian's signed grub-efi-amd64-signed and shim match Debian's own grub2 version
only, so the live ISO failed with "Verification failed: (0x1A) Security Violation" (tools/iso-test.py,
case boot-uefi-secure). Most notebooks ship with Secure Boot on: it matters more than a line of text.

Now Debian's grub2 and its signed EFI binaries are used as they are. The boot stays quiet anyway:
the menu is hidden (carbonian-theme's /etc/default/grub.d/carbonian.cfg) and carbonian-theme's
10_linux wrapper drops the "Loading Linux" and "Loading initial ramdisk" lines.

Machines that installed grub ...+obsian1 keep it until Debian's next grub2 update supersedes it,
or: `sudo apt install grub-pc=$(apt-cache policy grub-pc | awk '/Candidate/{print $2}')`.
