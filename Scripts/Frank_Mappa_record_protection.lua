return function(r)
 local guard={mode=1}
 local pass,replacement
 local layer_action

 function guard.overlaps(track,first,last)
  for i=0,r.CountTrackMediaItems(track)-1 do
   local item=r.GetTrackMediaItem(track,i)
   local start=r.GetMediaItemInfo_Value(item,"D_POSITION")
   local length=r.GetMediaItemInfo_Value(item,"D_LENGTH")
   if length>0 and start<last and start+length>first then return true end
  end
  return false
 end

 function guard.allowed(track,first,last)
  return last>first and (guard.mode==2 or not guard.overlaps(track,first,last))
 end

 function guard.report(tracks)
  local names={}
  for track in pairs(tracks) do
   local _,name=r.GetTrackName(track,"")
   names[#names+1]=name
  end
  table.sort(names)
  if #names>0 then
   r.ShowMessageBox(table.concat(names,"\n"),"Frank Mappa — skipped recording destinations",0)
  end
 end

 function guard.restore()
  if not pass then return end
  for track,settings in pairs(pass.settings) do
   if r.ValidatePtr2(pass.project,track,"MediaTrack*") then
    for key,value in pairs(settings) do r.SetMediaTrackInfo_Value(track,key,value) end
   end
  end
  pass=nil
 end

 local function native_layers_enabled()
  if layer_action==nil then
   layer_action=0
   local section=r.SectionFromUniqueID(0)
   local label=r.LocalizeString("Options: New recording adds media items in layers","actions",0)
   local index=0
   while true do
    local id,name=r.kbd_enumerateActions(section,index)
    if not id or id==0 then break end
    if name==label or name=="Options: New recording adds media items in layers" then
     layer_action=id
     break
    end
    index=index+1
   end
  end
  return layer_action~=0 and r.GetToggleCommandState(layer_action)==1
 end

 function guard.begin(scope,position)
  if pass then error("Stop the previous guarded recording first.") end
  if guard.mode==3 then error("Replace applies to Looper Export. Select Protect or Overdub to record.") end
  local project=r.EnumProjects(-1,"")
  if r.GetToggleCommandState(40253)==1 then
   error("Use normal recording or time selection auto-punch for guarded recording.")
  end
  local first,last=position,math.huge
  if r.GetToggleCommandState(40076)==1 then
   first,last=r.GetSet_LoopTimeRange2(project,false,false,0,0,false)
   if first>=last then error("Make a time selection for auto-punch.") end
  elseif r.GetSetRepeatEx(project,-1)==1 then
   first=0
  end
  local layer=guard.mode==2 and native_layers_enabled()
  local keep,skip={},{}
  pass={project=project,settings={},deadline=r.time_precise()+2}
  local function set(track,key,value)
   local old=r.GetMediaTrackInfo_Value(track,key)
   if old==value then return end
   pass.settings[track]=pass.settings[track] or {}
   pass.settings[track][key]=old
   if not r.SetMediaTrackInfo_Value(track,key,value) then
    guard.restore()
    error("Unable to apply guarded track recording settings.")
   end
  end
  for i=0,r.CountTracks(project)-1 do
   local track=r.GetTrack(project,i)
   set(track,"B_AUTO_RECARM",0)
   if r.GetMediaTrackInfo_Value(track,"I_RECARM")~=0 then
    local mode=r.GetMediaTrackInfo_Value(track,"I_RECMODE")
    local eligible=not scope or scope[track]
    local layer_track=layer and r.GetMediaTrackInfo_Value(track,"I_FREEMODE")==0
    local _,inputName=r.GetTrackName(track)
    local monitorOnly=mode==2 and r.GetMediaTrackInfo_Value(track,"B_MAINSEND")==0 and
     (select(2,r.GetSetMediaTrackInfo_String(track,"P_EXT:FM580_SOURCE","",false))~="" or inputName=="Mappa MIDI - Rea-Sixty" or
      inputName=="Mappa MIDI - MIDI Guitar 3")
    if monitorOnly then
     -- These tracks supply MIDI and have recording disabled. Preserve monitoring.
    elseif eligible and mode~=2 and mode~=8 and (layer_track or not guard.overlaps(track,first,last)) then
     keep[track]=true
     set(track,"I_RECMONITEMS",1)
    else
     set(track,"I_RECARM",0)
     if not scope or scope[track] then skip[track]=true end
    end
   end
  end
  guard.report(skip)
  if not next(keep) then guard.restore() end
  return keep
 end

 function guard.toggle_recording()
  if r.GetPlayState()~=0 then return end
  guard.mode=({2,4,1,1})[guard.mode]
  replacement=nil
  r.gmem_write(1000740,guard.mode)
 end

 function guard.toggle()
  if r.GetPlayState()~=0 then return end
  if guard.mode==2 then
   local project=r.EnumProjects(-1,"")
   local first,last=r.GetSet_LoopTimeRange2(project,false,false,0,0,false)
   if first>=last or r.CountSelectedTracks(project)==0 then
    guard.mode=1
   else
    local text="Replace by exporting one Looper take within the current time selection on the selected, armed destinations? Existing items inside that range will be muted. Items crossing its boundary are protected."
    if r.ShowMessageBox(text,"Frank Mappa — authorize Replace",1)~=1 then return end
    replacement={project=project,first=first,last=last,tracks={}}
    for i=0,r.CountSelectedTracks(project)-1 do replacement.tracks[r.GetSelectedTrack(project,i)]=true end
    guard.mode=3
   end
  else
   guard.mode=guard.mode==1 and 2 or 1
   replacement=nil
  end
  r.gmem_write(1000740,guard.mode)
 end

 function guard.replacement_items(track,first,last)
  local p=replacement
  if not p or p.project~=r.EnumProjects(-1,"") or not p.tracks[track]
    or r.GetMediaTrackInfo_Value(track,"I_SELECTED")==0
    or r.GetMediaTrackInfo_Value(track,"I_FREEMODE")~=0
    or first<p.first-0.0000001 or last>p.last+0.0000001 or first>=last then return end
  local selected_first,selected_last=r.GetSet_LoopTimeRange2(p.project,false,false,0,0,false)
  if selected_first~=p.first or selected_last~=p.last then return end
  local items={}
  for i=0,r.CountTrackMediaItems(track)-1 do
   local item=r.GetTrackMediaItem(track,i)
   local start=r.GetMediaItemInfo_Value(item,"D_POSITION")
   local stop=start+r.GetMediaItemInfo_Value(item,"D_LENGTH")
   if start<last and stop>first and r.GetMediaItemInfo_Value(item,"B_MUTE")==0 then
    if start<first or stop>last or r.GetMediaItemInfo_Value(item,"C_LOCK")~=0 then return end
    items[#items+1]=item
   end
  end
  return items
 end

 function guard.end_replacement()
  if guard.mode==3 then
   guard.mode=1
   replacement=nil
   r.gmem_write(1000740,guard.mode)
  end
 end

 function guard.tick()
  local project=r.EnumProjects(-1,"")
  if pass then
   local state=r.GetPlayStateEx(pass.project)
   if state>=4 then
    pass.started=true
   elseif pass.started or project~=pass.project or r.time_precise()>=pass.deadline then
    guard.restore()
   end
  end
  if guard.project~=project then
   guard.end_replacement()
   guard.mode=1
  elseif r.GetPlayState()%2==0 and guard.playing and guard.mode~=4 then
   guard.end_replacement()
   guard.mode=1
  end
  guard.project=project
  guard.playing=r.GetPlayState()%2==1
  r.gmem_write(1000740,guard.mode)
 end

 return guard
end
