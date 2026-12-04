{
  unixpkgs,
  ...
}:

{

  programs = {
    claude-code = {
      enable = true;
      package = unixpkgs.claude-code;
    };
    yazi-agent = {
      enable = true;
    };
  };

}
