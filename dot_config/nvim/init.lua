-- Desativa o explorador nativo (netrw), pois vamos usar o nvim-tree
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

-- Define a tecla "Leader" (nosso prefixo de atalhos) como Espaço
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- Opções do editor
local opt = vim.opt

opt.number = true -- mostra o número das linhas
opt.relativenumber = true -- números relativos facilitam saltos (ex: 5j)
opt.mouse = "a" -- permite usar o mouse para rolar/clicar
opt.clipboard = "unnamedplus" -- copiar/colar integrado ao sistema
opt.cursorline = true -- highlight da linha atual

opt.tabstop = 2 -- largura visual do Tab
opt.shiftwidth = 2 -- tamanho da indentação
opt.expandtab = true -- transforma Tab em espaços
opt.smartindent = true

opt.ignorecase = true -- busca sem diferenciar maiúsculas...
opt.smartcase = true -- ...a menos que você digite uma maiúscula

opt.termguicolors = true -- cores 24-bit (obrigatório para temas modernos)
opt.signcolumn = "yes" -- reserva a coluna da esquerda para ícones/erros
opt.scrolloff = 8 -- mantém margem ao rolar a tela
opt.splitright = true -- novos splits verticais abrem à direita
opt.splitbelow = true -- novos splits horizontais abrem abaixo
opt.undofile = true -- mantém histórico de Ctrl-Z (u) entre sessões

opt.winborder = "rounded" -- all windows border rounded

vim.diagnostic.config({
	severity_sort = true,
	float = {
		border = "rounded",
		source = true,
		header = "",
		prefix = "● ",
	},
	signs = {
		text = {
			[vim.diagnostic.severity.ERROR] = "✘",
			[vim.diagnostic.severity.WARN] = "▲",
			[vim.diagnostic.severity.INFO] = "●",
			[vim.diagnostic.severity.HINT] = "»",
		},
	},
})

local map = vim.keymap.set

-- clear search text and closes floatin windows
map("n", "<Esc>", function()
	vim.cmd("nohlsearch")
	for _, win in ipairs(vim.api.nvim_list_wins()) do
		if vim.api.nvim_win_get_config(win).relative ~= "" then
			pcall(vim.api.nvim_win_close, win, true)
		end
	end
end, { desc = "Limpa destaque da busca" })

map("n", "<leader>w", "<cmd>w<CR>", { desc = "Salvar arquivo" })
map("n", "<leader>q", "<cmd>q<CR>", { desc = "Fechar janela" })

-- Mover entre janelas (ex: da árvore de arquivos para o código) com Ctrl + h/j/k/l
map("n", "<C-h>", "<C-w>h")
map("n", "<C-j>", "<C-w>j")
map("n", "<C-k>", "<C-w>k")
map("n", "<C-l>", "<C-w>l")

map("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Sair do terminal" })

-- FZF Commands
map("n", "<Space><Space>", "<cmd>FzfLua buffers<CR>", { desc = "Lista os buffers abertos com o fzf" })
map("n", "<Space>ff", "<cmd>FzfLua files<CR>", { desc = "Find Files do fzf" })
map("n", "<Space>fc", "<cmd>FzfLua live_grep<CR>", { desc = "Find in Files do fzf" })

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
	vim.fn.system({
		"git",
		"clone",
		"--filter=blob:none",
		"https://github.com/folke/lazy.nvim.git",
		"--branch=stable",
		lazypath,
	})
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
	-- Theme
	{
		"folke/tokyonight.nvim",
		priority = 1000,
		config = function()
			vim.cmd.colorscheme("tokyonight-night")
		end,
	},

	-- File Tree
	{
		"nvim-tree/nvim-tree.lua",
		lazy = false,
		dependencies = { "nvim-tree/nvim-web-devicons" },
		keys = {
			{ "<leader>e", "<cmd>NvimTreeToggle<CR>", desc = "Abrir/fechar árvore de arquivos" },
		},
		opts = {
			view = { width = 32 },
			renderer = { group_empty = true },
			filters = { dotfiles = false }, -- mostra arquivos ocultos (.env, .gitignore, etc.)
		},
	},

	-- Syntax highlight
	{
		"nvim-treesitter/nvim-treesitter",
		branch = "main",
		lazy = false,
		build = ":TSUpdate",
		config = function()
			-- No Windows não há compilador C: fica só com os parsers que já vêm com o nvim
			if vim.fn.has("win32") == 0 then
				require("nvim-treesitter").install({
					"elixir",
					"heex",
					"clojure",
					"javascript",
					"html",
					"css",
				})
			end

			-- Ativa o highlight nativo do Tree-sitter sempre que houver parser para o arquivo
			vim.api.nvim_create_autocmd("FileType", {
				callback = function(args)
					pcall(vim.treesitter.start, args.buf)
				end,
			})
		end,
	},

	-- LSP
	{
		"mason-org/mason-lspconfig.nvim",
		dependencies = {
			{ "mason-org/mason.nvim", opts = {} },
			"neovim/nvim-lspconfig",
		},
		opts = function()
			-- Só pede os servidores das linguagens que esta máquina tem (as linguagens são escolhidas
			-- no `chezmoi init`; num servidor só há o node). Os outros dá para instalar via :Mason.
			local function tem(cmd)
				return vim.fn.executable(cmd) == 1
			end
			local servidores = { "lua_ls" }
			if tem("elixir") then
				table.insert(servidores, "elixirls")
			end
			if tem("clojure") or tem("lein") then
				table.insert(servidores, "clojure_lsp")
			end
			if tem("npm") then
				vim.list_extend(servidores, { "ts_ls", "html" })
			end
			return { ensure_installed = servidores }
		end,
	},

	-- Autocomplete
	{
		"saghen/blink.cmp",
		version = "1.*",
		opts = {
			keymap = { preset = "enter" }, -- Enter aceita, setas / Ctrl+n / Ctrl+p navegam
			completion = {
				documentation = { auto_show = true }, -- mostra docs do item selecionado
			},
			sources = {
				default = { "lsp", "path", "snippets", "buffer" },
			},
		},
	},
	{
		"ibhagwan/fzf-lua",
		-- optional for icon support
		dependencies = { "nvim-tree/nvim-web-devicons" },
		-- or if using mini.icons/mini.nvim
		-- dependencies = { "nvim-mini/mini.icons" },
		---@module "fzf-lua"
		---@type fzf-lua.Config|{}
		---@diagnostic disable: missing-fields
		opts = {},
		---@diagnostic enable: missing-fields
	},

	-- Code formater
	{
		"stevearc/conform.nvim",
		opts = {},
		config = function()
			require("conform").setup({
				formatters_by_ft = {
					lua = { "stylua" },
					-- Conform will run multiple formatters sequentially
					python = { "isort", "black" },
					-- You can customize some of the format options for the filetype (:help conform.format)
					rust = { "rustfmt", lsp_format = "fallback" },
					-- Conform will run the first available formatter
					javascript = { "prettierd", "prettier", stop_after_first = true },
				},
				format_on_save = {
					timeout_ms = 500,
					lsp_format = "fallback",
				},
			})
		end,
	},

	-- Pintar a linha com git
	{
		"lewis6991/gitsigns.nvim",
		opts = {},
	},

	-- Mini plugins
	{
		"nvim-mini/mini.nvim",
		version = "*",
		config = function()
			require("mini.pairs").setup({}) -- Auto close de parenteses e afins
			require("mini.statusline").setup({}) -- Status line mais bonita
		end,
	},

	-- Helper de key bind
	{
		"folke/which-key.nvim",
		event = "VeryLazy",
		opts = {},
	},

	{
		"nvim-neotest/neotest",
		event = "VeryLazy",
		dependencies = {
			"nvim-neotest/nvim-nio",
			"nvim-lua/plenary.nvim",
			"nvim-treesitter/nvim-treesitter",
			"jfpedroza/neotest-elixir",
		},
		config = function()
			require("neotest").setup({
				adapters = {
					require("neotest-elixir")({
						filter_dir = function(name)
							return not vim.tbl_contains({
								"deps",
								"_build",
								".git",
								".elixir_ls",
								"node_modules",
								"priv",
								"assets",
							}, name)
						end,
					}),
				},
				output = {
					enabled = true,
					open_on_run = false,
				},
				floating = {
					border = "rounded",
				},
				output_panel = {
					enabled = true,
					open = "botright split | resize 15",
				},
				run = {
					augment = function(tree, args)
						require("neotest").output_panel.clear()

						local pos = tree:data()
						local mix = vim.fs.find("mix.exs", { path = pos.path, upward = true })[1]
						if mix then
							args.cwd = vim.fs.dirname(mix)
						end
						return args
					end,
				},
			})
		end,
		keys = {
			{
				"<leader>tn",
				function()
					require("neotest").run.run()
				end,
				desc = "Rodar teste mais próximo",
			},
			{
				"<leader>tf",
				function()
					require("neotest").run.run(vim.fn.expand("%"))
				end,
				desc = "Rodar arquivo de teste",
			},
			{
				"<leader>ts",
				function()
					require("neotest").summary.toggle()
				end,
				desc = "Abrir/fechar árvore de testes",
			},
			{
				"<leader>to",
				function()
					require("neotest").output.open({ enter = true, auto_close = true })
				end,
				desc = "Ver saída do teste",
			},
			{
				"<leader>tp",
				function()
					require("neotest").output_panel.toggle()
				end,
				desc = "Abrir/fechar painel de saída",
			},
		},
	},
})
