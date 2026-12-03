-- 파일 탐색기 (mini.nvim에 들어 있는 mini.files)
require('mini.files').setup {
	-- windows = { max_number = 3, preview = true, width_preview = 60 },
	windows = { max_number = 3, preview = true },
}

local function preview_width()
	local w = MiniFiles.config.windows
	local used = (w.width_nofocus + 2) + (w.width_focus +2) + 2 -- 칸마다 테두리 2
	return math.max(30, vim.o.columns - used)
end

-- <leader>e: 지금 보는 파일이 있는 폴더에서 열기
vim.keymap.set('n', '<leader>e', function()
	local path = vim.api.nvim_buf_get_name(0)
	-- require('mini.files').open(path ~= '' and path or nil)
	MiniFiles.open(path ~= '' and path or nil, false, { windows = { width_preview = preview_width() } })
end, { desc = '파일 탐색기' })
