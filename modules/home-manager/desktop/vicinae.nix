{
  config,
  lib,
  pkgs,
  ...
}:

{
  programs.vicinae = {
    enable = true;
    # Restoring an entry makes the data-control helper the selection owner with
    # SIGPIPE at its default, so a paste target that closes its pipe early kills
    # it and history silently stops recording. Its write loop already handles
    # EPIPE. Unfixed upstream as of 0.31.0.
    package = pkgs.vicinae.overrideAttrs (old: {
      postPatch = (old.postPatch or "") + ''
        substituteInPlace src/data-control-server/src/main.cpp \
          --replace-fail '#include <iostream>' $'#include <csignal>\n#include <iostream>' \
          --replace-fail 'int main(int, char **) {' $'int main(int, char **) {\n  std::signal(SIGPIPE, SIG_IGN);'
      '';
    });
    # Vicinae 0.30 replaces a symlinked settings.json whenever its GUI saves a
    # setting; keep that file writable and pin these keys via VICINAE_OVERRIDES.
    mutableSettings = true;

    systemd = {
      enable = true;
      target = "sway-session.target";
    };

    settings = {
      favicon_service = "none";
      pop_to_root_on_close = true;
      input_server.enabled = false;
      tray.enabled = false;
      updates.show_notice = false;

      font.normal.size = lib.mkForce config.stylix.fonts.sizes.popups;
      launcher_window.rounding = 8;

      favorites = [ ];
      fallbacks = [ ];
      providers = {
        # Offers tagged vicinae/concealed are never read and
        # x-kde-passwordManagerHint selections are dropped. Monitoring keeps its
        # default so the history view's pause toggle works. There is no entry or
        # size cap: age since last copy is the only bound, and pinned or
        # keyworded entries are exempt.
        clipboard = {
          enabled = true;
          preferences = {
            ignorePasswords = true;
            evictionThreshold = "604800"; # 1 week
          };
        };
        # File search would index all of $HOME.
        files = {
          enabled = false;
          preferences.autoIndexing = false;
        };
      };
    };
  };

  # Image previews leave full-size plaintext copies here that Vicinae never
  # deletes, even after eviction. The cache is regenerable.
  systemd.user.tmpfiles.rules = [ "e %C/vicinae - - - 7d" ];
}
