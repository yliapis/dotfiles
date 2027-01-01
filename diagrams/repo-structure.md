# Repo structure

What are the main parts of this repo, and where does each one end up?

```mermaid
flowchart TB
  subgraph repo["dotfiles repo"]
    mac["scripts/<br/>Mac settings,<br/>Pi-hole, SSH"]
    pkgs["Brewfile<br/>mas.Brewfile<br/>scripts/<br/>install-*.sh"]
    home["home-config/<br/>vim, tmux, shell,<br/>Cursor MCP"]
    subgraph ai["ai-coding/"]
      plugins["plugins/<br/>commands<br/>skills<br/>agents"]
      hooks["hooks/<br/>cloud agent<br/>setup"]
    end
    mirrors["Project mirrors<br/>.agents .claude<br/>.cursor .pi<br/>.opencode"]
  end

  subgraph machine["Your machine"]
    macos["macOS settings<br/>and services"]
    apps["Apps and<br/>CLI tools"]
    dots["Dotfiles in ~"]
    tools["AI tools in ~<br/>.agents .claude<br/>.cursor .pi/agent<br/>.config/opencode"]
  end
  vm["Cloud agent VM"]

  mac -->|"own make targets"| macos
  pkgs -->|"make install<br/>make refresh"| apps
  home -->|"make install"| dots
  plugins -->|"make sync"| tools
  plugins -->|"make mirrors"| mirrors
  mirrors -->|"make sync<br/>(.pi only)"| tools
  hooks -->|"make mirrors<br/>(.claude only)"| mirrors
  hooks -->|"runs at boot"| vm
  mirrors -->|"cloned with<br/>the repo"| vm
```

Arrows run from a source to the place it is copied, installed, or run. The label
is the command that does it. `make install` and `make refresh` also run
`make sync`.

- `make refresh` skips `mas.Brewfile` unless you set `BREW_BUNDLE_MAS=1`.
- The project mirrors are generated. Edit `ai-coding/plugins/` and
  `ai-coding/hooks/` instead.
- `.agents` gets skills only, and `.pi` gets commands only.
- On the cloud VM, Cursor runs `ai-coding/hooks/` directly. Claude Code runs the
  copy in `.claude/hooks/`.
- The cloud VM clones this repo, so the project mirrors are already there and no
  sync runs at boot. Cloud agents on other repos do not get them. For those, add
  this repo as a plugin marketplace in your Claude or Cursor account.

Not drawn:

- `backlog/` (work items), `docs/`, and `prompts/`, which no script installs.
- `ai-coding/indexes/`, generated from the plugins by `make skills-index` and
  `make commands-index`.
- `ai-coding/parameters/`, `samples/`, and `trajectories/`, which are reference
  material.
- The `marketplace.json` files in `.claude-plugin/`, `.cursor-plugin/`, and
  `.agents/plugins/`, which `make sync` copies along with the plugins.
- `scripts/snap-installs.sh`, which you run by hand.

`repo-structure.png` is a render of this diagram. Render it again after you
change the source.
