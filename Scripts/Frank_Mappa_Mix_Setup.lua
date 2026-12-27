-- Optional Frank Mappa Mix Setup. Selected stereo tracks only.
local r=reaper
local function check(ok,msg) if not ok then error(msg,0) end return ok end
local function name(t) return select(2,r.GetTrackName(t)) end
local function norm(s) return s:lower():gsub('[^%w]+',' '):match('^%s*(.-)%s*$') end
local get,set=r.GetMediaTrackInfo_Value,r.SetMediaTrackInfo_Value
local M,H='Analog Molecule Deluxe','Hot Summer Plus'
local function classify(n)
 local s=' '..norm(n)..' '
 local function has(words)
  for x in words:gmatch('%S+') do if s:find(' '..x..' ',1,true) then return true end end
 end
 local compact=s:gsub(' ','')
 if compact:match('^oh[lr]?$') or compact:match('^overheads?[lr]$') or has('sare') then return 'Drum' end
 if has('flute piccolo clarinet oboe bassoon sax saxophone horn reed reeds winds') then return 'Wind' end
 if has('trombone trumpet tuba brass') then return 'Brass' end
 if has('kick') or s:find(' bass drum ',1,true) then return 'Drum' end
 if has('bass contrabass fretless') then return 'Bass' end
 if has('violin viola cello strings string') then return 'Str' end
 if has('piano organ synthkeys rhodes keys keyscape keyboard clavinet accordion') then return 'Keys' end
 if has('guitar gtr guit') or s==' melody m ' or s==' lead m ' or s==' rym guitar m ' then
  if has('lead') then return 'Lead' elseif has('melody') then return 'Mel' elseif has('rythm rhythm rym') then return 'Rhy' end
  return 'Gtr'
 end
 if has('marimba vibes vibraphone celesta glock glockenspiel xylophone bells kalimba') then return 'Mlt' end
 if has('shaker shakers conga bongos tabla percussion tambourine') then return 'Perc' end
 if has('drums drum kick snare snares sn tom toms hi hat cymbal cymbals overhead overheads oh hihat ride crash hh bd sd') or s==' k ' then return 'Drum' end
 if has('vox vocal vocals') then return 'Vox' end
 if has('synth pad pads') then return 'Synth' end
end
local function find(t,tag)
 local idx
 for j=0,r.TrackFX_GetCount(t)-1 do
  local n=select(2,r.TrackFX_GetNamedConfigParm(t,j,'fx_ident'))
  if n:find(tag,1,true) or select(2,r.TrackFX_GetFXName(t,j,'')):find(tag,1,true) then
   check(not idx,'Duplicate '..tag..' on '..name(t));idx=j
   check(r.TrackFX_GetEnabled(t,j) and not r.TrackFX_GetOffline(t,j),'Disabled console FX on '..name(t))
  end
 end
 return idx
end
local function knob(t,j,k,v)
 local current=r.TrackFX_GetParam(t,j,k)
 if math.abs(current-v)<=.0001 then return end
 -- A new JSFX may initialize its channel ID on its first audio block.
 for attempt=1,3 do
  r.TrackFX_SetParam(t,j,k,v)
  current=r.TrackFX_GetParam(t,j,k)
  if math.abs(current-v)<.001 then return end
 end
 local _,label=r.TrackFX_GetParamName(t,j,k,'')
 local _,plugin=r.TrackFX_GetFXName(t,j,'')
 error(('Setting failed on %s / %s / %s (expected %g, read %g)'):format(name(t),plugin,label,v,current),0)
end
local function place(t,tag,index)
 local j=find(t,tag);local fresh=not j
 if not j then j=r.TrackFX_AddByName(t,'JS: The '..tag,false,-1);check(j>=0 and find(t,tag)==j,'Missing '..tag) end
 index=math.min(index,r.TrackFX_GetCount(t)-1)
 if j~=index then r.TrackFX_CopyToTrack(t,j,t,index,true) end
 check(find(t,tag)==index,'Check FX order on '..name(t))
 return index,fresh
end
local function plan(fresh)
 check(r.GetPlayState()==0,'Stop playback and recording first.')
 local a={fresh=fresh,groups={},list={},sources={},project=r.EnumProjects(-1),rev=r.GetProjectStateChangeCount(0)}
 local count=r.CountSelectedTracks(0)
 check(count>0,'Select the stereo audio or instrument tracks you want to group. Leave MIDI controllers and existing buses unselected.')
 local lines={}
 for i=0,count-1 do
  local t=r.GetSelectedTrack(0,i)
  check(not r.GetParentTrack(t) and get(t,'I_FOLDERDEPTH')==0 and (fresh or get(t,'B_MAINSEND')==1) and get(t,'I_NCHAN')==2 and (fresh or r.GetTrackNumSends(t,0)==0) and r.GetTrackNumSends(t,1)==0,'Use top-level stereo tracks with direct master output and no existing sends. Review '..name(t))
  for j=0,r.TrackFX_GetCount(t)-1 do
   check(not select(2,r.TrackFX_GetFXName(t,j,'')):lower():find('frank mappa',1,true),'Leave Frank Mappa control tracks unselected.')
  end
  local remove={}
  if fresh then
   check(r.CountTrackMediaItems(t)>0 or r.TrackFX_GetInstrument(t)>=0,'Select audio or instrument sources only. Review '..name(t))
   check(r.GetTrackNumSends(t,-1)==0,'Review receives on '..name(t))
   for j=0,r.GetTrackNumSends(t,0)-1 do
    check(r.GetTrackSendInfo_Value(t,0,j,'I_SRCCHAN')>=0 and r.GetTrackSendInfo_Value(t,0,j,'I_MIDIFLAGS')&31==31,'Review MIDI sends on '..name(t))
   end
   for j=r.TrackFX_GetInstrument(t)+1,r.TrackFX_GetCount(t)-1 do
    local _,n=r.TrackFX_GetFXName(t,j,'')
    check(n:match('^VST3?:') or n:match('^AU:') or n:match('^CLAP:'),'Review non-audio or unidentified FX on '..name(t)..' • '..n)
    remove[#remove+1]=j
    lines[#lines+1]='Remove '..n..' on '..name(t)
   end
   lines[#lines+1]=name(t)..' • remove '..r.GetTrackNumSends(t,0)..' audio sends'
  end
  local label=classify(name(t)) or 'Other'
  if not a.groups[label] then
   local b={label=label,slot=#a.list}
   a.groups[label]=b;a.list[#a.list+1]=b
  end
  a.sources[#a.sources+1]={remove=remove,t=t,b=a.groups[label]}
  lines[#lines+1]=name(t)..' → '..label..' Bus'
 end
 check(#a.list<=16 and count+#a.list+1<=180,'Too many tracks or groups for one console.')
 for i=-1,r.CountTracks(0)-1 do
  local t=i==-1 and r.GetMasterTrack(0) or r.GetTrack(0,i)
  check(not find(t,M) and not find(t,H) and norm(name(t))~='2 buss','An existing console or 2 Buss needs manual review.')
 end
 local seen={}
 for i=0,100000 do
  local ok,n=r.EnumInstalledFX(i)
  if not ok then break end
  for _,tag in ipairs({M,H}) do if n:find('JS: The '..tag,1,true)==1 then seen[tag]=true end end
 end
 check(seen[M] and seen[H],'Install The Analog Molecule Deluxe and The Hot Summer Plus separately. No changes made.')
 a.text=table.concat(lines,'\n')..'\n\nRoute these tracks through new buses and 2 Buss. Add The Analog Molecule Deluxe and The Hot Summer Plus. Existing effects and levels stay in place. Work on a copy. Apply?'
 if fresh then a.text=table.concat(lines,'\n')..'\n\nSTART FRESH on a new project copy. Reset selected faders and pans, suspend pan automation and replace the listed FX and sends with new buses and Doc Shadrach processing. Existing buses and master FX remain. Media is shared. Create copy and apply?' end
 return a
end
local function center(t)
 -- Neutral dual pan passes stereo through without collapsing it to mono.
 for _,tag in ipairs({'<PANENV','<PANENV2','<DUALPANENVL','<DUALPANENVR'}) do
  local env=r.GetTrackEnvelopeByChunkName(t,tag)
  if env then
   local ok,state=r.GetEnvelopeStateChunk(env,'',false)
   assert(ok,'Cannot read pan envelope on '..name(t))
   local disabled=state:gsub('\nACT 1','\nACT 0',1)
   if disabled~=state then assert(r.SetEnvelopeStateChunk(env,disabled,false),'Cannot suspend pan automation on '..name(t)) end
  end
 end
 set(t,'D_DUALPANL',-1);set(t,'D_DUALPANR',1)
 set(t,'D_PAN',0)
 assert(math.abs(get(t,'D_PAN'))<0.00001,'Pan reset failed on '..name(t))
end
local function build(a)
 check(r.EnumProjects(-1)==a.project and r.GetPlayState()==0 and r.GetProjectStateChangeCount(0)==a.rev,'Project changed. Review again.')
 if a.fresh then
  check(a.copy and select(2,r.EnumProjects(-1,''))==a.copy,'Start Fresh requires a separate copy.')
  for _,u in ipairs(a.sources) do
   local t=u.t
   for j=#u.remove,1,-1 do check(r.TrackFX_Delete(t,u.remove[j]),'Cannot strip FX') end
   for j=r.GetTrackNumSends(t,0)-1,0,-1 do check(r.RemoveTrackSend(t,0,j),'Cannot remove send') end
   set(t,'D_VOL',1);center(t)
  end
 end
 local id=0
 local function add(label)
  local n=r.CountTracks(0)
  r.InsertTrackInProject(0,n,0)
  local t=check(r.GetTrack(0,n),'Bus creation failed')
  check(r.GetSetMediaTrackInfo_String(t,'P_NAME',label,true),'Bus name failed')
  return t
 end
 local function molecule(t,role)
  id=id+1
  local j=place(t,M,999)
  knob(t,j,0,id);knob(t,j,1,role);knob(t,j,13,2)
 end
 local function send(t,to,ch)
  local j=r.CreateTrackSend(t,to);check(j>=0,'Send failed')
  for k,v in pairs({I_SRCCHAN=0,I_DSTCHAN=ch,I_SENDMODE=0,I_MIDIFLAGS=31,D_VOL=1,D_PAN=0,B_MUTE=0}) do check(r.SetTrackSendInfo_Value(t,0,j,k,v),'Send setup failed') end
  check(set(t,'B_MAINSEND',0),'Direct output change failed')
 end
 local m=add('2 Buss')
 local nc=2+2*#a.list
 check(set(m,'I_NCHAN',nc),'Channel setup failed')
 local h=place(m,H,0)
 knob(m,h,0,1);knob(m,h,1,3)
 for k=0,nc-1 do check(r.TrackFX_SetPinMappings(m,h,0,k,k<32 and 1<<k or 0,k>=32 and 1<<(k-32) or 0),'Pin setup failed') end
 molecule(m,2)
 for _,b in ipairs(a.list) do
  b.t=add(b.label..' Bus');molecule(b.t,1)
  local j=place(b.t,H,999)
  knob(b.t,j,0,0);knob(b.t,j,1,4);knob(b.t,j,2,b.slot)
  send(b.t,m,2+2*b.slot)
 end
 for _,u in ipairs(a.sources) do molecule(u.t,0);send(u.t,u.b.t,0) end
end
local function apply(a)
 local title='Frank Mappa Mix Setup'
 r.Undo_BeginBlock2(0);r.PreventUIRefresh(1)
 local before=r.GetProjectStateChangeCount(0)
 local ok,e=pcall(build,a)
 r.PreventUIRefresh(-1);r.Undo_EndBlock2(0,title,-1)
 if not ok and before~=r.GetProjectStateChangeCount(0) and r.Undo_CanUndo2(0)==title then r.Undo_DoUndo2(0) end
 r.TrackList_AdjustWindows(false);r.UpdateArrange()
 if not ok then error(e,0) end
end
local function copy_project(a)
 local old,path=r.EnumProjects(-1,'')
 check(old==a.project and r.GetPlayState()==0 and r.GetProjectStateChangeCount(0)==a.rev,'Project changed. Review again.')
 check(path~='','Save the original project before Start Fresh.')
 local copy=path:gsub('%.[Rr][Pp][Pp]$','')..' - Fresh '..os.date('%Y%m%d-%H%M%S')..'.RPP'
 check(not r.file_exists(copy),'A project copy already exists.')
 r.Main_SaveProjectEx(old,copy,0)
 check(r.file_exists(copy),'Could not write a copy.')
 r.Main_OnCommand(40859,0)
 check(r.EnumProjects(-1)~=old and r.CountTracks(0)==0,'Could not open a separate project tab.')
 r.Main_openProject('noprompt:'..copy)
 local current,file=r.EnumProjects(-1,'')
 check(current~=old and file==copy,'Check the new project tab. No mix changes applied.')
 local b=plan(true)
 check(b.text==a.text,'The copy differs. Review it before continuing.')
 b.copy=copy
 return b
end
if ...=='test' then return plan,apply,copy_project end
local ok,e=pcall(function()
 local choice=r.MB('Yes = Keep existing mix settings and add buses.\nNo = Start Fresh on a separate project copy.\nCancel = Close without changes.','Mix Setup • selected tracks',3)
 if choice~=6 and choice~=7 then return end
 local a=plan(choice==7)
 if r.MB(a.text,'Frank Mappa Mix Setup',1)==1 then
  if a.fresh then a=copy_project(a) end
  apply(a)
 end
end)
if not ok then r.MB(tostring(e),'Mix Setup',0) end
