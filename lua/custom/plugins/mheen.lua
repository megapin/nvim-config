-- mheen 노트(Space n)와 네이버 블로그 초안(Space j). 각각 Space n ? / Space j ? 로 단축키 표
require('mheen_notes').setup()
require('mheen_blog').setup()

require('which-key').add {
  { '<leader>n', group = 'mheen 노트' },
  { '<leader>j', group = '네이버 블로그' },
}
