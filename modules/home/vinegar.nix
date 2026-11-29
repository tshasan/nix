_: {
  # Roblox Studio through Vinegar (Wine). Studio uses Wine's Wayland driver,
  # not XWayland, so GNOME's per-monitor scale reaches Studio directly and
  # Studio stays sharp on the 4K (2x) and 1440p (1x) monitors without a fixed
  # Wine DPI.
  flake.homeModules.vinegar =
    { pkgs, ... }:
    let
      # Keep in step with the rojo used by ~/dev/roblox (nixpkgs rojo).
      rojoVersion = "7.7.1";
      rojoPlugin = pkgs.fetchurl {
        url = "https://github.com/rojo-rbx/rojo/releases/download/v${rojoVersion}/Rojo.rbxm";
        hash = "sha256-UKjYPbh96rTWX9YQDrdDlt4jI1WxronGQQNdAsSdtvQ=";
      };
    in
    {
      programs.vinegar = {
        enable = true;
        settings.studio = {
          discord_rpc = false;
          renderer = "Vulkan";
          env = {
            # With DISPLAY empty, Wine's X11 driver can't connect and Wine
            # falls back to winewayland. The prefix also sets
            # HKCU\Software\Wine\Drivers\Graphics = "wayland".
            DISPLAY = "";
            WINEDEBUG = "-all";
          };
        };
      };

      # Rojo Studio plugin. `rojo plugin install` can't find Studio's plugin
      # folder on Linux, so link it into Vinegar's appdata instead.
      xdg.dataFile."vinegar/appdata/Roblox/Plugins/Rojo.rbxm".source = rojoPlugin;
    };
}
