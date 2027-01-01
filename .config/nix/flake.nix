{
  description = "My Darwin system flake";

  # ---‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑
  # Binary cache configuration (Cachix)
  # Add as many public or private caches as you like.
  # The public keys come from the cache page on https://app.cachix.org.
  nixConfig = {
    extra-substituters = [
      "https://benjasper.cachix.org" # your own cache
      "https://nix-community.cachix.org" # popular public cache
      "https://cache.numtide.com" # llm-agents cache
    ];

    extra-trusted-public-keys = [
      # benjasper.cachix.org public key
      "benjasper.cachix.org-1:vy2BNZSDmHNDJXDaeHaXPlh4oumXSW2Z+6a42WBNzH0="
      # nix‑community public key
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      # llm-agents cache public key
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
    ];
  };
  # ---‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑‑

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nix-darwin.url = "github:LnL7/nix-darwin";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    nix-homebrew.url = "github:zhaofengli-wip/nix-homebrew";

    llm-agents.url = "github:numtide/llm-agents.nix";

    neorex.url = "github:alexrlocke/neorex";
    neorex.inputs.nixpkgs.follows = "nixpkgs"; # reuse your nixpkgs instead of a second copy

    rexctl = {
      url = "git+ssh://benjaminjasper.com@tangled.org/did:plc:jsisthnx27maev65bp3apt26";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{
      self,
      nix-darwin,
      nixpkgs,
      nix-homebrew,
      llm-agents,
      neorex,
      rexctl,
    }:
    let
      commonSystemPackages = pkgs: [
        # Development
        pkgs.atlas
        pkgs.bat
        pkgs.buf # for buf connect
        pkgs.bun
        pkgs.btop
        pkgs.git
        pkgs.git-lfs
        pkgs.github-cli
        pkgs.delta
        pkgs.grpcurl # for buf
        pkgs.go-protobuf # for buf
        pkgs.godot
        pkgs.protobuf
        pkgs.protoc-gen-connect-go # for buf
        pkgs.protoc-gen-doc
        pkgs.lazygit
        pkgs.neovim
        pkgs.rtk
        pkgs.fastfetch
        pkgs.zoxide
        pkgs.starship
        pkgs.uv
        pkgs.fd
        pkgs.ripgrep
        pkgs.fzf
        pkgs.sqlite
        pkgs.sqlc
        pkgs.wget

        # Languages
        pkgs.go_1_27
        pkgs.go-task
        (pkgs.php83.buildEnv {
          extensions = (
            { enabled, all }:
            enabled
            ++ (with all; [
              grpc
              apcu
              memcached
              imagick
            ])
          );
        })
        pkgs.php83Packages.composer
        pkgs.pyright
        pkgs.rustup
        pkgs.lua
        pkgs.zig

        # Language Servers and Language Tools
        pkgs.biome
        pkgs.clang-tools
        pkgs.delve
        pkgs.gcc
        pkgs.gopls
        pkgs.go-tools
        pkgs.golangci-lint
        pkgs.gotestsum
        pkgs.graphql-language-service-cli
        pkgs.hclfmt
        pkgs.intelephense
        pkgs.lua-language-server
        pkgs.mago
        pkgs.nixfmt
        pkgs.nil
        pkgs.prettierd
        pkgs.protols
        pkgs.pkg-config-unwrapped # needed for protols
        pkgs.stylua
        pkgs.sql-formatter
        pkgs.tailwindcss-language-server
        pkgs.taplo
        pkgs.templ
        pkgs.tree-sitter
        pkgs.vscode-langservers-extracted # Contains HTML, CSS, ESLint and JSON
        pkgs.vtsls
        pkgs.yaml-language-server

        # Tools
        pkgs.ansible
        pkgs.acli
        pkgs.cachix
        pkgs.eza
        pkgs.eas-cli
        pkgs.croc
        pkgs.gnupg
        pkgs.gnugrep
        pkgs.glow
        pkgs.jinja2-cli
        pkgs.ncdu
        pkgs.ffmpeg_6
        pkgs.k6
        pkgs.tuicr
        pkgs.antidote
        pkgs.mise
        pkgs.watchman
        pkgs.wrangler
      ];

      darwinSystemPackages = pkgs: [
        pkgs.cocoapods # for swift
        pkgs.nomad
        pkgs.obsidian
        pkgs.signal-desktop
      ];

      llmAgentsPackages =
        pkgs: with llm-agents.packages.${pkgs.stdenv.hostPlatform.system}; [
          codex
          opencode
          fx
          claude-code
          antigravity-cli
        ];

      neorexPackages = pkgs: [ neorex.packages.${pkgs.stdenv.hostPlatform.system}.default ];

      # Prebuilt release binary from tangled.org/core; compiling from source uses
      # fat LTO and OOMs smaller hosts like personal-server.
      tangledPackages =
        pkgs:
        let
          version = "0.1.0";
          system = pkgs.stdenv.hostPlatform.system;
          hashes = {
            aarch64-linux = "sha256-zEFhiSABnL8HAVoRDfVLQmrqyYG7fFgJ6gxw6NoV/9U=";
            x86_64-linux = "sha256-lEWQ8ib2BEf4kYb+scBih+sUYIQ9rOxXU+QVCBoO23M=";
            aarch64-darwin = "sha256-Kyvu7p5LqmKUieDBGe9DAvl3gKhrP+cq+Hf1m19Up2g=";
          };
        in
        [
          (pkgs.stdenvNoCC.mkDerivation {
            pname = "tangled-cli";
            inherit version;
            src = pkgs.fetchurl {
              url = "https://tangled.org/tangled.org/core/tags/cli-v${version}/download/tangled-v${version}-${system}.tar.gz";
              hash = hashes.${system};
            };
            dontConfigure = true;
            dontBuild = true;
            dontFixup = true;
            installPhase = ''
              runHook preInstall
              mkdir -p "$out"
              cp -r bin share "$out/"
              runHook postInstall
            '';
            meta.mainProgram = "tangled";
          })
        ];

      commonCasks = [
        "google-chrome"
        "tinycast"
        "tableplus"
        "maccy"
        "linearmouse"
        "ghostty@tip"
        "yaak"
        "chatgpt"
        "kreya"
        "zen"
        "zed"
        "helium-browser"
        "bruno"
        "tailscale-app"
        "rex-app"
      ];

      personalOnlyCasks = [
        "docker-desktop"
        "1password"
        "discord"
        "rustdesk"
      ];

      workOnlyCasks = [
        "orbstack"
        "cursor-cli"
      ];

      baseConfiguration =
        {
          pkgs,
          config,
          lib,
          ...
        }:
        {
          environment.variables.PKG_CONFIG_PATH = "${pkgs.protobuf}/lib/pkgconfig";
          # Path-independent builds share the build cache across worktrees.
          environment.variables.GOFLAGS = "-trimpath";

          # Define primary user for the configuration
          system.primaryUser =
            {
              personal = "benni";
              LQ21HJ29YV = "benjaminjasper";
            }
            .${config.networking.hostName} or "benni";

          # .zshrc looks for antidote under /run/current-system/sw/share.
          environment.pathsToLink = [ "/share/antidote" ];

          homebrew = {
            brews = [
              # Kept in brew so compilers find it without extra search paths.
              "sdl3"
              # Not in nixpkgs.
              "xcode-build-server"
              "cameroncooke/axe/axe"
              "avivsinai/tap/bitbucket-cli"
            ];
            taps = [
              "cameroncooke/axe"
              "avivsinai/tap"
            ];
            onActivation.autoUpdate = true;
            onActivation.upgrade = true;
          };

          # Fonts
          fonts.packages = with pkgs; [
            pkgs.jetbrains-mono
            # Only install the Nerd Fonts Symbols Only
            nerd-fonts.symbols-only
          ];

          # Set system settings.
          system = {
            defaults = {
              loginwindow.GuestEnabled = false;
              dock.autohide = true;
              dock.minimize-to-application = true;
              dock.show-recents = false;
              dock.autohide-time-modifier = 0.1;
              dock.autohide-delay = 0.1;
              trackpad.Clicking = false;
              finder.AppleShowAllExtensions = true;
              finder.AppleShowAllFiles = true;
              NSGlobalDomain.KeyRepeat = 2;
              NSGlobalDomain.InitialKeyRepeat = 10;
              NSGlobalDomain.AppleInterfaceStyle = "Dark";

              # This replaces the whole shortcut dictionary; include all managed overrides.
              CustomUserPreferences."com.apple.symbolichotkeys".AppleSymbolicHotKeys = {
                "64".enabled = false; # Spotlight search (Cmd+Space); reserve for Raycast
                "65".enabled = false; # Spotlight Finder search (Cmd+Option+Space)
                # Free Ctrl+arrow shortcuts for Ghostty split resizing.
                "32".enabled = false; # Mission Control (Ctrl+Up)
                "33".enabled = false; # Application windows (Ctrl+Down)
                "79".enabled = false; # Move left a space
                "80".enabled = false; # Move left a space (Shift variant)
                "81".enabled = false; # Move right a space
                "82".enabled = false; # Move right a space (Shift variant)
              };
            };

            keyboard.enableKeyMapping = true;
            keyboard.remapCapsLockToEscape = true;
          };

          nixpkgs.config.allowUnfree = true;

          nix.package = pkgs.nix;

          nix = {
            settings = {
              # Necessary for using flakes on this system.
              experimental-features = "nix-command flakes";

              # Use the personal Cachix cache for system-wide downloads.
              extra-substituters = [
                "https://benjasper.cachix.org"
              ];
              extra-trusted-public-keys = [
                "benjasper.cachix.org-1:vy2BNZSDmHNDJXDaeHaXPlh4oumXSW2Z+6a42WBNzH0="
              ];
            };

            gc = {
              automatic = true;
              options = "--delete-older-than 30d";
              interval = {
                Hour = 12;
                Minute = 0;
              };
            };

            optimise.automatic = true;
          };

          # Create /etc/zshrc that loads the nix-darwin environment.
          programs.zsh = {
            enable = true;
            enableGlobalCompInit = false;
            enableBashCompletion = false;
            promptInit = "";
          };
          homebrew.enableZshIntegration = false;
          # programs.fish.enable = true;

          # Installs op to /usr/local/bin, the 1Password app integration rejects it anywhere else.
          programs._1password.enable = true;

          services.rexctl.enable = true;

          # Set Git commit hash for darwin-version.
          system.configurationRevision = self.rev or self.dirtyRev or null;

          # Used for backwards compatibility, please read the changelog before changing.
          # $ darwin-rebuild changelog
          system.stateVersion = 5;

          # The platform the configuration will be used on.
          nixpkgs.hostPlatform = "aarch64-darwin";

          # Replace postUserActivation with a custom activation script
          system.activationScripts.extraActivation.text = ''
            echo "Writing current system packages list..."

            # Get the current user from primaryUser
            currentUser="${config.system.primaryUser}"

            # Get the user's home directory
            userHome=$(eval echo ~$currentUser)
            FILEPATH="$userHome/.config/nix"

            # Create directory if it doesn't exist
            sudo -u "$currentUser" mkdir -p "$FILEPATH"

            # Get the package list as a newline-separated string
            packages="${
              builtins.concatStringsSep "\n" (
                pkgs.lib.lists.unique (
                  builtins.sort builtins.lessThan (
                    builtins.map (p: "${p.name}") (
                      (commonSystemPackages pkgs)
                      ++ (darwinSystemPackages pkgs)
                      ++ (llmAgentsPackages pkgs)
                      ++ (neorexPackages pkgs)
                      ++ (tangledPackages pkgs)
                    )
                  )
                )
              )
            }"

            # Write the package list to a file, using sudo to write as the proper user
            echo "$packages" | sudo -u "$currentUser" tee "$FILEPATH/current-system-packages" > /dev/null
          '';
        };

      personalConfiguration =
        { pkgs, ... }:
        {
          networking.hostName = "personal";
          environment.systemPackages =
            commonSystemPackages pkgs
            ++ darwinSystemPackages pkgs
            ++ llmAgentsPackages pkgs
            ++ neorexPackages pkgs
            ++ tangledPackages pkgs;
          homebrew = {
            enable = true;
            casks = commonCasks ++ personalOnlyCasks;
            onActivation.cleanup = "zap";
          };

          nix.settings.trusted-users = [
            "root"
            "benni"
          ];

          system.defaults = {
            dock.persistent-apps = [
              "/Applications/Safari.app"
              "/System/Applications/Mail.app"
              "/System/Applications/Calendar.app"
              "/System/Applications/Music.app"
              "/Applications/Rex.app"
            ];
          };
        };

      workConfiguration =
        { pkgs, ... }:
        {
          networking.hostName = "LQ21HJ29YV";
          environment.systemPackages =
            commonSystemPackages pkgs
            ++ darwinSystemPackages pkgs
            ++ llmAgentsPackages pkgs
            ++ neorexPackages pkgs
            ++ tangledPackages pkgs;
          homebrew = {
            enable = true;
            casks = commonCasks ++ workOnlyCasks;
          };

          nix.settings.trusted-users = [
            "root"
            "benjaminjasper"
          ];
        };
    in
    {
      # Uses this flake's nixpkgs so packages match the Macs, not the host's nixpkgs.
      nixosModules.default =
        { pkgs, ... }:
        let
          dotfilesPkgs = import nixpkgs {
            system = pkgs.stdenv.hostPlatform.system;
            config.allowUnfree = true;
          };
        in
        {
          environment.systemPackages =
            commonSystemPackages dotfilesPkgs
            ++ llmAgentsPackages dotfilesPkgs
            ++ neorexPackages dotfilesPkgs
            ++ tangledPackages dotfilesPkgs;
          # .zshrc looks for antidote under /run/current-system/sw/share.
          environment.pathsToLink = [ "/share/antidote" ];

          programs.zsh.enable = true;

          programs._1password = {
            enable = true;
            package = dotfilesPkgs._1password-cli;
          };

          nix.settings = {
            extra-substituters = [
              "https://benjasper.cachix.org"
              "https://nix-community.cachix.org"
              "https://cache.numtide.com"
            ];
            extra-trusted-public-keys = [
              "benjasper.cachix.org-1:vy2BNZSDmHNDJXDaeHaXPlh4oumXSW2Z+6a42WBNzH0="
              "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
              "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
            ];
          };
        };

      # Build darwin flake using:
      # $ darwin-rebuild build --flake .#personal
      darwinConfigurations."personal" = nix-darwin.lib.darwinSystem {
        modules = [
          baseConfiguration
          personalConfiguration
          rexctl.darwinModules.default
          nix-homebrew.darwinModules.nix-homebrew
          {
            nix-homebrew = {
              # Install Homebrew under the default prefix
              enable = true;

              # Apple Silicon Only: Also install Homebrew under the default Intel prefix for Rosetta 2
              enableRosetta = true;

              # User owning the Homebrew prefix
              user = "benni";

              autoMigrate = true;

              # Optional: Enable fully-declarative tap management
              #
              # With mutableTaps disabled, taps can no longer be added imperatively with `brew tap`.
              mutableTaps = true;
            };
          }
        ];
      };

      darwinConfigurations."LQ21HJ29YV" = nix-darwin.lib.darwinSystem {
        modules = [
          baseConfiguration
          workConfiguration
          rexctl.darwinModules.default
          nix-homebrew.darwinModules.nix-homebrew
          {
            nix-homebrew = {
              # Install Homebrew under the default prefix
              enable = true;

              # Apple Silicon Only: Also install Homebrew under the default Intel prefix for Rosetta 2
              enableRosetta = true;

              # User owning the Homebrew prefix
              user = "benjaminjasper";

              autoMigrate = true;

              # Optional: Enable fully-declarative tap management
              #
              # With mutableTaps disabled, taps can no longer be added imperatively with `brew tap`.
              mutableTaps = true;
            };
          }
        ];
      };

      # Expose the package set, including overlays, for convenience.
      personalDarwinPackages = self.darwinConfigurations."personal".pkgs;
      workDarwinPackages = self.darwinConfigurations."LQ21HJ29YV".pkgs;
    };
}
