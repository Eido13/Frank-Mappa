-- Arturia diagnostic: select an instrument track, run from Actions.
local r=reaper
local t=r.GetSelectedTrack(0,0)
if not t then r.ShowMessageBox("Select the Arturia instrument track first.","Mappa preset diagnostic",0); return end
local found={}; local report={"Frank Mappa 5.7.7 preset diagnostic"}
for f=0,r.TrackFX_GetCount(t)-1 do
 local _,name=r.TrackFX_GetFXName(t,f,"")
 report[#report+1]="FX: "..name
 for i=0,r.TrackFX_GetNumParams(t,f)-1 do
  local _,n=r.TrackFX_GetParamName(t,f,i,"")
  local _,fmt=r.TrackFX_GetFormattedParamValue(t,f,i,"")
  local v=r.TrackFX_GetParamNormalized(t,f,i)
  report[#report+1]=string.format("%d: %s = %.8f (%s)",i,n,v,fmt or "")
  local key=n:lower():gsub("[^%w]","")
  if key:find("programchange",1,true) or key:find("programselect",1,true) or key:find("bankselect",1,true) or key:find("presetselect",1,true) then found[#found+1]={f=f,i=i,n=n,v=v} end
 end
end
local path=r.GetResourcePath().."/Mappa_Arturia_Diagnostic.txt"
local file=io.open(path,"w"); if file then file:write(table.concat(report,"\n")); file:close() end
r.ShowConsoleMsg(table.concat(report,"\n").."\n")
if #found==0 then r.ShowMessageBox("No named program/bank selection parameters found. Full parameter list is in the ReaScript console.","Mappa diagnostic",0); return end
local lines={}; for j,a in ipairs(found) do lines[#lines+1]=j..": "..a.n end
r.ShowMessageBox(table.concat(lines,"\n"),"Discovered controls",0)
local ok,s=r.GetUserInputs("Test exposed preset control",2,"Control number,Program value (0-127)","1,1")
if not ok then return end
local j,k=s:match("^%s*(%d+)%s*,%s*(%d+)%s*$"); j=tonumber(j); k=tonumber(k)
if not j or not found[j] or not k or k>127 then r.ShowMessageBox("Invalid control or value.","Mappa",0); return end
local a=found[j]
if r.GetPlayState()~=0 then r.ShowMessageBox("Stop transport before testing.","Mappa",0); return end
if r.ShowMessageBox("Test "..a.n.." at normalized value "..(k/127).."? This may change the current sound. Use a disposable instrument track.","Mappa",1)~=1 then return end
r.TrackFX_Show(t,a.f,3)
local applied=r.TrackFX_SetParamNormalized(t,a.f,a.i,k/127)
local start=r.time_precise()
local function check()
 if r.time_precise()-start<0.7 then r.defer(check); return end
 if not r.ValidatePtr2(0,t,"MediaTrack*") then return end
 local _,preset=r.TrackFX_GetPreset(t,a.f,"")
 local _,fmt=r.TrackFX_GetFormattedParamValue(t,a.f,a.i,"")
 r.ShowMessageBox("Host accepted: "..tostring(applied).."\nControl value: "..tostring(fmt).."\nHost preset: "..tostring(preset).."\nCheck the actual Arturia patch name on screen. Host acceptance alone does not prove sound recall.","Mappa test result",0)
end
r.defer(check)
