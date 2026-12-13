# INFO: `a` in compose: yazi as the attachment picker (the same
# --chooser-file mechanism neomd uses; see the compose macro in
# `keymaps/common/neomutt.nix`). The script writes a muttrc fragment with
# `push` lines that the macro sources right after; an empty selection writes
# only a comment, keeping the source a no-op.
{pkgs, ...}: {
  home.packages = let
    mailPicker = pkgs.writeShellApplication {
      name = "mail-picker";
      runtimeInputs = [
        pkgs.yazi
        pkgs.coreutils
      ];
      text = ''
        rc="/tmp/mail-attach.rc"
        chooser="$(mktemp)"
        trap 'rm -f "$chooser"' EXIT

        yazi --chooser-file="$chooser" ''${NEOMAIL_PICKER_DIR:-}

        {
          echo '# mail-picker: attach commands (sourced by the compose macro)'
          if [ -s "$chooser" ]; then
            while IFS= read -r path; do
              [ -n "$path" ] || continue
              path="$(realpath -e "$path")" || continue
              printf 'push "<attach-file>%s<enter>"\n' "$path"
            done < "$chooser"
          fi
        } > "$rc"
      '';
    };
  in [mailPicker];
}
