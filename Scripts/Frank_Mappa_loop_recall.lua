-- Save Looper and scene seek checkpoints as host automation.
return function(r,project,track,time,revision,checkpoint)
 local name="Frank_Mappa_Loop_Recall.jsfx"
 local recall,engine
 for index=0,r.TrackFX_GetCount(track)-1 do
  local _,ident=r.TrackFX_GetNamedConfigParm(track,index,"fx_ident")
  local file=(ident or ""):match("[^/\\]+$")
  if file==name then recall=index end
  if file=="Frank_Mappa_5.6.1.jsfx" then engine=index end
 end
 if not engine then return false end
 if not recall then
  if revision==0 and not checkpoint.scene then return true end
  local previous_chain=r.TrackFX_GetChainVisible(track)
  local main_floating=r.TrackFX_GetFloatingWindow(track,engine)~=nil
  recall=r.TrackFX_AddByName(track,"JS: "..name,false,-1000-engine)
  if recall<0 then return false end
  -- Host insertion may select the companion or open a new FX window.
  if r.TrackFX_GetFloatingWindow(track,recall) then r.TrackFX_Show(track,recall,2) end
  local current_chain=r.TrackFX_GetChainVisible(track)
  if previous_chain>=0 then
   local previous_index=previous_chain+(previous_chain>=recall and 1 or 0)
   if current_chain~=previous_index then r.TrackFX_SetNamedConfigParm(track,0,"chain_sel",tostring(previous_index)) end
  elseif previous_chain==-1 and current_chain~=-1 then
   r.TrackFX_Show(track,recall,0)
  elseif previous_chain==-2 and current_chain==recall then
   r.TrackFX_SetNamedConfigParm(track,0,"chain_sel",tostring(engine+1))
  end
  if main_floating then r.TrackFX_Show(track,engine+1,3) end
 elseif recall>=engine then
  return false
 end
 local values={revision,checkpoint.qn,checkpoint.phase,checkpoint.rate}
 local first=0
 if checkpoint.scene then values={revision,checkpoint.qn}; first=4 end
 if checkpoint.mapping then values={revision,checkpoint.qn}; first=6 end
 for i,value in ipairs(values) do
  local parm=first+i-1
  local env=r.GetFXEnvelope(track,recall,parm,false)
  local fresh=not env
  env=env or r.GetFXEnvelope(track,recall,parm,true)
  if not env then return false end
  if fresh and time>0 then
   local default=i==4 and 1 or 0
   r.DeleteEnvelopePointRange(env,-1,0.000001)
   if not r.InsertEnvelopePoint(env,0,default,1,0,false,true) then return false end
  end
  local point=r.GetEnvelopePointByTime(env,time+0.0000001)
  local ok,at=r.GetEnvelopePoint(env,point)
  if ok and math.abs(time-at)<0.0000001 then
   if not r.SetEnvelopePoint(env,point,time,value,1,0,false,true) then return false end
  elseif not r.InsertEnvelopePoint(env,time,value,1,0,false,true) then
   return false
  end
  r.Envelope_SortPoints(env)
 end
 r.Undo_OnStateChangeEx2(project,"Mappa performance seek anchor",-1,-1)
 return true
end
