-- mheen 네이버 블로그(jhy549) 초안을 Neovim에서 열고, 제목·본문을 클립보드에 복사한다(2026-11-28).
-- 태그: 본문 복사(b·p) 끝에 [태그] 줄을 "#a #b" 한 줄로 붙인다. 본문의 #단어는 발행할 때 네이버 태그로 들어간다(2026-12-01 사용자 확인).
-- 태그 칸에 따로 치지 않는다(태그 칸은 붙여 넣은 "a, b, c"를 태그 하나로 만든다).
-- 네이버 글쓰기 API는 2020년에 닫혀서 발행은 브라우저에서 손으로 한다(붙여 넣기·사진·카테고리·예약).
--
--   Space j o   초안 열기(naver-jhy549-blog/*.txt에서 고르기)
--   Space j i   방금 캡처(~/screenshots)를 img/<글번호>/<글번호>a.png…로 복사하고 커서 자리에 [사진: 파일] 넣기
--   Space j w   네이버 글쓰기 화면 + 이 글 사진만 순서대로 담은 폴더 열기(카테고리·파일 없는 사진 자리는 알림으로)
--   Space j t   제목 복사(앞의 [12/2 예정] 같은 꼬리표는 뺀다)
--   Space j b   본문 서식째 복사(소제목 굵게·목록·문단 간격, 구분선 아래 전부 + 끝에 #태그)
--   Space j p   본문 글자만 복사(+ 끝에 #태그)
--   Space j d   네이버에 올린 뒤 예약완료·발행완료 표시(제목 꼬리표, 표시 빼기도 됨). 열기 목록에 ✓로 보인다
--   Space j ?   단축키 표
--
-- 초안 모양: [카테고리] … / [제목] … / [태그] … / [사진] … 줄, 그 아래 "---- 아래부터 본문 ----" 구분선, 그 아래 본문.
-- 폴더는 MHEEN_BLOG_DIR로 바꿀 수 있다.
local M = {}

local BLOG_ID = "jhy549"
local WRITE_URL = "https://blog.naver.com/" .. BLOG_ID .. "/postwrite"

local function dir()
  return (os.getenv "MHEEN_BLOG_DIR" or (vim.env.USERPROFILE or "~") .. "/projects/naver-jhy549-blog"):gsub("\\", "/"):gsub("/+$", "")
end

local function say(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = "mheen 블로그" })
end

--- 지금 버퍼를 초안으로 읽는다. 초안이 아니면 nil
local function parse(buf)
  local lines = vim.api.nvim_buf_get_lines(buf or 0, 0, -1, false)
  local d = { tags = "", title = "", category = "", photos = "", body = {} }
  local sep
  for i, l in ipairs(lines) do
    if l:find("아래부터 본문", 1, true) and l:find "^%-%-%-" then
      sep = i
      break
    end
    local k, v = l:match "^%[([^%]]+)%]%s*(.*)$"
    if k == "제목" then d.title = v
    elseif k == "태그" then d.tags = v
    elseif k == "카테고리" then d.category = v
    elseif k == "사진" then d.photos = v end
  end
  if not sep then return nil end
  local body = vim.list_slice(lines, sep + 1)
  while body[1] and vim.trim(body[1]) == "" do table.remove(body, 1) end
  while body[#body] and vim.trim(body[#body]) == "" do table.remove(body) end
  d.body = body
  -- 제목 앞 "[12/2 예정] ", "[사이트 배포 후 게시] " 같은 메모 꼬리표
  d.title = vim.trim((d.title:gsub("^%[[^%]]*%]%s*", "")))
  return d
end

local function need()
  local d = parse(0)
  if not d then say("초안 파일(구분선 \"아래부터 본문\"이 있는 파일)에서 누르십시오.", vim.log.levels.WARN) end
  return d
end

--- [태그] 줄 "a, b, c" → "#a #b #c"(태그 안의 빈칸은 뺀다). 없으면 nil
local function hashtags(d)
  local t = {}
  for _, w in ipairs(vim.split(d.tags, ",", { trimempty = true })) do
    w = w:gsub("%s+", ""):gsub("^#", "")
    if w ~= "" then t[#t + 1] = "#" .. w end
  end
  return #t > 0 and table.concat(t, " ") or nil
end

local function copy(text, what)
  vim.fn.setreg("+", text)
  say(what .. " 복사함")
end

function M.copy_title()
  local d = need()
  if not d then return end
  if d.title == "" then return say("[제목] 줄이 없습니다.", vim.log.levels.WARN) end
  copy(d.title, "제목: " .. d.title)
end

function M.copy_body()
  local d = need()
  if not d then return end
  local n = 0
  for _, l in ipairs(d.body) do
    if l:find "^%[사진" then n = n + 1 end
  end
  local tags = hashtags(d)
  copy(table.concat(d.body, "\n") .. (tags and ("\n\n" .. tags) or ""), ("본문 %d줄"):format(#d.body) .. (tags and " + #태그" or "") .. (n > 0 and (" · [사진] 자리 %d곳은 붙인 뒤 사진으로 바꾸십시오"):format(n) or ""))
end

-- ── 본문 서식째 복사(Space j b). 2026-11-28 네이버 스마트에디터에서 시험 통과(한글·굵은 소제목·목록·문단 간격) ──
-- 소제목 = 앞뒤가 빈 줄인 짧은 한 줄(마침표·물음표·콜론으로 안 끝나고, "- "·주소·[사진]이 아님).
-- 클립보드 HTML은 scripts/set-clip-html.ps1로 넣는다(win32yank는 글자만, Set-Clipboard -AsHtml은 한글이 깨짐).
-- 1차 시험 결과: 소제목(h3)은 굵은 문단, 목록은 글머리 기호로 들어갔다. 문단 사이 빈 줄은 빈 문단으로 넣는다.
local function esc(s) return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")) end

local function to_html(body)
  local out, list = {}, false
  local function close() if list then out[#out + 1] = "</ul>"; list = false end end
  for i, l in ipairs(body) do
    local t = vim.trim(l)
    local blank_before = i == 1 or vim.trim(body[i - 1]) == ""
    local blank_after = i == #body or vim.trim(body[i + 1]) == ""
    if t == "" then
      close()
      if #out > 0 and out[#out] ~= "<p><br></p>" then out[#out + 1] = "<p><br></p>" end
    elseif t:find "^%- " then
      if not list then out[#out + 1] = "<ul>"; list = true end
      out[#out + 1] = "<li>" .. esc(t:sub(3)) .. "</li>"
    else
      close()
      local heading = blank_before and blank_after and vim.fn.strchars(t) <= 30
        and not t:find "[%.%?!:。]$" and not t:find "^https?://" and not t:find "^%[" and not t:find "^문의"
      if heading then
        out[#out + 1] = "<h3>" .. esc(t) .. "</h3>"
      elseif t:find "^https?://%S+$" then
        out[#out + 1] = ('<p><a href="%s">%s</a></p>'):format(esc(t), esc(t))
      else
        out[#out + 1] = "<p>" .. esc(t) .. "</p>"
      end
    end
  end
  close()
  return table.concat(out, "\n")
end

function M.copy_body_html()
  local d = need()
  if not d then return end
  local html = to_html(d.body)
  local tags = hashtags(d)
  if tags then html = html .. "\n<p><br></p>\n<p>" .. esc(tags) .. "</p>" end
  local plain = vim.list_extend(vim.list_slice(d.body), tags and { "", tags } or {})
  local f, tf = vim.fn.tempname() .. ".html", vim.fn.tempname() .. ".txt"
  vim.fn.writefile(vim.split(html, "\n"), f) -- UTF-8
  vim.fn.writefile(plain, tf)
  local heads = select(2, html:gsub("<h3>", ""))
  local ps1 = vim.fn.stdpath "config" .. "/scripts/set-clip-html.ps1"
  vim.system({ "powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass", "-STA", "-File", ps1, f, tf }, {}, function(r)
    vim.schedule(function()
      if r.code ~= 0 then return say("서식 복사 실패: " .. vim.trim(r.stderr or ""), vim.log.levels.ERROR) end
      say(("본문 서식째 복사함(소제목 %d개%s)"):format(heads, tags and ", 끝에 #태그" or ", [태그] 줄 없음"))
    end)
  end)
end

-- ── 사진(2026-12-03) ──
-- 사진은 글마다 img/<글번호>/에 둔다(예: 03-도메인-사는-법.txt → img/03/).
-- Space j i: 가장 최근 캡처(~/screenshots)를 img/<글번호>/<글번호><a,b,c…>.png로 복사하고 커서 자리에 [사진: 파일] 줄을 넣는다. 원본은 둔다.
-- Space j w: 본문 [사진…] 줄에 적힌 파일을 나온 순서대로 임시 폴더에 "1_, 2_…"를 붙여 복사해 연다(위에서부터 끌어 놓기).
--   [사진: 03a.png]는 img/<이 글 번호>/, [사진: 02/02a-블로그글.jpg]처럼 "/"가 있으면 img/ 아래 그 경로(다른 글 사진 재사용).
--   한 줄에 여러 장(| , + 로 나눔)도 된다. 파일이 없는 자리는 알림에 따로 보인다. 찾은 파일이 없으면 img/<글번호>/(없으면 img/)를 연다.
-- 캡처 폴더는 MHEEN_SHOT_DIR로 바꿀 수 있다.
local IMG_EXT = { png = true, jpg = true, jpeg = true, gif = true, webp = true }

local function shot_dir()
  return (os.getenv "MHEEN_SHOT_DIR" or (vim.env.USERPROFILE or "~") .. "/screenshots"):gsub("\\", "/"):gsub("/+$", "")
end

local function post_num() return vim.fn.expand("%:t"):match "^(%d+)" end

local last_shot -- 마지막으로 넣은 캡처(같은 것을 두 번 넣지 않게 묻는다)

function M.insert_shot()
  if not need() then return end
  local num = post_num()
  if not num then return say("초안 파일 이름이 번호로 시작해야 합니다(예: 14-제목.txt).", vim.log.levels.WARN) end
  local shots = vim.fn.globpath(shot_dir(), "*.png", false, true)
  if #shots == 0 then return say(shot_dir() .. "에 캡처가 없습니다.", vim.log.levels.WARN) end
  local function mtime(f) return (vim.uv.fs_stat(f) or { mtime = { sec = 0 } }).mtime.sec end
  table.sort(shots, function(a, b) return mtime(a) > mtime(b) end)
  local src = shots[1]
  local ago = os.time() - mtime(src)
  local name = vim.fn.fnamemodify(src, ":t")
  if src == last_shot and vim.fn.confirm(name .. "\n방금 넣은 캡처입니다. 또 넣을까요?", "&넣기\n&그만", 2) ~= 1 then return end
  if ago > 30 * 60 and vim.fn.confirm(("%s\n%d분 전 캡처입니다. 넣을까요?"):format(name, math.floor(ago / 60)), "&넣기\n&그만", 2) ~= 1 then return end

  local folder = dir() .. "/img/" .. num
  vim.fn.mkdir(folder, "p")
  local used = {}
  for _, f in ipairs(vim.fn.readdir(folder)) do
    local l = f:match("^" .. num .. "(%l)[%-%.]")
    if l then used[l] = true end
  end
  local letter
  for c = ("a"):byte(), ("z"):byte() do
    if not used[string.char(c)] then letter = string.char(c); break end
  end
  if not letter then return say(num .. "a~z가 다 찼습니다.", vim.log.levels.WARN) end
  local dst = num .. letter .. ".png"
  local ok, err = vim.uv.fs_copyfile(src, folder .. "/" .. dst, { excl = true })
  if not ok then return say("복사 실패: " .. tostring(err), vim.log.levels.ERROR) end
  last_shot = src

  -- 위아래 빈 줄을 둔다(소제목은 앞뒤가 빈 줄이어야 b에서 굵게 나온다)
  local marker = "[사진: " .. dst .. "]"
  local row = vim.api.nvim_win_get_cursor(0)[1]
  local blank = vim.trim(vim.api.nvim_get_current_line()) == ""
  vim.api.nvim_buf_set_lines(0, blank and row - 1 or row, row, false, { "", marker, "" })
  vim.api.nvim_win_set_cursor(0, { (blank and row or row + 1) + 1, 0 })
  say(("%s → img/%s/%s"):format(name, num, dst))
end

--- 본문 [사진…] 줄 차례로 { files = {경로…}, missing = {이름…}, text = 줄 }
local function photo_spots(d, num)
  local spots = {}
  local function exists(p) return vim.uv.fs_stat(p) ~= nil end
  for _, l in ipairs(d.body) do
    local inner = l:match "^%s*%[사진:?%s*([^%]]*)%]"
    if inner then
      local s = { files = {}, missing = {}, text = vim.trim(l) }
      for tok in inner:gmatch "[^%s|,+]+" do
        local ext = tok:match "%.(%w+)$"
        if ext and IMG_EXT[ext:lower()] then
          local cands = {}
          if num and not tok:find("/", 1, true) then cands[1] = dir() .. "/img/" .. num .. "/" .. tok end
          cands[#cands + 1] = dir() .. "/img/" .. tok
          local hit
          for _, c in ipairs(cands) do
            if exists(c) then hit = c; break end
          end
          table.insert(hit and s.files or s.missing, hit or tok)
        end
      end
      spots[#spots + 1] = s
    end
  end
  return spots
end

function M.write()
  vim.ui.open(WRITE_URL)
  local d = parse(0)
  local num = post_num()
  local own = num and dir() .. "/img/" .. num
  local fallback = (own and vim.fn.isdirectory(own) == 1) and own or dir() .. "/img"
  if not d then return vim.ui.open(fallback) end
  local info = { "카테고리: " .. (d.category ~= "" and d.category or "(없음)") }
  local spots, n = photo_spots(d, num), 0
  local out = vim.fn.tempname() .. "-사진"
  vim.fn.mkdir(out, "p")
  for i, s in ipairs(spots) do
    if #s.missing > 0 then
      info[#info + 1] = ("사진 %d: 파일 없음 %s"):format(i, table.concat(s.missing, ", "))
    elseif #s.files == 0 then
      info[#info + 1] = ("사진 %d: 파일 없음 %s"):format(i, s.text)
    end
    for _, f in ipairs(s.files) do
      n = n + 1
      vim.uv.fs_copyfile(f, ("%s/%d_%s"):format(out, n, vim.fn.fnamemodify(f, ":t")))
    end
  end
  if n > 0 then
    vim.ui.open(out)
    table.insert(info, 2, ("사진 %d장, 넣을 순서대로 폴더에"):format(n))
  else
    vim.ui.open(fallback)
    if d.photos ~= "" then info[#info + 1] = "사진: " .. d.photos end
  end
  say(table.concat(info, "\n"))
end

-- ── 발행 표시(Space j d, 2026-11-29) ──
-- 네이버에 예약을 걸었거나 바로 발행한 뒤 누른다. 고른 대로 [제목] 앞 꼬리표를 [예약완료 12/2]·[발행완료 11/29]로 바꾸고 저장한다.
-- 날짜는 둘 다 물어본다(있던 날짜, 발행완료는 없으면 오늘을 채워 둠). 날짜를 고칠 때도 같은 것을 다시 고르면 된다.
-- "표시 빼기"는 예약완료면 [12/2 예정]으로, 발행완료면 꼬리표 없이 되돌린다.
-- 제목 복사(t)는 앞 꼬리표를 빼므로 표시가 있어도 그대로 쓸 수 있다. 열기(o) 목록에 ✓로 보인다.
local MARKS = { "예약완료", "발행완료" }

local function marked(tag)
  if not tag then return nil end
  for _, m in ipairs(MARKS) do
    if vim.startswith(tag, m) then return m end
  end
end

local function today() return ("%d/%d"):format(tonumber(os.date "%m"), tonumber(os.date "%d")) end

--- "[제목] [꼬리표] 제목" → 꼬리표(없으면 nil), 제목
local function split_title(line)
  local rest = line:gsub("^%[제목%]%s*", "")
  local tag, title = rest:match "^%[([^%]]*)%]%s*(.*)$"
  return tag, title or rest
end

function M.mark_done()
  if not need() then return end
  local row, line
  for i, l in ipairs(vim.api.nvim_buf_get_lines(0, 0, -1, false)) do
    if l:find "^%[제목%]" then row, line = i, l; break end
  end
  if not row then return say("[제목] 줄이 없습니다.", vim.log.levels.WARN) end
  local tag, title = split_title(line)
  local buf = vim.api.nvim_get_current_buf()
  local function set(newtag, msg)
    local l = "[제목] " .. (newtag and ("[" .. newtag .. "] ") or "") .. title
    vim.api.nvim_buf_set_lines(buf, row - 1, row, false, { l })
    vim.api.nvim_buf_call(buf, function() vim.cmd "silent write" end)
    say(msg)
  end
  local now = marked(tag)
  local choices = vim.list_extend({}, MARKS)
  if now then choices[#choices + 1] = "표시 빼기" end
  vim.ui.select(choices, { prompt = "네이버에서" .. (now and (" (지금 " .. tag .. ")") or "") }, function(c)
    if not c then return end
    if c == "표시 빼기" then
      local date = now == "예약완료" and tag:match "%d+/%d+"
      return set(date and (date .. " 예정") or nil, "표시를 뺐습니다")
    end
    -- 날짜는 늘 묻는다: 꼬리표에 있던 날짜(발행완료면 없을 때 오늘)를 채워 두고, 고치거나 지나간 날로 바꿀 수 있게.
    local was = tag and tag:match "%d+/%d+"
    local default = was or (c == "발행완료" and today() or "")
    vim.schedule(function() -- 고르기 창이 닫힌 뒤 묻는다
      local what = c == "발행완료" and "발행한" or "예약한"
      vim.ui.input({ prompt = what .. " 날짜(예: 12/2, 비워도 됨): ", default = default }, function(date)
        if date == nil then return end -- Esc
        date = vim.trim(date)
        local t = c .. (date ~= "" and (" " .. date) or "")
        set(t, t .. "로 표시함")
      end)
    end)
  end)
end

function M.list()
  local files = vim.fn.globpath(dir(), "*.txt", false, true)
  if #files == 0 then return say(dir() .. "에 초안(.txt)이 없습니다.", vim.log.levels.WARN) end
  table.sort(files)
  local tags = {}
  for _, f in ipairs(files) do
    for _, l in ipairs(vim.fn.readfile(f, "", 12)) do
      if l:find "^%[제목%]" then tags[f] = (split_title(l)); break end
    end
  end
  vim.ui.select(files, {
    prompt = "블로그 초안",
    format_item = function(f)
      local name, tag = vim.fn.fnamemodify(f, ":t"), tags[f]
      if marked(tag) then return "✓ " .. name .. "  · " .. tag end
      return "  " .. name .. (tag and ("  · " .. tag) or "")
    end,
  }, function(f)
    if f then vim.cmd.edit(vim.fn.fnameescape(f)) end
  end)
end

local CHEAT = {
  "# mheen 블로그 초안",
  "",
  "| 키 | 하는 일 |",
  "|---|---|",
  "| `Space j o` | 초안 열기 |",
  "| `Space j i` | 방금 캡처를 img/<글번호>/에 넣고 커서 자리에 [사진: 파일] |",
  "| `Space j w` | 네이버 글쓰기 화면 + 이 글 사진만 순서대로 담은 폴더 열기 |",
  "| `Space j t` | 제목 복사 |",
  "| `Space j b` | 본문 복사(소제목 굵게·목록·문단 간격 서식째, 끝에 #태그) |",
  "| `Space j p` | 본문 글자만 복사(서식이 말썽일 때) |",
  "| `Space j d` | 예약완료·발행완료 표시 + 날짜(다시 누르면 날짜 고치기·표시 빼기) |",
  "",
  "순서: 열기 → w → t 붙이기 → b 붙이기 → [사진] 자리에 사진 끌어 놓기 → 카테고리·예약(또는 발행) → d",
  "q로 닫기",
}
function M.cheat()
  local _, win = vim.lsp.util.open_floating_preview(CHEAT, "markdown", { border = "single", focus_id = "mheen-blog-cheat" })
  vim.api.nvim_set_current_win(win)
  vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = vim.api.nvim_win_get_buf(win) })
end

function M.setup()
  local map = vim.keymap.set
  map("n", "<leader>jo", M.list, { desc = "블로그 초안 열기" })
  map("n", "<leader>jw", M.write, { desc = "블로그 네이버 글쓰기 열기" })
  map("n", "<leader>ji", M.insert_shot, { desc = "블로그 방금 캡처 넣기" })
  map("n", "<leader>jt", M.copy_title, { desc = "블로그 제목 복사" })
  map("n", "<leader>jp", M.copy_body, { desc = "블로그 본문 글자만 복사" })
  map("n", "<leader>jb", M.copy_body_html, { desc = "블로그 본문 서식째 복사" })
  map("n", "<leader>jd", M.mark_done, { desc = "블로그 예약완료·발행완료 표시" })
  map("n", "<leader>j?", M.cheat, { desc = "블로그 단축키" })
end

M._parse = parse -- 시험용
return M
