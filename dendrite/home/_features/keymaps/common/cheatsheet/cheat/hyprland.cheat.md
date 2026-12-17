% hyprland, wm, keybinds, shortcuts

# INFO: The `!` commands below are `hl.dsp.*` Lua expressions, as required by
#       the Lua config engine (Hyprland >= 0.56): `hyprctl dispatch` wraps the
#       argument as `return hl.dispatch(<arg>)`, so legacy dispatcher syntax
#       (e.g. `exec`, `movefocus`) no longer parses.

## Launchers

# Application finder — Super+Space
echo "!hl.dsp.exec_cmd('hyde-shell rofilaunch d')"

# Window switcher — Super+Tab
echo "!hl.dsp.exec_cmd('hyde-shell rofilaunch w')"

# Keybind cheatsheet — Super+/
echo "!hl.dsp.exec_cmd('cheatsheet-navi')"

# Emoji picker — Super+Comma
echo "!hl.dsp.exec_cmd('hyde-shell emoji-picker')"

# Glyph picker — Super+Period
echo "!hl.dsp.exec_cmd('hyde-shell glyph-picker')"

# Clipboard history — Super+V
echo "!hl.dsp.exec_cmd('hyde-shell cliphist -c')"

# Menu layout options — Super+Shift+Space
echo "!hl.dsp.exec_cmd('hyde-shell rofiselect')"

# Power options — Super+Apostrophe
echo "!hl.dsp.exec_cmd('hyde-shell logoutlaunch')"

# Toggle dropdown terminal — Super+Ctrl+T
echo "!hl.dsp.exec_cmd('hyde-shell pypr console')"

# Open game launcher — Super+Shift+G
echo "!hl.dsp.exec_cmd('hyde-shell gamelauncher')"

# Toggle game mode — Super+Alt+G
echo "!hl.dsp.exec_cmd('hyde-shell gamemode')"

## Window Management

# Close focused window — Super+Q
echo "!hl.dsp.exec_cmd('hyde-shell dontkillsteam')"

# Toggle floating — Super+Y
echo "!hl.dsp.window.float({ action = 'toggle' })"

# Toggle grouping — Super+G
echo "!hl.dsp.group.toggle()"

# Toggle fullscreen — Super+Z
echo "!hl.dsp.window.fullscreen({ action = 'toggle' })"

# Toggle window pinning — Super+P
echo "!hl.dsp.exec_cmd('hyde-shell windowpin')"

# TODO: `togglesplit` has no `hl.dsp.*` equivalent yet in Hyprland 0.56.
# Toggle split orientation — Super+I
echo "!togglesplit"

# Change active group backwards — Super+Left
echo "!hl.dsp.group.prev()"

# Change active group forwards — Super+Right
echo "!hl.dsp.group.next()"

## Window Management — Focus

# Focus left — Super+J
echo "!hl.dsp.focus({ direction = 'l' })"

# Focus down — Super+K
echo "!hl.dsp.focus({ direction = 'u' })"

# Focus up — Super+L
echo "!hl.dsp.focus({ direction = 'd' })"

# Focus right — Super+Ç
echo "!hl.dsp.focus({ direction = 'r' })"

## Window Management — Move

# Move window left — Super+Shift+J
echo "!hl.dsp.window.move({ direction = 'l', group_aware = true })"

# Move window up — Super+Shift+K
echo "!hl.dsp.window.move({ direction = 'u', group_aware = true })"

# Move window down — Super+Shift+L
echo "!hl.dsp.window.move({ direction = 'd', group_aware = true })"

# Move window right — Super+Shift+Ç
echo "!hl.dsp.window.move({ direction = 'r', group_aware = true })"

## Window Management — Resize

# Resize window left — Super+Alt+J
echo "!hl.dsp.window.resize({ x = -30, y = 0, relative = true })"

# Resize window down — Super+Alt+K
echo "!hl.dsp.window.resize({ x = 0, y = 30, relative = true })"

# Resize window up — Super+Alt+L
echo "!hl.dsp.window.resize({ x = 0, y = -30, relative = true })"

# Resize window right — Super+Alt+Ç
echo "!hl.dsp.window.resize({ x = 30, y = 0, relative = true })"

## Workspaces

# Navigate to workspace N — Super+N (1-9, 0 for 10)
echo "!hl.dsp.focus({ workspace = '<workspace>' })"

# Toggle scratchpad — Super+S
echo "!hl.dsp.workspace.toggle_special()"

# Change to nearest empty workspace — Super+D
echo "!hl.dsp.focus({ workspace = 'empty' })"

# Change workspace backwards — Super+A
echo "!hl.dsp.focus({ workspace = 'r-1' })"

# Change workspace forwards — Super+F
echo "!hl.dsp.focus({ workspace = 'r+1' })"

# Move window to workspace N — Super+Shift+N (1-9, 0 for 10)
echo "!hl.dsp.window.move({ workspace = '<workspace>' })"

# Move window to scratchpad — Super+Shift+S
echo "!hl.dsp.window.move({ workspace = 'special' })"

# Move window silently to workspace N — Super+Alt+N (1-9, 0 for 10)
echo "!hl.dsp.window.move({ workspace = '<workspace>', follow = false })"

## Theming

# Change wallpaper — Super+Shift+W
echo "!hl.dsp.exec_cmd('hyde-shell wallpaper -SG')"

# Select theme — Super+Shift+T
echo "!hl.dsp.exec_cmd('hyde-shell themeselect')"

# Select animations — Super+Shift+Y
echo "!hl.dsp.exec_cmd('hyde-shell animations --select')"

# Select lock screen layout — Super+Shift+U
echo "!hl.dsp.exec_cmd('hyde-shell hyprlock --select')"

## Hardware Controls

# Toggle mute audio — XF86AudioMute
echo "!hl.dsp.exec_cmd('hyde-shell volumecontrol -o m')"

# Lower volume — XF86AudioLowerVolume
echo "!hl.dsp.exec_cmd('wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; hyde-shell volumecontrol -o d')"

# Raise volume — XF86AudioRaiseVolume
echo "!hl.dsp.exec_cmd('wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; hyde-shell volumecontrol -o i')"

# Toggle microphone — F7
echo "!hl.dsp.exec_cmd('hyde-shell volumecontrol -i m')"

# Previous track — XF86AudioPrev
echo "!hl.dsp.exec_cmd('playerctl previous')"

# Play/Pause — XF86AudioPlay
echo "!hl.dsp.exec_cmd('playerctl play-pause')"

# Next track — XF86AudioNext
echo "!hl.dsp.exec_cmd('playerctl next')"

# Increase brightness — XF86MonBrightnessUp
echo "!hl.dsp.exec_cmd('hyde-shell brightnesscontrol i')"

# Decrease brightness — XF86MonBrightnessDown
echo "!hl.dsp.exec_cmd('hyde-shell brightnesscontrol d')"

# Suspend — XF86PowerOff
echo "!hl.dsp.exec_cmd('playerctl pause; loginctl lock-session; systemctl suspend')"

# Toggle mirrored/extended display — XF86DisplayToggle
echo "!hl.dsp.exec_cmd('mirror-toggle')"
