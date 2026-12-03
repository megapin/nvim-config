-- 클로드 코드 등 밖에서 바뀐 파일을 버퍼에 자동 반영
vim.o.autoread = true
vim.api.nvim_create_autocmd({ 'FocusGained', 'BufEnter', 'CursorHold', 'TermLeave' }, {
  command = 'silent! checktime',
})

