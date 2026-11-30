-- Frank Mappa 5.6.4 — register actions and start the helper.
local r=reaper
local base=debug.getinfo(1,"S").source:sub(2):match("^(.+[/\\])")
local prefix="Frank_Mappa_5.6.1_"
local helper=r.AddRemoveReaScript(true,0,base..prefix.."recording_helper.lua",false)
r.AddRemoveReaScript(true,0,base..prefix.."Arturia_Preset_Diagnostic.lua",true)
r.gmem_attach("FrankMappa561")
if r.gmem_read(2)~=1 then
 if helper~=0 then r.Main_OnCommand(helper,0)
 else dofile(base..prefix.."recording_helper.lua") end
end
