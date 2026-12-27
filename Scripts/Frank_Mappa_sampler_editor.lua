-- Shared editor for the six Samples from Hell deck tracks.
local r=reaper
local project=r.EnumProjects(-1,"")
local decks={}
for i=0,r.CountTracks(project)-1 do
  local track=r.GetTrack(project,i)
  local _,tag=r.GetSetMediaTrackInfo_String(track,"P_EXT:FrankMappaSampleDeck","",false)
  local number=tonumber(tag)
  if number and number%1==0 and number>=1 and number<=6 then
    for fx=0,r.TrackFX_GetCount(track)-1 do
      local _,ident=r.TrackFX_GetNamedConfigParm(track,fx,"fx_ident")
      if ident and ident:find("Frank_Mappa_Samples_from_Hell.jsfx",1,true) then
        if decks[number] then return r.ShowMessageBox("Two tracks claim deck "..number..".","Samples from Hell",0) end
        decks[number]={track=track,guid=r.TrackFX_GetFXGUID(track,fx)}
        break
      end
    end
  end
end
if not next(decks) then return r.ShowMessageBox("Create Samples from Hell deck tracks first.","Samples from Hell",0) end

local function identify(deck)
  if not deck or not r.ValidatePtr2(project,deck.track,"MediaTrack*") then return end
  for i=0,r.TrackFX_GetCount(deck.track)-1 do
    if r.TrackFX_GetFXGUID(deck.track,i)==deck.guid then return i end
  end
end

r.gmem_attach("FrankMappa580")
local selected=math.floor(r.gmem_read(1000005))
if not decks[selected] then selected=next(decks) end
local status="Select a deck, then click Load WAV."
local pending,wave_pending,waveform
local use_filename_root=false
local function ticket()
  return (math.floor(r.time_precise()*1000000)%7999999)+1
end

local function refresh_waveform()
  if wave_pending and r.gmem_read(1016200)==wave_pending.token then r.gmem_write(1016200,0) end
  wave_pending,waveform=nil,nil
  local deck=decks[selected]
  local fx=identify(deck)
  if not fx then return end
  local token=ticket()
  wave_pending={token=token,expires=r.time_precise()+2}
  r.gmem_write(1016200,token)
  if not r.TrackFX_SetParam(deck.track,fx,67,token) then
    if r.gmem_read(1016200)==token then r.gmem_write(1016200,0) end
    wave_pending=nil
  end
end

local function filename_root(path)
  local file=path:match("[^/\\]+$") or path
  local stem=file:gsub("%.[Ww][Aa][Vv]$","")
  local key,accidental,octave=stem:match("[%s_%-(]([A-Ga-g])([#b]?)(%-?%d)%)?$")
  if not key then return end
  local semitone=({C=0,D=2,E=4,F=5,G=7,A=9,B=11})[key:upper()]
  local midi=(tonumber(octave)+1)*12+semitone+(accidental=="#" and 1 or accidental=="b" and -1 or 0)
  if midi>=0 and midi<=127 then return midi end
end

local library=dofile(debug.getinfo(1,"S").source:sub(2):match("^(.*/)").."Frank_Mappa_instrument.lua")(r)
local function request(path,settings)
  if pending or r.gmem_read(1017000)>0 or r.gmem_read(1000100)>0 then status="Another WAV load is pending."; return end
  if r.GetPlayState()~=0 then status="Stop transport before loading a WAV."; return end
  if #path==0 or #path>4095 or not path:lower():match("%.wav$") then status="Choose a WAV file."; return end
  local deck=decks[selected]
  local fx=identify(deck)
  if not fx or not r.TrackFX_GetEnabled(deck.track,fx) or r.TrackFX_GetOffline(deck.track,fx) then
    status="The selected sampler is absent, disabled, or offline."
    return
  end
  pending={expires=r.time_precise()+5,path=path,deck=deck,settings=settings,
    root=use_filename_root and filename_root(path) or nil}
  r.gmem_write(1017001,selected)
  r.gmem_write(1017002,#path)
  r.gmem_write(1017003,r.gmem_read(1000007))
  for i=1,#path do r.gmem_write(1017015+i,path:byte(i)) end
  pending.ticket=ticket()
  r.gmem_write(1017004,0)
  r.gmem_write(1017000,pending.ticket)
  status="Loading WAV..."
end

r.atexit(function()
  r.gmem_write(1016999,0)
  if wave_pending and r.gmem_read(1016200)==wave_pending.token then r.gmem_write(1016200,0) end
  gfx.quit()
end)

gfx.init("Samples from Hell | Sampler",602,704)
local flashX,flashY,flashEnd=nil,nil,0
local was_down=false
local dragging
local tab=1
local sections={
  {
    {46,"Root note","%.0f"},{47,"Lowest note","%.0f"},{48,"Highest note","%.0f"},
    {49,"MIDI channel","%.0f"},{50,"Constant pitch",nil},{51,"Sustained",nil},
    {52,"Voices","%.0f"},{9,"Reverse",nil},{66,"Bend range","%.0f st"},
    {57,"Coarse tune","%.0f st"},{58,"Fine tune","%.0f ct"},{27,"Mute",nil},{45,"Keyboard enabled",nil},{68,"Keyboard range",nil},
  },
  {
    {12,"Sample start","%.1f%%"},{13,"Sample end","%.1f%%"},{53,"Loop",nil},
    {54,"Loop start","%.1f%%"},{55,"Loop end","%.1f%%"},{56,"Crossfade","%.0f ms"},
    {59,"Attack","%.0f ms"},{60,"Decay","%.0f ms"},{61,"Sustain","%.0f%%"},
    {62,"Release","%.0f ms"},{63,"Velocity","%.0f%%"},{64,"Cutoff","%.0f Hz"},
    {65,"Resonance","%.1f%%"},{6,"Output","%.1f dB"},
  },
}

refresh_waveform()
local function draw()
  if r.EnumProjects(-1,"")~=project or gfx.getchar()<0 then return end
  r.gmem_write(1016999,r.time_precise())
  local surface_deck=math.floor(r.gmem_read(1000005))
  if not pending and decks[surface_deck] and selected~=surface_deck then
    selected=surface_deck
    dragging=nil
    refresh_waveform()
  end
  if pending then
    local fx=identify(pending.deck)
    local loaded
    if fx then loaded=select(2,r.GetSetMediaTrackInfo_String(pending.deck.track,"P_EXT:FrankMappaSamplePath","",false)) end
    if r.gmem_read(1017000)==0 and r.gmem_read(1000100)==0 and fx and r.gmem_read(1017004)==pending.ticket then
      status="Loaded "..(pending.path:match("[^/\\]+$") or pending.path)
      if pending.settings then
        r.Undo_BeginBlock2(project)
        for i,v in pairs(pending.settings) do r.TrackFX_SetParam(pending.deck.track,fx,i,v) end
        r.Undo_EndBlock2(project,"Recall Frank Mappa instrument",-1)
      elseif pending.root~=nil then r.TrackFX_SetParam(pending.deck.track,fx,46,pending.root) end
      if pending.deck==decks[selected] then refresh_waveform() end
      local folder=pending.path:match("^(.*/)")
      if folder then r.SetExtState("FrankMappaSamples","BrowseFolder",folder,true) end
      pending=nil
    elseif r.time_precise()>=pending.expires then
      pending=nil
      status="The deck did not confirm the load. Check the REAPER message."
    end
  end
  if wave_pending and r.gmem_read(1016200)==0 then
    local _,path=r.GetSetMediaTrackInfo_String(decks[selected].track,"P_EXT:FrankMappaSamplePath","",false)
    waveform={frames=r.gmem_read(1016201),path=path,peaks={}}
    for i=0,191 do waveform.peaks[i+1]=r.gmem_read(1016216+i) end
    wave_pending=nil
  elseif wave_pending and r.time_precise()>=wave_pending.expires then
    if r.gmem_read(1016200)==wave_pending.token then r.gmem_write(1016200,0) end
    wave_pending=nil
  end
  local dropped,path=gfx.getdropfile(0)
  if dropped==1 or dropped==true then
    gfx.getdropfile(-1)
    request(path)
  end
  local down=gfx.mouse_cap&1==1
  local click=down and not was_down
  was_down=down
  gfx.set(0.06,0.09,0.13,1); gfx.rect(0,0,gfx.w,gfx.h)
  gfx.setfont(1,"Arial",16)
  local function button(x,y,w,label,active)
    local hover=gfx.mouse_x>=x and gfx.mouse_x<x+w and gfx.mouse_y>=y and gfx.mouse_y<y+31
    if click and hover then flashX,flashY,flashEnd=x,y,r.time_precise()+0.18 end
    local flash=x==flashX and y==flashY and r.time_precise()<flashEnd
    if flash then gfx.set(0.70,0.94,1,1)
    elseif active and y==16 then gfx.set(0.18,0.78,1,1)
    elseif active then gfx.set(0.12,0.40,0.40,1)
    elseif hover then gfx.set(0.23,0.34,0.43,1)
    else gfx.set(0.13,0.22,0.30,1) end
    gfx.rect(x,y,w,31)
    if flash or (active and y==16) then gfx.set(0.02,0.07,0.14,1) else gfx.set(0.9,0.96,1,1) end
    gfx.x=x+10;gfx.y=y+6;gfx.drawstr(label)
    return click and hover
  end
  for i=1,6 do
    if button(12+(i-1)*96,16,90,"D"..i,selected==i) and decks[i] and selected~=i then
      selected=i
      r.gmem_write(1000002,15)
      r.gmem_write(1000003,i)
      r.gmem_write(1000004,0)
      r.gmem_write(1000001,r.gmem_read(1000001)+1)
      dragging=nil
      refresh_waveform()
    end
  end
  if button(12,60,145,"Load WAV…  D"..selected) then
    if pending then status="Wait for the current WAV to finish loading."
    elseif r.GetPlayState()~=0 then status="Stop transport before loading a WAV."
    else
      local base=debug.getinfo(1,"S").source:sub(2):match("^(.*/)")
      local media=dofile(base.."Frank_Mappa_media.lua")(r).browse(r.GetProjectPath(""))
      local ok,path=r.GetUserFileNameForRead(media:gsub("/+$","").."/","Load WAV into Deck "..selected,"wav")
      if ok and project==r.EnumProjects(-1,"") then request(path) end
    end
  end
  if button(168,60,202,"Root from WAV filename",use_filename_root) then
    use_filename_root=not use_filename_root
  end
  if button(381,60,202,"Open deck FX") then
    local deck=decks[selected]
    local fx=identify(deck)
    if fx then r.TrackFX_Show(deck.track,fx,3) end
  end
  local deck=decks[selected]
  local fx=identify(deck)
  gfx.set(0.10,0.16,0.22,1);gfx.rect(12,115,572,160)
  gfx.set(0.85,0.94,0.96,1);gfx.x=22;gfx.y=124
  local has_wave=waveform and waveform.frames>=2
  gfx.drawstr(has_wave and (waveform.path:match("[^/\\]+$") or waveform.path)
    or "Click Load WAV and choose Open, or drop a WAV here.",0,574,146)
  if has_wave then
    gfx.set(0.24,0.72,0.83,1)
    for i,peak in ipairs(waveform.peaks) do
      local x=22+(i-1)*551/191
      local amp=math.min(1,peak)*48
      gfx.line(x,207-amp,x,207+amp)
    end
    if fx then
      for _,param in ipairs({12,13,54,55}) do
        if param<14 or r.TrackFX_GetParam(deck.track,fx,53)==1 then
          local percent=r.TrackFX_GetParam(deck.track,fx,param)
          local x=22+percent*5.51
          if param<14 then gfx.set(0.98,0.78,0.32,1) else gfx.set(0.43,0.91,0.65,1) end
          gfx.rect(x,157,2,99)
        end
      end
    end
  end
  if button(12,289,135,"Keyboard",tab==1) then tab=1 end
  if button(158,289,155,"Sound and loop",tab==2) then tab=2 end
  local routes_to_sampler=r.gmem_read(1000049)~=0
  if button(328,289,256,routes_to_sampler and "Keyboard target: Sampler" or "Keyboard target: Matrix",routes_to_sampler) then
    r.gmem_write(1000002,22)
    r.gmem_write(1000003,4)
    r.gmem_write(1000004,0)
    r.gmem_write(1000001,r.gmem_read(1000001)+1)
  end
  if fx then
    for row, control in ipairs(sections[tab]) do
      local param,label,format=table.unpack(control)
      local column=(row-1)%2
      local x=12+column*287
      local y=335+math.floor((row-1)/2)*36
      local value,low,high=r.TrackFX_GetParam(deck.track,fx,param)
      local text=label.."  "..(format and format:format(value) or value>0 and "On" or "Off")
      if button(x,y,277,text,not format and value>0) then
        if format then dragging={index=param,x=x,low=low,high=high}
        else r.TrackFX_SetParam(deck.track,fx,param,value>0 and 0 or 1) end
      end
    end
    if down and dragging then
      local fraction=math.max(0,math.min(1,(gfx.mouse_x-dragging.x)/277))
      r.TrackFX_SetParam(deck.track,fx,dragging.index,dragging.low+fraction*(dragging.high-dragging.low))
    else dragging=nil end
  end
  gfx.set(0.85,0.94,0.96,1);gfx.x=13;gfx.y=607
  gfx.drawstr(status,0,gfx.w-12,641)
  if fx then
    for i,label in ipairs({"Save instrument","Open instrument"}) do
      if button(12+192*(i-1),650,184,label) and not pending then
        local ok,result=pcall(i==1 and library.save or library.load,deck.track,fx,request)
        status=ok and result or "File error. Check the folder and free space."
      end
    end
    local keyboard=r.TrackFX_GetParam(deck.track,fx,68)==1
    if button(396,650,188,keyboard and "Keyboard Instrument" or "One Shot • C1",keyboard) then
      r.TrackFX_SetParam(deck.track,fx,68,keyboard and 0 or 1)
      r.TrackFX_SetParam(deck.track,fx,45,1)
    end
  end
  gfx.update()
  r.defer(draw)
end
draw()
