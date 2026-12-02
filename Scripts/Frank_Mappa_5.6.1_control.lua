-- Frank Mappa 5.7.4 — Stream Deck bridge and mixer envelopes.
return function(r, find_fx, sample_command)
 local params={53,41,52,45,16,54}
 local rotary={[0]={1,2,3,13,14,40},[1]={8,9,12,15,63,64},[2]={28,29,34,35,30,31},[3]={22,55,56,57,58,21},[4]={42,43,44,47,48,51},[5]={101,102,103,104,105,106},[6]={107,108,109,110,111,112},[7]={113,102,114,115,116,117}}
 local allowed={}
 for _,p in ipairs({1,2,3,5,6,7,8,9,12,13,15,21,22,24,25,27,28,29,34,35,36,38,39,42,46,49,50,51,55,56,57,58,59,62,63,64}) do
  allowed[p]=true
 end
 local switches={[6]=true,[7]=true,[21]=true,[27]=true,[36]=true,[46]=true,[49]=true,[59]=true}
 local folder=r.GetResourcePath().."/Data/FrankMappa561"
 r.RecursiveCreateDirectory(folder,0)
 local state,request,stop=folder.."/state",folder.."/request",folder.."/stop"
 os.remove(stop)
 os.remove(request)
 local last_toggle=r.gmem_read(58)
 local revisions={}
 for i=1,6 do revisions[i]=r.gmem_read(75+i) end
 local armed_guid,armed_project,pending,pending_until,pending_track,pending_fx
 local next_poll=0
 local status="Ready"
 local function disarm()
  armed_guid,armed_project=nil,nil
  r.gmem_write(8,0)
 end
 local function toggle(track,fx)
  if armed_guid then disarm(); return end
  if not track then status="Load one enabled Frank Mappa FX"; return end
  local mode=r.GetTrackAutomationMode(track)
  local override=r.GetGlobalAutomationOverride()
  if mode>1 or override>1 then
   status="Select REAPER Trim/Read or Read before recording"
   r.ShowMessageBox(status,"Frank Mappa Automation Record",0)
   return
  end
  armed_guid=r.TrackFX_GetFXGUID(track,fx)
  armed_project=r.EnumProjects(-1,"")
  r.gmem_write(8,1)
 end
 r.atexit(function()
  disarm()
  os.remove(state)
  os.remove(stop)
  os.remove(request)
 end)
 local function integer(v,lo,hi)
  return v and v%1==0 and v>=lo and v<=hi
 end
 local function command(op,arg,value,track,fx)
  if not track then return end
  if (op>=15 and op<=17) or op==20 or op==21 or op==22 then
   if op~=17 or r.gmem_read(65)==9 then sample_command(op,arg,value) end
   return
  end
  if op==13 then toggle(track,fx); return end
  local rotary_page=op==18 and arg and math.floor(arg/256)
  local rotary_id=rotary_page and arg%256
  local valid=op==18 and integer(arg,0,2047) and rotary[rotary_page]
    and r.gmem_read(65)==rotary_page and integer(value,-100,100)
    and (function()
     for _,id in ipairs(rotary[rotary_page]) do if id==rotary_id then return true end end
     return false
    end)()
   or op==1 and integer(arg,0,9)
   or op==2 and r.gmem_read(65)==8 and params[arg] and integer(value,-100,100)
   or op==3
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
  if op==2 then arg=params[arg] end
  r.gmem_write(61,op)
  r.gmem_write(62,arg or 0)
  r.gmem_write(63,value or 0)
  pending=r.gmem_read(60)+1
  pending_until=r.time_precise()+1
  pending_track,pending_fx=track,r.TrackFX_GetFXGUID(track,fx)
  r.gmem_write(60,pending)
 end
 local function write_volume(track,fx,index,value)
  local mode=r.GetTrackAutomationMode(track)
  if mode>1 or r.GetGlobalAutomationOverride()>1 then disarm(); return end
  if r.GetPlayState()&5==0 then return end
  local parm=params[index]-1
  local env=r.GetFXEnvelope(track,fx,parm,true)
  if not env then status="Unable to create mixer envelope"; disarm(); return end
  local _,lo,hi=r.TrackFX_GetParam(track,fx,parm)
  local time=r.GetPlayPosition2()
  local normalized=(value-lo)/(hi-lo)
  local scaled=r.ScaleToEnvelopeMode(r.GetEnvelopeScalingMode(env),normalized)
  local last=r.GetEnvelopePointByTime(env,time+0.00001)
  local ok,at=r.GetEnvelopePoint(env,last)
  if ok and math.abs(at-time)<0.00001 then
   r.SetEnvelopePoint(env,last,at,scaled,nil,nil,nil,true)
  else
   r.InsertEnvelopePoint(env,time,scaled,0,0,false,true)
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
  if armed_guid and (not track or r.EnumProjects(-1,"")~=armed_project or r.TrackFX_GetFXGUID(track,fx)~=armed_guid) then disarm() end
  local toggle_id=r.gmem_read(58)
  if toggle_id~=last_toggle then last_toggle=toggle_id;toggle(track,fx) end
  for i=1,6 do
   local revision=r.gmem_read(75+i)
   if revision~=revisions[i] then
    revisions[i]=revision
    if armed_guid then write_volume(track,fx,i,r.gmem_read(69+i)) end
   end
  end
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
   for i=1,31 do values[#values+1]=r.gmem_read(1000010+i) end
   values[#values+1]=r.gmem_read(1000007)
   for i=0,16 do values[#values+1]=r.gmem_read(1000400+i) end
   for i=34,36 do values[#values+1]=r.gmem_read(1000010+i) end
   for i=51,67 do values[#values+1]=r.gmem_read(1000000+i) end
   values[#values+1]=574 -- Stream Deck bridge protocol revision.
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
   out:write(table.concat(names,"\n"),"\n")
   out:close()
   os.rename(state..".tmp",state)
  end
 end
end
