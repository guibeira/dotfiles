local ok, ts = pcall(require, "nvim-treesitter")
if not ok or type(ts.install) ~= "function" then
	vim.schedule(function()
		vim.notify(
			"nvim-treesitter rewrite not installed yet. Run :Lazy update nvim-treesitter",
			vim.log.levels.WARN
		)
	end)
	return
end

-- Blood is not in the nvim-treesitter registry, so register it here
vim.filetype.add({ extension = { blood = "blood" } })
vim.api.nvim_create_autocmd("User", {
	pattern = "TSUpdate",
	callback = function()
		require("nvim-treesitter.parsers").blood = {
			install_info = {
				url = "https://github.com/anomalyco/tree-sitter-blood",
				queries = "queries",
			},
		}
	end,
})

local parsers = {
	"bash",
	"blood",
	"c",
	"css",
	"javascript",
	"json",
	"lua",
	"markdown",
	"markdown_inline",
	"python",
	"rust",
	"toml",
	"tsx",
	"typescript",
	"vim",
	"vue",
	"yaml",
}

ts.install(parsers)

vim.api.nvim_create_autocmd("FileType", {
	pattern = {
		"bash",
		"blood",
		"sh",
		"c",
		"css",
		"javascript",
		"javascriptreact",
		"json",
		"lua",
		"markdown",
		"python",
		"rust",
		"toml",
		"typescript",
		"typescriptreact",
		"vim",
		"vue",
		"yaml",
	},
	callback = function()
		pcall(vim.treesitter.start)
	end,
})
