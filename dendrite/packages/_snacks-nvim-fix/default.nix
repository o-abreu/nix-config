# Patch snacks.nvim's win.lua to guard against stale parent window ids
# during nvim_open_win AND nvim_win_set_config.
#
# Root cause: snacks layout.lua:update_win copies `win = self.root.win`
# into each layout window's opts on every update(). If the root window
# was closed or replaced mid-update (a race when toggling explorer
# preview with fast focus switches), opts.win holds a dead id.
#
# Two call sites read opts.win and error with "Invalid window id: NNN":
#   - open_win (nvim_open_win): fixed by falling back to relative="editor"
#     so the float opens anyway. Upstream bug: snacks.nvim#1348, still
#     present on master as of 2026-08.
#   - update (nvim_win_set_config): reconfiguring an existing float whose
#     anchor died (e.g. picker preview refresh right after toggle_preview
#     in the explorer). Fixed by skipping the update, mirroring the guard
#     upstream already has in set_title; the next full update re-anchors.
# Both guards are no-ops while the parent is valid.
{ snacks-nvim }:
snacks-nvim.overrideAttrs (old: {
  patches = (old.patches or []) ++ [
    ./win-guard.patch
  ];
})
