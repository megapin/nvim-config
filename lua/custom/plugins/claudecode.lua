-- 클로드 코드 IDE 연동 (클로드에서 /ide로 연결)
vim.pack.add { 'https://github.com/coder/claudecode.nvim' }
require('claudecode').setup()

local map = vim.keymap.set
map('n', '<leader>ab', '<cmd>ClaudeCodeAdd %<cr>', { desc = 'Claude: 현재 버퍼 추가' })
map('n', '<leader>as', '<cmd>ClaudeCodeSend<cr>', { desc = 'Claude: 선택 영역 전송' })
map('n', '<leader>aa', '<cmd>ClaudeCodeDiffAccept<cr>', { desc = 'Claude: diff 수락' })
map('n', '<leader>ad', '<cmd>ClaudeCodeDiffDeny<cr>', { desc = 'Claude: diff 거절' })

require('which-key').add { { '<leader>a', group = '[A]I Claude', mode = { 'n', 'v' } } }


