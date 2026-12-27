-- A folder is portable without a shell, an archive utility or executable presets.
return function(r)
 local root=(os.getenv("HOME") or r.GetResourcePath()).."/Music/Frank Mappa Instruments"
 local function safe(s)
  return (s:gsub("[^%w %-_]","_"):sub(1,64):match("^%s*(.-)%s*$"))
 end
 local function copy(source,dest)
  local a=assert(io.open(source,"rb"))
  local b,err=io.open(dest,"wb")
  if not b then a:close();error(err) end
  local ok,why=pcall(function()
   while true do local data,msg=a:read(1048576);if msg then error(msg) end;if not data then break end;assert(b:write(data)) end
  end)
  a:close();assert(b:close());if not ok then error(why) end
 end
 local function saved(i)
  return (i>=1 and i<=35 and i~=27 and i~=30 and i~=31 and i~=32) or i==38 or i==43 or i==44 or (i>=45 and i<=66) or i==68
 end
 local function save(t,fx)
  local _,src=r.GetSetMediaTrackInfo_String(t,"P_EXT:FrankMappaSamplePath","",false)
  if not r.file_exists(src) then return "Load a WAV before saving." end
  local ok,fields=r.GetUserInputs("Save personal instrument",4,"Instrument,Category,Creator,Notes,extrawidth=200","My sound,Original,,")
  if not ok then return "Save canceled." end
  local name,category,creator,notes=fields:match("^([^,]*),([^,]*),([^,]*),(.*)$")
  if not name or safe(name)=="" or safe(category)=="" then return "Enter a name and category." end
  local folder=root.."/"..safe(category).."/"..safe(name).."-"..os.date("%Y%m%d-%H%M%S")..".mappainstrument"
  if r.file_exists(folder.."/sample.wav") then return "Wait a second before saving a new revision." end
  r.RecursiveCreateDirectory(folder,0)
  copy(src,folder.."/sample.wav")
  local f=assert(io.open(folder.."/instrument.txt","w"))
  f:write("Frank Mappa instrument 1\nName = ",name,"\nCategory = ",category,"\nCreator = ",creator,"\nCreated = ",os.date("%Y-%m-%d"),"\nOriginal = ",src:match("[^/]+$"),"\nNotes = ",notes,"\n")
  for i=1,68 do if saved(i) then
   local _,label=r.TrackFX_GetParamName(t,fx,i,"")
   f:write(("P%d %.17g %s\n"):format(i,r.TrackFX_GetParam(t,fx,i),label))
  end end
  assert(f:close())
  return "Saved in Music / Frank Mappa Instruments / "..safe(category)
 end
 local function load(t,fx,request)
  local ok,path=r.GetUserFileNameForRead(root.."/","Open instrument.txt from a .mappainstrument folder","txt")
  if not ok then return "Open canceled." end
  local file=assert(io.open(path,"r"))
  local settings={}
  if file:read("*l")~="Frank Mappa instrument 1" then file:close();return "Choose a Frank Mappa instrument file." end
  for line in file:lines() do
   local i,value=line:match("^P(%d+) ([^ ]+) ")
   i,value=tonumber(i),tonumber(value)
   if i and saved(i) and value then
    local _,lo,hi=r.TrackFX_GetParam(t,fx,i)
    if value>=lo and value<=hi then settings[i]=value end
   end
  end
  file:close()
  local wave=path:match("^(.*/)").."sample.wav"
  if not r.file_exists(wave) or not settings[68] then return "Incomplete instrument folder." end
  request(wave,settings)
  return "Loading instrument…"
 end
 return {save=save,load=load}
end
