-- Neovim's runtime configuration. Nix substitutes theme, language-server, and
-- formatter selections into the marked values during Home Manager evaluation.

--------------------------------------------------------
-- Colorscheme (Catppuccin)
--------------------------------------------------------
do
	local compile_path = vim.fn.stdpath("cache") .. "/catppuccin-nvim"
	vim.fn.mkdir(compile_path, "p")
	vim.opt.runtimepath:append(compile_path)
	require("catppuccin").setup({
		flavour = __THEME_FLAVOR__,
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
vim.opt.relativenumber = false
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
vim.opt.inccommand = "nosplit"
vim.opt.laststatus = 2
vim.opt.list = false
vim.opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }

vim.diagnostic.config({
	severity_sort = true,
	float = { border = "rounded", source = "if_many" },
	underline = { severity = vim.diagnostic.severity.ERROR },
	virtual_text = { spacing = 2, source = "if_many" },
	signs = true,
})

--------------------------------------------------------
-- UI
--------------------------------------------------------
local function is_document_buffer(bufnr)
	return vim.api.nvim_buf_is_valid(bufnr)
		and vim.bo[bufnr].buflisted
		and vim.bo[bufnr].buftype == ""
		and vim.api.nvim_buf_get_name(bufnr) ~= ""
		and vim.bo[bufnr].filetype ~= "alpha"
end

local function close_buffer(bufnr)
	if vim.api.nvim_get_current_buf() == bufnr then
		for _, candidate in ipairs(vim.api.nvim_list_bufs()) do
			if candidate ~= bufnr and is_document_buffer(candidate) then
				vim.api.nvim_set_current_buf(candidate)
				break
			end
		end
	end
	vim.cmd("confirm bdelete " .. bufnr)
end

do
	local palette = require("catppuccin.palettes").get_palette()
	require("notify").setup({ background_colour = palette.base })
	local accent = palette[__THEME_ACCENT__]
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
			globalstatus = false,
			section_separators = { left = "", right = "" },
			component_separators = { left = "", right = "" },
			disabled_filetypes = { statusline = { "neo-tree", "alpha" } },
		},
		sections = {
			lualine_a = { "mode" },
			lualine_b = { "branch", "diff", "diagnostics" },
			lualine_c = { "filename" },
			lualine_x = { "encoding", "fileformat", "filetype" },
			lualine_y = { "progress" },
			lualine_z = {
				function()
					local clients = vim.lsp.get_clients({ bufnr = 0 })
					if #clients == 0 then
						return ""
					end
					return "LSP: "
						.. table.concat(
							vim.tbl_map(function(client)
								return client.name
							end, clients),
							", "
						)
				end,
				{
					function()
						return require("opencode").statusline()
					end,
					color = { fg = palette.crust, bg = accent },
				},
			},
		},
		tabline = {},
		extensions = { "nvim-tree" },
	})

	require("bufferline").setup({
		options = {
			numbers = "ordinal",
			show_close_icon = false,
			show_buffer_close_icons = true,
			separator_style = "thin",
			close_command = close_buffer,
			middle_mouse_command = close_buffer,
			diagnostics = "nvim_lsp",
			custom_filter = function(bufnr)
				return vim.bo[bufnr].filetype ~= "alpha"
					and (vim.api.nvim_buf_get_name(bufnr) ~= "" or vim.bo[bufnr].modified)
			end,
			diagnostics_indicator = function(count, level)
				local icon = level:match("error") and " " or level:match("warning") and " " or " "
				return icon .. count
			end,
			offsets = {
				{ filetype = "NvimTree", text = "", text_align = "center", separator = true },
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
		},
	},
	presets = {
		bottom_search = true,
		command_palette = true,
		long_message_to_split = false,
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
		vim.keymap.set(
			"n",
			"h",
			api.tree.change_root_to_parent,
			vim.tbl_extend("force", opts, {
				desc = "nvim-tree: Go to parent directory",
			})
		)
		vim.keymap.set(
			"n",
			"l",
			function()
				local node = api.tree.get_node_under_cursor()
				if node and node.type == "directory" then
					api.tree.change_root_to_node(node)
				elseif node then
					api.node.open.edit(node)
				end
			end,
			vim.tbl_extend("force", opts, {
				desc = "nvim-tree: Enter directory or open file",
			})
		)
	end,
	-- Disabled: btrfs + libuv causes ENOSPC on fs_event watchers
	filesystem_watchers = { enable = false },
	sync_root_with_cwd = true,
	reload_on_bufenter = true,
	hijack_unnamed_buffer_when_opening = true,
	update_focused_file = {
		enable = true,
		update_root = false,
	},
	actions = {
		open_file = {
			resize_window = true,
			window_picker = {
				enable = false,
			},
		},
	},
	view = {
		adaptive_size = false,
		preserve_window_proportions = true,
		width = 32,
	},
	renderer = {
		group_empty = true,
		highlight_git = "name",
		highlight_opened_files = "name",
		indent_markers = {
			enable = true,
		},
	},
	live_filter = {
		always_show_folders = false,
	},
})

require("telescope").setup({ extensions = { fzf = {} } })
pcall(require("telescope").load_extension, "fzf")

require("toggleterm").setup({
	direction = "float",
	float_opts = { border = "rounded" },
})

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
		fg = palette[__THEME_ACCENT__],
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

local function show_start_page()
	if vim.bo.filetype == "alpha" then
		return
	end

	local tree_win = require("nvim-tree.api").tree.winid()
	if tree_win and vim.api.nvim_get_current_win() == tree_win then
		vim.cmd("rightbelow vnew")
	end

	local previous_buffer = vim.api.nvim_get_current_buf()
	vim.cmd("Alpha")
	local alpha_buffer = vim.api.nvim_get_current_buf()
	if previous_buffer ~= alpha_buffer and vim.api.nvim_buf_is_valid(previous_buffer) then
		local previous = vim.bo[previous_buffer]
		if previous.buftype == "" and vim.api.nvim_buf_get_name(previous_buffer) == "" and not previous.modified then
			pcall(vim.api.nvim_buf_delete, previous_buffer, { force = true })
		end
	end
end

local allow_quickfix_open = false
vim.api.nvim_create_autocmd("BufWinEnter", {
	desc = "Close quickfix windows unless explicitly requested",
	callback = function(args)
		if allow_quickfix_open or vim.bo[args.buf].buftype ~= "quickfix" then
			return
		end
		vim.schedule(function()
			for _, win in ipairs(vim.api.nvim_list_wins()) do
				if vim.api.nvim_win_get_buf(win) == args.buf then
					pcall(vim.api.nvim_win_close, win, false)
				end
			end
		end)
	end,
})

vim.api.nvim_create_user_command("QfToggle", function()
	local quickfix_win = vim.fn.getqflist({ winid = 0 }).winid
	if quickfix_win ~= 0 then
		vim.api.nvim_win_close(quickfix_win, false)
		return
	end

	allow_quickfix_open = true
	local ok, err = pcall(vim.cmd, "copen")
	allow_quickfix_open = false
	if not ok then
		error(err)
	end
end, { desc = "Toggle the quickfix list" })

vim.api.nvim_create_autocmd("BufDelete", {
	desc = "Return to the start page after closing the last document",
	callback = function()
		vim.schedule(function()
			if vim.bo[vim.api.nvim_get_current_buf()].filetype == "alpha" then
				return
			end

			local has_document = false
			local empty_buffers = {}
			for _, buf in ipairs(vim.api.nvim_list_bufs()) do
				if vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].buflisted then
					local name = vim.api.nvim_buf_get_name(buf)
					if vim.bo[buf].buftype == "" and name ~= "" and vim.bo[buf].filetype ~= "alpha" then
						has_document = true
					elseif vim.bo[buf].buftype == "" and name == "" then
						if vim.bo[buf].modified then
							has_document = true
						else
							table.insert(empty_buffers, buf)
						end
					end
				end
			end
			if has_document then
				return
			end

			show_start_page()
			for _, buf in ipairs(empty_buffers) do
				if vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].filetype ~= "alpha" then
					pcall(vim.api.nvim_buf_delete, buf, { force = true })
				end
			end
		end)
	end,
})

vim.api.nvim_create_autocmd("VimEnter", {
	once = true,
	desc = "Show the start page when Neovim starts without a file",
	callback = function()
		if vim.fn.argc() ~= 0 or vim.bo.buftype ~= "" or vim.api.nvim_buf_get_name(0) ~= "" then
			return
		end

		show_start_page()
	end,
})

require("flash").setup()

--------------------------------------------------------
-- Editing
--------------------------------------------------------
vim.api.nvim_create_autocmd("FileType", {
	callback = function(args)
		if vim.bo[args.buf].filetype == "alpha" then
			vim.bo[args.buf].buflisted = false
			vim.bo[args.buf].bufhidden = "wipe"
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
	callback = function()
		vim.hl.on_yank()
	end,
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
	current_line_blame = false,
})

require("todo-comments").setup()

require("grug-far").setup()

--------------------------------------------------------
-- opencode
--------------------------------------------------------
vim.o.autoread = true
vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter" }, {
	command = "checktime",
	desc = "Reload files changed outside Neovim",
})
vim.g.opencode_opts = {}

require("which-key").setup()
require("which-key").add({
	{ "<leader>b", group = "Buffers", icon = "󰓩" },
	{ "<leader>o", group = "OpenCode" },
	{ "<leader>c", group = "Code" },
	{ "<leader>f", group = "Find" },
	{ "<leader>g", group = "Git" },
	{ "<leader>m", group = "Markdown" },
	{ "<leader>s", group = "Search" },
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
		list = { selection = { preselect = false, auto_insert = false } },
		menu = { border = "rounded" },
		documentation = { auto_show = true, window = { border = "rounded" } },
		ghost_text = { enabled = false },
	},
	sources = { default = { "lsp", "path", "snippets", "buffer" } },
})

vim.lsp.config("*", { capabilities = require("blink.cmp").get_lsp_capabilities() })
vim.lsp.config("nil_ls", {
	cmd = { "nil" },
	filetypes = { "nix" },
	root_markers = { "flake.nix", "shell.nix", "default.nix" },
	settings = {
		["nil"] = {
			nix = {
				flake = {
					autoArchive = true,
				},
			},
		},
	},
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
vim.lsp.enable({ __ENABLED_LSP__ })

require("conform").setup({
	formatters = {
		cmake_format = { command = "cmake-format", args = { "-i", "$FILENAME" } },
		sql_formatter = { command = "sql-formatter", args = { "--fix", "$FILENAME" } },
		tofu_fmt = { command = "tofu", args = { "fmt", "$FILENAME" } },
	},
	formatters_by_ft = {
		__FORMATTERS_BY_FT__,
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
vim.keymap.set("n", "<leader>e", "<cmd>NvimTreeToggle<cr>", { desc = "Toggle file explorer" })
vim.keymap.set("n", "<leader>ct", "<cmd>ToggleTerm direction=float<cr>", { desc = "Floating terminal" })
vim.keymap.set({ "n", "x", "o" }, "<leader>sj", function()
	require("flash").jump()
end, { desc = "Flash jump" })
vim.keymap.set({ "n", "x", "o" }, "<leader>sT", function()
	require("flash").treesitter()
end, { desc = "Flash Treesitter" })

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
vim.keymap.set("n", "<leader>w", close_buffer, { desc = "Close buffer" })
vim.keymap.set("n", "<C-Tab>", "<cmd>BufferLineCycleNext<cr>", { desc = "Next buffer" })
vim.keymap.set("n", "<C-S-Tab>", "<cmd>BufferLineCyclePrev<cr>", { desc = "Previous buffer" })
vim.keymap.set("n", "<A-Right>", "<cmd>BufferLineMoveNext<cr>", { desc = "Move buffer right" })
vim.keymap.set("n", "<A-Left>", "<cmd>BufferLineMovePrev<cr>", { desc = "Move buffer left" })
vim.keymap.set("n", "<leader>bp", "<cmd>BufferLinePick<cr>", { desc = "Pick buffer" })
vim.keymap.set("n", "<leader>bc", "<cmd>BufferLinePickClose<cr>", { desc = "Pick buffer to close" })

-- Code
vim.keymap.set({ "n", "v" }, "<leader>cf", function()
	require("conform").format({ async = true, lsp_format = "fallback" })
end, { desc = "Format" })

-- Mention context to the separately running OpenCode TUI.
vim.keymap.set("n", "<leader>om", function()
	local path = vim.api.nvim_buf_get_name(0)
	if path ~= "" then
		require("opencode").mention(path)
	end
end, { desc = "Mention current file to OpenCode" })
vim.keymap.set({ "n", "x" }, "go", function()
	return require("opencode").operator()
end, {
	desc = "Mention motion to OpenCode",
	expr = true,
})
vim.keymap.set("n", "goo", function()
	return require("opencode").operator() .. "_"
end, {
	desc = "Mention line to OpenCode",
	expr = true,
})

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

		local client = vim.lsp.get_client_by_id(args.data.client_id)
		if client and client:supports_method("textDocument/documentHighlight") then
			local group = vim.api.nvim_create_augroup("lsp-highlight-" .. args.buf, { clear = true })
			vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
				buffer = args.buf,
				group = group,
				callback = vim.lsp.buf.document_highlight,
			})
			vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
				buffer = args.buf,
				group = group,
				callback = vim.lsp.buf.clear_references,
			})
		end
	end,
})
