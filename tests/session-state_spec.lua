local expect = require('mini.test').expect

local root = vim.fn.fnamemodify(debug.getinfo(1, 'S').source:sub(2), ':h:h')

local function apply_options()
  dofile(root .. '/lua/options.lua')
  vim.opt.winbar = ''
end

local function tempdir()
  local dir = vim.fn.tempname()
  vim.fn.mkdir(dir, 'p')
  return dir
end

local function touch(dir, name)
  local path = dir .. '/' .. name
  vim.fn.writefile({ name .. '1', name .. '2', name .. '3' }, path)
  return path
end

local function feed(keys, done)
  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(keys, true, false, true), 'mx', false)
  vim.wait(500, done)
end

describe('session state', function()
  local dir

  before_each(function()
    dir = tempdir()
  end)

  after_each(function()
    vim.cmd 'silent! %bwipeout!'
    vim.fn.delete(dir, 'rf')
  end)

  it('keeps a file buffer that was current when options loaded', function()
    local first = touch(dir, 'a.txt')
    local second = touch(dir, 'b.txt')
    vim.cmd('edit ' .. vim.fn.fnameescape(first))
    vim.cmd 'normal! 2G'
    apply_options()
    vim.cmd('edit ' .. vim.fn.fnameescape(second))
    vim.cmd 'normal! 3G'

    local bufnr = vim.fn.bufnr(first)
    expect.equality(vim.api.nvim_buf_is_valid(bufnr), true)
    expect.equality(vim.bo[bufnr].buflisted, true)

    local jumped = false
    for _, jump in ipairs(vim.fn.getjumplist()[1]) do
      if jump.bufnr == bufnr then
        jumped = true
      end
    end
    expect.equality(jumped, true)
  end)

  it('wipes throwaway buffers when they leave the screen', function()
    apply_options()
    vim.cmd('edit ' .. vim.fn.fnameescape(touch(dir, 'a.txt')))
    vim.cmd 'help'

    local help_buf = vim.api.nvim_get_current_buf()
    expect.equality(vim.bo[help_buf].buftype, 'help')
    expect.equality(vim.bo[help_buf].bufhidden, 'wipe')

    vim.cmd 'quit'
    expect.equality(vim.api.nvim_buf_is_valid(help_buf), false)
  end)

  it('drops the jumplist restored from shada', function()
    local first = touch(dir, 'a.txt')
    local second = touch(dir, 'b.txt')
    vim.cmd('edit ' .. vim.fn.fnameescape(first))
    vim.cmd 'normal! 2G'
    vim.cmd('edit ' .. vim.fn.fnameescape(second))
    vim.cmd 'normal! 3G'
    expect.equality(#vim.fn.getjumplist()[1] > 0, true)

    apply_options()
    vim.api.nvim_exec_autocmds('VimEnter', { group = 'NvimConfig' })

    expect.equality(#vim.fn.getjumplist()[1], 0)
  end)

  it('returns to the netrw listing with <C-o>', function()
    apply_options()
    expect.equality(vim.g.netrw_fastbrowse, 2)

    touch(dir, 'a.txt')
    touch(dir, 'b.txt')
    vim.cmd('edit ' .. vim.fn.fnameescape(dir))
    expect.equality(vim.bo.filetype, 'netrw')

    local row
    for i, line in ipairs(vim.api.nvim_buf_get_lines(0, 0, -1, false)) do
      if line:match '^a%.txt' then
        row = i
      end
    end
    expect.equality(type(row), 'number')

    local listing_lines = vim.api.nvim_buf_line_count(0)
    vim.api.nvim_win_set_cursor(0, { row, 0 })
    feed('<CR>', function()
      return vim.fn.expand '%:t' == 'a.txt'
    end)
    expect.equality(vim.fn.expand '%:t', 'a.txt')

    vim.v.errmsg = ''
    feed('<C-o>', function()
      return vim.bo.filetype == 'netrw'
    end)

    expect.equality(vim.bo.filetype, 'netrw')
    expect.equality(vim.fn.resolve(vim.b.netrw_curdir), vim.fn.resolve(dir))
    expect.equality(vim.api.nvim_buf_line_count(0), listing_lines)
    expect.equality(vim.v.errmsg:find('E19', 1, true), nil)
  end)
end)
