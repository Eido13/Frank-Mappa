return function(r, catalog)
 local base=1200000
 local state={request=r.gmem_read(base+2)}
 r.gmem_write(base+1,0)
 local override_key="P_EXT:MAPPA_RANGE_INPUT"
 local function destination(t)
  local fx=r.TrackFX_GetInstrument(t)
  if fx<0 or not r.TrackFX_GetEnabled(t,fx) or r.TrackFX_GetOffline(t,fx) then return end
  return fx,r.TrackFX_GetFXGUID(t,fx)
 end
 local function override(t,guid)
  local _,value=r.GetSetMediaTrackInfo_String(t,override_key,"",false)
  local id,low,high=(value or ""):match("^([^|]+)|(%d+)|(%d+)$")
  low,high=tonumber(low),tonumber(high)
  if id==guid and low and high and low<=high and high<=127 then return low,high end
 end
 local function swam_model(t,fx)
  local _,original=r.TrackFX_GetNamedConfigParm(t,fx,"original_name")
  local _,identity=r.TrackFX_GetNamedConfigParm(t,fx,"fx_ident")
  original=(original or ""):lower()
  identity=identity or ""
  local model=original:match("swam%s+([^%(]+)")
  if not model or not (original:find("audio modeling",1,true) or identity:lower():find("audiomodeling",1,true)) then return end
  return model:gsub("%s+3%s*$",""):gsub("[^%w]",""),identity
 end
 local vari_bundle_version={}
 local function verified_vari_build(identity)
  local bundle=identity:match("^(/.-%.vst3)<")
  if not bundle then return false end
  if vari_bundle_version[bundle]==nil then
   local file=io.open(bundle.."/Contents/Info.plist","rb")
   local version
   if file then
    local xml=file:read(65536) or ""
    file:close()
    version=xml:match("<key>CFBundleShortVersionString</key>%s*<string>([^<]+)</string>")
   end
   vari_bundle_version[bundle]=version=="1.2.3"
  end
  return vari_bundle_version[bundle]
 end
 local chromatic={c=0,d=2,e=4,f=5,g=7,a=9,b=11}
 local verified_tubes={["open pipe - holes"]=true,["closed pipe - slide"]=true,["closed pipe - multi"]=true}
 local function vari_concert_range(label)
  label=(label or ""):gsub("♭","b"):gsub("♯","#"):gsub("–","-")
  local a,aa,octave,b,ba,high_octave=label:match("^range:%s*([a-g])([b#]?)(%-?%d+)%s*%-%s*([a-g])([b#]?)(%-?%d+)$")
  if not a then return end
  local function midi(letter,accidental,number)
   return 60+12*(tonumber(number)-3)+chromatic[letter]+(accidental=="#" and 1 or accidental=="b" and -1 or 0)
  end
  -- The displayed concert range omits the playable lower octave.
  -- Verified on VariFlute 1.2.3 against rendered boundaries and both transpose directions.
  local low,high=midi(a,aa,octave),midi(b,ba,high_octave)
  if low>=0 and high<=127 and low<high then return low-12,high end
 end
 local parameter_cache={}
 local function resolve(t)
  local fx,guid=destination(t)
  if not guid then return end
  local model,identity=swam_model(t,fx)
  if not model then return end
  local low,high=override(t,guid)
  if low then return low,high end
  -- Confirmed SWAM with unresolved effective bounds requires an override.
  -- Nil is reserved for destinations that should remain unrestricted.
  for previous=0,fx-1 do
   if r.TrackFX_GetEnabled(t,previous) and not r.TrackFX_GetOffline(t,previous) then return 128,-1 end
  end
  local entry=catalog[model]
  local vari=model=="variflute" and verified_vari_build(identity)
  if not entry and not vari then return 128,-1 end
  local parameters=parameter_cache[guid]
  if not parameters or parameters.model~=model or parameters.count~=r.TrackFX_GetNumParams(t,fx) then
   parameters={model=model,count=r.TrackFX_GetNumParams(t,fx)}
   for parameter=0,parameters.count-1 do
    local _,label=r.TrackFX_GetParamName(t,fx,parameter,"")
    label=(label or ""):lower():gsub("[^%w]","")
    if label=="transpose" then parameters.transpose=parameter
    elseif label=="pipelength" then parameters.length=parameter
    elseif label=="tubetype" then parameters.tube=parameter
    elseif label=="pedalnotes" then parameters.pedal=parameter
    elseif label=="stringtuning" then parameters.tuning=parameter end
   end
   parameter_cache[guid]=parameters
  end
  local function formatted(parameter)
   if parameter==nil then return end
   local ok,value=r.TrackFX_GetFormattedParamValue(t,fx,parameter,"")
   if ok and value then return value:match("^%s*(.-)%s*$"):lower() end
  end
  local value=formatted(parameters.transpose) or ""
  local transpose=tonumber(value:match("^([+-]?%d+)$") or value:match("^([+-]?%d+)%s*semitones?$"))
  if not transpose or math.abs(transpose)>48 then return 128,-1 end
  if vari then
   if not verified_tubes[formatted(parameters.tube) or ""] then return 128,-1 end
   low,high=vari_concert_range(formatted(parameters.length))
   if not low then return 128,-1 end
   low,high=math.max(0,low-transpose),math.min(127,high-transpose)
   if low<=high then return low,high end
   return 128,-1
  end
  low=entry[1]
  if entry[3]=="Solo Brass" then
   local pedal=formatted(parameters.pedal)
   if pedal=="on" and entry[4] then low=entry[4]
   elseif pedal~="off" then return 128,-1 end
  elseif entry[3]~="Solo Woodwinds" then
   local tuning=formatted(parameters.tuning)
   if not tuning or not entry[4] or entry[4][tuning]==nil then return 128,-1 end
   low=entry[4][tuning]
  end
  low,high=math.max(0,low-transpose),math.min(127,entry[2]-transpose)
  if low<=high then return low,high end
  return 128,-1
 end
 local function edit(targets,ambiguous)
  local request=r.gmem_read(base+2)
  if request==state.request then return end
  state.request=request
  local ok,value=r.GetUserInputs("Mappa Range Override",3,
   "Matrix channel (1–16),Lowest MIDI note (blank = Auto),Highest MIDI note","1,,")
  if not ok then return end
  local channel,low,high=value:match("^%s*(%d+)%s*,%s*(%d*)%s*,%s*(%d*)%s*$")
  channel=tonumber(channel)
  local track=channel and not ambiguous[channel] and targets[channel]
  local fx,guid
  if track then fx,guid=destination(track) end
  if not guid or not swam_model(track,fx) then
   r.ShowMessageBox("Choose a Matrix channel with exactly one enabled SWAM instrument.","Mappa Range Override",0)
   return
  end
  if low=="" and high=="" then
   r.GetSetMediaTrackInfo_String(track,override_key,"",true)
  else
   low,high=tonumber(low),tonumber(high)
   if not low or not high or low>high or high>127 then
    r.ShowMessageBox("Enter two MIDI notes from 0 to 127 in ascending order.","Mappa Range Override",0)
    return
   end
   r.GetSetMediaTrackInfo_String(track,override_key,("%s|%d|%d"):format(guid,low,high),true)
  end
  r.MarkProjectDirty(0)
 end
 function state.disable()
  r.gmem_write(base+1,0)
  state.signature=nil
 end
 function state.publish(targets,ambiguous)
  -- This bridge namespace is shared by all instances. With multiple open
  -- projects or multiple sources, give every instance transparent routing.
  if r.EnumProjects(1,"") then state.disable(); return end
  edit(targets,ambiguous)
  if r.gmem_read(base+4)~=1 then
   state.disable()
   -- The editor remains available while routing is off.
   r.gmem_write(base+1,2)
   return
  end
  local ranges,signature={},{}
  for channel=1,16 do
   local low,high
   if targets[channel] and not ambiguous[channel] then low,high=resolve(targets[channel]) end
   ranges[channel]=low and {low,high}
   signature[channel]=low and (low..":"..high) or "*"
  end
  local key=table.concat(signature,",")
  if state.signature~=key then
   local next_revision=math.floor(r.gmem_read(base))+1
   local bank=base+10+128*(next_revision%2)
   for pitch=0,127 do
    local mask=65535
    for channel,bounds in pairs(ranges) do
     if pitch<bounds[1] or pitch>bounds[2] then mask=mask & (65535-(1<<(channel-1))) end
    end
    r.gmem_write(bank+pitch,mask)
   end
   r.gmem_write(base,next_revision)
   state.signature=key
  end
  r.gmem_write(base+1,1)
  r.gmem_write(base+3,r.time_precise())
 end
 return state
end
