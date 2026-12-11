# dotfiles

Multi-system Nix configuration for macOS and Linux machines.

## Systems

| System | Type | User | Description |
|--------|------|------|-------------|
| `m3-personal` | Darwin | isala | M3 Pro Personal MacBook Pro |

## Layout

```text
bin/
  post-rebuild.sh           # Links ~/.dotfiles, installs memory MCP adapter, syncs global AGENTS.md
nix/
  flake.nix                 # Entry point for nix-darwin, NixOS, and secretctl packages
  hosts/darwin/
    m3-personal.nix         # M3 Pro host config
  hosts/nixos/
    _template.nix           # Template for Linux servers
  home/
    isala.nix               # Home Manager user config
  modules/                  # Shared darwin, nixos, and home-manager modules
  pkgs/secretctl.nix        # secretctl Nix package
  secretctl/                # Policy-enforcing Bitwarden Secrets Manager CLI
workflows/base/
  AGENTS.md                 # Global agent bootstrap (points agents to Memory MCP)
  isala.rules               # Codex user rules
```

## Bootstrap & update

```fish
# Fresh macOS install
nix run nix-darwin --extra-experimental-features "nix-command flakes" -- switch --flake ~/Projects/dotfiles/nix#m3-personal

# Rebuild and run post-rebuild hook
darwin-rebuild switch --flake ~/Projects/dotfiles/nix#m3-personal
~/Projects/dotfiles/bin/post-rebuild.sh

# Update flake inputs
nix flake update --flake ~/Projects/dotfiles/nix
```

## Secret management

`secretctl` provides a policy-enforcing frontend for Bitwarden Secrets Manager on macOS and Linux. See [nix/secretctl/README.md](./nix/secretctl/README.md).
