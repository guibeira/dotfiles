local function leptos_root(bufnr)
	return vim.fs.root(bufnr, "leptosfmt.toml")
end

require("conform").setup({
	format_on_save = function(bufnr)
		if vim.bo[bufnr].filetype == "rust" then
			return { timeout_ms = 2000, lsp_format = "fallback" }
		end
	end,
	formatters = {
		leptosfmt = {
			cwd = function(_, ctx)
				return leptos_root(ctx.buf)
			end,
			require_cwd = true,
		},
	},
	formatters_by_ft = {
		lua = { "stylua" },
		-- Conform will run multiple formatters sequentially
		python = { "isort", "black" },
		-- You can customize some of the format options for the filetype (:help conform.format)
		rust = function(bufnr)
			if leptos_root(bufnr) then
				return { "leptosfmt", "rustfmt", lsp_format = "fallback" }
			end
			return { "rustfmt", lsp_format = "fallback" }
		end,
		-- Conform will run the first available formatter
		javascript = { "prettierd", "prettier", stop_after_first = true },
		html = { "htmlbeautifier", "prettier", stop_after_first = true },
	},
})
