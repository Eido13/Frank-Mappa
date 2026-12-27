-- Display coordinates only. The same engraver feeds JSFX and the six Deck tiles.
local floor,abs,min,max=math.floor,math.abs,math.min,math.max
local function round(v) return floor(v+.5) end
local function spell(p,key)
 local best,cost
 for j,n in ipairs{0,2,4,5,7,9,11} do
  local octave=round((p-n)/12)
  local d=p-n-octave*12
  local signature=0
  for i=1,abs(key) do
   if j-1==(key>0 and (3+4*(i-1))%7 or (6+3*(i-1))%7) then signature=key>0 and 1 or -1 end
  end
  local c=abs(d-signature)*5+abs(d)*2+(d*(key<0 and -1 or 1)<0 and 1 or 0)
  if abs(d)<=1 and (not cost or c<cost) then best={octave*7+j-1,d,signature};cost=c end
 end
 return table.unpack(best)
end

-- Select binary or ternary divisions per beat. Short articulation gaps
-- are absorbed only in this display copy.
local function rhythm(notes,bar,feel)
 if bar.voicing then
  local pitches={}
  for _,n in ipairs(notes) do pitches[n[3]*32+(n[4] or 0)]=false end
  return next(pitches) and {{at=6,dur=12,p=pitches,group=0}} or {},12
 end
 local beats={}
 for _,note in ipairs(notes) do
  local t=note[1]-bar.a
  if t>=0 and t<bar.b-bar.a then
   local i=floor(t+.06)
   local b=beats[i] or {}
   beats[i]=b
   local phase=t-i
   if abs(phase-1/3)<.065 then b.early=true end
   if abs(phase-2/3)<.075 then b.late=true end
  end
 end
 local function snap(t)
  if bar.grid and bar.grid>0 then return round(t/bar.grid)*bar.grid*12 end
  local b=beats[floor(t+.06)] or {}
  if feel==0 and b.early and b.late then return round(t*3)*4 end
  if (feel==2 or feel==0 and b.late and not b.early) and t%1>.54 and t%1<.78 then return floor(t)*12+6 end
  return round(t*4)*3
 end
 local length=round((bar.b-bar.a)*12)
 local groups={}
 for _,note in ipairs(notes) do
  if note[1]<bar.b and note[2]>bar.a then
   local start=max(0,math.floor(snap(note[1]-bar.a)*10000+.5)/10000)
   if start<length then
    local g=groups[start] or {at=start,pitches={},finish=start}
    groups[start]=g
    g.pitches[note[3]*32+(note[4] or 0)]=note[1]<bar.a-.04
    g.finish=min(length,max(g.finish,start+(bar.grid and bar.grid>0 and math.min(3,bar.grid*12) or 3),snap(note[2]-bar.a)))
   end
  end
 end
 local ordered={}
 for _,g in pairs(groups) do ordered[#ordered+1]=g end
 table.sort(ordered,function(a,b) return a.at<b.at end)
 local result={}
 local beat=bar.d==8 and bar.n%3==0 and bar.n>3 and 18 or 48/bar.d
 local function divide(at,stop,pitches)
  local tie=false
  if bar.grid and bar.grid>0 and pitches and stop-at<=bar.grid*12+.001 then
   result[#result+1]={at=at,dur=bar.written and bar.written>0 and bar.written or bar.grid*12,p=pitches,group=floor(at/beat+.00001),tuplet=bar.tuplet}
   return
  end
  while at<stop-.00001 do
   local ternary=feel==0 and beats[floor(at/12)]
   ternary=ternary and ternary.early and ternary.late
   local limit=stop-at
   if not pitches and at%beat~=0 then limit=min(limit,beat-at%beat) end
   if at%beat~=0 and limit>beat-at%beat then limit=beat-at%beat end
   local dur=min(limit,3)
   for _,v in ipairs(ternary and {4} or {48,36,24,18,12,9,6,3}) do
    if v<=limit and (v<=beat or at%beat==0) then dur=v;break end
   end
   result[#result+1]={at=at,dur=dur,p=pitches,tie=tie,triplet=ternary,group=floor(at/beat)}
   at=at+dur;tie=true
  end
 end
 local cursor=0
 for i,g in ipairs(ordered) do
  local nextAt=ordered[i+1] and ordered[i+1].at or length
  divide(cursor,g.at)
  cursor=min(nextAt,g.finish)
  if not bar.grid and nextAt-cursor<=3 then cursor=nextAt end
  divide(g.at,cursor,g.pitches)
 end
 if cursor>0 then divide(cursor,length) end
 return result,length
end

return function(bars,notes,key,feel,width)
 local out={}
 local function add(kind,x,y,a,b)
  if #out<1000 then out[#out+1]={kind,round(x),round(y),round(a or 0),round(b or 0)} end
 end
 local function pitchNames(pitches)
  if #pitches==0 then return end
     -- Command 3 packs the original diatonic step and accidental before folding.
     local count=min(24,#pitches)
     local cols=count<=3 and count or count<=9 and 3 or 6
     local rows=math.ceil(count/cols)
     local size=({48,36,26,20})[rows]
     for k=1,count do
      local id=pitches[k]
      local step,d=spell(id//32,key)
      local col,row=(k-1)%cols,(k-1)//cols
      local cx=cols==2 and 700+400*col or 600+(col+.5)*600/cols
      local cy=(row+.5)*100/rows
      if k==24 and #pitches>24 then add(4,cx,cy,#pitches-23,size)
      else add((id%32)*65536+3,cx,cy,(step+7)*3+d+1,size) end
     end
 end
 local function line(x,y,w,h) add(0,x,y,w,h or 1) end
 local function glyph(code,x,y) add(code,x,y) end
 -- The arrow points to the sounding register relative to the written head.
 local function octaveMark(ch,x,oct)
  local color=ch*65536
  local dir=oct>0 and 1 or -1
  local y=dir==1 and 6 or 95
  add(color,x-8,y+(dir==1 and 0 or -12),2,13)
  for j=0,4 do add(color,x-8-j,y+dir*j,2+2*j,2) end
  add(color+1,x-2,dir==1 and 19 or 97,abs(oct),16)
 end
 -- Three complete Deck tiles for notation and three for pitch names.
 if bars[1].voicing then
  width=width//2
  line(width,8,1,84)
 end
 local sum,count=0,0
 for _,note in ipairs(notes) do
  if note[2]>bars[1].a and note[1]<bars[#bars].b then sum=sum+note[3];count=count+1 end
 end
 local bass=count>0 and sum/count<60
 local center=bass and 29 or 41 -- D3 / B4
 for j=0,4 do line(0,32+10*j,width) end
 glyph(bass and 0xe062 or 0xe050,5,bass and 42 or 62)
 local first=40
 for i=1,abs(key) do
  local offset=(key>0 and ({4,1,5,2,-1,3,0}) or ({0,3,-1,2,-2,1,-3}))[i]
  glyph(key>0 and 0xe262 or 0xe260,first,52-5*(offset-(bass and 2 or 0)))
  first=first+10
 end
 local progress={}
 local span=(width-first-2)/#bars
 for j,bar in ipairs(bars) do
  local left=first+(j-1)*span
  local meter=j==1 or bar.n~=bars[j-1].n or bar.d~=bars[j-1].d
  local start=left+(meter and 41 or 20)
  local room=span-(start-left)-9
  progress[j]={start,room}
  if not bar.voicing then
  add(1,left+3,15,bar.number,14)
  if meter then add(1,left+4,50,bar.n,20);add(1,left+4,70,bar.d,20) end
  line(left+span,32,1,41)
  end
  local events,length=rhythm(notes,bar,feel)
  if #events==0 and not bar.voicing then glyph(0xe4e3,start+room/2-6,42) end
  local accidental,beam={},nil
  for i,e in ipairs(events) do
   local x=start+room*e.at/length
   local v=e.dur
   if e.tuplet and e.tuplet>1 then
    if i==1 or events[i-1].group~=e.group then add(1,x,18,e.tuplet,13) end
    if not bar.written or bar.written<=0 then v=12*2^round(math.log(v/12,2)) end
   end
   local dotted=v==9 or v==18 or v==36
   if e.triplet and e.at%12==4 then add(1,x-3,23,3,13) end
   if not e.p then
    glyph(v>=48 and 0xe4e3 or v>=24 and 0xe4e4 or v>=12 and 0xe4e5 or v>=6 and 0xe4e6 or 0xe4e7,x-5,v>=48 and 42 or 52)
    if dotted then line(x+9,46,3,3) end
    beam=nil
   else
    local pitches={}
    for p in pairs(e.p) do pitches[#pitches+1]=p end
    table.sort(pitches)
    local high,low=100,0
    local lanes,layout,columns={}, {}, 0
    for _,id in ipairs(pitches) do
     local p,ch=id//32,id%32
     local step,d,sig=spell(p,key)
     local y,oct=52-(step-center)*5,0
     if bar.voicing then
      while y<32 do y=y+35;oct=oct+1 end
      while y>72 do y=y-35;oct=oct-1 end
     else
      while y<12 do y=y+35;add(1,x,12,8,11) end
      while y>92 do y=y-35;add(1,x,99,8,11) end
     end
     high=min(high,y);low=max(low,y)
     local lane=1
     while lanes[lane] do
      local fits=true
      for _,other in ipairs(lanes[lane]) do
       if abs(y-other.y)<10 or (bar.voicing and (oct~=0 or other.oct~=0)) then fits=false;break end
      end
      if fits then break end
      lane=lane+1
     end
     lanes[lane]=lanes[lane] or {}
     table.insert(lanes[lane],{y=y,oct=oct})
     columns=max(columns,lane)
     layout[id]={step,d,sig,y,oct,lane}
    end
    local positions={}
    if bar.voicing then
     -- Keep heads and accidentals within a single tile where possible.
     local leftEdge=first+16
     local anchors={}
     for tile=0,2 do
      local lo=max(leftEdge,tile*200+23)
      local hi=tile*200+174
      local slots=floor((hi-lo)/25)+1
      for k=1,slots do anchors[#anchors+1]=lo+(k-1)*(hi-lo)/max(1,slots-1) end
     end
     for j=1,columns do
      local target=(leftEdge+574)/2+(j-(columns+1)/2)*min(64,(574-leftEdge)/max(1,columns-1))
      if columns<=#anchors then
       local idx=round((j-.5)*#anchors/columns+.5)
       if columns>5 then target=anchors[idx] end
      end
      if target%200<23 then target=target+23-target%200 elseif target%200>174 then target=target+174-target%200 end
      positions[j]=target
     end
     pitchNames(pitches)
    end
    for _,id in ipairs(pitches) do
     local ch=id%32
     local step,d,sig,y,oct,lane=table.unpack(layout[id])
     local shift=(lane-1)*14
     if bar.voicing then
      local px=positions[lane]
      shift=px-x
      if oct~=0 then octaveMark(ch,px,oct) end
     end
     if (bar.voicing and sig or accidental[step] or sig)~=d then glyph(0xe261+d,x-18+shift,y);accidental[step]=d end
     for ly=22,y,-10 do line(x-9+shift,ly,19) end
     for ly=82,y,10 do line(x-9+shift,ly,19) end
     glyph(65536*ch+(v>=48 and 0xe0a2 or v>=24 and 0xe0a3 or 0xe0a4),x-6+shift,y)
     if ch>0 and (bar.voicing or lane>1 or #pitches==1) then
      add(65536*ch+1,x+shift+(bar.voicing and 8 or -5),bar.voicing and y+4 or (y<24 and y+20 or y-7),ch,10)
     end
     if dotted then line(x+9+shift,y-1-(y%10==2 and 5 or 0),3,3) end
     if e.tie or e.p[id] then
      local from=e.tie and start+room*events[i-1].at/length+4 or left+1
      add(2,from,y+5,x-4-from,6)
     end
    end
    local nextEvent=events[i+1]
    local join=v<9 and nextEvent and nextEvent.p and nextEvent.group==e.group and nextEvent.dur<9
    -- Pick a common beam height from the complete beat. Closely spaced
    -- ascending notes still need usable stem lengths.
    local top,bottom=high,low
    if join and not beam then
     local j=i+1
     while events[j] and events[j].group==e.group and events[j].p and events[j].dur<9 do
      for pitch in pairs(events[j].p) do
       local step=spell(pitch//32,key)
       local y=52-(step-center)*5
       while y<12 do y=y+35 end
       while y>92 do y=y-35 end
       top=min(top,y);bottom=max(bottom,y)
      end
      j=j+1
     end
    end
    local down=beam and beam.down or not beam and top+bottom<104
    local sx=x+(down and -6 or 5)
    local tip=beam and beam.tip or (down and min(95,bottom+29) or max(6,top-29))
    if v<48 and not bar.voicing then
     local root=down and high or low
     line(sx,min(root,tip),1,abs(root-tip)+1)
     if beam then line(beam.x,tip,sx-beam.x,4) end
     if v<=3 and (beam or join) then
      local y=tip+(down and -6 or 6)
      if beam and beam.sixteenth then line(beam.x,y,sx-beam.x,3)
      elseif not join or nextEvent.dur>3 then line(sx+(join and 0 or -8),y,8,3) end
     end
     if v<9 and not beam and not join then glyph((v<=3 and 0xe242 or 0xe240)+(down and 1 or 0),sx,tip) end
    end
    beam=join and {x=sx,tip=tip,down=down,sixteenth=v<=3} or nil
   end
  end
 end
 return out,progress
end
