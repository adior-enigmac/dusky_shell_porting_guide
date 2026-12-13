-- ==============================================================================
-- SKWD-MINI INTEGRATION KEYBINDS (Conflict-Free Safe Overlay)
-- ==============================================================================
-- Note: Standard Multi-Shell keys (ALT+SPACE Launcher, SUPER+SPACE Control
-- Panel, SUPER+ESC Power Menu, SUPER+M Lock Screen, SUPER+V Clipboard) are
-- automatically routed to skwd-mini via smart_*.sh when skwd-mini is active.
-- These bindings add skwd-mini-specific tools without overwriting Dusky keys
-- (SUPER+E, SUPER+R, SUPER+S).
-- ==============================================================================

local skwd_bin = os.getenv("HOME") .. "/.local/bin/"
local skwd_sock = (os.getenv("XDG_RUNTIME_DIR") or ("/run/user/" .. (os.getenv("UID") or "1000"))) .. "/skwd-mini-bar/control.sock"

-- 1. Skwd Mini Settings (SUPER + Y)
pcall(hl.unbind, "SUPER + Y")
hl.bind(
    "SUPER + Y",
    hl.dsp.exec_cmd(skwd_bin .. "skwd-settings-mini --toggle"),
    { description = "Skwd Mini Settings", submap_universal = true }
)

-- 2. Skwd Mini Control Panel (SUPER + A)
pcall(hl.unbind, "SUPER + A")
hl.bind(
    "SUPER + A",
    hl.dsp.exec_cmd(skwd_bin .. 'skwd-mini --panel --bar-socket "' .. skwd_sock .. '"'),
    { description = "Skwd Mini Control Panel", submap_universal = true }
)

-- 3. Toggle Skwd Mini Bar (SUPER + D)
pcall(hl.unbind, "SUPER + D")
hl.bind(
    "SUPER + D",
    hl.dsp.exec_cmd("systemctl --user is-active --quiet skwd-mini.service && systemctl --user stop skwd-mini.service || systemctl --user start skwd-mini.service"),
    { description = "Toggle Skwd Mini Bar", submap_universal = true }
)

-- 4. Skwd Mini Files (SUPER + CTRL + F)
pcall(hl.unbind, "SUPER + CTRL + F")
hl.bind(
    "SUPER + CTRL + F",
    hl.dsp.exec_cmd(skwd_bin .. "skwd-files-mini"),
    { description = "Skwd Mini Files", submap_universal = true }
)

-- 5. Skwd Mini Now Playing (SUPER + SHIFT + S)
pcall(hl.unbind, "SUPER + SHIFT + S")
hl.bind(
    "SUPER + SHIFT + S",
    hl.dsp.exec_cmd(skwd_bin .. "skwd-mini-nowplaying --toggle"),
    { description = "Skwd Mini Now Playing", submap_universal = true }
)

-- 6. Skwd Mini Sound EQ (SUPER + ALT + S)
pcall(hl.unbind, "SUPER + ALT + S")
hl.bind(
    "SUPER + ALT + S",
    hl.dsp.exec_cmd(skwd_bin .. "skwd-sound-mini"),
    { description = "Skwd Mini Sound EQ", submap_universal = true }
)
