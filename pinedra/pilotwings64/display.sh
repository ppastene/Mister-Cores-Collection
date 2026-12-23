# Read only the choices offered by the Pilotwings page. No user text is run.
pw64_settings() {
    preset=normal
    size=auto
    PW64_ASPECT=4:3
    PW64_RENDER_HZ=60
    PW64_LOD=125
    PW64_MIPMAPS=1
    PW64_MSAA=0
    PW64_ANALOG_CAMERA=1
    if [ -r "$1" ]; then
        cr=$(printf '\r')
        while IFS= read -r entry || [ -n "$entry" ]; do
            entry=${entry%"$cr"}
            case "$entry" in
                pw_preset=enhanced|pw_preset=normal) preset=${entry#*=} ;;
                pw_rate=60|pw_rate=30) PW64_RENDER_HZ=${entry#*=} ;;
                pw_aspect=4:3|pw_aspect=16:9) PW64_ASPECT=${entry#*=} ;;
                pw_size=auto|pw_size=480) size=${entry#*=} ;;
                pw_lod=125|pw_lod=100) PW64_LOD=${entry#*=} ;;
                pw_mips=[01]) PW64_MIPMAPS=${entry#*=} ;;
                pw_msaa=[01]) PW64_MSAA=${entry#*=} ;;
                pw_camera=[01]) PW64_ANALOG_CAMERA=${entry#*=} ;;
            esac
        done < "$1"
    fi
    # Keep Enhanced choices saved when returning to Normal.
    if [ "$preset" = normal ]; then
        size=480
        PW64_ASPECT=4:3
        PW64_LOD=100
        PW64_MIPMAPS=1
        PW64_MSAA=1
        PW64_ANALOG_CAMERA=1
    fi
    PW64_4X3_HEIGHT=768
    if [ "$size" = 480 ]; then
        PW64_4X3_HEIGHT=480
        [ "$PW64_ASPECT" != 16:9 ] || PW64_ASPECT=anamorphic
    fi
    export PW64_ASPECT PW64_4X3_HEIGHT PW64_RENDER_HZ PW64_LOD
    export PW64_MIPMAPS PW64_MSAA PW64_ANALOG_CAMERA
    # The game owns its mip chains and renders at 30 or 60 on a 60 Hz output.
    unset PND_240P PND_HZ
    export PND_MSAA="$PW64_MSAA" PND_MIPMAPS=0 PND_VSYNC=1
    export PND_FRAMES_AHEAD=1 PND_CORE_AHEAD=2 PND_WAKE_KB=16
}

# Stretch the optional 640 x 480 wide picture on HDMI for this core only.
# Keep Collection's existing hold mask, including the CRT sync source.
pw64_hdmi() {
    [ "$PW64_ASPECT" = anamorphic ] || return 0
    [ "$(cat /tmp/CORENAME 2>/dev/null)" = 'p_Pilotwings 64' ] || return 0
    [ "$(devmem 0x3100006C 32)" = 0x444C4F48 ] || return 0
    hold=$(devmem 0x31000068 32) || return 0
    [ $((hold & 0xfe0000)) -eq $((0xfe0000)) ] || return 0
    devmem 0x31000068 32 "$((hold | 0x80))" && devmem 0x3100006C 32 0x444C4F48
}
