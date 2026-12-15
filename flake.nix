{
  description = "A NixOS configuration with impermanence";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };

    nixpkgs-stable = {
      url = "github:nixos/nixpkgs/nixos-26.05";
      flake = false;
    };

    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    preservation.url = "github:nix-community/preservation";

    sops-nix = {
      url = "github:mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # INFO: himalaya 3.0.0 from upstream. nixpkgs is still on 2.2.1, and only
    # 3.0.0 ships the `himalaya mcp` stdio server the agents consume
    # (read-only by default; --allow-write/--allow-send opt in). First build
    # compiles the crate from source (~193 derivations, no substituters).
    himalaya.url = "github:pimalaya/himalaya";

    wrappers = {
      url = "github:Lassulus/wrappers";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    import-tree.url = "github:vic/import-tree";

    # INFO: Desktop environment
    hydenix = {
      url = "github:richen604/hydenix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    stylix.url = "github:nix-community/stylix/master";

    # INFO: Piper TTS voice models, pinned from HuggingFace
    # (rhasspy/piper-voices, tag v1.0.0). Consumed by the resident Piper HTTP
    # server backing Foliate's Read Aloud — see
    # home/features/programs/gui/office/foliate.nix. All four voices are
    # commercial-permissive (see each voice's MODEL_CARD upstream).
    piper-voice-lessac = {
      url = "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/en/en_US/lessac/high/en_US-lessac-high.onnx";
      type = "file";
      flake = false;
    };
    piper-voice-lessac-config = {
      url = "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/en/en_US/lessac/high/en_US-lessac-high.onnx.json";
      type = "file";
      flake = false;
    };
    piper-voice-faber = {
      url = "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/pt/pt_BR/faber/medium/pt_BR-faber-medium.onnx";
      type = "file";
      flake = false;
    };
    piper-voice-faber-config = {
      url = "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/pt/pt_BR/faber/medium/pt_BR-faber-medium.onnx.json";
      type = "file";
      flake = false;
    };

    # INFO: System and hardware
    systems.url = "github:nix-systems/default-linux";
    nixos-hardware.url = "github:nixos/nixos-hardware/master";

    # INFO: Provide the Comma tool
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # INFO: Nixvim
    nixvim.url = "github:nix-community/nixvim/main";

    neotest-nix.url = "github:khaneliman/neotest-nix";

    alpha-ascii-nvim = {
      url = "github:nhattVim/alpha-ascii.nvim/main";
      flake = false;
    };

    qalc-nvim = {
      url = "github:Apeiros-46B/qalc.nvim/main";
      flake = false;
    };

    sshfs-nvim = {
      url = "github:uhs-robert/sshfs.nvim/main";
      flake = false;
    };

    vim-slime-cells = {
      url = "github:Klafyvel/vim-slime-cells/main";
      flake = false;
    };

    presenterm-nvim = {
      url = "github:Piotr1215/presenterm.nvim";
      flake = false;
    };

    crazy-coverage-nvim = {
      url = "github:mr-u0b0dy/crazy-coverage.nvim/main";
      flake = false;
    };

    markdown-plus-nvim = {
      url = "github:YousefHadder/markdown-plus.nvim/main";
      flake = false;
    };

    nvim-prose = {
      url = "github:skwee357/nvim-prose/main";
      flake = false;
    };

    # INFO: Zotero citation picker for snacks.nvim (snacks.picker port of
    # jmbuhr/telescope-zotero.nvim). Reads the local Zotero sqlite DB and appends
    # picked entries to the project bibliography.
    snacks-zotero-nvim = {
      url = "github:Chiarandini/snacks-zotero.nvim";
      flake = false;
    };

    # INFO: OpenCode
    # nixpkgs' vimPlugins.opencode-nvim is v1.0.2, which only supports opencode
    # v1 (`--port` + pgrep/lsof discovery). Upstream v2 support (daemon
    # discovery via ~/.local/state/opencode/service.json) exists only on
    # `main` — no v2-compatible release tag has been published yet.
    opencode-nvim = {
      url = "github:nickjvandyke/opencode.nvim/main";
      flake = false;
    };

    anthropics-skills = {
      url = "github:anthropics/skills";
      flake = false;
    };

    # INFO: Pedagogical skills for the `learn` agent (tools/learn-skills.nix).
    # MIT licensed. Pinned by rev rather than branch: these are prompts, so an
    # upstream edit changes agent behaviour and must be a deliberate bump.
    neurofoo-agent-skills = {
      url = "github:neurofoo/agent-skills/0e7ac2aa4d094352a082ebeedf1dbb4c52b77782";
      flake = false;
    };

    patricio-skills = {
      url = "github:patricio0312rev/skills/79ea6af485698b31060b63f0066f712560757b29";
      flake = false;
    };

    # INFO: Scientific tooling skills (sympy, paper-lookup,
    # scientific-critical-thinking). MIT licensed and pinned by rev for the same
    # reason as the pedagogical skills above: they are prompts, so an upstream
    # edit changes agent behaviour and must be a deliberate bump.
    k-dense-agent-skills = {
      url = "github:k-dense-ai/scientific-agent-skills/a25cf9ec00e2745d03f8704acf6f6919694ccd9a";
      flake = false;
    };

    upstash-context7 = {
      url = "github:upstash/context7";
      flake = false;
    };

    hyprmcp = {
      url = "github:stefanoamorelli/hyprmcp/master";
      flake = false;
    };

    # INFO: Asta (research skills + `asta` CLI). Keep this tag equal to the
    # PLUGIN_VERSION embedded in the plugin's skills, otherwise the `asta-cli`
    # skill tries to `uv tool install` at runtime. See TODO.md.
    asta-plugins = {
      url = "github:allenai/asta-plugins/v0.106.0";
      flake = false;
    };

    # INFO: Zotero MCP / zotero-cli (github:54yyyu/zotero-mcp). `flake = false`;
    # pkgs/zotero-mcp builds the CLI via uv2nix and tools/zotero vendors the
    # bundled skill. Keep the tag in sync with pkgs/zotero-mcp/uv.lock (TODO.md).
    zotero-mcp = {
      url = "github:54yyyu/zotero-mcp/v0.13.3";
      flake = false;
    };

    # INFO: Python packaging for the `asta` CLI (pkgs/asta).
    pyproject-nix = {
      url = "github:pyproject-nix/pyproject.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    uv2nix = {
      url = "github:pyproject-nix/uv2nix";
      inputs.pyproject-nix.follows = "pyproject-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    pyproject-build-systems = {
      url = "github:pyproject-nix/build-system-pkgs";
      inputs.pyproject-nix.follows = "pyproject-nix";
      inputs.uv2nix.follows = "uv2nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # INFO: Yazi
    nix-yazi-plugins = {
      url = "github:lordkekz/nix-yazi-plugins";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    cd-git-root = {
      url = "github:ciarandg/cd-git-root.yazi";
      flake = false;
    };

    faster-piper = {
      url = "github:alberti42/faster-piper.yazi";
      flake = false;
    };

    smart-arrow = {
      url = "github:jessefarinacci/smart-arrow.yazi";
      flake = false;
    };

    yaziline = {
      url = "github:llanosrocas/yaziline.yazi";
      flake = false;
    };

    # INFO: WezTerm
    tabline-wez = {
      url = "github:michaelbrusegard/tabline.wez";
      flake = false;
    };

    smart-splits-nvim = {
      # INFO: Pinned to v2.1.1-final (last release shipping the built-in
      # WezTerm plugin). The v3 rework removed the terminal integration from
      # this repo entirely, which broke `require("plugins.smart-splits-nvim")`
      # at WezTerm startup. Pin until pane navigation moves to herdr.
      url = "github:mrjones2014/smart-splits.nvim?ref=v2.1.1-final";
      flake = false;
    };

    wezterm-unicode-input = {
      url = "github:de-abreu/wezterm-unicode-input";
      flake = false;
    };

    # INFO: Zotero
    firefox-addons = {
      url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    vortriz-nur = {
      url = "github:Vortriz/nur-packages";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  outputs = inputs:
    inputs.flake-parts.lib.mkFlake {inherit inputs;} (inputs.import-tree ./dendrite);
}
