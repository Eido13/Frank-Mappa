-- Read-only consumer of the final MIDI output. Free-running QN survives stopped transport.
return function(r,folder,engrave)
 local read,write=r.gmem_read,r.gmem_write
 local last,previous,playing,nextTime,revision=nil,nil,false,0,0
 local matrixNotes, matrixClock, matrixStart, matrixRun, matrixPos={},nil,nil,nil,nil
 local held,pedal,history,rolling,cache={},{},{},{},{}
 local function push(list,n)
  list[#list+1]=n
  if #list>2048 then table.move(list,513,2049,1);for i=1538,2049 do list[i]=nil end end
 end
 local hs={}
 local function finish(n,t,q)
  if n.hs and hs.run then n.hs[2]=math.max(n.hs[1]+.001,q) end
  if n.matrix then n.matrix[2]=math.max(n.matrix[1]+.001,matrixRun and q or t) end
  if n.roll then n.roll[2]=math.max(n.roll[1]+.001,t) end
  if n.rec then n.rec[2]=math.max(n.rec[1]+.001,q) end
 end
 local function consume(q,free,run,capture)
  local upto=read(1235010)
  if not last or last>upto or upto-last>2048 then
   held,pedal,rolling={},{},{}
   last=math.max(0,upto-2048)
  end
  for i=last,upto-1 do
   local b=1260000+(i%2048)*5
   local pos,p,v,code,t=read(b),read(b+1),read(b+2),read(b+3),read(b+4)
   local ch=code%32
   if not run then pos=q end
   if ch>=1 and ch<=22 then
    if p<0 then
     if p==-64 or p==-121 then pedal[ch]=p==-64 and v>=64 end
     for k,queue in pairs(held) do
      if k//128==ch then
       for j=#queue,1,-1 do
        local n=queue[j]
        if p==-123 then n.up=true end
        if p==-120 or n.up and not pedal[ch] then finish(n,t,pos);table.remove(queue,j) end
       end
       if #queue==0 then held[k]=nil end
      end
     end
    else
     local k=ch*128+p
     local queue=held[k] or {}
     if v>0 then
      local n={p=p,ch=ch}
      if hs.active then
       if hs.run then
        n.hs={pos,pos+.001,p,ch};push(hs.notes,n.hs)
       else
        if not hs.attack or t-hs.attack>.04 then hs.recent={} end
        hs.attack=t;hs.recent[k]=t
       end
      end
      if matrixClock and (not cache.seqClock or code>32 or read(1235048)==2) and (not cache.matrixSync or matrixRun) then
       local at=matrixRun and pos or t
       n.matrix={at,at+.001,p,ch};push(matrixNotes,n.matrix)
      end
      if capture then n.rec={pos,pos+.01,p,ch};push(history,n.rec) end
      if code>32 or read(1235048)==2 then n.roll={t,t+.01,p,ch};push(rolling,n.roll) end
      if #queue>=64 then finish(table.remove(queue,1),t,pos) end
      queue[#queue+1]=n;held[k]=queue
     else
      for j,n in ipairs(queue) do
       if not n.up then
        if pedal[ch] then n.up=true else finish(n,t,pos);table.remove(queue,j) end
        break
       end
      end
      if #queue==0 then held[k]=nil end
     end
    end
   end
  end
  last=upto
  for _,queue in pairs(held) do for _,n in ipairs(queue) do finish(n,free,q) end end
 end

 -- Bounded, read-only active-take scan. Binary search avoids walking a whole take per frame.
 local function items(track,a,b)
  local out={}
  if not track then return out end
  local budget=600
  for i=0,math.min(511,r.CountTrackMediaItems(track)-1) do
   local item=r.GetTrackMediaItem(track,i)
   local time=r.GetMediaItemInfo_Value(item,"D_POSITION")
   local left=r.TimeMap2_timeToQN(0,time)
   if left>=b then break end
   local right=r.TimeMap2_timeToQN(0,time+r.GetMediaItemInfo_Value(item,"D_LENGTH"))
   local take=r.GetActiveTake(item)
   if right>a and take and r.TakeIsMIDI(take) and r.GetMediaItemInfo_Value(item,"B_MUTE")==0 then
    local _,count=r.MIDI_CountEvts(take)
    local lo,hi=0,count
    local ppq=r.MIDI_GetPPQPosFromProjQN(take,a)
    while lo<hi do
     local mid=(lo+hi)//2
     local ok,_,_,start=r.MIDI_GetNote(take,mid)
     if ok and start<ppq then lo=mid+1 else hi=mid end
    end
    for k=math.max(0,lo-64),count-1 do
     local ok,_,muted,start,stop,_,pitch=r.MIDI_GetNote(take,k)
     budget=budget-1
     if budget<0 then return out end
     if ok and not muted then
      local x=math.max(left,r.MIDI_GetProjQNFromPPQPos(take,start))
      if x>=b then break end
      local y=math.min(right,r.MIDI_GetProjQNFromPPQPos(take,stop))
      if y>a and y>x then out[#out+1]={x,y,pitch} end
     end
    end
   end
  end
  return out
 end

 local function publish(surface,commands,token)
  if surface=="gui" then
   local base=1240000+(1-read(1235011)%2)*5100
   local ptr=base+1
   for _,cmd in ipairs(commands) do
    for _,v in ipairs(cmd) do write(ptr,v);ptr=ptr+1 end
   end
   write(base,#commands)
   write(1235011,read(1235011)+1)
  else
   local lines={}
   for _,cmd in ipairs(commands) do lines[#lines+1]=table.concat(cmd,",") end
   local file=folder.."/notation"
   local out=assert(io.open(file..".tmp","w"))
   out:write(token,"\n",table.concat(lines,"\n"))
   out:close()
   assert(os.rename(file..".tmp",file))
  end
 end


 return function(now,tracks,project,enabled)
  if not enabled then
   matrixNotes,matrixClock,matrixStart,matrixRun,matrixPos={},nil,nil,nil,nil
   hs={};last=nil;cache={};held={};pedal={};history={};rolling={}
   write(1235012,0);write(1235014,-1);os.remove(folder.."/notation");return
  end
  if now<nextTime then return end
  local view,live=read(65),read(1235017)
  local monitor=(view==2 or view==4 or view==5 or view==8 or view==9) and read(1235048)==view
  local barsMode=view==8 and read(1235048)==18 and read(1235020)==0
  local fixedPreview=monitor and view==8 and read(1235020)==1
  local harmony=monitor
  local extraBars=(view==4 or view==5 or view==9) and read(1235048)==view+10
  local liveNotes=view==1 and live==1 or extraBars or monitor and not fixedPreview
  local seq=view==2 and not monitor and live==2
  local capture=read(1235002)==1
  local show=liveNotes or barsMode or harmony or seq or view==7 and capture and read(1235000)==0
  nextTime=now+(show and .045 or .12)
  if not show and cache.visible then
   write(1235012,0);write(1235014,-1);os.remove(folder.."/notation")
   cache.gui,cache.deck=nil,nil
  end
  cache.visible=show
  if not show and not playing and last==read(1235010) and not next(held) then return end
  local channel,source,key,feel=read(1235003),read(1235006),read(1235008),read(1235009)
  if fixedPreview then channel=0 end
  local transport=r.GetPlayState()
  local run=transport&1~=0
  local pos=transport&7~=0 and r.GetPlayPosition() or r.GetCursorPosition()
  local q,free=r.TimeMap2_timeToQN(0,pos),read(1235016)
  -- A live-only audition leaves the last captured page intact.
  local recording=transport&4~=0
  local collect=capture and source==0 and run and (recording or not (view==1 and live==1 or view==2 and live==2))
  if collect and (not playing or previous and q<previous-.01) then history={} end
  if not run and playing and cache.collected then
   cache.stop=previous
   cache.cursor=q
   for _,queue in pairs(held) do for _,n in ipairs(queue) do n.rec=nil end end
  end
  previous,playing=q,run
  cache.collected=collect
  -- Local display history, independent of the Notation capture and transport.
  local sync=read(1235071)==1
  local syncSeq=seq and sync and run
  if view==8 and read(1235020)==0 or syncSeq then
   local nowQN=sync and q or free
   if cache.seqClock~=syncSeq or cache.matrixSync~=sync or not matrixClock or (sync and run and (not matrixRun or nowQN<matrixClock-.01)) or (not sync and nowQN<matrixClock-.01) then
    matrixNotes={};matrixStart=nowQN;matrixClock=nowQN;matrixPos=pos
    for _,queue in pairs(held) do for _,n in ipairs(queue) do n.matrix=nil end end
   end
   cache.matrixSync=sync;cache.seqClock=syncSeq
   if sync and not run then
    for _,queue in pairs(held) do for _,n in ipairs(queue) do n.matrix=nil end end
   else
    matrixClock,matrixPos=nowQN,pos
   end
   matrixRun=sync and run
  elseif matrixClock then
   for _,queue in pairs(held) do for _,n in ipairs(queue) do n.matrix=nil end end
   matrixNotes,matrixClock,matrixStart,matrixRun,matrixPos={},nil,nil,nil,nil;cache.matrixSync=nil
  end
  -- Separate read-only timeline for Harmony. Preserve the last page on stop.
  if liveNotes then
   if hs.project~=project or hs.view~=view or not hs.active or (run and (not hs.run or q<hs.q-.01)) then
    hs={active=true,project=project,view=view,notes={},recent={}}
    for _,queue in pairs(held) do for _,n in ipairs(queue) do
     n.hs=nil
     if run then n.hs={q,q+.001,n.p,n.ch};push(hs.notes,n.hs) end
    end end
   end
   if run then hs.q,hs.pos=q,pos
   elseif hs.run then hs.cursor=q
   elseif hs.cursor and q~=hs.cursor then hs.cursor=nil end
   hs.run=run
  else hs.active=false;hs.run=false end
  consume(q,free,run,collect)
  if not show then return end
  local function timeIndex(t) local _,m=r.TimeMap2_timeToBeats(0,t);return math.max(0,m or 0) end
  if liveNotes and not run and hs.cursor then q,pos=hs.q,hs.pos end
  if not liveNotes and not barsMode and not run and source==0 and cache.cursor==q and cache.stop then q=cache.stop;pos=r.TimeMap2_QNToTime(0,q) end
  local matrixList=matrixNotes
  local freeBars=barsMode and not sync
  if (barsMode or syncSeq) and sync and not run then q,pos=matrixClock,matrixPos end
  local index=timeIndex(pos)
  local countA,countB=read(1235004),read(1235005)
  local single=liveNotes and (monitor or countB==0)
  if single then harmony=true end
  if harmony then countA,countB=1,1 end
  countA,countB=math.max(1,countA),math.max(1,countB)
  if barsMode then countA=math.max(1,math.min(4,read(1235070)));countB=countA end
  local _,a,b,num,den=r.TimeMap_GetMeasureInfo(0,index)
  local length=b-a
  if seq and not syncSeq and read(1300106)>0 then
   length=read(1300106);num=math.max(1,read(1300105));den=math.floor(4*num/length+.5)
  end
  if freeBars then
   q=free;index=math.max(0,math.floor((q-matrixStart)/length))
  elseif seq and not syncSeq then
   if not cache.anchor or run~=cache.running or cache.length~=length or free<cache.anchor or (not run and not cache.first and rolling[1]) then
    cache.anchor=run and free-(q-a) or rolling[1] and rolling[1][1] or free
   end
   cache.running,cache.length,cache.first=run,length,rolling[1]
   q=free;index=math.max(0,math.floor((q-cache.anchor)/length))
  elseif harmony then q=0;index=0 end
  local function pageStart(count) return index-index%math.max(1,count) end
  local first=math.min(pageStart(countA),pageStart(countB))
  local lastBar=math.max(pageStart(countA)+countA,pageStart(countB)+countB)-1
  local bars={}
  for m=first,lastBar do
   if harmony then bars[m]={a=0,b=4,n=4,d=4,number=1,voicing=true}
   elseif freeBars then
    local x=matrixStart+m*length
    bars[m]={a=x,b=x+length,n=num,d=den,number=m+1}
   elseif seq and not syncSeq then
    local x=cache.anchor+m*length
    bars[m]={a=x,b=x+length,n=num,d=den,number=m+1,grid=read(1235019),tuplet=read(1235018)}
   else
    local t,x,y,n,d=r.TimeMap_GetMeasureInfo(0,m)
    local label=tonumber(r.format_timestr_pos(t+.00001,"",2):match("^%s*([+-]?%d+)%."))
    bars[m]={a=x,b=y,n=n,d=d,number=label or m+1,grid=syncSeq and read(1235019) or nil,tuplet=syncSeq and read(1235018) or nil}
   end
  end
  if seq then for _,bar in pairs(bars) do bar.written=read(1235072) end end
  local stamp=table.concat({view,live,read(1235072),read(1235048),read(1235071),source,channel,pageStart(countA),pageStart(countB),countA,countB,key,feel,num,den,read(1235018),read(1235019),bars[first].a,project,r.GetProjectStateChangeCount(0)},":")
  local notes={}
  local function include(n)
   if (channel==0 or n[4]==channel) and n[2]>bars[first].a and n[1]<bars[lastBar].b then notes[#notes+1]=n end
  end
  if liveNotes then
   if not single then for _,n in ipairs(hs.notes) do include(n) end end
   local active={}
   for k,queue in pairs(held) do if queue[1] then active[k]=true end end
   for k,t in pairs(hs.recent) do
    if free>=t and free-t<.32 then active[k]=true else hs.recent[k]=nil end
   end
   local bar=bars[index]
   for k in pairs(active) do
    local ch,p=k//128,k%128
    if channel==0 or channel==ch then
     if single then include({0,1,p,ch})
     elseif not run then
      local at=math.max(bar.a,math.min(q,bar.b-.25))
      include({at,math.min(at+1,bar.b),p,ch})
     end
    end
   end
   stamp=stamp..(single and "/single" or "/measures")
  elseif barsMode or syncSeq then
   for _,n in ipairs(matrixList) do include(n) end
  elseif monitor and view==8 and read(1235020)==1 then
   local preview=read(1235049)
   if preview>=128 and preview<2176 then include({0,1,preview%128,preview//128}) end
  elseif harmony then
   for _,queue in pairs(held) do local n=queue[1];if n then include({0,1,n.p,n.ch}) end end
  elseif seq or source==0 then
   for _,n in ipairs(seq and rolling or history) do include(n) end
  else
   if stamp~=cache.items then
    for ch=1,16 do if channel==0 or channel==ch then
     for _,n in ipairs(items(tracks[ch],bars[first].a,bars[lastBar].b)) do n[4]=ch;include(n) end
    end end
    cache.items,cache.saved=stamp,notes
   else notes=cache.saved end
  end
  local fingerprint={stamp}
  for _,n in ipairs(notes) do fingerprint[#fingerprint+1]=string.format("%.4f/%d/%d/%d",n[1],math.floor(n[2]*48+.5),n[3],n[4]) end
  local signature=table.concat(fingerprint,";")
  local function draw(surface,count,width,head)
   local start=pageStart(count)
   local visible={}
   for i=start,start+count-1 do visible[#visible+1]=bars[i] end
   local old=cache[surface]
   if not old or old.signature~=signature then
    local commands,progress=engrave(visible,notes,key,feel,width)
    revision=revision+1
    publish(surface,commands,revision)
    if surface=="deck" then write(1235012,revision) else write(1235014,channel) end
    old={signature=signature,progress=progress};cache[surface]=old
   end
   local bar=bars[index]
   local x=old.progress[index-start+1]
   write(head,(harmony or liveNotes and not run) and -1 or math.floor(x[1]+x[2]*math.min(1,math.max(0,(q-bar.a)/math.max(.001,bar.b-bar.a)))))
  end
  draw("gui",countB,1200,1235015)
  if monitor or extraBars or barsMode or read(1235000)==0 then draw("deck",countA,1200,1235013) end
 end
end
