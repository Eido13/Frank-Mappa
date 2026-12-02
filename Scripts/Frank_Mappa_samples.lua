-- Frank Mappa 5.7.4. The active project owns one bank of six stereo decks.
return function(r)
 -- Shared memory starts above the MIDI performance-capture buffer (ends at 929999).
 local deck_key="P_EXT:FrankMappaSampleDeck"
 local path_key="P_EXT:FrankMappaSamplePath"
 local relative_key="P_EXT:FrankMappaSampleRelative"
 local effect="Frank_Mappa_Samples_from_Hell.jsfx"
 local function track_data(track,key,value)
  local _,current=r.GetSetMediaTrackInfo_String(track,key,value or "",value~=nil)
  return current
 end
 local function decks(include_inactive)
  local bank={}
  for i=0,r.CountTracks(0)-1 do
   local track=r.GetTrack(0,i)
   local number=tonumber(track_data(track,deck_key))
   if number and number%1==0 and number>=1 and number<=6 and not bank[number] then
    for fx=0,r.TrackFX_GetCount(track)-1 do
     local _,ident=r.TrackFX_GetNamedConfigParm(track,fx,"fx_ident")
     local _,original=r.TrackFX_GetNamedConfigParm(track,fx,"original_name")
     if ((ident or ""):find(effect,1,true) or original=="Samples from Hell (deck FX)"
       or original=="Frank Mappa - Samples from Hell")
       and (include_inactive or (r.TrackFX_GetEnabled(track,fx) and not r.TrackFX_GetOffline(track,fx))) then
      bank[number]={track=track,fx=fx}
      break
     end
    end
   end
  end
  return bank
 end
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
    track_data(track,"P_NAME",("Samples from Hell %02d"):format(number))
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
 local master=100
 local bank={}
 local pending
 local sequence=math.floor(r.time_precise()*1000)%8000000
 local last_command=r.gmem_read(1000001)
 local next_poll=0
 r.gmem_write(1000000,0)
 r.gmem_write(1000100,0)
 r.atexit(function() r.gmem_write(1000000,0);r.gmem_write(1000100,0) end)

 local function parameter(deck,number)
  return r.TrackFX_GetParam(deck.track,deck.fx,number-1)
 end
 local function set(deck,number,value)
  return r.TrackFX_SetParam(deck.track,deck.fx,number-1,value)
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
 local function request_load(deck,path,automatic)
  if #path>4095 then alert("Choose a sample with a shorter file path."); return end
  sequence=sequence%8000000+1
  r.gmem_write(1000101,#path)
  r.gmem_write(1000102,0)
  for i=1,#path do r.gmem_write(1009999+i,path:byte(i)) end
  if not set(deck,33,sequence) then alert("Could not send the sample to the deck FX.");return end
  pending={track=deck.track,path=path,automatic=automatic,deadline=r.time_precise()+3}
  r.gmem_write(1000100,sequence)
 end
 local function load(deck)
  if pending then return end
  if r.GetPlayState()~=0 then alert("Stop REAPER before loading or replacing a sample."); return end
  local start=media_root()
  local relative=track_data(deck.track,relative_key)
  if relative~="" and exists(start..sep..relative) then start=start..sep..relative
  else start=start..sep end
  local last=r.GetExtState("FrankMappaSamples","BrowseFolder")
  local folder=last~="" and io.open(last..".","r")
  if folder then folder:close();start=last end
  local ok,path=r.GetUserFileNameForRead(start,"Load or relink sample","")
  if not ok then return end
  local chosen_folder=path:match("^(.*"..sep..")")
  if chosen_folder then r.SetExtState("FrankMappaSamples","BrowseFolder",chosen_folder,true) end
  if project~=r.EnumProjects(-1,"") or not r.ValidatePtr2(project,deck.track,"MediaTrack*")
    or r.GetPlayState()~=0 then return end
  request_load(deck,path,false)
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
 local function reset_performance_effects(deck)
  for _,param in ipairs(performance_effects) do
   if parameter(deck,param)~=0 then set(deck,param,0) end
  end
 end
 local function playback(deck, playing)
  local token=math.abs(parameter(deck,38))%8000000+1
  set(deck,38,playing and -token or token)
  set(deck,1,playing and 1 or 0)
 end
 local function command(op,arg,value)
  if not arg or arg%1~=0 then return end
  if op==22 then
   if arg==0 then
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
   if param==34 then load(deck)
   elseif param==35 then r.TrackFX_Show(deck.track,deck.fx,3)
   elseif param==36 then playback(deck,true)
   elseif param==37 then playback(deck,false)
   elseif param==39 then
    r.Undo_BeginBlock2(project)
    for effect_param,default in pairs(effect_defaults) do
     if parameter(deck,effect_param)~=default then set(deck,effect_param,default) end
    end
    r.Undo_EndBlock2(project,"Samples from Hell: reset deck effects",2)
   elseif param==12 then set(deck,12,parameter(deck,12)>0 and 0 or 55)
   elseif param==6 then set(deck,6,parameter(deck,6)>0 and 0 or 65)
   elseif switches[param] then set(deck,param,(math.floor(parameter(deck,param))+1)%switches[param]) end
  elseif (op==17 and number==selected or op==21 and param==7) and increments[param] and value and value%1==0 and math.abs(value)<=100 then
   local current,min,max=parameter(deck,param)
   set(deck,param,math.max(min,math.min(max,current+value*increments[param])))
  end
 end
 local function tick()
  local now=r.time_precise()
  if now<next_poll then return end
  next_poll=now+0.04
  local active=r.EnumProjects(-1,"")
  if active~=project then
   project=active;selected=1;pending=nil;relinked={}
   local _,stored=r.GetProjExtState(project,"FrankMappaSamples","MasterVolume")
   master=math.max(0,math.min(100,tonumber(stored) or 100))
   r.gmem_write(1000007,r.gmem_read(1000007)+1)
   r.gmem_write(1000100,0)
  end
  bank=decks()
  if pending then
   local response=r.gmem_read(1000102)
   if response~=0 or now>=pending.deadline then
    local request=pending
    pending=nil
    r.gmem_write(1000100,0)
    if response==1 and r.ValidatePtr2(project,request.track,"MediaTrack*") then
     track_data(request.track,path_key,request.path)
     local prefix=media_root()..sep
     local relative=request.path:sub(1,#prefix)==prefix and request.path:sub(#prefix+1) or ""
     track_data(request.track,relative_key,relative)
     r.Undo_OnStateChangeEx2(project,"Samples from Hell: assign sample",-1,-1)
     r.MarkProjectDirty(project)
    elseif response~=1 and not request.automatic then
     alert(({[-1]="Could not open the sample file.",[-2]="Choose a supported mono or stereo audio file.",
      [-3]="Sample exceeds the deck buffer. Export a shorter excerpt in REAPER."})[response]
      or "The deck did not respond. Check that the FX is online and REAPER audio is running.")
    end
   end
  end
  local revision=r.gmem_read(1000001)
  if revision~=last_command then
   last_command=revision
   command(r.gmem_read(1000002),r.gmem_read(1000003),r.gmem_read(1000004))
  end
  if not pending and r.GetPlayState()==0 then
   for _,deck in pairs(bank) do
    local relative=track_data(deck.track,relative_key)
    local path=track_data(deck.track,path_key)
    local relocated=media_root()..sep..relative
    if relative~="" and path~=relocated and not relinked[deck.track] and not exists(path) and exists(relocated) then
     relinked[deck.track]=true
     request_load(deck,relocated,true)
     break
    end
   end
  end
  local mask,solos=0,false
  for number,deck in pairs(bank) do
   mask=mask|(1<<(number-1))
   solos=solos or parameter(deck,31)>0.5
  end
  if not bank[selected] then
   selected=0
   for i=1,6 do if bank[i] then selected=i;break end end
  end
  for number=1,6 do
   local deck=bank[number]
   r.gmem_write(1000050+number,deck and parameter(deck,7) or 0)
   r.gmem_write(1000060+number,deck and parameter(deck,1) or 0)
   if deck then
    if parameter(deck,37)~=master then set(deck,37,master) end
    local suppression=solos and parameter(deck,31)<0.5 and 1 or 0
    if parameter(deck,32)~=suppression then set(deck,32,suppression) end
   end
  end
  r.gmem_write(1000067,master)
  r.gmem_write(1000000,mask)
  r.gmem_write(1000005,selected)
  local deck=bank[selected]
  for i=1,36 do
   if i~=32 and i~=33 then r.gmem_write(1000010+i,deck and parameter(deck,i) or 0) end
  end
  local name=deck and track_data(deck.track,path_key):match("[^/\\]+$") or ""
  for i=1,math.min(126,#name) do r.gmem_write(1000200+i,name:byte(i)) end
  r.gmem_write(1000201+math.min(126,#name),0)
 end
 return {create=create,tick=tick,command=command}
end
