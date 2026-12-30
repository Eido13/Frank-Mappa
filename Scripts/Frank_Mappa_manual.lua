-- Standalone reader so help never replaces a running instrument browser.
local r=reaper
local root=r.GetResourcePath().."/Data/Frank-Mappa/"
local file=root.."Manual/"
local request="FrankMappa580Help"
local names={"general","harmony","sequencer","record","looper","mapping","scenes","notation","matrix","samples","chords","layers","ostinato","start","setup","trouble","performance","editor","controllers","rhythm","capture","reference","browser","gear"}
local function wanted() return tonumber(r.GetExtState(request,"section")) or 0 end
local page=-1
local y,last,content,rows,limit,open=0,0,nil,{},0,false
local function loadpage(index)
 local f=io.open(file..(names[index+1] or "general")..".txt","r")
 if not f then r.ShowMessageBox("Install the complete Frank-Mappa Data folder.","Manual unavailable",0) return false end
 local title=f:read("*l")
 rows={}
 for line in f:lines() do rows[#rows+1]=line end
 f:close()
 page=index;y=0;content=title
 if open then gfx.quit() end
 gfx.init("Frank Mappa | "..title,710,710,0,160,120)
 open=true
 r.SetExtState(request,"shown",tostring(index),false)
 return true
end
local function paint(x,y,s) gfx.x=x;gfx.y=y;gfx.drawstr(s) end
local function text(size,bold) gfx.setfont(1,"Arial",size,bold and 98 or 0) end
local function display()
 r.SetExtState(request,"heartbeat",tostring(r.time_precise()),false)
 local seq=r.GetExtState(request,"request")
 if seq~=last then last=seq;if not loadpage(wanted()) then return end end
 local key=gfx.getchar()
 if key<0 or key==27 then return end
 local down=gfx.mouse_cap&1==1
 local click=down and not pressed
 pressed=down
 y=math.min(limit,math.max(0,y-gfx.mouse_wheel*.4+(key==1685026670 and 54 or key==30064 and -54 or 0)))
 gfx.mouse_wheel=0
 gfx.set(.045,.085,.135,1);gfx.rect(0,0,gfx.w,gfx.h)
 local lineY=112-y
 for _,line in ipairs(rows) do
  local head=line:sub(1,1)=="#"
  if head then text(20,true);gfx.set(.34,.9,.81,1);line=line:sub(2) else text(18);gfx.set(.9,.93,.98,1) end
  local run=""
  for word in line:gmatch("%S+") do
   if gfx.measurestr(run.." "..word)>math.max(140,gfx.w-80) and #run>0 then paint(32,lineY,run);lineY=lineY+25;run="" end
   run=run=="" and word or run.." "..word
  end
  paint(32,lineY,run);lineY=lineY+(head and 30 or 43)
 end
 limit=math.max(0,lineY+y-gfx.h+65)
 gfx.set(.08,.16,.23,1);gfx.rect(0,0,gfx.w,92);gfx.rect(0,gfx.h-55,gfx.w,55)
 gfx.set(.36,.91,.8,1);text(14,true);paint(32,16,"FRANK MAPPA     /     5.9.0    PUBLIC BETA")
 gfx.set(1,1,1,1);text(26,true);paint(32,43,content)
 if limit>0 then gfx.set(.4,.78,.73,1);gfx.rect(gfx.w-9,96+(gfx.h-200)*y/limit,4,44) end
 text(16,true)
 for i,label in ipairs({"Topics","Previous","Next","Full PDF"}) do
  local x=(i-1)*gfx.w/4
  local hot=gfx.mouse_y>=gfx.h-55 and gfx.mouse_x>=x and gfx.mouse_x<x+gfx.w/4
  gfx.set(.35,.92,.81,1);paint(x+21,gfx.h-36,label)
  if hot and click then
   if i==4 then
    local path=root.."Owners-Manual.pdf"
    if r.GetOS():match("OSX") or r.GetOS():match("macOS") then r.ExecProcess('/usr/bin/open "'..path..'"',-1)
    elseif r.CF_ShellExecute then r.CF_ShellExecute(path)
    elseif r.GetOS():match("Win") then r.ExecProcess('explorer.exe "'..path..'"',-1)
    else r.ExecProcess('xdg-open "'..path..'"',-1) end
   else
    local n=(page+(i==2 and -1 or 1))%#names
    if i==1 then
     gfx.x=12;gfx.y=60
     local menu={}
     for _,name in ipairs(names) do
      local f=io.open(file..name..".txt","r")
      if f then menu[#menu+1]=f:read("*l");f:close() else menu[#menu+1]=name end
     end
     n=gfx.showmenu(table.concat(menu,"|"))-1
    end
    if n>=0 and not loadpage(n) then return end
   end
  end
 end
 gfx.update();r.defer(display)
end
r.atexit(function() r.DeleteExtState(request,"heartbeat",false);r.DeleteExtState(request,"shown",false);gfx.quit() end)
display()
