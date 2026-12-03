{ self, inputs, ... }:
{
  flake.homeModules.dev =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      imports = [
        self.homeModules.yazi
        inputs.nix-index-database.homeModules.nix-index
      ];

      home = {
        packages =
          with pkgs;
          [
            claude-code
            inputs.pi.packages.${pkgs.stdenv.hostPlatform.system}.default
            gh
            jq
            lazygit
            yazi
            zoxide
            nodejs
            bun
            deno
            pnpm
            python3
            uv
            rustup
            cmake
            ninja
            pkg-config
          ]
          ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [
            gcc
            jdk
            clang-tools
            meson
            gdb
            bear
          ];

        sessionPath = [ "${config.home.homeDirectory}/.cargo/bin" ];

        # Pi's config files are live symlinks to the checkout because pi writes
        # settings.json and agents itself (/model, pi install, /workers); the bundled example
        # extensions are pinned to the installed pi. auth.json and sessions
        # stay local to each machine.
        file =
          let
            piFiles = "${config.home.homeDirectory}/${self.lib.user.flakeCheckout}/modules/files/shared/pi";
            piExamples = "${
              inputs.pi.packages.${pkgs.stdenv.hostPlatform.system}.default
            }/lib/pi/node_modules/@earendil-works/pi-coding-agent/examples/extensions";
          in
          lib.genAttrs'
            [
              "settings.json"
              "models.json"
              "AGENTS.md"
              "agents"
              "extensions/workers.ts"
            ]
            (
              name:
              lib.nameValuePair ".pi/agent/${name}" {
                source = config.lib.file.mkOutOfStoreSymlink "${piFiles}/${name}";
              }
            )
          // {
            ".pi/agent/extensions/subagent".source = "${piExamples}/subagent";
            ".pi/agent/extensions/permission-gate.ts".source = "${piExamples}/permission-gate.ts";
            ".pi/agent/extensions/todo.ts".source = "${piExamples}/todo.ts";
            ".pi/agent/extensions/questionnaire.ts".source = "${piExamples}/questionnaire.ts";
            ".pi/agent/extensions/git-checkpoint.ts".source = "${piExamples}/git-checkpoint.ts";
            ".pi/agent/prompts" = {
              source = "${piExamples}/subagent/prompts";
              recursive = true;
            };
          };
      };

      programs = {
        fzf.enable = true;
        bat.enable = true;

        direnv = {
          enable = true;
          nix-direnv.enable = true;
        };

        # `, foo` runs any nixpkgs program without installing it, and unknown
        # commands suggest the package that provides them.
        nix-index.enable = true;
        nix-index-database.comma.enable = true;

        nh = {
          enable = true;
          flake = "${config.home.homeDirectory}/${self.lib.user.flakeCheckout}";
        };
      };
    };
}
