-- Share one capture policy across the control FX and the six decks.
return function(r)
 local ghost={active=false,pass=0}
 local project,previous,clock,interrupted
 local lanes={}
 function ghost.tick()
  local active=r.EnumProjects(-1,"")
  local state=r.GetPlayState()
  if active~=project or state==0 then
   project=active
   previous,interrupted=nil,false
   lanes={}
  end
  local now=r.time_precise()
  local position=r.GetPlayPosition2()
  if state==1 then
   if not previous then ghost.pass=ghost.pass+1 end
   if previous and (position<previous-0.005 or position-previous>math.max(0.25,(now-clock)*4)) then
    interrupted=true
   end
   previous,clock=position,now
  elseif previous then
   interrupted=true
  end
  ghost.interrupted=interrupted
 end
 function ghost.disarm()
  ghost.active=false
  r.gmem_write(1000742,0)
 end

 function ghost.arm()
  ghost.active=true
  r.gmem_write(1000742,1)
 end

 function ghost.can_write(track,fx,parameter,system_lane)
  if not ghost.active or ghost.interrupted or r.GetPlayState()~=1 or project~=r.EnumProjects(-1,"")
    or r.GetTrackAutomationMode(track)>1 or r.GetGlobalAutomationOverride()>1 then return false end
  local key=r.TrackFX_GetFXGUID(track,fx)..":"..parameter
  local current=r.GetFXEnvelope(track,fx,parameter,false)
  if lanes[key]==nil then lanes[key]=not current end
  return not current and lanes[key]==true or not system_lane and current and lanes[key]==current
 end

 function ghost.own(track,fx,parameter,envelope)
  local key=r.TrackFX_GetFXGUID(track,fx)..":"..parameter
  lanes[key]=envelope
 end
 return ghost
end
