-- Izakyle (kyledahl201.izakyle): Super + Option + 1..9, 0 jumps to the
-- window of the agent in 一..十. Group-window switching moves from
-- Super + Option + 1..5 to Super + Control + Option + 1..5.
-- Number keys by keycode: code:10 is 1 ... code:18 is 9, code:19 is 0.
for index = 1, 5 do
  o.bind("SUPER + CTRL + ALT + code:" .. tostring(index + 9), "Switch to group window " .. index, hl.dsp.group.active({ index = index }))
end
for index = 1, 10 do
  local key = "SUPER + ALT + code:" .. tostring(index + 9)
  local command = "python3 ~/.config/omarchy/plugins/kyledahl201.izakyle/bin/billboard focus " .. index
  if index <= 5 then
    o.rebind(key, "Jump to agent " .. index, command)
  else
    o.bind(key, "Jump to agent " .. index, command)
  end
end
