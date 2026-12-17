# INFO: Yazi as neomutt's attachment picker (`a` in compose; the same
#       --chooser-file mechanism neomd uses). Writes a muttrc fragment with
#       `push` lines that the macro sources right after; an empty selection
#       writes only a comment, keeping the source a no-op.
{
  pkgs,
  ...
}:
pkgs.writeShellApplication {
  name = "mail-picker";
  runtimeInputs = with pkgs; [
    yazi
    coreutils
  ];
  text = ''
    rc="/tmp/mail-attach.rc"
    chooser="$(mktemp)"
    trap 'rm -f "$chooser"' EXIT

    # INFO: The dir is passed as yazi's positional argument only when set —
    #       quoting the expansion unconditionally would hand yazi an
    #       empty-string path. (SC2086 blocks the writeShellApplication
    #       build via shellcheck.)
    if [ -n "''${NEOMAIL_PICKER_DIR:-}" ]; then
      yazi --chooser-file="$chooser" "$NEOMAIL_PICKER_DIR"
    else
      yazi --chooser-file="$chooser"
    fi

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
}
