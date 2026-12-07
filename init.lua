---@diagnostic disable: undefined-global

-- Basic
vim.opt.backspace = { "indent", "eol", "start" }

-- Appearance
vim.opt.number = true
vim.opt.cursorline = true
vim.opt.laststatus = 2
vim.opt.title = true
vim.opt.showcmd = true
vim.opt.display = "lastline"
vim.opt.updatetime = 1000
vim.opt.signcolumn = "yes"
vim.opt.termguicolors = true

-- Indent / Tab
vim.opt.expandtab = true
vim.opt.tabstop = 2
vim.opt.softtabstop = 2
vim.opt.shiftwidth = 2
vim.opt.smartindent = true

-- Search
vim.opt.incsearch = true
vim.opt.hlsearch = true
vim.opt.ignorecase = true
vim.opt.smartcase = true

-- Others
vim.opt.virtualedit:append("block")
vim.opt.belloff = "all"
vim.opt.foldmethod = "indent"
vim.opt.foldlevel = 99
vim.opt.splitright = true
vim.opt.clipboard:append("unnamed")
vim.o.mouse = ""

-- Keymap
vim.keymap.set("n", "Y", "y$")
vim.keymap.set("n", "<Left>", "<C-w>h")
vim.keymap.set("n", "<Down>", "<C-w>j")
vim.keymap.set("n", "<Up>", "<C-w>k")
vim.keymap.set("n", "<Right>", "<C-w>l")
vim.keymap.set("n", "<Home>", "<C-w><")
vim.keymap.set("n", "<PageDown>", "<C-w>+")
vim.keymap.set("n", "<PageUp>", "<C-w>-")
vim.keymap.set("n", "<End>", "<C-w>>")
vim.keymap.set("n", "<ESC><ESC>", ":nohlsearch<CR>", { silent = true })
vim.keymap.set('n', '<Leader>q', function()
  local qf_win = vim.fn.getqflist({winid = 0}).winid
  if qf_win ~= 0 then
    vim.cmd('cclose')
  end

  local loc_win = vim.fn.getloclist(0, {winid = 0}).winid
  if loc_win ~= 0 then
    vim.cmd('lclose')
  end

  local quickrun_buf = vim.fn.bufwinnr('quickrun://output')
  if quickrun_buf ~= -1 then
    vim.api.nvim_buf_delete(vim.fn.bufnr('quickrun://output'), {force = true})
  end

  -- close terminal buffers
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_get_option(buf, "buftype") == "terminal" then
      vim.api.nvim_buf_delete(buf, { force = true })
    end
  end
end, { silent = true, noremap = true })
vim.keymap.set('t', '<Esc>', [[<C-\><C-n>]], { noremap = true, silent = true })

-- Filetype associations
vim.filetype.add({
  extension = {
    aliases = "bash"
  },
})

-- Binary file handling
vim.api.nvim_create_augroup("Binary", { clear = true })

vim.api.nvim_create_autocmd("BufReadPost", {
  group = "Binary",
  callback = function()
    if vim.opt_local.binary:get() then
      vim.cmd("%!xxd")
      vim.opt_local.filetype = "xxd"
      vim.opt_local.modifiable = true
    end
  end,
})

vim.api.nvim_create_autocmd("BufWritePre", {
  group = "Binary",
  callback = function()
    if vim.opt_local.binary:get() then
      vim.cmd("%!xxd -r")
    end
  end,
})

vim.api.nvim_create_autocmd("BufWritePost", {
  group = "Binary",
  callback = function()
    if vim.opt_local.binary:get() then
      vim.cmd("%!xxd")
      vim.opt_local.modified = false
    end
  end,
})

-- Version checks (vim.fn.has("nvim-X.Y") returns 1 if version >= X.Y)
local nvim_ge_011 = vim.fn.has("nvim-0.11") == 1

-- Lazy.nvim setup
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  vim.fn.system({
    "git", "clone", "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git", "--branch=stable", lazypath
  })
end
vim.opt.rtp:prepend(lazypath)

local quickrun_template_available =
  #vim.api.nvim_get_runtime_file("lua/overseer/template/user/quickrun.lua", true) > 0

local overseer_keys = {
  { "<leader>R", "<cmd>OverseerToggle<CR>", desc = "Toggle Overseer" },
}
if quickrun_template_available then
  table.insert(overseer_keys, {
    "<leader>r",
    function()
      local ok, overseer = pcall(require, "overseer")
      if not ok then
        vim.notify("Overseer is unavailable: " .. tostring(overseer), vim.log.levels.WARN)
        return
      end

      local run_ok, err = pcall(overseer.run_template, { name = "quickrun_" .. vim.bo.filetype })
      if not run_ok then
        vim.notify("QuickRun failed: " .. tostring(err), vim.log.levels.ERROR)
      end
    end,
    desc = "QuickRun current file",
  })
end

local dependency_warning_period = 7 * 24 * 60 * 60

local function notify_missing_dependency(key, message)
  local state_dir = vim.fn.stdpath("cache") .. "/dependency-warnings"
  local state_file = state_dir .. "/" .. key
  local now = os.time()

  if vim.fn.filereadable(state_file) == 1 then
    local last_notified = tonumber(vim.fn.readfile(state_file)[1])
    if last_notified and now - last_notified < dependency_warning_period then
      return
    end
  end

  vim.notify(message, vim.log.levels.WARN)
  vim.fn.mkdir(state_dir, "p")
  if vim.fn.writefile({ tostring(now) }, state_file) ~= 0 then
    vim.notify("Failed to save dependency warning state: " .. state_file, vim.log.levels.ERROR)
  end
end

local function dependencies_available(key, name, commands)
  local missing = {}
  for _, command in ipairs(commands) do
    if vim.fn.executable(command) ~= 1 then
      table.insert(missing, command)
    end
  end

  if #missing > 0 then
    notify_missing_dependency(
      key,
      name .. " disabled; missing: " .. table.concat(missing, ", ")
    )
    return false
  end

  return true
end

local node_lsp_available = dependencies_available("node-lsp", "Node.js LSP servers", { "node", "npm" })
local rg_available = dependencies_available("ripgrep", "ripgrep search mappings", { "rg" })
local lazygit_available = dependencies_available("lazygit", "lazygit.nvim", { "lazygit" })
local jupytext_available = dependencies_available("jupytext", "jupytext.nvim", { "jupytext" })

local iron_available = dependencies_available("iron", "iron.nvim", { "python", "ipython" })

local mdmath_available = vim.env.KITTY_WINDOW_ID ~= nil
if mdmath_available then
  local missing = {}
  for _, command in ipairs({ "node", "npm", "rsvg-convert" }) do
    if vim.fn.executable(command) ~= 1 then
      table.insert(missing, command)
    end
  end
  if vim.fn.executable("magick") ~= 1 and vim.fn.executable("convert") ~= 1 then
    table.insert(missing, "ImageMagick (magick/convert)")
  end

  if #missing > 0 then
    notify_missing_dependency("mdmath", "mdmath.nvim disabled; missing: " .. table.concat(missing, ", "))
    mdmath_available = false
  end
end

local fzf_vim_keys = {
  { ",fb", ":Buffers<CR>", mode = "n" },
  { ",fc", ":Commands<CR>", mode = "n" },
  { ",ff", ":Files<CR>",  mode = "n" },
  { ",fh", ":History<CR>", mode = "n" },
  { ",fl", ":Lines<CR>",  mode = "n" },
  { ",ft", ":Tags<CR>",   mode = "n" },
}
if rg_available then
  table.insert(fzf_vim_keys, { ",fg", ":Rg<CR>", mode = "n" })
  table.insert(fzf_vim_keys, {
    ",fG",
    ":SearchWord<CR>",
    mode = "n",
    silent = true,
    desc = "Search current word (rg)",
  })
end

local plugins = {
  { "cocopon/iceberg.vim" },
  { "vim-airline/vim-airline", event = "VeryLazy" },

  -- Movement / Editing
  {
    "easymotion/vim-easymotion",
    keys = {
      { "<leader>e", "<Plug>(easymotion-bd-e)", mode = "n" },
      { "<leader>w", "<Plug>(easymotion-bd-w)", mode = "n" },
      { "<leader>f", "<Plug>(easymotion-f)",  mode = "n" },
      { "<leader>F", "<Plug>(easymotion-F)",  mode = "n" },
      { "<leader>j", "<Plug>(easymotion-j)",  mode = "n" },
      { "<leader>k", "<Plug>(easymotion-k)",  mode = "n" },
    },
    init = function() vim.g.EasyMotion_smartcase = 1 end,
  },
  {
    "ntpeters/vim-better-whitespace",
    event = { "BufWritePre", "InsertLeave" },
    init = function()
      vim.g.strip_whitespace_on_save = 1
      vim.g.strip_whitespace_confirm = 0
    end,
    config = function()
      vim.schedule(function()
        vim.cmd("EnableWhitespace")
      end)
    end,
  },
  { "tpope/vim-surround", event = "VeryLazy" },
  { "tpope/vim-commentary", event = "VeryLazy" },

  -- Search
  { "junegunn/fzf", build = ":call fzf#install()" },
  {
    "junegunn/fzf.vim",
    keys = fzf_vim_keys,
  },

  -- Syntax / Highlight
  -- LSP + Completion
  { "neovim/nvim-lspconfig", event = { "BufReadPre", "BufNewFile" } },
  { "hrsh7th/cmp-nvim-lsp", event = "VeryLazy" },
  { "mason-org/mason-lspconfig.nvim",
    event = "VeryLazy",
    dependencies = {
      { "mason-org/mason.nvim", opts = {} },
      "neovim/nvim-lspconfig",
    },
    config = function()
      local ensure_installed = {
        "docker_language_server",
        "lua_ls",
      }
      local node_lsp_servers = {
        "bashls",
        "docker_compose_language_service",
        "jsonls",
        "pyright",
      }
      if node_lsp_available then
        vim.list_extend(ensure_installed, node_lsp_servers)
      end

      local arch = (vim.uv or vim.loop).os_uname().machine:lower()
      if arch:match("^x86") or arch == "amd64" or arch:match("^i[3-6]86$") then
        table.insert(ensure_installed, "clangd")
      end

      require("mason-lspconfig").setup({
        automatic_enable = nvim_ge_011,
        ensure_installed = ensure_installed,
      })
      -- Neovim < 0.11: vim.lsp.enable is unavailable, set up servers manually
      if not nvim_ge_011 then
        local ok, mason_lspconfig = pcall(require, "mason-lspconfig")
        if ok and mason_lspconfig.setup_handlers then
          mason_lspconfig.setup_handlers({
            function(server_name)
              require("lspconfig")[server_name].setup({})
            end,
          })
        end
      end
    end,
  },
  {
    "hrsh7th/nvim-cmp",
    event = "InsertEnter",
    dependencies = { "hrsh7th/cmp-nvim-lsp" },
    config = function()
      local cmp = require("cmp")

      cmp.setup({
        mapping = {
          ["<C-n>"] = function(fallback)
            if cmp.visible() then
              cmp.select_next_item()
            else
              fallback() -- Fallback to built-in Vim <C-n> completion
            end
          end,

          ["<C-p>"] = function(fallback)
            if cmp.visible() then
              cmp.select_prev_item()
            else
              fallback() -- Fallback to built-in Vim <C-p> completion
            end
          end,

          ["<Tab>"] = function(fallback)
            if cmp.visible() then
              cmp.select_next_item()
            else
              fallback() -- Fallback to normal Tab behavior (indent, etc.)
            end
          end,

          ["<S-Tab>"] = function(fallback)
            if cmp.visible() then
              cmp.select_prev_item()
            else
              fallback() -- Fallback to default Shift-Tab behavior
            end
          end,

          ["<CR>"] = function(fallback)
            if cmp.visible() then
              cmp.confirm({ select = true })
            else
              fallback() -- Fallback to normal Enter behavior
            end
          end,
        },

        sources = {
          { name = "nvim_lsp" }, -- LSP completion source
          { name = "buffer" },   -- Buffer words completion source
        },
      })
    end,
  },
  {
    "t9md/vim-quickhl",
    keys = {
      { "<space>m", "<Plug>(quickhl-manual-this)", mode = { "n", "x" } },
      { "<space>M", "<Plug>(quickhl-manual-reset)", mode = { "n", "x" } },
    },
  },

  -- Git
  {
    "lewis6991/gitsigns.nvim",
    event = "BufReadPost",
    config = function()
      require("gitsigns").setup({ update_debounce = 1000 })
    end,
  },
  { "tpope/vim-fugitive", event = "VeryLazy" },
  {
    "kdheepak/lazygit.nvim",
    enabled = lazygit_available,
    cmd = "LazyGit",
    dependencies = { "nvim-lua/plenary.nvim" },
    keys = { { "<leader>g", "<cmd>LazyGit<CR>", desc = "LazyGit" } },
  },

  -- Task runner
  {
    "stevearc/overseer.nvim",
    version = "v1.6.0",
    cmd = { "OverseerToggle", "OverseerRun" },
    keys = overseer_keys,
    config = function()
      local templates = { "builtin" }
      if quickrun_template_available then
        table.insert(templates, "user.quickrun")
      end

      require("overseer").setup({
        templates = templates,
      })
    end,
  },

  {
    "Vigemus/iron.nvim",
    enabled = iron_available,
    ft = { "python" },
    config = function()
      local iron = require("iron.core")
      local view = require("iron.view")
      local common = require("iron.fts.common")

      iron.setup({
        config = {
          scratch_repl = true,

          repl_open_cmd = view.split.vertical.botright(function()
            return math.floor(vim.o.columns * 0.5)
          end),

          repl_definition = {
            python = {
              command = function(meta)
                local bufnr = meta.current_buffer or meta.current_bufnr
                local file = vim.api.nvim_buf_get_name(bufnr)
                local exec_line = "__file__ = " .. vim.fn.json_encode(file)

                return {
                  "python",
                  "-m",
                  "IPython",
                  "--no-autoindent",
                  "--InteractiveShellApp.exec_lines=" .. exec_line,
                }
              end,

              format = common.bracketed_paste_python,

              block_dividers = {
                "# %%",
              },
            },
          },
        },
      })

      vim.api.nvim_create_autocmd("FileType", {
        pattern = "python",
        callback = function(event)
          local opts = {
            buffer = event.buf,
          }

          vim.keymap.set("n", "<leader>r", function()
            iron.send_code_block(false)
          end, vim.tbl_extend("force", opts, {
            desc = "Iron: Send code block",
          }))

          vim.keymap.set("n", "<leader>R", function()
            iron.send_code_block(true)
          end, vim.tbl_extend("force", opts, {
            desc = "Iron: Send code block and move",
          }))
        end,
      })
    end,
  },
  {
    "goerz/jupytext.nvim",
    enabled = jupytext_available,
    opts = {
      jupytext = "jupytext",
      format = "markdown",
      update = true,
    },
  },
}

if (vim.uv or vim.loop).os_uname().sysname == "Darwin" then
  table.insert(plugins, {
    "sammaji/markdown-preview.nvim",
    ft = { "markdown" },
    init = function()
      vim.g.mkdp_auto_start = 0
      vim.g.mkdp_auto_close = 1
      vim.g.mkdp_echo_preview_url = 1
    end,
    cmd = { "MarkdownPreviewToggle", "MarkdownPreview", "MarkdownPreviewStop" },
  })
end

if mdmath_available then
  table.insert(plugins, {
    "Thiago4532/mdmath.nvim",
    dependencies = {
      "nvim-treesitter/nvim-treesitter",
    },
    opts = {
      filetypes = { "markdown" },
      foreground = "Normal",
      -- Hide the text when the equation is under the cursor.
      anticonceal = true,
      hide_on_insert = true,
      dynamic = true,
      dynamic_scale = 1.0,
      update_interval = 400,

      -- Internal scale of the equation images, increase to prevent blurry images when increasing terminal
      -- font, high values may produce aliased images.
      -- WARNING: This do not affect how the images are displayed, only how many pixels are used to render them.
      --          See `dynamic_scale` to modify the displayed size.
      internal_scale = 1.0,
    },
  })
end

-- Merge local plugin settings if available
local local_init = vim.fn.stdpath("config") .. "/init.local.lua"
if vim.fn.filereadable(local_init) == 1 then
  local ok, res = pcall(dofile, local_init)
  if ok and type(res) == "table" then
    vim.list_extend(plugins, res)
  elseif not ok then
    vim.notify("Failed to load init.local.lua: " .. res, vim.log.levels.WARN)
  end
end

require("lazy").setup(plugins)

-- ------------------------------------------------------------
-- Plugin Configurations
vim.cmd.colorscheme("iceberg")

-- Lsp
vim.keymap.set("n", "gd", vim.lsp.buf.definition)
vim.keymap.set("n", "gD", vim.lsp.buf.declaration)
vim.keymap.set("n", "gr", vim.lsp.buf.references)

-- Diagnostic float
vim.api.nvim_create_autocmd("CursorHold", {
  callback = function()
    local diagnostics = vim.diagnostic.get(0, { lnum = vim.fn.line('.') - 1 })

    if #diagnostics > 0 then
      table.sort(diagnostics, function(a, b)
        return a.severity < b.severity
      end)
      local diag = diagnostics[1]

      local msg = string.format("[%s] %s",
        vim.diagnostic.severity[diag.severity],
        diag.message:gsub("\n", " ")
      )

      vim.api.nvim_echo({ { msg, "WarningMsg" } }, false, {})
    else
      vim.api.nvim_echo({}, false, {})
    end
  end,
})

-- Search using rg + fzf
if rg_available then
  vim.api.nvim_create_user_command("SearchWord", function()
    local q = vim.fn.expand("<cword>")
    vim.fn["fzf#vim#grep"](
      "rg --column --line-number --no-heading --color=always --smart-case -- .",
      vim.fn["fzf#vim#with_preview"]({ options = "--query=" .. q }),
      0
    )
  end, {})
end

-- Terminal
vim.keymap.set("n", "<Leader>t", function()
  vim.cmd("split | term")
  vim.cmd("startinsert")
end, { noremap = true, silent = true })
