local textobjects = {
	select = {
		enable = true,
		lookahead = true,
		keymaps = {
			["af"] = "@function.outer",
			["if"] = "@function.inner",
			["ac"] = "@class.outer",
			["ic"] = "@class.inner",
			["al"] = "@loop.outer",
			["il"] = "@loop.inner",
			["aa"] = "@parameter.outer",
			["ia"] = "@parameter.inner",
		},
	},
	move = {
		enable = true,
		set_jumps = true,
		goto_next_start = {
			["]m"] = "@function.outer",
			["]]"] = "@class.outer",
			["]o"] = "@loop.outer",
			["]s"] = { query = "@local.scope", query_group = "locals" },
			["]z"] = { query = "@fold", query_group = "folds" },
		},
		goto_next_end = {
			["]M"] = "@function.outer",
			["]["] = "@class.outer",
		},
		goto_previous_start = {
			["[m"] = "@function.outer",
			["[["] = "@class.outer",
		},
		goto_previous_end = {
			["[M"] = "@function.outer",
			["[]"] = "@class.outer",
		},
	},
	swap = {
		enable = true,
		swap_next = {
			["<leader>a"] = "@parameter.inner",
		},
		swap_previous = {
			["<leader>A"] = "@parameter.inner",
		},
	},
}

return {
	{
		"nvim-treesitter/nvim-treesitter-textobjects",
		branch = "main",
		event = "VeryLazy",
		enabled = true,
		dependencies = { "nvim-treesitter/nvim-treesitter" },
		init = function()
			-- Disable built-in ftplugin mappings to avoid conflicts
			vim.g.no_plugin_maps = true
		end,
		opts = textobjects,
		config = function(_, opts)
			-- Use the correct main branch API
			require("nvim-treesitter-textobjects").setup(opts)
		end,
	},
}

