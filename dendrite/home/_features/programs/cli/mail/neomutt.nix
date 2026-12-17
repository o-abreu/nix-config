# INFO: The neomutt client: global configuration and mailcap. Per-account
# settings (OAuth refresh commands, special folders, archive macros) live
# with the accounts in `home/abreu/_mail/accounts/`; the keybinds in
# `features/keymaps/{abnt2,common}/neomutt*`. The `alternates` list derives
# from the account declaration (via `./_accounts.nix`), so replies go out
# from the address the mail arrived at without a second list to maintain.
{
  config,
  lib,
  pkgs,
  ...
}: let
  accounts = import ./_accounts.nix {inherit config lib pkgs;};
in {
  programs.neomutt = {
    enable = true;
    editor = "nvim";
    unmailboxes = true;
    checkStatsInterval = 90;

    settings.mailcap_path = "'${config.xdg.configHome}/neomutt/mailcap'";

    extraConfig = ''
      # Render HTML in the pager with numbered links; remote images are never
      # fetched, so tracking (spy) pixels never fire.
      # NOTE: the installed neomutt (20260616) still spells these commands
      # `auto_view`/`alternative_order`; upstream renamed them to
      # `auto-view`/`alternative-order` after this release.
      auto_view text/html
      alternative_order text/plain text/html

      # Replies go out from the address the mail arrived at
      alternates ${lib.concatMapStringsSep " " (a: ''"${a.address}"'') (lib.attrValues accounts.neomuttAccounts)}
      set reverse_name = yes

      # Screener pass on every mail check (reactive; unknown senders stay in
      # the INBOX unless mail-screen runs with --toscreen)
      set timeout = 60
      timeout-hook "${pkgs.mail-screen}/bin/mail-screen 25 >/dev/null 2>&1"
    '';
  };

  xdg.configFile."neomutt/mailcap".text = ''
    text/html; ${pkgs.lynx}/bin/lynx -dump -number_links -width ''${COLUMNS:-80} %s; nametemplate=%s.html; copiousoutput
  '';

  # Runtime dependency of the compose `Y` macro (markdown -> HTML) in
  # `keymaps/common/neomutt.nix`.
  home.packages = [pkgs.pandoc];
}
