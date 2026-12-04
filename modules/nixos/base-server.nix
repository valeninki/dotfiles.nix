{
  pkgs,
  ...
}:

{
  imports = [
    ./base.nix
  ];

  environment = {
    systemPackages = with pkgs; [
      iperf3
    ];
  };

  services = {
    tailscale = {
      useRoutingFeatures = "server";
    };
  };
}
