-- Tracks intent in project time. The caller supplies events from a dedicated
-- performance input, plus press/release edges from the manual Punch control.
return function()
 local intervals, channels = {}, {}
 local held, sustained, manual = 0, 0, false
 local previous, opened, invalid

 local function set_position(position)
  if invalid then return false end
  if type(position) ~= "number" or position ~= position or position == math.huge
   or position < 0 or (previous and position < previous) then
   invalid = true
   return false
  end
  previous = position
  return true
 end

 local function update(position)
  if manual or held + sustained > 0 then
   opened = opened or position
  elseif opened then
   if position > opened then intervals[#intervals + 1] = {opened, position} end
   opened = nil
  end
 end

 local pass = {}

 function pass.punch(position, pressed)
  if not set_position(position) then return false end
  manual = pressed == true
  update(position)
  return true
 end

 function pass.input(position, message)
  if not set_position(position) then return false end
  local status, pitch, value = message:byte(1, 3)
  if not value or status < 128 or status >= 240 or pitch > 127 or value > 127 then return true end
  local kind = math.floor(status / 16)
  if kind ~= 8 and kind ~= 9 and (kind ~= 11 or
    (pitch ~= 64 and pitch ~= 120 and pitch ~= 121 and pitch ~= 123)) then return true end
  local key = status % 16
  local channel = channels[key]
  if not channel then
   channel = {notes = {}, count = 0, sustained = 0, pedal = false}
   channels[key] = channel
  end
  if kind == 9 and value > 0 then
   channel.notes[pitch] = (channel.notes[pitch] or 0) + 1
   channel.count = channel.count + 1
   held = held + 1
  elseif kind == 8 or kind == 9 then
   local count = channel.notes[pitch] or 0
   if count > 0 then
    channel.notes[pitch] = count - 1
    channel.count = channel.count - 1
    held = held - 1
    if channel.pedal then
     channel.sustained = channel.sustained + 1
     sustained = sustained + 1
    end
   end
  elseif pitch == 64 and value >= 64 then
   channel.pedal = true
  else
   if pitch == 120 or pitch == 123 then
    held = held - channel.count
    channel.notes, channel.count = {}, 0
   end
   sustained = sustained - channel.sustained
   channel.sustained, channel.pedal = 0, false
  end
  update(position)
  return true
 end

 function pass.active()
  return not invalid and opened ~= nil
 end

 function pass.finish(position)
  if not set_position(position) then return nil, "Recording position moved backward or became invalid." end
  manual, held, sustained = false, 0, 0
  update(position)
  invalid = true
  return intervals
 end

 return pass
end
