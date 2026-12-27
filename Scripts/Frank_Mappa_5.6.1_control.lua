-- Frank Mappa 5.8.0 — Stream Deck bridge and mixer envelopes.
return function(r, find_fx, sample_command, write_cue, record_inventory, change_record_arm, printed_playback, toggle_playback, ghost,guard,touch,replay_status,panel579)
 local scripts=debug.getinfo(1,"S").source:sub(2):match("^(.+/)")
 local notation,was_on,failed
 local params={53,41,45,16,54}
 local rotary={[0]={1,2,3,13,14,40},[1]={8,9,12,15,63,64},[2]={28,29,34,35,30,31},[4]={42,43,44,47,48,51},[5]={101,102,103,104,105,106},[6]={107,108,109,110,111,112},[7]={113,102,114,115,116,117}}
 local allowed={}
 local reserved={[21]=true,[22]=true,[23]=true,[52]=true,[55]=true,[56]=true,[57]=true,[58]=true,[59]=true}
 for _,p in ipairs({1,2,3,5,6,7,8,9,12,13,15,21,22,24,25,27,28,29,34,35,36,38,39,42,46,49,50,51,55,56,57,58,59,62,63,64}) do
  allowed[p]=not reserved[p]
 end
 local switches={[6]=true,[7]=true,[27]=true,[36]=true,[46]=true,[49]=true}
 local folder=r.GetResourcePath().."/Data/FrankMappa580"
 r.RecursiveCreateDirectory(folder,0)
 local state,request,stop=folder.."/state",folder.."/request",folder.."/stop"
 os.remove(stop)
 os.remove(request)
 ghost.disarm()
 local ui_seen=r.gmem_read(1101030)
 local ui_punch=false
 local punch_heartbeat,punch_time=0,0
 r.gmem_write(1101034,0)
 r.gmem_write(1101000,0)
 local revisions,initial_values={},{}
 for i=1,64 do revisions[i]=r.gmem_read(1000600+i) end
 local continuous={[16]=true,[20]=true,[41]=true,[45]=true,[53]=true,[54]=true}
 local armed_guid,armed_project,pending,pending_until,pending_track,pending_fx
 local next_poll=0
 local status="Ready"
 local scene_revision=r.gmem_read(1000700)
 local scene_name_edit_revision=r.gmem_read(1210002)
 local scene_name_request=r.gmem_read(1210004)
 local gui_grid_request=r.gmem_read(1101080)
 local layout_epoch=math.floor(r.gmem_read(1220000))
 local layout_cache,layout_banks,next_layout_poll=nil,{},0
 r.gmem_write(1220000,0)
 local function read_gui_layout(track,fx,now)
  local slot=r.gmem_read(1312010)
  if slot>0 then
   r.gmem_write(1312010,0)
   local path=folder.."/gui-tabs579"
   local file=io.open(path..".tmp","w")
   if file then
    file:write(slot-1," ",r.gmem_read(1312011)==2 and math.floor(now*1000) or r.gmem_read(1220005)," ",r.gmem_read(1312011))
    file:close();os.rename(path..".tmp",path)
   end
  end
  if now<next_layout_poll then return end
  next_layout_poll=now+0.05
  if not track or not (r.TrackFX_GetFloatingWindow(track,fx) or r.TrackFX_GetChainVisible(track)==fx) then return end
  local file=io.open(folder.."/gui-xl-layout","rb")
  if not file then return end
  local text=file:read(8193)
  file:close()
  if not text or #text>8192 then return end
  local stamp,payload=text:match("^(%d+)\n(.+)$")
  local age=stamp and now*1000-tonumber(stamp)
  if not age or age< -1000 or age>1500 then return end
  if payload~=layout_cache then
   local revision,view,sub,bank,rows=payload:match("^MXL1\t(%d+)\t(%d+)\t(%d+)\t(%d+)\n(.+)$")
   revision,view,sub,bank=tonumber(revision),tonumber(view),tonumber(sub),tonumber(bank)
   local expanded=bank and bank>=100
   if expanded then bank=bank-100 end
   if not revision or revision~=r.gmem_read(1000007) or not view or view>9 or sub<1 or sub>3 or (bank>34 and not (bank==40 and view==8)) then return end
   local parsed={}
   for line in rows:gmatch("([^\n]+)\n") do
    local color,flags,badge,title,detail=line:match("^(%x%x%x%x%x%x)\t(%d+)\t(%d+)\t([^\t]*)\t([^\t]*)$")
    if not color or #title>63 or #detail>63 or tonumber(flags)>31 or tonumber(badge)>(#parsed<36 and 255 or 315) then return end
    parsed[#parsed+1]={line,tonumber(color,16),tonumber(flags),tonumber(badge),title,detail}
   end
   if #parsed~=42 then return end
   local epoch=layout_epoch+1
   local index=epoch%2
   local previous=layout_banks[index] or {}
   for i,item in ipairs(parsed) do
    if item[1]~=previous[i] then
     local address=1220100+(index*42+i-1)*144
     r.gmem_write(address,item[2]);r.gmem_write(address+1,item[3]);r.gmem_write(address+2,item[4])
     r.gmem_write(address+3,#item[5]);r.gmem_write(address+4,#item[6])
     for j=1,#item[5] do r.gmem_write(address+7+j,item[5]:byte(j)) end
     for j=1,#item[6] do r.gmem_write(address+71+j,item[6]:byte(j)) end
     previous[i]=item[1]
    end
   end
   layout_banks[index]=previous
   r.gmem_write(1220001,view);r.gmem_write(1220002,sub);r.gmem_write(1220003,bank)
   r.gmem_write(1220006,expanded and 1 or 0)
   r.gmem_write(1220004,revision)
   r.gmem_write(1220000,epoch)
   layout_epoch=epoch;layout_cache=payload
  end
  r.gmem_write(1220005,tonumber(stamp))
 end
 local loop_revision=r.gmem_read(1000702)
 local mapping_revision=r.gmem_read(1000720)
 local function disarm()
  armed_guid,armed_project=nil,nil
  r.gmem_write(8,0)
 end
 -- The review state follows native transport, including actions sent outside Stream Deck.
 local ready, recording, review, playback = 0, 1, 2, 3
 local phase, phase_project, phase_track = ready
 local review_pending=false
 local function record_phase(track)
  local project=r.EnumProjects(-1,"")
  if project~=phase_project or track~=phase_track then
   phase,phase_project,phase_track=ready,project,track
   review_pending=false
  end
  if r.gmem_read(43)~=0 then
   phase,review_pending=ready,false
   return phase
  end
  local transport=r.GetPlayState()
  if (transport&4)~=0 then
   phase,review_pending=recording,true
  elseif (transport&3)~=0 then
   -- Punching out into ongoing playback leaves the new take available for review.
   if phase==review then review_pending=false end
   phase=playback
  else
   phase=review_pending and guard.mode~=4 and review or ready
  end
  return phase
 end
 local function capture_state(track,fx)
  if not track then return 0,"Open Frank Mappa" end
  if printed_playback and printed_playback(track) then return 3,"Printed playback" end
  local project=r.EnumProjects(-1,"")
  local playing=r.GetPlayState()
  if playing==0 then return 1,"Ready to record" end
  if (playing&4)==0 then return 3,"Playback protected" end
  if r.gmem_read(43)==1 or r.GetToggleCommandState(40076)==1 or r.GetToggleCommandState(40253)==1 then
   return 3,"Destination-only recording"
  end
  local _,_,arms=record_inventory(track)
  for _,arm in ipairs(arms) do
   if arm==0 or arm==-2 then return 3,"Destination-only recording" end
  end
  if r.GetTrackAutomationMode(track)>1 or r.GetGlobalAutomationOverride()>1 then
   return 3,"Select Trim/Read or Read"
  end
  local guid=r.TrackFX_GetFXGUID(track,fx)
  if guid~=armed_guid or project~=armed_project then
   for param=1,64 do initial_values[param]=r.TrackFX_GetParam(track,fx,param-1) end
   armed_guid,armed_project=guid,project
  end
  return 2,"Capturing performance"
 end
 r.atexit(function()
  disarm()
  r.gmem_write(1000710,0)
  r.gmem_write(1101000,0)
  os.remove(state)
  os.remove(stop)
  os.remove(request)
 end)
 local function integer(v,lo,hi)
  return v and v%1==0 and v>=lo and v<=hi
 end
 local function reconnect_guitar()
   if r.GetPlayState() ~= 0 then
     r.ShowMessageBox("Stop playback or recording before reconnecting MIDI Guitar 3.", "Reconnect Guitar", 0)
     return
   end
 
   local guitar_input
   for index = 0, r.GetNumMIDIInputs()-1 do
     local present, name = r.GetMIDIInputName(index, "")
     name = name:lower()
     if present and (name == "midi guitar out" or name == "midi guitar 3" or name == "midi guitar virtual output") then
       if guitar_input then
         r.ShowMessageBox("More than one MIDI Guitar input is present. Check MIDI Inputs in REAPER Settings.", "Reconnect Guitar", 0)
         return
       end
       guitar_input = index
     end
   end
 
   if not guitar_input then
     r.ShowMessageBox("MIDI Guitar 3's virtual input is missing. Check that the Audio Unit is active and set to MIDI Guitar Virtual Output.", "Reconnect Guitar", 0)
     return
   end
 
   r.midi_init(guitar_input, -1)
   local x, y = r.GetMousePosition()
   r.TrackCtl_SetToolTip("MIDI Guitar 3 input reopened", x, y, true)
 end
 -- Native transport: rewind, fast forward, record, play, repeat, stop, pause and tap tempo.
 local transport_actions={40084,40085,1013,1007,1068,1016,1008,1134}
 local function source_arm(track)
  if not track then return -1 end
  local armed=r.GetMediaTrackInfo_Value(track,"I_RECARM")~=0 and 1 or 0
  local automatic=r.GetMediaTrackInfo_Value(track,"B_AUTO_RECARM")~=0
  return automatic and 2+armed or armed
 end
 local function command(op,arg,value,track,fx)
  if not track then return end
  local view=r.gmem_read(65)
  if op==52 and arg==4 and view==0 then r.gmem_write(1299983,1);return end
  if op==52 or op==53 or op==54 or op==55 then panel579.command(op,arg,value,track,fx);return end
  local mixer=r.gmem_read(1235000)==1
  if mixer and (op==17 or op==18 or op==21 or (op==49 and arg~=13) or op==50) then return end
  if op==51 then return end
  if op==50 then
   if view==3 and integer(arg,17,22) then change_record_arm(track,arg,value) end
   return
  end
  if op==40 then
   if integer(arg,0,9) then
    r.gmem_write(1101040,(arg==1 and r.gmem_read(1235046)==1 and 10 or arg==8 and r.gmem_read(1310000)==1 and 11 or arg)+1)
    r.gmem_write(10,r.gmem_read(10)+1)
   end
   return
  end
  if op==44 then
   local page=r.gmem_read(65)
   if ((page==3 and integer(arg,1,2)) or (page==9 and (integer(arg,11,13) or integer(arg,20,24))))
    and select(4,record_inventory(track))==value then
    r.gmem_write(1101061,arg)
    r.gmem_write(1101060,r.gmem_read(1101060)+1)
   end
   return
  end
  if op==43 then
   if r.gmem_read(65)~=0 or select(4,record_inventory(track))~=value or r.TrackFX_GetOffline(track,fx) then return end
   r.TrackFX_Show(track,fx,r.TrackFX_GetFloatingWindow(track,fx) and 2 or 3)
   return
  end
  if op==41 or op==42 then
   if r.gmem_read(65)~=0 or select(4,record_inventory(track))~=value then return end
   if op==42 then
    if integer(arg,1,16) then r.TrackFX_SetParam(track,fx,17,arg) end
   elseif (r.GetPlayState()&4)==0 then
    -- Same browse-all request as the regular JSFX Load Instruments click.
    local count=r.TrackFX_GetParam(track,fx,17)
    local prepare=r.TrackFX_GetParam(track,fx,18)
    r.gmem_write(7,prepare)
    r.gmem_write(5,4)
    r.gmem_write(6,99)
    r.gmem_write(4,count)
    r.gmem_write(3,3)
    r.gmem_write(1,r.gmem_read(1)+1)
   end
   return
  end
  if op==31 then reconnect_guitar(); return end
  if op==32 then
   local action=transport_actions[arg]
   if arg==8 then
    if r.gmem_read(65)==0 and select(4,record_inventory(track))==value then
     r.Main_OnCommand(action,0)
    end
   elseif action then r.Main_OnCommand(action,0) end
   return
  end
  if op==24 and toggle_playback then
   local _,_,_,revision=record_inventory(track)
   if value~=revision then return end
   local err=toggle_playback(track)
   if err then r.ShowMessageBox(err,"Mappa playback source",0) end
   return
  end
  if op==23 then change_record_arm(track,arg,value); return end
  if op==33 then
   if (r.GetPlayState()&4)~=0 or not integer(arg,0,1) then return end
   local _,_,_,revision=record_inventory(track)
   if value==revision and source_arm(track)==arg then
    r.SetMediaTrackInfo_Value(track,"I_RECARM",1-arg)
    r.UpdateArrange()
   end
   return
  end
  if (op>=15 and op<=17) or op==20 or op==21 or op==22 then
   if op~=17 or r.gmem_read(65)==9 then sample_command(op,arg,value) end
   return
  end
  if op==28 then
   local _,_,_,revision=record_inventory(track)
   if value==revision then
    if arg==1 then guard.toggle_recording() else guard.toggle() end
   end
   return
  end
  if op==29 then touch.manual(arg==1); return end
  if op==35 or op==36 then
   if not replay_status then return end
   local draft=replay_status(track)
   if arg~=draft then return end
   local _,_,_,revision=record_inventory(track)
   if value~=revision then return end
   if (op==35 and (draft==1 or draft==2 or draft==3 or draft==4)) or (op==36 and draft==2) then
    r.gmem_write(41,op==35 and 1 or 2)
    r.gmem_write(42,r.gmem_read(42)+1)
   end
   return
  end
  if op==34 then
   if r.gmem_read(43)~=0 then return end
   if arg~=record_phase(track) then return end
   local _,_,_,revision=record_inventory(track)
   if value~=revision then return end
   -- Use the same native record, playback and guarded stop paths as the Mappa UI.
   local native=arg==ready and 3 or arg==review and 4 or 6
   r.gmem_write(52,native)
   r.gmem_write(53,r.gmem_read(53)+1)
   return
  end
  if op==30 then r.gmem_write(52,arg==6 and 6 or 3);r.gmem_write(53,r.gmem_read(53)+1);return end
  local rotary_page=op==18 and arg and math.floor(arg/256)
  local rotary_id=rotary_page and arg%256
  local group=view==5 and r.gmem_read(1235001)==1 and 7 or view
  local valid=op==48 and integer(arg,0,999) and math.floor(arg/100)==view and select(4,record_inventory(track))==value
   or op==49 and mixer and arg==13 and integer(value,-1,1)
   or op==49 and integer(arg,21,26) and integer(value,-100,100) and r.gmem_read(1235046)>0 and (view==r.gmem_read(1235046) or view==5 and r.gmem_read(1235046)==7)
   or op==49 and view==8 and integer(value,-100,100)
    and (r.gmem_read(1235020)==1 and integer(arg,5,10) or r.gmem_read(1235020)~=1 and (integer(arg,1,3) or arg==11 or arg==12 or arg==13))
   or op==18 and view~=7 and integer(arg,0,2047) and rotary[rotary_page]
    and r.gmem_read(65)==rotary_page and integer(value,-100,100)
    and (function()
     for _,id in ipairs(rotary[group]) do if id==rotary_id then return true end end
     return false
    end)()
   or op==1 and integer(arg,0,9)
   or op==2 and mixer and integer(arg,1,95) and math.floor(arg/10)==view and params[arg%10] and integer(value,-100,100)
   or op==3
   or op==25 and r.gmem_read(65)==8 and integer(arg,1,5)
   or op==27 and r.gmem_read(65)==8
   or op==26 and r.gmem_read(65)==8 and integer(arg,1,16)
   or (op==37 or op==38) and r.gmem_read(65)==8 and integer(arg,1,16)
    and select(4,record_inventory(track))==value
   or op==39 and r.gmem_read(65)==8
   or (op==45 or op==46) and r.gmem_read(65)==8 and select(4,record_inventory(track))==value
   or op==47 and r.gmem_read(65)==6 and integer(arg,0,127)
    and math.floor(arg/8)==r.gmem_read(84) and select(4,record_inventory(track))==value
   or op==4 and integer(arg,1,7)
   or op==6 and integer(arg,0,1)
   or op==7 and integer(arg,0,11)
   or op==8 and integer(arg,0,10)
   or op==9 and integer(arg,0,2)
   or op==10 and integer(arg,0,1)
   or op==11 and integer(arg,1,128)
   or op==12 and integer(arg,0,127)
   or op==14 and switches[arg]
  if op==5 and allowed[arg] then
   local _,lo,hi=r.TrackFX_GetParam(track,fx,arg-1)
   valid=integer(value,lo,hi)
  end
  if not valid then return end
  if op==2 then arg=params[arg%10] end
  r.gmem_write(61,op)
  r.gmem_write(62,arg or 0)
  r.gmem_write(63,value or 0)
  pending=r.gmem_read(60)+1
  pending_until=r.time_precise()+1
  pending_track,pending_fx=track,r.TrackFX_GetFXGUID(track,fx)
  r.gmem_write(60,pending)
 end
 local function write_parameter(track,fx,param,value,at_scene)
  local mode=r.GetTrackAutomationMode(track)
  if mode>1 or r.GetGlobalAutomationOverride()>1 then disarm(); return end
  local parm=param-1
  if (r.GetPlayState()&4)==0 then return end
  local env=r.GetFXEnvelope(track,fx,parm,false)
  local fresh=not env
  env=env or r.GetFXEnvelope(track,fx,parm,true)
  if not env then status="Unable to create control envelope"; disarm(); return end
  local time=at_scene or r.GetPlayPosition2()
  local shape=continuous[param] and 0 or 1
  local scaling=r.GetEnvelopeScalingMode(env)
  local scaled=r.ScaleToEnvelopeMode(scaling,value)
  if fresh and time>0 then
   local initial=r.ScaleToEnvelopeMode(scaling,initial_values[param])
   local found,at=r.GetEnvelopePoint(env,0)
   if found and at==0 then
    r.SetEnvelopePoint(env,0,at,initial,1,0,nil,true)
   else
    r.InsertEnvelopePoint(env,0,initial,1,0,false,true)
   end
  end
  local last=r.GetEnvelopePointByTime(env,time+0.00001)
  local ok,at=r.GetEnvelopePoint(env,last)
  if ok and math.abs(at-time)<0.00001 then
   r.SetEnvelopePoint(env,last,at,scaled,shape,nil,nil,true)
  else
   r.InsertEnvelopePoint(env,time,scaled,shape,0,false,true)
  end
  r.Envelope_SortPoints(env)
  r.UpdateArrange()
 end
 return function()
  local now=r.time_precise()
  if now<next_poll then return end
  next_poll=now+0.04
  local found,track,fx=pcall(find_fx)
  if not found then track=nil; fx=nil end
  read_gui_layout(track,fx,now)
  if armed_guid and (not track or r.EnumProjects(-1,"")~=armed_project or r.TrackFX_GetFXGUID(track,fx)~=armed_guid) then disarm() end
  local capture
  capture,status=capture_state(track,fx)
  if capture~=2 then disarm() else r.gmem_write(8,1) end
  r.gmem_write(1000710,capture)
  for i=1,64 do
   local revision=r.gmem_read(1000600+i)
   if revision~=revisions[i] then
    revisions[i]=revision
    if armed_guid and not reserved[i] then
     write_parameter(track,fx,i,r.gmem_read(1000500+i))
    end
   end
  end
  local gui_grid=r.gmem_read(1101080)
  if gui_grid~=gui_grid_request then
   gui_grid_request=gui_grid
   local op,arg=r.gmem_read(1101081),r.gmem_read(1101082)
   if track and (op==52 or r.gmem_read(65)==0 and (op==31 or op==32 or op==43)) then
    command(op,arg,select(4,record_inventory(track)),track,fx)
   end
  end
  local rename=r.gmem_read(1210004)
  if rename~=scene_name_request then
   scene_name_request=rename
   local slot=math.floor(r.gmem_read(1210003))-1
   if track and slot>=0 and slot<128 then
    local previous={}
    local size=math.max(0,math.min(63,math.floor(r.gmem_read(1210009))))
    for offset=0,size-1 do
     local byte=math.floor(r.gmem_read(1210700+offset))
     if byte<32 or byte>255 then break end
     previous[#previous+1]=string.char(byte)
    end
    local project=r.EnumProjects(-1,"")
    local guid=r.TrackFX_GetFXGUID(track,fx)
    local accepted,name=r.GetUserInputs(("Name Scene %d"):format(slot+1),1,"Scene name",table.concat(previous))
    if accepted and r.EnumProjects(-1,"")==project and r.ValidatePtr2(project,track,"MediaTrack*")
       and r.TrackFX_GetFXGUID(track,fx)==guid and r.gmem_read(1210004)==rename then
     name=name:gsub("[%z\1-\31\127]","")
     if #name>63 then name=name:sub(1,(utf8.offset(name,0,64) or 64)-1) end
     for offset=1,#name do r.gmem_write(1210599+offset,name:byte(offset)) end
     r.gmem_write(1210006,slot+1)
     r.gmem_write(1210007,rename)
     r.gmem_write(1210008,#name)
     r.gmem_write(1210005,r.gmem_read(1210005)+1)
    end
   end
  end
  local name_edit=r.gmem_read(1210002)
  if name_edit~=scene_name_edit_revision then
   scene_name_edit_revision=name_edit
   if track then r.MarkProjectDirty(r.EnumProjects(-1,"")) end
  end
  local scene=r.gmem_read(1000700)
  local loop=r.gmem_read(1000702)
  local mapping=r.gmem_read(1000720)
  if armed_guid and write_cue and (r.GetPlayState()&4)~=0 then
   local time=r.GetPlayPosition2()
   if scene~=scene_revision then
    local index=r.gmem_read(1000701)
    local kind=r.gmem_read(1000704)
    local factory={"Clean Start","Orchestral Harmony","Rhythmic Motion","Ambient Landscape","Samples from Chaos","Full Ensemble"}
    local label=kind==4 and factory[index] or ("Scene %d"):format(index+1)
    local checkpoint
    if r.gmem_read(1000713)==scene then
     time=r.gmem_read(1000711)
     checkpoint={scene=kind==2 and index+1 or index+128,qn=r.gmem_read(1000712)}
     for param=1,64 do
      if r.gmem_read(1000800+param)==1 then write_parameter(track,fx,param,r.gmem_read(1000900+param),time) end
     end
     kind=kind==2 and 9 or 10
    end
    if not write_cue(r,armed_project,track,time,kind,index,"Frank Mappa: "..label,nil,checkpoint) then
     status="Unable to create scene cue"
    end
   end
   if mapping~=mapping_revision then
    local revision=r.gmem_read(1000721)
    if revision==127 then
     status="Mapping checkpoint storage is full"
     r.ShowMessageBox(status,"Frank Mappa Automation Record",0)
    elseif revision>0 then
     local checkpoint={mapping=revision,qn=r.gmem_read(1000723)}
     if not write_cue(r,armed_project,track,r.gmem_read(1000722),11,revision,"Frank Mappa: Mapping",nil,checkpoint) then
      status="Unable to create mapping cue"
     end
    end
   end
   if loop~=loop_revision then
    local action=r.gmem_read(1000703)
    local kind=r.gmem_read(1000705)
    local label=kind==5 and "Frank Mappa: Loop Play" or kind==6 and "Frank Mappa: Loop revision" or kind==8 and "Frank Mappa: Loop rate checkpoint" or "Frank Mappa: Loop Stop"
    if kind==7 then
     status="Looper cue storage is full"
     r.ShowMessageBox(status,"Frank Mappa Automation Record",0)
     disarm()
    else
     local at=r.gmem_read(1000706)
     local checkpoint={qn=r.gmem_read(1000707),phase=r.gmem_read(1000708),rate=r.gmem_read(1000709)}
     if not write_cue(r,armed_project,track,at,kind,action,label,nil,checkpoint) then
      status="Unable to create loop cue"
     end
    end
   end
  end
  scene_revision,loop_revision,mapping_revision=scene,loop,mapping
  local seq=r.gmem_read(19)
  local loop_state=r.gmem_read(66)
  local starting=r.gmem_read(85)~=seq and r.gmem_read(25)==seq
  if starting then
   local cmd=r.gmem_read(20)
   if cmd==1 then loop_state=4 elseif cmd==2 then loop_state=5 end
  end
  local counting_in=loop_state==4 or loop_state==5
  if pending then
   if pending==r.gmem_read(64) then
    pending=nil
   elseif not track or track~=pending_track or r.TrackFX_GetFXGUID(track,fx)~=pending_fx
    or (now>=pending_until and not counting_in) then
    -- Cancel an unconsumed command before freeing the mailbox.
    r.gmem_write(61,0)
    pending=nil
   elseif counting_in then
    pending_until=now+1
   end
  end
  local in_record=track and r.gmem_read(65)==3
  local heartbeat=r.gmem_read(1101035)
  if heartbeat~=punch_heartbeat then punch_heartbeat,punch_time=heartbeat,now end
  local punch=in_record and r.gmem_read(1101034)==1 and now-punch_time<0.3 and
   (r.TrackFX_GetFloatingWindow(track,fx) or r.TrackFX_GetChainVisible(track)==fx) and true or false
  if punch~=ui_punch then ui_punch=punch; touch.manual(punch) end
  local ui_request=r.gmem_read(1101030)
  if ui_request~=ui_seen then
   ui_seen=ui_request
   local op=r.gmem_read(1101031)
   if in_record and (op==23 or op==24 or op==28 or op==33 or op==34 or op==35 or op==36 or op==51) then
    command(op,r.gmem_read(1101032),r.gmem_read(1101033),track,fx)
   end
  end
  local stopped
  local urgent=io.open(stop,"r")
  if urgent then
   local deck,project_revision=urgent:read("*n","*n")
   urgent:close()
   os.remove(stop)
   if track and project_revision==r.gmem_read(1000007) and integer(deck,0,6) then
    stopped=deck
    sample_command(19,deck)
   end
  end
  if not pending or stopped then
   local msg=io.open(request,"r")
   if msg then
    local op,arg,value=msg:read("*n","*n","*n")
    msg:close()
    local stale_play=stopped and op==16 and arg and arg%64==36
     and (stopped==0 or stopped==math.floor(arg/64))
    if stale_play or not pending then
     os.remove(request)
     if op and not stale_play then command(op,arg,value,track,fx) end
    end
   end
  end
  local out=io.open(state..".tmp","w")
  if out then
   local values={track and 1 or 0}
   for _,i in ipairs({65,8,66,67,68,69,82,83,84}) do values[#values+1]=i==66 and loop_state or r.gmem_read(i) end
   for i=1,64 do
    local value=track and r.TrackFX_GetParam(track,fx,i-1) or 0
    values[#values+1]=value
   end
   values[#values+1]=1 -- Relative switch commands supported.
   values[#values+1]=r.gmem_read(86)
   values[#values+1]=r.gmem_read(1000000)
   values[#values+1]=r.gmem_read(1000005)
   for i=1,31 do
    local amount=r.gmem_read(1000010+i)
    local bypass=i==12 and 1000047 or i==6 and 1000048
    -- Preserve the packet shape used by older profile layouts.
    values[#values+1]=bypass and r.gmem_read(bypass)==1 and (-1-amount) or amount
   end
   values[#values+1]=r.gmem_read(1000007)
   for i=0,16 do values[#values+1]=r.gmem_read(1000400+i) end
   for i=34,36 do values[#values+1]=r.gmem_read(1000010+i) end
   for i=51,67 do values[#values+1]=r.gmem_read(1000000+i) end
   values[#values+1]=577 -- Stream Deck bridge protocol revision.
   for i=71,76 do values[#values+1]=r.gmem_read(1000000+i) end
   for i=81,86 do values[#values+1]=r.gmem_read(1000000+i) end
   local fx_open=track and not r.TrackFX_GetOffline(track,fx)
     and (r.TrackFX_GetFloatingWindow(track,fx) or r.TrackFX_GetChainVisible(track)==fx)
   values[#values+1]=fx_open and 1 or 0
   values[#values+1]=r.gmem_read(1000006)+4*r.gmem_read(1000049)
   local targets,record_names,record_arms,record_revision=record_inventory(track)
   local phase=record_phase(track)
   local draft=replay_status and replay_status(track) or -1
   local source=source_arm(track)
   r.gmem_write(1101000,track and record_revision or 0)
   r.gmem_write(1101001,phase)
   r.gmem_write(1101002,draft)

   r.gmem_write(1101004,source)
   for i,arm in ipairs(record_arms) do r.gmem_write(1101004+i,arm) end
   values[#values+1]=record_revision
   for _,arm in ipairs(record_arms) do values[#values+1]=arm end
   values[#values+1]=capture
   local printed=printed_playback and printed_playback(track) and 1 or 0
   values[#values+1]=printed
   r.gmem_write(1101003,printed)
   values[#values+1]=r.gmem_read(1000730)
   values[#values+1]=r.gmem_read(1000731)
   values[#values+1]=r.gmem_read(1000732)
   values[#values+1]=guard.mode
   values[#values+1]=r.GetPlayState()
   values[#values+1]=r.gmem_read(1100020)
   values[#values+1]=r.GetToggleCommandState(1068)
   values[#values+1]=source
   values[#values+1]=phase
   values[#values+1]=draft
   values[#values+1]=r.gmem_read(1000733)
   local window_ready=track and not r.TrackFX_GetOffline(track,fx)
   local floating=window_ready and r.TrackFX_GetFloatingWindow(track,fx)
   local window_status=floating and 1 or (window_ready and 0 or -1)
   values[#values+1]=window_status
   r.gmem_write(1101062,window_status)
   -- Appended for Deck transport tiles. Older readers keep their existing indices.
   values[#values+1]=r.gmem_read(40)
   for slot=1101050,1101055 do values[#values+1]=r.gmem_read(slot) end
   values[#values+1]=578 -- Matrix range controls and GUI/Deck subviews.
   values[#values+1]=r.gmem_read(1101066)
   values[#values+1]=r.gmem_read(1200001)
   for slot=1101063,1101065 do values[#values+1]=r.gmem_read(slot) end
   values[#values+1]=r.gmem_read(1101067)
   for index=1235000,1235009 do values[#values+1]=r.gmem_read(index) end
   local enabled=track~=nil
   if enabled or was_on then
    if not failed or not enabled then
     local ok,err=pcall(function()
      if not notation then
       notation=dofile(scripts.."Frank_Mappa_notation.lua")(r,folder,dofile(scripts.."Frank_Mappa_score.lua"))
      end
      notation(now,targets,record_revision,enabled)
     end)
     if not ok then
      r.gmem_write(1235012,0);r.gmem_write(1235014,0)
      r.ShowConsoleMsg("Frank Mappa notation paused: "..tostring(err).."\n")
      failed=true
     end
    end
    was_on=enabled
    if not enabled then failed=false end
   end
   values[#values+1]=enabled and r.gmem_read(1235012) or 0
   values[#values+1]=enabled and r.gmem_read(1235013) or 0
   for index=1235020,1235042 do values[#values+1]=r.gmem_read(index) end
   values[#values+1]=r.gmem_read(1235017)
   values[#values+1]=r.gmem_read(1235043)
   values[#values+1]=r.gmem_read(1235044)
   values[#values+1]=r.gmem_read(1235045)
   local edit=r.gmem_read(1235046)
   values[#values+1]=edit
   values[#values+1]=r.gmem_read(1235047)
   if edit>0 then for i=1235100,1235185 do values[#values+1]=r.gmem_read(i) end else values[#values+1]=r.gmem_read(1235048);if r.gmem_read(65)==8 then values[#values+1]=r.gmem_read(1235070) end end
   values[#values+1]=r.gmem_read(1235071)
   out:write(table.concat(values," "), "\n",status,"\n")
   -- Use the same channel labels that the JSFX matrix reads.
   local names={}
   local labels_ready=track and r.gmem_read(9)==1
   for channel=1,16 do
    local bytes={}
    if labels_ready then
     local base=100+(channel-1)*64
     for offset=0,62 do
      local byte=r.gmem_read(base+offset)
      if byte==0 then break end
      bytes[#bytes+1]=string.char(byte)
     end
    end
    names[channel]=table.concat(bytes)
   end
   out:write(table.concat(names,"\n"),"\n",table.concat(record_names,"\n"),"\n")
   -- The eight names follow existing Matrix/Record label lines, preserving the protocol prefix.
   if track and r.gmem_read(65)==6 and r.gmem_read(1210000)==57802 and r.gmem_read(1210001)==r.gmem_read(84) then
    for index=0,7 do
     local bytes={}
     for offset=0,62 do
      local byte=math.floor(r.gmem_read(1210010+index*64+offset))
      if byte<32 or byte>255 then break end
      bytes[#bytes+1]=string.char(byte)
     end
     out:write(table.concat(bytes),"\n")
    end
   end
   out:close()
   os.rename(state..".tmp",state)
  end
 end
end
