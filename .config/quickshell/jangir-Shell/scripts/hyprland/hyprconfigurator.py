#!/usr/bin/env -S /bin/sh -c "source $(eval echo $ILLOGICAL_IMPULSE_VIRTUAL_ENV)/bin/activate&&exec python -E \"$0\" \"$@\""
import argparse
import os
import re
import tempfile

BOOL_KEYS = {
    "decoration:blur:enabled",
    "decoration:shadow:enabled",
    "decoration:dim_inactive",
    "animations:enabled",
    "general:resize_on_border",
    "general:allow_tearing",
    "input:numlock_by_default",
    "input:force_no_accel",
    "input:left_handed",
    "input:touchpad:natural_scroll",
    "input:touchpad:disable_while_typing",
    "input:touchpad:clickfinger_behavior",
    "input:touchpad:tap-to-click",
    "input:touchpad:tap-and-drag",
    "input:touchpad:middle_button_emulation",
    "misc:focus_on_activate",
    "misc:disable_hyprland_logo",
    "misc:disable_splash_rendering",
    "misc:mouse_move_enables_dpms",
    "misc:key_press_enables_dpms",
    "misc:animate_manual_resizes",
    "misc:enable_swallow",
    "misc:middle_click_paste",
    "misc:close_special_on_empty",
    "cursor:hide_on_key_press",
    "dwindle:preserve_split",
    "dwindle:smart_split",
    "xwayland:force_zero_scaling",
    "binds:workspace_back_and_forth",
    "binds:allow_workspace_cycles",
    "group:auto_group",
}

def motion_preset(name, curve, enter, leave, opening, closing, workspace, special):
    arrival, exit_curve = name + "_in", name + "_out"
    lines = [
        f'hl.curve("{arrival}", {{ type = "bezier", points = {{ {curve} }} }})',
        f'hl.curve("{exit_curve}", {{ type = "bezier", points = {{ {{0.38, 0}}, {{0.72, 0.35}} }} }})',
    ]

    def animate(leaf, speed, style=None):
        easing = exit_curve if leaf.endswith("Out") else arrival
        if leaf == "windowsIn" and name == "bloom":
            easing = "window_enter"
        suffix = f', style = "{style}"' if style else ""
        lines.append(f'hl.animation({{ leaf = "{leaf}", enabled = true, speed = {speed}, bezier = "{easing}"{suffix} }})')

    animate("windowsIn", enter, opening)
    animate("windowsOut", leave, closing)
    animate("windowsMove", 1.6, "slide")
    animate("fadeIn", 1.4)
    animate("fadeOut", leave)
    animate("border", 1.8)
    animate("layersIn", 1.6, "popin 97%")
    animate("layersOut", 1.1, "popin 99%")
    animate("fadeLayersIn", 1.2)
    animate("fadeLayersOut", 1.1)
    animate("workspaces", enter, workspace)
    animate("specialWorkspaceIn", enter, special)
    animate("specialWorkspaceOut", leave, special)
    return "\n".join(lines) + "\n"


ANIM_PRESETS = {
    "bloom": motion_preset("bloom", "{0.18, 1.32}, {0.36, 1}", 2.4, 1.3,
                           "popin 84%", "popin 92%", "slidefade 25%", "slidefade 18%"),
    "niri_soft": motion_preset("niri_soft", "{0.16, 0.82}, {0.24, 1}", 4.2, 2.2,
                               "slide bottom", "slide top", "slidefade 54%", "slide"),
    "niri_snap": motion_preset("niri_snap", "{0.12, 1}, {0.20, 1.04}", 2.1, 1.2,
                               "slide", "slide", "slide", "slidefade 32%"),
    "aurora": motion_preset("aurora", "{0.22, 0.74}, {0.26, 1}", 3.6, 2.1,
                            "popin 93%", "slide top", "slidefade 24%", "slidefade 20%"),
    "silk": motion_preset("silk", "{0.32, 0.08}, {0.18, 1}", 3.4, 2,
                          "slide right", "slide left", "slidefade 65%", "slidefade 32%"),
    "mochi": motion_preset("mochi", "{0.25, 1.42}, {0.45, 1}", 3.2, 1.6,
                           "popin 68%", "popin 78%", "slidefade 12%", "slidefade 12%"),
    "eclipse": motion_preset("eclipse", "{0.42, 0}, {0.24, 1}", 3, 2.4,
                             "popin 96%", "popin 70%", "slidefade 20%", "slidefade 20%"),
    "cascade": motion_preset("cascade", "{0.14, 0.96}, {0.28, 1}", 2.8, 1.8,
                             "slide top", "slide bottom", "slidefade 75%", "slidefade 28%"),
    "flash": motion_preset("flash", "{0.08, 0.86}, {0.16, 1}", 1.3, 0.9,
                           "popin 91%", "popin 96%", "slidefade 8%", "slidefade 20%"),
    "niri": """\
hl.curve("niri_wobble", { type = "bezier", points = { {0.15, 1.15}, {0.35, 1.0}  } })
hl.curve("niri_decel",  { type = "bezier", points = { {0.05, 0.9},  {0.1,  1.05} } })
hl.curve("niri_accel",  { type = "bezier", points = { {0.3,  0},    {0.8,  0.15} } })
hl.animation({ leaf = "windowsIn",           enabled = true, speed = 5, bezier = "window_enter", style = "slide"     })
hl.animation({ leaf = "windowsOut",          enabled = true, speed = 5, bezier = "niri_accel",  style = "slide"     })
hl.animation({ leaf = "windowsMove",         enabled = true, speed = 5, bezier = "niri_decel",  style = "slide"     })
hl.animation({ leaf = "fadeIn",              enabled = true, speed = 4, bezier = "niri_decel"                       })
hl.animation({ leaf = "fadeOut",             enabled = true, speed = 4, bezier = "niri_accel"                       })
hl.animation({ leaf = "layersIn",            enabled = true, speed = 4, bezier = "niri_decel",  style = "slide"     })
hl.animation({ leaf = "layersOut",           enabled = true, speed = 4, bezier = "niri_accel",  style = "slide"     })
hl.animation({ leaf = "workspaces",          enabled = true, speed = 6, bezier = "niri_decel",  style = "slide" })
hl.animation({ leaf = "specialWorkspaceIn",  enabled = true, speed = 4, bezier = "niri_wobble", style = "slide" })
hl.animation({ leaf = "specialWorkspaceOut", enabled = true, speed = 4, bezier = "niri_accel",  style = "slide" })
""",
}


def to_lua_value(key, value):
    if key in BOOL_KEYS:
        return "false" if value == "0" else "true"
    try:
        return str(int(value))
    except ValueError:
        pass
    try:
        return str(float(value))
    except ValueError:
        pass
    return f'"{value}"'


def to_lua_line(key, value):
    parts = key.replace("-", "_").replace(":", ".").split(".")
    val = to_lua_value(key, value)
    inner = f"{{ {parts[-1]} = {val} }}"
    for part in reversed(parts[:-1]):
        inner = f"{{ {part} = {inner} }}"
    return f"hl.config({inner})\n"


def make_marker(key):
    parts = key.replace("-", "_").replace(":", ".").split(".")

    fragment = " = { ".join(parts[:-1])
    if fragment:
        fragment += " = { " + parts[-1] + " ="
    else:
        fragment = parts[-1] + " ="
    return fragment


def write_atomic(path, content):
    dir_name = os.path.dirname(os.path.abspath(path))
    os.makedirs(dir_name, exist_ok=True)
    tmp_path = None
    try:
        with tempfile.NamedTemporaryFile(mode="w", dir=dir_name, delete=False) as f:
            f.write(content)
            tmp_path = f.name
        if os.path.exists(path):
            os.chmod(tmp_path, os.stat(path).st_mode)
        os.replace(tmp_path, path)
    except Exception as e:
        if tmp_path and os.path.exists(tmp_path):
            os.remove(tmp_path)
        raise e


def edit_lua(file_path, set_pairs, reset_keys):
    try:
        with open(file_path) as f:
            lines = f.readlines()
    except FileNotFoundError:
        lines = []

    set_dict   = dict(set_pairs)
    reset_set  = set(reset_keys)
    all_keys   = list(set_dict) + list(reset_set)
    markers    = {k: make_marker(k) for k in all_keys}

    new_lines  = []
    found_keys = set()

    for line in lines:
        matched = None
        for k in all_keys:
            if markers[k] in line:
                matched = k
                break
        if matched is None:
            new_lines.append(line)
        elif matched in reset_set:
            print(f"Removed: {matched}")
        else:
            new_lines.append(to_lua_line(matched, set_dict[matched]))
            found_keys.add(matched)
            print(f"Updated: {to_lua_line(matched, set_dict[matched]).strip()}")

    for k, v in set_dict.items():
        if k not in found_keys:
            new_lines.append(to_lua_line(k, v))
            print(f"Added:   {to_lua_line(k, v).strip()}")

    write_atomic(file_path, "".join(new_lines))


def window_motion(content, motion):
    """Override timing only on app windows. Hyprland durations use 100 ms units."""
    ms, x1, y1, x2, y2 = motion
    if not (0 <= ms <= 1500 and 0 <= x1 <= 1 and 0 <= x2 <= 1
            and -0.4 <= y1 <= 1.6 and -0.4 <= y2 <= 1.6):
        raise ValueError("Invalid window motion")
    lines = [f'hl.curve("desktop_custom", {{ type = "bezier", points = {{ {{{x1}, {y1}}}, {{{x2}, {y2}}} }} }})']
    for line in content.splitlines():
        if re.search(r'leaf = "(windowsIn|windowsOut|windowsMove|fadeIn|fadeOut)"', line):
            line = re.sub(r'speed = [0-9.]+', f'speed = {max(0.1, ms/100):g}', line)
            line = re.sub(r'bezier = "[^"]+"', 'bezier = "desktop_custom"', line)
            if ms == 0:
                line = line.replace('enabled = true', 'enabled = false')
        lines.append(line)
    return '\n'.join(lines) + '\n'


def save_preset(anim_file, preset_name, motion=None):
    content = ANIM_PRESETS.get(preset_name)
    if not content:
        print(f"Unknown preset '{preset_name}'")
        return
    # Slides travel farther than scale-ins, so use less overshoot.
    points = ("{0.18, 1.08}, {0.38, 1.025}" if preset_name == "niri"
              else "{0.2, 1.15}, {0.42, 1.16}")
    curve = f'hl.curve("window_enter", {{ type = "bezier", points = {{ {points} }} }})\n'
    if preset_name in ("bloom", "niri"):
        content = curve + content
    write_atomic(anim_file, window_motion(content, motion) if motion else content)
    print(f"Wrote preset '{preset_name}' -> {anim_file}")


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("--file", default="~/.config/hypr/hyprland/shellOverrides/main.lua")
    p.add_argument("--set", nargs=2, action="append", metavar=("KEY", "VALUE"))
    p.add_argument("--reset", action="append", metavar="KEY")
    p.add_argument("--window-motion", nargs=5, type=float)
    p.add_argument("--anim-preset", metavar="PRESET")
    p.add_argument("--anim-file", default="~/.config/hypr/hyprland/shellOverrides/animations.lua")
    args = p.parse_args()

    if args.anim_preset:
        save_preset(os.path.expanduser(args.anim_file), args.anim_preset, args.window_motion)

    raw_sets   = args.set or []
    reset_keys = args.reset or []
    set_pairs  = []
    for k, v in raw_sets:
        if v == "[[EMPTY]]":
            reset_keys.append(k)
        else:
            set_pairs.append((k, v))

    if set_pairs or reset_keys:
        edit_lua(os.path.expanduser(args.file), set_pairs, reset_keys)
    elif not args.anim_preset:
        print("Error: specify --set, --reset, or --anim-preset")