
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

hl.env("XCURSOR_SIZE", "24")

hl.on("hyprland.start", function()
    hl.exec_cmd("swaybg -i /usr/share/backgrounds/legit/ocean-balcony.jpeg -m fill")
    hl.exec_cmd("xdg-user-dirs-update")
    hl.exec_cmd("VBoxClient --clipboard")
end)

local terminal = "legit-terminal"

hl.bind("CTRL + ALT + T",    hl.dsp.exec_cmd(terminal))
hl.bind("SUPER + Return",    hl.dsp.exec_cmd(terminal))
hl.bind("SUPER + Q",         hl.dsp.window.close())
hl.bind("ALT + F4",          hl.dsp.window.close())
hl.bind("SUPER + F",         hl.dsp.window.fullscreen({ mode = "fullscreen" }))
hl.bind("SUPER + T",         hl.dsp.window.float({ action = "toggle" }))

hl.bind("ALT + Tab",         hl.dsp.window.cycle_next())
hl.bind("ALT + SHIFT + Tab", hl.dsp.window.cycle_next({ next = false }))

for i = 1, 5 do
    hl.bind("SUPER + " .. i,         hl.dsp.focus({ workspace = i }))
    hl.bind("SUPER + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end

hl.bind("PRINT", hl.dsp.exec_cmd("mkdir -p ~/Pictures && grim ~/Pictures/legit-shot-$(date +%s).png"))
