# AGENTS.md

Coding agent instructions for this NixOS configuration repository.

## Project Overview

This is a NixOS flake-based configuration using:

- **home-manager** for user-level configuration
- **sops-nix** for secrets management
- **disko** for disk partitioning
- **preservation** for tmpfs based impermanence
- **nixvim** for Neovim configuration

## Build Commands

### Rebuild NixOS System

> [!WARNING] Never execute the following command
>
> Only the user should trigger it.

```bash
nh os switch -- --show-trace
```

### Check Flake

```bash
nix flake check
```

### Evaluate without Building

```bash
nix eval .#nixosConfigurations.pioneer2.config.system.build.toplevel
```

### Update Flake Inputs

```bash
nix flake update              # Update all inputs
nix flake update nixpkgs       # Update specific input
```

### Enter Dev Shell

```bash
nix develop
# or
nix-shell
```

## Testing

Run `nix flake check` to validate the flake evaluates correctly.

## Task Tracking (TODO.md)

Outstanding work is tracked in `TODO.md` at the repository root.

- Manage `TODO.md` as part of the work: once a task is actually completed, check
  it off and remove it (or move it to a completed section) so the file only
  reflects remaining work.
- If a new task is discovered while working, add it to `TODO.md` so it is not
  lost.
- Keep entries concise and actionable, with enough context (file paths, why) to
  pick the task up later.
- Do not leave `TODO.md` stale: it must be accurate at the end of every task.

## Project Structure

```
.
├── flake.nix           # Flake entry point (mkFlake over import-tree ./dendrite)
├── dendrite/           # Top-level flake-parts modules (dendritic pattern)
│   ├── base.nix        #   flake systems + dendrite.{nixos,home,users,hosts} opts
│   ├── hosts.nix       #   dendrite.hosts.<name> option + nixosConfigurations loop
│   ├── hosts/          #   one file per host (pioneer2.nix: host declaration)
│   ├── nixos/            #   nixos/default.nix: shared aggregate;
│   │                     #   nixos/home-integration.nix: HM-in-NixOS wiring
│   │                     #   (loops dendrite.users)
│   ├── users.nix       #   dendrite.users.<name> option (account declarations)
│   ├── users/          #   one file per user (abreu.nix: account + HM entry)
│   ├── home.nix        #   shared HM feature aggregate (features, modules)
│   ├── nix-experimental.nix  # nix settings/registry (closure over constants)
│   ├── packages.nix    #   perSystem packages + easyOverlay overlayAttrs
│   ├── overlays.nix    #   flake.overlays from overlays/
│   └── shells.nix      #   perSystem devShells
├── hosts/              # NixOS host modules (features/, common/) — inner eval
├── home/               # Home Manager configurations — inner eval
│   ├── abreu/          # User-specific home config (git, mail accounts)
│   └── features/       # Modular feature sets
│       ├── desktop-environment/
│       ├── keymaps/
│       └── programs/
├── modules/            # Custom NixOS, HM, and nixvim modules (lower-class)
│   ├── nixos/          # NixOS modules
│   ├── home-manager/   # Home Manager modules
│   └── nixvim/         # Portable nixvim plugin modules
├── overlays/           # Nixpkgs overlays
├── pkgs/                # Custom packages
└── secrets/            # sops-nix encrypted secrets
```

## Code Style Guidelines

### Nix Formatting

- **Indent:** 2 spaces
- **Pipe operators:** Use `|>` for transformations (enabled via experimental
  features)
- **Attributes:** Place `options` before `config` in modules

### Module Structure

Follow this pattern for custom modules:

```nix
{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  inherit (types) package str;  # Import needed types
  cfg = config.programs.my-module;
in {
  options.programs.my-module = {
    enable = mkEnableOption "description";

    someOption = mkOption {
      type = str;
      default = "value";
      description = "What this option does";
    };
  };

  config = mkIf cfg.enable {
    # Implementation
  };
}
```

### Importing Modules

The module `import-tree` recursively imports all nix files in a directory tree,
with some exceptions.

Use import-tree anywhere you have an imports list:

```nix
{ config, ... }: {
  imports = [ (import-tree ./modules) ];
}
```

This recursively discovers all `.nix` files under `./modules` and imports them.

#### What Gets Imported?

Given this tree:

```
modules/
  networking.nix
  desktop/
    sway.nix
  _private/
    helper.nix
```

`import-tree ./modules` imports `networking.nix` and `desktop/sway.nix`. The
`_private/` directory is skipped because paths with `/_` are ignored by default.

> [!TIP]
>
> Use `/_` prefixed directories for helper files, library code, or anything you
> don’t want auto-imported.

### Comments

Use `# INFO:` prefix for section headers:

```nix
# INFO: Hydenix desktop environment
{
  ...
}
```

### Home Manager Patterns

**Environment variables:**

```nix
home.sessionVariables.MY_VAR = "value";
```

**Shell init (for fish):**

```nix
programs.fish.shellInit = ''
  export MY_VAR=value
'';
```

**sops secrets:**

```nix
sops.secrets = lib.genAttrs [
  "api-keys/service-name"
] (_: { });
```

## Dendritic Pattern

`flake.nix` evaluates **one** top-level configuration:
`mkFlake { inherit inputs; } (inputs.import-tree ./dendrite)`. Every file in
`dendrite/` is a top-level (flake-parts class) module, auto-imported.

- **Lower-class modules are values.** NixOS and home-manager modules merge
  into the `dendrite.nixos` / `dendrite.home` aggregate options
  (`types.deferredModule`, declared in `dendrite/base.nix` and
  `dendrite/users.nix`). Contributors assign inner modules from anywhere;
  `dendrite/hosts/default.nix` passes `config.dendrite.nixos` **by value**
  into `nixosSystem`, and `dendrite/nixos/home-integration.nix` loops
  `config.dendrite.users` into `home-manager.users.*` (each user's module
  value is a closure over the top-level config).
- **Users and hosts are declared, not hardcoded.** Add a user by creating
  `dendrite/users/<name>/`: it fills `dendrite.users.<name>` (uid, groups,
  `passwordSecret`, `autoLogin`) and defines the account's `module`, which
  imports the shared `dendrite.home` aggregate plus account-specific HM
  modules. The user↔host matrix is explicit: `hosts` (default `[]` = every
  host) lists which `dendrite.hosts` attribute names the account exists on;
  per-host filtering happens in `dendrite/nixos/home-integration.nix` against
  the `dendriteHostName` constant injected by `dendrite/hosts/default.nix`.
  The account's NixOS-side settings go in `nixosModule` (applied only on the
  hosts in `hosts`) — never in a bare `dendrite.nixos` assignment, which is
  broadcast to every host. Add a host by creating
  `dendrite/hosts/<name>/`: it fills `dendrite.hosts.<name>.module`
  (host-specific NixOS settings + its `_features` tree);
  `dendrite/hosts/default.nix` loops the map into `flake.nixosConfigurations`.
  `dendrite/nixos/home-integration.nix` contains no username;
  `dendrite/nixos/default.nix` no hostname. `home-integration` binds
  `_module.args.hmConfigs` (per-user HM configs) for inner NixOS
  consumers like home-preservation, which loops over them — scoped to
  the host's users via `dendrite.users.<name>.hosts`.
- **No specialArgs pass-thru of computed values.** The lower evals receive
  only the constants `inputs` (and `system` for HM, needed at import/merge
  time). Everything computed at the flake level (overlays,
  experimental-features, HM module values) reaches a lower eval as a
  **closure** captured by a top-level module.
- **`import-tree` is always called explicitly** as `inputs.import-tree` (in
  top-level and lower-class modules alike; no `_module.args` alias). It skips
  any path containing `/_`, and re-rooting it at a directory sidesteps that
  filter for the rooted tree itself.
- **Class boundaries**: files under `hosts/` and `home/` are *inner* NixOS /
  HM modules (eval-local args only: `pkgs`, `config`, `lib`, `inputs`,
  `persistentPath`, `hmConfigs`, ...). Files under `dendrite/` are top-level
  modules. `pkgs/` and `overlays/` are callPackage-style, not modules.

## Secrets Management

When adding new API keys or secrets:

1. Add the secret to `secrets/users/abreu.yaml` using sops:

   ```bash
   sops secrets/users/abreu.yaml
   ```

2. Reference in Nix config:

   ```nix
   sops.secrets."api-keys/my-service" = {};
   programs.fish.shellInit = ''
     export MY_API_KEY=(cat ${config.sops.secrets."api-keys/my-service".path})
   '';
   ```

## Naming Conventions

- **Files:** `kebab-case.nix`
- **Directories:** `kebab-case`
- **Options:** `camelCase` for option names
- **Variables:** `camelCase` for local variables

## Key Experimental Features

Enabled by default:

- `nix-command`
- `flakes`
- `pipe-operators`

## Common Tasks

### Adding a New Program

Create a module in `home/features/programs/cli/`:

```nix
{ pkgs, ... }:
{
  programs.my-program = {
    enable = true;
    package = pkgs.my-package;
    settings = { ... };
  };
}
```

### Adding a New Host

1. Create `hosts/hostname/features/` with `hardware-configuration.nix` and
   feature modules
2. Create `dendrite/hosts/hostname.nix` — picked up automatically, no list
   to edit:

   ```nix
   {
     inputs, ...
   }: {
     dendrite.hosts.hostname.module = { config, lib, pkgs, inputs, ... }: {
       imports = [ (inputs.import-tree [ ../../hosts/hostname/features ]) ];
       _module.args.persistentPath = "/persistent";
       # host-specific settings (networking, boot, secrets, ...)
     };
   }
   ```

   The host name comes from the attribute; `dendrite/hosts.nix` turns the
   map into `flake.nixosConfigurations`. Shared NixOS configuration (sops,
   preservation, comma, overlays, `hosts/common`, `modules/nixos`) applies
   to every host through the `dendrite.nixos` aggregate (`dendrite/nixos.nix`)
   — only host-specific settings belong in the declaration.

### Adding a Custom Module

1. Create the module in `dendrite/nixos/_modules/` (NixOS) or
   `dendrite/home/_modules/` (Home Manager) — files are picked up
   automatically: `dendrite/nixos/default.nix` and `dendrite/home/default.nix`
   import-tree those directories into the `dendrite.nixos` / `dendrite.home`
   aggregates. No exporter list to maintain.
2. `_`-prefix the filename (or directory) to keep a file out of the
   aggregates (helper files, deliberately-disabled config): import-tree
   ignores any path containing `/_`.
3. nixvim plugin modules are nixvim-class, *not* HM-class (they use nixvim's
   extended `lib.nixvim`, which only exists inside the nixvim module system).
   They live co-located with their consumer:
   `dendrite/home/_features/programs/cli/nixvim/_modules/`. The feature's
   `default.nix` imports them with `inputs.import-tree ./_modules`; the
   `_` prefix keeps them out of the `dendrite.home` aggregate sweep, and
   re-rooting import-tree at the `_modules` directory sidesteps the filter.

### Overlay Pattern

Overlays are split into per-concern files in `overlays/` and aggregated by
`overlays/default.nix`. The flake exposes them as `flake.overlays`
(`dendrite/overlays.nix`); the NixOS eval applies them in
`dendrite/nixos.nix` (easyOverlay's `default` overlay last).

#### Fragment Types

Fragments come in two shapes:

**Bare overlays** — no `inputs` wrapper, use `final: prev:` directly:

```nix
# overlays/yazi.nix, overlays/additions.nix, overlays/snacks.nix
final: prev: {
  my-package = final.callPackage ../pkgs/my-package { };
}
```

**Wrapper overlays** — need access to `inputs` (e.g. `nixpkgs-unstable`):

```nix
# overlays/unstable-packages.nix, overlays/firefox-addons.nix
{ inputs, ... }:
final: _prev: {
  unstable = import inputs.nixpkgs-unstable {
    system = final.stdenv.hostPlatform.system;
  };
}
```

#### Aggregation in default.nix

`overlays/default.nix` uses `from` for wrapper-style overlays and plain `import`
for bare overlays:

```nix
{ inputs, ... }:
let
  lib = inputs.nixpkgs.lib;
  from = path: import path { inherit inputs; };
in
{
  additions = import ./additions.nix;          # bare
  unstable-packages = from ./unstable-packages.nix;  # wrapper
  firefox-addons = from ./firefox-addons.nix;         # wrapper
  yazi-plugins = inputs.nix-yazi-plugins.overlays.default;
  modifications = lib.composeManyExtensions [
    (import ./yazi.nix)    # bare
    (import ./snacks.nix)  # bare
  ];
}
```

**Important:** Do not apply `from` to bare overlays — applying `{ inputs }` to a
bare `final: prev:` overlay binds `final = { inputs }`, breaking the overlay
contract and producing "attempt to call a set" errors.

#### Adding a New Overlay Fragment

1. Create `overlays/my-feature.nix` as a bare overlay (`final: prev: { ... }`)
2. If it needs `inputs`, use the wrapper form (`{ inputs, ... }: final: prev: { ... }`)
3. Wire it into `overlays/default.nix`:
   - Add to the attrset directly: `my-feature = import ./my-feature.nix;`
   - Or compose via `modifications`: add to the `composeManyExtensions` list

## Important Files

- `.sops.yaml` - Sops configuration
- `secrets/users/abreu.yaml` - User secrets (encrypted)
- `secrets/hosts/argo.yaml` - Host secrets (encrypted)
