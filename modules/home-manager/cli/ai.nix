{
  lib,
  pkgs,
  unixpkgs,
  ...
}:

let
  python = pkgs.python3.withPackages (ps: [
    ps.pyyaml
    ps.requests
  ]);
in
{

  programs = {
    claude-code = {
      enable = true;
      package = pkgs.symlinkJoin {
        pname = "claude-code";
        inherit (unixpkgs.claude-code) version meta;
        paths = [ unixpkgs.claude-code ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          wrapProgram $out/bin/claude --suffix PATH : ${lib.makeBinPath [ python ]}
        '';
      };
    };
    yazi-agent = {
      enable = true;
    };
  };

}
