-- Frank Mappa 5.8.0. The active project owns one bank of six stereo decks.
return function(r,write_cue,ghost,find_source)
 ghost=ghost or {can_write=function() return false end}
 -- Shared memory starts above the MIDI performance-capture buffer (ends at 929999).
 local deck_key="P_EXT:FrankMappaSampleDeck"
 local path_key="P_EXT:FrankMappaSamplePath"
 local relative_key="P_EXT:FrankMappaSampleRelative"
 local effect="Frank_Mappa_Samples_from_Hell.jsfx"
 local function track_data(track,key,value)
  local _,current=r.GetSetMediaTrackInfo_String(track,key,value or "",value~=nil)
  return current
 end
 local function set_deck_appearance(track,number)
  track_data(track,"P_NAME",("Deck %d"):format(number))
  r.SetTrackColor(track,r.ColorToNative(255,120,110))
 end
 local function decks(include_inactive)
  local bank,duplicates={},{}
  for i=0,r.CountTracks(0)-1 do
   local track=r.GetTrack(0,i)
   local number=tonumber(track_data(track,deck_key))
   if number and number%1==0 and number>=1 and number<=6 then
    for fx=0,r.TrackFX_GetCount(track)-1 do
     local _,ident=r.TrackFX_GetNamedConfigParm(track,fx,"fx_ident")
     if (ident or ""):find(effect,1,true)
       and (include_inactive or (r.TrackFX_GetEnabled(track,fx) and not r.TrackFX_GetOffline(track,fx))) then
      if bank[number] then duplicates[number]=true
      else bank[number]={track=track,fx=fx} end
      break
     end
    end
   end
  end
  return bank,duplicates
 end
 local _,self_path=r.get_action_context()
 local scripts=self_path:match("^(.*[/\\])")
 local routing=dofile(scripts.."Frank_Mappa_sampler_routing.lua")(r,find_source,decks)
 local function create()
  if (r.GetPlayState()&4)~=0 then return "Stop recording before creating sample decks." end
  local existing=decks(true)
  local created={}
  for i=1,r.CountTracks(0) do
   local number=tonumber(track_data(r.GetTrack(0,i-1),deck_key))
   if number and number%1==0 and number>=1 and number<=6 and not existing[number] then
    return ("Sample deck %d exists. Enable or restore its Samples from Hell FX before building."):format(number)
   end
  end
  for number=1,6 do
   if not existing[number] then
    local index=r.CountTracks(0)
    r.InsertTrackAtIndex(index,true)
    local track=r.GetTrack(0,index)
    if track then created[#created+1]=track end
    local fx=track and r.TrackFX_AddByName(track,"JS: "..effect,false,-1)
    if not fx or fx<0 or r.GetParentTrack(track) then
     for i=#created,1,-1 do r.DeleteTrack(created[i]) end
     return "Could not insert the deck FX on a top-level track. Check the installation and close any open track folder."
    end
    track_data(track,deck_key,tostring(number))
    set_deck_appearance(track,number)
    local settings={I_NCHAN=2,I_RECINPUT=-1,I_RECMODE=1,I_RECMON=1,
     I_RECMONITEMS=0,B_AUTO_RECARM=0,B_MAINSEND=1,I_RECARM=1}
    settings.I_RECMODE_FLAGS=(math.floor(r.GetMediaTrackInfo_Value(track,"I_RECMODE_FLAGS")) & ~3)|2
    for key,value in pairs(settings) do
     if not r.SetMediaTrackInfo_Value(track,key,value) or r.GetMediaTrackInfo_Value(track,key)~=value then
      for i=#created,1,-1 do r.DeleteTrack(created[i]) end
      return "REAPER rejected the stereo output recording configuration."
     end
    end
   end
  end
  r.TrackList_AdjustWindows(false)
  r.UpdateArrange()
 end
 local selected=1
 local project
 local migrated_project
 local master=100
 local initialized_master={}
 local native_capture,armed_inventory
 local position_captures,position_revisions={},{}
 local ghost_triggers,ghost_pass={},nil
 local wave_revisions={}
 for number=1,6 do
  for param=1,36 do
   local slot=1002000+(number-1)*120+(param-1)*3
   wave_revisions[slot]=r.gmem_read(slot)
  end
 end
 local bank={}
 local pending
 local sequence=math.floor(r.time_precise()*1000)%8000000
 local last_command=r.gmem_read(1000001)
 local next_poll,routing_check=0,0
 r.gmem_write(1000000,0)
 r.gmem_write(1000006,0)
 r.gmem_write(1000100,0)
 r.atexit(function() r.gmem_write(1000000,0);r.gmem_write(1000100,0) end)

 local function parameter(deck,number)
  return r.TrackFX_GetParam(deck.track,deck.fx,number-1)
 end
 local function set(deck,number,value)
  return r.TrackFX_SetParam(deck.track,deck.fx,number-1,value)
 end

 local function record_envelope(deck,param,previous,value,discrete)
  local writing_ghost=ghost.can_write(deck.track,deck.fx,param-1)
  if writing_ghost or (r.gmem_read(8)==1 and (r.GetPlayState()&4)~=0) then
   local envelope=r.GetFXEnvelope(deck.track,deck.fx,param-1,false)
   local fresh=not envelope
   envelope=envelope or r.GetFXEnvelope(deck.track,deck.fx,param-1,true)
   if envelope then
    if writing_ghost then ghost.own(deck.track,deck.fx,param-1,envelope) end
    local time=r.GetPlayPosition2()
    local scaling=r.GetEnvelopeScalingMode(envelope)
    local shape=discrete and 1 or 0
    local scaled=r.ScaleToEnvelopeMode(scaling,value)
    if (fresh or r.CountEnvelopePoints(envelope)==0) and time>0 then
     local initial=r.ScaleToEnvelopeMode(scaling,previous)
     local found,at=r.GetEnvelopePoint(envelope,0)
     if found and at==0 then
      r.SetEnvelopePoint(envelope,0,at,initial,1,0,nil,true)
     else
      r.InsertEnvelopePoint(envelope,0,initial,1,0,false,true)
     end
    end
    local index=r.GetEnvelopePointByTime(envelope,time+0.000001)
    local found,at=r.GetEnvelopePoint(envelope,index)
    if found and math.abs(at-time)<=0.000001 then
     r.SetEnvelopePoint(envelope,index,at,scaled,shape,0,nil,true)
    else
     r.InsertEnvelopePoint(envelope,time,scaled,shape,0,false,true)
    end
    r.Envelope_SortPoints(envelope)
    if writing_ghost then r.Undo_OnStateChangeEx2(project,"Samples from Hell Ghost control",2,-1) end
   end
  end
 end
 local function automate(deck,param,value,discrete)
  local previous=parameter(deck,param)
  if previous==value then return end
  record_envelope(deck,param,previous,value,discrete)
  set(deck,param,value)
 end
 local function alert(message)
  r.ShowMessageBox(message,"Samples from Hell",0)
 end
 local sep=package.config:sub(1,1)
 local function media_root()
  return r.GetProjectPathEx(project):gsub("[/\\]+$","")
 end
 local function exists(path)
  return path~="" and r.file_exists(path)
 end
 local storage=dofile(scripts.."Frank_Mappa_media.lua")(r)
 local managed="P_EXT:FrankMappaProjectWav"
 local session,attempts,resave=nil,{},nil
 local function zoneKey(i) return "P_EXT:FrankMappaZone"..i end
 local function getZone(t,i)
  local k,path=track_data(t,zoneKey(i)):match("^(%d+) (.+)$")
  return tonumber(k) or 0,path or ""
 end
 local function request_load(deck,path,automatic,completed,editor_id,slot,key)
  local _,file=r.EnumProjects(-1,"")
  if not automatic then
   local ok,result=pcall(storage.copy,file,path)
   if not ok then alert("Could not copy WAV to project Media. The existing deck is unchanged.\n"..tostring(result));return end
   path=result
  end
  if #path>4095 then alert("Choose a sample with a shorter file path."); return end
  sequence=sequence%8000000+1
  r.gmem_write(1000103,slot or 0); r.gmem_write(1000104,key or 0)
  r.gmem_write(1000101,#path)
  r.gmem_write(1000102,0)
  for i=1,#path do r.gmem_write(1009999+i,path:byte(i)) end
  if not set(deck,33,sequence) then alert("Could not send the sample to the deck FX.");return end
  pending={track=deck.track,path=path,slot=slot,key=key,editor_id=editor_id,automatic=automatic,completed=completed,deadline=r.time_precise()+3}
  r.gmem_write(1000100,sequence)
 end
 local function load(deck,title,completed,slot,key)
  if pending then return end
  if r.GetPlayState()~=0 then alert("Stop REAPER before loading or replacing a sample."); return end
  local start=storage.browse(media_root())
  local ok,path=r.GetUserFileNameForRead(start,title or "Load WAV into selected deck","wav")
  if not ok then return end
  local chosen_folder=path:match("^(.*"..sep..")")
  if chosen_folder then r.SetExtState("FrankMappaSamples","BrowseFolder",chosen_folder,true) end
  if project~=r.EnumProjects(-1,"") or not r.ValidatePtr2(project,deck.track,"MediaTrack*")
    or r.GetPlayState()~=0 then return end
  request_load(deck,path,false,completed,nil,slot,key)
 end
 local relinked={}
 local switches={[1]=2,[9]=3,[10]=2,[11]=3,[28]=2,[31]=2}
 local increments={[2]=0.06,[3]=0.5,[4]=0.5,[5]=2,[6]=2,[7]=0.5,
  [8]=2,[12]=3,[13]=0.5,[14]=0.5,[15]=3,[16]=2,[17]=2,[18]=2,[19]=0.05,
  [20]=1,[21]=1,[22]=5,[23]=2,[24]=3,[25]=1,[26]=1,[27]=2,[29]=2,[30]=2,[34]=2,[35]=1,[36]=5}
 -- Neutral values for effects that use both zero and nonzero defaults.
 local effect_defaults={
  [2]=0,[3]=0,[4]=0,[5]=0,[6]=0,[8]=0,[10]=0,[11]=0,[12]=0,
  [15]=75,[16]=0,[17]=0,[18]=0,[19]=0.35,[20]=16,[21]=1,[22]=0,
  [23]=0,[24]=100,[26]=8,[27]=0,[29]=0,[30]=100,[34]=0,[35]=0,[36]=98,
 }
 -- Speed is stored as an octave offset, so zero is 1x.
 local performance_effects={2,3,4,12,6,23}
 local effect_bypass={[12]=44,[6]=45}
 local effect_defaults_on={[12]=55,[6]=65}
 local function bypass_parameter(deck,param)
  local bypass=effect_bypass[param]
  if bypass then
   local ok,name=r.TrackFX_GetParamName(deck.track,deck.fx,bypass-1,"")
   local expected=param==12 and "Glitch bypass" or "Chaos bypass"
   if ok and name==expected then return bypass end
  end
 end
 local function toggle_effect(deck,param)
  local bypass=bypass_parameter(deck,param)
  local amount=parameter(deck,param)
  if not bypass then
   automate(deck,param,amount>0 and 0 or effect_defaults_on[param],true)
  elseif parameter(deck,bypass)>0 or amount==0 then
   if amount==0 then automate(deck,param,effect_defaults_on[param],true) end
   automate(deck,bypass,0,true)
  else
   automate(deck,bypass,1,true)
  end
 end
 local function reset_performance_effects(deck)
  for param in pairs(effect_bypass) do
   local bypass=bypass_parameter(deck,param)
   if bypass and parameter(deck,bypass)~=0 then set(deck,bypass,0) end
  end
  for _,param in ipairs(performance_effects) do
   if parameter(deck,param)~=0 then set(deck,param,0) end
  end
 end
 local function record_playback(deck,playing)
  local writing_ghost=ghost.can_write(deck.track,deck.fx,40,true)
  if write_cue and (writing_ghost or (r.gmem_read(8)==1 and (r.GetPlayState()&4)~=0)) then
   if writing_ghost then ghost_triggers[deck.track]=true end
   local label=playing and "Samples from Hell: Play" or "Samples from Hell: Stop"
   if not write_cue(r,project,deck.track,r.GetPlayPosition2(),1,playing and 1 or 0,label,deck.fx) then
    alert("REAPER could not write the sample playback cue.")
   end
  end
 end
 local function playback(deck,playing)
  local token=math.abs(parameter(deck,38))%8000000+1
  set(deck,38,playing and -token or token)
  set(deck,1,playing and 1 or 0)
  record_playback(deck,playing)
 end
 local function open_editor()
  local command_id=r.AddRemoveReaScript(true,0,scripts.."Frank_Mappa_sampler_editor.lua",true)
  if not command_id or command_id<=0 then return alert("Sampler editor could not be registered.") end
  if r.time_precise()-r.gmem_read(1016999)>1 then r.Main_OnCommand(command_id,0) end
 end
 local api={}
 local function command(op,arg,value)
  if not arg or arg%1~=0 then return end
  if op==22 then
   if arg==4 then
    local err=routing.toggle()
    if err then alert(err) end
   elseif arg==2 then
    local all_decks=decks(true)
    if not next(all_decks) then return end
    local bypass=0
    for _,deck in pairs(all_decks) do
     if parameter(deck,39)<0.5 then bypass=1;break end
    end
    r.Undo_BeginBlock2(project)
    for _,deck in pairs(all_decks) do
     automate(deck,39,bypass,true)
    end
    r.Undo_EndBlock2(project,"Samples from Hell: global FX bypass",-1)
    r.UpdateArrange()
   elseif arg==3 then
    r.Undo_BeginBlock2(project)
    for number,deck in pairs(bank) do
     for param in pairs(effect_bypass) do
      local bypass=bypass_parameter(deck,param)
      if bypass then automate(deck,bypass,0,true) end
     end
     automate(deck,5,20+number*5,true)
     automate(deck,6,18+number*6,true)
     automate(deck,12,number*4,true)
     automate(deck,23,8,true)
    end
    r.Undo_EndBlock2(project,"Samples from Hell: Samples from Chaos preset",2)
   elseif arg==0 then
    local all_decks=decks(true)
    if not next(all_decks) then return end
    r.Undo_BeginBlock2(project)
    for _,deck in pairs(all_decks) do reset_performance_effects(deck) end
    r.Undo_EndBlock2(project,"Samples from Hell: reset all deck FX",2)
   elseif arg==1 and bank[selected] then
    r.Undo_BeginBlock2(project)
    reset_performance_effects(bank[selected])
    r.Undo_EndBlock2(project,"Samples from Hell: reset selected deck FX",2)
   end
   return
  end
  if op==19 then
   if arg==0 then
    for _,deck in pairs(bank) do playback(deck,false) end
   elseif bank[arg] then playback(bank[arg],false) end
   return
  end
  if op==20 and arg==0 and value and value%1==0 and math.abs(value)<=100 then
   master=math.max(0,math.min(100,master+value))
   for _,deck in pairs(bank) do automate(deck,37,master,false) end
   r.SetProjExtState(project,"FrankMappaSamples","MasterVolume",tostring(master))
   r.MarkProjectDirty(project)
   return
  end
  if op==15 then
   if bank[arg] then selected=arg end
   return
  end
  local number=math.floor(arg/64)
  local param=arg%64
  local deck=bank[number]
  if not deck then return end
  if op==16 then
   if param==34 then if api.show then api.show() else open_editor() end
   elseif param==35 then r.TrackFX_Show(deck.track,deck.fx,3)
   elseif param==36 then playback(deck,true)
   elseif param==37 then playback(deck,false)
   elseif param==40 then automate(deck,8,0,true)
   elseif param==39 then
    r.Undo_BeginBlock2(project)
    for effect_param,default in pairs(effect_defaults) do
     if parameter(deck,effect_param)~=default then set(deck,effect_param,default) end
    end
    for amount in pairs(effect_bypass) do
     local bypass=bypass_parameter(deck,amount)
     if bypass and parameter(deck,bypass)~=0 then set(deck,bypass,0) end
    end
    r.Undo_EndBlock2(project,"Samples from Hell: reset deck effects",2)
   elseif effect_bypass[param] then toggle_effect(deck,param)
   elseif param~=1 and switches[param] then automate(deck,param,(math.floor(parameter(deck,param))+1)%switches[param],true) end
  elseif (op==17 and number==selected or op==21 and (param==7 or param==8)) and increments[param] and value and value%1==0 and math.abs(value)<=100 then
   local current,min,max=parameter(deck,param)
   automate(deck,param,math.max(min,math.min(max,current+value*increments[param])),false)
  end
 end
 local function track_native_audio(active)
  local recording=(r.GetPlayState()&4)~=0
  if native_capture and (not recording or active~=native_capture.project) then
   local capture=native_capture
   native_capture=nil
   for track,before in pairs(capture.tracks) do
    if r.ValidatePtr2(capture.project,track,"MediaTrack*") then
     for i=0,r.CountTrackMediaItems(track)-1 do
      local item=r.GetTrackMediaItem(track,i)
      local take=r.GetActiveTake(item)
      if not before[item] and take and not r.TakeIsMIDI(take) then
       r.GetSetMediaItemInfo_String(item,"P_EXT:FrankMappaSampleRecording","1",true)
      end
     end
    end
   end
  end
  if not recording then
   local revision=r.GetProjectStateChangeCount(active)
   if armed_inventory and armed_inventory.project==active and armed_inventory.revision==revision then return end
   armed_inventory={project=active,revision=revision,tracks={}}
   for _,deck in pairs(bank) do
    local track=deck.track
    if r.GetMediaTrackInfo_Value(track,"I_RECARM")==1 and r.GetMediaTrackInfo_Value(track,"I_RECMODE")==1 then
     local before={}
     armed_inventory.tracks[track]=before
     for i=0,r.CountTrackMediaItems(track)-1 do
      before[r.GetTrackMediaItem(track,i)]=true
     end
    end
   end
  elseif not native_capture and armed_inventory and armed_inventory.project==active then
   native_capture=armed_inventory
  end
 end
 local function flush_positions()
  for track,capture in pairs(position_captures) do
   if r.ValidatePtr2(capture.project,track,"MediaTrack*") then
    local fx=capture.fx
    if r.TrackFX_GetFXGUID(track,fx)~=capture.guid then
     fx=-1
     for index=0,r.TrackFX_GetCount(track)-1 do
      if r.TrackFX_GetFXGUID(track,index)==capture.guid then fx=index;break end
     end
    end
    local env=fx>=0 and r.GetFXEnvelope(track,fx,41,false)
    local fresh=not env
    if capture.ghost and not fresh then env=nil
    else env=env or (fx>=0 and r.GetFXEnvelope(track,fx,41,true)) end
    if env then
     if fresh then
      r.DeleteEnvelopePointRange(env,-1,0.000001)
      r.InsertEnvelopePoint(env,0,0,1,0,false,true)
     end
     for _,run in ipairs(capture.runs) do
      r.DeleteEnvelopePointRange(env,run[1].time-0.000001,run[#run].time+0.000001)
      for i,point in ipairs(run) do
       local next_point=run[i+1]
       local smooth=next_point and math.abs(point.value)>=1 and math.abs(next_point.value)>=1 and point.value*next_point.value>0 and math.abs(point.value-next_point.value)<0.15
       r.InsertEnvelopePoint(env,point.time,point.value,smooth and 0 or 1,0,false,true)
      end
     end
     r.Envelope_SortPoints(env)
     if capture.ghost then r.Undo_OnStateChangeEx2(capture.project,"Samples from Hell Ghost source position",2,-1) end
     r.MarkProjectDirty(capture.project)
    end
   end
  end
  position_captures={}
  position_revisions={}
 end
 r.atexit(flush_positions)
 local function record_position(deck,number)
  local slot=1002800+4*(number-1)
  local revision=r.gmem_read(slot)
  if revision==position_revisions[number] then return end
  position_revisions[number]=revision
  if r.gmem_read(slot+3)~=r.GetMediaTrackInfo_Value(deck.track,"IP_TRACKNUMBER")-1 then return end
  local time=r.gmem_read(slot+1)
  local value=r.gmem_read(slot+2)
  if time<0 then return end
  local capture=position_captures[deck.track]
  if not capture then
   if value==0 then return end
   capture={project=project,fx=deck.fx,guid=r.TrackFX_GetFXGUID(deck.track,deck.fx),runs={},points=0,ghost=ghost.active}
   position_captures[deck.track]=capture
  end
  if capture.points>=100000 then return end
  local run=capture.runs[#capture.runs]
  local previous=run and run[#run]
  if previous and previous.value==0.5 and value==0 then return end
  if not previous or time<previous.time or time-previous.time>0.2 then
   run={}
   capture.runs[#capture.runs+1]=run
  end
  run[#run+1]={time=time,value=value==0 and 0.5 or value}
  capture.points=capture.points+1
 end
 local function tick()
  local now=r.time_precise()
  if now<next_poll then return end
  next_poll=now+0.04
  local active,file=r.EnumProjects(-1,"")
  if active~=project or session~=file then
   resave=nil
   if active==project and session~=nil and file~="" and r.IsProjectDirty(active)==0 then
    resave={revision=r.GetProjectStateChangeCount(active)}
   end
   session,attempts=file,{}
  end
  if resave and r.GetProjectStateChangeCount(active)~=resave.revision then resave=nil end
  if active~=project then
   flush_positions()
   project=active;selected=1;pending=nil;relinked={};initialized_master={}
   local _,stored=r.GetProjExtState(project,"FrankMappaSamples","MasterVolume")
   master=math.max(0,math.min(100,tonumber(stored) or 100))
   r.gmem_write(1000007,r.gmem_read(1000007)+1)
   r.gmem_write(1000100,0)
  end
  if migrated_project~=active and r.GetPlayState()==0 then
   migrated_project=active
   local existing=decks(true)
   local changed=false
   for number,deck in pairs(existing) do
    if track_data(deck.track,"P_NAME")==("Samples from Hell %02d"):format(number) then
     if not changed then r.Undo_BeginBlock2(active); changed=true end
     set_deck_appearance(deck.track,number)
    end
   end
   if changed then
    r.TrackList_AdjustWindows(false)
    r.UpdateArrange()
    r.Undo_EndBlock2(active,"Rename and color sample deck tracks",1)
   end
  end
  bank=decks()
  track_native_audio(active)
  local capturing=r.gmem_read(8)==1 and (r.GetPlayState()&4)~=0
  if ghost_pass~=ghost.pass then
   ghost_pass=ghost.pass
   ghost_triggers={}
  end
  if not capturing and not ghost.active and next(position_captures) then flush_positions() end
  if pending then
   local response=r.gmem_read(1000102)
   if response~=0 or now>=pending.deadline then
    local request=pending
    pending=nil
    r.gmem_write(1000100,0)
    if response==1 and r.ValidatePtr2(project,request.track,"MediaTrack*") then
     r.gmem_write(1000103,0)
     if request.slot then
      track_data(request.track,zoneKey(request.slot),request.key>0 and (request.key.." "..request.path) or "")
     else
     track_data(request.track,path_key,request.path)
     local prefix=media_root()..sep
     local relative=request.path:sub(1,#prefix)==prefix and request.path:sub(#prefix+1) or ""
     track_data(request.track,relative_key,relative)
     end
     if not request.automatic then
      if not request.slot then track_data(request.track,managed,"1") end
      if request.editor_id then r.gmem_write(1017004,request.editor_id) end
     end
     if request.completed then request.completed(request.track) end
     r.Undo_OnStateChangeEx2(project,"Samples from Hell: assign sample",-1,-1)
     r.MarkProjectDirty(project)
     if request.automatic and resave then
      resave.changed=true
      resave.revision=r.GetProjectStateChangeCount(active)
     end
    elseif response~=1 and request.automatic then
     resave=nil;alert("Project sample reload failed. Keep the source file available.")
    elseif response~=1 and not request.automatic then
     alert(({[-1]="Could not open the sample file.",[-2]="Choose a supported mono or stereo audio file.",
      [-3]="Sample exceeds the deck buffer. Export a shorter excerpt in REAPER."})[response]
      or "The deck did not respond. Check that the FX is online and REAPER audio is running.")
    end
   end
  end
  local editor_request=r.gmem_read(1017000)
  if editor_request>0 then
   local editor_deck=bank[r.gmem_read(1017001)]
   local length=math.floor(r.gmem_read(1017002))
   local editor_revision=r.gmem_read(1017003)
   local path={}
   if editor_revision==r.gmem_read(1000007) and editor_deck and not pending and r.GetPlayState()==0 and length>0 and length<=4095 then
    for i=1,length do path[i]=string.char(r.gmem_read(1017015+i)&255) end
    local file=table.concat(path)
    if file:lower():match("%.wav$") then request_load(editor_deck,file,false,nil,editor_request) end
   end
   r.gmem_write(1017000,0)
  end
  local revision=r.gmem_read(1000001)
  if revision~=last_command then
   last_command=revision
   command(r.gmem_read(1000002),r.gmem_read(1000003),r.gmem_read(1000004))
  end
  if not pending and r.GetPlayState()==0 and file~="" and session==file then
   local dir=storage.folder(file)
   for _,deck in pairs(bank) do
    local t=deck.track
    if dir and attempts[tostring(t).."zones"]~=true then
     local done=true
     for i=1,16 do
      local k,src=getZone(t,i)
      if k>0 and src:sub(1,#dir)~=dir and attempts[tostring(t).."/"..i]~=src then
       attempts[tostring(t).."/"..i]=src
       local sibling=dir..(src:match("[^/\\]+$") or "")
       local ok,dest=pcall(storage.copy,file,not exists(src) and exists(sibling) and sibling or src)
       if ok then
        request_load(deck,dest,true,nil,nil,i,k)
        if pending and resave then resave.revision=r.GetProjectStateChangeCount(active) end
        done=false;break
       else alert("Could not collect key sample. Original link kept.\n"..tostring(dest)) end
      end
     end
     if done then attempts[tostring(t).."zones"]=true end
     if pending then break end
    end
    local path=track_data(t,path_key)
    local relative=track_data(t,relative_key)
    local relocated=media_root()..sep..relative
    if path~="" and attempts[t]~=path and dir and track_data(t,managed)=="1" and path:sub(1,#dir)~=dir then
     attempts[t]=path
     local sibling=dir..(path:match("[^/\\]+$") or "")
     local target
     if not exists(path) and exists(sibling) then target=sibling
     else
      local ok,result=pcall(storage.copy,file,path)
      if ok then target=result else alert("Could not collect sample in project Media. Original link kept.\n"..tostring(result)) end
     end
     if target and target~=path then
      request_load(deck,target,true)
      if pending and resave then resave.revision=r.GetProjectStateChangeCount(active) end
      break
     end
    elseif relative~="" and path~=relocated and not relinked[t] and not exists(path) and exists(relocated) then
     relinked[t]=true
     request_load(deck,relocated,true)
     break
    end
   end
   if not pending and resave then
    local done=resave
    resave=nil
    if done.changed and done.revision==r.GetProjectStateChangeCount(active) then r.Main_SaveProject(active,false) end
   end
  end
  local mask,solos,bypassed,deck_count=0,false,0,0
  for number,deck in pairs(bank) do
   mask=mask|(1<<(number-1))
   solos=solos or parameter(deck,31)>0.5
   deck_count=deck_count+1
   bypassed=bypassed+(parameter(deck,39)>=0.5 and 1 or 0)
  end
  if not bank[selected] then
   selected=0
   for i=1,6 do if bank[i] then selected=i;break end end
  end
  for number=1,6 do
   local deck=bank[number]
   r.gmem_write(1000050+number,deck and parameter(deck,7) or 0)
   r.gmem_write(1000060+number,deck and parameter(deck,1) or 0)
   r.gmem_write(1000070+number,deck and parameter(deck,8) or 0)
   r.gmem_write(1000080+number,deck and parameter(deck,28) or 0)
   if deck then
    if parameter(deck,40)~=number then set(deck,40,number) end
    if capturing or (ghost_triggers[deck.track] and ghost.can_write(deck.track,deck.fx,41,true)) then
     record_position(deck,number)
    end
    for param=1,36 do
      local slot=1002000+(number-1)*120+(param-1)*3
      local revision=r.gmem_read(slot)
      if revision~=wave_revisions[slot] then
       wave_revisions[slot]=revision
       local value=r.gmem_read(slot+2)
       if capturing or ghost.active then
        if param==1 then record_playback(deck,value>0)
        else record_envelope(deck,param,r.gmem_read(slot+1),value,switches[param]~=nil) end
       end
      end
    end
    if not initialized_master[deck.track] then
     initialized_master[deck.track]=true
     if not r.GetFXEnvelope(deck.track,deck.fx,36,false) and parameter(deck,37)~=master then
      set(deck,37,master)
     end
    end
    local suppression=solos and parameter(deck,31)<0.5 and 1 or 0
    if parameter(deck,32)~=suppression then set(deck,32,suppression) end
   end
  end
  for number=1,6 do
   if bank[number] then master=parameter(bank[number],37);break end
  end
  r.gmem_write(1000067,master)
  r.gmem_write(1000000,mask)
  r.gmem_write(1000005,selected)
  if now>=(routing_check or 0) then
   routing_check=now+0.25
   local ok,source,fx=pcall(find_source)
   r.gmem_write(1000049,ok and routing.mode(source,fx) or 0)
  end
  r.gmem_write(1000006,bypassed==0 and 0 or (bypassed==deck_count and 1 or 2))
  local deck=bank[selected]
  for i=1,36 do
   if i~=32 and i~=33 then r.gmem_write(1000010+i,deck and parameter(deck,i) or 0) end
  end
  for _,param in ipairs({12,6}) do
   local bypass=deck and bypass_parameter(deck,param)
   r.gmem_write(param==12 and 1000047 or 1000048,bypass and parameter(deck,bypass) or 0)
  end
  local name=deck and track_data(deck.track,path_key):match("[^/\\]+$") or ""
  for i=1,math.min(126,#name) do r.gmem_write(1000200+i,name:byte(i)) end
  r.gmem_write(1000201+math.min(126,#name),0)
 end
 api.create,api.tick,api.command,api.decks,api.routing=create,tick,command,decks,routing
 api.zone=getZone
 api.clearZone=function(deck,i,cb)
  if pending or r.GetPlayState()~=0 then return end
  request_load(deck,"",true,cb,nil,i,0)
 end
 api.adjust,api.browse,api.editor=automate,load,open_editor
 return api
end
