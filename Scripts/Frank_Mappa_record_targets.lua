-- Resolve the active Mappa destinations from project routing and deck ownership.
return function(r, sample_decks)
 local project, signature
 local revision = math.floor(r.time_precise() * 1000)

 local function inventory(source)
  local active = r.EnumProjects(-1, "")
  local tracks, identities, names, arms, ambiguous = {}, {}, {}, {}, {}
  if source then
   local decks, duplicates = sample_decks(true)
   local is_deck = {}
   for deck, entry in pairs(decks) do
    if entry.track ~= source then
     if duplicates[deck] then ambiguous[16 + deck] = true
     else tracks[16 + deck] = entry.track end
     is_deck[entry.track] = true
    end
   end
   for index = 0, r.GetTrackNumSends(source, 0) - 1 do
    local dest = r.GetTrackSendInfo_Value(source, 0, index, "P_DESTTRACK")
    local channel = math.floor(r.GetTrackSendInfo_Value(source, 0, index, "I_MIDIFLAGS")) & 31
    if dest and dest ~= source and not is_deck[dest] and channel >= 1 and channel <= 16
     and r.GetTrackSendInfo_Value(source, 0, index, "I_SRCCHAN") == -1 then
     if tracks[channel] and tracks[channel] ~= dest then ambiguous[channel] = true end
     tracks[channel] = dest
    end
   end
   for channel in pairs(ambiguous) do tracks[channel] = nil end
  end
  for slot = 1, 22 do
   local track = tracks[slot]
   if track then
    local _, name = r.GetTrackName(track, "")
    names[slot] = (name or ""):gsub("[%c]", " ")
    identities[slot] = r.GetTrackGUID(track)
    arms[slot] = math.floor(r.GetMediaTrackInfo_Value(track, "I_RECARM"))
   else
    identities[slot], names[slot], arms[slot] = "", "", ambiguous[slot] and -2 or -1
   end
  end
  local current = (source and r.GetTrackGUID(source) or "") .. table.concat(identities, "|")
  if active ~= project or current ~= signature then
   project, signature = active, current
   revision = revision + 1
  end
  return tracks, names, arms, revision
 end

 local function change(source, slot, expected_revision)
  if r.GetPlayState() & 4 ~= 0 then return end
  if not slot or slot % 1 ~= 0 or slot < 0 or slot > 23 then return end
  local tracks, _, arms, actual_revision = inventory(source)
  if expected_revision ~= actual_revision then return end
  local selected = tracks[slot]
  if slot ~= 0 and slot ~= 23 and not selected then return end
  local arm = (slot == 23 or (selected and arms[slot] == 0)) and 1 or 0
  local changed = {}
  for _, track in pairs(tracks) do
   if not changed[track] and (slot == 0 or slot == 23 or track == selected) then
    changed[track] = true
    r.SetMediaTrackInfo_Value(track, "B_AUTO_RECARM", 0)
    r.SetMediaTrackInfo_Value(track, "I_RECARM", arm)
   end
  end
  r.UpdateArrange()
 end

 return inventory, change
end
