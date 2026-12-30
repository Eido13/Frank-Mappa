-- Per-source monitor-only tracks. The user's unrelated REAPER inputs stay available.
return function(r,field,section,message)
 local C={}
 local tag="P_EXT:FM580_SOURCE"
 local get,set=r.GetMediaTrackInfo_Value,r.SetMediaTrackInfo_Value
 local selected,ports,names,offline={},{},{},{}
 local mg,settings,uf8,virtual,di,guitarOut,configured,problem,lastOwner
 local surface="@Surface"
 local guitar="@MG3"
 local function change(t,k,v)
  if get(t,k)~=v then assert(set(t,k,v),"Cannot set "..k) end
 end
 local function restore()
  selected={}
  local s=r.GetExtState(section,"InputsV2")
  configured=s~=""
  if configured then
   for hex in s:gmatch("[0-9a-f]+") do
    local id=hex:gsub("..",function(x)return string.char(tonumber(x,16))end)
    selected[id]=true
   end
  else
   local old=r.GetExtState(section,"Input")
   if old~="" then configured=true;if old~="@Off" then selected[old]=true end end
  end
 end
 restore()
 local function save()
  local a={"!"}
  for id in pairs(selected) do a[#a+1]=id:gsub(".",function(c)return ("%02x"):format(c:byte())end) end
  r.SetExtState(section,"InputsV2",table.concat(a,","),true)
  configured=true
 end
 local function scan(full)
  ports={};names={};offline={};uf8=false;virtual=nil;guitarOut=nil;di=nil
  settings=r.NamedCommandLookup("_REASIXTY_TOGGLE_SETTINGS")
  for i=0,math.min(62,r.GetNumMIDIInputs()-1) do
   local ok,name=r.GetMIDIInputName(i,"")
   if ok and name~="" then
    local low=name:lower()
    if low:find("uf8",1,true) then uf8=true end
    if low=="virtual midi keyboard" then virtual=i end
    if low=="midi guitar 3" or low=="midi guitar out" or low=="midi guitar virtual output" then
     if guitarOut==nil then guitarOut=i else guitarOut=false end
    end
    if ports[name]~=nil then ports[name]=false
    else ports[name]=i;names[#names+1]=name end
   end
  end
  for id in pairs(selected) do
   if id~=surface and id~=guitar and ports[id]==nil then names[#names+1]=id;offline[id]=true end
  end
  table.sort(names,function(a,b)return a:lower()<b:lower()end)
  local source=r.GetExtState(section,"GuitarAudio")
  for i=0,r.GetNumAudioInputs()-1 do if r.GetInputChannelName(i)==source then di=i;break end end
  if full or mg==nil then
   mg=false
   for i=0,50000 do
    local ok,n=r.EnumInstalledFX(i);if not ok then break end
    if n:lower():match("^%w+: midi guitar 3 %(") then
     if not mg or n:match("^VST3") then mg=n end
     if n:match("^VST3") then break end
    end
   end
  end
 end
 local function enable(t,input)
  if input==nil or input==false then
   change(t,"I_RECARM",0);change(t,"I_RECMON",0);change(t,"I_RECINPUT",-1)
  else
   change(t,"I_RECMODE",2);change(t,"I_RECINPUT",input)
   change(t,"I_RECMON",1);change(t,"I_RECARM",1)
  end
 end
 local function create(name,id)
  local n=r.CountTracks(0);r.InsertTrackAtIndex(n,false)
  local t=assert(r.GetTrack(0,n),"Could not add input track")
  change(t,"I_RECARM",0);change(t,"B_MAINSEND",0);change(t,"I_RECINPUT",-1)
  change(t,"B_AUTO_RECARM",0);change(t,"I_RECMODE",2)
  field(t,"P_NAME",name);field(t,tag,id)
  change(t,"B_SHOWINTCP",0);change(t,"B_SHOWINMIXER",0)
  return t
 end
 local function prepareGuitar(t)
  if r.TrackFX_GetCount(t)>0 then
   local _,n=r.TrackFX_GetFXName(t,0,"")
   assert(n:lower():find("midi guitar 3",1,true),"Check the existing guitar input FX")
   return
  end
  if r.TrackFX_GetCount(t)==0 then assert(r.TrackFX_AddByName(t,mg,false,-1)>=0,"Could not load MIDI Guitar 3") end
 end
 local function route(owner,show)
  local feeds,legacy={}, {["Mappa MIDI - Rea-Sixty"]=surface,["Mappa MIDI - MIDI Guitar 3"]=guitar}
  local generator
  for i=0,r.CountTracks(0)-1 do
   local t=r.GetTrack(0,i)
   if field(t,tag)=="@DI" then
    assert(not generator,"Multiple MIDI Guitar input tracks");generator=t
   end
  end
  for i=0,r.GetTrackNumSends(owner,-1)-1 do
   local t=r.GetTrackSendInfo_Value(owner,-1,i,"P_SRCTRACK")
   if t and (math.floor(r.GetTrackSendInfo_Value(owner,-1,i,"I_MIDIFLAGS"))&31)~=31 then
    local id=field(t,tag)
    if id=="" then id=legacy[field(t,"P_NAME")] end
    assert(id and get(t,"B_MAINSEND")==0 and r.GetTrackSendInfo_Value(owner,-1,i,"I_SRCCHAN")==-1,"Custom MIDI receive present. Check Mappa routing before applying inputs.")
    assert(not feeds[id],"Duplicate input route");feeds[id]=t
   end
  end
  change(owner,"I_RECINPUT",-1)
  local function feed(id,name)
   if feeds[id] then return feeds[id] end
   local t=create("Mappa MIDI - "..name,id)
   local send=r.CreateTrackSend(t,owner)
   if send<0 or not r.SetTrackSendInfo_Value(t,0,send,"I_SRCCHAN",-1) or not r.SetTrackSendInfo_Value(t,0,send,"I_MIDIFLAGS",0) then
    r.DeleteTrack(t);error("Cannot create MIDI-only send")
   end
   feeds[id]=t;return t
  end
  for id,t in pairs(feeds) do if not selected[id] then enable(t,nil) end end
  if generator and not selected[guitar] then enable(generator,nil) end
  for id in pairs(selected) do
   if id==surface then
    local t=feed(id,"Rea-Sixty")
    if r.TrackFX_GetCount(t)==0 then
     enable(t,nil)
     assert(r.TrackFX_AddByName(t,"JS: Frank_Mappa_Surface_Controls.jsfx",false,-1)>=0,"Surface filter unavailable")
    end
    local _,fx=r.TrackFX_GetFXName(t,0,"")
    assert(fx:find("Frank Mappa Surface Controls",1,true) and r.TrackFX_GetEnabled(t,0),"Check surface CC filter")
    if r.GetExtState("FrankMappa580","UF8MatrixPedals")=="1" and r.TrackFX_GetParamName(t,0,0,"") and select(2,r.TrackFX_GetParamName(t,0,0,""))=="UF8 footswitches" and r.TrackFX_GetParam(t,0,0)~=1 then
     r.TrackFX_SetParam(t,0,0,1)
    end
    if r.GetExtState("FrankMappa580","UF8LeftHold")=="1" and select(2,r.TrackFX_GetParamName(t,0,1,""))=="Pedal layout" and r.TrackFX_GetParam(t,0,1)~=1 then
     r.TrackFX_SetParam(t,0,1,1)
    end
    enable(t,settings>0 and virtual and 4096+32*virtual)
   elseif id==guitar then
    local t=feed(id,"MIDI Guitar 3")
    if mg and di then
     local direct=r.TrackFX_GetCount(t)>0 or not mg:match("^AU:")
     if direct and not generator then
      prepareGuitar(t);enable(t,di)
      if show then r.TrackFX_Show(t,0,3) end
     else
      generator=generator or create("MIDI Guitar 3 - Input","@DI")
      prepareGuitar(generator);enable(generator,di)
      enable(t,guitarOut and 4096+32*guitarOut)
      if show then r.TrackFX_Show(generator,0,3) end
     end
    else enable(t,nil);if generator then enable(generator,nil) end end
   else
    local port=ports[id]
    if port or feeds[id] then enable(feed(id,id),port and 4096+32*port) end
   end
  end
  if next(selected) then change(owner,"I_RECMON",1);change(owner,"I_RECARM",1) end
 end
 local function apply(owner,explicit,show)
  if not configured or r.GetPlayState()~=0 then return end
  if explicit then r.Undo_BeginBlock() end
  r.PreventUIRefresh(1)
  local ok,err=pcall(route,owner,show)
  r.PreventUIRefresh(-1)
  if explicit then r.Undo_EndBlock("Frank Mappa: choose performance inputs",-1) end
  if not ok then
   if explicit or problem~=err then message(tostring(err)) end
   problem=err
  else problem=nil end
  if explicit or owner~=lastOwner then r.TrackList_AdjustWindows(false) end
  lastOwner=owner
 end
 function C.tick(owner,visible)
  if not owner then return end
  if owner~=lastOwner then restore();problem=nil;lastOwner=owner end
  if configured or visible then scan(false) end
  if not problem and configured then apply(owner,false) end
 end
 function C.scan() scan(true) end
 function C.render(page,owner,key,dial,list,open,wrap)
  local function toggle(id)
   if r.GetPlayState()~=0 then return message("Stop transport before changing controllers.") end
   scan(false)
   if not id then selected={}
   elseif selected[id] then selected[id]=nil
   else
    if id==surface then selected["Virtual MIDI Keyboard"]=nil
    elseif id=="Virtual MIDI Keyboard" then selected[surface]=nil end
    if id==guitar then
     if not di then return message("Choose the guitar audio input first.") end
     for n,p in pairs(ports) do if p and p==guitarOut then selected[n]=nil end end
    elseif ports[id] and ports[id]==guitarOut then selected[guitar]=nil end
    selected[id]=true
   end
   save();apply(owner,true,id==guitar and selected[id])
  end
  local entries={}
  if page=="Surfaces" then
   key(0,"Back",function()open("Controllers")end)
   key(3,settings>0 and "Rea-Sixty\nSettings" or "Rea-Sixty\nMissing",settings>0 and function()r.Main_OnCommand(settings,0)end or nil)
   dial(3,"UF8 Port",uf8 and "Present" or "Offline")
   key(32,"Rea-Sixty",(selected[surface] or settings>0 and virtual) and function()toggle(surface)end or nil,selected[surface] and settings>0 and virtual and not problem)
   dial(0,"Rea-Sixty",settings>0 and "Available" or "Missing")
   dial(1,"CC source","Virtual MIDI")
  elseif page=="Guitar Audio" then
   key(0,"Back",function()open("Controllers")end)
   for i=0,r.GetNumAudioInputs()-1 do
    local n=r.GetInputChannelName(i)
    entries[#entries+1]={wrap(n),function()
     if r.GetPlayState()~=0 then return message("Stop transport first.") end
     r.SetExtState(section,"GuitarAudio",n,true);scan(true);apply(owner,true);open("Controllers")
    end,i==di}
   end
   list(entries)
  else
   local count=0
   local portName
   for _,name in ipairs(names) do
    if ports[name] and ports[name]==guitarOut then portName=name
    else
     local active=selected[name]
     local label=wrap(name)
     if offline[name] then label="Offline\n"..name elseif ports[name]==false then label="Duplicate\n"..name end
     local on=active and ports[name] and not problem
     entries[#entries+1]={label,(active or ports[name]) and function()toggle(name)end or nil,on}
     if on then count=count+1 end
    end
   end
   list(entries)
   local pluginOn=selected[guitar] and mg and di and not problem
   local linked=pluginOn and mg:match("^AU:")
   local portOn=portName and (linked or selected[portName]) and not problem
   if mg or selected[guitar] then key(30,mg and "MIDI Guitar 3\nPlug-in" or "MG3\nMissing",(mg or selected[guitar]) and function()toggle(guitar)end or nil,pluginOn) end
   if portName or selected[portName or ""] then key(31,portName and "MIDI Guitar\nPort" or "MG3 Port\nOffline",portName and not linked and function()toggle(portName)end or nil,portOn) end
   key(32,"Disconnect\nAll",function()toggle(nil)end)
   if settings>0 or selected[surface] then key(33,"Control\nSurfaces",function()open("Surfaces")end) end
   if mg or selected[guitar] then key(34,"Guitar\nAudio",function()open("Guitar Audio")end) end
   dial(0,"MIDI inputs",count)
   dial(1,"Rea-Sixty CC",selected[surface] and (settings>0 and virtual and "ON" or "Offline") or "OFF")
   dial(2,"Guitar audio",di and r.GetInputChannelName(di) or "Choose")
   dial(3,"Guitar 3",not selected[guitar] and "OFF" or (not mg or not di) and "Offline" or mg:match("^AU:") and not guitarOut and "No MIDI port" or "ON")
   dial(4,"Routing",problem and "Check" or configured and "Selected only" or "Choose inputs")
  end
 end
 return C
end
