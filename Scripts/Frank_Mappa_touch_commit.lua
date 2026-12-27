-- Offline transaction for a single unpooled MIDI item per destination.
-- Capture and monitoring must be verified separately before using this in the helper.
return function(r, plan, item_safe)
 return function(project, authorized, jobs, mode)
  assert(project == r.EnumProjects(-1, "") and r.GetPlayStateEx(project) == 0,
   "Touch Replace can commit only in its stopped project.")

  mode = mode or "touch"
  assert(mode == "touch" or mode == "overdub", "Unknown recording mode.")
  local pools, item_pools, targets, prepared = {}, {}, {}, {}
  for i = 0, r.CountMediaItems(project) - 1 do
   local item = r.GetMediaItem(project, i)
   local ok, chunk = r.GetItemStateChunk(item, "", false)
   assert(ok, "Unable to inspect project items for pooled MIDI sources.")
   for id in chunk:gmatch("\n%s*POOLEDEVTS%s+({[^}]+})") do
    pools[id] = (pools[id] or 0) + 1
    item_pools[item] = id
   end
  end

  for _, job in ipairs(jobs) do
   assert(r.ValidatePtr2(project, job.item, "MediaItem*"), "Punch item is missing.")
   local track = r.GetMediaItemTrack(job.item)
   assert(authorized[track] and not targets[track], "Punch requires one item per authorized track.")
   targets[track] = true
   local take = r.GetActiveTake(job.item)
   assert(take and r.TakeIsMIDI(take) and r.CountTakes(job.item) == 1, "Expected a single MIDI take.")
   assert(r.GetMediaItemInfo_Value(job.item, "C_LOCK") == 0, "Punch item is locked.")
   assert(item_safe and item_safe(r,job.item,take) or r.GetMediaItemInfo_Value(job.item,"B_LOOPSRC")==0,
    "Punch item contains repeated source MIDI.")
   local id = item_pools[job.item]
   assert(id and pools[id] == 1, "Punch requires an unpooled MIDI source.")
   local first = r.GetMediaItemInfo_Value(job.item, "D_POSITION")
   local last = first + r.GetMediaItemInfo_Value(job.item, "D_LENGTH")
   local inputs = job.replacements
   local intervals = {}
   for _, punch in ipairs(job.punches) do
    assert(punch[1] >= first and punch[2] <= last,
     "Punch boundary falls outside the original item.")
    intervals[#intervals + 1] = {
     r.MIDI_GetPPQPosFromProjTime(take, punch[1]), r.MIDI_GetPPQPosFromProjTime(take, punch[2])
    }
   end
   local note_intervals = {}
   for _, note in ipairs(inputs) do
    local matched
    for i, punch in ipairs(job.punches) do
     if note.first >= punch[1] and note.last <= punch[2] then matched = i; break end
    end
    assert(matched and note.last > note.first, "Replacement note falls outside its punch.")
    note_intervals[matched] = intervals[matched]
   end
   local confirmed = {}
   for i = 1, #intervals do
    if note_intervals[i] then confirmed[#confirmed + 1] = note_intervals[i] end
   end
   if #confirmed > 0 then
    local ok, raw = r.MIDI_GetAllEvts(take, "")
    assert(ok, "Could not back up the original MIDI events.")
    local _, count = r.MIDI_CountEvts(take)
    local original = {}
    for i = 0, count - 1 do
     local got_note, selected, muted, a, b, channel, pitch, velocity = r.MIDI_GetNote(take, i)
     assert(got_note, "Could not read original note.")
     original[#original + 1] = {
      selected = selected, muted = muted, first = a, last = b, channel = channel, pitch = pitch, velocity = velocity
     }
    end
    prepared[#prepared + 1] = {take = take, raw = raw, edits = mode == "touch" and plan(original, confirmed) or {}, replacements = inputs}
   end
  end

  if #prepared == 0 then return 0 end
  r.Undo_BeginBlock2(project)
  local changed = {}
  local ok, err = pcall(function()
   for _, entry in ipairs(prepared) do
    local take = entry.take
    changed[#changed + 1] = entry
    r.MIDI_DisableSort(take)
    for i = #entry.edits, 1, -1 do
     assert(r.MIDI_DeleteNote(take, entry.edits[i].index - 1), "Could not remove the punched note.")
    end
    local function insert(note, first, last)
     assert(r.MIDI_InsertNote(take, note.selected or false, note.muted or false, first, last,
      note.channel, note.pitch, note.velocity, true), "Could not write the punch MIDI.")
    end
    for _, edit in ipairs(entry.edits) do
     for _, note in ipairs(edit.fragments) do insert(note, note.first, note.last) end
    end
    for _, note in ipairs(entry.replacements) do
     insert(note, r.MIDI_GetPPQPosFromProjTime(take, note.first), r.MIDI_GetPPQPosFromProjTime(take, note.last))
    end
    r.MIDI_Sort(take)
   end
  end)
  if not ok then
   for _, entry in ipairs(changed) do
    r.MIDI_SetAllEvts(entry.take, entry.raw)
    r.MIDI_Sort(entry.take)
   end
  end
  r.Undo_EndBlock2(project, mode == "touch" and "Frank Mappa Touch Replace" or "Frank Mappa Overdub", 4)
  r.UpdateArrange()
  if not ok then error(err, 0) end
  return #prepared
 end
end
