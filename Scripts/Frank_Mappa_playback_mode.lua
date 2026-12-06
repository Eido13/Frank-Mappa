-- Persist the playback choice and original settings on the Mappa control track.
return function(r,sample_decks)
 local key="P_EXT:FrankMappaPrintedPlayback"
 local function snapshot(track)
  if not track then return "" end
  local _,value=r.GetSetMediaTrackInfo_String(track,key,"",false)
  return value or ""
 end
 local function printed(track) return snapshot(track)~="" end
 local function toggle(source)
  if r.GetPlayState()~=0 then return "Stop REAPER before switching playback source." end
  local saved=snapshot(source)
  local entering=saved==""
  local changes,rows={},{}
  local previous={}
  if not entering then
   for label,value in saved:gmatch("([^;\n=]+)=([01])") do previous[label]=tonumber(value) end
  end
  local seen={}
  local function add(label,setter,original,target)
   if seen[label] then return false end
   seen[label]=true
   if entering or previous[label]~=nil then
    changes[#changes+1]={apply=setter,original=original,target=entering and target or previous[label]}
    rows[#rows+1]=label.."="..math.floor(original)
   end
   return true
  end
  for index=0,r.GetTrackNumSends(source,0)-1 do
   local dest=r.GetTrackSendInfo_Value(source,0,index,"P_DESTTRACK")
   local flags=math.floor(r.GetTrackSendInfo_Value(source,0,index,"I_MIDIFLAGS"))
   local ch=flags&31
   if dest and dest~=source and ch>=1 and ch<=16
    and r.GetTrackSendInfo_Value(source,0,index,"I_SRCCHAN")==-1 then
    local label="m:"..r.GetTrackGUID(dest)..":"..flags
    if not add(label,function(value) return r.SetTrackSendInfo_Value(source,0,index,"B_MUTE",value) end,
     r.GetTrackSendInfo_Value(source,0,index,"B_MUTE"),1) then
     return "Resolve duplicate MIDI sends before switching playback source."
    end
   end
  end
  local decks,duplicates=sample_decks(true)
  if next(duplicates) then return "Resolve duplicate sample decks before switching playback source." end
  for _,deck in pairs(decks) do
   if r.TrackFX_GetNumParams(deck.track,deck.fx)<=42 then return "Update the Samples from Hell FX first." end
   local label="a:"..r.TrackFX_GetFXGUID(deck.track,deck.fx)
   local mode=r.TrackFX_GetParam(deck.track,deck.fx,42)
   add(label,function(value) return r.TrackFX_SetParam(deck.track,deck.fx,42,value) end,mode,1)
  end
  if entering and #changes==0 then return "No Mappa destinations found." end
  local project=r.EnumProjects(-1,"")
  r.Undo_BeginBlock2(project)
  local applied=0
  for _,change in ipairs(changes) do
   if not change.apply(change.target) then break end
   applied=applied+1
  end
  local ok
  if applied==#changes then
   local state=entering and table.concat(rows,";") or ""
   r.GetSetMediaTrackInfo_String(source,key,state,true)
   ok=snapshot(source)==state
  end
  if not ok then
   for index=applied,1,-1 do changes[index].apply(changes[index].original) end
  end
  r.Undo_EndBlock2(project,"Mappa playback source",-1)
  r.UpdateArrange()
  if not ok then return "Could not switch Mappa playback source." end
 end
 return printed,toggle
end
