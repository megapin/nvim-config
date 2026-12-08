-- CSV를 표처럼 보기: 칸 맞춤, 칸 사이 |, 첫 줄(제목) 고정, 앞 두 칸 고정
vim.pack.add { 'https://github.com/hat0uma/csvview.nvim' }
require('csvview').setup {
	view = {
		display_mode = 'border',
		header_lnum = 1,
		-- 옆으로 밀어도 브랜드/모델코드 두 칸은 왼쪽에 남는다
		sticky_columns = { enabled = true, count = 2 },
	},
	keymaps = {
		-- cif: 칸 내용 고치기, daf: 칸 지우기
		textobject_field_inner = { 'if', mode = { 'o', 'x' } },
		textobject_field_outer = { 'af', mode = { 'o', 'x' } },
		-- 엑셀처럼: Tab/Shift+Tab 옆 칸, Enter/Shift+Enter 아래/위 줄
		jump_next_field_end = { '<Tab>', mode = { 'n', 'v' } },
		jump_prev_field_end = { '<S-Tab>', mode = { 'n', 'v' } },
		jump_next_row = { '<Enter>', mode = { 'n', 'v' } },
		jump_prev_row = { '<S-Enter>', mode = { 'n', 'v' } },
	},
}

-- .csv를 열면 바로 표로 보이게(긴 줄은 접지 않음)
vim.api.nvim_create_autocmd('FileType', {
	pattern = 'csv',
	callback = function()
		vim.wo.wrap = false
		vim.cmd 'CsvViewEnable'
	end,
})

-- :CsvMove {칸} {자리}: CSV 칸(열)을 옮긴다. 칸은 번호(1부터)나 제목 줄의 이름
--   예) :CsvMove 9 3      9번째 칸을 3번째 자리로
--       :CsvMove 커넥트최저가 4
-- 따옴표 안의 쉼표는 칸을 나누지 않는다. 한 번에 바꿔서 u 한 번으로 되돌린다
local function split_raw(line)
  local fields, start, inq = {}, 1, false
  for i = 1, #line do
    local c = line:sub(i, i)
    if c == '"' then
      inq = not inq
    elseif c == ',' and not inq then
      fields[#fields + 1] = line:sub(start, i - 1)
      start = i + 1
    end
  end
  fields[#fields + 1] = line:sub(start)
  return fields
end

vim.api.nvim_create_user_command('CsvMove', function(o)
  local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  local head = split_raw(lines[1] or '')
  local function col(a)
    local n = tonumber(a)
    if n then return n end
    for i, h in ipairs(head) do
      if (h:gsub('^"(.*)"$', '%1')) == a then return i end
    end
  end
  local from, to = col(o.fargs[1]), tonumber(o.fargs[2])
  if not from or not to or from < 1 or from > #head or to < 1 or to > #head then
    return vim.notify('CsvMove: 칸 번호(1~' .. #head .. ')나 제목 이름을 확인하세요', vim.log.levels.WARN)
  end
  for i, l in ipairs(lines) do
    if l ~= '' then
      local f = split_raw(l)
      if #f >= from then
        local v = table.remove(f, from)
        table.insert(f, math.min(to, #f + 1), v)
        lines[i] = table.concat(f, ',')
      end
    end
  end
  vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
end, { nargs = '+', desc = 'CSV 칸 옮기기' })
