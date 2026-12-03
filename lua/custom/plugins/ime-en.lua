-- 한글 입력을 영문으로 (scripts/ime-en, 만들기는 build.ps1)
local ime_en = vim.fn.stdpath 'config' .. '/scripts/ime-en/ime-en.exe'
if vim.fn.has 'win32' == 1 and vim.uv.fs_stat(ime_en) then
  local function to_en() pcall(vim.system, { ime_en }) end

  -- 입력 모드/명령줄에서 나올 때
  vim.api.nvim_create_autocmd({ 'InsertLeave', 'CmdlineLeave' }, { callback = to_en })

  -- : 명령줄에 들어갈 때 (/ 검색은 한글로 찾을 수 있게 뺌)
  vim.api.nvim_create_autocmd('CmdlineEnter', { pattern = ':', callback = to_en })

  -- 다른 창에서 한글 쓰다 돌아왔을 때 (입력 모드면 그대로 둠)
  vim.api.nvim_create_autocmd('FocusGained', {
    callback = function ()
      if not vim.fn.mode():find '^[iR]' then to_en() end
    end,
  })
end
