{
  pkgs,
  inputs,
  vars,
  hostName,
  ...
}:
let
  spicePkgs = inputs.spicetify-nix.legacyPackages.${pkgs.system};
in
{
  imports = [
    inputs.sol-shell.nixosModules.default
    inputs.spicetify-nix.homeManagerModules.default
  ];

  # Do NOT change this value
  # unless you have manually inspected
  # all the changes it would make to your configuration,
  # and migrated your data accordingly.
  home.stateVersion = "26.05";

  home.packages = with pkgs; [
    # password manager
    keepassxc
    # zip compresser
    zip
    # zip decompresser
    unzip
    # rar decompresser
    unar
    # image viewer
    imv
    # png->jpg converter
    imagemagick
    # note/documentation
    obsidian
    # clipboard history
    pkgs.cliphist
    # media player
    playerctl
    # mp4 watcher
    vlc
    # document writer
    libreoffice
    # notes
    notepad-next
    # disk usage viewer
    pkgs.kdePackages.filelight
    # game fps
    mangohud
    # calculator
    gnome-calculator
    # free fusion
    # inputs.solidcraft.packages.${pkgs.system}.solidcraft
    # task manager
    inputs.soltop.packages.${pkgs.stdenv.hostPlatform.system}.default
    # browser
    brave
    # document viewer (ebook reader)
    kdePackages.okular
    # text to speech engine
    piper-tts

    # --Games--
    # minecraft
    (prismlauncher.override {
      jdks = [
        jdk25
        jdk21
        jdk17
      ];
    })

    # --Programming--
    zed-editor # ide

    # --Hyperland--
    hypridle
    hyprsunset # Night light
    hyprpicker # colorPicker
    hyprshot # for making screenshots
    wofi # app launcher
    pwvucontrol # audio
  ];

  programs.vscode = {
    enable = true;
    package = pkgs.vscodium;
  };

  xdg.desktopEntries.steam = {
    name = "Steam";
    # force steam to launch with prefered GPU
    exec = "env -u DRI_PRIME steam %U";
    icon = "steam";
    categories = [ "Game" ];
    mimeType = [
      "x-scheme-handler/steam"
      "x-scheme-handler/steamlink"
    ];
  };

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  # spotify custom theme's
  programs.spicetify = {
    enable = true;
    theme = spicePkgs.themes.text;
    colorScheme = "Spotify";
  };

  # clipboard history
  services.cliphist = {
    enable = true;
    systemdTargets = [ "config.wayland.systemd.target" ];
    extraOptions = [
      "-max-dedupe-search"
      "10"
      "-max-items"
      "500"
    ];
    allowImages = true;
  };

  # statusbar
  sol-shell.enable = true;
  sol-shell.themedApps.enable = true;

  # fireox extra browser
  programs.firefox.enable = true;

  # cursor
  home.pointerCursor = {
    gtk.enable = true;
    x11.enable = true;
    package = pkgs.bibata-cursors;
    name = "Bibata-Modern-Classic";
    size = 24;
  };

  # Bash scripts
  # make ./bash/*.sh from source
  home.file = {
    ".local/bin/cliphist-paste.sh" = {
      source = ./bash/cliphist-paste.sh;
      executable = true;
    };
  };

  # Hyprland
  # make hyprland.lua from source
  xdg.configFile = {
    "hypr/hyprland.lua".source = ./hypr/hyprland.lua;
    # monitor layout is per machine (hosts/<name>/monitors.lua)
    "hypr/monitors.lua".source = ../hosts/${hostName}/monitors.lua;
  };

  services.hyprpolkitagent.enable = true;
  wayland.windowManager.hyprland = {
    enable = true;
    # package is already defined in configurations.nix
    package = null;
    portalPackage = null;
    systemd.enable = false;
  };

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "text/html" = [ "brave.desktop" ];
      "inode/directory" = [ "thunar.desktop" ];
      "x-scheme-handler/http" = [ "brave.desktop" ];
      "x-scheme-handler/https" = [ "brave.desktop" ];
      "x-scheme-handler/about" = [ "brave.desktop" ];
      "x-scheme-handler/unknown" = [ "brave.desktop" ];
      "x-scheme-handler/terminal" = [ "kitty.desktop" ];
    };
  };

  # terminal
  programs.kitty = {
    enable = true;
    settings = {
      cursor = "#d1c88f";
      background_blur = 2;
      background = "#120e18";
      foreground = "#e8ebf7";
      font_family = "Noto Sans";
      background_opacity = "0.8";
      dynamic_background_opacity = "yes";
      text_composition_strategy = "platform";
    };
  };

  # tmux terminal manager
  programs.tmux.enable = true;

  # fastfetch
  programs.fastfetch = {
    enable = true;
    settings = {
      logo = {
        type = "file";
        source = ./fastfetchLogo.txt;
        color = {
          "1" = "38;2;255;209;102";
        }; # gold
        padding.right = 2;
      };
      display = {
        separator = "  ";
        color = {
          keys = "#b86bff";
          title = "#37e6e6";
        };
      };
      modules = [
        "os"
        "kernel"
        "packages"
        "de"
        "wm"
        "cpu"
        "gpu"
        "memory"
      ];
    };
  };

  # git
  programs.git = {
    enable = true;
    settings = {
      user.name = vars.fullName;
      user.email = vars.gitEmail;
    };
  };

  # enable github cli
  programs.gh = {
    enable = true;
    gitCredentialHelper.enable = true;
  };

  # enable home-manager
  programs.home-manager.enable = true;
}
