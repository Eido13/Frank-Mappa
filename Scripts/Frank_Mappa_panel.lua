-- One page model drives the scalable REAPER window and the 36 keys / six dials.
return function(r,g,samples,source,inventory,info,field,router)
 local M={}
 local read,write=r.gmem_read,r.gmem_write
 local path=r.GetResourcePath().."/Data/FrankMappa580/panel579"
 local section="FrankMappa580"
 local page,owner,origin,keys,dials,previous,bank,mask,ready
 local maker,pool,format,offset,target=nil,{},1,0,1
 local formats={"Auto","VST3","AU","VST2","CLAP","LV2","DX","JSFX"}
 local tracks={}
 local project,nextScan,nextInventory,nextInput,down=0,0,0,0,false
 local R,bar,window,beatPage,lastBar
 local function clamp(n,a,b) return math.max(a,math.min(b,n)) end
 local function message(s) r.ShowMessageBox(s,"Frank Mappa 5.9.0",0) end
 local focus={}
 local kitWarning,learnUntil
 local function disarm()
  write(1328001,0);write(1328002,0);kitWarning=nil;learnUntil=nil
 end
 local function saveKit(id,k)
  write(1328010+id,k)
  r.SetProjExtState(project,"FrankMappaSamples","KitNote"..id,tostring(k))
  r.MarkProjectDirty(project)
 end
 local function pitch(k)
  return ({"C","C#","D","D#","E","F","F#","G","G#","A","A#","B"})[(k-1)%12+1]..((k-1)//12-1)
 end
 local waveText
 function M.clearPreview()
  write(1312050,0)
  local a=M.preview;M.preview=nil
  if not a then return end
  if a.project~=r.EnumProjects(-1,"") then if r.ValidatePtr2(a.project,a.t,"MediaTrack*") then M.stale=a end;return end
  if r.ValidatePtr2(a.project,a.t,"MediaTrack*") and r.GetTrackGUID(a.t)==a.id and
    r.CountTrackMediaItems(a.t)==0 and r.TrackFX_GetCount(a.t)<=1 and
    (not a.guid or r.TrackFX_GetFXGUID(a.t,0)==a.guid) then
    r.DeleteTrack(a.t)
    r.Undo_OnStateChangeEx2(a.project,"Finish instrument audition",-1,-1)
   end
  nextScan=0
 end
 r.atexit(M.clearPreview)
 local function close()
  M.clearPreview()
  disarm();waveText=nil;write(1325000,0)
  write(1312000,0);write(1312002,0)
  M.search=nil;page=nil;keys={};dials={};maker=nil;offset=0
 end
 local patchParent,patchOffset,libraryOffset=nil,0,0
 local reveal=false
 local function open(p)
  if p~="Master" then M.search=nil end
  if p~="Patch" then M.clearPreview() end
  reveal=false
  if not page then origin=read(65) end
  if p=="Patch" then patchParent,patchOffset=page,offset end
  if p=="Instruments" and page=="Manufacturers" then libraryOffset=offset end
  if p=="Manufacturers" then maker=nil;format=1;M.tukResults=nil end
  page=p;offset=0;down=true;keys={};dials={}
 end
 local function routes(t)
  local map={}
  for i=0,r.GetTrackNumSends(t,0)-1 do
   local c=math.floor(r.GetTrackSendInfo_Value(t,0,i,"I_MIDIFLAGS"))&31
   if c>=1 and c<=16 then if map[c]~=nil then map[c]=false else map[c]=r.GetTrackSendInfo_Value(t,0,i,"P_DESTTRACK") end end
  end
  return map
 end
 local function selectTarget()
  tracks=routes(owner)
  local chosen=r.GetSelectedTrack(0,0)
  for c=1,16 do if chosen and tracks[c]==chosen then target=c;return true end end
  for c=1,16 do if tracks[c]==nil then target=c;return false end end
  target=1
 end
 local function capture(t,manual,override)
  if not t then return message("Select a routed instrument track first.") end
  local instrument,patch,guid=info(t)
  if not guid then return message("This destination has no instrument.") end
  local host=patch or "";patch=override or patch
  if manual or not patch or patch:lower():match("^default") then
   local ok,name=r.GetUserInputs("Capture Patch • "..instrument,1,"Patch name,extrawidth=220",host)
   if not ok or not name:match("%S") then return end
   patch=name
  end
  r.Undo_BeginBlock()
  field(t,"P_EXT:MAPPA_MANUAL_VERIFIED",patch)
  field(t,"P_EXT:MAPPA_HOST_AT_CAPTURE",host)
  field(t,"P_EXT:MAPPA_PENDING_PATCH","")
  field(t,"P_EXT:MAPPA_PATCH_LAST",patch)
  field(t,"P_EXT:MAPPA_PATCH_AUTO_NAME",patch)
  field(t,"P_EXT:MAPPA_PATCH_FX_GUID",guid)
  field(t,"P_NAME",patch)
  r.Undo_EndBlock("Capture Patch",-1);r.TrackList_AdjustWindows(false)
 end
 local function browse()
  pool=inventory(4);nextInventory=r.time_precise()+6
 end
 -- A draft belongs only to this project and source. Nothing in it creates a send.
 local draft,pick,copies,editing,savedOffset={},nil,1,nil,0
 local roll,quickOffset
 local function resetPlan()
  roll=nil
  draft={};pick=nil;editing=nil;copies=1;savedOffset=0;M.loading=nil;M.after=nil
 end
 local function countPlan()
  local n=0
  for ch=1,16 do if draft[ch] then n=n+1 end end
  return n
 end
 local function available(ch)
  return ch>=1 and ch<=16 and tracks[ch]==nil and not draft[ch]
 end
 local function advance(start)
  copies=1
  for n=0,15 do
   local ch=(start+n-1)%16+1
   if available(ch) then target=ch;return true end
  end
  return false
 end
 local function capacity()
  if editing then return tracks[editing]==nil and 1 or 0 end
  local n=0
  while available(target+n) do n=n+1 end
  return n
 end
 local function review()
  pick=nil;editing=nil;copies=1;open("Ensemble")
 end
 local function audition(v,row,search)
  if capacity()==0 then return message("Choose a free start slot or use Back to Plan.") end
  if r.GetPlayState()~=0 then return message("Stop playback before auditioning.") end
  if routes(owner)[target]~=nil then return message("That slot is now occupied.") end
  savedOffset=offset
  local n=r.CountTracks(0)
  r.InsertTrackAtIndex(n,false)
  if r.CountTracks(0)~=n+1 then return message("Could not add an audition track.") end
  local t=r.GetTrack(0,n)
  local a={t=t,id=r.GetTrackGUID(t),project=project,src=owner,ch=target,v=v}
  M.preview=a
  local ok,why=pcall(function()
   assert(not r.GetParentTrack(t),"Close the last open track folder first.")
   field(t,"P_NAME","Audition - "..v.label)
   field(t,"P_EXT:FM_AUDITION",a.id)
   r.SetMediaTrackInfo_Value(t,"I_RECARM",0)
   r.SetMediaTrackInfo_Value(t,"I_RECINPUT",-1)
   local f=r.TrackFX_AddByName(t,v.name,false,-1)
   assert(f==0 and r.TrackFX_GetInstrument(t)==0,"Check the instrument installation or try another format.")
   if row then assert(r.FM_Tukan.recall(r,t,f,row),"Preset list changed. Reopen Tukan search.") end
   if v.maker=="SWAM" then a.expression=r.time_precise()+.55 end
   a.guid=r.TrackFX_GetFXGUID(t,f)
   assert(routes(owner)[target]==nil,"Destination changed.")
   local send=r.CreateTrackSend(owner,t)
   assert(send>=0 and r.SetTrackSendInfo_Value(owner,0,send,"I_SRCCHAN",-1) and
    r.SetTrackSendInfo_Value(owner,0,send,"I_MIDIFLAGS",target|32|(samples.routing.installed(owner) and (1<<14) or 0)),"MIDI routing failed.")
   tracks=routes(owner);assert(tracks[target]==t,"Slot changed.")
  end)
  if not ok then M.clearPreview();return message(tostring(why)) end
  if not search then open("Patch") end
 end
 local function chooseInstrument(v)
  if M.skipAudition then pick=v;savedOffset=offset;open("Copies");return end
  audition(v)
 end
 local function confirmPreview(t,name)
  local a=M.preview
  if not a or t~=a.t or a.src~=owner or a.ch~=target or r.GetPlayState()~=0 or routes(owner)[target]~=t then return end
  if r.TrackFX_GetCount(t)~=1 or r.TrackFX_GetFXGUID(t,0)~=a.guid then return message("Restore the original audition instrument first.") end
  local ok,c=r.GetTrackStateChunk(t,"",false)
  local fx=ok and c:match("\n<FXCHAIN\n.-\n(BYPASS .-\nWAK [^\n]*\n)>")
  if not fx then return message("Could not capture the instrument state. The plan is unchanged.") end
  pick={};for k,v in pairs(a.v) do pick[k]=v end
  pick.sound=fx;pick.title=name
  local idx=r.TrackFX_GetPresetIndex(t,0)
  if idx>=0 and not r.FM_Tukan.isInstrument(a.v.name) and select(2,r.TrackFX_GetPreset(t,0,""))==name and not (a.v.name..name):find("[%c]") then
   local path=r.GetResourcePath().."/Data/Frank-Mappa/local-presets.tsv"
   local line=a.v.name.."\t"..idx.."\t"..name
   local present=false;local file=io.open(path,"rb")
   if file then for old in file:lines() do if old==line then present=true;break end end;file:close() end
   if not present then file=io.open(path,"ab");if file then file:write(line,"\n");file:close() end end
  end
  M.clearPreview();tracks=routes(owner);open("Copies")
 end
 local function stage()
  tracks=routes(owner)
  if not pick or copies>capacity() then return message("These slots are no longer free. Check the plan.") end
  for ch=target,target+copies-1 do draft[ch]=pick;if roll then roll.slots[ch]=nil end end
  advance(target+copies);review()
 end
 local function build()
  if M.loading or not next(draft) then return end
  if r.GetPlayState()~=0 then return message("Stop transport before building.") end
  tracks=routes(owner)
  local batch={owner=owner,project=project,fx=M.fx}
  for ch=1,16 do
   if draft[ch] then
    if tracks[ch]~=nil then return message("Slot "..ch.." is occupied. Remove that entry before building.") end
    batch[#batch+1]={channel=ch,name=draft[ch].name,sound=draft[ch].sound,title=draft[ch].title}
   end
  end
  M.loading=batch;M.loadTime=r.time_precise()
  write(7,r.TrackFX_GetParam(owner,M.fx,18));write(5,4);write(6,98);write(4,#batch);write(3,3);write(1,read(1)+1)
  close()
 end
 function M.built(ch)
  draft[ch]=nil;if roll then roll.slots[ch]=nil end;M.after=M.after or ch
 end
 local inputs=router and router(r,field,section,message)
 local function reset()
  R={enabled=0,length=1,chance=100,density=25,lock=0,evolve=0,beats={},rests={},auto={}}
  bar=0;window=0;beatPage=0;lastBar=-1
 end
 local function commit(save)
  local parts={R.enabled,R.length,R.chance,R.density,R.lock,R.evolve}
  write(1300100,0);write(1300101,R.length);write(1300102,R.chance)
  for b=0,7 do
   write(1300110+b,R.beats[b] or 0);parts[#parts+1]=R.beats[b] or 0
   for i=b*1024,b*1024+1023 do
    local v=R.rests[i] and 1 or R.auto[i] and 2 or 0
    write(1300200+i,v)
   end
  end
  for i=0,8191 do if R.rests[i] or R.auto[i] then parts[#parts+1]=R.rests[i] and i+1 or -i-1 end end
  write(1300100,R.enabled)
  if save then r.SetProjExtState(0,section,"Rhythm",table.concat(parts,","));r.MarkProjectDirty(project) end
 end
 local function recall()
  reset()
  local _,s=r.GetProjExtState(0,section,"Rhythm")
  local t={};for v in s:gmatch("%-?%d+") do t[#t+1]=tonumber(v) end
  if #t>=14 then
   R.enabled,R.length,R.chance,R.density,R.lock,R.evolve=t[1],clamp(t[2],1,8),t[3],t[4],t[5],t[6]
   for i=0,7 do R.beats[i]=t[i+7] end
   for j=15,#t do local v=t[j];if v>0 then R.rests[v-1]=true else R.auto[-v-1]=true end end
  end
  commit(false)
 end
 local function steps() return clamp(math.ceil(read(1300106)/math.max(.000001,read(1300107))-.000001),1,1024) end
 local function randomize()
  if R.lock==1 then return end
  R.auto={}
  for b=0,R.length-1 do for i=0,steps()-1 do
   if math.random(100)<=R.density then R.auto[b*1024+i]=true end
  end end
 end
 local function deck(i,ticks)
  if not bank or not bank[i] then return end
  if ticks~=0 then samples.command(21,i*64+7,clamp(ticks,-100,100));return end
  local bit=1<<(i-1)
  if mask&bit==0 then
   local err=samples.routing.matrix()
   if err then return message(err) end
  end
  mask=mask~bit;r.TrackFX_SetParam(owner,M.fx,64,mask);r.MarkProjectDirty(project)
 end
 local makerColors={0x53caff,0xffad68,0x72e5b2,0xd1a2ff,0xff829d,0xffdc68}
 local function makerTitle(name)
  local special={GoranGrooves="Goran\nGrooves",Spectrasonics="Spectra\nsonics",["Other / Unknown"]="Other /\nUnknown"}
  if special[name] then return special[name] end
  local n=utf8.len(name)
  if not n or (n<=9 and not name:find(" ")) then return name end
  local mid=utf8.offset(name,math.ceil(n/2)+1) or #name+1
  local split
  for k in name:gmatch("() ") do if k>2 and k<#name-1 and (not split or math.abs(k-mid)<math.abs(split-mid)) then split=k end end
  return name:sub(1,(split or mid)-1).."\n"..name:sub(split and split+1 or mid)
 end
 local formatColors={JSFX=0x49c7ae,VST3=0x399bff,AU=0xffad26,VST2=0xc699ff,CLAP=0x45dfb5,LV2=0xff7eb6,DX=0xbdda5b}
 local function instrumentTitle(v)
  local label=v.label
  if v.maker=="SWAM" then label=label:gsub("^SWAM%s+","") end
  if label=="Model 84 Polyphonic Synthesizer" then return "Model 84\nPoly Synth" end
  if label=="Unfiltered Audio Battalion" then return "Unfiltered\nBattalion" end
  if v.maker=="GoranGrooves" then label=label:gsub("^Handy Drums%-%s*","") end
  if v.maker=="VSL" then label=label:gsub("^Vienna Synchron Player","Synchron"):gsub("^Vienna ","") end
  if v.maker=="Universal Audio" then label=label:gsub("^UADx ","") end
  if label:match("^Contrabassoon") then return (label:gsub("^Contrabassoon","Contra\nbassoon")) end
  if utf8.len(label) and utf8.len(label)>10 then return makerTitle(label) end
  return label
 end
 local function formatList()
  local available,choices={}, {}
  for _,v in ipairs(pool) do if v.maker==maker then available[v.format]=true end end
  for i=2,#formats do if available[formats[i]] then choices[#choices+1]=i end end
  if not maker then format=1 elseif not available[formats[format]] then format=choices[1] or 1 end
  return choices
 end
 -- Quickies only stages draft entries. The existing Build action owns all track changes.
 local presets={
  {"String\nQuartet","violin","violin","viola","cello"},
  {"Brass\nQuartet","trumpet","french horn f","tenor trombone","bass tuba"},
  {"Woodwind\nQuintet","flute","oboe","clarinet","bassoon","french horn f"},
  {"Sax\nQuartet","soprano sax","alto sax","tenor sax","baritone sax"}
 }
 local randomCount=1
 local function freeSlots()
  local slots={}
  for delta=0,15 do
   local ch=(target+delta-1)%16+1
   if available(ch) then slots[#slots+1]=ch end
  end
  return slots
 end
 local function quick(n,preset,again)
  if M.loading then return end
  tracks=routes(owner)
  local slots=freeSlots()
  local company,fmt=maker,format
  if again then
   slots={};company,fmt=roll.company,roll.fmt
   for ch=1,16 do
    if roll.slots[ch] and draft[ch]==roll.slots[ch] and tracks[ch]==nil then slots[#slots+1]=ch end
   end
   n=#slots
  end
  if n<1 or #slots<n then return message("Not enough free destinations. Check the plan.") end
  browse()
  local entries,seen,solo={},{},{}
  for _,v in ipairs(pool) do
   if (not company or v.maker==company) and (fmt==1 or v.format==formats[fmt]) and not seen[v.key] then
    seen[v.key]=true;entries[#entries+1]=v
    local name=v.label:lower():gsub("^swam%s+",""):gsub("%s+%d+$","")
    solo[name]=v
   end
  end
  if #entries==0 then return message("No instruments available for this selection.") end
  local picks,groups,brands={},{},{}
  for i=1,n do
   if preset then
    local term=preset[i+1]
    picks[i]=solo[term]
    if not picks[i] then return message("Missing SWAM "..term.." in "..formats[fmt]..". Plan unchanged.") end
   else
    -- Draw a company first so large catalogs do not crowd out smaller ones.
    if #brands==0 then
     for _,v in ipairs(entries) do
      if not groups[v.maker] then groups[v.maker]={};brands[#brands+1]=v.maker end
      local group=groups[v.maker];group[#group+1]=v
     end
    end
    local b=math.random(#brands)
    local group=groups[brands[b]]
    local j=math.random(#group)
    if again and draft[slots[i]].key==group[j].key then
     if #group>1 then j=j%#group+1
     elseif #brands>1 then b=b%#brands+1;group=groups[brands[b]];j=math.random(#group) end
    end
    picks[i]=table.remove(group,j)
    if #group==0 then groups[brands[b]]=nil;table.remove(brands,b) end
   end
  end
  if not preset then roll={company=company,fmt=fmt,slots={}} end
  for i,v in ipairs(picks) do
   draft[slots[i]]=v
   if not preset then roll.slots[slots[i]]=v end
  end
  if not again then savedOffset=quickOffset;advance(slots[n]+1) end
  review()
 end
 -- Each descriptor holds the JSFX slider number, title, tick size and unit.
 local banks={
  {"Mix",{7,"Volume",.5,"dB"},{8,"Pan",1},{58,"Coarse",1,"st"},{59,"Fine",1,"ct"},{64,"Velocity",1,"%"},{37,"Master",1,"%"}},
  {"Keyboard",{47,"Root"},{48,"Low"},{49,"High"},{50,"Channel"},{53,"Voices"},{67,"Bend",1,"st"}},
  {"Waveform",{13,"Start",.1,"%"},{14,"End",.1,"%"},{70,"Fade In",.1,"%"},{71,"Fade Out",.1,"%"},{-1,"Zoom"},{-2,"Scroll"}},
  {"Envelope",{60,"Attack",1,"ms"},{61,"Decay",1,"ms"},{62,"Sustain",1,"%"},{63,"Release",1,"ms"},{65,"Cutoff",10,"Hz"},{66,"Resonance",1,"%"}},
  {"Loop",{55,"Loop In",.1,"%"},{56,"Loop Out",.1,"%"},{57,"Crossfade",.1,"ms"},{25,"Beats"},{26,"Slices"},{27,"Echo",1,"%"}},
  {"Effects",{2,"Speed",.01,"oct"},{3,"Grain pitch",.1,"st"},{4,"Formant",.1,"st"},{12,"Glitch"},{6,"Chaos"},{23,"Drive"}},
  {"Grain",{5,"Mix"},{15,"Size",1,"ms"},{16,"Scatter"},{17,"Density"},{18,"Motion"},{19,"LFO",.01,"Hz"}},
  {"Tone",{20,"Bits"},{21,"Reduction"},{22,"Ring",5,"Hz"},{34,"Shift",1,"Hz"},{35,"Resonance"},{36,"Resonator",5,"Hz"}},
  {"Space",{24,"Width",1,"%"},{29,"Brightness"},{30,"Morph"},{27,"Echo"},{8,"Pan"},{7,"Volume",.5,"dB"}}
 }
 local bankIndex,zoom,scroll=1,1,0
 samples.show=function()
  if read(65)~=9 then return samples.editor() end
  bankIndex,zoom,scroll=1,1,0
  open("Sampler")
 end
 local function samplerPanel(key,dial)
  local n=math.floor(read(1000005))
  local d=bank[n]
  local b=banks[bankIndex]
  local kit=read(1328000)==1
  if learnUntil and (read(1328001)~=n or read(1000049)~=1 or r.time_precise()>learnUntil) then disarm() end
  if learnUntil and read(1328002)>0 then
   local k=math.floor(read(1328002))
   disarm()
   local slot
   if not d then return end
   for i,other in pairs(bank) do
    if read(1328010+i)==k then kitWarning=pitch(k).." taken" end
    for z=1,16 do
     local note=samples.zone(other.track,z)
     if note==k then kitWarning=pitch(k).." taken" end
     if i==n and note==0 and not slot then slot=z end
    end
   end
   local primary=read(1328010+n)==0 and select(2,r.GetSetMediaTrackInfo_String(d.track,"P_EXT:FrankMappaSamplePath","",false))==""
   if primary then slot=nil elseif not slot then kitWarning="Deck full" end
   if not kitWarning then
    samples.browse(d,"Load WAV for "..pitch(k),function(track)
     if track~=d.track then return end
     if not slot then saveKit(n,k) end
     focus[n]=slot or 0
     samples.command(15,n,0)
     zoom,scroll=1,0
    end,slot,k)
   end
  end
  local function tile(i,name,fn,color,on)
   key(i,name,fn,on);keys[i][4]=color
  end
  local lilac=0xbca2ff
  local function cycle(delta)
   bankIndex=(bankIndex-1+delta)%#banks+1
  end
  tile(17,"Encoder\n"..b[1],function()cycle(1)end,lilac)
  tile(33,"← Back",close,lilac)
  tile(35,reveal and "Fewer\nControls" or "More\nControls",function()reveal=not reveal end,lilac)
  tile(34,"Banks\n"..bankIndex.."/"..#banks,function()cycle(-1)end,lilac)
  if reveal then
   tile(kit and 16 or 8,"Tabs",function()close();write(1312011,2);write(1312010,9)end,lilac)
   tile(26,"Manual",function()write(1101040,origin+1);write(10,read(10)+1)end,lilac)
  end
  for i=1,6 do
   local deck=bank[i]
   local path=deck and select(2,r.GetSetMediaTrackInfo_String(deck.track,"P_EXT:FrankMappaSamplePath","",false)) or ""
   local title=(path:match("[^/]+$") or (deck and "Empty" or "Missing")):gsub("%.[Ww][Aa][Vv]$",""):gsub("^%d+ +",""):gsub("%c"," ")
   if utf8.len(title) and utf8.len(title)>12 then title=title:sub(1,utf8.offset(title,12)-1).."…" end
   local assigned=math.floor(read(1328010+i))
   local tag=kit and assigned>0 and (" "..pitch(assigned)) or ""
   tile(i-1,"Deck "..i..(kit and deck and samples.zone(deck.track,1)>0 and " +" or "").."\n"..title,deck and function() disarm();samples.command(15,i,0);zoom,scroll=1,0 end,i==n and 0x46ddff or 0x224caa,i==n)
  end
  waveText=nil
  if not d or not r.ValidatePtr2(0,d.track,"MediaTrack*") then write(1325000,0);return end
  local function val(p) return (r.TrackFX_GetParam(d.track,d.fx,p-1)) end
  local function cmd(p) return function()samples.command(16,n*64+p,0)end end
  local function toggle(i,label,p)
   local on=val(p)>0
   tile(i,label.."\n"..(on and "ON" or "OFF"),function()samples.adjust(d,p,on and 0 or 1,true)end,on and 0x19ed70 or 0xff3348,on)
  end
  tile(9,"Load WAV\nDeck "..n,function()disarm();local slot=kit and focus[n] or 0
   if slot>0 then samples.browse(d,nil,nil,slot,samples.zone(d.track,slot)) else samples.browse(d) end;zoom,scroll=1,0 end,lilac)
  local selectedZone=kit and focus[n] or 0
  local audition=kit and (selectedZone==0 and read(1328010+n) or samples.zone(d.track,selectedZone)) or 0
  if audition>0 then
   tile(10,"Play\n"..pitch(audition),function()write(1329400+n,audition)end,0x49e7c0)
  else tile(10,"Play\nDeck "..n,cmd(36),0x49e7c0,val(1)>0) end
  tile(11,"Stop\nDeck "..n,cmd(37),0xff786e)
  tile(12,"Target\n"..(read(1000049)==1 and "Sampler" or "Matrix"),function()samples.command(22,4,0)end,lilac)
  tile(6,"Single Note\n"..(kit and "ON" or "OFF"),function()
   disarm()
   if not kit and read(1000049)~=1 then samples.command(22,4,0) end
   write(1328000,kit and 0 or 1)
   r.SetProjExtState(project,"FrankMappaSamples","DrumKit",kit and "0" or "1")
   r.MarkProjectDirty(project)
  end,kit and 0x19ed70 or 0xff3348,kit)
  if kit then
   local waiting=learnUntil~=nil
   local list={0}
   for i=1,16 do if samples.zone(d.track,i)>0 then list[#list+1]=i end end
   local z=focus[n] or 0
   if z>0 and samples.zone(d.track,z)==0 then z=0;focus[n]=0 end
   local assigned=z==0 and math.floor(read(1328010+n)) or samples.zone(d.track,z)
   if #list>1 then
    local name=z==0 and select(2,r.GetSetMediaTrackInfo_String(d.track,"P_EXT:FrankMappaSamplePath","",false)) or select(2,samples.zone(d.track,z))
    tile(13,"Next key\n"..(name:match("([^/]+)%.[Ww][Aa][Vv]$") or "Base"):sub(1,11),function()
     for j,v in ipairs(list) do if v==z then focus[n]=list[j%#list+1];break end end
    end,lilac)
   end
   tile(7,"Learn Note\n"..(waiting and "ON" or "OFF"),function()
    disarm()
    if waiting then return end
    if read(1000049)~=1 then kitWarning="Set Target";return end
    if r.GetPlayState()~=0 then kitWarning="Stop first";return end
    learnUntil=r.time_precise()+30;write(1328001,n)
   end,waiting and 0x19ed70 or 0xff3348,waiting)
   tile(8,"Note\n"..(waiting and "Play a key" or kitWarning or (assigned>0 and pitch(assigned) or "Unset")),nil,0x46ddff)
   if reveal and assigned>0 then tile(32,"Clear key\nD"..n,function()disarm();if z==0 then saveKit(n,0) else samples.clearZone(d,z,function()focus[n]=0 end) end end,0xff786e) end
  else
  tile(13,"Keys\n"..(val(69)==1 and "Instrument" or "One Shot"),function()
   samples.adjust(d,69,1-val(69),true);samples.adjust(d,46,1,true)
  end,0x46ddff)
  end
  toggle(14,"Mute",28);toggle(15,"Solo",31)
  tile(18,"Waveform",function()bankIndex=3 end,lilac)
  tile(19,"Loop\n"..({"One Shot","Wrap","Ping Pong"})[1+math.floor(val(9))],cmd(9),0x49e7c0)
  toggle(20,"Reverse",10)
  if reveal then
   toggle(21,"Keyboard",46);toggle(22,"Fixed pitch",51);toggle(23,"Sustain",52);toggle(24,"Key loop",54)
   tile(27,"Editor",samples.editor,lilac);tile(28,"Deck FX",cmd(35),lilac)
   tile(29,"Freeze\n"..({"Off","Grain","Spectral"})[1+math.floor(val(11))],cmd(11),0x49e7c0)
   toggle(30,"FX bypass",39)
   tile(31,"Master\nStop",function()samples.command(19,0,0)end,0xff786e)
  end
  for j=2,7 do
   local a=b[j];local p,title,step,unit=table.unpack(a)
   local mix=kit and audition>0 and (p==7 or p==8) and (1329000+n*40+2*selectedZone+p-7)
   if mix then title=p==7 and "Key Vol" or "Key Pan" end
   local v=mix and read(mix) or p==-1 and zoom or p==-2 and scroll*100 or val(p)
   local text=("%.2f"):format(v):gsub("0+$",""):gsub("%.$","")..(unit or "")
   if p==-1 then text=text.."x" elseif p==-2 then text=text.."%" elseif p==50 and v==0 then text="Omni" end
   local low,high=0,100
   if mix then low,high=p==7 and -60 or -100,p==7 and 10 or 100 elseif p==-1 then low,high=1,32
   elseif p==-2 then high=100*(1-1/zoom)
   else local _,mn,mx=r.TrackFX_GetParam(d.track,d.fx,p-1);low,high=mn,mx end
   local pos=high>low and clamp((v-low)/(high-low),0,1) or 0
   dial(j-2,title,text,function(t)
    if not t or t==0 then return end
    if mix then
     local x=clamp(read(mix)+t*step,low,high)
     write(mix,x)
     r.SetProjExtState(project,"FrankMappaSamples","KeyMix"..mix,tostring(x))
     r.MarkProjectDirty(project)
    elseif p==-1 then
     local mid=scroll+.5/zoom
     zoom=clamp(zoom+t,1,32);scroll=clamp(mid-.5/zoom,0,1-1/zoom)
    elseif p==-2 then scroll=clamp(scroll+t/(20*zoom),0,1-1/zoom)
    elseif p==37 then samples.command(20,0,t)
    else
     local cur,lo,hi=r.TrackFX_GetParam(d.track,d.fx,p-1)
     if p==13 then hi=val(14)-.1 elseif p==14 then lo=val(13)+.1
     elseif p==48 then hi=val(49) elseif p==49 then lo=val(48)
     elseif p==55 then hi=val(56)-.1 elseif p==56 then lo=val(55)+.1
     elseif p==70 then hi=100-val(71) elseif p==71 then hi=100-val(70) end
     local delta=t*(step or 1)
     if p==65 then delta=t*math.max(1,math.floor(cur*.03)) end
     samples.adjust(d,p,clamp(cur+delta,lo,hi),false)
    end
   end)
   dials[j-2].position=pos
  end
  if bankIndex~=3 then write(1325000,0);return end
  local start,finish=val(13)/100,val(14)/100
  local range=finish-start
  local marks={start,finish,start+range*val(70)/100,finish-range*val(71)/100}
  local plot={}
  for i,v in ipairs(marks) do
   local x=(v-scroll)*zoom;write(1325003+i,x);plot[i]=("%.6f"):format(x)
  end
  write(1325001,zoom);write(1325002,scroll);write(1325000,n)
  local base=1325100+400*n
  for i=0,383 do plot[i+5]=tostring(math.floor(clamp(read(base+i),0,1)*99)) end
  waveText=table.concat(plot,",")
 end

 -- Local discovery only. A search never scans third-party binaries by opening them.
 local finder=r.FM_Finder
 local function beginSearch()
  if not finder or not r.FM_Tukan then return end
  if not available(target) and not advance(1) then return message("Select a free slot.") end
  if r.GetPlayState()~=0 then return message("Stop playback to audition.") end
  local a={model="Master Search",parent=page}
  local function selectRow(x)
   if r.GetPlayState()~=0 then return end
   a.finder.current=x;a.finder.status="Loading";a.pending=x;a.at=r.time_precise()+.24;a.ready=nil
  end
  finder.bind(a,nil,selectRow,function(add)
   local function register(row)
    row.model=row.v.label;row.maker=row.v.maker
    add(row,row.name,row.maker,(row.i or 0)+1,row.model)
   end
   for _,v in ipairs(pool) do
    if not r.FM_Tukan.isInstrument(v.name) then register({v=v,name=v.label}) end
   end
   for _,x in ipairs(r.FM_Tukan.index(r,pool)) do register(x) end
   local path=r.GetResourcePath().."/Data/Frank-Mappa/local-presets.tsv"
   local file=io.open(path,"rb")
   if file then
    local by={};for _,v in ipairs(pool)do by[v.name]=v end
    for line in file:lines() do
     local fx,i,name=line:match("^([^\t]+)\t(%d+)\t(.+)$")
     if by[fx] then register({v=by[fx],name=name,i=tonumber(i)}) end
    end
    file:close()
   end
  end)
  if not a.finder then return message("No instruments found. Check REAPER's FX browser.") end
  a.finder.master=true;a.finder.focus=true
  finder.filter(a.finder);open("Master");M.search=a
 end
 local function masterControls(key,dial)
  local a=M.search;local s=a.finder
  local function step(n)
   if n==0 then
    if not (M.preview and not M.preview.expression and a.ready and s.current==a.ready and s.positions[a.ready]) then return end
    local u=M.preview.t
    if not r.ValidatePtr2(project,u,"MediaTrack*") then return end
    if a.ready.i and (r.TrackFX_GetPresetIndex(u,0)~=a.ready.i or select(2,r.TrackFX_GetPreset(u,0,""))~=a.ready.name) then return message("The preset changed. Select the sound again.") end
    local _,label=info(u)
    confirmPreview(u,a.ready.i and a.ready.name or label or a.ready.v.label)
    if page=="Copies" then copies=1;stage() end
   elseif #s.list>0 then
    local pos=s.positions[s.current] or (n>0 and 0 or 1)
    s.apply(s.list[1+(pos-1+n)%#s.list].id);s.follow=true
   end
  end
  local function family(n)
   local j=1;for i,v in ipairs(s.families) do if v==s.family then j=i end end
   s.family=n==0 and "All" or s.families[(j-1+n)%#s.families+1];finder.filter(s)
  end
  key(0,"Back",function()open(a.parent)end)
  key(1,"Search",function()
   local ok,q=r.GetUserInputs("Master Search",1,"Name or maker,extrawidth=200",s.query)
   if ok then s.query=q;finder.filter(s) end
   s.focus=true;s.open=true
  end,true)
  key(2,"Slot\n"..target,nil)
  key(3,"Results\n"..#s.list,nil)
  key(4,s.current and s.current.model or "Instrument",nil)
  key(5,s.current and s.current.name or "Patch",function()step(0)end,true)
  key(6,s.status or "Choose",nil,a.ready~=nil)
  key(7,"Clear",function()s.query="";s.bank="All";family(0)end)
  local pos=s.positions[s.current] or 1
  local first=math.max(1,math.min(#s.list-15,pos-7))
  for i=0,15 do
   local x=s.list[first+i]
   if x then key(9+i%8+9*(i//8),x.name.."\n"..x.id.model,function()s.apply(x.id)end,x.id==s.current) end
  end
  dial(0,"Patch",s.current and s.current.name or "Browse",step)
  dial(3,"Family",s.family,family)
 end
 local function pumpSearch(now)
  local a=M.search
  if not a or page~="Master" then return end
  finder.tick(a)
  local x=a.pending
  if not x or now<a.at or r.GetPlayState()~=0 then return end
  a.pending=nil
  if not a.finder.positions[x] then a.finder.status="Choose";return end
  M.clearPreview();tracks=routes(owner)
  audition(x.v,x,true)
  if M.preview then
   a.finder.status=M.preview.expression and "Loading" or "Ready";a.ready=x
  else a.finder.status="Unavailable" end
 end

 local function render()
  keys={};dials={}
  local function key(i,title,fn,lit) keys[i]={title,fn,lit} end
  local function dial(i,title,value,fn) dials[i]={title.."\n"..value,fn} end
  if page=="Sampler" then samplerPanel(key,dial);return end
  local function back()
   if editing and page=="Manufacturers" then review()
   elseif page=="Instruments" then open("Manufacturers");offset=libraryOffset
   elseif page=="Patch" and patchParent=="Ensemble" then review()
   elseif page=="Patch" and (patchParent=="Instruments" or patchParent=="Manufacturers") then open(patchParent);offset=patchOffset
   elseif page=="Patch" then open("Manufacturers")
   else close() end
  end
  key(0,"Back",back)
  local pages,current=1,1
  local function list(entries)
   local size=23
   pages=math.max(1,math.ceil(#entries/size))
   offset=clamp(offset,0,(pages-1)*size)
   current=offset//size+1
   local n=offset
   for i=3,28 do
    if i%9~=8 then n=n+1;keys[i]=entries[n] end
   end
  end
  if page=="Master" then masterControls(key,dial)
  elseif page=="Manufacturers" or page=="Instruments" then
   local entries,seen={},{}
   local choices=formatList()
   if not editing then key(2,"Quickies",function() quickOffset=offset;randomCount=1;open("Quickies") end) end
   for _,v in ipairs(pool) do
    local id=maker and v.key or v.maker
    if (not maker or maker==v.maker) and (format==1 or formats[format]==v.format) and not seen[id] then
     seen[id]=true
     if maker then entries[#entries+1]={instrumentTitle(v),function() chooseInstrument(v) end,false,true,v.label}
     else entries[#entries+1]={makerTitle(id),function() maker=id;open("Instruments") end,false,true} end
    end
   end
   table.sort(entries,function(a,b) return (a[5] or a[1]):lower()<(b[5] or b[1]):lower() end);list(entries)
   if maker=="Tukan" and r.FM_Tukan then
    key(2,M.tukResults and "Clear\nSearch" or "Search\nSounds",function()
     if M.tukResults then M.tukResults=nil;offset=0;return end
     local ok,q=r.GetUserInputs("Search Tukan sounds",1,"Name or instrument,extrawidth=150","")
     if not ok then return end
     local results={}
     for _,row in ipairs(r.FM_Tukan.index(r,pool)) do
      if (row.name.." "..row.v.label):lower():find(q:lower(),1,true) then
       results[#results+1]={row.name.."\n"..row.v.label,function()audition(row.v,row)end,false,true}
      end
     end
     if #results==0 then return message("No Tukan matches. Try a shorter name.") end
     M.tukResults=results;offset=0
    end)
    if M.tukResults then
     for i=3,28 do if i%9~=8 then keys[i]=nil end end
     list(M.tukResults)
    end
   end
   if not maker then
    key(1,"Master\nSearch",beginSearch,true)

    key(31,"System\nCheck",function()open("System")end)
    key(29,"Flex Rack",function()
     local rack,synth
     for _,v in ipairs(pool) do
      if v.label:lower():match("^reason rack plugin$") then rack=rack or v end
      if v.label:lower()=="reasynth" then synth=v end
     end
     local v=rack or (r.FM_Tukan and r.FM_Tukan.pick(pool)) or synth
     if not v then return message("Rescan your instruments in REAPER preferences.") end
     maker=v.maker;chooseInstrument(v)
    end)
   end
   if maker and not M.tukResults then
    key(29,M.skipAudition and "Default\nOnly" or "Audition\nOn",function()M.skipAudition=not M.skipAudition end,not M.skipAudition)
   end
   if maker and #choices>0 then
    key(31,formats[format]..(#choices>1 and " ›" or ""),#choices>1 and function()
     for j,v in ipairs(choices) do if v==format then format=choices[j%#choices+1];break end end
     offset=0
    end or nil,true)
    keys[31][4]=formatColors[formats[format]]
   end
   if next(draft) then key(30,"← Back\nto Plan",review) end
   if not next(draft) and not editing then
    key(30,"Classic\nBrowser",function() close();write(7,r.TrackFX_GetParam(owner,M.fx,18));write(5,4);write(6,99);write(4,r.TrackFX_GetParam(owner,M.fx,17));write(3,3);write(1,read(1)+1) end)
   end
   if not editing and tracks[target] then key(1,"Patches",function() open("Patch") end) end
   if editing then key(30,"← Cancel\nChange",review) end
  elseif page=="System" then
   key(0,"Back",function()open("Manufacturers")end)
   key(3,"Rescan",function()browse();if inputs then inputs.scan() end end)
   local swam,rack,synth,sampler=false,false,false,false
   for _,v in ipairs(pool)do
    local x=v.label:lower()
    if v.maker=="SWAM" then swam=true end
    if x=="reason rack plugin" then rack=true end
    if x=="reasynth" then synth=true end
    if x:find("reasamplomatic",1,true) then sampler=true end
   end
   local tuk=r.FM_Tukan and r.FM_Tukan.pick(pool)
   key(13,"Tukan\n"..(tuk and "Found" or "Get"),function() if r.FM_Tukan then r.FM_Tukan.offer(r) end end)
   key(9,"SWAM\n"..(swam and "Found" or "Optional"))
   key(10,"Flex Rack\n"..(rack and "Reason" or tuk and "Tukan" or synth and "ReaSynth" or "Scan FX"))
   key(11,"ReaSynth\n"..(synth and "Found" or "Missing"))
   key(12,"WAV player\n"..(sampler and "RS5k" or "Discs"))
   key(18,"MIDI ports\n"..r.GetNumMIDIInputs())
   key(19,"Rea-Sixty\n"..(r.NamedCommandLookup("_REASIXTY_TOGGLE_SETTINGS")>0 and "Found" or "Optional"))
   key(20,"Control\nMouse")
  elseif page=="Quickies" then
   local slots=freeSlots()
   local free=#slots
   if free>0 then target=slots[1] end
   randomCount=clamp(randomCount,1,math.max(1,free))
   local function stageRandom(n)
    tracks=routes(owner)
    local current=freeSlots()
    for i=1,n do
     if not slots[i] or current[i]~=slots[i] then return message("Destinations changed. Please review the free slots.") end
    end
    quick(n)
   end
   key(0,"Back",function() open(maker and "Instruments" or "Manufacturers");offset=quickOffset end)
   key(3,maker and makerTitle(maker) or "Mix All\nCompanies",nil,true)
   if maker=="SWAM" then
    for i,p in ipairs(presets) do key(i+3,p[1],free>=#p-1 and function() quick(#p-1,p) end or nil) end
   end
   key(1,"Free\n"..free,nil,true)
   local selected={}
   for i=1,math.min(randomCount,free) do selected[slots[i]]=true end
   for ch=1,16 do
    local i=9+(ch-1)%8+9*((ch-1)//8)
    if available(ch) then
     local prefix=ch==target and " Start" or selected[ch] and " Pick" or ""
     key(i,ch..prefix.."\nFree",function() target=ch end,selected[ch])
     keys[i][4]=0x19ed70
    else
     local planned=draft[ch]
     local name=planned and instrumentTitle(planned) or (tracks[ch] and field and field(tracks[ch],"P_NAME"))
     if not name or name=="" then name="Occupied" end
     name=name:gsub("[%c]"," ")
     if utf8.len(name) and utf8.len(name)>13 then name=name:sub(1,utf8.offset(name,13)-1).."…" end
     key(i,ch..(planned and " Planned" or "").."\n"..name,nil)
     keys[i][4]=0xff3348
    end
   end
   if next(draft) then key(30,"← Back\nto Plan",review) end
   key(32,"Random\nAll Free",free>0 and function() stageRandom(free) end)
   key(31,"Add to\nPlan",free>0 and function() stageRandom(randomCount) end,true)
   dial(0,"Start",slots[1] or "Full",free>0 and function(n) target=slots[1+n%free] end)
   dial(1,"Random",free>0 and randomCount or 0,free>0 and function(n) randomCount=clamp(randomCount+n,1,free) end)
   dial(2,"Free",free);dial(3,"Planned",countPlan());dial(4,"Format",formats[format])
  elseif page=="Copies" then
   key(0,"Back",function() pick=nil;open(maker and "Instruments" or "Manufacturers");offset=savedOffset end)
   key(3,pick.title and makerTitle(pick.title) or instrumentTitle(pick),nil,true)
   key(4,pick.format,nil,true)
   key(5,"Slots\n"..target.."–"..(target+copies-1),nil,true)
   key(6,"Copies\n"..copies,function() copies=copies%math.max(1,capacity())+1 end)
   key(31,editing and "Save\nChange" or "Add to\nPlan",stage,true)
   for n=1,16 do
    if n<=capacity() then key(9+(n-1)%8+9*((n-1)//8),tostring(n),function() copies=n end,n==copies) end
   end
   key(30,"← Back\nto Plan",review)
  elseif page=="Ensemble" then
   local n=countPlan()
   local function more()
    if not available(target) and not advance(1) then return message("All 16 slots are assigned.") end
    if maker then open("Instruments");offset=savedOffset else open("Manufacturers") end
   end
   key(0,"Back",function() if maker then open("Instruments");offset=savedOffset else open("Manufacturers") end end)
   key(3,"Add\nMore",more)
   key(4,"Other\nLibrary",function() if not available(target) then advance(1) end;open("Manufacturers") end)
   key(5,"Planned\n"..n,nil,true)
   key(6,"Master\nSearch",beginSearch,true)
   key(2,"Quickies",function()quickOffset=0;randomCount=1;open("Quickies")end)
   if roll and next(roll.slots) then key(7,"Reroll",function() quick(nil,nil,true) end) end
   if n>0 then
    key(27,"Build\nEnsemble",build,true)
    key(30,"Clear\nPlan",function() if r.ShowMessageBox("Clear planned instruments? Loaded tracks will stay in place.","Frank Mappa",1)==1 then draft={};roll=nil;advance(1) end end)
   end
   for ch=1,16 do
    local slot=9+(ch-1)%8+9*((ch-1)//8)
    local v=draft[ch]
    if v then
     local label=v.title or instrumentTitle(v):gsub("\n"," ")
     key(slot,ch.." · "..v.format.."\n"..label,function() editing=ch;target=ch;open("Edit Slot") end,true)
    elseif tracks[ch]~=nil then
     key(slot,ch.."\nLoaded",tracks[ch] and function() target=ch;open("Patch") end or nil)
    else key(slot,ch.."\nFree",function() target=ch;more() end) end
   end
   dial(2,"Planned",n);dial(3,"Slots","1–16")
  elseif page=="Edit Slot" then
   key(0,"Back",review);key(3,instrumentTitle(draft[editing]),nil,true)
   key(4,"Slot\n"..editing,nil,true)
   key(5,"Change",function() copies=1;open("Manufacturers") end)
   key(6,"Remove",function() draft[editing]=nil;if roll then roll.slots[editing]=nil end;review() end)
  elseif page=="Patch" then
   local t=tracks[target]
   local fx=t and r.ValidatePtr2(project,t,"MediaTrack*") and r.TrackFX_GetInstrument(t) or -1
   if fx<0 or (M.preview and (M.preview.t~=t or r.TrackFX_GetFXGUID(t,fx)~=M.preview.guid)) then back();return end
   local idx,count=r.TrackFX_GetPresetIndex(t,fx)
   local model,label,guid=info(t)
   local valid=idx>=0 and idx<count
   local number=valid and string.format("#%02d",idx+1) or "Current"
   if not label or label:lower():match("^default$") then label=(model or "Sound")..(valid and " "..number or "") end
   local function accept(manual)
    if r.GetPlayState()~=0 or routes(owner)[target]~=t or r.TrackFX_GetFXGUID(t,fx)~=guid then return message("Stop and check the audition slot.") end
    if M.preview then
     if manual then
      local ok,text=r.GetUserInputs("Capture Patch",1,"Patch name,extrawidth=220",label)
      if not ok or not text:match("%S") then return end
      label=text
     end
     confirmPreview(t,label)
    else capture(t,manual,label) end
   end
   local function choose(n)
    if n==0 then return accept(false) end
    if count<1 or r.GetPlayState()~=0 or r.TrackFX_GetFXGUID(t,fx)~=guid then return end
    local pos,total=r.TrackFX_GetPresetIndex(t,fx)
    if total~=count then return end
    if pos<0 or pos>=total then pos=n>0 and -1 or 0 end
    local want=(pos+n)%total
    if M.preview and M.preview.v.maker=="SWAM" then M.preview.expression=r.time_precise()+.55 end
    if not r.TrackFX_SetPresetByIndex(t,fx,want) or r.TrackFX_GetPresetIndex(t,fx)~=want then
     message("REAPER could not confirm that preset. Use Native Browser and check the sound.")
    end
   end
   key(1,makerTitle(model or "Instrument"),nil,true)
   key(3,"Native\nBrowser",function()r.TrackFX_Show(t,fx,3)end)
   key(4,"Capture\nPatch",function()accept(true)end)
   key(5,makerTitle(label),function()accept(false)end,true)
   key(6,number,nil,true)
   key(7,count>0 and ("Host\n"..count) or "Native",nil)
   key(13,M.preview and "Use sound" or "Confirm",function()accept(false)end,true)
   dial(0,count>0 and "Patch" or "Use sound",count>0 and number or "Press",choose)
   if count>0 then
    key(9,"Go to #",function()
     local ok,num=r.GetUserInputs("Go to preset",1,"Number 1 to "..count,"")
     local j=tonumber(num)
     if ok and j and j%1==0 and j>=1 and j<=count then
      local now=r.TrackFX_GetPresetIndex(t,fx)
      if now<0 or now>=count then choose(j) elseif j~=now+1 then choose(j-1-now) end
     end
    end)
   end
  elseif page=="Controllers" or page=="Surfaces" or page=="Guitar Audio" then
   if inputs then inputs.render(page,owner,key,dial,list,open,makerTitle) end
  elseif page=="SEQ RHYTHM" then
   local function edit(fn) return function(n) fn(n);commit(true) end end
   local beats=clamp(math.floor(read(1300105)),1,32)
   local function toggle(i,k,label) key(i,label,edit(function() R[k]=1-R[k] end),R[k]==1) end
   toggle(1,"enabled","Rhythm");toggle(2,"lock","Lock");toggle(3,"evolve","Evolve")
   key(4,"Generate",R.lock==0 and edit(randomize));key(5,"Reset",edit(reset))
   for i,label in ipairs({"All","Odd","Even"}) do key(5+i,label,edit(function()
    R.beats[bar]=i==1 and 0 or i==2 and 0xaaaaaaaa or 0x55555555 end)) end
   if beatPage>=beats then beatPage=0 end
   for i=0,7 do local b=beatPage+i;if b<beats then
    key(9+i,"Beat "..(b+1),edit(function() R.beats[bar]=(R.beats[bar] or 0)~(1<<b) end),((R.beats[bar] or 0)&(1<<b))==0)
   end end
   key(17,"Beats ›",function() beatPage=beatPage+8 end)
   if window>=steps() then window=0 end
   for i=0,13 do local j=window+i;local at=bar*1024+j
    if j<steps() then key(18+i,"Step "..(j+1).."\n"..(R.rests[at] and "Rest" or R.auto[at] and "Random" or "Play"),
     edit(function() R.rests[at]=not (R.rests[at] or R.auto[at]);R.auto[at]=nil end),not R.rests[at] and not R.auto[at]) end
   end
   key(32,"Steps ›",function() window=window+14 end)
   key(33,"Edit bar\n"..(bar+1),function() bar=(bar+1)%R.length end)
   key(34,"Tuplet",function() r.TrackFX_SetParam(owner,M.fx,28,math.floor(r.TrackFX_GetParam(owner,M.fx,28))==2 and 0 or 2) end,r.TrackFX_GetParam(owner,M.fx,28)==2)
   for i,k in ipairs({"chance","density","length"}) do dial(i-1,k,R[k],edit(function(n) R[k]=clamp(R[k]+n,k=="length" and 1 or 0,k=="length" and 8 or 100);bar=bar%R.length end)) end
   for i,k in ipairs({27,29,30}) do local v,lo,hi=r.TrackFX_GetParam(owner,M.fx,k)
    dial(i+2,({"Division","Tuplet notes","In time of"})[i],math.floor(v),function(n) r.TrackFX_SetParam(owner,M.fx,k,clamp(v+n,lo,hi)) end)
   end
  end
  if page=="Manufacturers" or page=="Instruments" or page=="Copies" or page=="Ensemble" then
   local function start(delta)
    if editing then return end
    target=clamp(target+delta,1,16)
    copies=clamp(copies,1,math.max(1,capacity()))
   end
   local function quantity(delta)
    copies=clamp(copies+delta,1,math.max(1,capacity()))
   end
   local cap=capacity()
   copies=clamp(copies,1,math.max(1,cap))
   key(32,(editing and "Editing" or "Start").."\n"..target,not editing and function() start(target==16 and -15 or 1) end or nil)
   dial(0,"Start",target,start)
   if page~="Ensemble" then
    dial(1,"Copies",cap>0 and copies or "Busy",quantity)
    if cap>0 then dial(2,"Through",target+copies-1) end
    dial(3,"Planned",countPlan())
   end
  end
  if not page then return end
  local extra={}
  local function hide(i)
   if keys[i] then
    extra[#extra+1]=keys[i]
    if not reveal then keys[i]={"•",nil,false,0xbca2ff} end
   end
  end
  if page=="Controllers" then
   keys[1],keys[2],keys[33],keys[34]=keys[33],keys[34],nil,nil
   hide(32)
  elseif page=="SEQ RHYTHM" then
   -- Preserve the full step grid by exposing alternate tools on demand.
   local aux={keys[8],keys[17],keys[26],keys[34]}
   hide(5)
   if reveal then keys[1],keys[2],keys[3],keys[4]=table.unpack(aux) end
  elseif page=="Ensemble" then hide(30)
  elseif page=="Patch" then hide(4)
  end
  -- Save the page's parent action before assigning the two navigation keys.
  local parent=keys[0][2]
  keys[0]=page=="SEQ RHYTHM" and keys[33] or (page=="Manufacturers" and {"Build\nMatrix",review,true} or nil)
  local count=pages>1 and ("\n"..current.." of "..pages) or ""
  key(33,"← Back"..count,current>1 and function()offset=offset-23 end or parent)
  key(34,"Next →"..count,current<pages and function()offset=offset+23 end or nil)
  key(8,"Tabs\n▾",function()
   close();write(1312011,2);write(1312010,9)
  end)
  key(17,"ENC MODE\n"..(dials[0] and dials[0][1]:match("^[^\n]+") or "Page"),nil)
  key(26,"Manual",function()write(1101040,origin+1);write(10,read(10)+1)end)
  key(35,reveal and "Fewer\nControls" or "More\nControls",#extra>0 and function()reveal=not reveal end or nil,reveal)
  for _,i in ipairs({8,17,26,35}) do keys[i][4]=0xbca2ff end
  keys[33][4]=0xbca2ff;keys[34][4]=0xbca2ff
 end
 local function run(i,n)
  local item=i<36 and keys[i] or dials[i-36]
  if item and item[2] then item[2](n) end
 end
 -- Both surfaces use the same callbacks. Only accept input for the frame shown.
 local epoch=math.floor(read(1312001))
 local frame
 write(1312000,0);write(1312002,0)
 local function draw()
  if origin~=read(65) then close();return end
  local event=read(1312002)
  if event>0 then
   write(1312002,0)
   if event==epoch and read(1312000)==epoch then
    run(math.floor(read(1312003)),math.floor(read(1312004)))
   end
  end
  if page then render() end
  write(1312050,(page=="Patch" or (page=="Master" and M.preview)) and tracks[target] and r.GetPlayState()==0 and target or 0)
  write(1312051,r.time_precise())
 end
 local function mirror(text)
  if not page then frame=nil;write(1312000,0);return end
  if text==frame and read(1312000)==epoch then return end
  frame=text;epoch=epoch+1
  for i=0,41 do
   local k=i<36 and keys[i] or dials[i-36]
   local b=1312100+(epoch%2*42+i)*144
   local name,value="",""
   local color=0x49e7c0
   if k then
    name,value=k[1]:match("^([^\n]*)\n?(.*)$")
    if k[4] then color=type(k[4])=="number" and k[4] or makerColors[1+(i%9+2*(i//9))%6] end
   end
   write(b,color);write(b+1,(name=="•" and 16 or 0)+(k and k[3] and 1 or 0)+(k and k[2] and 0 or 2));write(b+2,page~="Quickies" and (color==0x19ed70 or color==0xff3348) and -1 or 0)
   write(b+5,k and k.position or 0)
   write(b+3,math.min(63,#name));write(b+4,math.min(63,#value))
   for j=1,math.min(63,#name) do write(b+7+j,name:byte(j)) end
   for j=1,math.min(63,#value) do write(b+71+j,value:byte(j)) end
  end
  write(1312005,origin);write(1312001,epoch);write(1312000,epoch)
 end
 -- Page navigation does not change the six assignments. The two FX parameters
 -- are the authoritative saved words, shared by both surfaces and scene recall.
 local picks,pins,labels,conflict={},{},{},{}
 local layerOwner,layerOpen
 local function layerSync()
  local visible=read(1310000)==1 and read(65)==8
  local reset=owner~=layerOwner or visible~=layerOpen
  layerOwner,layerOpen=owner,visible
  local a=math.floor(r.TrackFX_GetParam(owner,M.fx,65))
  local b=math.floor(r.TrackFX_GetParam(owner,M.fx,66))
  for i=1,6 do
   local id=((i<4 and a or b)>>(5*((i-1)%3)))&31
   if id>22 then id=0 end
   if reset or pins[i]~=id then picks[i]=id>0 and id or i;conflict[i]=nil end
   pins[i]=id
  end
 end
 local function slotID(n) return n>16 and ("D"..(n-16)) or tostring(n) end
 local function layerTurn(i,n)
  if not layerOpen or not n or n%1~=0 then return end
  conflict[i]=nil
  if n~=0 then picks[i]=(picks[i]-1+n)%22+1;return end
  local target=picks[i]
  if pins[i]==target then target=0
  else
   for j=1,6 do if pins[j]==target then conflict[i]="In slot "..j;return end end
   if target>16 then
    if not bank[target-16] then conflict[i]="Missing";return end
    local err=samples.routing.matrix()
    if err then message(err);return end
    nextScan=0
   end
  end
  local index=65+(i-1)//3
  local shift=5*((i-1)%3)
  local word=math.floor(r.TrackFX_GetParam(owner,M.fx,index))
  if r.TrackFX_SetParam(owner,M.fx,index,(word&~(31<<shift))|(target<<shift)) then
   pins[i]=target
   r.MarkProjectDirty(project)
   if r.TrackFX_EndParamEdit then r.TrackFX_EndParamEdit(owner,M.fx,index) end
   conflict={}
  end
 end
 local function layerDisplay(data)
  data[#data+1]=layerOpen and "MATRIX LAYERS" or ""
  if not layerOpen then return end
  for i=1,6 do
   local id,pin=picks[i],pins[i]
   local d=id>16 and bank[id-16]
   local name
   if d then
    name=field(d.track,"P_EXT:FrankMappaSamplePath"):match("([^/]+)$")
    if name then name=name:gsub("%.[Ww][Aa][Vv]$","") else name=field(d.track,"P_NAME") end
   elseif tracks[id] then name=field(tracks[id],"P_NAME") end
   local title=slotID(id).." "..(name and name~="" and name or (id>16 and "Sampler" or "Instrument"))
   title=title:gsub("[%c]"," "):sub(1,utf8.offset(title,16) and utf8.offset(title,16)-1 or -1)
   local state=conflict[i] or (pin==id and "PINNED" or pin>0 and "Pin "..slotID(pin).." > "..slotID(id) or "Push to pin")
   local row=title.."\t"..state.."\t"..id.."\t"..pin
   data[#data+1]=row
   if labels[i]~=row then
    local base=1310100+(i-1)*144
    for j=1,#title do write(base+7+j,title:byte(j)) end
    for j=1,#state do write(base+71+j,state:byte(j)) end
    write(base,#title);write(base+1,#state);write(base+2,id);write(base+3,pin>0 and 1 or 0)
    labels[i]=row
   end
  end
 end
 local function publish()
  local data={page or "",tostring(mask or 0),tostring(ready or 0)}
  for i=0,5 do data[#data+1]=string.format("%.1f",read(1300020+i)) end
  for i=0,41 do
   local k=i<36 and keys[i] or dials[i-36]
   data[#data+1]=k and ((k[2] and (k[3] and "2" or "1") or "0")..k[1]:gsub("[\t\r]"," "):gsub("\n","\t")) or ""
  end
  if page=="Sampler" then
   for i=0,5 do
    if dials[i] then data[46+i]=data[46+i].."\t"..("%.6f"):format(dials[i].position or 0) end
   end
  end
  -- Set toggle labels and color together. Leave utility and navigation keys alone.
  if page=="Controllers" or page=="Surfaces" or page=="Guitar Audio" then
   for i=0,35 do
    local k=keys[i]
    if k and i%9~=8 and i~=29 and ((page=="Controllers" and i>=3 and i<=31) or (page=="Surfaces" and i==32) or (page=="Guitar Audio" and i>=3 and i<=29)) then
     k[4]=k[3] and 0x19ed70 or 0xff3348
     data[i+10]=data[i+10].."\t"..(k[3] and "ON" or "OFF")
    end
   end
  end
  if page=="SEQ RHYTHM" then
   for i=0,35 do
    local k=keys[i]
    if k and k[2] then
     local label=k[1]
     if label=="Rhythm" or label=="Lock" or label=="Evolve" or label=="Tuplet" or label:match("^Beat %d+$") or (label:match("^Step %d+") and not label:match("Random$")) then
      k[4]=k[3] and 0x19ed70 or 0xff3348
      data[i+10]=data[i+10].."\t"..(k[3] and "ON" or "OFF")
     end
    end
   end
  end
  -- Send the same navigation accents to both renderers.
  local colors={}
  if page then
   for i=0,35 do
    local k=keys[i]
    if k and k[2] then
     local nav=i==35 or (page~="Sampler" and page~="SEQ RHYTHM" and (i==1 or i==2))
      or ((page=="Manufacturers" or page=="Instruments") and (i==30 or i==33))
      or (page=="Quickies" and (i==30 or i==31 or i==32))
      or (page=="Copies" and (i==30 or i==31))
      or (page=="Ensemble" and (i==3 or i==4 or i>=9 and i<=25))
      or (page=="Edit Slot" and i==5)
      or (page=="Controllers" and (i==33 or i==34)) or (page=="Surfaces" and i==3)
      or (page=="Patch" and (i==3 or i==4))
      or (page=="SEQ RHYTHM" and (i==17 or i==32))
     if nav then k[4]=0xbca2ff end
    end
    colors[i+1]=k and ({[0xbca2ff]="1",[0x19ed70]="G",[0xff3348]="R"})[k[4]] or "0"
   end
  end
  layerDisplay(data)
  if page and not layerOpen then data[53]=table.concat(colors) end
  if page=="Sampler" and waveText then data[54]=waveText end
  local text=table.concat(data,"\n")
  mirror(text)
  if text~=previous then
   local f=io.open(path..".tmp","w")
   if f then f:write(text);f:close();if os.rename(path..".tmp",path) then previous=text end end
  end
 end
 local function refresh()
  local ok,t,fx=pcall(source)
  if not ok or not t or not r.ValidatePtr2(0,t,"MediaTrack*") then resetPlan();close();owner=nil;write(1300010,0);return end
  if owner and (owner~=t or M.fx~=fx) then resetPlan();close() end
  owner,M.fx=t,fx;tracks=routes(t)
  local duplicates
  bank,duplicates=samples.decks()
  mask=math.floor(r.TrackFX_GetParam(t,fx,64))
  ready=0;local routed=0
  for i=1,6 do
   local d=bank[i]
   if d and not duplicates[i] then
    ready=ready|(1<<(i-1));write(1300019+i,r.TrackFX_GetParam(d.track,d.fx,6))
    for j=0,r.GetTrackNumSends(t,0)-1 do
     if r.GetTrackSendInfo_Value(t,0,j,"P_DESTTRACK")==d.track and r.GetTrackSendInfo_Value(t,0,j,"I_MIDIFLAGS")==((15<<14)|(15<<22)) then routed=routed|(1<<(i-1)) end
    end
   end
  end
  write(1300030,ready);write(1300010,routed)
 end
 function M.command(op,arg,value,t,fx)
  if not owner or owner~=t or M.fx~=fx or not arg or arg%1~=0 then return end
  if op==55 and read(1310000)==1 and arg>=1 and arg<=6 then layerSync();layerTurn(arg,value)
  elseif op==54 and read(1310000)~=1 and read(65)==8 and arg>=1 and arg<=6 then deck(arg,value);nextScan=0
  elseif op==53 and page and arg>=0 and arg<42 then run(arg,value)
  elseif op==52 then
   if arg==3 and read(65)==2 then open("SEQ RHYTHM")
   elseif read(65)==0 and r.GetPlayState()&4==0 then
    if arg==0 then M.clearPreview();editing=nil;pick=nil;selectTarget();advance(1);browse();maker=nil;open("Manufacturers")
    elseif arg==1 then if selectTarget() then capture(tracks[target],true) else message("Select the routed instrument track to capture.") end
    elseif arg==2 then if inputs then inputs.scan() end;open("Controllers") end
   end
  end
 end
 function M.tick(busy)
  local now=r.time_precise();local p=r.EnumProjects(-1,"")
  if p~=project then resetPlan();close();project=p;
   if M.stale and M.stale.project==p then M.preview=M.stale;M.stale=nil;M.clearPreview() end
   local _,enabled=r.GetProjExtState(p,"FrankMappaSamples","DrumKit")
   for i=1,6 do
    local _,k=r.GetProjExtState(p,"FrankMappaSamples","KitNote"..i)
    for j=0,33 do
     local addr=1329000+i*40+j
     local _,value=r.GetProjExtState(project,"FrankMappaSamples","KeyMix"..addr)
     write(addr,clamp(tonumber(value) or 0,j%2==0 and -60 or -100,j%2==0 and 10 or 100))
    end
    write(1329400+i,0)
    focus[i]=0;write(1328010+i,clamp(math.floor(tonumber(k) or 0),0,128))
   end
   write(1328000,enabled=="1" and 1 or 0)
   recall();nextScan=0;nextInput=0;M.after=nil;M.loading=nil end
  if owner and not r.ValidatePtr2(0,owner,"MediaTrack*") then nextScan=0 end
  if now>=nextScan then refresh();nextScan=now+.25 end
  if not owner then close();os.remove(path);previous=nil;return end
  layerSync()
  for i=1,6 do
   local delta,push=read(1310009+i),read(1310019+i)
   if delta~=0 then write(1310009+i,0);layerTurn(i,math.floor(delta)) end
   if push~=0 then write(1310019+i,0);layerTurn(i,0) end
  end
  if now>=nextInput then
   nextInput=now+2
   if inputs and not busy then inputs.tick(owner,page=="Controllers" or page=="Surfaces" or page=="Guitar Audio") end
  end
  local n=read(1300104)
  if lastBar~=n then lastBar=n;if n>0 and n%R.length==0 and R.enabled==1 and R.evolve==1 and R.lock==0 then randomize();commit(false) end end
  for i=1,6 do
   local delta,push=read(1300039+i),read(1300049+i)
   if delta~=0 then write(1300039+i,0);deck(i,delta);nextScan=0 end
   if push~=0 then write(1300049+i,0);deck(i,0);nextScan=0 end
  end
  if not busy then
   if M.loading and M.loadTime and now-M.loadTime>3 then M.loading=nil;review() end
   if M.after then refresh();target=M.after;M.after=nil;if next(draft) then review() elseif tracks[target] then r.SetOnlyTrackSelected(tracks[target]);open("Patch") end end
   if page then
    pumpSearch(now)
    local a=M.preview
    if a and a.expression and now>=a.expression and r.GetPlayState()==0 and r.ValidatePtr2(project,a.t,"MediaTrack*") and r.TrackFX_GetFXGUID(a.t,0)==a.guid then
     a.expression=nil
     if M.search then M.search.finder.status="Ready" end
     for i=0,r.TrackFX_GetNumParams(a.t,0)-1 do local _,label=r.TrackFX_GetParamName(a.t,0,i,"");if label:lower()=="expression" then r.TrackFX_SetParamNormalized(a.t,0,i,.7);break end end
    end
    if now>=nextInventory and (page=="Manufacturers" or page=="Instruments") then browse() end
    draw()
   end
  end
  publish()
 end
 r.atexit(function() close();os.remove(path);write(1300100,0);write(1300010,0) end)
 return M
end
