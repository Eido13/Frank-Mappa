-- Pure note subtraction. The caller must provide one authorized destination's
-- confirmed intervals and original notes. Nothing here edits a take in place.
return function(notes, intervals)
 local last = -math.huge
 for _, interval in ipairs(intervals) do
  local first, stop = interval[1], interval[2]
  assert(first >= last and stop > first, "Expected ordered, disjoint punch intervals.")
  last = stop
 end

 local function fragment(note, first, stop)
  local copy = {}
  for key, value in pairs(note) do copy[key] = value end
  copy.first, copy.last = first, stop
  return copy
 end

 local edits = {}
 for index, note in ipairs(notes) do
  local cursor = note.first
  local fragments
  for _, interval in ipairs(intervals) do
   if interval[1] >= note.last then break end
   if interval[2] > cursor then
    fragments = fragments or {}
    if interval[1] > cursor then
     fragments[#fragments + 1] = fragment(note, cursor, interval[1])
    end
    cursor = interval[2]
    if cursor >= note.last then break end
   end
  end
  if fragments then
   if cursor < note.last then
    fragments[#fragments + 1] = fragment(note, cursor, note.last)
   end
   edits[#edits + 1] = {index = index, fragments = fragments}
  end
 end
 return edits
end
