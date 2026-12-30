-- Keep the registered names and bridge for projects using the original FX filename.
local function is_mappa_fx(key)
 return key:find("frankmappa561jsfx",1,true)
end
-- Frank Mappa 5.9.0 recording helper
-- Run host API calls on the main deferred Lua thread, not inside browser coroutines.
local host_reaper,host_gfx=reaper,gfx
local script_dir=debug.getinfo(1,"S").source:sub(2):match("^(.+[/\\])")
local function host_proxy(host)
 return setmetatable({}, {
  __index=function(_,key)
   local value=host[key]
   if type(value)~="function" then return value end
   return function(...)
    local _,main=coroutine.running()
    if main then return value(...) end
    local result=table.pack(coroutine.yield("host_call",value,table.pack(...)))
    if not result[1] then error(result[2],2) end
    return table.unpack(result,2,result.n)
   end
  end,
  __newindex=function(_,key,value) host[key]=value end
 })
end
local r,gfx=dofile(script_dir.."Frank_Mappa_Tukan.lua").wrap(host_proxy(host_reaper)),host_proxy(host_gfx)
r.FM_Finder=dofile(script_dir.."Frank_Mappa_Finder.lua")
r.gmem_attach("FrankMappa580")
local _,_,section,cmd=r.get_action_context()
if r.gmem_read(2)==1 then r.ShowMessageBox("Helper already running. Stop it from Actions before restarting.","Mappa",0); return end
r.gmem_write(1101052,0)
-- Mirror Quick Start dismissal between offline JSFX instances and this profile.
local welcome_saved=r.GetExtState("FrankMappa","QuickStartDismissed")=="1"
if welcome_saved then r.gmem_write(1299990,1) end
r.gmem_write(2,1)
local last=r.gmem_read(1)
local last_info=r.gmem_read(10)
r.gmem_write(13,0)
r.gmem_write(11,0)
local next_info_poll=0
local function finish_auto()
 r.gmem_write(8,0)
end
finish_auto()
local guard=dofile(script_dir.."Frank_Mappa_record_protection.lua")(r)
local touch=dofile(script_dir.."Frank_Mappa_touch_record.lua")(r,script_dir)
local ghost=dofile(script_dir.."Frank_Mappa_ghost.lua")(r)
local transport_cleanup=function() touch.abort(); guard.restore(); r.gmem_write(1000742,0) end
r.atexit(function() transport_cleanup(); finish_auto(); r.gmem_write(1101052,0); r.gmem_write(2,0); r.gmem_write(9,0); r.gmem_write(11,0); r.gmem_write(13,0); r.SetToggleCommandState(section,cmd,0); r.RefreshToolbar2(section,cmd) end)
r.SetToggleCommandState(section,cmd,1); r.RefreshToolbar2(section,cmd)
-- Derive a clean instrument name from the original FX name, not its user alias.
local function swam_name(raw)
 local n=(raw or ""):gsub("^%s*%d+%s+", ""):gsub("^%s*[%w]+:%s*", ""):gsub("%s*%b()", "")
 local low=n:lower()
 if low:find("poly%s*swam") or low:find("swam%s*poly") then return "Poly SWAM" end
 local a,b=low:find("%f[%a]swam%f[%A]")
 if not a then return nil end
 n=n:sub(b+1):gsub("^[%s%d_%-]+", ""):gsub("[%s_%-]+$", "")
 n=n:gsub("%s+[vV]?%d+[%d%.]*$", ""):gsub("_", " ")
 if n=="" then return nil end
 return n
end
local swam_track_icons={
 {"trombone", "Brass/RT_Brass_Trombone.png", "trombone.png"},
 {"flugel", "Brass/RT_Brass_Flugel-Horn.png", "trumpet.png"},
 {"trumpet", "trumpet.png"},
 {"french horn", "Brass/RT_Brass_French-Horn.png", "trumpet.png"},
 {"tuba", "Brass/RT_Brass_Tuba.png", "trombone.png"},
 {"euphonium", "Brass/RT_Brass_Tuba.png", "trombone.png"},
 {"alto sax", "Woodwind/RT_Woodwind_Saxophone-Alto.png", "sax.png"},
 {"baritone sax", "Woodwind/RT_Woodwind_Saxophone-Baritone.png", "sax.png"},
 {"soprano sax", "Woodwind/RT_Woodwind_Saxophone-Soprano.png", "sax.png"},
 {"tenor sax", "Woodwind/RT_Woodwind_Saxophone-Tenor.png", "sax.png"},
 {"sax", "Woodwind/RT_Woodwind_Saxophone.png", "sax.png"},
 {"bass clarinet", "Woodwind/RT_Woodwind_Clarinet-Bass.png", "Woodwind/RT_Woodwind_Clarinet.png"},
 {"clarinet", "Woodwind/RT_Woodwind_Clarinet.png"},
 {"bassoon", "Woodwind/RT_Woodwind_Bassoon.png"},
 {"english horn", "Woodwind/RT_Woodwind_Oboe.png"},
 {"oboe", "Woodwind/RT_Woodwind_Oboe.png"},
 {"flute", "Woodwind/RT_Woodwind_Flute.png"},
 {"piccolo", "Woodwind/RT_Woodwind_Flute.png"},
 {"double bass", "double_bass.png"},
 {"cello", "cello.png"},
 {"viola", "Strings/RT_Strings_S_Viola.png", "violin.png"},
 {"violin", "violin.png"},
}
-- Match the accent colors in Audio Modeling's instrument artwork.
local swam_track_colors={}
for _,group in ipairs({
 {0x62DBFF, "Alto Flute", "Bass Flute", "Flute", "Piccolo", "VariFlute"},
 {0xFFA800, "Alto Sax", "Baritone Sax", "Soprano Sax", "Tenor Sax"},
 {0x746FFF, "Alto Trombone", "Bass Trombone", "Double Bass Trombone", "Tenor Bass Trombone", "Tenor Trombone"},
 {0x3EFF7F, "Bass Clarinet", "Clarinet", "Viola Section", "Viola"},
 {0xF7446D, "Bass Tuba", "Euphonium", "French Horn Bb", "French Horn F", "Tuba Eb"},
 {0xFB6666, "Bassoon", "Contrabassoon", "Double Bass Section", "Double Bass", "English Horn", "Oboe"},
 {0xECAD2B, "Cello Section", "Cello"},
 {0xC93AF6, "Flugelhorn Eb", "Flugelhorn", "Piccolo Trumpet", "Trumpet C", "Trumpet"},
 {0x00FFC9, "Violin Section", "Violin"},
}) do
 for i=2,#group do swam_track_colors[group[i]:lower()]=group[1] end
end
local function set_swam_track_appearance(track,name)
 local color=swam_track_colors[name:lower()]
 if color then
  r.SetTrackColor(track,r.ColorToNative((color>>16)&255,(color>>8)&255,color&255))
 end
 local key=name:lower()
 local root=r.GetResourcePath().."/Data/track_icons/"
 local icon="midi.png"
 for _,entry in ipairs(swam_track_icons) do
  if key:find(entry[1],1,true) then
   if r.file_exists(root..entry[2]) then icon=entry[2]
   elseif entry[3] and r.file_exists(root..entry[3]) then icon=entry[3] end
   break
  end
 end
 if r.file_exists(root..icon) then
  r.GetSetMediaTrackInfo_String(track,"P_ICON",root..icon,true)
 end
end
local function auto_name(t)
 local found,raw_names=nil,{}
 for j=0,r.TrackFX_GetCount(t)-1 do
  local _,display=r.TrackFX_GetFXName(t,j,"")
  local _,original=r.TrackFX_GetNamedConfigParm(t,j,"original_name")
  local name=swam_name(original) or swam_name(display)
  if name then
   if found and found~=name then return end
   found=name; raw_names[#raw_names+1]=display or ""; raw_names[#raw_names+1]=original or ""
  end
 end
 if not found then return end
 local _,current=r.GetSetMediaTrackInfo_String(t,"P_NAME","",false)
 local _,previous=r.GetSetMediaTrackInfo_String(t,"P_EXT:MAPPA_AUTO_SWAM_NAME","",false)
 current=current or ""; previous=previous or ""
 local eligible=current=="" or current:match("^Mappa Instrument %d+$") or (previous~="" and current==previous)
 for _,raw in ipairs(raw_names) do
  if raw~="" and (current==raw or current:gsub("^%d+%s+", "")==raw) then eligible=true end
 end
 if eligible and current~=found then
  if r.GetSetMediaTrackInfo_String(t,"P_NAME",found,true) then
   r.GetSetMediaTrackInfo_String(t,"P_EXT:MAPPA_AUTO_SWAM_NAME",found,true)
   r.TrackList_AdjustWindows(false); r.UpdateArrange()
  end
 end
end

-- Track names are user-editable; only update names owned by Mappa.
local function track_string(t,key,value)
 local _,v=r.GetSetMediaTrackInfo_String(t,key,value or "",value~=nil)
 return v or ""
end

local function generic_patch(p) return type(p)=="string" and (p:lower():match("^%s*program%s*%d+%s*$") or p:lower():match("^%s*program%s*list")) end
local function patch_title(s)
 s=(s or ""):gsub("^Arturia:%s*", ""):gsub("^File:%s*", ""):gsub("%s*%[.-%]%s*%(manual load%)$", "")
 s=s:gsub("%s*%[playlist%s*/%s*learn%]%s*$", "")
 s=s:match("[^/\\]+$") or s
 s=s:gsub("%.vstpreset$", ""):gsub("%.preset$", ""):gsub("%s+", " "):match("^%s*(.-)%s*$")
 return s
end
local function compact_patch(s, instrument)
 s=patch_title(s):gsub("%s*%(Arturia catalog%)$", ""):gsub("%s*%(manual load%)$", "")
 local function strip(prefix)
  if not prefix or prefix=="" then return end
  local lower=s:lower(); prefix=prefix:lower()
  if lower:sub(1,#prefix)==prefix and #s>#prefix and s:sub(#prefix+1,#prefix+1):match("[%s:%-_/|]") then
   s=s:sub(#prefix+1):gsub("^[%s:%-_/|]+", "")
  end
 end
 instrument=(instrument or ""):gsub("^[^:]+:%s*", ""):gsub("%s*%b()$", "")
 s=s:gsub("^[Pp][Rr][Oo][Gg][Rr][Aa][Mm][%s_%-]*[Ll][Ii][Ss][Tt][%s_:%-]+", "")
 local original=s
 for i=1,5 do
  strip("Program List"); strip("ProgramList"); strip("Program_List"); strip("Arturia"); strip(instrument); strip("Synclavier V"); strip("Synclavier")
 end
 return s~="" and s or original
end
local function arturia_catalog(v)
 local function norm(x) return x:lower():gsub("[^%w]","") end
 local target=norm(v.label); local results,seen={},{}
 local function matches(a) local x=norm(a); return x==target or (x:gsub("%d+$", "")==target:gsub("%d+$", "") and (not x:match("%d+$") or not target:match("%d+$"))) end
 local function add(name,bank)
  name=patch_title(name)
  if name=="" or name:sub(1,1)=="." or generic_patch(name) then return end
  local key=name:lower()
  if not seen[key] then seen[key]=true; results[#results+1]={name=name,bank=bank} end
 end
 local home=os.getenv("HOME") or ""
 local roots={"/Library/Arturia/Presets",home.."/Library/Arturia/Presets"}
 local custom=r.GetExtState("FrankMappa","ArturiaPresetRoot")
 if custom~="" then roots[#roots+1]=custom end
 local function quote(x) return "'"..x:gsub("'","'\\''").."'" end
 local function sql(db,q)
  if not r.ExecProcess then return "" end
  local out=r.ExecProcess("/usr/bin/sqlite3 -readonly -noheader -separator '|' "..quote(db).." "..quote(q),2000)
  return type(out)=="string" and out:gsub("^[^\n]*\n", "",1) or ""
 end
 local function ident(x) return '"'..x:gsub('"','""')..'"' end
 local visited=0
 local function walk(path,bank,depth)
  if depth>8 or visited>10000 then return end
  visited=visited+1
  local i=0
  while true do local f=r.EnumerateFiles(path,i); if not f then break end; i=i+1
   if not f:match("%.[Ii][Nn][Ff][Oo]$") and not f:match("%.[Dd][Bb]3?$") and not f:match("%.xml$") and not f:match("%.json$") then add(f,bank) end
  end
  i=0
  while true do local d=r.EnumerateSubdirectories(path,i); if not d then break end; i=i+1; if d:sub(1,1)~="." then walk(path.."/"..d,bank.."/"..d,depth+1) end end
 end
 for _,root in ipairs(roots) do
  local db=root.."/db.db3"; local f=io.open(db,"rb")
  if f then f:close()
   for tbl in sql(db,"SELECT name FROM sqlite_master WHERE type='table' AND lower(name) LIKE '%preset%';"):gmatch("[^\r\n]+") do
    local cols={}; for line in sql(db,"PRAGMA table_info("..ident(tbl)..");"):gmatch("[^\r\n]+") do local c=line:match("^%d+|([^|]+)|"); if c then cols[norm(c)]=c end end
    local name=cols.presetname or cols.name; local inst=cols.instrumentname or cols.instrument or cols.productname or cols.product; local bank=cols.bankname or cols.bank; local path=cols.filepath or cols.path or cols.filename
    if name and (inst or path) then
     local q="SELECT "..ident(name)..","..(inst and ident(inst) or "''")..","..(bank and ident(bank) or "''")..","..(path and ident(path) or "''").." FROM "..ident(tbl).." LIMIT 100000;"
     for line in sql(db,q):gmatch("[^\r\n]+") do local n,a,b,p=line:match("^([^|]*)|([^|]*)|([^|]*)|(.*)$"); if n and (matches(a) or (p~="" and matches(p:match("([^/]+)[/][^/]+[/][^/]+[/][^/]+$") or ""))) then add(n,b~="" and b or "Database") end end
    end
   end
  end
  local i=0; while true do local d=r.EnumerateSubdirectories(root,i); if not d then break end; i=i+1; if matches(d) then walk(root.."/"..d,"",0) end end
 end
 table.sort(results,function(a,b) return a.name:lower()<b.name:lower() end)
 return results
end


local function library_root() return r.GetResourcePath().."/MappaPresetStates" end
local function read_binary(path)
 local f=io.open(path,"rb"); if not f then return nil end
 local s=f:read("*a"); f:close(); return s
end
local function state_hash(key)
 local h=2166136261; for i=1,#key do h=((h ~ key:byte(i))*16777619)&0xffffffff end
 return string.format("%08x",h)..".state"
end
local function valid_state(name,s)
 if not s or not name:match("^%x%x%x%x%x%x%x%x%.state$") then return false end
 local key,kind,data=s:match("^([^\n]+)\n([^\n]+)\n(.+)$")
 return key and key:find("|",1,true) and state_hash(key)==name and (kind=="vst_chunk" or kind=="vst_chunk_program") and #data>0
end
local function atomic_write(path,s)
 local tmp=path..".tmp"; local f=io.open(tmp,"wb"); if not f then return false end
 local ok=f:write(s); local closed=f:close()
 if not ok or not closed or read_binary(tmp)~=s then os.remove(tmp); return false end
 local moved=os.rename(tmp,path); if not moved then os.remove(tmp); return false end
 return true
end
local function library_entries()
 local root=library_root(); local entries={}; local bad=0; local i=0
 while true do local n=r.EnumerateFiles(root,i); if not n then break end; i=i+1
  if n:match("%.state$") then local s=read_binary(root.."/"..n); if valid_state(n,s) then entries[#entries+1]={n,s} else bad=bad+1 end end
 end
 table.sort(entries,function(a,b) return a[1]<b[1] end); return entries,bad
end
local function pack_library(entries)
 local parts={"MAPPALIB1\n",string.pack(">I4",#entries)}
 for _,e in ipairs(entries) do parts[#parts+1]=e[1]; parts[#parts+1]=string.pack(">I4",#e[2]); parts[#parts+1]=e[2] end
 return table.concat(parts)
end
local function unpack_library(s)
 if not s or s:sub(1,10)~="MAPPALIB1\n" then error("Invalid library header") end
 local count,pos=string.unpack(">I4",s,11); if count>100000 then error("Invalid entry count") end
 local entries,seen={},{}
 for i=1,count do
  local n=s:sub(pos,pos+13); pos=pos+14; local len; len,pos=string.unpack(">I4",s,pos)
  if len>#s-pos+1 then error("Truncated library") end
  local data=s:sub(pos,pos+len-1); pos=pos+len
  if seen[n] or not valid_state(n,data) then error("Invalid or duplicate state: "..n) end
  seen[n]=true; entries[#entries+1]={n,data}
 end
 if pos~=#s+1 then error("Unexpected trailing data") end
 return entries
end
local function backup_library()
 local entries,bad=library_entries(); if bad>0 then return false,"Invalid states found; existing backups retained." end
 local root=library_root().."/Backups"; r.RecursiveCreateDirectory(root,0)
 local slot=tonumber(r.GetExtState("FrankMappa","BackupSlot")) or 0; slot=slot%3+1
 if not atomic_write(root.."/Backup-"..slot..".mappalib",pack_library(entries)) then return false,"Backup write failed" end
 r.SetExtState("FrankMappa","BackupSlot",tostring(slot),true); return true,#entries.." sounds backed up."
end
local function library_manager()
 local entries,bad=library_entries()
 local choice=r.ShowMessageBox("Learned sounds: "..#entries.."\nInvalid state files: "..bad.."\n\nYes: export library\nNo: import / restore library\nCancel: close","Mappa Preset Library",3)
 if choice==6 then
  local ok,path=r.GetUserInputs("Export Mappa library",1,"Full output file path,extrawidth=350",(os.getenv("HOME") or r.GetResourcePath()).."/Desktop/Mappa_Presets_"..os.date("%Y%m%d_%H%M%S")..".mappalib")
  if not ok then return end
  if not path:match("%.mappalib$") then path=path..".mappalib" end
  if read_binary(path) then r.ShowMessageBox("File exists. Choose a new filename.","Mappa",0); return end
  local success=bad==0 and atomic_write(path,pack_library(entries)); r.ShowMessageBox(success and ("Exported "..#entries.." sounds to:\n"..path) or "Export failed or invalid states found.","Mappa",0)
 elseif choice==7 then
  local ok,path=r.GetUserFileNameForRead("","Import or restore Mappa library","mappalib"); if not ok then return end
  local valid,incoming=pcall(unpack_library,read_binary(path)); if not valid then r.ShowMessageBox(tostring(incoming),"Mappa import rejected",0); return end
  local backed,msg=backup_library(); if not backed then r.ShowMessageBox(msg,"Mappa import cancelled",0); return end
  local root=library_root(); r.RecursiveCreateDirectory(root,0); local added,skipped,failed=0,0,0
  for _,e in ipairs(incoming) do local dest=root.."/"..e[1]; if read_binary(dest) then skipped=skipped+1 elseif atomic_write(dest,e[2]) then added=added+1 else failed=failed+1 end end
  r.ShowMessageBox("Imported: "..added.."\nExisting retained: "..skipped.."\nFailed: "..failed,"Mappa library merge",0)
 end
end

local function saved_catalog(v)
 local root=r.GetResourcePath().."/MappaPresetStates"
 local results={}; local i=0
 while true do
  local f=r.EnumerateFiles(root,i); if not f then break end; i=i+1
  if f:match("%.state$") then
   local file=io.open(root.."/"..f,"rb")
   if file then
    local key=file:read("*l"); local kind=file:read("*l"); file:close()
    local prefix=v.name.."|"
    if key and key:sub(1,#prefix)==prefix and (kind=="vst_chunk" or kind=="vst_chunk_program") then results[#results+1]=key:sub(#prefix+1) end
   end
  end
 end
 table.sort(results); return results
end

local function instrument_info(t)
 local f=r.TrackFX_GetInstrument(t)
 if f<0 then return nil end
 local _,raw=r.TrackFX_GetFXName(t,f,"")
 local _,original=r.TrackFX_GetNamedConfigParm(t,f,"original_name")
 local name=swam_name(original) or swam_name(raw) or (original and original~="" and original or raw or "Instrument")
 name=name:gsub("^%s*[%w]+:%s*",""):gsub("%s*%b()$","")
 local ok,patch=r.TrackFX_GetPreset(t,f,"")
 if generic_patch(patch) then patch=nil end
 if not ok or type(patch)~="string" or patch:match("^%s*$") then patch=nil end
 return name,patch,r.TrackFX_GetFXGUID(t,f)
end
local function sync_patch(t)
 local instrument,patch,guid=instrument_info(t)
 if not instrument then auto_name(t); return "" end
 local current=track_string(t,"P_NAME")
 if track_string(t,"P_EXT:MAPPA_MANUAL_VERIFIED")==current and current~="" then
  local same=track_string(t,"P_EXT:MAPPA_PATCH_FX_GUID")==guid
  if same and (not patch or track_string(t,"P_EXT:MAPPA_HOST_AT_CAPTURE")==patch) then return instrument end
  track_string(t,"P_EXT:MAPPA_MANUAL_VERIFIED","")
 end
 local pending=track_string(t,"P_EXT:MAPPA_PENDING_PATCH")
 if pending~="" then
  if patch and compact_patch(patch,instrument):lower()==compact_patch(pending,instrument):lower() then
   track_string(t,"P_EXT:MAPPA_PENDING_PATCH","")
  elseif current:match("^Select: ") then return instrument
  else track_string(t,"P_EXT:MAPPA_PENDING_PATCH",""); return instrument end
 end
 local owned=track_string(t,"P_EXT:MAPPA_PATCH_AUTO_NAME")
 local oldguid=track_string(t,"P_EXT:MAPPA_PATCH_FX_GUID")
 if oldguid==guid and not patch then
  local saved=track_string(t,"P_EXT:MAPPA_PATCH_LAST")
  if saved~="" then patch=saved end
 end
 local eligible=current=="" or current:match("^Mappa Instrument %d+$") or (owned~="" and current==owned) or (swam_name(current)==instrument and current:match("^%s*%d+%s+[%w]+:"))
 if eligible then
  local desired=patch and compact_patch(patch,instrument) or instrument
  if swam_name(current) or track_string(t,"P_EXT:MAPPA_SWAM_ENSEMBLE")=="1" then desired=instrument end
  if desired=="" or current:match("^Mappa Instrument %d+$") then desired=patch and compact_patch(patch,instrument) or instrument end
  if current~=desired then track_string(t,"P_NAME",desired); r.TrackList_AdjustWindows(false); r.UpdateArrange() end
  if owned~=desired then track_string(t,"P_EXT:MAPPA_PATCH_AUTO_NAME",desired) end
  if oldguid~=guid then track_string(t,"P_EXT:MAPPA_PATCH_FX_GUID",guid or "") end
  if track_string(t,"P_EXT:MAPPA_PATCH_LAST")~=(patch or "") then track_string(t,"P_EXT:MAPPA_PATCH_LAST",patch or "") end
 end
 return instrument
end

local browser_task
local browser_open=false
local browser_section="FrankMappa"
local function save_browser_position()
 if not browser_open then return end
 local _,x,y=gfx.dock(-1,0,0,0,0)
 if x and y then
  local pos=string.format("%d,%d",math.floor(x),math.floor(y))
  if r.GetExtState(browser_section,"InstrumentBrowserPosition")~=pos then r.SetExtState(browser_section,"InstrumentBrowserPosition",pos,true) end
 end
end
local function close_browser()
 if browser_open then save_browser_position(); gfx.quit(); browser_open=false end
end
r.atexit(close_browser)
local insert_cue=dofile(script_dir.."Frank_Mappa_cues.lua")
local write_recall_anchor=dofile(script_dir.."Frank_Mappa_loop_recall.lua")
local pending_cues={}
local looper_item_tag="P_EXT:FrankMappaLooperRecording"
local function committed_overlaps(project,track,first,last,tag_key)
 local count=track and r.CountTrackMediaItems(track) or r.CountMediaItems(project)
 for index=0,count-1 do
  local item=track and r.GetTrackMediaItem(track,index) or r.GetMediaItem(project,index)
  local _,tag=r.GetSetMediaItemInfo_String(item,tag_key,"",false)
  if tag=="1" and r.GetMediaItemInfo_Value(item,"B_MUTE")==0 then
   local start=r.GetMediaItemInfo_Value(item,"D_POSITION")
   local finish=start+r.GetMediaItemInfo_Value(item,"D_LENGTH")
   if start<last and finish>first then return true end
  end
 end
 return false
end
local function write_cue(_,project,track,time,kind,value,label,fx,checkpoint)
 pending_cues[#pending_cues+1]={project,track,time,kind,value,label,fx,checkpoint,ghost.active and r.GetPlayState()==1}
 return true
end
local function flush_cues(force)
 if #pending_cues==0 then return end
 local batch,waiting={},{}
 for _,cue in ipairs(pending_cues) do
  local queue=cue[9] and not force and r.GetPlayStateEx(cue[1])~=0 and waiting or batch
  queue[#queue+1]=cue
 end
 pending_cues=waiting
 local failed=0
 local playable_loops={}
 for index,cue in ipairs(batch) do
  if r.ValidatePtr2(cue[1],cue[2],"MediaTrack*") then
   local skip=false
   local loop_start=cue[4]==5 or cue[4]==6 or (cue[4]==3 and cue[5]==2)
   local sample_start=cue[4]==1 and cue[5]==1
   if loop_start or sample_start then
    local finish=math.huge
    for next_index=index+1,#batch do
     local next_cue=batch[next_index]
     if next_cue[1]==cue[1] and next_cue[2]==cue[2] and (sample_start and next_cue[4]==1 or loop_start and next_cue[4]>=3 and next_cue[4]<=6 and next_cue[4]~=4) then
      finish=next_cue[3]
      break
     end
    end
    local track=sample_start and cue[2] or nil
    local tag=sample_start and "P_EXT:FrankMappaSampleRecording" or looper_item_tag
    skip=committed_overlaps(cue[1],track,cue[3],finish,tag)
   end
   if cue[4]==8 and cue[8] then
    if playable_loops[cue[2]] and not write_recall_anchor(r,cue[1],cue[2],cue[3],cue[5],cue[8]) then failed=failed+1 end
   elseif skip and sample_start and cue[7] then
    if not insert_cue(r,cue[1],cue[2],cue[3],1,0,cue[6],cue[7],true) then failed=failed+1 end
   elseif not skip and not insert_cue(r,table.unpack(cue,1,7)) then failed=failed+1
   elseif cue[8] and (cue[8].scene or cue[8].mapping) then
    if not write_recall_anchor(r,cue[1],cue[2],cue[3],cue[8].scene or cue[8].mapping,cue[8]) then failed=failed+1 end
   elseif cue[8] then
    local revision=not skip and (cue[4]==5 or cue[4]==6) and cue[5] or 0
    playable_loops[cue[2]]=revision~=0
    if not write_recall_anchor(r,cue[1],cue[2],cue[3],revision,cue[8]) then failed=failed+1 end
   end
  else failed=failed+1 end
 end
 if failed>0 then
  r.ShowMessageBox(("%d timeline cues could not be saved."):format(failed),"Frank Mappa Automation Record",0)
 end
end
r.atexit(function() transport_cleanup(); flush_cues(true) end)
local perf_find
local samples=dofile(script_dir.."Frank_Mappa_samples.lua")(r,write_cue,ghost,function() return perf_find() end)
local function build_samples()
 local error_message=samples.create()
 if error_message then r.ShowMessageBox(error_message,"Samples from Hell",0) end
end
local function inventory579(vendor)
  local pool,seen={},{}
  local skipped_poly_swam=false
  local i=0
  while true do
   local ok,name,ident=r.EnumInstalledFX(i); if not ok then break end; i=i+1
   local low=name:lower()
   local format=low:match("^([^:]+):")
   local priority=({vst3i=4,aui=3,clapi=2,vsti=1,dxi=1,lv2i=1})[format]
   if r.FM_Tukan.isInstrument(name) then priority=1;format="jsfx" end
   local match=vendor==4 or vendor==1 and low:find("swam",1,true) or vendor==2 and low:find("arturia",1,true) or vendor==3 and low:find("omnisphere",1,true)
   local is_poly_swam_vst3=format=="vst3i" and swam_name(name)=="Poly SWAM"
   if match and is_poly_swam_vst3 then skipped_poly_swam=true end
   -- Keep the crash-associated VST3 out of preset probes and ensembles.
   if priority and match and not is_poly_swam_vst3 then
    local label=name:gsub("^[^:]+:%s*", ""):gsub("%s*%(%d+ out%)%s*$", ""):gsub("%s*%(%d+%->%d+ch%)%s*$","")
    label=label:gsub("%(Universal Audio %(UADx%)%)$","(Universal Audio)")
    local maker=label:match("%(([^()]*)%)%s*$")
    if maker then label=label:gsub("%s*%([^()]*%)%s*$", "") end
    maker=maker or "Other / Unknown"
    if maker=="Steinberg Media Technologies" then maker="Steinberg" end
    if low:find("swam",1,true) then maker="SWAM"
    elseif low:find("arturia",1,true) then maker="Arturia"
    elseif low:find("omnisphere",1,true) or low:find("keyscape",1,true) or low:find("spectrasonics",1,true) then maker="Spectrasonics"
    elseif low:find("superior drummer",1,true) or low:find("ezdrummer",1,true) or low:find("toontrack",1,true) then maker="Toontrack"
    elseif low:find("roland",1,true) then maker="Roland"
    elseif low:find("native instruments",1,true) or low:find("kontakt",1,true) then maker="Native Instruments"
    elseif low:find("dexibell",1,true) then maker="Dexibell" end
    local key=(maker.."/"..label):lower():gsub("%s+", " ")
    local format_label=({jsfx="JSFX",vst3i="VST3",aui="AU",vsti="VST2",clapi="CLAP",dxi="DX",lv2i="LV2"})[format] or format
    local entry={name=name,low=low,maker=maker,label=label,priority=priority,format=format_label,key=key}
    local format_key=key.."/"..format
    if not seen[format_key] then pool[#pool+1]=entry; seen[format_key]=true end
   end
  end
  table.sort(pool,function(a,b)
   if a.priority~=b.priority then return a.priority>b.priority end
   return a.name:lower()<b.name:lower()
  end)
  return pool,skipped_poly_swam
end
local panel579
local function prepare()
 local request=r.gmem_read(3)
 if r.GetPlayState() & 4 ~= 0 then r.ShowMessageBox("Stop recording first.","Mappa",0); return end
 local function mapper(t)
  for i=0,r.TrackFX_GetCount(t)-1 do
   local _,name=r.TrackFX_GetFXName(t,i,"")
   local _,original=r.TrackFX_GetNamedConfigParm(t,i,"original_name")
   local _,ident=r.TrackFX_GetNamedConfigParm(t,i,"fx_ident")
   local key=((name or "").." "..(original or "").." "..(ident or "")):lower():gsub("[^%w]","")
   if is_mappa_fx(key) and r.TrackFX_GetEnabled(t,i) then return i end
  end
  return -1
 end
 local tr=r.GetSelectedTrack(0,0)
 local fx=tr and mapper(tr) or -1
 if fx<0 or r.CountSelectedTracks(0)~=1 then
  local matches={}
  for i=0,r.CountTracks(0)-1 do local t=r.GetTrack(0,i); local f=mapper(t); if f>=0 then matches[#matches+1]={t,f} end end
  if #matches~=1 then r.ShowMessageBox("Select one track containing Mappa 5.9.0. Found "..#matches.." eligible tracks in project.","Mappa",0); return end
  tr,fx=matches[1][1],matches[1][2]
  -- A unique eligible instance is unambiguous; do not interrupt the browser.
  if request~=3 then
   local _,name=r.GetTrackName(tr, ""); name=type(name)=="string" and name or "Selected track"
   if r.ShowMessageBox("Use Mappa on track: "..name.."?","Mappa 5.9.0",1)~=1 then return end
  end
 end
 if request==6 then
  if r.GetPlayState()~=0 then r.ShowMessageBox("Stop REAPER before export.","Mappa",0); return end
  local n=math.floor(r.gmem_read(16)); local len=r.gmem_read(17); local volume=r.gmem_read(18)
  if n<1 or n>65536 or len<=0 then return end
  local events,targets,unarmed={},{},{}
  for i=0,n-1 do local t=r.gmem_read(2000+i*3); local m=math.floor(r.gmem_read(2001+i*3)); local d=math.floor(r.gmem_read(2002+i*3)); local ch=(m&15)+1; events[ch]=events[ch] or {}; table.insert(events[ch],{t,m,d,i}) end
  for i=0,r.GetTrackNumSends(tr,0)-1 do
   local flags=math.floor(r.GetTrackSendInfo_Value(tr,0,i,"I_MIDIFLAGS"))
   local ch=flags&31
   local dest=r.GetTrackSendInfo_Value(tr,0,i,"P_DESTTRACK")
   if events[ch] and dest and dest~=tr and r.GetTrackSendInfo_Value(tr,0,i,"I_SRCCHAN")==-1
     and r.GetTrackSendInfo_Value(tr,0,i,"B_MUTE")==0 then
    targets[ch]=targets[ch] or {}
    if r.GetMediaTrackInfo_Value(dest,"I_RECARM")~=0 then
     table.insert(targets[ch],{dest,(flags>>5)&31})
    else
     unarmed[dest]=true
    end
   end
  end
  for ch in pairs(events) do
   if not targets[ch] then r.ShowMessageBox("Missing active MIDI destination for channel "..ch,"Mappa",0); return end
  end
  guard.report(unarmed)
  local replacing=guard.mode==3
  if not replacing and r.ShowMessageBox("Export one loop at the edit cursor to instrument tracks? Existing items are retained.","Mappa",1)~=1 then return end
  local start=r.TimeMap2_timeToQN(0,r.GetCursorPosition())
  local first,last=r.TimeMap2_QNToTime(0,start),r.TimeMap2_QNToTime(0,start+len)
  local skipped,originals,created,failed={},{},{},{}
  for channel,routes in pairs(targets) do
   for i=#routes,1,-1 do
    local track=routes[i][1]
    if replacing then originals[track]=guard.replacement_items(track,first,last) end
    if (replacing and not originals[track]) or (not replacing and not guard.allowed(track,first,last)) then
     skipped[track]=true
     table.remove(routes,i)
    end
   end
   if #routes==0 then targets[channel]=nil end
  end
  guard.end_replacement()
  guard.report(skipped)
  if not next(targets) then return end
  r.Undo_BeginBlock()
  for ch,list in pairs(events) do
   table.sort(list,function(a,b) if a[1]==b[1] then return a[4]<b[4] end return a[1]<b[1] end)
   for _,target in ipairs(targets[ch] or {}) do
    local track=target[1]
    local item=r.CreateNewMIDIItemInProj(track,start,start+len,true)
    if item then
     created[track]=created[track] or {}
     table.insert(created[track],item)
    end
    local take=item and r.GetActiveTake(item)
    local note_count=0
    local function insert_note(...)
     if r.MIDI_InsertNote(take,...) then note_count=note_count+1 else failed[track]=true end
    end
    if take then
     r.SetMediaItemInfo_Value(item,"I_MIXFLAG",1)
     local held={}; local out=target[2]>0 and target[2]-1 or ch-1
     local function ppq(t) return r.MIDI_GetPPQPosFromProjQN(take,start+t) end
     for _,e in ipairs(list) do
      local kind=e[2]&240
      local pitch,value=e[3]&127,(e[3]>>8)&127
      local t=math.max(0,math.min(len,e[1]))
      if kind==144 and value>0 then
       held[pitch]=held[pitch] or {}
       table.insert(held[pitch],{t,value})
      elseif kind==128 or kind==144 then
       local q=held[pitch]
       if q and #q>0 then
        local a=table.remove(q,1)
        if volume>0 then
         insert_note(false,false,ppq(a[1]),ppq(math.min(len,math.max(t,a[1]+0.00001))),out,pitch,math.max(1,math.floor(a[2]*volume/100)),true)
        end
       end
      elseif kind>=160 and kind<=224 and volume>0 then
       if not r.MIDI_InsertCC(take,false,false,ppq(t),kind,out,pitch,value) then failed[track]=true end
      end
     end
     for pitch,q in pairs(held) do for _,a in ipairs(q) do if volume>0 and a[1]<len then insert_note(false,false,ppq(a[1]),ppq(len),out,pitch,math.max(1,math.floor(a[2]*volume/100)),true) end end end
     if replacing and note_count==0 then failed[track]=true end
     r.MIDI_Sort(take); r.GetSetMediaItemTakeInfo_String(take,"P_NAME","Mappa loop",true)
    else
     failed[track]=true
    end
   end
  end
  for track,items in pairs(originals) do
   if not failed[track] then
    local muted={}
    for _,item in ipairs(items) do
     if not r.SetMediaItemInfo_Value(item,"B_MUTE",1) then
      failed[track]=true
      for _,old in ipairs(muted) do r.SetMediaItemInfo_Value(old,"B_MUTE",0) end
      break
     end
     muted[#muted+1]=item
    end
   end
  end
  for track in pairs(failed) do
   for _,item in ipairs(created[track] or {}) do r.DeleteTrackMediaItem(track,item) end
  end
  r.Undo_EndBlock(replacing and "Mappa: replace with Looper MIDI" or "Mappa: export loop MIDI",-1)
  r.UpdateArrange()
  guard.report(failed)
  return
 end
 if request==4 or request==5 or request==7 then
  if r.GetPlayState()~=0 then r.ShowMessageBox("Stop transport before changing automation mode.","Mappa",0); return end
  finish_auto()
  if request==4 then
   r.ShowMessageBox("Normal REAPER Record captures performance automatically when all destinations are armed.","Mappa",0)
  else
   r.SetTrackAutomationMode(tr,request==7 and 0 or 1)
  end
  r.TrackList_AdjustWindows(false); r.UpdateArrange()
  return
 end
 if request==3 then
  if not r.EnumInstalledFX then r.ShowMessageBox("This REAPER version cannot enumerate installed FX.","Mappa",0); return end
  local vendor,choice=math.floor(r.gmem_read(5)),math.floor(r.gmem_read(6))
  local pool,skipped_poly_swam=inventory579(vendor)
  local skipped_notice="PolySWAM VST3 is excluded from Mappa instrument loading after a native crash."
  if #pool==0 and skipped_poly_swam then r.ShowMessageBox(skipped_notice,"Mappa",0); return end
  local preferred, unique={},{}
  for _,v in ipairs(pool) do if not unique[v.key] then preferred[#preferred+1]=v; unique[v.key]=true end end
  local plan={}
  local occupied,free,existing_mask={},{},0
  local last_instrument
  for i=0,r.GetTrackNumSends(tr,0)-1 do
   local flags=math.floor(r.GetTrackSendInfo_Value(tr,0,i,"I_MIDIFLAGS")); local ch=flags&31
   if not samples.routing.is_sampler_send(tr,i) then
    if ch<1 or ch>16 or (flags&1023)~=(ch|32) or r.GetTrackSendInfo_Value(tr,0,i,"I_SRCCHAN")~=-1 or occupied[ch] then r.ShowMessageBox("Existing nonstandard MIDI send; no changes made.","Mappa",0); return end
    occupied[ch]=true; existing_mask=existing_mask|(1<<(ch-1))
    local target=r.GetTrackSendInfo_Value(tr,0,i,"P_DESTTRACK")
    if target and (not last_instrument or r.GetMediaTrackInfo_Value(target,"IP_TRACKNUMBER")>r.GetMediaTrackInfo_Value(last_instrument,"IP_TRACKNUMBER")) then
     last_instrument=target
    end
   end
  end
  for ch=1,16 do if not occupied[ch] then free[#free+1]=ch end end
  local auto_record=r.gmem_read(7)==1
  local function find(term)
   for _,v in ipairs(preferred) do if v.maker=="SWAM" and v.low:find(term,1,true) then return v end end
  end
  local presets={{"violin","violin","viola","cello"},{"trumpet","french horn","trombone","tuba"},{"flute","oboe","clarinet","bassoon","french horn"},{"soprano sax","alto sax","tenor sax","baritone sax"}}
  local function swam_preset(index)
   local entries={}
   for _,term in ipairs(presets[index]) do
    local v=find(term)
    if not v then
     r.ShowMessageBox("Missing installed SWAM instrument: "..term..". No changes made.","Mappa",0)
     return
    end
    entries[#entries+1]=v
   end
   return entries
  end
  if choice==98 then
   local batch=panel579.loading
   if not batch or batch.owner~=tr or batch.fx~=fx or batch.project~=r.EnumProjects(-1,"") or #batch<1 or #batch>16 or r.GetPlayState()~=0 then return end
   local installed={}
   for _,v in ipairs(pool) do installed[v.name]=v end
   free={}
   for i,entry in ipairs(batch) do
    local ch=entry.channel
    if ch<1 or ch>16 or occupied[ch] or not installed[entry.name] then
     r.ShowMessageBox("Slot "..ch.." is occupied or its instrument is unavailable. No tracks created.","Frank Mappa",0);return
    end
    occupied[ch]=true;free[i]=ch
    local v={};for k,val in pairs(installed[entry.name])do v[k]=val end
    v.sound=entry.sound;v.title=entry.title;plan[i]=v
   end
   panel579.loading=nil
  elseif choice==99 then
   local n=0; local special
   table.sort(pool,function(a,b) if a.label:lower()~=b.label:lower() then return a.label:lower()<b.label:lower() end; if a.priority~=b.priority then return a.priority>b.priority end; return a.name<b.name end)
   local px,py=r.GetExtState(browser_section,"InstrumentBrowserPosition"):match("^(-?%d+),(-?%d+)$")
   px,py=tonumber(px),tonumber(py)
   if px and py and r.my_getViewport then
    local l,t,rr,b=r.my_getViewport(px,py,px+900,py+680,px,py,px+900,py+680,true)
    if l and rr and (px+100<l or px>rr-100 or py<t or py>b-50) then px,py=l+30,t+30 end
   end
   if px and py then gfx.init("Mappa 5.9.0 - Load Instruments",900,680,0,px,py) else gfx.init("Mappa 5.9.0 - Load Instruments",900,680,0) end
   browser_open=true
   local function clean(v) return v:gsub("[|<>#!]"," ") end
   local browser_format=r.GetExtState(browser_section,"BrowserFormat")
   if browser_format~="AU" and browser_format~="VST2" and browser_format~="VST3" and browser_format~="Auto" then browser_format="Auto" end
   local favorites_only=false
   local function is_favorite(action)
    return action.favorite_key and r.GetExtState(browser_section,action.favorite_key)=="1"
   end
   local function menu(items,format_controls,actions,primary_index)
    local previous=gfx.mouse_cap & 1
    local rows,leaf={},0
    for _,raw in ipairs(items) do
     local heading=raw:sub(1,1)==">"
     if not heading then leaf=leaf+1 end
     rows[#rows+1]={label=raw:gsub("^[<>#!]+", ""), heading=heading, disabled=raw:sub(1,1)=="#", index=leaf}
    end
    local offset,focus=0,0
    local function move_focus(direction)
     if focus==0 and direction<0 then focus=1 end
     for _=1,#rows do
      focus=(focus-1+direction)%#rows+1
      if not rows[focus].heading and not rows[focus].disabled then return end
     end
     focus=0
    end
    gfx.mouse_wheel=0
    while true do
     local key=gfx.getchar()
     if key<0 or key==27 then return 0 end
     save_browser_position()
     local top=format_controls and 106 or 70
     local visible=math.max(1,math.floor((gfx.h-top-22)/32))
     local limit=math.max(0,#rows-visible)
     if key==30064 or key==1685026670 then
      move_focus(key==30064 and -1 or 1)
      if focus>0 and focus<=offset then offset=focus-1
      elseif focus>offset+visible then offset=focus-visible end
     elseif key==13 and focus>0 then
      return rows[focus].index
     end
     if gfx.mouse_wheel~=0 then offset=offset-math.floor(gfx.mouse_wheel/120)*3; gfx.mouse_wheel=0 end
     offset=math.max(0,math.min(limit,offset))
     gfx.set(0.08,0.11,0.15,1); gfx.rect(0,0,gfx.w,gfx.h,1)
     gfx.setfont(1,"Arial",26); gfx.set(0.94,0.77,0.39,1); gfx.x=16; gfx.y=10; gfx.drawstr("LOAD INSTRUMENTS")
     gfx.setfont(1,"Arial",18); gfx.x=16; gfx.y=43; gfx.drawstr("Selected: "..#plan.." / "..#free.." available channels")
     local down=gfx.mouse_cap & 1
     local click=down==1 and previous==0
     if format_controls then
      local tab_x=458
      gfx.set(0.18,0.24,0.31,1); gfx.rect(tab_x,70,172,29,1)
      gfx.set(1,0.95,0.8,1); gfx.x=tab_x+12; gfx.y=75
      gfx.drawstr(favorites_only and "All instruments" or "Favorites")
      if click and gfx.mouse_x>=tab_x and gfx.mouse_x<tab_x+172 and gfx.mouse_y>=70 and gfx.mouse_y<99 then
       favorites_only=not favorites_only
       return -1
      end
      for k,f in ipairs({"AU","VST2","VST3","Auto"}) do
       local x=12+(k-1)*110
       if f==browser_format then gfx.set(0.45,0.34,0.15,1) else gfx.set(0.18,0.24,0.31,1) end
       gfx.rect(x,70,104,29,1); gfx.set(1,0.95,0.8,1); gfx.x=x+12; gfx.y=75; gfx.drawstr(f)
       if click and gfx.mouse_x>=x and gfx.mouse_x<x+104 and gfx.mouse_y>=70 and gfx.mouse_y<99 then browser_format=f; r.SetExtState(browser_section,"BrowserFormat",f,true); return -1 end
      end
     end
     for j=1,visible do
      local row=rows[offset+j]
      if row then
       local y=top+(j-1)*32
       local action=not row.heading and actions and actions[row.index]
       local star=type(action)=="table" and action.favorite_key
       local star_x=gfx.w-74
       local focused=offset+j==focus
       local primary=not row.heading and not row.disabled and row.index==primary_index
       local width=gfx.w-52
       if primary then
        gfx.setfont(1,"Arial",18,string.byte("b"))
        width=math.min(width,gfx.measurestr(row.label)+24)
       end
       local hover=gfx.mouse_x>=12 and gfx.mouse_x<12+width and gfx.mouse_y>=y and gfx.mouse_y<y+31
       if primary then
        if hover or focused then gfx.set(0.49,1,0.63,1) else gfx.set(0.25,0.92,0.44,1) end
       elseif row.heading then gfx.set(0.25,0.22,0.15,1)
       elseif hover or focused then gfx.set(0.22,0.32,0.42,1)
       else gfx.set(0.14,0.19,0.25,1) end
       gfx.rect(12,y,width,31,1)
       if primary then
        if focused then gfx.set(0.04,0.22,0.10,1); gfx.rect(12,y,width,31,0) end
        gfx.set(0.03,0.14,0.07,1)
       elseif row.heading then gfx.set(0.94,0.77,0.39,1)
       elseif row.disabled then gfx.set(0.5,0.5,0.5,1)
       else gfx.set(0.9,0.92,0.95,1) end
       gfx.x=primary and 24 or 20; gfx.y=y+6; gfx.drawstr(row.label,0,star and star_x-4 or gfx.w-44,y+31)
       if primary then gfx.setfont(1,"Arial",18) end
       if star then
        local saved=is_favorite(action)
        gfx.set(0.94,0.77,0.39,1); gfx.x=star_x; gfx.y=y+5; gfx.drawstr(saved and "★" or "☆")
        if click and hover and gfx.mouse_x>=star_x-6 then
         if saved then r.DeleteExtState(browser_section,star,true)
         else r.SetExtState(browser_section,star,"1",true) end
         if favorites_only then return -1 end
         click=false
        end
       end
       if click and hover and not row.heading and not row.disabled then return row.index end
      end
     end
     gfx.set(0.3,0.4,0.5,1); gfx.rect(gfx.w-34,top,24,24,1); gfx.rect(gfx.w-34,gfx.h-30,24,24,1)
     gfx.set(1,1,1,1); gfx.x=gfx.w-29; gfx.y=top+2; gfx.drawstr("+"); gfx.x=gfx.w-29; gfx.y=gfx.h-26; gfx.drawstr("-")
     if click and gfx.mouse_x>=gfx.w-34 then
      if gfx.mouse_y>=top and gfx.mouse_y<top+24 then offset=math.max(0,offset-visible)
      elseif gfx.mouse_y>=gfx.h-30 then offset=math.min(limit,offset+visible) end
     end
     gfx.update(); previous=down; coroutine.yield()
    end
   end
   local ok,err=pcall(function()
    local groups, vendors={},{}
    for _,v in ipairs(pool) do
     local maker=v.maker
     if not groups[maker] then groups[maker]={}; vendors[#vendors+1]=maker end
     groups[maker][#groups[maker]+1]=v
    end
    table.sort(vendors)
    local function quantity(title, maximum, default)
     if maximum<1 then return end
     while true do
      local accepted,value=r.GetUserInputs(title,1,"Quantity (1-"..maximum..")",tostring(default))
      if not accepted then return end
      local count=tonumber(value)
      if count and count%1==0 and count>=1 and count<=maximum then return count end
      r.ShowMessageBox("Enter a whole number from 1 to "..maximum..".","Mappa",0)
     end
    end
    local function add_entries(entries)
     if #plan+#entries>#free then
      r.ShowMessageBox("This selection exceeds the remaining MIDI channels.","Mappa",0)
      return
     end
     for _,entry in ipairs(entries) do plan[#plan+1]=entry end
    end
    local function browse()
     while true do
      local items,actions={"Back"},{false}
      if skipped_poly_swam then items[#items+1]="#"..skipped_notice; actions[#actions+1]=false end
      local function leaf(label,action)
       items[#items+1]=label
       actions[#actions+1]=action
      end
      for _,maker in ipairs(vendors) do
       if not favorites_only then items[#items+1]=">"..clean(maker) end
       local entries={}
       for _,entry in ipairs(browser_format=="Auto" and preferred or groups[maker]) do
        if entry.maker==maker and (browser_format=="Auto" or entry.format==browser_format) then
         entries[#entries+1]=entry
        end
       end
       if maker=="SWAM" then
        for index,label in ipairs({"String quartet","Brass quartet","Woodwind quintet","Saxophone quartet"}) do
         local action={swam_preset=index,favorite_key="LoaderFavorite:SWAM:"..index}
         if not favorites_only or is_favorite(action) then leaf("SWAM · "..label,action) end
        end
        local function random_option(label, key, candidates, default_count)
         if #candidates==0 then return end
         local action={random_entries=candidates,random_default=default_count,
          favorite_key="LoaderFavorite:Random:SWAM:"..browser_format..":"..key}
         if not favorites_only or is_favorite(action) then leaf(label,action) end
        end
        local strings,woodwinds={},{}
        for _,entry in ipairs(entries) do
         local name=entry.label:lower()
         if name:find("violin",1,true) or name:find("viola",1,true)
           or name:find("cello",1,true) or name:find("double bass",1,true) then
          strings[#strings+1]=entry
         end
         if name:find("flute",1,true) or name:find("piccolo",1,true)
           or name:find("clarinet",1,true) or name:find("oboe",1,true)
           or name:find("bassoon",1,true) or name:find("sax",1,true)
           or name:find("english horn",1,true) then woodwinds[#woodwinds+1]=entry end
        end
        random_option("SWAM · Random strings","strings",strings,4)
        random_option("SWAM · Random woodwinds","woodwinds",woodwinds,5)
        random_option("SWAM · Random 16 / choose count","16",entries,16)
       end
       for _,entry in ipairs(favorites_only and groups[maker] or entries) do
        entry.favorite_key="LoaderFavorite:FX:"..entry.name
        if not favorites_only or is_favorite(entry) then
         leaf(clean(entry.label)..(favorites_only and " ("..entry.format..")" or ""),entry)
        end
       end
      end
      if #actions==(skipped_poly_swam and 2 or 1) then leaf("#No instruments in this view",false) end
      local pick=menu(items,true,actions)
      if pick~=-1 then return actions[pick] end
     end
    end
    while true do
     local remaining=#free-#plan
     local items={
      #plan>0 and "Finished" or "#Finished",
      remaining>0 and "Add Instrument" or "#All available channels are assigned",
      #plan>0 and "Remove last instrument" or "#Remove last instrument",
      "Setup options",
      "Cancel",
     }
     for i,entry in ipairs(plan) do
      items[#items+1]="#Channel "..free[i].."  ·  "..clean(entry.label or entry.name)
     end
     local pick=menu(items,false,nil,1)
     if pick==0 or pick==5 then return end
     if pick==1 then n=#plan; return end
     if pick==3 then table.remove(plan) end
     if pick==4 then
      local option=menu({
       "Back",
       "Prepare for recording: "..(auto_record and "ON" or "OFF"),
       "Build empty instrument tracks",
       "Set instruments for recording",
       "Create sample decks only",
       "Preset Library: Export / Import / Verify",
       "Preset Library: Backup Now",
      })
      if option==2 then
       auto_record=not auto_record
       r.TrackFX_SetParam(tr,fx,18,auto_record and 1 or 0)
      elseif option==3 then
       local count=quantity("Build empty instrument tracks",16,math.max(1,math.min(16,math.floor(r.gmem_read(4)))))
       if count then r.gmem_write(4,count); special="build"; return end
      elseif option>=4 and option<=7 then
       special=({"record","samples","library","backup"})[option-3]
       return
      end
     end
     if pick==2 then
      local entry=browse()
      if entry and entry.swam_preset then
       local entries=swam_preset(entry.swam_preset)
       if entries then add_entries(entries) end
      elseif entry and entry.random_entries then
       local count=quantity("Random SWAM instruments",remaining,math.min(entry.random_default,remaining))
       if count then
        local shuffled={table.unpack(entry.random_entries)}
        for k=#shuffled,2,-1 do
         local j=math.random(k); shuffled[k],shuffled[j]=shuffled[j],shuffled[k]
        end
        for k=1,count do plan[#plan+1]=shuffled[(k-1)%#shuffled+1] end
       end
      elseif entry then
       local count=remaining==1 and 1 or quantity("Add "..entry.label,remaining,1)
       if count then for _=1,count do plan[#plan+1]=entry end end
      end
     end
    end
   end)
   close_browser()
   if not ok then error(err) end
   if special then
    if special=="samples" then
     if choice~=98 then r.Undo_BeginBlock(); build_samples(); r.Undo_EndBlock("Mappa: create sample decks",-1) end; return
    end
    if special=="library" then library_manager(); return end
    if special=="backup" then local ok,msg=backup_library(); r.ShowMessageBox(msg,"Mappa backup",0); return end
     r.gmem_write(3,special=="build" and 1 or 2); prepare()
    return
   end
   if #plan==0 or #plan~=n then return end
  elseif vendor==1 and choice>=1 and choice<=4 then
   plan=swam_preset(choice)
   if not plan then return end
  elseif vendor==1 and choice<=4 then
   for _,term in ipairs(presets[choice]) do local v=find(term); if not v then r.ShowMessageBox("Missing installed SWAM instrument: "..term..". No changes made.","Mappa",0); return end; plan[#plan+1]=v end
  else
   if #pool==0 then r.ShowMessageBox("No matching installed instrument FX found. Check REAPER's FX browser and rescan if needed.","Mappa",0); return end
   local n=vendor==1 and (choice==5 and 16 or math.floor(r.gmem_read(4))) or (choice==1 and 4 or choice==2 and 5 or choice==3 and 16 or math.floor(r.gmem_read(4)))
   if n<1 or n>16 then return end
   local shuffled={table.unpack(preferred)}
   for k=#shuffled,2,-1 do local j=math.random(k); shuffled[k],shuffled[j]=shuffled[j],shuffled[k] end
   for ch=1,n do plan[ch]=shuffled[(ch-1)%#shuffled+1] end
  end
  if #plan>#free then r.ShowMessageBox("Not enough free MIDI channels.","Mappa",0); return end
  local names={}; for ch,v in ipairs(plan) do names[ch]=free[ch]..": "..v.name..(v.patch and " / "..v.patch or "") end
  if choice~=98 and choice~=99 and r.ShowMessageBox((auto_record and "Create and arm this ensemble for MIDI output recording? " or "Create this ensemble for live use? ").."Host presets are applied where available. Unverified catalog presets open the instrument for manual selection.\n"..table.concat(names,"\n"),"Mappa 5.9.0",1)~=1 then return end
  r.Undo_BeginBlock(); local mask=existing_mask; local failures={}; local record_failures={}; local armed=0; local pending_sounds={}
  for slot,v in ipairs(plan) do
   local ch=free[slot]
   local count=r.CountTracks(0)
   local idx=last_instrument and math.floor(r.GetMediaTrackInfo_Value(last_instrument,"IP_TRACKNUMBER")) or count
   r.InsertTrackAtIndex(idx,true)
   local t=r.CountTracks(0)>count and r.GetTrack(0,idx)
   if t then
    local swam=swam_name(v.name)
    r.GetSetMediaTrackInfo_String(t,"P_NAME",swam or v.label or v.name,true)
    r.SetMediaTrackInfo_Value(t,"I_RECINPUT",-1); r.SetMediaTrackInfo_Value(t,"I_RECARM",0); r.SetMediaTrackInfo_Value(t,"I_RECMON",1)
    local f=-1
    if v.sound then
     local ok,c=r.GetTrackStateChunk(t,"",false)
     if ok then
      local id=r.genGuid()
      local piece=v.sound:gsub("FXID %b{}","FXID "..id,1)
      if c:find("\n<FXCHAIN\n",1,true) then
       c=c:gsub("(\n<FXCHAIN\n.-\n)(BYPASS )",function(prefix,b)return prefix..piece..b end,1)
      else
       c=c:gsub(">%s*$",function()return "<FXCHAIN\nSHOW 0\nLASTSEL 0\nDOCKED 0\n"..piece..">\n>\n" end)
      end
      if r.SetTrackStateChunk(t,c,false) and r.TrackFX_GetInstrument(t)==0 then
       local _,actual=r.TrackFX_GetNamedConfigParm(t,0,"original_name")
       if actual==v.name or select(2,r.TrackFX_GetFXName(t,0,""))==v.name then f=0 end
      end
     end
    else f=r.TrackFX_AddByName(t,v.name,false,-1) end
    local send=-1; if f>=0 then
     if swam or v.maker=="SWAM" then set_swam_track_appearance(t,swam or v.label or v.name) end
     if swam and not v.preset and not v.preset_file and not v.catalog then track_string(t,"P_EXT:MAPPA_SWAM_ENSEMBLE","1") end
     if v.preset or v.preset_file then
      if (v.preset_file and r.TrackFX_SetPreset(t,f,v.preset_file)) or (v.preset and r.TrackFX_SetPresetByIndex(t,f,v.preset)) then
       local got,label=r.TrackFX_GetPreset(t,f,"")
       local patch=got and type(label)=="string" and label~="" and not generic_patch(label) and label or nil
       if patch and patch~="" and (not v.patch or compact_patch(patch,v.label):lower()==compact_patch(v.patch,v.label):lower()) then track_string(t,"P_NAME",compact_patch(patch,v.label)); track_string(t,"P_EXT:MAPPA_PATCH_LAST",patch)
       else failures[#failures+1]=v.name.." (preset name mismatch; check instrument)" end
      else failures[#failures+1]=v.name.." (preset not applied)" end
     end
     if v.catalog then
      local wanted=compact_patch(v.catalog,v.label)
      -- Capture actual host state, never infer a factory program address.
      local key=v.name.."|"..v.catalog
      local root=r.GetResourcePath().."/MappaPresetStates"
      r.RecursiveCreateDirectory(root,0)
      local hash=2166136261
      for i=1,#key do hash=((hash ~ key:byte(i))*16777619)&0xffffffff end
      local path=root.."/"..string.format("%08x",hash)..".state"
      local confirmed=false
      local file=not v.reverify and io.open(path,"rb")
      if file then
       local stored=file:read("*l"); local kind=file:read("*l"); local data=file:read("*a"); file:close()
       if stored==key and (kind=="vst_chunk" or kind=="vst_chunk_program") and data~="" then
        confirmed=r.TrackFX_SetNamedConfigParm(t,f,kind,data)
        if confirmed then
         local deadline=r.time_precise()+0.5
         while r.time_precise()<deadline do coroutine.yield() end
         -- Plugins may reserialize a successfully restored state with different bytes.
         -- The host setter is the acceptance signal; exact byte equality is not required.
         confirmed=confirmed and true
        end
       end
      end
      if not confirmed then
       r.TrackFX_Show(t,f,3)
       local status="Bridge unavailable"
       if (r.GetOS():match("OSX") or r.GetOS():match("macOS")) and r.ExecProcess and v.name:lower():find("arturia",1,true) then
        if r.ShowMessageBox("Try the experimental macOS browser bridge for "..wanted.."? macOS may request Accessibility permission. The bridge only presses an exact matching accessible patch control in a unique instrument window.","Arturia Browser Bridge",4)==6 then
         local deadline=r.time_precise()+1.5
         while r.time_precise()<deadline do coroutine.yield() end
         local function quote(x) return "'"..x:gsub("'", "'\\''").."'" end
         local script=script_dir.."Frank_Mappa_5.6.1_Arturia_Browser_Bridge.applescript"
         local instrument=v.name:match(":%s*(.-)%s*%(") or v.label or v.name
         status=r.ExecProcess("/usr/bin/osascript "..quote(script).." "..quote(wanted).." "..quote(instrument),8000) or "Bridge timed out"
        end
       end
       pending_sounds[#pending_sounds+1]={track=t,guid=r.TrackFX_GetFXGUID(t,f),wanted=wanted,key=key,path=path,status=status}

      end
      if confirmed then
       track_string(t,"P_NAME",wanted); track_string(t,"P_EXT:MAPPA_MANUAL_VERIFIED",wanted)
      else
       track_string(t,"P_NAME","Select: "..wanted); track_string(t,"P_EXT:MAPPA_PENDING_PATCH",v.catalog)
       -- Pending sound will be handled after routing is complete.
      end
     end
     if v.sound and v.title then
      track_string(t,"P_NAME",v.title)
      track_string(t,"P_EXT:MAPPA_MANUAL_VERIFIED",v.title)
      track_string(t,"P_EXT:MAPPA_HOST_AT_CAPTURE",select(2,instrument_info(t)) or "")
     end
     track_string(t,"P_EXT:MAPPA_PATCH_AUTO_NAME",track_string(t,"P_NAME"))
     track_string(t,"P_EXT:MAPPA_PATCH_FX_GUID",r.TrackFX_GetFXGUID(t,f) or "")
     send=r.CreateTrackSend(tr,t)
    end
    if send>=0 and r.SetTrackSendInfo_Value(tr,0,send,"I_SRCCHAN",-1) and r.SetTrackSendInfo_Value(tr,0,send,"I_MIDIFLAGS",ch|32|(samples.routing.installed(tr) and (1<<14) or 0)) then
     mask=mask|(1<<(ch-1))
     last_instrument=t
     if choice==98 then panel579.built(ch) end
     if auto_record then
      r.SetMediaTrackInfo_Value(t,"I_RECMODE",4); r.SetMediaTrackInfo_Value(t,"I_RECMODE_FLAGS",(math.floor(r.GetMediaTrackInfo_Value(t,"I_RECMODE_FLAGS")) & ~3) | 1)
      r.SetMediaTrackInfo_Value(t,"I_RECARM",1)
      if r.GetMediaTrackInfo_Value(t,"I_RECINPUT")==-1 and r.GetMediaTrackInfo_Value(t,"I_RECMODE")==4 and (math.floor(r.GetMediaTrackInfo_Value(t,"I_RECMODE_FLAGS")) & 3)==1 and r.GetMediaTrackInfo_Value(t,"I_RECMON")==1 and r.GetMediaTrackInfo_Value(t,"I_RECARM")==1 then armed=armed+1 else record_failures[#record_failures+1]=v.name end
     end
    else if send>=0 then r.RemoveTrackSend(tr,0,send) end; r.DeleteTrack(t); failures[#failures+1]=v.name end
   else failures[#failures+1]=v.name end
  end
  if mask>0 then
   r.TrackFX_SetParam(tr,fx,3,mask)
   -- A newly created ensemble starts in normal note-by-note mapping, not a stale solo/lock.
   if existing_mask==0 then
    for _,p in ipairs({{23,0},{6,0},{5,0},{12,0},{1,0},{0,1},{26,0},{38,0},{4,1}}) do r.TrackFX_SetParam(tr,fx,p[1],p[2]) end
   end
   local actual=math.floor(r.TrackFX_GetParam(tr,fx,3)+0.5)
   if actual~=mask then failures[#failures+1]="Channel mask did not match the created sends" end
  end
  r.SetOnlyTrackSelected(tr); r.Undo_EndBlock("Mappa: build ensemble",-1); r.TrackList_AdjustWindows(false); r.UpdateArrange()
  -- Finish the undo block and routing before asking for any manual sound selection.
  for _,job in ipairs(pending_sounds) do
   if r.ValidatePtr2(0,job.track,"MediaTrack*") then
    local f=-1
    for i=0,r.TrackFX_GetCount(job.track)-1 do if r.TrackFX_GetFXGUID(job.track,i)==job.guid then f=i; break end end
    if f>=0 then
     r.TrackFX_Show(job.track,f,3)
     gfx.init("Mappa - Confirm sound",540,220,0)
     browser_open=true
     local previous=gfx.mouse_cap&1
     local capture=false
     while true do
      local k=gfx.getchar(); if k<0 or k==27 then break end
      gfx.set(0.08,0.11,0.15,1); gfx.rect(0,0,gfx.w,gfx.h,1)
      gfx.setfont(1,"Arial",20); gfx.set(0.95,0.8,0.4,1); gfx.x=14; gfx.y=12; gfx.drawstr(job.wanted,0,gfx.w-12,42)
      gfx.setfont(1,"Arial",15); gfx.set(0.9,0.92,0.95,1); gfx.x=14; gfx.y=50; gfx.drawstr("Use the instrument window to select the actual sound.")
      gfx.x=14; gfx.y=74; gfx.drawstr("This window does not block the instrument.")
      gfx.x=14; gfx.y=98; gfx.drawstr("Capture only after the instrument shows the correct patch.")
      gfx.set(0.2,0.45,0.32,1); gfx.rect(14,145,275,54,1); gfx.set(0.25,0.29,0.35,1); gfx.rect(305,145,200,54,1)
      gfx.set(1,1,1,1); gfx.x=25; gfx.y=162; gfx.drawstr("Capture verified sound"); gfx.x=320; gfx.y=162; gfx.drawstr("Skip / leave pending")
      local down=gfx.mouse_cap&1
      if down==1 and previous==0 and gfx.mouse_y>=145 and gfx.mouse_y<199 then
       if gfx.mouse_x>=14 and gfx.mouse_x<289 then capture=true; break end
       if gfx.mouse_x>=305 and gfx.mouse_x<505 then break end
      end
      previous=down; gfx.update(); coroutine.yield()
     end
     close_browser()
     if capture and r.ValidatePtr2(0,job.track,"MediaTrack*") and r.TrackFX_GetFXGUID(job.track,f)==job.guid then
      local kind="vst_chunk"; local ok,data=r.TrackFX_GetNamedConfigParm(job.track,f,kind)
      if not ok or not data or data=="" then kind="vst_chunk_program"; ok,data=r.TrackFX_GetNamedConfigParm(job.track,f,kind) end
      local payload=ok and data and data~="" and (job.key.."\n"..kind.."\n"..data)
      local out=payload and valid_state(state_hash(job.key),payload) and atomic_write(job.path,payload)
      if out then local backed,msg=backup_library(); if not backed then failures[#failures+1]=msg end
       track_string(job.track,"P_NAME",job.wanted); track_string(job.track,"P_EXT:MAPPA_MANUAL_VERIFIED",job.wanted); track_string(job.track,"P_EXT:MAPPA_PENDING_PATCH", "")
      else failures[#failures+1]=job.wanted.." (state capture unavailable for this plugin format; save a REAPER preset instead)" end
     else failures[#failures+1]=job.wanted.." (unverified; track retained)" end
    end
   end
  end
  if choice~=98 then r.Undo_BeginBlock(); build_samples(); r.Undo_EndBlock("Mappa: create sample decks",-1) end
  r.TrackList_AdjustWindows(false); r.UpdateArrange()
  if choice==98 and not panel579.after then panel579.after=free[1] end
  r.ShowMessageBox("Ensemble build finished. Failed: "..#failures.."\n"..table.concat(failures,"\n")..(auto_record and "\nVerified recording-ready tracks: "..armed.."\nRecording setup failures: "..#record_failures.." "..table.concat(record_failures,", ").."\nManually check MIDI out > Merge with MIDI buses before recording." or "\nLive mode: tracks not armed. Use Load Instruments > Set Instruments for Recording later."),"Mappa",0); return
 end
 if r.gmem_read(3)==1 then
  local n=math.floor(r.gmem_read(4)); if n<1 or n>16 then return end
  local occupied={}
  for i=0,r.GetTrackNumSends(tr,0)-1 do
   local flags=math.floor(r.GetTrackSendInfo_Value(tr,0,i,"I_MIDIFLAGS")); local ch=flags&31
   if ch==0 or ch>16 then r.ShowMessageBox("Existing all-channel or unusual send: build in a fresh Mappa track.","Mappa",0); return end
   if (flags&1023)~=(ch|32) or r.GetTrackSendInfo_Value(tr,0,i,"I_SRCCHAN")~=-1 or occupied[ch] then r.ShowMessageBox("Existing nonstandard or duplicate send: no changes made.","Mappa",0); return end
   occupied[ch]=true
  end
  local missing=0; for ch=1,n do if not occupied[ch] then missing=missing+1 end end
  if r.ShowMessageBox("Create "..missing.." missing MIDI-only instrument tracks and enable channels 1–"..n.."? Existing tracks remain untouched.","Mappa 5.9.0",1)~=1 then return end
  r.Undo_BeginBlock(); local mask=0; local failed=0
  for ch=1,n do
   if not occupied[ch] then
    local idx=r.CountTracks(0); r.InsertTrackAtIndex(idx,true); local t=r.GetTrack(0,idx)
    if t then
     r.GetSetMediaTrackInfo_String(t,"P_NAME",string.format("Mappa Instrument %02d",ch),true)
     r.SetMediaTrackInfo_Value(t,"I_RECINPUT",-1); r.SetMediaTrackInfo_Value(t,"I_RECARM",0); r.SetMediaTrackInfo_Value(t,"I_RECMON",1)
     local send=r.CreateTrackSend(tr,t)
     if send>=0 then
      local a=r.SetTrackSendInfo_Value(tr,0,send,"I_SRCCHAN",-1); local b=r.SetTrackSendInfo_Value(tr,0,send,"I_MIDIFLAGS",ch|32)
      if a and b then occupied[ch]=true else r.RemoveTrackSend(tr,0,send); failed=failed+1 end
     else failed=failed+1 end
    else failed=failed+1 end
   end
   if occupied[ch] then mask=mask|(1<<(ch-1)) end
  end
  if mask>0 then r.TrackFX_SetParam(tr,fx,3,mask) end
  build_samples()
  r.SetOnlyTrackSelected(tr); r.Undo_EndBlock("Mappa: build instrument tracks",-1); r.TrackList_AdjustWindows(false); r.UpdateArrange()
  r.ShowMessageBox("Build finished. Failures: "..failed..". Load instruments, then choose Load Instruments > Set Instruments for Recording. Existing extra sends are retained.","Mappa",0); return
 end
 local targets,seen={},{}
 for i=0,r.GetTrackNumSends(tr,0)-1 do
  local flags=math.floor(r.GetTrackSendInfo_Value(tr,0,i,"I_MIDIFLAGS")); local ch=flags & 31
  local dest=r.GetTrackSendInfo_Value(tr,0,i,"P_DESTTRACK")
  if ch>=1 and ch<=16 and dest and dest~=tr and not seen[dest] and r.GetTrackSendInfo_Value(tr,0,i,"I_SRCCHAN")==-1 then targets[#targets+1]=dest; seen[dest]=true end
 end
 if #targets==0 then r.ShowMessageBox("No direct MIDI-only, single-source-channel sends found.","Mappa",0); return end
 local names={}; for _,t in ipairs(targets) do local _,n=r.GetTrackName(t, ""); names[#names+1]=n end
 if r.ShowMessageBox("Prepare these tracks for MIDI output recording?\n"..table.concat(names,"\n"),"Mappa 5.9.0",1)~=1 then return end
 r.Undo_BeginBlock()
 for _,t in ipairs(targets) do r.SetMediaTrackInfo_Value(t,"I_RECINPUT",-1); r.SetMediaTrackInfo_Value(t,"I_RECMODE",4); r.SetMediaTrackInfo_Value(t,"I_RECMODE_FLAGS",(math.floor(r.GetMediaTrackInfo_Value(t,"I_RECMODE_FLAGS")) & ~3) | 1); r.SetMediaTrackInfo_Value(t,"I_RECMON",1) end
 local failures={}
 for _,t in ipairs(targets) do if r.GetMediaTrackInfo_Value(t,"I_RECINPUT")~=-1 or r.GetMediaTrackInfo_Value(t,"I_RECMODE")~=4 or (math.floor(r.GetMediaTrackInfo_Value(t,"I_RECMODE_FLAGS")) & 3)~=1 or r.GetMediaTrackInfo_Value(t,"I_RECMON")~=1 then local _,n=r.GetTrackName(t, ""); failures[#failures+1]=n end end
 r.Undo_EndBlock("Mappa: prepare destination recording",-1); r.TrackList_AdjustWindows(false); r.UpdateArrange()
 r.ShowMessageBox("Verified "..(#targets-#failures).." of "..#targets.." tracks. Failures: "..table.concat(failures,", ")..". Manual step still required: for each instrument check MIDI out > Merge with MIDI buses.\n"..table.concat(names,"\n").."","Mappa",0)
end
-- Publish labels only when exactly one enabled Mappa exists in the current project.
local last_scan=-1
local range_routes=dofile(script_dir.."Frank_Mappa_range.lua")(r,dofile(script_dir.."Frank_Mappa_range_catalog.lua"))
local function sync_names()
 local now=r.time_precise(); if now-last_scan<0.25 then return end; last_scan=now
 local tr,count=nil,0
 for i=0,r.CountTracks(0)-1 do
  local t=r.GetTrack(0,i)
  for j=0,r.TrackFX_GetCount(t)-1 do
   local _,n=r.TrackFX_GetFXName(t,j,""); local _,o=r.TrackFX_GetNamedConfigParm(t,j,"original_name"); local _,id=r.TrackFX_GetNamedConfigParm(t,j,"fx_ident")
   local key=((n or "").." "..(o or "").." "..(id or "")):lower():gsub("[^%w]","")
   if is_mappa_fx(key) and r.TrackFX_GetEnabled(t,j) then tr=t; count=count+1 end
  end
 end
 r.gmem_write(9,0)
 if count~=1 then range_routes.disable(); return end
 local empty_destinations=true
 local names,targets,instruments,ambiguous={},{},{},{}
 for i=0,r.GetTrackNumSends(tr,0)-1 do
  local flags=math.floor(r.GetTrackSendInfo_Value(tr,0,i,"I_MIDIFLAGS")); local ch=flags&31
  local dest=r.GetTrackSendInfo_Value(tr,0,i,"P_DESTTRACK")
  if ch>=1 and ch<=16 and dest and dest~=tr then
   if r.CountTrackMediaItems(dest)>0 then empty_destinations=false end
   if targets[ch] and targets[ch]~=dest then names[ch]="Multiple"; instruments[ch]=""; ambiguous[ch]=true else
    instruments[ch]=sync_patch(dest)
    local _,name=r.GetTrackName(dest, ""); names[ch]=name or ""; targets[ch]=dest
   end
  end
 end
 for ch=1,16 do
  local name=(names[ch] or ""):gsub("[^ -~]","?"):sub(1,63)
  for j=0,63 do r.gmem_write(100+(ch-1)*64+j,name:byte(j+1) or 0) end
  local instrument=(instruments[ch] or ""):gsub("[^ -~]","?"):sub(1,47)
  for j=0,47 do r.gmem_write(1124+(ch-1)*48+j,instrument:byte(j+1) or 0) end
 end
 r.gmem_write(1299985,empty_destinations and 1 or 0)
 range_routes.publish(targets,ambiguous)
 r.gmem_write(9,1)
end
-- Open the local owner's manual in the system PDF viewer.
local function open_manual(tab)
 local key="FrankMappa580Help"
 local now=r.time_precise()
 local last=tonumber(r.GetExtState(key,"heartbeat")) or -100
 r.SetExtState(key,"section",tostring(math.floor(tab)),false)
 r.SetExtState(key,"request",tostring(now),false)
 if now-last>1 then
  local action=r.AddRemoveReaScript(true,0,script_dir.."Frank_Mappa_manual.lua",true)
  if action~=0 then r.Main_OnCommand(action,0) else r.ShowMessageBox("Reinstall the Frank Mappa scripts.","Manual unavailable",0) end
 end
end
local looper_pass,looper_clear_project
local function finish_looper_pass()
 if not looper_pass then return end
 local pass=looper_pass
 looper_pass=nil
 if pass.started then
  for track in pairs(pass.tracks) do
   if r.ValidatePtr2(pass.project,track,"MediaTrack*") then
    for i=0,r.CountTrackMediaItems(track)-1 do
     local item=r.GetTrackMediaItem(track,i)
     local take=r.GetActiveTake(item)
     if not pass.before[item] and take and r.TakeIsMIDI(take) then
      r.GetSetMediaItemInfo_String(item,looper_item_tag,"1",true)
     end
    end
   end
  end
 end
 r.UpdateArrange()
end
local function begin_looper_pass(position)
 local project=r.EnumProjects(-1,"")
 local ok,source=pcall(perf_find)
 if not ok then error(source) end
 local tracks={[source]=true}
 for i=0,r.GetTrackNumSends(source,0)-1 do
  local ch=math.floor(r.GetTrackSendInfo_Value(source,0,i,"I_MIDIFLAGS"))&31
  local dest=r.GetTrackSendInfo_Value(source,0,i,"P_DESTTRACK")
  if dest and ch>=1 and ch<=16 and r.GetTrackSendInfo_Value(source,0,i,"I_SRCCHAN")==-1 then
   if r.GetMediaTrackInfo_Value(dest,"I_RECARM")~=0 then tracks[dest]=true end
  end
 end
 tracks=guard.begin(tracks,position)
 if not next(tracks) then return false end
 looper_pass={project=project,tracks=tracks,before={},started=false,deadline=r.time_precise()+2}
 for track in pairs(tracks) do
  for i=0,r.CountTrackMediaItems(track)-1 do
   looper_pass.before[r.GetTrackMediaItem(track,i)]=true
  end
 end
 return true
end
local function clear_looper_items(project)
 local items={}
 for i=0,r.CountMediaItems(project)-1 do
  local item=r.GetMediaItem(project,i)
  local _,tag=r.GetSetMediaItemInfo_String(item,looper_item_tag,"",false)
  if tag=="1" and r.GetMediaTrackInfo_Value(r.GetMediaItemTrack(item),"I_RECARM")~=0 then items[#items+1]=item end
 end
 if #items==0 then return end
 r.Undo_BeginBlock2(project)
 for _,item in ipairs(items) do r.DeleteTrackMediaItem(r.GetMediaItemTrack(item),item) end
 r.Undo_EndBlock2(project,"Clear Frank Mappa Looper recording",4)
 r.UpdateArrange()
end
local old_looper_cleanup=transport_cleanup
transport_cleanup=function() finish_looper_pass(); old_looper_cleanup() end
local last_transport=r.gmem_read(15)
local function transport_command(c)
 if c==4 or c==7 then
  if c==7 then looper_clear_project=r.EnumProjects(-1,"") end
  if looper_pass and r.EnumProjects(-1,"")==looper_pass.project and r.GetPlayState()~=0 then
   r.OnStopButton()
  end
  return
 end
 if c~=1 and c~=2 then return end
 local state=r.GetPlayState()
 local running=(state&1)~=0
 local pos=running and r.GetPlayPosition() or r.GetCursorPosition()
 if not running then
  local _,measure=r.TimeMap2_timeToBeats(0,pos)
  pos=r.TimeMap2_beatsToTime(0,0,measure)
  r.SetEditCurPos(pos,false,false)
 end
 local record=false
 if c==1 and (state&4)==0 then
  finish_looper_pass()
  record=begin_looper_pass(pos)
 end
 local sequence=r.gmem_read(19)+1
 r.gmem_write(24,r.TimeMap2_timeToQN(0,pos))
 r.gmem_write(25,running and -1 or sequence)
 r.gmem_write(20,c)
 r.gmem_write(19,sequence)
 if c==1 and (state&4)==0 then
  if record then r.CSurf_OnRecord() elseif not running then r.OnPlayButton() end
 elseif c==2 and not running then
  r.OnPlayButton()
 end
end
-- Performance capture: export recorded output at original project QN positions.
local perf_last=r.gmem_read(38)
local perf_project,perf_source,perf_fx,perf_items,perf_done,perf_routes
local perf_playback=false
local perf_muted_sends
local old_cleanup=transport_cleanup
transport_cleanup=function()
 if perf_playback and perf_source and r.ValidatePtr2(perf_project,perf_source,"MediaTrack*") then for i,v in pairs(perf_muted_sends or {}) do r.SetTrackSendInfo_Value(perf_source,0,i,"B_MUTE",v) end end
 if perf_playback then for _,item in ipairs(perf_items or {}) do if r.ValidatePtr2(perf_project,item,"MediaItem*") then r.SetMediaItemInfo_Value(item,"B_MUTE",1) end end end
 old_cleanup()
end
perf_find=function()
 local found={}
 for i=0,r.CountTracks(0)-1 do
  local t=r.GetTrack(0,i)
  for j=0,r.TrackFX_GetCount(t)-1 do
   local _,n=r.TrackFX_GetFXName(t,j,""); local _,o=r.TrackFX_GetNamedConfigParm(t,j,"original_name"); local _,id=r.TrackFX_GetNamedConfigParm(t,j,"fx_ident")
   if is_mappa_fx(((n or "")..(o or "")..(id or "")):lower():gsub("[^%w]","")) and r.TrackFX_GetEnabled(t,j) then found[#found+1]={t,j} end
  end
 end
 if #found~=1 then error("Use exactly one enabled Mappa 5.9.0 instance.") end
 return found[1][1],found[1][2]
end
local record_inventory,change_record_arm=dofile(script_dir.."Frank_Mappa_record_targets.lua")(r,samples.decks)
local printed_playback,toggle_playback=dofile(script_dir.."Frank_Mappa_playback_mode.lua")(r,samples.decks)
-- Native recording drafts preserve the exact performance heard during audition.
local replay, replay_request = nil, r.gmem_read(42)
r.gmem_write(43,0)
local function replay_status(source)
 if replay then
  if r.EnumProjects(-1,"")~=replay.project then return 5 end
  if replay.state=="running" then return 1 end
  if r.GetPlayState()~=0 then return 7 end
  for item in pairs(replay.drafts) do
   if r.ValidatePtr2(replay.project,item,"MediaItem*") then
    local take=r.GetActiveTake(item)
    if take and r.TakeIsMIDI(take) then return 2 end
   end
  end
  return 4
 end
 if r.GetPlayState()~=0 or r.gmem_read(31)==1 then return 6 end
 if source and r.CountSelectedMediaItems(0)==1 then
  local item=r.GetSelectedMediaItem(0,0)
  local take=r.GetActiveTake(item)
  if r.GetMediaItemTrack(item)==source and take and r.TakeIsMIDI(take)
   and r.GetMediaItemInfo_Value(item,"D_LENGTH")>0 then return 3 end
 end
 return 0
end
panel579=dofile(script_dir.."Frank_Mappa_panel.lua")(r,gfx,samples,perf_find,inventory579,instrument_info,track_string,dofile(script_dir.."Frank_Mappa_controllers.lua"))
local control_tick=dofile(script_dir.."Frank_Mappa_5.6.1_control.lua")(r,perf_find,samples.command,write_cue,
 record_inventory,change_record_arm,printed_playback,toggle_playback,ghost,guard,touch,replay_status,panel579)
local function collect_replay_items(pass)
 local items={}
 for track in pairs(pass.targets) do
  if r.ValidatePtr2(pass.project,track,"MediaTrack*") then
   for i=0,r.CountTrackMediaItems(track)-1 do
    local item=r.GetTrackMediaItem(track,i)
    if not pass.before[item] then
     local take=r.GetActiveTake(item)
     if take and r.TakeIsMIDI(take) then items[#items+1]=item end
    end
   end
  end
 end
 return items
end
local function set_replay_mutes(pass,items,muted)
 for item,previous in pairs(items) do
  if r.ValidatePtr2(pass.project,item,"MediaItem*") then
   r.SetMediaItemInfo_Value(item,"B_MUTE",muted==nil and previous or muted)
  end
 end
end
local function finish_replay(pass,keep_draft)
 for track,settings in pairs(pass.track_settings) do
  if r.ValidatePtr2(pass.project,track,"MediaTrack*") then
   for key,value in pairs(settings) do r.SetMediaTrackInfo_Value(track,key,value) end
  end
 end
 set_replay_mutes(pass,pass.source_items)
 r.GetSetRepeatEx(pass.project,pass.repeat_setting)
 r.SetEditCurPos2(pass.project,pass.cursor,false,false)
 local drafts={}
 for _,item in ipairs(collect_replay_items(pass)) do
  drafts[item]=1
  local take=r.GetActiveTake(item)
  r.GetSetMediaItemTakeInfo_String(take,"P_NAME","Mappa re-performance draft",true)
 end
 pass.drafts=drafts
 if keep_draft and next(drafts) then
  pass.state="draft"
  r.gmem_write(43,2)
 else
  set_replay_mutes(pass,drafts,1)
  replay=nil
  r.gmem_write(43,0)
 end
 r.UpdateArrange()
end
local function cancel_replay()
 local pass=replay
 if not pass then return end
 if pass.state=="draft" then
  set_replay_mutes(pass,pass.drafts,1)
  replay=nil
  r.gmem_write(43,0)
  r.UpdateArrange()
 else
  if r.GetPlayStateEx(pass.project)~=0 then r.OnStopButtonEx(pass.project) end
  finish_replay(pass,false)
 end
end
local replay_cleanup=transport_cleanup
transport_cleanup=function() cancel_replay(); replay_cleanup() end

local function start_replay()
 if r.GetPlayState()~=0 or r.gmem_read(31)==1 then error("Stop REAPER and Mappa capture first.") end
 if r.GetGlobalAutomationOverride and r.GetGlobalAutomationOverride()~=-1 then
  error("Disable the global automation override so Mappa can read the saved envelopes.")
 end
 if r.CountSelectedMediaItems(0)~=1 then error("Select one source MIDI item on the Mappa track.") end
 local source=perf_find()
 local item=r.GetSelectedMediaItem(0,0)
 local take=r.GetActiveTake(item)
 if r.GetMediaItemTrack(item)~=source or not take or not r.TakeIsMIDI(take) then
  error("Select one source MIDI item on the Mappa track.")
 end
 local start=r.GetMediaItemInfo_Value(item,"D_POSITION")
 local stop=start+r.GetMediaItemInfo_Value(item,"D_LENGTH")
 if stop<=start then error("The source item is empty.") end
 local pass={project=r.EnumProjects(-1,""), source=source, stop=stop,
  cursor=r.GetCursorPosition(), targets={}, before={}, source_items={}, track_settings={}}
 for i=0,r.GetTrackNumSends(source,0)-1 do
  local track=r.GetTrackSendInfo_Value(source,0,i,"P_DESTTRACK")
  local ch=math.floor(r.GetTrackSendInfo_Value(source,0,i,"I_MIDIFLAGS"))&31
  if track and track~=source and ch>=1 and ch<=16
   and r.GetTrackSendInfo_Value(source,0,i,"I_SRCCHAN")==-1
   and r.GetTrackSendInfo_Value(source,0,i,"B_MUTE")==0
   and r.GetMediaTrackInfo_Value(track,"I_RECARM")~=0 then pass.targets[track]=true end
 end
 if not next(pass.targets) then error("Arm at least one instrument destination before re-performing.") end
 local skipped={}
 for track in pairs(pass.targets) do
  if guard.overlaps(track,start,math.huge) then skipped[track]=true end
 end
 for track in pairs(skipped) do pass.targets[track]=nil end
 guard.report(skipped)
 if not next(pass.targets) then return end
 for track in pairs(pass.targets) do
  if r.GetMediaTrackInfo_Value(track,"B_MUTE")~=0
   or r.GetMediaTrackInfo_Value(track,"I_RECINPUT")~=-1
   or r.GetMediaTrackInfo_Value(track,"I_RECMODE")~=4
   or (math.floor(r.GetMediaTrackInfo_Value(track,"I_RECMODE_FLAGS"))&3)~=1
   or r.GetMediaTrackInfo_Value(track,"I_RECMON")~=1 then
   error("Unmute the instrument tracks and run Set Instruments for Recording first.")
  end
  for i=0,r.CountTrackMediaItems(track)-1 do
   local old=r.GetTrackMediaItem(track,i)
   pass.before[old]=true
  end
 end
 for i=0,r.CountTrackMediaItems(source)-1 do
  local source_item=r.GetTrackMediaItem(source,i)
  pass.source_items[source_item]=r.GetMediaItemInfo_Value(source_item,"B_MUTE")
 end
 finish_auto()
 pass.repeat_setting=r.GetSetRepeatEx(pass.project,-1)
 for i=0,r.CountTracks(0)-1 do
  local track=r.GetTrack(0,i)
  local arm=r.GetMediaTrackInfo_Value(track,"I_RECARM")
  if arm~=0 or pass.targets[track] or track==source then
   pass.track_settings[track]={I_RECARM=arm,B_AUTO_RECARM=r.GetMediaTrackInfo_Value(track,"B_AUTO_RECARM")}
  end
 end
 pass.track_settings[source].I_AUTOMODE=r.GetMediaTrackInfo_Value(source,"I_AUTOMODE")
 pass.track_settings[source].I_RECMON=r.GetMediaTrackInfo_Value(source,"I_RECMON")
 replay=pass
 pass.state="running"
 pass.started=r.time_precise()
 for track in pairs(pass.track_settings) do
  r.SetMediaTrackInfo_Value(track,"B_AUTO_RECARM",0)
  r.SetMediaTrackInfo_Value(track,"I_RECARM",pass.targets[track] and 1 or 0)
 end
 r.SetTrackAutomationMode(source,1)
 r.SetMediaTrackInfo_Value(source,"I_RECMON",0)
 set_replay_mutes(pass,pass.source_items,1)
 r.SetMediaItemInfo_Value(item,"B_MUTE",0)
 r.GetSetRepeatEx(pass.project,0)
 r.SetEditCurPos2(pass.project,start,false,false)
 r.gmem_write(43,1)
 r.CSurf_OnRecord()
end

local function replay_tick()
 local cmd=r.gmem_read(42)
 if cmd~=replay_request then
  replay_request=cmd
  local action=r.gmem_read(41)
  if action==1 then
   if replay then cancel_replay() else start_replay() end
  elseif action==2 and replay and replay.state=="draft" then
   if r.EnumProjects(-1,"")~=replay.project or r.GetPlayState()~=0 then
    error("Stop transport in the draft's project before committing.")
   end
   local count=0
   for item in pairs(replay.drafts) do
    if r.ValidatePtr2(replay.project,item,"MediaItem*") then
     local take=r.GetActiveTake(item)
     if take and r.TakeIsMIDI(take) then
      r.GetSetMediaItemTakeInfo_String(take,"P_NAME","Mappa re-performance",true)
      count=count+1
     end
    end
   end
   if count==0 then cancel_replay(); error("No draft MIDI items remain to commit.") end
   replay=nil; r.gmem_write(43,0); r.UpdateArrange()
  end
 end
 local pass=replay
 if not pass or pass.state~="running" then return end
 if r.EnumProjects(-1,"")~=pass.project then cancel_replay(); return end
 local state=r.GetPlayStateEx(pass.project)
 if state&4~=0 then
  pass.recording=true
  if r.GetPlayPositionEx(pass.project)>=pass.stop then
   pass.complete=true
   r.OnStopButtonEx(pass.project)
  end
 elseif state==0 and (pass.recording or r.time_precise()-pass.started>1) then
  finish_replay(pass,pass.complete)
  if not replay then
   r.ShowMessageBox(pass.complete and "REAPER recorded no MIDI draft items." or "Re-performance did not reach the end of the source item. The prior takes have been restored.","Mappa re-performance",0)
  end
 end
end

local last_mappa_window
local arrangement_items={}
local function arrangement(c)
 if guard.mode==3 then error("Replace applies to Looper Export.") end
 if r.GetPlayState()~=0 or r.gmem_read(31)==1 then error("Stop transport and capture first.") end
 local t=perf_find()
 if c==11 then
  for _,a in ipairs(arrangement_items) do if r.ValidatePtr2(0,a,"MediaItem*") and r.GetMediaItemTrack(a)==t then r.DeleteTrackMediaItem(t,a) end end
  arrangement_items={}; r.UpdateArrange(); return
 end
 if c==9 then
  local ok,path=r.GetUserFileNameForRead("","Import MIDI performance","mid")
  if not ok then return end
  if not path:lower():match("%.midi?$") then error("Choose a .mid or .midi file.") end
  if not guard.allowed(t,r.GetCursorPosition(),math.huge) then guard.report({[t]=true}); return end
  local before={}; for i=0,r.CountTrackMediaItems(t)-1 do before[r.GetTrackMediaItem(t,i)]=true end
  r.Undo_BeginBlock(); r.SetOnlyTrackSelected(t); r.InsertMedia(path,0)
  for i=0,r.CountTrackMediaItems(t)-1 do local a=r.GetTrackMediaItem(t,i); if not before[a] then arrangement_items[#arrangement_items+1]=a end end
  r.Undo_EndBlock("Mappa import MIDI",-1); r.UpdateArrange(); return
 end
 if r.CountSelectedMediaItems(0)~=1 then error("Select exactly one MIDI item.") end
 local src=r.GetSelectedMediaItem(0,0); local take=r.GetActiveTake(src)
 if not take or not r.TakeIsMIDI(take) then error("Select a MIDI item.") end
 if r.GetMediaItemTrack(src)==t then error("Item is already on Mappa; use Record All to process it.") end
 local start=r.GetMediaItemInfo_Value(src,"D_POSITION"); local len=r.GetMediaItemInfo_Value(src,"D_LENGTH")
 if r.GetMediaItemInfo_Value(src,"B_LOOPSRC")==1 then error("Glue the selected MIDI item first to flatten loop repetitions.") end
 if not guard.allowed(t,start,start+len) then guard.report({[t]=true}); return end
 local ok,raw=r.MIDI_GetAllEvts(take,""); if not ok then error("Cannot read MIDI events.") end
 r.Undo_BeginBlock(); local item=r.CreateNewMIDIItemInProj(t,start,start+len,false); local dest=r.GetActiveTake(item)
 local pos,ppq=1,0
 while pos<=#raw do
  local delta,flags,msg,nextpos=string.unpack("i4Bs4",raw,pos); pos=nextpos; ppq=ppq+delta
  local tm=r.MIDI_GetProjTimeFromPPQPos(take,ppq)
  if #msg>0 and tm>=start-0.000001 and tm<start+len then r.MIDI_InsertEvt(dest,false,(flags&2)~=0,r.MIDI_GetPPQPosFromProjTime(dest,tm),msg,true) end
 end
 r.MIDI_Sort(dest); r.GetSetMediaItemTakeInfo_String(dest,"P_NAME","Mappa imported performance",true); arrangement_items[#arrangement_items+1]=item
 r.Undo_EndBlock("Mappa copy MIDI source",-1); r.UpdateArrange()
end
local function remember_fx_window()
 if not r.JS_Window_GetRect or not r.JS_Window_SetPosition then return end
 local ok,t,fx=pcall(perf_find); if not ok then return end
 local w=r.TrackFX_GetFloatingWindow(t,fx)
 if w then
  if w~=last_mappa_window then
   local x,y,ww,hh=r.GetExtState("MappaWindowMemory","main"):match("^(-?%d+),(-?%d+),(%d+),(%d+)$")
   if x then r.JS_Window_SetPosition(w,tonumber(x),tonumber(y),tonumber(ww),tonumber(hh)) end
  end
  local rv,l,top,right,bottom=r.JS_Window_GetRect(w)
  if rv then local v=string.format("%d,%d,%d,%d",l,top,right-l,math.abs(bottom-top)); if v~=r.GetExtState("MappaWindowMemory","main") then r.SetExtState("MappaWindowMemory","main",v,true) end end
 end
 last_mappa_window=w
end

local function perf_command(c)
 if c>=9 and c<=11 then return arrangement(c) end
 if c==1 then
  if perf_playback then error("Return to live engines first.") end
  if r.gmem_read(31)==1 then return end
  if r.gmem_read(32)>0 and r.ShowMessageBox("Replace the previous capture buffer? Committed items are retained.","Mappa",1)~=1 then return end
  if r.GetPlayState()&4~=0 then error("Stop native REAPER recording first; performance capture uses its own buffer.") end
  perf_source,perf_fx=perf_find(); perf_project=r.EnumProjects(-1,""); perf_done={}; perf_items=perf_items or {}; perf_routes={}
  for i=0,r.GetTrackNumSends(perf_source,0)-1 do
   local f=math.floor(r.GetTrackSendInfo_Value(perf_source,0,i,"I_MIDIFLAGS")); local ch=f&31; local t=r.GetTrackSendInfo_Value(perf_source,0,i,"P_DESTTRACK")
   if ch>=1 and ch<=16 and t and t~=perf_source and r.GetTrackSendInfo_Value(perf_source,0,i,"I_SRCCHAN")==-1 and r.GetTrackSendInfo_Value(perf_source,0,i,"B_MUTE")==0 then
    perf_routes[ch]=perf_routes[ch] or {}; table.insert(perf_routes[ch],{t,(f>>5)&31})
   end
  end
  if not next(perf_routes) then error("No eligible channel-specific MIDI sends.") end
  r.GetSetRepeat(0); r.gmem_write(36,1); r.gmem_write(30,r.gmem_read(30)+1)
  if r.GetPlayState()&1==0 then r.OnPlayButton() end
  return
 end
 if r.gmem_read(31)==1 then error("Stop Capture first.") end
 if r.GetPlayState()~=0 then error("Stop REAPER transport before committing or switching playback mode.") end
 if not perf_project or perf_project~=r.EnumProjects(-1,"") then error("Capture belongs to another project or helper session.") end
 if c==7 or c==8 then
  if not r.ValidatePtr2(0,perf_source,"MediaTrack*") then error("Mappa source track missing.") end
  -- Keep GUI active: mute source sends rather than bypassing the FX.
  if c==7 and not perf_playback then
   if not perf_items or #perf_items==0 then error("Commit MIDI first.") end
   perf_playback=true; perf_muted_sends={}
   for i=0,r.GetTrackNumSends(perf_source,0)-1 do
    local f=math.floor(r.GetTrackSendInfo_Value(perf_source,0,i,"I_MIDIFLAGS")); local ch=f&31
    if ch>=1 and ch<=16 and r.GetTrackSendInfo_Value(perf_source,0,i,"I_SRCCHAN")==-1 then
     perf_muted_sends[i]=r.GetTrackSendInfo_Value(perf_source,0,i,"B_MUTE"); r.SetTrackSendInfo_Value(perf_source,0,i,"B_MUTE",1)
    end
   end
  elseif c==8 and perf_playback then
   for i,v in pairs(perf_muted_sends) do r.SetTrackSendInfo_Value(perf_source,0,i,"B_MUTE",v) end
   perf_playback=false
  end
  for _,item in ipairs(perf_items or {}) do if r.ValidatePtr2(0,item,"MediaItem*") then r.SetMediaItemInfo_Value(item,"B_MUTE",perf_playback and 0 or 1) end end
  r.UpdateArrange(); return
 end
 if perf_playback then error("Return to live engines before committing.") end
 if guard.mode==3 then error("Replace applies to Looper Export. Select Protect or Overdub to commit a capture.") end
 local n=math.floor(r.gmem_read(32)); local start=r.gmem_read(33); local len=r.gmem_read(34)
 if n<1 or n>180000 or len<=0 then error("No completed performance capture.") end
 if r.gmem_read(35)==1 then if r.ShowMessageBox("Capture buffer filled; commit partial performance?","Mappa",1)~=1 then return end end
 local names={"Solo / expression","Looper","Legacy channel data","Sequencer"}; local events={}; local held={}; local raw={}
 for i=0,n-1 do local b=210000+i*4; raw[#raw+1]={r.gmem_read(b),math.floor(r.gmem_read(b+1)),math.floor(r.gmem_read(b+2)),math.floor(r.gmem_read(b+3)),i} end
 table.sort(raw,function(a,b) return a[1]==b[1] and a[5]<b[5] or a[1]<b[1] end)
 local function add(tag,ch,e) events[tag]=events[tag] or {}; events[tag][ch]=events[tag][ch] or {}; table.insert(events[tag][ch],e) end
 for _,e in ipairs(raw) do
  local t,m,d,tag=e[1],e[2],e[3],e[4]; local ch=(m&15)+1; local k=m&240; local pitch=d&127; local v=(d>>8)&127; local key=ch*128+pitch
  if k==144 and v>0 then held[key]={t,v,tag,ch,pitch}
  elseif k==128 or k==144 then local a=held[key]; if a then add(a[3],ch,{a[1],math.max(a[1]+0.00001,t),pitch,a[2]}); held[key]=nil end
  elseif k==176 or k==224 or k==208 or k==160 or k==192 then
   add(tag,ch,{t,m,d}); if k==176 and (pitch==120 or pitch==123) then for key,a in pairs(held) do if a[4]==ch then add(a[3],ch,{a[1],math.max(a[1]+0.00001,t),a[5],a[2]}); held[key]=nil end end end
  end
 end
 for _,a in pairs(held) do if a[1]<len then add(a[3],a[4],{a[1],len,a[5],a[2]}) end end
 local wanted=c==2 and 0 or c-2; local jobs,skipped={},{}
 local first,last=r.TimeMap2_QNToTime(0,start),r.TimeMap2_QNToTime(0,start+len)
 for tag,channels in pairs(events) do if (wanted==0 or wanted==tag) then
  local committed=perf_done[tag] or {}
  perf_done[tag]=committed
  for ch,list in pairs(channels) do
   if not perf_routes[ch] then for _,e in ipairs(list) do if #e==4 then error("Missing captured destination for channel "..ch) end end end
   for _,target in ipairs(perf_routes[ch] or {}) do
    if not r.ValidatePtr2(0,target[1],"MediaTrack*") then error("Captured destination was deleted.") end
    if r.GetMediaTrackInfo_Value(target[1],"I_RECARM")==0 then
     error("A captured destination is disarmed. Arm it before committing this capture.")
    end
    if not committed[target] or not r.ValidatePtr2(perf_project,committed[target],"MediaItem*") then
     if guard.allowed(target[1],first,last) then
      jobs[#jobs+1]={tag,ch,list,target}
     else
      skipped[target[1]]=true
     end
    end
   end
  end
 end end
 guard.report(skipped)
 if #jobs==0 then return end
 r.Undo_BeginBlock()
 for _,job in ipairs(jobs) do
  local tag,ch,list,target=table.unpack(job); local item=r.CreateNewMIDIItemInProj(target[1],start,start+len,true); local take=item and r.GetActiveTake(item)
  if take then
   r.SetMediaItemInfo_Value(item,"I_MIXFLAG",1)
   local out=target[2]>0 and target[2]-1 or ch-1
   local function ppq(t) return r.MIDI_GetPPQPosFromProjQN(take,start+math.max(0,math.min(len,t))) end
   for _,e in ipairs(list) do if #e==4 then if e[1]<len then r.MIDI_InsertNote(take,false,false,ppq(e[1]),ppq(e[2]),out,e[3],e[4],true) end else
    local k=e[2]&240; local d=e[3]; local msg=string.char(k|out,d&127); if k~=192 and k~=208 then msg=msg..string.char((d>>8)&127) end; r.MIDI_InsertEvt(take,false,false,ppq(e[1]),msg,true)
   end end
   r.MIDI_Sort(take); r.GetSetMediaItemTakeInfo_String(take,"P_NAME","Mappa performance - "..names[tag],true); r.SetMediaItemInfo_Value(item,"B_MUTE",1); perf_items[#perf_items+1]=item; perf_done[tag][target]=item
  end
 end
 r.Undo_EndBlock("Mappa performance MIDI commit",-1); r.UpdateArrange()
end

-- Publish measure boundaries using REAPER's time map, not meter modulo arithmetic.
local meter_project, meter_state, meter_first, meter_last
local meter_generation=0
r.gmem_write(50,0)
local function publish_meter_map(pos)
 local proj=r.EnumProjects(-1,"")
 local qn=r.TimeMap2_timeToQN(proj,pos)
 local m=r.TimeMap_QNToMeasures(proj,qn)
 local state=r.GetProjectStateChangeCount(proj)
 if proj==meter_project and state==meter_state and meter_first and m>=meter_first and m<meter_last-4 then return end
 local first=math.max(0,m-4)
 meter_generation=meter_generation+1
 local bank=200000+64*(meter_generation%2)
 local count=0
 for i=first,first+47 do
  local _,startqn=r.TimeMap_GetMeasureInfo(proj,i)
  if not startqn then break end
  count=count+1; r.gmem_write(bank+count,startqn)
 end
 r.gmem_write(bank,count); r.gmem_write(50,meter_generation)
 meter_project,meter_state,meter_first,meter_last=proj,state,first,first+count-1
end
local native_last=r.gmem_read(53)
local function native_transport()
 local seq=r.gmem_read(53)
 if seq~=native_last then
  native_last=seq
  local c=r.gmem_read(52)
  if replay then error("Finish or discard the re-performance draft first.") end
  if c==1 then r.Main_OnCommand(40042,0)
  elseif c==2 then r.Main_OnCommand(40043,0)
  elseif c==3 then
   local state=r.GetPlayState()
   if (state&4)~=0 then
    r.Main_OnCommand(1013,0)
   else
    local position=(state&1)~=0 and r.GetPlayPosition() or r.GetCursorPosition()
    if guard.mode==4 then
     touch.begin(perf_find(),position)
     r.Main_OnCommand(1013,0)
    elseif guard.mode==2 and state==0 then
     local armed=pcall(function() touch.begin(perf_find(),position,"overdub") end)
     if armed or next(guard.begin(nil,position)) then r.Main_OnCommand(1013,0) end
    elseif next(guard.begin(nil,position)) then r.Main_OnCommand(1013,0) end
   end
  elseif c==4 then r.OnPlayButton()
  elseif c==5 then r.Main_OnCommand(1068,0)
  elseif c==6 then guard.end_replacement(); r.OnStopButton()
  elseif c==7 then r.OnPauseButton() end
 end
 r.gmem_write(54,r.GetPlayState()); r.gmem_write(55,r.GetSetRepeat(-1))
end
local function tick()
 if not welcome_saved and r.gmem_read(1299990)==1 then
  r.SetExtState("FrankMappa","QuickStartDismissed","1",true)
  welcome_saved=true
 end
 local touch_ok,touch_error=pcall(touch.tick)
 if not touch_ok then
  touch.abort()
  if r.GetPlayState()&4~=0 then r.OnStopButton() end
  r.ShowMessageBox(tostring(touch_error),"Frank Mappa Touch Replace",0)
 end
 guard.tick()
 local change=r.gmem_read(1000741)
 if guard.request~=nil and change~=guard.request and r.GetPlayState()==0 then
  guard.toggle()
 end
 guard.request=change
 sync_names()
 control_tick()
 panel579.tick(browser_task or browser_open)
 if r.gmem_read(1299983)==1 then
  r.gmem_write(1299983,0)
  local ok,err=pcall(dofile,script_dir.."Frank_Mappa_Mix_Setup.lua")
  if not ok then r.MB(tostring(err),"Mix Setup",0) end
 end
 if r.gmem_read(1299986)==1 then
  r.gmem_write(1299986,0)
  if r.GetPlayState()==0 and pcall(perf_find) then
   r.Undo_BeginBlock();build_samples();r.Undo_EndBlock("Frank Mappa: create sample decks",-1)
  end
 end
 samples.tick()
 local native_ok,native_err=pcall(native_transport)
 if not native_ok then touch.abort(); guard.restore(); r.ShowMessageBox(tostring(native_err),"Mappa native transport",0) end
 local ok,error_message=pcall(replay_tick)
 if not ok then
  if replay and replay.state=="running" then cancel_replay() end
  r.ShowMessageBox(tostring(error_message),"Mappa re-performance",0)
 end
 local pos=(r.GetPlayState()&7)~=0 and r.GetPlayPosition() or r.GetCursorPosition()
 publish_meter_map(pos)
 -- Header telemetry is independent of the Stream Deck snapshot and uses the host ruler.
 do
  local measure,beat=r.format_timestr_pos(pos,"",2):match("^%s*([+-]?%d+)%.(%d+)")
  if not measure then
   local within,index=r.TimeMap2_timeToBeats(0,pos)
   measure=(index or 0)+1
   beat=math.floor(within or 0)+1
  end
  local numerator,denominator,bpm=r.TimeMap_GetTimeSigAtTime(0,pos)
  r.gmem_write(40,tonumber(measure))
  r.gmem_write(1101050,tonumber(beat))
  r.gmem_write(1101051,pos+r.GetProjectTimeOffset(0,false))
  r.gmem_write(1101052,numerator)
  r.gmem_write(1101053,denominator)
  r.gmem_write(1101054,bpm)
  -- Use the same time map and denominator as the ruler, including tempo ramps and seeks.
  local within,index=r.TimeMap2_timeToBeats(0,pos)
  local beat_start=r.TimeMap2_beatsToTime(0,math.floor(within+0.000000001),index)
  r.gmem_write(1101055,math.max(0,pos-beat_start))
 end
 local pc=r.gmem_read(38); if pc~=perf_last then perf_last=pc; local ok,err=pcall(perf_command,math.floor(r.gmem_read(37))); if not ok then r.ShowMessageBox(tostring(err),"Mappa performance",0) end end
 if looper_pass then
  local state=r.GetPlayStateEx(looper_pass.project)
  if (state&4)~=0 then looper_pass.started=true
  elseif looper_pass.started or r.time_precise()>=looper_pass.deadline then finish_looper_pass() end
 end
 if not looper_pass and (r.GetPlayState()&4)==0 and (r.GetPlayState()==0 or r.gmem_read(8)==0) then flush_cues() end
 if looper_clear_project and not looper_pass then
  local project=looper_clear_project
  looper_clear_project=nil
  if r.EnumProjects(-1,"")==project then clear_looper_items(project) end
 end
 local transport=r.gmem_read(15)
 if transport~=last_transport then
  last_transport=transport
  local ok,err=pcall(transport_command,r.gmem_read(14))
  if not ok then guard.restore(); r.ShowMessageBox(tostring(err),"Mappa transport",0) end
 end
 local info=r.gmem_read(10)
 if info~=last_info then
  last_info=info
  local requested=r.gmem_read(1101040)
  r.gmem_write(1101040,0)
  open_manual(requested>0 and requested-1 or r.gmem_read(65))
 end
 if r.time_precise()>=next_info_poll then
  next_info_poll=r.time_precise()+2
  pcall(remember_fx_window)
 end
 local now=r.gmem_read(1)
 if now~=last then
  last=now
  if not browser_task then browser_task=coroutine.create(prepare) end
 end
 if browser_task then
  local ok,err,fn,args=coroutine.resume(browser_task)
  while ok and err=="host_call" do
   local result=table.pack(pcall(fn,table.unpack(args,1,args.n)))
   ok,err,fn,args=coroutine.resume(browser_task,table.unpack(result,1,result.n))
  end
  if not ok then close_browser(); r.ShowMessageBox(tostring(err),"Mappa helper error",0) end
  if not ok or coroutine.status(browser_task)=="dead" then browser_task=nil end
 end
 r.defer(tick)
end
tick()
