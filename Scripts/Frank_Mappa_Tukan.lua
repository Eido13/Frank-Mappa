-- Recognize only playable Tukan JSFX. REAPER lists these as effects.
local T={url="https://raw.githubusercontent.com/TukanStudios/TUKAN_STUDIOS_PLUGINS/main/index2.xml"}
local rank={["poly 24"]=1,["december synth"]=2,["wtfm synth"]=3,["tookan poly-g"]=4}
function T.rank(name)
 local label=(name or ""):lower():match("^js:%s*(.-)%s+%(tukan%)%s*$")
 return rank[label]
end
function T.pick(pool)
 local best,order
 for _,v in ipairs(pool) do
  local n=T.rank(v.name)
  if n and (not order or n<order) then best,order=v,n end
 end
 return best
end
function T.isInstrument(name)
 return T.rank(name) or name=="JS: Pads (Tukan)"
end
function T.index(r,pool)
 local rows={}
 for _,v in ipairs(pool) do
  if T.isInstrument(v.name) then
   local stem=v.name:sub(5)
   local path=r.GetResourcePath().."/Effects/Tukan/"..stem
   local file=io.open(path..".RPL","rb") or io.open(path..".rpl","rb")
   local n=0
   if file then
    for line in file:lines() do
     local title=line:match('^%s*<PRESET `(.*)`%s*$') or line:match('^%s*<PRESET "(.*)"%s*$')
     if title then
      rows[#rows+1]={v=v,i=n,name=title};n=n+1
     end
    end
    file:close()
   end
   if n==0 then rows[#rows+1]={v=v,name=v.label.." (default)"} end
  end
 end
 return rows
end
function T.recall(r,t,fx,row)
 if not row.i then return true end
 if not r.TrackFX_SetPresetByIndex(t,fx,row.i) then return false end
 local ok,n=r.TrackFX_GetPreset(t,fx,"")
 return ok and n==row.name and r.TrackFX_GetPresetIndex(t,fx)==row.i
end
function T.wrap(host)
 -- Local adapter only. Preserve native instrument detection and the global REAPER API.
 local function instrument(t)
  local fx=host.TrackFX_GetInstrument(t)
  if fx>=0 then return fx end
  for j=0,host.TrackFX_GetCount(t)-1 do
   local _,name=host.TrackFX_GetFXName(t,j,"")
   if T.isInstrument(name) then return j end
  end
  return fx
 end
 return setmetatable({TrackFX_GetInstrument=instrument,FM_Tukan=T},{__index=host})
end
-- One installed FX per known package plus the browser and mix dependencies.
local markers={
 "Effects/Tukan/BlueOneCompressor/BL-1C.jsfx",
 "Effects/Tukan/Bus Comp (Tukan)",
 "Effects/Tukan/Compressor 2 (Tukan)",
 "Effects/Tukan/CMeter Send (Tukan)",
 "Effects/Tukan/Dis-Treasure (Tukan)",
 "Effects/Tukan/DeNoiser (Tukan)",
 "Effects/Tukan/December Synth (Tukan)",
 "Effects/Tukan/Delaymachine (Tukan)",
 "Effects/Tukan/Delaymachine2 (Tukan)",
 "Effects/Tukan/EQ 1.1 (Tukan)",
 "Effects/Tukan/EQT-1A (Tukan)",
 "Effects/Tukan/Envelope (Tukan)",
 "Effects/Tukan/Exciter+Sub (Tukan)",
 "Effects/Tukan/ExpGate 2 (Tukan)",
 "Effects/Tukan/Goniometer (Tukan)",
 "Effects/Tukan/Guitar Amp (Tukan)",
 "Effects/Tukan/LA-1A (Tukan)",
 "Effects/Tukan/Limiter 2 (Tukan)",
 "Effects/Tukan/Meter (Tukan)",
 "Effects/Tukan/Modulation (Tukan)",
 "Effects/Tukan/NC76 (Tukan)",
 "Effects/Tukan/PreAmp (Tukan)",
 "Effects/Tukan/ABXNULL S2 (Tukan)",
 "Effects/Tukan/Crush S3 (Tukan)",
 "Effects/Tukan/Sphinx (Tukan)",
 "Effects/Tukan/SumChannel (Tukan)",
 "Effects/Tukan/SumThing (Tukan)",
 "Effects/Tukan/MIDI Arpeggiator (Tukan)",
 "Effects/Tukan/Tape (Tukan)",
 "Effects/Tukan/Tool (Tukan)",
 "Effects/Tukan/AC Trem (Tukan)",
 "Effects/Tukan/POLY 24 (Tukan)",
 "Effects/Tukan/WTFM Synth (Tukan)",
 "Effects/Tukan/tookan POLY-G (Tukan)",
 "Effects/Tukan/Pads (Tukan)",
 "Effects/Tukan/Red Lexikan S2 (Tukan)",
 "Effects/Tukan/Bus Comp S2 (Tukan)"
}
function T.present(r)
 local base=r.GetResourcePath().."/"
 for _,file in ipairs(markers) do if not r.file_exists(base..file) then return false end end
 return true
end
function T.offer(r,first)
 local title="Frank Mappa | Tukan Studios"
 local function notice(text) r.ShowMessageBox(text,title,0) end
 local function manual()
  r.GetUserInputs("ReaPack > Import repositories",1,"Copy Tukan URL,extrawidth=450",T.url)
 end
 if not (r.ReaPack_GetRepositoryInfo and r.ReaPack_AddSetRepository and r.ReaPack_ProcessQueue) then
  if r.ShowMessageBox("ReaPack is needed to install Tukan. ReaSynth works without it. Show the repository address?",title,4)==6 then manual() end
  return
 end
 local exists,url,enabled,automatic=r.ReaPack_GetRepositoryInfo("Tukan")
 if exists then
  if url~=T.url or not enabled then notice("Check your existing Tukan entry in ReaPack > Manage repositories. Its settings were left unchanged.");return end
  if not first then
   if r.ReaPack_BrowsePackages then r.ReaPack_BrowsePackages("Tukan") else notice("Use ReaPack > Browse packages and search for Tukan.") end
   return
  end
  if automatic==1 then
   if T.present(r) then return end
   if r.ShowMessageBox("Some Tukan files are missing. Review Tukan in ReaPack and install missing packages or reinstall affected packages. Open the package list?",title,4)==6 and r.ReaPack_BrowsePackages then r.ReaPack_BrowsePackages("Tukan") end
   return
  end
 end
 if r.ShowMessageBox("Install the free Tukan instruments and effects from Tukan Studios? ReaPack will add or update the official Tukan repository and enable automatic installation for all its packages, including future additions. Allow about 600 MB. Finish other ReaPack transactions first.\n\n"..T.url.."\n\nChoose No to continue with REAPER alone.",title,4)~=6 then return end
 local ok,err=r.ReaPack_AddSetRepository("Tukan",T.url,true,1)
 if not ok then notice("Could not add Tukan. "..tostring(err or ""));manual();return end
 r.ReaPack_ProcessQueue(true)
 notice("Check the ReaPack transaction report for completion or errors. Restart REAPER, then open System Check and choose Rescan. ReaSynth remains available during setup.")
end
return T
