-- mini.nvim 추가 모듈. 별로인 건 그 줄만 주석 처리.

-- 괄호/따옴표 자동 닫기
require('mini.pairs').setup()

-- Alt+h/j/k/l: 줄(비주얼 모드면 선택 영역) 옮기기
require('mini.move').setup()

-- gS: 한 줄 <-> 여러 줄 (함수 인자, 객체, 배열)
-- require('mini.splitjoin').setup()

-- 커서 블록의 들여쓰기 세로선. iI / aI: 그 블록 선택, [i / ]i: 블록 처음/끝으로
require('mini.indentscope').setup {
  draw = {
    delay = 0,
    animation = require('mini.indentscope').gen_animation.none()
    -- animation = require('mini.indentscope').gen_animation.linear { duration = 5 }
  },
  mappings = {
    -- 기본값 ii/ai는 mini.ai의 ii(inside next)와 겹쳐서 바꿈
    object_scope = 'iI',
    object_scope_with_border = 'aI',
  },
}
