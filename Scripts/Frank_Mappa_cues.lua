local function seek_anchor(r,track,fx,time,playing)
 local env=r.GetFXEnvelope(track,fx,40,false)
 local fresh=not env
 env=env or r.GetFXEnvelope(track,fx,40,true)
 if not env then return false end
 if fresh and time>0 then
  r.DeleteEnvelopePointRange(env,-1,0.000001)
  r.InsertEnvelopePoint(env,0,0,1,0,false,true)
 end
 r.DeleteEnvelopePointRange(env,time-0.000001,time+0.000001)
 local ok=r.InsertEnvelopePoint(env,time,playing and time+1 or 0,1,0,false,true)
 r.Envelope_SortPoints(env)
 return ok
end

-- A short, named MIDI item keeps each momentary action movable on the timeline.
return function(r,project,track,time,kind,value,label,fx,anchor_only)
 time=math.max(0,time)
 if anchor_only then
  return not r.GetFXEnvelope(track,fx,40,false) or seek_anchor(r,track,fx,time,false)
 end
 local item=r.CreateNewMIDIItemInProj(track,time,time+0.1,false)
 if not item then return false end
 local take=r.GetActiveTake(item)
 local event=string.char(0x7d).."FM576"..string.char(kind,value)
 if not take or not r.MIDI_InsertTextSysexEvt(take,false,false,0,-1,event) then
  r.DeleteTrackMediaItem(track,item)
  return false
 end
 r.SetMediaItemInfo_Value(item,"I_MIXFLAG",1)
 r.SetMediaItemInfo_Value(item,"B_LOOPSRC",0)
 r.GetSetMediaItemTakeInfo_String(take,"P_NAME",label,true)
 r.MIDI_Sort(take)
 if kind==1 and fx and not seek_anchor(r,track,fx,time,value==1) then
  r.DeleteTrackMediaItem(track,item)
  return false
 end
 r.Undo_OnStateChangeEx2(project,label,-1,-1)
 r.UpdateArrange()
 return true
end
