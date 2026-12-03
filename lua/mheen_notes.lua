-- mheen 노트를 Neovim에서 쓰기(2026-11-27). 웹 관리자(mheen.net/admin)와 같은 곳(D1)을 읽고 쓴다. 파일·git 없음.
--
--   Space n o   노트 열기(목록에서 고르기)
--   Space n n   새 노트(초안)
--   :w          저장(초안은 그냥 저장, 발행된 글은 한 번 묻고 사이트에 바로 반영)
--   Space n d   발행
--   Space n p   미리 보기(브라우저, 초안도)
--   Space n x   지우기(묻고 나서, 되돌릴 수 없음)
--   Space n ?   단축키 표
--   :MheenReload  서버에서 다시 불러오기(여기서 고친 것 버림),  :w!  다른 곳에서 먼저 고쳤어도 덮어쓰기
--
-- 글 맨 위 --- 사이의 줄이 제목·설명·주소·분류다. 그 아래가 본문(마크다운). 사진은 웹 관리자에서 넣는다.
--
-- 로그인: Cloudflare Access 서비스 토큰을 환경 변수로(채팅·파일에 적지 않는다).
--   setx MHEEN_ACCESS_ID "<Client ID>"   setx MHEEN_ACCESS_SECRET "<Client Secret>"   → Neovim을 새로 연다
-- 로컬 서버(bun run preview)로 시험할 땐 MHEEN_NOTES_URL=http://127.0.0.1:8788
local M = {}

local SCHEME = "mheen-note://"

local function base()
  return ((os.getenv "MHEEN_NOTES_URL") or "https://mheen.net"):gsub("/+$", "")
end

local function say(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = "mheen 노트" })
end

--- API 부르기. cb(status, data) — status 0이면 연결 실패
local function api(method, path, body, cb)
  local args = { "curl", "-sS", "-X", method, "-w", "\n%{http_code}", "-H", "Origin: " .. base() }
  local id, secret = os.getenv "MHEEN_ACCESS_ID", os.getenv "MHEEN_ACCESS_SECRET"
  if id and id ~= "" and secret and secret ~= "" then
    vim.list_extend(args, { "-H", "CF-Access-Client-Id: " .. id, "-H", "CF-Access-Client-Secret: " .. secret })
  end
  local stdin
  if body ~= nil then
    stdin = vim.json.encode(body)
    -- 본문은 표준 입력으로(윈도우에서 인자로 넘기면 한글이 깨진다)
    vim.list_extend(args, { "-H", "Content-Type: application/json; charset=utf-8", "--data-binary", "@-" })
  end
  args[#args + 1] = base() .. "/api/admin/notes/" .. path
  vim.system(args, { stdin = stdin, text = true }, function(r)
    vim.schedule(function()
      local out = r.stdout or ""
      local text, code = out:match "^(.*)\n(%d+)$"
      code = tonumber(code) or 0
      if r.code ~= 0 or code == 0 then
        return cb(0, { message = "연결하지 못했습니다: " .. vim.trim(r.stderr or "") })
      end
      local ok, data = pcall(vim.json.decode, text, { luanil = { object = true, array = true } })
      -- 어디서 막혔는지 나눠 알려 준다(토큰 값은 보여 주지 않는다)
      local has_env = (os.getenv "MHEEN_ACCESS_ID" or "") ~= "" and (os.getenv "MHEEN_ACCESS_SECRET" or "") ~= ""
      if (code == 302 or code == 401 or code == 403) and not has_env and not base():find "127.0.0.1" then
        data = { message = "Neovim에 MHEEN_ACCESS_ID·MHEEN_ACCESS_SECRET이 안 보입니다. setx 뒤 터미널을 완전히 닫고 새로 연 다음 Neovim을 여십시오." }
      elseif code == 302 then
        data = { message = "Access가 토큰을 못 알아봤습니다(로그인 화면으로 보냄, 302). ID·Secret이 새 토큰 것인지 확인하십시오." }
      elseif code == 403 and text:find("Cloudflare Access", 1, true) then
        data = { message = "Access가 토큰은 알아봤지만 허락하지 않았습니다(403). mheen.net 앱에 Service Auth 정책(neovim 토큰)이 붙어 저장됐는지 확인하십시오." }
      elseif code == 403 or code == 401 then
        data = { message = ("Access는 통과했는데 사이트(Worker)가 막았습니다(%d: %s)."):format(code, vim.trim(text):sub(1, 80)) }
      elseif not ok then
        data = { message = vim.trim(text):sub(1, 200) }
      end
      cb(code, data)
    end)
  end)
end

-- ── 버퍼 ↔ 글 ────────────────────────────────────────────────
local function tags_text(t)
  local ok, list = pcall(vim.json.decode, t or "[]")
  return ok and type(list) == "table" and table.concat(list, ", ") or ""
end

local function to_lines(n)
  local one = function(s) return ((s or ""):gsub("%s*\n%s*", " ")) end
  local lines = {
    "---",
    "title: " .. one(n.title),
    "description: " .. one(n.description),
    "slug: " .. n.slug,
    "tags: " .. tags_text(n.tags),
    "updated: " .. (n.updated or ""),
    "---",
    "",
  }
  vim.list_extend(lines, vim.split(n.body or "", "\n", { plain = true }))
  return lines
end

local function from_lines(lines)
  local p = { title = "", description = "", slug = "", tags = {}, updated = vim.NIL }
  local start = 1
  if lines[1] == "---" then
    for i = 2, #lines do
      if lines[i] == "---" then
        start = i + 1
        break
      end
      local k, v = lines[i]:match "^(%w+):%s*(.-)%s*$"
      if k == "tags" then
        for t in v:gmatch "[^,]+" do
          if vim.trim(t) ~= "" then p.tags[#p.tags + 1] = vim.trim(t) end
        end
      elseif k == "updated" then
        p.updated = v ~= "" and v or vim.NIL
      elseif k and p[k] ~= nil then
        p[k] = v
      end
    end
  end
  while lines[start] and vim.trim(lines[start]) == "" do start = start + 1 end -- 머리 아래 빈 줄은 본문이 아니다
  p.body = table.concat(vim.list_slice(lines, start), "\n")
  return p
end

local function paint(buf)
  local n = vim.b[buf].mheen
  if not n then return end
  local state = n.status == "published" and "발행" or "초안"
  for _, win in ipairs(vim.fn.win_findbuf(buf)) do
    vim.wo[win].winbar = ("%%#Title# mheen 노트 #%d %%* %s · 저장 %s   %%#Comment#Space n ? 단축키%%*"):format(n.id, state, n.saved_at:sub(12, 19))
  end
end

local function fill(buf, n)
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, to_lines(n))
  vim.b[buf].mheen = { id = n.id, saved_at = n.saved_at, status = n.status, slug = n.slug }
  vim.bo[buf].modified = false
  paint(buf)
end

local function setup_buf(buf)
  vim.bo[buf].buftype = "acwrite"
  vim.bo[buf].swapfile = false
  vim.bo[buf].filetype = "markdown"
  -- 긴 문장은 화면 폭에서 낱말 단위로 접어 보이고(파일엔 줄바꿈 없음), j·k는 보이는 줄 단위로
  for _, win in ipairs(vim.fn.win_findbuf(buf)) do
    vim.wo[win].wrap = true
    vim.wo[win].linebreak = true
    vim.wo[win].breakindent = true
  end
  vim.keymap.set("n", "j", "gj", { buffer = buf })
  vim.keymap.set("n", "k", "gk", { buffer = buf })
end

function M.open(id)
  api("GET", id .. "/", nil, function(code, n)
    if code ~= 200 then return say(n.message or ("글을 못 불러왔습니다(" .. code .. ")."), vim.log.levels.ERROR) end
    local name = SCHEME .. n.id
    local buf = vim.fn.bufnr(name)
    if buf == -1 then
      buf = vim.api.nvim_create_buf(true, false)
      vim.api.nvim_buf_set_name(buf, name)
    end
    vim.api.nvim_set_current_buf(buf)
    setup_buf(buf)
    fill(buf, n)
  end)
end

local function save(buf, force, done)
  local n = vim.b[buf].mheen
  if not n then return end
  if n.status == "published" and not force then
    -- 단축 글자는 영문(y/N, 대문자 = 엔터 기본값): confirm은 키 하나만 읽는데 "저"는 ㅈ+ㅓ 두 번 쳐야 해서 안 먹는다(2026-11-30)
    if vim.fn.confirm("발행된 글입니다. 저장하면 사이트에 바로 나갑니다.", "&y 저장\n&N 취소", 2) ~= 1 then return end
  end
  local p = from_lines(vim.api.nvim_buf_get_lines(buf, 0, -1, false))
  if not force then p.base = n.saved_at end
  say "저장 중…"
  api("PUT", n.id .. "/", p, function(code, r)
    if code == 200 then
      vim.b[buf].mheen = { id = r.id, saved_at = r.saved_at, status = r.status, slug = r.slug }
      vim.bo[buf].modified = false
      paint(buf)
      say("저장됨 " .. r.saved_at:sub(12, 19))
      if done then done() end
    elseif code == 409 then
      say("다른 곳(웹 관리자 등)에서 이 글을 먼저 고쳤습니다.\n:MheenReload 새로 불러오기(여기서 고친 것 버림) · :w! 여기 것으로 덮기", vim.log.levels.WARN)
    else
      say(r.message or ("저장하지 못했습니다(" .. code .. ")."), vim.log.levels.ERROR)
    end
  end)
end

local function current()
  local buf = vim.api.nvim_get_current_buf()
  if not vim.b[buf].mheen then
    say("mheen 노트 버퍼가 아닙니다. Space n o로 여십시오.", vim.log.levels.WARN)
    return nil
  end
  return buf
end

-- ── 명령 ────────────────────────────────────────────────────
function M.list()
  api("GET", "", nil, function(code, list)
    if code ~= 200 then return say(list.message or ("목록을 못 불러왔습니다(" .. code .. ")."), vim.log.levels.ERROR) end
    if #list == 0 then return say "아직 글이 없습니다. Space n n으로 새로 만드십시오." end
    vim.ui.select(list, {
      prompt = "mheen 노트",
      format_item = function(n)
        local t = n.title ~= "" and n.title or "(제목 없음)"
        return (n.status == "draft" and "[초안] " or "") .. t .. "   " .. (n.date or n.saved_at:sub(1, 10))
      end,
    }, function(n)
      if n then M.open(n.id) end
    end)
  end)
end

function M.new()
  api("POST", "", nil, function(code, n)
    if code ~= 201 then return say(n.message or ("새 글을 못 만들었습니다(" .. code .. ")."), vim.log.levels.ERROR) end
    M.open(n.id)
    say "새 초안입니다. 제목·설명·주소(영문)를 채우고 :w로 저장하십시오."
  end)
end

function M.publish()
  local buf = current()
  if not buf then return end
  local n = vim.b[buf].mheen
  if n.status == "published" then return say ":w로 저장하면 사이트에 바로 반영됩니다(이미 발행된 글)." end
  local go = function()
    api("POST", n.id .. "/publish/", nil, function(code, r)
      if code ~= 200 then
        local msg = r.fields and ("발행하려면 " .. table.concat(r.fields, ", ") .. "이(가) 있어야 합니다.") or r.message
        return say(msg or ("발행하지 못했습니다(" .. code .. ")."), vim.log.levels.ERROR)
      end
      fill(buf, r)
      say("발행했습니다: " .. base() .. "/notes/" .. r.slug .. "/")
    end)
  end
  if vim.bo[buf].modified then save(buf, false, go) else go() end
end

function M.preview()
  local buf = current()
  if not buf then return end
  if vim.bo[buf].modified then say("저장 안 한 내용은 미리 보기에 없습니다(:w 먼저).", vim.log.levels.WARN) end
  -- 브라우저는 Access 로그인(PIN)으로 열린다
  vim.ui.open(base() .. "/api/admin/notes/" .. vim.b[buf].mheen.id .. "/preview/")
end

function M.reload()
  local buf = current()
  if buf then M.open(vim.b[buf].mheen.id) end
end

-- 지우기(웹 관리자 "지우기"와 같은 API). 되돌릴 수 없다. 사진은 R2에 남는다.
function M.delete()
  local buf = current()
  if not buf then return end
  local n = vim.b[buf].mheen
  local title = from_lines(vim.api.nvim_buf_get_lines(buf, 0, -1, false)).title
  local msg = ('"%s"을(를) 지울까요? 되돌릴 수 없습니다.'):format(title ~= "" and title or "제목 없음")
  if n.status == "published" then msg = msg .. "\n발행된 글이라 사이트(/notes/" .. n.slug .. "/)에서도 바로 사라집니다." end
  -- 단축 글자는 영문(y/N): confirm은 키 하나만 읽는다
  if vim.fn.confirm(msg, "&y 지우기\n&N 취소", 2) ~= 1 then return end
  api("DELETE", n.id .. "/", nil, function(code, r)
    if code ~= 200 then return say(r.message or ("지우지 못했습니다(" .. code .. ")."), vim.log.levels.ERROR) end
    if vim.api.nvim_buf_is_valid(buf) then
      vim.bo[buf].modified = false
      vim.api.nvim_buf_delete(buf, { force = true })
    end
    say("지웠습니다: #" .. n.id)
  end)
end

local CHEAT = {
  "# mheen 노트",
  "",
  "| 키 | 하는 일 |",
  "|---|---|",
  "| `Space n o` | 노트 열기 |",
  "| `Space n n` | 새 노트(초안) |",
  "| `;w` | 저장 (발행된 글은 바로 반영) |",
  "| `Space n d` | 발행 |",
  "| `Space n p` | 미리 보기(브라우저) |",
  "| `:MheenReload` / `;w!` | 다시 불러오기 / 덮어쓰기 |",
  "| `Space n x` | 지우기 (되돌릴 수 없음) |",
  "",
  "# 쓰기 최소한",
  "",
  "| 키 | 하는 일 |",
  "|---|---|",
  "| `i` / `o` | 커서 앞에 쓰기 / 아래 새 줄 |",
  "| `jk` 또는 `Esc` | 쓰기 끝내기 |",
  "| `u` / `Ctrl+r` | 되돌리기 / 다시 |",
  "| `;q` | 닫기 |",
  "| `Space s k` | 전체 단축키 검색 |",
  "",
  "명령 전에 한글이면 한/영 키부터.  q로 닫기",
}
function M.cheat()
  local _, win = vim.lsp.util.open_floating_preview(CHEAT, "markdown", { border = "single", focus_id = "mheen-cheat" })
  vim.api.nvim_set_current_win(win)
  vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = vim.api.nvim_win_get_buf(win) })
end

function M.setup()
  vim.api.nvim_create_autocmd("BufWriteCmd", {
    pattern = SCHEME .. "*",
    callback = function(ev) save(ev.buf, vim.v.cmdbang == 1) end,
  })
  vim.api.nvim_create_autocmd("BufWinEnter", {
    pattern = SCHEME .. "*",
    callback = function(ev) paint(ev.buf) end,
  })
  local cmd = vim.api.nvim_create_user_command
  cmd("MheenOpen", M.list, {})
  cmd("MheenNew", M.new, {})
  cmd("MheenPublish", M.publish, {})
  cmd("MheenPreview", M.preview, {})
  cmd("MheenReload", M.reload, {})
  cmd("MheenDelete", M.delete, {})
  local map = vim.keymap.set
  map("n", "<leader>no", M.list, { desc = "mheen 노트 열기" })
  map("n", "<leader>nn", M.new, { desc = "mheen 새 노트" })
  map("n", "<leader>nd", M.publish, { desc = "mheen 노트 발행" })
  map("n", "<leader>np", M.preview, { desc = "mheen 노트 미리 보기" })
  map("n", "<leader>nx", M.delete, { desc = "mheen 노트 지우기" })
  map("n", "<leader>n?", M.cheat, { desc = "mheen 노트 단축키" })
end

M._from_lines, M._to_lines = from_lines, to_lines -- 시험용
return M
