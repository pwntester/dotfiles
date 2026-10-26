return {
	{
		"nvim-treesitter/nvim-treesitter",
		branch = "main",
		build = ":TSUpdate",
		dependencies = { "OXY2DEV/markview.nvim" },
		event = { "BufReadPost", "BufWritePost", "BufNewFile", "VeryLazy" },
		lazy = vim.fn.argc(-1) == 0,
		cmd = { "TSUpdateSync", "TSUpdate", "TSInstall" },
		config = function()
			-- Initialize builtin treesitter
			local langs = {
				"ql",
				"python",
				"lua",
				"java",
				"javascript",
				"typescript",
				"html",
				"markdown",
				"markdown_inline",
				"kdl",
				"ruby",
				"vim",
				"vimdoc",
				"bash",
				"json",
			}

			local group = vim.api.nvim_create_augroup("TreesitterSetup", { clear = true })

			-- Enable treesitter features for specific filetypes
			vim.api.nvim_create_autocmd("FileType", {
				group = group,
				pattern = langs,
				callback = function(args)
					-- Enable highlighting
					if vim.treesitter.get_parser(args.buf, nil, { error = false }) then
						vim.treesitter.start(args.buf)
					end

					-- Enable indentation
					vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
				end,
			})

			-- Install parsers on startup
			local parsers_to_install = {
				"ql",
				"python",
				"lua",
				"java",
				"javascript",
				"typescript",
				"html",
				"markdown",
				"markdown_inline",
				"kdl",
				"ruby",
				"vim",
				"vimdoc",
				"bash",
				"json",
			}

			require("nvim-treesitter").install(parsers_to_install):await(function(err)
				if err then
					vim.notify("Treesitter install error: " .. err, vim.log.levels.WARN)
				end
			end)
		end,
	},
}

