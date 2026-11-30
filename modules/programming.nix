{
  pkgs,
  inputs,
  vars,
  lib,
  ...
}:
{
  environment.systemPackages = with pkgs; [
    # Code
    # language servers
    # python: the interpreter and pylsp, with the plugins that make it report errors
    (python3.withPackages (
      ps: with ps; [
        python-lsp-server
        pyflakes
        pycodestyle
        mccabe
        black
      ]
    ))
    vscode-langservers-extracted # html/css/json
    kdePackages.qtdeclarative # qml
    typescript-language-server # ts
    lua-language-server # lua
    gopls # go
    ccls # c
    nil # nix

    # go
    go # compiler
    golangci-lint # go linter

    # C
    cmake
    gcc # c compiler/linker
    gpp # c++ copmiler/linker
    clang

    # rust
    cargo
    rustfmt
    rustc
    rust-analyzer
    lldb # debugger
    cargo-nextest # rust better test extenstion
    pkg-config # how crates find lib

    nixfmt # nix formatter
    lld # linker
    python3 # python

    # version control
    git
    gh # github cli

    # trcode terminal ide
    inputs.terminal_code.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];

  # linker
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      stdenv.cc.cc.lib # libstdc++
      zlib
      openssl
      curl
      icu
    ];
  };

  # docker
  virtualisation.docker.enable = true;

  # postgress SQL database
  services.postgresql.enable = true;
}
