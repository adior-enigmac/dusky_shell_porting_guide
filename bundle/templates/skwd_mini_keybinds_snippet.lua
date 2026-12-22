-- ==============================================================================
-- SKWD-MINI INTEGRATION KEYBINDS (Conflict-Free Safe Overlay)
-- ==============================================================================
-- Preserves all Dusky stock binds (SUPER+A Fullscreen, SUPER+D Float,
-- SUPER+Y Split, SUPER+E Files, SUPER+R Editor, SUPER+S Play/Pause,
-- SUPER+SHIFT+S Screenshot, SUPER+ALT+S Shader Menu).
-- Dynamic Multi-Shell dispatchers handle ALT+SPACE, SUPER+SPACE, SUPER+M,
-- SUPER+ESC, SUPER+V, ALT+9, and SUPER+ALT+SPACE per active shell.
-- ==============================================================================

local skwd_bin = os.getenv("HOME") .. "/.local/bin/"

-- 1. Dynamic Bar Toggle (ALT + 9: Waybar / Skwd Mini Bar / Serpantinum / iNiR)
pcall(hl.unbind, "ALT + 9")
hl.bind(
    "ALT + 9",
    hl.dsp.exec_cmd(os.getenv("HOME") .. "/user_scripts/hypr/smart_bar_toggle.sh"),
    { description = "Toggle Active Shell Bar", submap_universal = true }
)

-- 2. Dynamic Control Panel / Overview (SUPER + ALT + SPACE)
pcall(hl.unbind, "SUPER + ALT + SPACE")
hl.bind(
    "SUPER + ALT + SPACE",
    hl.dsp.exec_cmd(os.getenv("HOME") .. "/user_scripts/hypr/smart_panel.sh"),
    { description = "Toggle Control Panel / Overview (Shell Aware)", submap_universal = true }
)

-- 3. Skwd Mini Files (SUPER + SHIFT + E)
pcall(hl.unbind, "SUPER + SHIFT + E")
hl.bind(
    "SUPER + SHIFT + E",
    hl.dsp.exec_cmd(skwd_bin .. "skwd-files-mini"),
    { description = "Skwd Mini Files", submap_universal = true }
)

-- 4. Skwd Mini Now Playing (SUPER + ALT + SHIFT + P)
pcall(hl.unbind, "SUPER + ALT + SHIFT + P")
hl.bind(
    "SUPER + ALT + SHIFT + P",
    hl.dsp.exec_cmd(skwd_bin .. "skwd-mini-nowplaying --toggle"),
    { description = "Skwd Mini Now Playing", submap_universal = true }
)
