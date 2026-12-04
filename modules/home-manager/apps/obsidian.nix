{
  config,
  lib,
  ...
}:

# Stylix-derived colour scheme for the Minimal theme in Obsidian.
#
# The vaults are NOT managed by `programs.obsidian`: they live in a Nextcloud
# folder and Obsidian rewrites their `.obsidian/*.json` files itself, which
# store-symlinked files would break. Only one snippet is declared here; it is
# installed as a symlink, which the Nextcloud client does not sync, so every
# host keeps a snippet generated from its own Stylix palette.
#
# This module owns the palette (hex values, fonts, hues). The CSS that turns
# them into Minimal's variables is obsidian/minimal.css.

let
  cfg = config.valentinus.apps.obsidian;
  inherit (config.lib.stylix) colors;
  inherit (config.stylix) fonts;

  # ---- Colour maths (HSL <-> RGB, channels are floats in 0..1) -------------

  abs' = x: if x < 0 then -x else x;
  fmod = x: m: x - m * builtins.floor (x / m);
  clamp01 = x: lib.max 0.0 (lib.min 1.0 x);

  hexRgb =
    hex:
    map (i: lib.fromHexString (builtins.substring i 2 hex) / 255.0) [
      0
      2
      4
    ];

  rgbHsl =
    rgb:
    let
      r = builtins.elemAt rgb 0;
      g = builtins.elemAt rgb 1;
      b = builtins.elemAt rgb 2;
      hi = lib.max r (lib.max g b);
      lo = lib.min r (lib.min g b);
      d = hi - lo;
      l = (hi + lo) / 2;
      sector =
        if d == 0 then
          0.0
        else if hi == r then
          fmod ((g - b) / d) 6.0
        else if hi == g then
          (b - r) / d + 2
        else
          (r - g) / d + 4;
    in
    {
      h = 60 * sector;
      s = if d == 0 then 0.0 else d / (1 - abs' (2 * l - 1));
      inherit l;
    };

  hslRgb =
    {
      h,
      s,
      l,
    }:
    let
      c = (1 - abs' (2 * l - 1)) * s;
      hp = fmod h 360.0 / 60;
      x = c * (1 - abs' (fmod hp 2.0 - 1));
      m = l - c / 2;
      sector = builtins.floor hp;
      pick = [
        [
          c
          x
          0.0
        ]
        [
          x
          c
          0.0
        ]
        [
          0.0
          c
          x
        ]
        [
          0.0
          x
          c
        ]
        [
          x
          0.0
          c
        ]
        [
          c
          0.0
          x
        ]
      ];
    in
    map (v: v + m) (builtins.elemAt pick sector);

  to255 = v: builtins.floor (clamp01 v * 255 + 0.5);
  toHex =
    rgb:
    "#"
    + lib.concatMapStrings (
      v:
      let
        h = lib.toLower (lib.toHexString (to255 v));
      in
      if builtins.stringLength h == 1 then "0${h}" else h
    ) rgb;
  toTriplet = rgb: lib.concatMapStringsSep ", " (v: toString (to255 v)) rgb;

  # Relative luminance with a gamma-2 approximation of sRGB. Nix has no pow();
  # this is only used to *place* colours, the shipped ratios are measured with
  # the exact WCAG formula (see the report in the change description).
  luminance =
    rgb:
    let
      sq = v: v * v;
    in
    0.2126 * sq (builtins.elemAt rgb 0)
    + 0.7152 * sq (builtins.elemAt rgb 1)
    + 0.0722 * sq (builtins.elemAt rgb 2);

  hueDistance =
    a: b:
    let
      d = abs' (fmod (a - b) 360.0);
    in
    lib.min d (360 - d);

  # Lightness at which hsl(h, s, l) reaches the target luminance (bisection;
  # luminance rises monotonically with HSL lightness at fixed hue/saturation).
  lightnessFor =
    h: s: target:
    let
      step =
        range: _:
        let
          mid = (range.lo + range.hi) / 2;
        in
        if
          luminance (hslRgb {
            inherit h s;
            l = mid;
          }) < target
        then
          {
            lo = mid;
            inherit (range) hi;
          }
        else
          {
            inherit (range) lo;
            hi = mid;
          };
      final = builtins.foldl' step {
        lo = 0.0;
        hi = 1.0;
      } (lib.range 1 14);
    in
    (final.lo + final.hi) / 2;

  # ---- Palette ---------------------------------------------------------------

  base = name: colors.${name};
  bgRgb = hexRgb (base "base00");
  accentRgb = hexRgb (base cfg.accent);
  accentHsl = rgbHsl accentRgb;
  bgHsl = rgbHsl bgRgb;

  # Minimal's own reference hue/saturation for each extended colour, and the
  # Base16 slot that conventionally carries it.
  semantic = {
    red = {
      slot = "base08";
      hue = 352;
      sat = 0.60;
    };
    orange = {
      slot = "base09";
      hue = 22;
      sat = 0.64;
    };
    yellow = {
      slot = "base0A";
      hue = 39;
      sat = 0.73;
    };
    green = {
      slot = "base0B";
      hue = 82;
      sat = 0.40;
    };
    cyan = {
      slot = "base0C";
      hue = 173;
      sat = 0.35;
    };
    blue = {
      slot = "base0D";
      hue = 207;
      sat = 0.38;
    };
    purple = {
      slot = "base0E";
      hue = 262;
      sat = 0.38;
    };
    pink = {
      slot = null;
      hue = 337;
      sat = 0.37;
    };
  };

  # Use the scheme's own colour when it really has the semantic hue, is
  # coloured enough to read as it, and is not dimmer than the accent. Otherwise
  # (a wallpaper-derived scheme often has no real red, green, ...) keep the
  # hue, take half the saturation from the accent and solve the lightness so
  # the colour is exactly as luminous as the accent: the same tonal register
  # as the rest of the interface.
  resolveSemantic =
    _: spec:
    let
      own = if spec.slot == null then null else hexRgb (base spec.slot);
      ownHsl = if own == null then null else rgbHsl own;
      adopt =
        own != null
        && ownHsl.s >= 0.25
        && hueDistance ownHsl.h spec.hue <= 25
        && luminance own >= luminance accentRgb * 0.9;
      sat = (spec.sat + accentHsl.s) / 2;
      synth = hslRgb {
        h = spec.hue;
        s = sat;
        l = lightnessFor spec.hue sat (luminance accentRgb);
      };
    in
    if adopt then own else synth;

  extended = lib.mapAttrs resolveSemantic semantic;

  deg = v: toString (builtins.floor (v + 0.5));
  pct = v: "${toString (builtins.floor (v * 100 + 0.5))}%";
  font = name: ''"${name}"'';

  palette = ''
    /* Generated by Home Manager from config.lib.stylix.colors and
       config.stylix.fonts (polarity: ${config.stylix.polarity}).
       Edit modules/home-manager/apps/obsidian.nix or obsidian/minimal.css,
       not this file. */
    body {
    ${lib.concatMapStrings (n: "  --stylix-${n}: #${base n};\n") (
      map (i: "base0" + lib.toUpper (lib.toHexString i)) (lib.range 0 15)
    )}
      --stylix-accent: #${base cfg.accent};

    ${lib.concatStrings (
      lib.mapAttrsToList (
        n: rgb: "  --stylix-${n}: ${toHex rgb};\n  --stylix-${n}-rgb: ${toTriplet rgb};\n"
      ) extended
    )}
      --stylix-bg-h: ${deg bgHsl.h};
      --stylix-bg-s: ${pct bgHsl.s};
      --stylix-bg-l: ${pct bgHsl.l};
      --stylix-accent-h: ${deg accentHsl.h};
      --stylix-accent-s: ${pct accentHsl.s};
      --stylix-accent-l: ${pct accentHsl.l};

      --stylix-font-sans: ${font fonts.sansSerif.name};
      --stylix-font-serif: ${font fonts.serif.name};
      --stylix-font-mono: ${font fonts.monospace.name};
    }

  '';

  snippet = palette + builtins.readFile ./obsidian/minimal.css;
in
{
  options.valentinus.apps.obsidian = {
    enable = lib.mkEnableOption "the Stylix colour scheme for the Minimal theme in Obsidian";

    vaults = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [ "Documents/Vault" ];
      description = ''
        Vault directories, relative to the home directory, that receive the
        `stylix-minimal` CSS snippet. The snippet still has to be enabled once
        in Obsidian (Settings, Appearance, CSS snippets).
      '';
    };

    accent = lib.mkOption {
      type = lib.types.enum (map (i: "base0" + lib.toUpper (lib.toHexString i)) (lib.range 8 15));
      default = "base0D";
      description = ''
        Base16 slot used for links, focus and other interactive elements. It
        also sets the tonal register of the synthesised extended colours.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = config.stylix.polarity == "dark";
        message = "valentinus.apps.obsidian only ships a dark design (stylix.polarity is ${config.stylix.polarity}).";
      }
    ];

    home.file = lib.listToAttrs (
      map (vault: {
        name = "${vault}/.obsidian/snippets/stylix-minimal.css";
        value.text = snippet;
      }) cfg.vaults
    );
  };
}
