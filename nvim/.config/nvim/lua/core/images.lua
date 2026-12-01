local api = vim.api
local group = api.nvim_create_augroup("ImageViewer", { clear = true })

local function cell_size()
  -- icat has no controlling TTY as a child process. Read TIOCGWINSZ from Neovim's TTY.
  local ffi = require("ffi")
  local request = ({ Linux = 0x5413, OSX = 0x40087468, BSD = 0x40087468 })[ffi.os]
  if request then
    ffi.cdef("int ioctl(int fd, unsigned long request, ...);")
    local size = ffi.new("unsigned short[4]") -- rows, columns, width and height in pixels
    if ffi.C.ioctl(1, request, size) == 0 and size[0] > 0 and size[1] > 0 and size[2] > 0 and size[3] > 0 then
      return size[2] / size[1], size[3] / size[0]
    end
  end
  return 16, 32
end

local function send_graphics(packet)
  if vim.env.TMUX then
    packet = "\27Ptmux;" .. packet:gsub("\27", "\27\27") .. "\27\\"
  end
  api.nvim_ui_send(packet)
end

local function configure_window(win)
  local options = vim.wo[win][0]
  -- Kitty uses the underline color for the placement ID. Spell underlines break it.
  options.spell = false
  options.cursorline = false
  options.number = false
  options.relativenumber = false
  options.signcolumn = "no"
  options.foldcolumn = "0"
end

api.nvim_create_autocmd("BufReadCmd", {
  group = group,
  pattern = [[*.\c{png,jpg,jpeg,gif,webp,bmp,tif,tiff}]],
  callback = function(event)
    local buf = event.buf
    local file = api.nvim_buf_get_name(buf)
    local win = vim.fn.bufwinid(buf)
    -- The virtual terminal takes its initial width from the window's text area.
    if win ~= -1 then
      configure_window(win)
    end
    local channel = api.nvim_open_term(buf, {})
    vim.bo[buf].filetype = "image"
    if not api.nvim_ui_send or vim.fn.executable("kitten") == 0 then
      api.nvim_chan_send(channel, "Image preview requires Neovim 0.12 and kitten.")
      return
    end

    local view = api.nvim_create_augroup("ImageViewer" .. buf, { clear = true })
    local size, job
    -- A 24-bit ID fits in the placeholder's foreground color.
    local id = 1 + vim.fn.rand() % 0xffffff
    local function repaint()
      if vim.fn.bufwinid(buf) ~= -1 then
        vim.cmd.mode()
      end
    end
    local function render()
      local win = vim.fn.bufwinid(buf)
      if win == -1 then
        return
      end
      configure_window(win)
      local width = math.max(1, api.nvim_win_get_width(win) - vim.fn.getwininfo(win)[1].textoff)
      local height = api.nvim_win_get_height(win)
      local cell_width, cell_height = cell_size()
      local geometry = ("%d,%d,%d,%d"):format(width, height, width * cell_width, height * cell_height)
      if size == geometry then
        return
      end
      size = geometry
      if job then
        job:kill(15)
      end
      local rendering
      -- Fit the whole image in this window, even when the source is smaller.
      rendering = vim.system({
        "kitten", "icat", "--unicode-placeholder", "--passthrough=none", "--transfer-mode=stream",
        "--stdin=no", "--use-window-size=" .. geometry, "--align=left", "--fit=both", "--scale-up",
        "--no-trailing-newline", "--image-id=" .. id, "--", file,
      }, {}, vim.schedule_wrap(function(result)
        if job ~= rendering or not api.nvim_buf_is_loaded(buf) then
          return
        end
        job = nil
        local output
        if result.code == 0 then
          -- Send the pixels to Kitty before Neovim draws their placeholder cells.
          output = result.stdout:gsub("\27_G.-\27\\", function(packet)
            send_graphics(packet)
            return ""
          end)
        else
          output = vim.fn.strtrans(vim.trim(result.stderr))
        end
        -- A narrower window can move rows of the previous image into scrollback.
        api.nvim_chan_send(channel, "\27[2J\27[3J\27[H" .. output)
        -- Allow the TUI and tmux to flush the cells before refreshing the image.
        vim.defer_fn(repaint, 50)
      end))
      job = rendering
    end

    api.nvim_create_autocmd("BufWinEnter", {
      group = view, buffer = buf, callback = function()
        render()
        vim.defer_fn(repaint, 50)
      end,
    })
    api.nvim_create_autocmd("WinResized", { group = view, callback = render })
    api.nvim_create_autocmd("BufUnload", {
      group = view,
      buffer = buf,
      callback = function()
        if job then
          job:kill(15)
        end
        job = nil
        send_graphics(("\27_Ga=d,d=I,i=%d,q=2\27\\"):format(id))
        api.nvim_del_augroup_by_id(view)
      end,
    })
    vim.schedule(render)
  end,
})
