-- Match all normal application windows. Layer surfaces remain managed by Quickshell.
hl.window_rule({match = {class = ".+"}, float = true})
hl.window_rule({match = {class = ".+"}, center = true})
hl.window_rule({match = {class = ".+"}, size = {"(monitor_w*0.68)", "(monitor_h*0.72)"}})
