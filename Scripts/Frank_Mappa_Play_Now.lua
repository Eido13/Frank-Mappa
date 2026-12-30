-- Play Now opens a separate project. Leave the user's current tab intact.
local r=reaper
local demo=r.GetResourcePath().."/Data/Frank-Mappa/Frank Mappa - Play Now.RPP"
if not r.file_exists(demo) then return r.MB("Install the Play Now project in Data/Frank-Mappa.","Frank Mappa",0) end
if r.GetPlayState()~=0 then return r.MB("Stop transport before opening Play Now.","Frank Mappa",0) end
local old=r.EnumProjects(-1,"")
r.Main_OnCommand(40859,0)
if r.EnumProjects(-1,"")==old or r.CountTracks(0)>0 then return r.MB("Open Play Now from a blank project tab.","Frank Mappa",0) end
r.Main_openProject("noprompt:"..demo)
