{
  description = "oat flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-wsl = {
      url = "github:nix-community/NixOS-WSL";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-colors = {
      url = "github:misterio77/nix-colors";
    };

	vscode-server.url = "github:nix-community/nixos-vscode-server";

    # noctalia bundles its own quickshell fork (noctalia-qs), unmaintained
    # since 2026-07 and uncompilable against Qt 6.12+. Pin it to the nixpkgs
    # its own lock names (Qt 6.11) instead of following nixpkgs-unstable.
    nixpkgs-noctalia.url = "github:nixos/nixpkgs/a799d3e3886da994fa307f817a6bc705ae538eeb";

    noctalia = {
      url = "github:noctalia-dev/noctalia/legacy-v4";
      inputs.nixpkgs.follows = "nixpkgs-noctalia";
    };
  };

  outputs = {self, ...} @ inputs:
    with import ./lib/make.nix {
      inherit inputs;
      user = "metsawyr";
      flakePath = /. + builtins.toPath self;
      system = "x86_64-linux";
    }; let
      bazelShell = pkgs.buildFHSUserEnv {
        name = "bazel-fhs";
        targetPkgs = pkgs: [
          pkgs.bazel_7
        ];
        runScript = "${pkgs.zsh}/bin/zsh";
      };

      vulkanShell = pkgs.mkShell {
        packages = with pkgs; [
          vulkan-headers
          vulkan-loader
          vulkan-validation-layers
          vulkan-tools
          shaderc
          glfw
          pkg-config
          wayland
          wayland-protocols
          libxkbcommon
        ];

        shellHook = ''
          exec ${pkgs.zsh}/bin/zsh
        '';
      };

	  raylibShell = pkgs.mkShell {
		packages = with pkgs.unstable; [
		  libGL
          wayland
          wayland-scanner
          wayland-protocols
          libxkbcommon
		];

		LD_LIBRARY_PATH = pkgs.lib.makeLibraryPath [
		  pkgs.unstable.alsa-lib
		];

        shellHook = ''
          exec ${pkgs.zsh}/bin/zsh
        '';
	  };
    in {
      formatter.${system} = pkgs.alejandra;

      nixosConfigurations = {
        home-wsl = mkWslSystem {
          hostname = "home";
        };

        # Standalone Hyprland desktop.
        home = mkSystem {
          hostname = "home";
          extraModules = [./hosts/home];
        };
      };

      homeConfigurations = {
        # Home NixOS WSL
        "${user}@home-wsl" = mkHome {
          extraModules = [./home/profiles/wsl.nix];
        };

        # Work Ubuntu WSL
        "${user}@es-mradetskyi" = mkHome {
          extraModules = [./home/profiles/work.nix];
        };

        # Standalone Hyprland desktop
        "${user}@home" = mkHome {
          extraModules = [./home/profiles/home.nix];
        };
      };

      devShells."x86_64-linux".bazel = bazelShell.env;
      devShells."x86_64-linux".vulkan = vulkanShell;
	  devShells."x86_64-linux".raylib = raylibShell;
    };
}
