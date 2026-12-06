-- Migrated from Herdr (~/.config/herdr/config.toml) and Ghostty (~/.config/ghostty/config).

-- Herdr prefix is ctrl+a; pressing it twice sends ctrl+a through to the program.
-- rex.bind("ctrl+a>ctrl+a", "pane.send_key", { key = "ctrl+a" })
--
-- rex.bind("ctrl+a>h", "pane.focus", { direction = "left" })
-- rex.bind("ctrl+a>j", "pane.focus", { direction = "down" })
-- rex.bind("ctrl+a>k", "pane.focus", { direction = "up" })
-- rex.bind("ctrl+a>l", "pane.focus", { direction = "right" })
--
-- rex.bind("ctrl+a>shift+[", "pane.move", { direction = "left" })
-- rex.bind("ctrl+a>shift+]", "pane.move", { direction = "right" })
--
-- rex.bind("ctrl+a>o", "session.switch")
-- rex.bind("ctrl+a>shift+r", "client.config.reload")
--
-- rex.bind("ctrl+a>shift+5", "pane.split", { direction = "right" })
-- rex.bind("ctrl+a>shift+'", "pane.split", { direction = "down" })

-- Herdr's resize mode.
-- rex.mode("resize", { exclusive = true })
-- rex.bind("resize/enter", "client.mode.exit")
-- rex.bind("resize/escape", "client.mode.exit")
-- rex.bind("ctrl+a>r", "client.mode.enter", { name = "resize" })
-- rex.bind("resize/left", "pane.resize", { direction = "left" })
-- rex.bind("resize/down", "pane.resize", { direction = "down" })
-- rex.bind("resize/up", "pane.resize", { direction = "up" })
-- rex.bind("resize/right", "pane.resize", { direction = "right" })

-- Ghostty.
rex.bind("cmd+c", "pane.copy")
