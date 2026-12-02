_: {
  # Roblox Studio through Vinegar (Wine), on X11 (XWayland). Wine's Wayland
  # driver doesn't show Studio's Vulkan viewport, which is a child window. For
  # the 2x monitor, GNOME's xwayland-native-scaling (desktop home.nix) is paired
  # with LogPixels = 192 in the Studio prefix (HKCU\Control Panel\Desktop).
  # Vinegar 1.9 has no config key for registry values.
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
          env.WINEDEBUG = "-all";
        };
      };

      # Rojo Studio plugin. `rojo plugin install` can't find Studio's plugin
      # folder on Linux, so link it into Vinegar's appdata instead.
      xdg.dataFile."vinegar/appdata/Roblox/Plugins/Rojo.rbxm".source = rojoPlugin;
    };
}
