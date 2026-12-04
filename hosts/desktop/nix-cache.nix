{
  config,
  ...
}:

# Private Attic binary cache that the steam-tui CI pushes its builds to. The
# token is pull-only (it cannot upload) and only root can read it: the Nix
# daemon reads the netrc, users never see it. It expires 2027-11-08; mint a new
# one with `atticadm make-token --sub desktop --validity 1y --pull steam-tui`
# and replace it with `sops secrets/attic.yaml`.
{
  sops = {
    secrets."attic/pull_token" = {
      sopsFile = ../../secrets/attic.yaml;
    };
    templates."nix-netrc".content = ''
      machine cache.valentinus.dev
      password ${config.sops.placeholder."attic/pull_token"}
    '';
  };

  nix.settings = {
    extra-substituters = [ "https://cache.valentinus.dev/steam-tui" ];
    extra-trusted-public-keys = [ "steam-tui:CKvCt/lNG7sqedSh2R95rJnsW7tMMKFRHKmRal8aeug=" ];
    netrc-file = config.sops.templates."nix-netrc".path;
  };
}
