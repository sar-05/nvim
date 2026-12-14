vim.o.number = true
vim.o.relativenumber = true
vim.o.ignorecase = true
vim.o.smartcase = true
vim.o.confirm = true
vim.o.undofile = true
vim.o.cursorline = true
vim.o.shiftwidth = 4
vim.o.tabstop = 4
vim.o.softtabstop = 4
vim.o.expandtab = true
vim.o.signcolumn = "yes"
vim.o.splitright = true
vim.o.splitbelow = true
vim.o.list = true
vim.o.breakindent = true
vim.o.splitkeep = "screen"
vim.o.wrap = false
vim.opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }
vim.o.laststatus = 3
vim.g.netrw_altfile = 1
vim.g.mapleader = " "
vim.g.maplocalleader = " "
vim.wo.foldlevel = 99

-- Disable optional providers
vim.g.loaded_node_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_python3_provider = 0
vim.g.loaded_ruby_provider = 0

-- highlight yanked text
vim.api.nvim_create_autocmd("TextYankPost", {
	desc = "Highlight when yanking (copying) text",
	group = vim.api.nvim_create_augroup("highlight-yank", { clear = true }),
	callback = function()
		vim.hl.hl_op()
	end,
})

-- Save buffer view
vim.api.nvim_create_autocmd("BufWinLeave", {
	desc = "Save view when leaving a buffer",
	callback = function(ev)
		local buf = ev.buf
		if
			--[[Check for appropiate buffers:
      valid buffer: the buffer is in the buffer list
      non-empty name: the buffer name isn't an empty string
      empty type: only non-modifiable buffers like help buffers have types ]]
			--
			vim.api.nvim_buf_is_valid(buf)
			and vim.api.nvim_buf_get_name(buf) ~= ""
			and vim.api.nvim_get_option_value("buftype", { buf = buf }) == ""
		then
			vim.api.nvim_buf_call(buf, function()
				vim.cmd("silent! mkview")
			end)
		end
	end,
})

-- Do not restore curdir when using mkload, as this conflicts with fzf-lua.
vim.opt.viewoptions:remove("curdir")

-- Load view if it exit for the buffer
vim.api.nvim_create_autocmd("BufWinEnter", {
	desc = "Load view when entering a buffer",
	callback = function(ev)
		local buf = ev.buf
		if
			vim.api.nvim_buf_is_valid(buf)
			and vim.api.nvim_buf_get_name(buf) ~= ""
			and vim.api.nvim_get_option_value("buftype", { buf = buf }) == ""
		then
			vim.api.nvim_buf_call(buf, function()
				vim.cmd("silent! loadview")
			end)
		end
	end,
})

-- download plugins
if vim.fn.executable("git") == 1 then
	vim.pack.add({
		{ src = "https://github.com/vague-theme/vague.nvim" },
		{ src = "https://github.com/stevearc/conform.nvim" },
		{ src = "https://github.com/mason-org/mason.nvim" },
		{ src = "https://github.com/WhoIsSethDaniel/mason-tool-installer.nvim" },
		{ src = "https://github.com/nvim-treesitter/nvim-treesitter" },
		{ src = "https://github.com/neovim/nvim-lspconfig" },
	})
else
	vim.notify("Unable to install plugins, no git binary found", vim.log.levels.WARN)
end

-- configure mason
require("mason").setup()

-- configure mason-tool-installer
require("mason-tool-installer").setup({
	ensure_installed = {
		"shfmt",
		"stylua",
		{
			"basedpyright",
			condition = function()
				return vim.fn.executable("python3") == 1
			end,
		},
		"ruff",
		"lua-language-server",
		"bash-language-server",
		"clangd",
		{
			"clang-format",
			condition = function()
				return vim.fn.executable("python3") == 1
			end,
		},
	},
})

-- configure formatters by filetype through conform.nvim
require("conform").setup({
	formatters_by_ft = {
		c = { "clang-format" },
		cpp = { "clang-format" },
		sh = { "shfmt" },
		lua = { "stylua" },
		python = { "ruff_format", "ruff_organize_imports" },
	},
})

vim.keymap.set({ "n" }, "<leader>f", function()
	require("conform").format()
end, { desc = "Format buffer through conform" })

-- trigger parsers update when nvim-treesitter plugin is updated
vim.api.nvim_create_autocmd("PackChanged", {
	desc = "Handle nvim-treesitter updates",
	group = vim.api.nvim_create_augroup("nvim-treesitter", { clear = true }),
	callback = function(event)
		local name, kind = event.data.spec.name, event.data.kind
		if kind == "update" and name == "nvim-treesitter" then
			if not vim.fn.executable("tree-sitter") then
				vim.notify(
					"Couldn't update nvim-treesitter parsers: Missing tree-sitter-cli in path",
					vim.log.levels.WARN
				)
				return
			end
			vim.notify("nvim-treesitter updated, running TSUpdate...", vim.log.levels.INFO)
			local ok = pcall(function()
				vim.cmd("TSUpdate")
			end)
			if ok then
				vim.notify("TSUpdate completed successfully!", vim.log.levels.INFO)
			else
				vim.notify("TSUpdate command failed, skipping", vim.log.levels.WARN)
			end
		end
	end,
})

-- configure tree-sitter parsers
require("nvim-treesitter").install({ "bash", "lua", "c", "cpp", "python" })

vim.api.nvim_create_autocmd("FileType", {
	pattern = { "sh", "lua", "c", "cpp", "python" },
	callback = function()
		vim.treesitter.start()
		vim.wo.foldexpr = "v:lua.vim.treesitter.foldexpr()"
		vim.wo.foldmethod = "expr"
	end,
})

-- Merge lua_ls configuration with custom
vim.lsp.config("lua_ls", {
	settings = {
		Lua = {
			runtime = { version = "LuaJIT" },
			workspace = { checkThirdParty = false, library = { vim.env.VIMRUNTIME } },
		},
	},
})

-- enable language servers
vim.lsp.enable("bashls")
vim.lsp.enable("basedpyright")
vim.lsp.enable("clangd")
vim.lsp.enable("lua_ls")

-- set colorscheme
local colorscheme_status, err = pcall(vim.cmd.colorscheme, "vague")
if not colorscheme_status then
	vim.notify("Unable to set colorscheme: " .. err, vim.log.levels.ERROR)
end
