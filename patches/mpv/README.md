# mpv without X11 (03/11, the user: a desktop player that does not pull X11)

Debian's mpv rebuilt as +carbonian1: mpv, libmpv2 and libmpv-dev without X11, Xv, VDPAU, SDL2, VA-API through X11 or
GL/EGL on X11 (meson -Dx11=disabled -Dxv=disabled -Dvdpau=disabled -Dvdpau-gl-x11=disabled -Dvaapi-x11=disabled
-Degl-x11=disabled -Dgl-x11=disabled -Dsdl2*=disabled), Wayland, Vulkan and EGL enabled. Kept: the gpu and gpu-next outputs
(libplacebo), the libmpv render API (carbonian-vr's home draws with it), nvdec and VA-API on Wayland/DRM, libass. Built against
Carbonian's ffmpeg without X11 (patches/ffmpeg). libmpv-dev no longer Depends on the X11/SDL2 -dev packages.
No mature Rust video player exists, so mpv is the exception to the Rust-first rule. amd64 only for now (ARCHES).
