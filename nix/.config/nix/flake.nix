{
  description = "Pwntester nix-darwin system flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    brew-src = {
      url = "github:Homebrew/brew";
      flake = false;
    };
    nix-darwin = {
      url = "github:LnL7/nix-darwin";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    nix-homebrew = {
      url = "github:zhaofengli-wip/nix-homebrew";
      inputs.brew-src.follows = "brew-src";
    };
  };

  outputs = { self, nix-darwin, nixpkgs, nix-homebrew, ... }:
  let
    configuration = { pkgs, config, ... }: {
      # List packages installed in system profile. To search by name, run:
      # $ nix-env -qaP | grep wget
      environment.systemPackages = with pkgs; [
        bzip2
        ffmpeg
        imagemagick
        mkalias # Needed to make nix gui apps available to spotlight/raycast
        interactsh # Not available in brew
        postgresql_18 # Provides psql in /run/current-system/sw/bin for gh xbow rds
        uv
      ];

      homebrew = {
        enable = true;
        brews = [
          {
            name = "node@22"; # Pin Node.js 22 LTS (ctf-solver requires >=22 <26)
            link = "overwrite";
            conflicts_with = [ "node" ];
          }
          "yt-dlp"
          "awscli"
          "docker-credential-helper-ecr"
          "graphviz"
          "switchaudio-osx"
          "bzip2"
          "ffmpeg"
          "gnu-sed"
          "just"
          "imagemagick"
          "sqlmap"
          "neovim"
          "tmux"
          "gum" # for sesh
          "jq"
          "yq"
          "zoxide"
          "ripgrep"
          "difftastic"
          "delta"
          "fd"
          "bat"
          "serpl"
          "fzf"
          "eza"
          "tree"
          "tree-sitter"
          "broot"
          "lazygit"
          "sesh"
          "wget"
          "curl"
          "git"
          "git-lfs"
          "gh"
          "stylua"
          "stow"
          "docker"
          "docker-compose"
          "colima"
          "nmap"
          "uv"
          "prettier"
          "television"
          "marp-cli"
          "agavra/tap/tuicr"
          "herdr"
          "qpdf"
        ];
        casks = [
          "caffeine"
          "burp-suite"
          "claude-code"
          "codex"
          "the-unarchiver"
          "google-drive"
          "google-chrome"
          "microsoft-edge"
          "zoom"
          "elgato-camera-hub"
          "ghostty"
          "font-source-code-pro"
          "font-hack-nerd-font"
          "tailscale-app"
          "rectangle"
          "karabiner-elements"
          "anarlog"
          "mitmproxy"
          "1password"
          "obsidian"
          {
            name = "ollama-app";
            greedy = true; # Upgrade even though the cask declares auto_updates.
          }
          "raycast"
          "slack"
          "visual-studio-code"
          "codeql"
          #"loupedeck"
          "microsoft-teams"
          "gcloud-cli"
          "openvpn-connect"
        ];
        # remove brew apps installed outside nix when rebuilding
        # Note: loupedeck uses manual installer and must be upgraded with: brew upgrade --cask loupedeck
        onActivation.cleanup = "zap";
        # Update and upgrade brew on rebuild
        onActivation.autoUpdate = true;
        onActivation.upgrade = true;
      };

      fonts.packages = with pkgs; [
        nerd-fonts.jetbrains-mono
        nerd-fonts.monaspace
      ];

      nix.settings.experimental-features = "nix-command flakes";
      nixpkgs.config.allowUnfree = true;
      nixpkgs.hostPlatform = "aarch64-darwin";
      programs.zsh.enable = true;
      security.pam.services.sudo_local.touchIdAuth = true;
      nix.enable = true;

      # https://daiderd.com/nix-darwin/manual/index.html
      system = {
        stateVersion = 5;
        primaryUser = "pwntester";

        configurationRevision = self.rev or self.dirtyRev or null;

        defaults = {
          CustomUserPreferences = {
            NSGlobalDomain = {
              # Keep the menu bar visible on the desktop, but hide it in full-screen spaces.
              AppleMenuBarVisibleInFullscreen = false;
            };
            "com.knollsoft.Rectangle" = {
              # Let Rectangle use macOS's dynamic visible frame. macOS already excludes
              # the visible menu bar, so a fixed top gap wastes or obscures space.
              screenEdgeGapTop = 0;
              screenEdgeGapBottom = 0;
              screenEdgeGapLeft = 0;
              screenEdgeGapRight = 0;
            };
          };
          NSGlobalDomain = {
            _HIHideMenuBar = false;
            NSAutomaticWindowAnimationsEnabled = false; # Reduce motion
          };
        };

        keyboard = {
          enableKeyMapping = true;
          remapCapsLockToControl = true;
        };
      };

      launchd.user.agents.colima = {
        path = [ "/opt/homebrew/bin" "/usr/bin" "/bin" "/usr/sbin" "/sbin" ];
        script = ''
          set -eu

          if /opt/homebrew/bin/colima status >/dev/null 2>&1; then
            echo "Colima already running" >&2
            exit 0
          fi

          exec /opt/homebrew/bin/colima start --vm-type vz --mount-type virtiofs --cpu 4 --memory 8${pkgs.lib.optionalString pkgs.stdenv.hostPlatform.isAarch64 " --vz-rosetta"}
        '';
        serviceConfig = {
          RunAtLoad = true;
          StandardOutPath = "/tmp/colima.out.log";
          StandardErrorPath = "/tmp/colima.err.log";
        };
      };

      system.activationScripts.installRosetta.text = pkgs.lib.optionalString pkgs.stdenv.hostPlatform.isAarch64 ''
        set -eu
        if ! /usr/bin/pgrep -q oahd; then
          echo "Installing Rosetta 2..." >&2
          /usr/sbin/softwareupdate --install-rosetta --agree-to-license
        fi
      '';

      system.activationScripts.postActivation.text = pkgs.lib.mkAfter ''
        set -eu
        export PATH="/opt/homebrew/opt/node@22/bin:/opt/homebrew/bin:/opt/homebrew/sbin:$PATH"

        run_as_primary_user() {
          sudo --preserve-env=PATH --user=${config.system.primaryUser} --set-home "$@"
        }

        # Keep the generic Homebrew node/npm shims pinned to Node 22 so tools
        # like pnpm that use `#!/usr/bin/env node` do not pick up a newer Node
        # from a transient `node` formula install. These Homebrew commands must
        # run as the Homebrew-owning user, even though activation itself runs as root.
        run_as_primary_user /opt/homebrew/bin/brew unlink node >/dev/null 2>&1 || true
        run_as_primary_user /opt/homebrew/bin/brew link --overwrite --force node@22

        # Python tools using uv
        echo "Installing uv tools..." >&2

        install_uv_tool() {
          package="$1"
          echo "Installing uv tool: $package" >&2
          if ! run_as_primary_user /opt/homebrew/bin/uv tool install --upgrade "$package"; then
            echo "Failed to install uv tool: $package" >&2
            exit 1
          fi
        }

        #install_uv_tool openshell
        #install_uv_tool "headroom-ai[all]"

        # NPM global packages
        echo "Installing global npm packages..." >&2

        install_npm_global() {
          package="$1"
          echo "Installing npm global: $package" >&2
          if ! run_as_primary_user /opt/homebrew/opt/node@22/bin/npm install -g "$package"; then
            echo "Failed to install npm global: $package" >&2
            exit 1
          fi
        }

        install_npm_global pnpm
        install_npm_global tree-sitter-cli
        install_npm_global @earendil-works/pi-coding-agent
        install_npm_global @playwright/cli
        install_npm_global @kitschpatrol/tldraw-cli
        install_npm_global lavish-axi@0.1.83 # Includes the Lavish agent skill used by Pi
        install_npm_global slack-term
      '';

      # Create symlinks so we can launch apps from Spotlight
      system.activationScripts.applications.text = let
        env = pkgs.buildEnv {
          name = "system-applications";
          paths = config.environment.systemPackages;
          pathsToLink = [ "/Applications" ];
        };
      in
        pkgs.lib.mkForce ''
        set -eu
        # Set up applications.
        echo "setting up /Applications..." >&2
        rm -rf /Applications/Nix\ Apps
        mkdir -p /Applications/Nix\ Apps
        /usr/bin/find ${env}/Applications -maxdepth 1 -type l -exec /usr/bin/readlink '{}' + |
        while read -r src; do
          app_name=$(/usr/bin/basename "$src")
          echo "copying $src" >&2
          ${pkgs.mkalias}/bin/mkalias "$src" "/Applications/Nix Apps/$app_name"
        done
            '';


    };
  in
  {
    # Activate darwin flake using:
    # $ darwin-rebuild switch --flake .#xbow
    darwinConfigurations."xbow" = nix-darwin.lib.darwinSystem {
      modules = [
        configuration
        nix-homebrew.darwinModules.nix-homebrew
        {
          nix-homebrew = {
            enable = true;
            # Apple Silicon Only
            enableRosetta = true;
            # User owning the Homebrew prefix
            user = "pwntester";
          };
        }
      ];
    };
  };
}
