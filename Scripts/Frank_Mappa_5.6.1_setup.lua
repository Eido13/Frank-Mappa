-- Frank Mappa 5.9.0 — register actions and start the helper.
local r=reaper
local base=debug.getinfo(1,"S").source:sub(2):match("^(.+[/\\])")
r.AddRemoveReaScript(true,0,base.."Frank_Mappa_Play_Now.lua",false)
local prefix="Frank_Mappa_5.6.1_"
r.AddRemoveReaScript(true,0,base.."Frank_Mappa_Mix_Setup.lua",false)
local helper=r.AddRemoveReaScript(true,0,base.."Frank_Mappa_5.6.1_recording_helper.lua",false)
r.AddRemoveReaScript(true,0,base..prefix.."Arturia_Preset_Diagnostic.lua",true)
r.gmem_attach("FrankMappa580")
if r.gmem_read(2)~=1 then
 if helper~=0 then r.Main_OnCommand(helper,0)
 else dofile(base.."Frank_Mappa_5.6.1_recording_helper.lua") end
end

-- Read the host inventory without instantiating plug-ins or changing preferences.
local T=dofile(base.."Frank_Mappa_Tukan.lua")
local seen={swam=false,rack=false,synth=false,molecule=false,summer=false}
local function scan()
 for i=0,100000 do
  local ok,n=r.EnumInstalledFX(i);if not ok then break end
  if T.rank(n) then seen.tukan=true end
  n=n:lower()
  if n:match("^%w+i:") then
   if n:find("swam",1,true) then seen.swam=true end
   if n:find("reason rack plugin",1,true) then seen.rack=true end
   if n:find("reasynth",1,true) then seen.synth=true end
  end
  if n:match("^js: the analog molecule deluxe") then seen.molecule=true end
  if n:match("^js: the hot summer plus") then seen.summer=true end
 end
 local ssl=false
 for i=0,r.GetNumMIDIInputs()-1 do
  local ok,label=r.GetMIDIInputName(i,"")
  if ok and label:lower():find("uf8",1,true) then ssl=true end
 end
 local companion=false
 if r.GetOS():match("OSX") or r.GetOS():match("macOS") then
  local home=os.getenv("HOME")
  companion=home and r.file_exists(home.."/Library/Application Support/com.elgato.StreamDeck/Plugins/com.frankmappa.control.sdPlugin/manifest.json")
 end
 return table.concat({
 "Sound source    "..(seen.tukan and "Tukan available" or seen.synth and "ReaSynth available" or "Check the REAPER FX scan"),
 "SWAM    "..(seen.swam and "Instrument detected" or "Optional. Choose another instrument."),
 "Flex Rack    "..(seen.rack and "Reason detected" or seen.tukan and "Tukan" or seen.synth and "ReaSynth" or "Scan instruments"),
 "Mix Setup    "..(seen.molecule and seen.summer and "Console FX detected" or "Native stereo buses"),
 "Stream Deck    "..(companion and "Companion detected" or "Use the on-screen controls"),
 "SSL UF8    "..(ssl and "MIDI port detected" or "Use the REAPER mixer"),
 "Rea-Sixty    "..(r.NamedCommandLookup("_REASIXTY_TOGGLE_SETTINGS")>0 and "Settings available" or "Optional"),
 "","Detection does not verify licenses or hardware connections.",
 "Use General > Load Instruments > System Check to review options."
 },"\n")
end
if r.GetExtState("FrankMappa580","FirstRun590")=="" then
 local ok,report=pcall(scan)
 if ok then
  local choice=r.ShowMessageBox(report.."\n\nOpen Play Now in a new project tab? Four stock instruments are ready. Choose your MIDI input on track one. Choose No to keep building here.","Frank Mappa 5.9.0 | Your setup",4)
  if choice==6 then dofile(base.."Frank_Mappa_Play_Now.lua") end
  r.SetExtState("FrankMappa580","FirstRun590","1",true)
 end
end

-- A single detected synth does not imply the full Tukan repository is enabled.
if r.GetExtState("FrankMappa580","TukanFirstSetup")=="" then
 local ok=pcall(T.offer,r,true)
 if ok and r.ReaPack_AddSetRepository then
  r.SetExtState("FrankMappa580","TukanFirstSetup","1",true)
 elseif not ok then
  r.ShowMessageBox("Tukan setup was interrupted. Check ReaPack and run setup again. ReaSynth is available independently.","Frank Mappa",0)
 end
end
