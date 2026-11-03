# ffmpeg without X11 (03/11, the user's decision)

Debian's ffmpeg rebuilt as +carbonian1 so that no binary package (ffmpeg, libavdevice61, libavutil59, libavcodec61...)
depends on X11, SDL2, OpenGL or VDPAU: configured with --disable-opengl --disable-xlib --disable-libxcb(-shm,-xfixes,-shape)
--disable-vdpau --disable-sdl2 (carbonian-no-x11.debian.patch). What carbonian-vr-phone's fallback encoder needs stays:
h264_nvenc (ffnvcodec, loaded at run time), libx264, h264_vaapi through libva-drm, the h264 and mpegts muxers.
Without SDL2 there is no ffplay. Without VDPAU (X11 only: nothing on a Wayland-only system) libavcodec61 loses the six
av_vdpau_* / av_alloc_vdpaucontext functions, so they leave the symbols file too; a program calling them (VLC's VDPAU
plugin, loaded on demand) would not load. amd64 only for now (ARCHES).
