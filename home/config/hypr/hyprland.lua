local mod = "SUPER"
local term = "kitty"
local menu = "desktop-menu"
local browser = "helium"
local configHome = os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")

local function app(command)
    return "systemd-run --user --scope --collect --quiet -- " .. command
end

-- UWSM waits for the compositor environment before starting user services.
hl.on("hyprland.start", function()
    if os.getenv("UWSM_FINALIZE_VARNAMES") then
        hl.exec_cmd("uwsm finalize HYPRLAND_INSTANCE_SIGNATURE XDG_CURRENT_DESKTOP")
    else
        hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE XDG_CURRENT_DESKTOP"
            .. " && systemctl --user start desktop-shell.service hyprpolkitagent.service hypridle.service cliphist.service wl-clip-persist.service")
    end
end)

hl.monitor({
    output = "eDP-1",
    mode = "3840x2400@60",
    position = "auto",
    scale = "2",
})
hl.monitor({
    output = "HDMI-A-1",
    mode = "1920x1080@120",
    position = "auto",
    scale = "1.5",
})
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")
hl.env("GDK_SCALE", "1")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("XCURSOR_SIZE", "24")
hl.env("APPIMAGELAUNCHER_DISABLE", "1")
hl.env("OZONE_PLATFORM", "wayland")
-- Keep Hyprland clients on the AMD iGPU by default so the RTX 4060 stays in D3cold;
-- use `nvidia-offload <cmd>` when launching dGPU workloads.
hl.env("__GL_VRR_ALLOWED", "0")
hl.env("XCURSOR_THEME", "macOS")

-- Home Manager resolves the screencopy permissions to Nix store paths.
require(configHome .. "/hypr/permissions.lua")

hl.config({
    general = {
        gaps_in = 6,
        gaps_out = { top = 12, right = 12, bottom = 12, left = 12 },
        border_size = 1,
        layout = "dwindle",
        resize_on_border = false,
        allow_tearing = false,
    },
    decoration = {
        -- The shell's focus ring follows the same radius (Desktop.qml).
        rounding = 10,
        rounding_power = 2,
        dim_inactive = true,
        dim_strength = 0.22,
        dim_special = 0,
        shadow = {
            enabled = true,
            range = 18,
            render_power = 3,
            offset = { 0, 4 },
        },
        blur = { enabled = false },
    },
    animations = { enabled = true },
    dwindle = {
        preserve_split = true,
        force_split = 2,
    },
    misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        force_default_wallpaper = 0,
        -- UWSM also advertises KDE for KWallet.
        disable_xdg_env_checks = true,
        vrr = 0,
        focus_on_activate = true,
        enable_anr_dialog = false,
        enable_swallow = true,
        swallow_regex = "^kitty$",
    },
    binds = {
        workspace_back_and_forth = true,
    },
    render = {
        -- Switching the monitor into HDR for a fullscreen video blanks it for a second
        -- each way.
        cm_auto_hdr = 0,
        -- Off: showing a fullscreen window without compositing flickers on
        -- the NVIDIA driver.
        direct_scanout = 0,
    },
    cursor = {
        no_warps = true,
        enable_hyprcursor = false,
    },
    ecosystem = {
        no_update_news = true,
        no_donation_nag = true,
    },
    layers = {
        allow_new_top_layers_over_existing_fullscreen = true,
    },
})

-- The workspace slide must finish before the shell's ring gathers (about a
-- third of a second), or they part.
hl.curve("out", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.curve("in", { type = "bezier", points = { { 0.55, 0 }, { 1, 0.45 } } })
hl.animation({ leaf = "global", enabled = true, speed = 2, bezier = "out" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 2.2, bezier = "out", style = "popin 90%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.2, bezier = "in", style = "popin 90%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 1.6, bezier = "out" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.6, bezier = "out" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.2, bezier = "in" })
hl.animation({ leaf = "fadeDim", enabled = true, speed = 2, bezier = "out" })
hl.animation({ leaf = "border", enabled = false })
hl.animation({ leaf = "layers", enabled = false })
hl.animation({ leaf = "fadeLayers", enabled = false })
hl.animation({ leaf = "workspaces", enabled = true, speed = 2.5, bezier = "out", style = "slidefade 20%" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 2, bezier = "out", style = "slidefadevert 12%" })

hl.layer_rule({ name = "folio", match = { namespace = "^folio" }, no_anim = true })

hl.config({
    input = {
        kb_layout = "us",
        repeat_delay = 300,
        repeat_rate = 50,
        accel_profile = "flat",
        sensitivity = 0,
        follow_mouse = 0,
        touchpad = { natural_scroll = true },
    },
})

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.config({
    master = { new_status = "slave", new_on_top = false },
    scrolling = {
        fullscreen_on_one_column = true,
        column_width = 0.6,
        follow_min_visible = 1.0,
        focus_fit_method = 0,
    },
})

local function bind(keys, dispatcher, options)
    hl.bind(keys, dispatcher, options)
end
local function exec(keys, command, options)
    bind(keys, hl.dsp.exec_cmd(command), options)
end

for i = 1, 10 do
    local key = tostring(i % 10)
    bind(mod .. " + " .. key, hl.dsp.focus({ workspace = tostring(i) }))
    bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = tostring(i) }))
end

local directions = { h = "left", j = "down", k = "up", l = "right" }
for key, direction in pairs(directions) do
    bind(mod .. " + " .. key, hl.dsp.focus({ direction = direction }))
    bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ direction = direction }))
end

bind(mod .. " + SHIFT + minus", hl.dsp.window.move({ workspace = "special:scratch", follow = false }))
bind(mod .. " + minus", hl.dsp.workspace.toggle_special("scratch"))

bind(mod .. " + b", hl.dsp.layout("preselect r"))
bind(mod .. " + v", hl.dsp.layout("preselect d"))
bind(mod .. " + f", hl.dsp.window.fullscreen())
bind(mod .. " + SHIFT + space", hl.dsp.window.float({ action = "toggle" }))
exec(mod .. " + CTRL + space", "focus-mode")
bind(mod .. " + c", hl.dsp.window.center())
bind(mod .. " + q", hl.dsp.window.close())

bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

hl.define_submap("resize", function()
    local steps = { h = { -10, 0 }, j = { 0, 10 }, k = { 0, -10 }, l = { 10, 0 } }
    for key, step in pairs(steps) do
        bind(key, hl.dsp.window.resize({ x = step[1], y = step[2], relative = true }), { repeating = true })
        bind("SHIFT + " .. key, hl.dsp.window.resize({ x = step[1] / 5, y = step[2] / 5, relative = true }), { repeating = true })
    end
    bind("Return", hl.dsp.submap("reset"))
    bind("Escape", hl.dsp.submap("reset"))
    bind(mod .. " + r", hl.dsp.submap("reset"))
end)
bind(mod .. " + r", hl.dsp.submap("resize"))

exec("ALT + SHIFT + h", "wtype -M alt -M shift -k Left -m shift -m alt")
exec("ALT + SHIFT + j", "wtype -M ctrl -k Tab -m ctrl")
exec("ALT + SHIFT + k", "wtype -M ctrl -M shift -k Tab -m shift -m ctrl")
exec("ALT + SHIFT + l", "wtype -M alt -M shift -k Right -m shift -m alt")

exec(mod .. " + Return", app(term))
exec(mod .. " + space", menu)
exec(mod .. " + SHIFT + f", app(browser))
exec(mod .. " + x", "vicinae open")
exec(mod .. " + SHIFT + F23", "vicinae open")
exec(mod .. " + e", app("dolphin"))
exec(mod .. " + SHIFT + CTRL + l", "desktop-menu lock")
bind(mod .. " + o", hl.dsp.window.float({ action = "toggle" }))
bind(mod .. " + SHIFT + i", hl.dsp.layout("togglesplit"))
bind(mod .. " + u", hl.dsp.workspace.toggle_special("scratch"))
bind(mod .. " + SHIFT + u", hl.dsp.window.move({ workspace = "special:scratch" }))
bind(mod .. " + CTRL + p", hl.dsp.window.pseudo())
bind(mod .. " + SHIFT + Tab", hl.dsp.focus({ workspace = "e-1" }))
bind(mod .. " + ALT + Tab", hl.dsp.focus({ workspace = "e+1" }))
exec(mod .. " + SHIFT + v", "desktop-menu clipboard")
-- Local offline voice dictation (hold for push-to-talk, or CTRL+v to toggle)
exec(mod .. " + ALT + v", "voxtype record start")
exec(mod .. " + ALT + v", "voxtype record stop", { release = true })
exec(mod .. " + CTRL + v", "voxtype record toggle")
exec(mod .. " + Tab", "desktop-menu launcher")
exec(mod .. " + grave", "desktop-menu view next")
exec(mod .. " + SHIFT + grave", "desktop-menu view prev")
exec(mod .. " + slash", "desktop-menu keys")
exec(mod .. " + SHIFT + b", "desktop-menu ring")
exec(mod .. " + t", "scheme next")
exec(mod .. " + SHIFT + t", "desktop-menu colour")

exec("Print", "region-shot")
exec(mod .. " + s", "region-shot")
exec(mod .. " + SHIFT + s", "region-shot annotate")
exec(mod .. " + p", "hyprpicker --autocopy --format=hex")

exec(mod .. " + Escape", "desktop-menu lock")
local leave = [[sh -c '[ "$(hyprland-dialog --title Hyprland --text "Leave the session?" --buttons "Leave;Stay")" = Leave ] && (uwsm stop || hyprctl dispatch "hl.dsp.exit()")']]
exec(mod .. " + SHIFT + e", leave)
exec(mod .. " + SHIFT + m", leave)

bind(mod .. " + SHIFT + c", hl.dsp.reload_config())

exec("XF86AudioRaiseVolume", "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+", { locked = true, repeating = true })
exec("XF86AudioLowerVolume", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-", { locked = true, repeating = true })
exec("XF86AudioMute", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", { locked = true })
exec("XF86AudioMicMute", "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle", { locked = true })
exec("XF86AudioPlay", "playerctl play-pause", { locked = true })
exec("XF86AudioNext", "playerctl next", { locked = true })
exec("XF86AudioPrev", "playerctl previous", { locked = true })
exec("XF86AudioStop", "playerctl stop", { locked = true })
exec("XF86MonBrightnessUp", "brightnessctl set +5%", { locked = true, repeating = true })
exec("XF86MonBrightnessDown", "brightnessctl set -5%", { locked = true, repeating = true })
exec(mod .. " + bracketright", "brightness up", { repeating = true })
exec(mod .. " + bracketleft", "brightness down", { repeating = true })

exec("XF86AudioPause", "playerctl play-pause", { locked = true })
exec("XF86WLAN", [[sh -c 'if [ "$(nmcli radio wifi)" = enabled ]; then nmcli radio wifi off; else nmcli radio wifi on; fi']], { locked = true })
exec("XF86Refresh", "wtype -k F5")

local layouts = { "dwindle", "master", "scrolling" }
local layout = 1
bind(mod .. " + CTRL + Tab", function()
    layout = layout % #layouts + 1
    hl.config({ general = { layout = layouts[layout] } })
    hl.exec_cmd("notify-send 'Layout: " .. layouts[layout] .. "'")
end)

local floating = {
    { class = "^pavucontrol$" },
    { class = "^blueman-manager$" },
    { modal = true },
    { class = "^com\\.gabm\\.satty$" },
    { class = "^hyprland-dialog$" },
    { class = "^file-chooser$" },
}
for i, match in ipairs(floating) do
    hl.window_rule({ name = "float-" .. i, match = match, float = true })
end
hl.window_rule({ name = "file-chooser", match = { class = "^file-chooser$" }, size = "1400 800", center = true })
hl.window_rule({ name = "localsend", match = { class = "^LocalSend$" }, float = true, size = "800 600" })
hl.window_rule({ name = "scrcpy", match = { class = "^scrcpy$" }, float = true, move = "monitor_w-window_w-48 72" })

hl.window_rule({ name = "idle", match = { class = ".*" }, idle_inhibit = "fullscreen" })

hl.window_rule({ name = "steam-games", match = { class = "^steam_app_.*" }, immediate = true })
hl.window_rule({ name = "games", match = { content = "game" }, immediate = true })
hl.window_rule({ name = "osu", match = { class = "^osu!$" }, immediate = true })

hl.window_rule({ name = "no-maximize", match = { class = ".*" }, suppress_event = "maximize" })

hl.window_rule({
    -- Fix some dragging issues with XWayland
    name = "fix-xwayland-drags",
    match = {
        class = "^$",
        title = "^$",
        xwayland = true,
        float = true,
        fullscreen = false,
        pin = false,
    },

    no_focus = true,
})

-- Hyprland-run windowrule
hl.window_rule({
    name = "move-hyprland-run",
    match = { class = "hyprland-run" },

    move = "20 monitor_h-120",
    float = true,
})

require(configHome .. "/hypr/theme.lua")
pcall(require, configHome .. "/hypr/face.lua")
