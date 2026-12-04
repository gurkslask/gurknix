# i3-liknande dynamisk tiling i Plasma 6.
#
# Polonium är ett KWin-script (Wayland, Plasma >= 6.4) och närmaste man
# kommer i3 utan att byta skrivbordsmiljö. Det levererar redan i3-lika
# standardgenvägar: Meta+H/J/K/L = fokus, Meta+Shift+H/J/K/L = flytta
# fönster, Meta+Ctrl+H/J/K/L = ändra storlek, Meta+Shift+Space = slå av/på
# tiling för aktivt fönster.
{ pkgs, ... }:

let
  # nixpkgs 26.05 paketerar polonium 1.0rc, som är byggd mot KWin 6.1 och
  # inte fungerar på Plasma 6.6. Vi tar den färdigbyggda releasen i stället
  # (det är bara JS/QML, inget kompileras). npm-vägen via nixpkgs hook
  # kraschar dessutom på den här nixpkgs-versionen.
  polonium = pkgs.stdenvNoCC.mkDerivation (finalAttrs: {
    pname = "polonium";
    version = "1.2.2";

    src = pkgs.fetchurl {
      url = "https://github.com/zeroxoneafour/polonium/releases/download/v${finalAttrs.version}/polonium.kwinscript";
      hash = "sha256-JgmueoXZC9FhRN0f7226tE1fSMJRadomTBWAnndj1/c=";
    };

    nativeBuildInputs = [ pkgs.unzip ];
    dontUnpack = true;

    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/kwin/scripts/polonium
      unzip -q "$src" -d unpacked
      cp -a unpacked/pkg/. $out/share/kwin/scripts/polonium/
      runHook postInstall
    '';

    meta = {
      description = "Auto-tiler that uses KWin 6.0+ tiling functionality";
      homepage = "https://polonium.vaughanm.xyz/";
      license = pkgs.lib.licenses.mit;
    };
  });

  # KWin:s egna genvägar. Formatet i kglobalshortcutsrc är
  # "genväg,default,friendly" – fält 2 och 3 MÅSTE bevaras, annars ser KWin
  # posten som inaktuell och skriver tillbaka defaulten vid nästa inloggning.
  kdeTilingShortcuts = pkgs.writeShellApplication {
    name = "kde-tiling-shortcuts";
    runtimeInputs = [ pkgs.coreutils pkgs.kdePackages.kconfig ];
    text = ''
      kwc=kwriteconfig6
      krc=kreadconfig6

      # Slå på scriptet även i användarens egen kwinrc (systemdefaulten i
      # /etc/xdg/kwinrc räcker oftast, men detta är deterministiskt).
      "$kwc" --file kwinrc --group Plugins --key poloniumEnabled true

      sc() { # $1 = nyckel, $2 = ny genväg ("none" = ingen)
        local key=$1 val=$2 cur rest
        cur=$("$krc" --file kglobalshortcutsrc --group kwin --key "$key" 2>/dev/null || true)
        rest=$(printf '%s' "$cur" | cut -d, -f2-)
        if [ -z "$cur" ] || [ "$rest" = "$cur" ]; then
          "$kwc" --file kglobalshortcutsrc --group kwin --key "$key" "$val"
        else
          "$kwc" --file kglobalshortcutsrc --group kwin --key "$key" "$val,$rest"
        fi
      }

      # Piltangenterna ska flytta fokus, inte snabbplatta (Polonium sköter
      # plattorna). Detta frigör Meta+Left/Right/Up/Down.
      sc "Window Quick Tile Left"  none
      sc "Window Quick Tile Right" none
      sc "Window Quick Tile Up"    none
      sc "Window Quick Tile Down"  none

      sc "Switch Window Left"  "Meta+Left"
      sc "Switch Window Right" "Meta+Right"
      sc "Switch Window Up"    "Meta+Up"
      sc "Switch Window Down"  "Meta+Down"

      # Flytta fönster i riktningen sköter Polonium själv: Meta+Shift+H/J/K/L.
      # (KDE:s "Window Pack" packar mot skärmkanten, inte mot grannen.)

      sc "Window Fullscreen" "Meta+F"
      # Behåll Alt+F4 som andra genväg (fält 1 kan innehålla flera, \t-separerat).
      sc "Window Close"      "Meta+Shift+Q\tAlt+F4"

      # Arbetsytor som i3 (Plasma har Meta+F1..F4 som default).
      for i in 1 2 3 4 5 6 7 8 9; do
        sc "Switch to Desktop $i" "Meta+$i"
        sc "Window to Desktop $i" "Meta+Shift+$i"
      done

      cat <<'EOF'
      Klart. Logga ut och in för att KWin ska läsa om genvägarna.
      Kontrollera under Systeminställningar -> Genvägar.
      EOF
    '';
  };
in
{
  environment.systemPackages = [
    polonium
    kdeTilingShortcuts
  ];

  # Systemdefault så att scriptet är påslaget redan vid första inloggningen.
  # Ändrar du i GUI hamnar det i ~/.config/kwinrc och vinner över denna.
  environment.etc."xdg/kwinrc".text = ''
    [Plugins]
    poloniumEnabled=true
  '';
}
