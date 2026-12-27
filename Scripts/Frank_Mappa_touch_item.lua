-- A loop-enabled clip is safe when all its visible content is in the first source cycle.
return function(r, item, take)
 if r.GetMediaItemInfo_Value(item,"B_LOOPSRC")==0 then return true end
 local first=r.GetMediaItemInfo_Value(item,"D_POSITION")
 local last=first+r.GetMediaItemInfo_Value(item,"D_LENGTH")
 local length,is_qn=r.GetMediaSourceLength(r.GetMediaItemTake_Source(take))
 local origin=r.MIDI_GetProjTimeFromPPQPos(take,0)
 if not is_qn or length<=0 or origin>first+0.00001 then return false end
 local origin_qn=r.MIDI_GetProjQNFromPPQPos(take,0)
 local project=r.EnumProjects(-1,"")
 return r.TimeMap2_timeToQN(project,last)<=origin_qn+length+0.00001
end
