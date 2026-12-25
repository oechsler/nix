# Neovim Configuration
#
# This module configures Neovim as the default terminal editor.
#
# Features:
# - LazyVim-based configuration (loaded from ~/.config/nvim)
# - Comprehensive plugin suite (UI, navigation, editing, LSP)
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
#   <leader>e            - Focus file explorer (j/k move, h/l change directory)
#   Explorer Enter/BS    - Open/expand node / close directory
#   s / S                - Flash jump / Flash Treesitter
#   <leader>h/j/k/l      - Focus split left/down/up/right
#   <leader>Enter/-      - Vertical / horizontal split
#   <leader>q/z          - Close split / zoom current split
#   Ctrl+H/J/K/L         - Resize split left/down/up/right
#   <leader>1-9          - Switch to buffer 1-9
#   <leader>t/w          - New / close buffer
#   Ctrl+Tab             - Next buffer tab
#   Ctrl+Shift+Tab       - Previous buffer tab
#   Alt+Left/Right       - Move buffer tab left/right
#   <leader>bp/bc        - Pick buffer / pick buffer to close
#   <leader>cf           - Format code
#   <leader>mp           - Toggle Markdown preview (Markdown buffers)
#   <leader>ot           - Toggle OpenCode
#   <leader>oa/os        - Ask OpenCode / select OpenCode
#   <leader>of/or/oi     - Fix diagnostics / review / implement
#   <leader>op           - Select OpenCode prompt
#   <leader>on/ou        - New session / undo last session change
#   go / goo             - Send object / line to OpenCode
#   Ctrl+Shift+U/D       - Scroll OpenCode up/down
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
      opencode-nvim
    ];

    #---------------------------
    # Lua Configuration
    #---------------------------
    # Inline Lua config (executed before LazyVim)
    # Full config loaded from ~/.config/nvim (LazyVim)
    initLua = ''
      --------------------------------------------------------
      -- Colorscheme (Catppuccin)
      --------------------------------------------------------
      do
        local compile_path = vim.fn.stdpath("cache") .. "/catppuccin-nvim"
        vim.fn.mkdir(compile_path, "p")
        vim.opt.runtimepath:append(compile_path)
        require("catppuccin").setup({
          flavour = "${theme.catppuccin.flavor}",
          compile_path = compile_path,
        })
        vim.cmd.colorscheme("catppuccin")
      end

      vim.g.transparent_enabled = true
      require("transparent").setup({})

      vim.g.mapleader = " "
      vim.g.maplocalleader = " "

      -- Editor settings
      vim.opt.number = true
      vim.opt.relativenumber = true
      vim.opt.signcolumn = "yes"
      vim.opt.showmode = false
      vim.opt.shortmess:append("I")
      vim.opt.mouse = "a"
      vim.opt.clipboard = "unnamedplus"
      vim.opt.undofile = true
      vim.opt.ignorecase = true
      vim.opt.smartcase = true
      vim.opt.breakindent = true
      vim.opt.splitright = true
      vim.opt.splitbelow = true
      vim.opt.cursorline = true
      vim.opt.scrolloff = 10
      vim.opt.updatetime = 250
      vim.opt.timeoutlen = 300
      vim.opt.confirm = true
      vim.opt.inccommand = "split"
      vim.opt.list = true
      vim.opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }

      vim.diagnostic.config({
        severity_sort = true,
        float = { border = "rounded", source = "if_many" },
        underline = { severity = vim.diagnostic.severity.ERROR },
        virtual_text = { spacing = 2 },
        signs = true,
      })

      --------------------------------------------------------
      -- UI
      --------------------------------------------------------
      do
        local palette = require("catppuccin.palettes").get_palette()
        local accent = palette.${theme.catppuccin.accent}
        local custom_theme = {
          normal = {
            a = { fg = palette.crust, bg = accent, gui = "bold" },
            b = { fg = palette.subtext0, bg = palette.surface0 },
            c = { fg = palette.text, bg = palette.crust },
          },
          insert = {
            a = { fg = palette.crust, bg = palette.green, gui = "bold" },
            b = { fg = palette.subtext0, bg = palette.surface0 },
            c = { fg = palette.text, bg = palette.crust },
          },
          visual = {
            a = { fg = palette.crust, bg = palette.yellow, gui = "bold" },
            b = { fg = palette.subtext0, bg = palette.surface0 },
            c = { fg = palette.text, bg = palette.crust },
          },
          replace = {
            a = { fg = palette.crust, bg = palette.red, gui = "bold" },
            b = { fg = palette.subtext0, bg = palette.surface0 },
            c = { fg = palette.text, bg = palette.crust },
          },
          command = {
            a = { fg = palette.crust, bg = palette.peach, gui = "bold" },
            b = { fg = palette.subtext0, bg = palette.surface0 },
            c = { fg = palette.text, bg = palette.crust },
          },
          inactive = {
            a = { fg = palette.overlay2, bg = palette.surface0, gui = "bold" },
            b = { fg = palette.overlay2, bg = palette.surface0 },
            c = { fg = palette.overlay2, bg = palette.mantle },
          },
        }
        require("lualine").setup({
          options = {
            theme = custom_theme,
            section_separators = { left = "", right = "" },
            component_separators = { left = "", right = "" },
            disabled_filetypes = { statusline = { "neo-tree" } },
          },
          sections = {
            lualine_a = { "mode" },
            lualine_b = { "branch", "diff", "diagnostics" },
            lualine_c = { "filename" },
            lualine_x = { "encoding", "fileformat", "filetype" },
            lualine_y = { "progress" },
            lualine_z = {
              {
                function() return require("opencode").statusline() end,
                color = { fg = palette.crust, bg = accent },
              },
            },
          },
          tabline = {},
          extensions = {},
        })

      require("bufferline").setup({
        options = {
          numbers = "ordinal",
          show_close_icon = false,
          show_buffer_close_icons = true,
          separator_style = "thin",
          close_command = "bdelete! %d",
          middle_mouse_command = "bdelete! %d",
          diagnostics = "nvim_lsp",
          diagnostics_indicator = function(count, level)
            local icon = level:match("error") and " " or " "
            return icon .. count
          end,
          offsets = {
            { filetype = "NvimTree", text = "Explorer", text_align = "center", separator = true },
          },
        },
        highlights = {
          buffer_selected = {
            fg = accent,
            gui = "bold",
          },
          separator_selected = {
            fg = accent,
          },
          indicator_selected = {
            fg = accent,
          },
        },
      })
      end

      require("ibl").setup({
        indent = { char = "│" },
        scope = { enabled = true, show_start = false, show_end = false },
      })

      require("noice").setup({
        lsp = {
          override = {
            ["vim.lsp.util.convert_input_to_markdown_lines"] = true,
            ["vim.lsp.util.stylize_markdown"] = true,
            ["cmp.entry.get_documentation"] = true,
          },
        },
        presets = {
          bottom_search = true,
          command_palette = true,
          long_message_to_split = true,
          lsp_doc_border = true,
        },
      })

      --------------------------------------------------------
      -- Navigation
      --------------------------------------------------------
        require("nvim-tree").setup({
          on_attach = function(bufnr)
            local api = require("nvim-tree.api")
            api.map.on_attach.default(bufnr)

            local opts = { buffer = bufnr, noremap = true, silent = true, nowait = true }
            vim.keymap.set("n", "h", api.tree.change_root_to_parent, vim.tbl_extend("force", opts, {
              desc = "nvim-tree: Go to parent directory",
            }))
            vim.keymap.set("n", "l", function()
              local node = api.tree.get_node_under_cursor()
              if node and node.type == "directory" then
                api.tree.change_root_to_node(node)
              elseif node then
                api.node.open.edit(node)
              end
            end, vim.tbl_extend("force", opts, {
              desc = "nvim-tree: Enter directory or open file",
            }))
          end,
          -- Disabled: btrfs + libuv causes ENOSPC on fs_event watchers
          filesystem_watchers = { enable = false },
        sync_root_with_cwd = true,
        reload_on_bufenter = true,
        view = {
          adaptive_size = false,
          preserve_window_proportions = true,
        },
      })

      require("telescope").setup({ extensions = { fzf = {} } })
      pcall(require("telescope").load_extension, "fzf")

      do
        local dashboard = require("alpha.themes.dashboard")
        dashboard.section.header.opts.hl = "AlphaHeader"
        dashboard.section.buttons.val = {
          dashboard.button("f", "Find file", "<cmd>Telescope find_files<CR>"),
          dashboard.button("r", "Recent files", "<cmd>Telescope oldfiles<CR>"),
          dashboard.button("g", "Search text", "<cmd>Telescope live_grep<CR>"),
          dashboard.button("n", "New file", "<cmd>ene<CR>"),
          dashboard.button("q", "Quit", "<cmd>qa<CR>"),
        }
        for _, button in ipairs(dashboard.section.buttons.val) do
          button.opts.hl = "AlphaButton"
          button.opts.hl_shortcut = "AlphaShortcut"
        end

        local palette = require("catppuccin.palettes").get_palette()
        vim.api.nvim_set_hl(0, "AlphaHeader", {
          fg = palette.${theme.catppuccin.accent},
          bg = "NONE",
          bold = true,
        })
        vim.api.nvim_set_hl(0, "AlphaButton", { fg = palette.text, bg = "NONE" })
        vim.api.nvim_set_hl(0, "AlphaShortcut", { fg = palette.mauve, bg = "NONE", bold = true })
        dashboard.config.layout = {
          {
            type = "group",
            val = {
              dashboard.section.header,
              { type = "padding", val = 2 },
              dashboard.section.buttons,
            },
            opts = { position = "v_center" },
          },
        }
        require("alpha").setup(dashboard.config)
      end

      require("flash").setup()

      --------------------------------------------------------
      -- Editing
      --------------------------------------------------------
      vim.api.nvim_create_autocmd("FileType", {
        callback = function(args)
          if vim.bo[args.buf].filetype == "alpha" then
            vim.opt_local.cursorline = false
            vim.opt_local.number = false
            vim.opt_local.relativenumber = false
            vim.opt_local.signcolumn = "no"
            vim.opt_local.list = false
            vim.opt_local.fillchars = { eob = " " }
          end
          pcall(vim.treesitter.start)
          if vim.bo[args.buf].filetype == "markdown" then
            vim.keymap.set("n", "<leader>mp", "<cmd>MarkdownPreviewToggle<cr>", {
              buffer = args.buf,
              desc = "Toggle Markdown preview",
            })
          end
        end,
      })

      vim.api.nvim_create_autocmd("TextYankPost", {
        callback = function() vim.hl.on_yank() end,
      })


      require("mini.pairs").setup()

      require("gitsigns").setup({
        signs = {
          add = { text = "+" },
          change = { text = "~" },
          delete = { text = "_" },
          topdelete = { text = "‾" },
          changedelete = { text = "~" },
        },
        current_line_blame = true,
        current_line_blame_opts = { delay = 300 },
      })

      require("todo-comments").setup()

      require("grug-far").setup()

      --------------------------------------------------------
      -- opencode
      --------------------------------------------------------
      vim.o.autoread = true  -- required for buffer reload after edits
      vim.g.opencode_opts = {}

      require("which-key").setup()
      require("which-key").add({
        { "<leader>b", group = "Buffers", icon = "󰓩" },
        { "<leader>o", group = "Open Code" },
        { "<leader>c", group = "Code" },
        { "<leader>f", group = "Find" },
        { "<leader>g", group = "Git" },
        { "<leader>m", group = "Markdown" },
      })

      --------------------------------------------------------
      -- LSP & Completion
      --------------------------------------------------------
      require("blink.cmp").setup({
        keymap = {
          preset = "default",
          ["<Tab>"] = { "select_next", "snippet_forward", "fallback" },
          ["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
          ["<CR>"] = { "accept", "fallback" },
        },
        completion = {
          list = { selection = { preselect = true, auto_insert = true } },
          menu = { border = "rounded" },
          documentation = { auto_show = true, window = { border = "rounded" } },
          ghost_text = { enabled = true },
        },
        sources = { default = { "lsp", "path", "snippets", "buffer" } },
      })

      vim.lsp.config("*", { capabilities = require("blink.cmp").get_lsp_capabilities() })
      vim.lsp.config("nil_ls", {
        cmd = { "nil" },
        filetypes = { "nix" },
        root_markers = { "flake.nix", "shell.nix", "default.nix" },
      })
      vim.lsp.config("gopls", {
        cmd = { "gopls" },
        filetypes = { "go", "gomod", "gowork", "gotmpl" },
        root_markers = { "go.mod" },
      })
      vim.lsp.config("rust_analyzer", {
        cmd = { "rust-analyzer" },
        filetypes = { "rust" },
        root_markers = { "Cargo.toml" },
      })
      vim.lsp.config("ts_ls", {
        cmd = { "typescript-language-server", "--stdio" },
        filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
        root_markers = { "tsconfig.json", "jsconfig.json", "package.json" },
      })
       vim.lsp.config("jdtls", {
         cmd = { "jdtls" },
         filetypes = { "java" },
         root_markers = { "pom.xml", "build.gradle", ".project" },
       })
       vim.lsp.config("kotlin_language_server", {
         cmd = { "kotlin-language-server" },
         filetypes = { "kotlin" },
         root_markers = { "settings.gradle", "settings.gradle.kts", "build.gradle", "build.gradle.kts", ".git" },
       })
       vim.lsp.config("lua_ls", {
         cmd = { "lua-language-server" },
         filetypes = { "lua" },
         root_markers = { ".luarc.json", ".luacheckrc", ".git" },
       })
       vim.lsp.config("bashls", {
         cmd = { "bash-language-server", "start" },
         filetypes = { "sh", "bash", "zsh" },
         root_markers = { ".git" },
       })
       vim.lsp.config("fish_lsp", {
         cmd = { "fish-lsp", "start" },
         filetypes = { "fish" },
         root_markers = { ".git" },
       })
       vim.lsp.config("yamlls", {
         cmd = { "yaml-language-server", "--stdio" },
         filetypes = { "yaml" },
         root_markers = { ".git" },
       })
       vim.lsp.config("pyright", {
         cmd = { "pyright-langserver", "--stdio" },
         filetypes = { "python" },
         root_markers = { "pyproject.toml", "setup.py", "setup.cfg", "requirements.txt", ".git" },
       })
       vim.lsp.config("marksman", {
         cmd = { "marksman", "server" },
         filetypes = { "markdown" },
         root_markers = { ".git" },
       })
       vim.lsp.config("jsonls", {
         cmd = { "vscode-json-language-server", "--stdio" },
         filetypes = { "json", "jsonc" },
         root_markers = { "package.json", ".git" },
       })
       vim.lsp.config("taplo", {
         cmd = { "taplo", "lsp", "stdio" },
         filetypes = { "toml" },
         root_markers = { "pyproject.toml", "Cargo.toml", ".git" },
       })
        vim.lsp.config("clangd", {
         cmd = { "clangd" },
         filetypes = { "c", "cpp", "objc", "objcpp" },
          root_markers = { "compile_commands.json", "compile_flags.txt", "CMakeLists.txt", ".git" },
        })
        vim.lsp.config("cmake", {
          cmd = { "cmake-language-server" },
          filetypes = { "cmake" },
          root_markers = { "CMakeLists.txt", ".git" },
        })
        vim.lsp.config("cssls", {
          cmd = { "vscode-css-language-server", "--stdio" },
          filetypes = { "css", "scss", "less" },
          root_markers = { "package.json", ".git" },
        })
        vim.lsp.config("html", {
          cmd = { "vscode-html-language-server", "--stdio" },
          filetypes = { "html" },
          root_markers = { "package.json", ".git" },
        })
        vim.lsp.config("dockerls", {
          cmd = { "docker-langserver", "--stdio" },
          filetypes = { "dockerfile" },
          root_markers = { "Dockerfile", ".git" },
        })
        vim.lsp.config("sqlls", {
          cmd = { "sqls" },
          filetypes = { "sql" },
          root_markers = { ".git" },
        })
        vim.lsp.config("terraformls", {
          cmd = { "terraform-ls", "serve" },
          filetypes = { "terraform", "hcl" },
          root_markers = { ".terraform", "main.tf", ".git" },
        })
       vim.lsp.enable({ ${enabledLsp} })

        require("conform").setup({
         formatters = {
           cmake_format = { command = "cmake-format", args = { "-i", "$FILENAME" } },
           sql_formatter = { command = "sql-formatter", args = { "--fix", "$FILENAME" } },
           tofu_fmt = { command = "tofu", args = { "fmt", "$FILENAME" } },
         },
         formatters_by_ft = {
            ${lib.optionalString (languageEnabled "shell") ''bash = { "shfmt" }, fish = { "fish_indent" }, sh = { "shfmt" }, zsh = { "shfmt" },''}
            ${lib.optionalString (languageEnabled "c") ''c = { "clang_format" }, cpp = { "clang_format" },''}
            ${lib.optionalString (languageEnabled "go") ''go = { "gofumpt" },''}
            ${lib.optionalString (languageEnabled "java") ''java = { "google-java-format" },''}
            ${lib.optionalString (languageEnabled "javascript") ''javascript = { "prettierd" }, javascriptreact = { "prettierd" },''}
            ${lib.optionalString (languageEnabled "json") ''json = { "prettierd" },''}
            ${lib.optionalString (languageEnabled "kotlin") ''kotlin = { "ktlint" }, kotlin_script = { "ktlint" },''}
            ${lib.optionalString (languageEnabled "lua") ''lua = { "stylua" },''}
            ${lib.optionalString (languageEnabled "markdown") ''markdown = { "prettierd" },''}
            ${lib.optionalString (languageEnabled "nix") ''nix = { "nixfmt" },''}
            ${lib.optionalString (languageEnabled "python") ''python = { "ruff" },''}
            ${lib.optionalString (languageEnabled "rust") ''rust = { "rustfmt" },''}
            ${lib.optionalString (languageEnabled "typescript") ''typescript = { "prettierd" }, typescriptreact = { "prettierd" },''}
            ${lib.optionalString (languageEnabled "yaml") ''yaml = { "prettierd" },''}
            ${lib.optionalString (languageEnabled "cmake") ''cmake = { "cmake_format" },''}
            ${lib.optionalString (
              languageEnabled "css" || languageEnabled "html" || languageEnabled "scss"
            ) ''css = { "prettierd" }, html = { "prettierd" }, scss = { "prettierd" },''}
            ${lib.optionalString (languageEnabled "sql") ''sql = { "sql_formatter" },''}
            ${lib.optionalString (languageEnabled "terraform") ''terraform = { "tofu_fmt" }, hcl = { "tofu_fmt" },''}
         },
        format_on_save = { timeout_ms = 500, lsp_format = "fallback" },
      })

      --------------------------------------------------------
      -- Keymaps
      --------------------------------------------------------
      local builtin = require("telescope.builtin")

      -- General
      vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR>", { desc = "Clear search" })
      vim.keymap.set("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Exit terminal mode" })

      -- Find (Telescope)
      vim.keymap.set("n", "<leader>ff", builtin.find_files, { desc = "Find files" })
      vim.keymap.set("n", "<leader>fg", builtin.live_grep, { desc = "Grep" })
      vim.keymap.set("n", "<leader>fb", builtin.buffers, { desc = "Buffers" })
      vim.keymap.set("n", "<leader>fh", builtin.help_tags, { desc = "Help" })
      vim.keymap.set("n", "<leader>fd", builtin.diagnostics, { desc = "Diagnostics" })
      vim.keymap.set("n", "<leader>fr", builtin.resume, { desc = "Resume search" })
      vim.keymap.set("n", "<leader>f.", builtin.oldfiles, { desc = "Recent files" })
      vim.keymap.set("n", "<leader>ft", "<cmd>TodoTelescope<cr>", { desc = "TODOs" })
      vim.keymap.set("n", "<leader>/", function()
        builtin.current_buffer_fuzzy_find(require("telescope.themes").get_dropdown({ previewer = false }))
      end, { desc = "Search in buffer" })
      vim.keymap.set("n", "<leader>fs", "<cmd>GrugFar<cr>", { desc = "Search & Replace" })
      vim.keymap.set("v", "<leader>fs", "<cmd>GrugFarWithSelection<cr>", { desc = "Search & Replace selection" })

      -- Git
      vim.keymap.set("n", "<leader>gb", "<cmd>Gitsigns toggle_current_line_blame<cr>", { desc = "Toggle blame" })
      vim.keymap.set("n", "<leader>gp", "<cmd>Gitsigns preview_hunk<cr>", { desc = "Preview hunk" })
      vim.keymap.set("n", "<leader>gr", "<cmd>Gitsigns reset_hunk<cr>", { desc = "Reset hunk" })
      vim.keymap.set("n", "<leader>gs", "<cmd>Gitsigns stage_hunk<cr>", { desc = "Stage hunk" })

      -- Navigation
      vim.keymap.set("n", "<leader>e", "<cmd>NvimTreeFocus<cr>", { desc = "File explorer" })
      vim.keymap.set({ "n", "x", "o" }, "s", function() require("flash").jump() end, { desc = "Flash" })
      vim.keymap.set({ "n", "x", "o" }, "S", function() require("flash").treesitter() end, { desc = "Flash Treesitter" })

      -- Splits
      vim.keymap.set("n", "<leader>h", "<C-w>h", { desc = "Focus left" })
      vim.keymap.set("n", "<leader>j", "<C-w>j", { desc = "Focus down" })
      vim.keymap.set("n", "<leader>k", "<C-w>k", { desc = "Focus up" })
      vim.keymap.set("n", "<leader>l", "<C-w>l", { desc = "Focus right" })
      vim.keymap.set("n", "<leader><CR>", "<cmd>vsplit<cr>", { desc = "Vertical split" })
      vim.keymap.set("n", "<leader>-", "<cmd>split<cr>", { desc = "Horizontal split" })
      vim.keymap.set("n", "<leader>q", "<cmd>close<cr>", { desc = "Close split" })
      vim.keymap.set("n", "<leader>z", "<cmd>only<cr>", { desc = "Zoom (close other splits)" })
      vim.keymap.set("n", "<C-h>", "<C-w><", { desc = "Resize left" })
      vim.keymap.set("n", "<C-j>", "<C-w>+", { desc = "Resize down" })
      vim.keymap.set("n", "<C-k>", "<C-w>-", { desc = "Resize up" })
      vim.keymap.set("n", "<C-l>", "<C-w>>", { desc = "Resize right" })

      -- Buffers
      for i = 1, 9 do
        vim.keymap.set("n", "<leader>" .. i, "<cmd>BufferLineGoToBuffer " .. i .. "<cr>", { desc = "Buffer " .. i })
      end
      vim.keymap.set("n", "<leader>t", "<cmd>enew<cr>", { desc = "New buffer" })
      vim.keymap.set("n", "<leader>w", "<cmd>bdelete<cr>", { desc = "Close buffer" })
      vim.keymap.set("n", "<C-Tab>", "<cmd>BufferLineCycleNext<cr>", { desc = "Next tab" })
      vim.keymap.set("n", "<C-S-Tab>", "<cmd>BufferLineCyclePrev<cr>", { desc = "Previous tab" })
      vim.keymap.set("n", "<A-Right>", "<cmd>BufferLineMoveNext<cr>", { desc = "Move tab right" })
      vim.keymap.set("n", "<A-Left>", "<cmd>BufferLineMovePrev<cr>", { desc = "Move tab left" })
      vim.keymap.set("n", "<leader>bp", "<cmd>BufferLinePick<cr>", { desc = "Pick buffer" })
      vim.keymap.set("n", "<leader>bc", "<cmd>BufferLinePickClose<cr>", { desc = "Pick buffer to close" })

      vim.keymap.set("c", "<CR>", function()
        if vim.fn.getcmdtype() ~= ":" then return "<CR>" end
        local cmd = vim.fn.getcmdline()
        local bufs = vim.tbl_filter(function(b) return vim.bo[b].buflisted end, vim.api.nvim_list_bufs())
        if #bufs > 1 then
          if cmd == "q" then return "<C-u>bdelete<CR>" end
          if cmd == "q!" then return "<C-u>bdelete!<CR>" end
          if cmd == "wq" then return "<C-u>write | bdelete<CR>" end
          if cmd == "wq!" then return "<C-u>write | bdelete!<CR>" end
        end
        return "<CR>"
      end, { expr = true })

      -- Code
      vim.keymap.set({ "n", "v" }, "<leader>cf", function()
        require("conform").format({ async = true, lsp_format = "fallback" })
      end, { desc = "Format" })

      -- Open Code
      vim.keymap.set({ "n", "t" }, "<leader>ot", function() require("opencode").toggle() end,                                        { desc = "Toggle" })
      vim.keymap.set({ "n", "x" }, "<leader>oa", function() require("opencode").ask("@this: ") end,                                  { desc = "Ask @this" })
      vim.keymap.set({ "n", "x" }, "<leader>os", function() require("opencode").select() end,                                        { desc = "Select OpenCode" })
      vim.keymap.set({ "n", "x" }, "<leader>of", function() require("opencode").prompt("Fix @diagnostics") end,                      { desc = "Fix diagnostics" })
      vim.keymap.set({ "n", "x" }, "<leader>or", function() require("opencode").prompt("Review @this for correctness") end,          { desc = "Review" })
      vim.keymap.set({ "n", "x" }, "<leader>oi", function() require("opencode").prompt("Implement @this") end,                         { desc = "Implement" })
      vim.keymap.set({ "n", "x" }, "<leader>op", function() require("opencode").select() end,                                        { desc = "Select prompt" })
      vim.keymap.set("n",          "<leader>on", function() require("opencode").command("session.new") end,                           { desc = "New session" })
      vim.keymap.set("n",          "<leader>ou", function() require("opencode").command("session.undo") end,                          { desc = "Undo last" })
      vim.keymap.set({ "n", "x" }, "go", function() return require("opencode").operator("@this ") end,                                { desc = "Append to OpenCode", expr = true })
      vim.keymap.set("n", "goo", function() return require("opencode").operator("@this ") .. "_" end,                                  { desc = "Append line to OpenCode", expr = true })
      vim.keymap.set("n", "<S-C-u>", function() require("opencode").command("session.half.page.up") end,                             { desc = "Scroll OpenCode up" })
      vim.keymap.set("n", "<S-C-d>", function() require("opencode").command("session.half.page.down") end,                           { desc = "Scroll OpenCode down" })

      -- LSP (attached per buffer)
      vim.api.nvim_create_autocmd("LspAttach", {
        callback = function(args)
          local map = function(keys, func, desc)
            vim.keymap.set("n", keys, func, { buffer = args.buf, desc = desc })
          end
          map("gd", vim.lsp.buf.definition, "Go to definition")
          map("gD", vim.lsp.buf.declaration, "Go to declaration")
          map("gr", vim.lsp.buf.references, "References")
          map("gi", vim.lsp.buf.implementation, "Go to implementation")
          map("K", vim.lsp.buf.hover, "Hover")
          map("<leader>ca", vim.lsp.buf.code_action, "Code action")
          map("<leader>rn", vim.lsp.buf.rename, "Rename")
          map("<leader>ds", builtin.lsp_document_symbols, "Document symbols")

          local client = vim.lsp.get_client_by_id(args.data.client_id)
          if client and client:supports_method("textDocument/documentHighlight") then
            local group = vim.api.nvim_create_augroup("lsp-highlight-" .. args.buf, { clear = true })
            vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
              buffer = args.buf, group = group,
              callback = vim.lsp.buf.document_highlight,
            })
            vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
              buffer = args.buf, group = group,
              callback = vim.lsp.buf.clear_references,
            })
          end
        end,
      })
    '';
  };
}
