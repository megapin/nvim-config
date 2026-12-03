-- 웹 LSP 세부 설정 (켜고 설치하는 건 init.lua의 servers 목록)

-- Tailwind의 @theme, @source 같은 문법을 모르는 규칙이라고 경고하지 않게 함
vim.lsp.config('cssls', {
  settings = { css = { lint = { unknownAtRules = 'ignore' } } },
})

-- @import "tailwindcss" 없이 나눠 불러오는 프로젝트(taxus)는 입력 CSS를 직접 알려 줌
local tw_before_init = vim.lsp.config.tailwindcss.before_init
vim.lsp.config('tailwindcss', {
  before_init = function(params, config)
    if tw_before_init then tw_before_init(params, config) end
    local entry = config.root_dir and vim.fs.joinpath(config.root_dir, 'app/styles/app.css')
    if entry and vim.uv.fs_stat(entry) then
      config.settings = vim.tbl_deep_extend('force', config.settings or {}, {
        tailwindCSS = { experimental = { configFile = entry } },
      })
    end
  end,
})

-- .vue 안의 TypeScript는 vtsls가 Vue 플러그인으로 처리
vim.lsp.config('vtsls', {
  filetypes = { 'javascript', 'javascriptreact', 'typescript', 'typescriptreact', 'vue' },
  settings = {
    vtsls = {
      tsserver = {
        globalPlugins = {
          {
            name = '@vue/typescript-plugin',
            location = vim.fn.expand '$MASON/packages/vue-language-server/node_modules/@vue/language-server',
            languages = { 'vue' },
            configNamespace = 'typescript',
            enableForWorkspaceTypeScriptVersions = true,
          },
        },
      },
    },
  },
})
