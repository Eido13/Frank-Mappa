-- Converts ordered, project-time Mappa output into destination-specific notes.
-- Routes are indexed by zero-based output channel. Each route names an
-- explicitly authorized track and its receive channel, also zero-based.
return function(events, intervals, routes, authorized)
 local output, waiting = {}, {}
 local cursor, previous = 1, -math.huge
 local function finish_note(attack, stop)
  if not attack.punch then return end
  stop = math.min(stop, attack.punch[2])
  if stop <= attack.position then return end
  local route = routes[attack.channel]
  if not route or not authorized[route.track] then return end
  local notes = output[route.track] or {}
  output[route.track] = notes
  notes[#notes + 1] = {
   first = attack.position, last = stop, channel = route.channel,
   pitch = attack.pitch, velocity = attack.velocity
  }
 end

 local function finish_channel(channel, position)
  for pitch, queue in pairs(waiting[channel] or {}) do
   for i = queue.first, queue.last do finish_note(queue[i], position) end
   waiting[channel][pitch] = nil
  end
 end

 for _, event in ipairs(events) do
  local position, status, data = event[1], event[2], event[3]
  assert(position >= previous and position < math.huge, "Output capture contains a seek or invalid time.")
  previous = position
  local punch = intervals[cursor]
  while punch and punch[2] <= position do
   cursor = cursor + 1
   punch = intervals[cursor]
  end
  if punch and position < punch[1] then punch = nil end
  local kind, channel = math.floor(status / 16), status % 16
  local pitch, velocity = data % 128, math.floor(data / 256) % 128
  if kind == 9 and velocity > 0 then
   local keys = waiting[channel] or {}
   waiting[channel] = keys
   local queue = keys[pitch] or {first = 1, last = 0}
   keys[pitch] = queue
   queue.last = queue.last + 1
   queue[queue.last] = {position = position, punch = punch, channel = channel, pitch = pitch, velocity = velocity}
  elseif kind == 8 or kind == 9 then
   local keys = waiting[channel]
   local queue = keys and keys[pitch]
   if queue then
    finish_note(queue[queue.first], position)
    queue[queue.first] = nil
    queue.first = queue.first + 1
    if queue.first > queue.last then keys[pitch] = nil end
   end
  elseif kind == 11 and (pitch == 120 or pitch == 123) then
   finish_channel(channel, position)
  end
 end

 for channel in pairs(waiting) do finish_channel(channel, math.huge) end
 for _, notes in pairs(output) do
  table.sort(notes, function(a, b)
   if a.first ~= b.first then return a.first < b.first end
   if a.channel ~= b.channel then return a.channel < b.channel end
   if a.pitch ~= b.pitch then return a.pitch < b.pitch end
   return a.last < b.last
  end)
 end
 return output
end
