{
  pkgs,
  inputs,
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
        black # python fmt
        ps.pytest
        ps.debugpy # python package manager
      ]
    ))
    vscode-langservers-extracted # html/css/json
    kdePackages.qtdeclarative # qml
    typescript-language-server # ts
    lua-language-server # lua
    csharp-ls # c-sharp
    taplo # Cargo.toml
    gopls # go
    ccls # c
    nil # nix

    # go
    go # compiler
    delve # go debugger
    golangci-lint # go linter

    # C
    gcc # c compiler/linker
    gpp # c++ copmiler/linker
    cmake
    clang

    # C-Sharp
    netcoredbg # c-sharp debugger
    dotnet-sdk_10 # compiler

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

    # python
    python3 # python

    # version control
    git
    gh # github cli

    # trcode terminal ide
    inputs.terminal_code.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];

  environment.sessionVariables = {
    DOTNET_ROOT = "${pkgs.dotnet-sdk}/share/dotnet";
    DOTNET_ROOT_X64 = "${pkgs.dotnet-sdk}/share/dotnet";
    DOTNET_MULTILEVEL_LOOKUP = "0";
  };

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
