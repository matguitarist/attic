#!/bin/zsh
# Makes the shader library's example pictures: RetroArch itself draws
# tools/shader-scene.png (ShaderKit's made-up test scene, 240 x 160) through
# each preset listed in RecommendedShader.swift, into
# Attic/Resources/ShaderExamples. Run it after changing that list.
# Your RetroArch settings are never read or changed. Needs a Retina display:
# a small window opens for a few seconds per preset.
#
# Usage: tools/shader-examples.sh <shaders_slang folder> [RetroArch.app]
set -euo pipefail
ROOT="${0:A:h:h}"
pack=${1:?usage: tools/shader-examples.sh <shaders_slang folder> [RetroArch.app]}
retroarch=${2:-/Applications/RetroArch.app}/Contents/MacOS/RetroArch
out="$ROOT/Attic/Resources/ShaderExamples"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

cat >"$work/retroarch.cfg" <<END
config_save_on_exit = "false"
video_driver = "vulkan"
video_fullscreen = "false"
video_windowed_position_width = "480"
video_windowed_position_height = "320"
video_window_show_decorations = "false"
video_window_save_positions = "true"
video_window_custom_size_enable = "true"
aspect_ratio_index = "22"
video_smooth = "false"
video_gpu_screenshot = "true"
video_shader_enable = "true"
video_font_enable = "false"
menu_enable_widgets = "false"
audio_enable = "false"
history_list_enable = "false"
content_runtime_log = "false"
savefile_directory = "$work"
savestate_directory = "$work"
system_directory = "$work"
screenshot_directory = "$work"
END

presets=(${(f)"$(sed -n 's/^ *case .* = "\(.*\.slangp\)"$/\1/p' "$ROOT/AtticKit/Sources/AtticEmulation/RecommendedShader.swift")"})
mkdir -p "$out"
rm -f "$out"/*.heic(N)
for preset in $presets; do
    name=${${preset:t}:r}
    [[ -f "$pack/$preset" ]] || { echo "not in the pack: $preset" >&2; exit 1 }
    # Now and then RetroArch quits before its first real frame, and the
    # picture is black: too small a file.
    for attempt in 1 2 3; do
        "$retroarch" -c "$work/retroarch.cfg" --set-shader "$pack/$preset" --max-frames=150 \
            --max-frames-ss --max-frames-ss-path="$work/$name.png" "$ROOT/tools/shader-scene.png" >"$work/log" 2>&1 || true
        [[ -f "$work/$name.png" && $(stat -f %z "$work/$name.png") -gt 3000 ]] && break
        [[ $attempt == 3 ]] && { echo "no picture for $preset" >&2; tail -20 "$work/log" >&2; exit 1 }
    done
    size=$(sips -g pixelWidth "$work/$name.png" | awk '/pixelWidth/ { print $2 }')
    [[ $size == 960 ]] || { echo "$name is $size pixels wide, not 960: use a Retina display" >&2; exit 1 }
    sips -s format heic -s formatOptions 85 "$work/$name.png" --out "$out/$name.heic" >/dev/null
    echo "$out/$name.heic"
done
