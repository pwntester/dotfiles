-- tmux: pane close; Herdr wins all shared bindings.
rex.bind("ctrl+b>x", "pane.close")

-- Herdr
rex.bind("ctrl+b>c", "session.new")
rex.bind("ctrl+b>shift+c", "client.tab.new")
rex.bind("ctrl+b>alt+1", "client.tab.goto", { index = 1 })
rex.bind("ctrl+b>alt+2", "client.tab.goto", { index = 2 })
rex.bind("ctrl+b>alt+3", "client.tab.goto", { index = 3 })
rex.bind("ctrl+b>alt+4", "client.tab.goto", { index = 4 })
rex.bind("ctrl+b>alt+5", "client.tab.goto", { index = 5 })
rex.bind("ctrl+b>alt+6", "client.tab.goto", { index = 6 })
rex.bind("ctrl+b>alt+7", "client.tab.goto", { index = 7 })
rex.bind("ctrl+b>alt+8", "client.tab.goto", { index = 8 })
rex.bind("ctrl+b>alt+9", "client.tab.goto", { index = 9 })
rex.bind("ctrl+b>alt+t", "client.tab.rename")
rex.bind("ctrl+b>shift+5", "pane.split", { direction = "right" })
rex.bind("ctrl+b>shift+'", "pane.split", { direction = "down" })
rex.bind("ctrl+b>h", "pane.focus", { direction = "left" })
rex.bind("ctrl+b>j", "pane.focus", { direction = "down" })
rex.bind("ctrl+b>k", "pane.focus", { direction = "up" })
rex.bind("ctrl+b>alt+l", "pane.focus", { direction = "right" })

-- Share navigation and resizing with Neovim; lazy.nvim installs this module.
local data_home = os.getenv("XDG_DATA_HOME") or (os.getenv("HOME") .. "/.local/share")
dofile(data_home .. "/nvim/lazy/smart-splits-backend-rex/rex/lua/smart-splits-rex/init.lua")
  .setup({ resize_amount = 5 })

for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  rex.bind("ctrl+" .. key, "smart_splits_focus", { direction = direction, key = "ctrl+" .. key })
  rex.bind("alt+" .. key, "smart_splits_resize", { direction = direction, key = "alt+" .. key })
end

-- Press the prefix twice to send Ctrl+B to the terminal.
rex.bind("ctrl+b>ctrl+b", "pane.send_key", { key = "ctrl+b" })

-- Let the focused Pi session select its own response, then open a Rex floating pane.
-- Requires /reload in Pi after updating ~/.pi/agent/extensions/last-response.ts.
rex.bind("cmd+l", "pane.send_key", { key = "ctrl+shift+l" })
