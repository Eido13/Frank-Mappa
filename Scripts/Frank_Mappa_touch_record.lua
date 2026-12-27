-- Guarded Matrix MIDI recording. Routing changes exist only for the pass.
return function(r, dir)
 local journal = dofile(dir.."Frank_Mappa_touch_intervals.lua")
 local capture = dofile(dir.."Frank_Mappa_touch_capture.lua")
 local item_safe=dofile(dir.."Frank_Mappa_touch_item.lua")
 local commit = dofile(dir.."Frank_Mappa_touch_commit.lua")(r,dofile(dir.."Frank_Mappa_touch_edits.lua"),item_safe)
 local pass
 local recorder = {}

 local function cleanup(p)
  r.gmem_write(1100200,0)
  r.gmem_write(1100020,0)
  for i=1,16 do r.gmem_write(1100000+i,0) end
  r.gmem_write(36,2)
  r.gmem_write(30,r.gmem_read(30)+1)
  for i=#p.restore,1,-1 do pcall(p.restore[i]) end
 end

 function recorder.abort()
  local p=pass
  pass=nil
  if p then cleanup(p) end
 end

 function recorder.active()
  return pass~=nil
 end

 function recorder.manual(down)
  if not pass or not pass.started or r.GetPlayState()&4==0 then return end
  pass.manual=down
 end

 local function configure(p, source)
  local function set(track,key,value)
   local old=r.GetMediaTrackInfo_Value(track,key)
   if old==value then return end
   p.restore[#p.restore+1]=function()
    if r.ValidatePtr2(p.project,track,"MediaTrack*") then r.SetMediaTrackInfo_Value(track,key,old) end
   end
   assert(r.SetMediaTrackInfo_Value(track,key,value),"Could not configure "..key)
  end
  local function effect(track,name,rec,slot)
   assert(r.TrackFX_AddByName(track,name,rec,0)<0,"Remove the test monitoring FX before starting a guarded pass.")
   local index=r.TrackFX_AddByName(track,name,rec,-1000)
   assert(index>=0,"Missing "..name)
   if rec then index=index|0x1000000 end

   local guid=r.TrackFX_GetFXGUID(track,index)
   p.restore[#p.restore+1]=function()
    if not r.ValidatePtr2(p.project,track,"MediaTrack*") then return end
    local count=rec and r.TrackFX_GetRecCount(track) or r.TrackFX_GetCount(track)
    for i=0,count-1 do
     local candidate=rec and (i|0x1000000) or i
     if r.TrackFX_GetFXGUID(track,candidate)==guid then r.TrackFX_Delete(track,candidate);break end
    end
   end
   if slot then assert(r.TrackFX_SetParam(track,index,0,slot)) end
  end
  local detector=source
  if p.detector_input then
   local index=r.CountTracks(p.project)
   r.InsertTrackAtIndex(index,false)
   detector=assert(r.GetTrack(p.project,index),"Could not create the dedicated Touch Replace input.")
   p.restore[#p.restore+1]=function()
    if r.ValidatePtr2(p.project,detector,"MediaTrack*") then r.DeleteTrack(detector) end
   end
   r.GetSetMediaTrackInfo_String(detector,"P_NAME","Frank Mappa Touch Replace input",true)
   set(detector,"B_MAINSEND",0)
   set(detector,"B_SHOWINTCP",0)
   set(detector,"B_SHOWINMIXER",0)
   set(detector,"I_RECINPUT",p.detector_input)
   set(detector,"I_RECMODE",2)
   set(detector,"I_RECMON",1)
   set(detector,"I_RECARM",1)
  end
  effect(detector,"JS: Frank_Mappa_Touch_Input.jsfx",true)
  set(source,"I_RECMODE",2)
  for channel,route in pairs(p.routes) do
   local track,send=route.track,route.send
   local flags=route.flags
   p.restore[#p.restore+1]=function()
    if r.ValidatePtr2(p.project,source,"MediaTrack*") and
     r.GetTrackSendInfo_Value(source,0,send,"P_DESTTRACK")==track then
     r.SetTrackSendInfo_Value(source,0,send,"I_MIDIFLAGS",flags)
    end
   end
   assert(r.SetTrackSendInfo_Value(source,0,send,"I_MIDIFLAGS",(flags&~(255<<22))|(2<<22)))
   effect(track,"JS: Frank_Mappa_Touch_Monitor.jsfx",false,channel+1)
   if route.channel~=0 then
    assert(r.TrackFX_SetParam(track,0,1,route.channel+1))
   end
   set(track,"I_RECMODE",2)
   set(track,"I_RECMONITEMS",1)
  end
 end

 function recorder.begin(source,first,mode)
  assert(not pass and r.GetPlayState()==0,"Stop transport before starting Touch Replace.")
  assert(r.GetToggleCommandState(40253)~=1 and r.GetToggleCommandState(40076)~=1
   and r.GetSetRepeat(-1)~=1,"Use normal Record without Repeat for this Touch Replace build.")
  local input=math.floor(r.GetMediaTrackInfo_Value(source,"I_RECINPUT"))
  -- Managed hidden MIDI receives use the configured Touch Replace performance device.
  if input==-1 then
   local name=r.GetExtState("FrankMappa580","TouchInputDevice")
   local names={["Virtual MIDI Keyboard"]="Mappa MIDI - Rea-Sixty",["Midi Guitar 3"]="Mappa MIDI - MIDI Guitar 3"}
   local expected=names[name] or (name~="" and "Mappa MIDI - "..name)
   for i=0,r.GetTrackNumSends(source,-1)-1 do
    local t=r.GetTrackSendInfo_Value(source,-1,i,"P_SRCTRACK")
    if t and expected and select(2,r.GetTrackName(t))==expected and r.GetTrackSendInfo_Value(source,-1,i,"B_MUTE")==0
     and r.GetTrackSendInfo_Value(source,-1,i,"I_SRCCHAN")==-1 and r.GetMediaTrackInfo_Value(t,"I_RECARM")==1
     and r.GetMediaTrackInfo_Value(t,"I_RECMON")==1 and r.GetMediaTrackInfo_Value(t,"B_MUTE")==0 then
     local port=math.floor(r.GetMediaTrackInfo_Value(t,"I_RECINPUT"))
     if port>=4096 and port<6112 and select(2,r.GetMIDIInputName((port>>5)&63,""))==name then
      input=6112
      break
     end
    end
   end
  end
  assert(input>=4096 and input<8192 and r.GetMediaTrackInfo_Value(source,"I_RECARM")==1
   and r.GetMediaTrackInfo_Value(source,"I_RECMON")==1,"Arm and monitor the Mappa track for MIDI.")
  local detector_input
  if ((input>>5)&63)==63 then
   local device_name=r.GetExtState("FrankMappa580","TouchInputDevice")
   local device
   if device_name=="Virtual MIDI Keyboard" then
    device=62
   else
    for i=0,r.GetNumMIDIInputs()-1 do
     local enabled,name=r.GetMIDIInputName(i,"")
     if enabled and name==device_name then
      assert(device==nil,"More than one MIDI input has the Touch Replace device name.")
      device=i
     end
    end
   end
   assert(device and device<63,"The configured Touch Replace performance input is unavailable.")
   detector_input=4096|(device<<5)|(input&31)
  end
  assert(r.gmem_read(31)==0,"Stop the existing Mappa performance capture first.")
  local p={mode=mode or "touch",detector_input=detector_input,project=r.EnumProjects(-1,""),scope={},routes={},restore={},items={},first=first,
   deadline=r.time_precise()+3,log=journal(),events={},input_cursor=0,output_cursor=0,gate={}}
  for send=0,r.GetTrackNumSends(source,0)-1 do
   local track=r.GetTrackSendInfo_Value(source,0,send,"P_DESTTRACK")
   local flags=math.floor(r.GetTrackSendInfo_Value(source,0,send,"I_MIDIFLAGS"))
   local channel=(flags&31)-1
   if track and channel>=0 and channel<16 and r.GetMediaTrackInfo_Value(track,"I_RECARM")==1
    and r.GetMediaTrackInfo_Value(track,"I_RECMODE")==4
    and r.GetTrackSendInfo_Value(source,0,send,"I_SRCCHAN")==-1
    and r.GetTrackSendInfo_Value(source,0,send,"B_MUTE")==0 then
    assert(not p.routes[channel] and not p.scope[track] and r.GetTrackNumSends(track,-1)==1,
     "Touch Replace requires a single direct MIDI route per armed destination.")
    assert(((flags>>14)&255)<=1 and ((flags>>22)&255)<=1,"Use the normal MIDI bus before starting Touch Replace.")
    assert(r.CountTrackMediaItems(track)==1,"Touch Replace requires one MIDI item on each armed destination.")
    local item=r.GetTrackMediaItem(track,0)
    local take=r.GetActiveTake(item)
    local start=r.GetMediaItemInfo_Value(item,"D_POSITION")
    local stop=start+r.GetMediaItemInfo_Value(item,"D_LENGTH")
    assert(take and r.TakeIsMIDI(take) and r.CountTakes(item)==1
     and item_safe(r,item,take) and r.GetMediaItemInfo_Value(item,"C_LOCK")==0
     and first>=start and first<stop,"Use an unlocked, unlooped MIDI item under the cursor.")
    local _,bytes=r.MIDI_GetAllEvts(take,"")
    local mapped=(flags>>5)&31
    assert(mapped<=16,"Unsupported destination MIDI channel.")
    p.routes[channel]={track=track,channel=mapped==0 and channel or mapped-1,send=send,flags=flags}
    p.scope[track]=true
    p.items[track]={item=item,take=take,bytes=bytes}
  end
  end
  assert(next(p.routes),"Arm at least one existing Mappa MIDI output destination.")
  -- The source records the unsplit performance before FX. Exclude mapping cues.
  if p.mode=="touch" then
   for fx=0,r.TrackFX_GetCount(source)-1 do
    if (select(2,r.TrackFX_GetNamedConfigParm(source,fx,"fx_ident")) or ""):match("Frank_Mappa_5%.6%.1%.jsfx$") then
     for i=0,r.CountTrackMediaItems(source)-1 do
      local item=r.GetTrackMediaItem(source,i)
      local take=r.GetActiveTake(item)
      local start=r.GetMediaItemInfo_Value(item,"D_POSITION")
      local stop=start+r.GetMediaItemInfo_Value(item,"D_LENGTH")
      if take and r.TakeIsMIDI(take) and first>=start and first<stop
       and r.GetTakeName(take)~="Frank Mappa: Mapping" and r.GetMediaItemInfo_Value(item,"B_MUTE")==0 then
       assert(not p.source,"Touch Replace needs one main performance under the cursor.")
       local ok,bytes=r.MIDI_GetAllEvts(take,"")
       assert(ok,"Cannot read the main performance.")
       p.source,p.raw,p.scope[source]=source,{},true
       p.items[source]={item=item,take=take,bytes=bytes}
      end
     end
     assert(p.source,"Place the cursor inside a recorded Frank Mappa performance.")
     break
    end
   end
  end
  local preflight={}
  for _,saved in pairs(p.items) do preflight[#preflight+1]={item=saved.item,punches={},replacements={}} end
  commit(p.project,p.scope,preflight)
  pass=p
  local ok,err=pcall(configure,p,source)
  if not ok then recorder.abort();error(err,0) end
  p.epoch=math.floor(r.time_precise()*1000)
  r.gmem_write(1100200,p.epoch)
  for i=1,16 do r.gmem_write(1100000+i,0) end
  r.gmem_write(36,1)
  r.gmem_write(30,r.gmem_read(30)+1)
 end

 local function collect(p,position)
  if r.gmem_read(1100202)==p.epoch then
   local n=math.floor(r.gmem_read(1100201))
   assert(n>=p.input_cursor and n-p.input_cursor<=4096,"Touch Replace input history was lost.")
   while p.input_cursor<n do
    local b=1120000+(p.input_cursor%4096)*4
    assert(p.log.input(r.gmem_read(b),string.char(math.floor(r.gmem_read(b+1)),
     math.floor(r.gmem_read(b+2)),math.floor(r.gmem_read(b+3)))),"Touch Replace detected a seek.")
    if p.raw then
     local status,pitch,velocity=math.floor(r.gmem_read(b+1)),math.floor(r.gmem_read(b+2)),math.floor(r.gmem_read(b+3))
     p.raw[#p.raw+1]={r.gmem_read(b),status,pitch+256*velocity,p.input_cursor}
    end
    p.input_cursor=p.input_cursor+1
   end
  end
  if p.manual~=nil then
   assert(p.log.punch(position,p.manual),"Touch Replace detected a seek.")
   p.manual=nil
  end
  if not p.log.active() then p.gate={} end
  if r.gmem_read(31)==1 or p.capture_started then
   p.capture_started=true
   local n=math.floor(r.gmem_read(32))
   assert(n>=p.output_cursor and r.gmem_read(35)==0,"Mappa output capture reset or overflowed.")
   local start=r.gmem_read(33)
   while p.output_cursor<n do
    local b=210000+p.output_cursor*4
    local at=r.TimeMap2_QNToTime(p.project,start+r.gmem_read(b))
    local m,d=math.floor(r.gmem_read(b+1)),math.floor(r.gmem_read(b+2))
    p.events[#p.events+1]={at,m,d,p.output_cursor}
    if p.mode=="touch" and p.log.active() and m&240==144 and d>>8>0 and p.routes[m&15] then p.gate[m&15]=true end
    p.output_cursor=p.output_cursor+1
   end
  end
  for i=1,16 do r.gmem_write(1100000+i,p.gate[i-1] and 1 or 0) end
  r.gmem_write(1100020,p.mode=="touch" and p.log.active() and 1 or 0)
 end

 function recorder.tick()
  local p=pass
  if not p then return end
  assert(r.EnumProjects(-1,"")==p.project,"Touch Replace project changed.")
  local state=r.GetPlayStateEx(p.project)
  if state&4~=0 then
   local position=r.GetPlayPosition2Ex(p.project)
   assert(not p.last or position>=p.last,"Touch Replace cannot cross a seek or loop.")
   p.started,p.last=true,position
   collect(p,position)
   return
  end
  if not p.started then
   if r.time_precise()>=p.deadline then recorder.abort() end
   return
  end
  if state~=0 then recorder.abort();return end
  collect(p,p.last)
  local intervals=p.mode=="overdub" and {{p.first,p.last}} or assert(p.log.finish(p.last))
  table.sort(p.events,function(a,b) return a[1]==b[1] and a[4]<b[4] or a[1]<b[1] end)
  local replacements=capture(p.events,intervals,p.routes,p.scope)
  if p.source then
   -- Preserve detector timing, input channel, pitch and velocity before orchestration.
   local inputs={}
   for ch=0,15 do inputs[ch]={track=p.source,channel=ch} end
   local raw=capture(p.raw,intervals,inputs,p.scope)[p.source]
   if next(replacements) or raw then
    assert(raw and next(replacements),"Incomplete input or instrument capture. No notes changed.")
    replacements[p.source]=raw
   end
  end
  local jobs={}
  for track,notes in pairs(replacements) do
   local saved=p.items[track]
   assert(r.ValidatePtr2(p.project,saved.item,"MediaItem*") and r.GetActiveTake(saved.item)==saved.take,
    "A destination take changed during the pass.")
   local _,current=r.MIDI_GetAllEvts(saved.take,"")
   assert(current==saved.bytes,"A destination's MIDI changed during Touch Replace.")
   local relevant={}
   for _,window in ipairs(intervals) do
    for _,note in ipairs(notes) do
     if note.first>=window[1] and note.last<=window[2] then relevant[#relevant+1]=window;break end
    end
   end
   jobs[#jobs+1]={item=saved.item,punches=relevant,replacements=notes}
  end
  recorder.abort()
  if #jobs>0 then commit(p.project,p.scope,jobs,p.mode) end
 end

 return recorder
end
