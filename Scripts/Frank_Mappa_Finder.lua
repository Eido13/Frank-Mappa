local r=reaper
local F={}
local groups={
 {"Drums","drum","kit","kick","snare","tom ","hi hat","cymbal","percuss","conga","tabla","timpani","bongo"},
 {"Pianos","piano","pno","grand","rhodes","wurl","clavinet","e.p.","tines","pianet"},
 {"Guitars","guitar","gtr","strat","telecast","nylon","steel str","gt.","banjo","ukulele"},
 {"Brass","brass","trump","trombone","flugel","french horn","tuba","horns","trpt"},
 {"Woodwinds","woodwind","flute","clarinet","oboe","bassoon","sax","piccolo","recorder","pan pipe","english horn"},
 {"Strings","string","violin","viola","cello","pizz","strgs","strng","harp","fiddle"},
 {"Bass","bass","fretless","slap bs","synth bs","ac.bs"},
 {"Keys","organ","keys","b-3","hammond","accordion","celesta","vibra","marimba","mallet","bells"},
 {"Voices","voice","vox","choir","vocal","ooh","aah"},
 {"Pads","pad","atmos","ambient","soundscape"},
 {"Synth","synth","lead","arp ","pluck","saw","square","pulse","sequence"},
 {"Effects","noise","sfx","effect","sweep","riser","impact"}
}
local function style(name)
 if name:find("close mic") then return "Close Mic" end
 if name:find("far mic") then return "Far Mic" end
 if name:find("mid%-range mic") then return "Mid Mic" end
 if name:find("section") then return "Ensemble" end
 if name:find("jazz") or name:find("trane") or name:find("new orleans") then return "Jazz" end
 if name:find("classical") or name:find("barocco") or name:find("symphonic") or name:find("bach") or name:find("vivaldi") then return "Classical" end
 if name=="pop" or name=="rock" or name=="balkan" then return name:sub(1,1):upper()..name:sub(2) end
 return "Voicing"
end
local function family(name)
 for _,g in ipairs(groups) do for i=2,#g do if name:find(g[i],1,true) then return g[1] end end end
 return "Other"
end
local function filter(s)
 local list,positions={},{}
 local words={}
 for word in s.query:lower():gmatch("%S+") do if s.master and (word=="saxophone" or word=="saxophones") then word="sax" end; words[#words+1]=word end
 for _,row in ipairs(s.rows) do
  if (s.family=="All" or row.family==s.family) and (s.bank=="All" or row.bank==s.bank) then
   local match=true
   for _,word in ipairs(words) do if not row.text:find(word,1,true) then match=false;break end end
   if match then list[#list+1]=row;positions[row.id]=#list end
  end
 end
 s.list=list;s.positions=positions;s.first=1;s.follow=true
end
function F.bind(a,current,apply,build)
 if not a.finder then
  local s={rows={},query="",family="All",bank="All",banks={"All"},families={"All"},open=true}
  s.style=a.rawModel and a.rawModel:find("SWAM ",1,true)
  local seen,used={},{}
  build(function(id,name,bank,num,hint)
   if not name or name=="" then return end
   local fam=family((hint or ""):lower())
   if fam=="Other" then fam=family(name:lower()) end
   if fam=="Other" then fam=family(bank:lower()) end
   if s.style then fam=style(name:lower()) end
   if not seen[bank] then s.banks[#s.banks+1]=bank;seen[bank]=true end
   used[fam]=true
   s.rows[#s.rows+1]={id=id,name=name,bank=bank,num=num,family=fam,text=(name.." "..(hint or "").." "..bank.." "..fam.." #"..num):lower()}
  end)
  if #s.rows==0 then return end
  for _,g in ipairs(groups) do if used[g[1]] then s.families[#s.families+1]=g[1] end end
  if s.style then for _,label in ipairs({"Voicing","Classical","Jazz","Rock","Pop","Balkan","Ensemble","Close Mic","Mid Mic","Far Mic"}) do if used[label] then table.insert(s.families,label) end end end
  if used.Other then table.insert(s.families,"Other") end
  filter(s);a.finder=s
 end
 local s=a.finder
 if s.current~=current then s.follow=true end
 s.current=current;s.apply=apply
end
F.filter=filter
local dir=debug.getinfo(1,"S").source:sub(2):match("^(.+/)")
local native=dir and (r.GetOS():match("OSX") or r.GetOS():match("macOS")) and r.file_exists(dir.."Frank_Mappa_Dictate.applescript")
local pending
local function dictate(s)
 if not native or pending then return end
 local tmp=os.tmpname()
 if not tmp then return end
 pending={s=s,path=tmp,untilTime=r.time_precise()+128}
 r.ExecProcess('/usr/bin/osascript "'..dir..'Frank_Mappa_Dictate.applescript" "'..tmp..'"',-1)
end
local function receive(s)
 if not pending then return end
 local f=io.open(pending.path,"rb")
 local txt=f and f:read("*a")
 if f then f:close() end
 if txt and txt:sub(-1)=="\n" or r.time_precise()>pending.untilTime then
  local dest=pending.s
  os.remove(pending.path);pending=nil
  if dest==s and s and s.open then
   local q=(txt or ""):gsub("^%s+",""):gsub("%s+$",""):gsub("[.!?]+$",""):gsub("%s+"," ")
   if q~="" then s.query=q;filter(s) end
   s.focus=true
  end
 end
end
F.dictate=dictate
local function show(s,model)
 if not s.ctx or not r.ImGui_ValidatePtr(s.ctx,'ImGui_Context*') then s.ctx=r.ImGui_CreateContext('Frank Mappa Patch Finder') end
 local c=s.ctx
 r.ImGui_SetNextWindowSize(c,760,535,r.ImGui_Cond_FirstUseEver())
 r.ImGui_SetNextWindowSizeConstraints(c,590,355,1800,1500)
 if s.focus then r.ImGui_SetNextWindowFocus(c) end
 local visible,open=r.ImGui_Begin(c,'Frank Mappa  /  Patch Finder###FMPatches',true)
 s.open=open
 if not visible then return end
 local w=r.ImGui_GetContentRegionAvail(c)
 if s.reference then model="Name lookup   /   "..model end
 r.ImGui_TextColored(c,0xffd767ff,model:gsub("\n"," ").."    /    "..#s.list.." of "..#s.rows.." sounds")
 if s.master and s.current then
  local x=s.current
  local color=s.status=="Ready" and 0x4ce39bff or s.status=="Unavailable" and 0xffbd50ff or 0xff5d64ff
  local px,py=r.ImGui_GetCursorScreenPos(c)
  r.ImGui_DrawList_AddCircleFilled(r.ImGui_GetWindowDrawList(c),px+6,py+r.ImGui_GetTextLineHeight(c)*.5,4.5,color)
  r.ImGui_TextColored(c,color,"     "..(s.status or "Loading"))
  r.ImGui_SameLine(c)
  r.ImGui_Text(c,x.name.."    /    "..x.model.."    /    "..x.maker)
 end
 r.ImGui_Spacing(c)
 if s.focus then r.ImGui_SetKeyboardFocusHere(c);s.focus=false end
 r.ImGui_SetNextItemWidth(c,w-(native and 184 or 82))
 local changed,q=r.ImGui_InputTextWithHint(c,"##find","Search sounds, instruments or banks...",s.query)
 if changed then s.query=q;filter(s) end
 r.ImGui_SameLine(c)
 if native then
  if r.ImGui_Button(c,pending and "Waiting..." or "Dictate",92) then dictate(s) end
  r.ImGui_SameLine(c)
 end
 if r.ImGui_Button(c,"Clear",72) then s.query="";s.family="All";s.bank="All";filter(s) end
 local function combo(k,caption,values)
  r.ImGui_SetNextItemWidth(c,(w-10)/2)
  if r.ImGui_BeginCombo(c,"##"..k,caption.."  /  "..s[k]) then
   for _,v in ipairs(values) do if r.ImGui_Selectable(c,v,s[k]==v) then s[k]=v;filter(s) end end
   r.ImGui_EndCombo(c)
  end
 end
 combo("family",s.style and "Style" or "Family",s.families);r.ImGui_SameLine(c);combo("bank",s.master and "Maker" or "Bank",s.banks)
 r.ImGui_Separator(c)
 local _,h=r.ImGui_GetContentRegionAvail(c)
 local lines=math.max(3,math.floor((h-75)/r.ImGui_GetTextLineHeightWithSpacing(c)))
 local pos=s.positions[s.current]
 if s.follow then s.first=pos and math.max(1,pos-lines//2) or 1;s.follow=false end
 if r.ImGui_IsWindowHovered(c) then local wheel=r.ImGui_GetMouseWheel(c);s.first=s.first-math.floor(wheel*3) end
 local function clamp()s.first=math.max(1,math.min(s.first,#s.list-lines+1)) end
 clamp()
 if r.ImGui_Button(c,"Previous",86) then s.first=s.first-lines end
 r.ImGui_SameLine(c);if r.ImGui_Button(c,"Next",72) then s.first=s.first+lines end
 clamp()
 r.ImGui_SameLine(c);if r.ImGui_Button(c,"Locate",72) then s.follow=true end
 r.ImGui_SameLine(c);r.ImGui_TextDisabled(c,#s.list>0 and (s.first.." - "..math.min(#s.list,s.first+lines-1).." of "..#s.list) or "No matches")
 r.ImGui_Separator(c)
 for j=s.first,math.min(#s.list,s.first+lines-1) do
  local row=s.list[j];local x,y=r.ImGui_GetCursorScreenPos(c)
  local active=row.id==s.current
  if r.ImGui_Selectable(c,"##patch"..j,active,0,w,r.ImGui_GetTextLineHeight(c)) and r.GetPlayState()==0 then s.apply(row.id) end
  if r.ImGui_IsItemHovered(c) then r.ImGui_SetTooltip(c,row.name.."  /  "..row.bank.."  /  "..(s.master and (row.id.model.."  /  "..(row.id.bank or "")) or row.family)) end
  local dl=r.ImGui_GetWindowDrawList(c)
  local function col(start,stop,str,color)
   r.ImGui_DrawList_PushClipRect(dl,x+start,y,x+stop,y+30,true)
   r.ImGui_DrawList_AddText(dl,x+start,y,color,str)
   r.ImGui_DrawList_PopClipRect(dl)
  end
  col(3,58,string.format("#%02d",row.num),0xfad373ff)
  col(60,w*.46,row.name,active and 0xffdc77ff or 0xffffffff)
  col(w*.47,w*.75,s.master and row.id.model or row.family,0x9edddfff)
  col(w*.76,w,row.bank,0xbfc6d4ff)
 end
 r.ImGui_Separator(c)
 r.ImGui_TextDisabled(c,s.reference and "Name lookup only. Press Copy Name, then paste into the plug-in browser." or "Click to audition    /    Turn Patch to browse    /    Press to select")
 r.ImGui_End(c)
end
function F.tick(a)
 if a and a.lookup and a.reference then a=a.reference end
 local s=a and a.finder
 receive(s)
 if not s or not s.open or not r.ImGui_CreateContext then return end
 local ok,err=pcall(show,s,a.model)
 if not ok then s.open=false;s.ctx=nil;local f=io.open(r.GetResourcePath().."/Data/Frank-Mappa/finder-error.log","a");if f then f:write(tostring(err),"\n");f:close() end end
end
return F
