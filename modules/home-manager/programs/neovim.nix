# Neovim Configuration
#
# This module configures Neovim as the default terminal editor.
#
# Features:
# - Nix-managed Neovim configuration and plugins
# - UI, navigation, editing, LSP, and formatting
# - Treesitter syntax highlighting for all configured language environments
# - LSP servers for Nix, shell, Fish, YAML, Python, Go, Rust, JS/TS, Java, Kotlin, JSON, TOML, and C/C++
# - Formatters for Nix, shell, Python, Go, Rust, JS/TS, Java, JSON, YAML, Markdown, and C/C++
# - Clipboard integration (wl-clipboard for Wayland)
#
# Plugin categories:
# - UI: lualine, bufferline, indent-blankline, noice, notify
# - Navigation: nvim-tree, telescope, flash
# - Editing: treesitter, mini.nvim, gitsigns, todo-comments, which-key
# - LSP: blink-cmp (completion), conform (formatting)
# - Tools: grug-far (search/replace)
#
# Aliases:
#   vi, vim → nvim
#   EDITOR → nvim
#
# Keybindings (leader = Space):
#   Esc                  - Clear search highlights
#   Esc+Esc (terminal)   - Exit terminal mode
#   <leader>ff/fg        - Find files / grep
#   <leader>fb/fh        - Buffers / help
#   <leader>fd/fr        - Diagnostics / resume search
#   <leader>f./ft       - Recent files / TODOs
#   <leader>/            - Search current buffer
#   <leader>fs           - Search and replace (visual selection supported)
#   <leader>gb/gp        - Toggle Git blame / preview hunk
#   <leader>gr/gs        - Reset / stage hunk
#   <leader>e            - Toggle file explorer (j/k move, h/l change directory)
#   Explorer Enter/BS    - Open/expand node / close directory
#   <leader>sj/sT        - Flash jump / Flash Treesitter
#   <leader>h/j/k/l      - Focus split left/down/up/right
#   <leader>Enter/-      - Vertical / horizontal split
#   <leader>q/z          - Close split / zoom current split
#   Ctrl+H/J/K/L         - Resize split left/down/up/right
#   <leader>1-9          - Switch to buffer 1-9
#   <leader>t/w          - New / close buffer
#   Ctrl+Tab             - Next buffer
#   Ctrl+Shift+Tab       - Previous buffer
#   Alt+Left/Right       - Move buffer left/right
#   <leader>bp/bc        - Pick buffer / pick buffer to close
#   <leader>cf           - Format code
#   <leader>mp           - Toggle Markdown preview (Markdown buffers)
#   <leader>om           - Mention current file to OpenCode
#   go / goo             - Mention motion / current line to OpenCode
#   LSP: gd/gD/gr/gi     - Definition / declaration / references / implementation
#   LSP: K               - Hover documentation
#   LSP: <leader>ca/rn   - Code action / rename
#   LSP: <leader>ds      - Document symbols

{
  pkgs,
  theme,
  lib,
  features,
  ...
}:

let
  # Nixpkgs' 1.0.2 release uses the removed OpenCode V1 API; pin its V2 attach-only implementation.
  opencodeNvim = pkgs.vimUtils.buildVimPlugin {
    pname = "opencode.nvim";
    version = "unstable-2026-12-23";
    src = pkgs.fetchFromGitHub {
      owner = "nickjvandyke";
      repo = "opencode.nvim";
      rev = "538cabf2f94fec9e7113faa641d2109b376f41ef";
      hash = "sha256-nrK+s2nPGoUaMliDglupJMOrMyER/IPb34Vb7PFKVgY=";
    };
  };
  selectedLanguages =
    if features.dev.languages == [ ] then
      (import ../../lib/development.nix).languageNames
    else
      features.dev.languages;
  languageEnabled = name: builtins.elem name selectedLanguages;
  enabledLsp = lib.concatStringsSep ", " (
    lib.flatten [
      (lib.optional (languageEnabled "nix") "\"nil_ls\"")
      (lib.optional (languageEnabled "go") "\"gopls\"")
      (lib.optional (languageEnabled "rust") "\"rust_analyzer\"")
      (lib.optional (languageEnabled "typescript") "\"ts_ls\"")
      (lib.optional (languageEnabled "java") "\"jdtls\"")
      (lib.optional (languageEnabled "kotlin") "\"kotlin_language_server\"")
      (lib.optional (languageEnabled "lua") "\"lua_ls\"")
      (lib.optional (languageEnabled "shell") ''"bashls", "fish_lsp"'')
      (lib.optional (languageEnabled "python") "\"pyright\"")
      (lib.optional (languageEnabled "markdown") "\"marksman\"")
      (lib.optional (languageEnabled "json") "\"jsonls\"")
      (lib.optional (languageEnabled "toml") "\"taplo\"")
      (lib.optional (languageEnabled "c") "\"clangd\"")
      (lib.optional (languageEnabled "yaml") "\"yamlls\"")
      (lib.optional (languageEnabled "cmake") "\"cmake\"")
      (lib.optional (languageEnabled "css") "\"cssls\"")
      (lib.optional (languageEnabled "html") "\"html\"")
      (lib.optional (languageEnabled "docker") "\"dockerls\"")
      (lib.optional (languageEnabled "sql") "\"sqlls\"")
      (lib.optional (languageEnabled "terraform") "\"terraformls\"")
    ]
  );
  formattersByLanguage = {
    shell = {
      bash = "shfmt";
      fish = "fish_indent";
      sh = "shfmt";
      zsh = "shfmt";
    };
    c = {
      c = "clang_format";
      cpp = "clang_format";
    };
    go.go = "gofumpt";
    java.java = "google-java-format";
    javascript = {
      javascript = "prettierd";
      javascriptreact = "prettierd";
    };
    json.json = "prettierd";
    kotlin = {
      kotlin = "ktlint";
      kotlin_script = "ktlint";
    };
    lua.lua = "stylua";
    markdown.markdown = "prettierd";
    nix.nix = "nixfmt";
    python.python = "ruff";
    rust.rust = "rustfmt";
    typescript = {
      typescript = "prettierd";
      typescriptreact = "prettierd";
    };
    yaml.yaml = "prettierd";
    cmake.cmake = "cmake_format";
    css = {
      css = "prettierd";
      scss = "prettierd";
    };
    html.html = "prettierd";
    scss.scss = "prettierd";
    sql.sql = "sql_formatter";
    terraform = {
      terraform = "tofu_fmt";
      hcl = "tofu_fmt";
    };
  };
  enabledFormatters = lib.foldl' (
    result: language: result // (formattersByLanguage.${language} or { })
  ) { } selectedLanguages;
  formatterSettings = lib.concatStringsSep ",\n\t\t" (
    lib.mapAttrsToList (filetype: formatter: ''${filetype} = { "${formatter}" }'') enabledFormatters
  );
  luaConfig =
    builtins.replaceStrings
      [
        "__THEME_FLAVOR__"
        "__THEME_ACCENT__"
        "__ENABLED_LSP__"
        "__FORMATTERS_BY_FT__"
      ]
      [
        (builtins.toJSON theme.catppuccin.flavor)
        (builtins.toJSON theme.catppuccin.accent)
        enabledLsp
        formatterSettings
      ]
      (builtins.readFile ./neovim.lua);
in
{
  #===========================
  # Configuration
  #===========================

  # Catppuccin-nix auto-integration disabled — plugin managed manually below
  # (avoids the viml/lua type warning since we use pure Lua setup)
  catppuccin.nvim.enable = false;

  programs.neovim = lib.mkIf features.dev.enable {
    enable = true;
    defaultEditor = true; # Set as $EDITOR
    viAlias = true; # vi → nvim
    vimAlias = true; # vim → nvim
    withRuby = false;
    withPython3 = false;

    #---------------------------
    # Plugins
    #---------------------------
    plugins = with pkgs.vimPlugins; [
      # Colorscheme
      {
        plugin = catppuccin-nvim;
        type = "lua";
      }
      transparent-nvim

      # UI
      lualine-nvim
      bufferline-nvim
      indent-blankline-nvim
      nvim-web-devicons
      alpha-nvim
      noice-nvim
      nui-nvim
      nvim-notify

      # Navigation
      nvim-tree-lua
      telescope-nvim
      telescope-fzf-native-nvim
      plenary-nvim
      flash-nvim

      # Editing
      (nvim-treesitter.withPlugins (
        p: with p; [
          nix
          go
          rust
          javascript
          typescript
          java
          kotlin
          lua
          bash
          json
          yaml
          toml
          fish
          python
          c
          cpp
          html
          css
          xml
          markdown
          markdown_inline
        ]
      ))
      mini-nvim
      gitsigns-nvim
      todo-comments-nvim
      which-key-nvim

      # LSP & Completion
      blink-cmp
      conform-nvim

      # Tools
      grug-far-nvim
      markdown-preview-nvim
      opencodeNvim
    ];
    extraPackages = [ pkgs.curl ];

    #---------------------------
    # Lua Configuration
    #---------------------------
    initLua = luaConfig;
  };
}
