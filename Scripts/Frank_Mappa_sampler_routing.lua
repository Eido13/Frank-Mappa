return function(r, find_source, find_decks)
  local effect="Frank_Mappa_Keyboard_Target.jsfx"
  local matrix_flags=(15<<14)|(15<<22)
  local sampler_flags=(16<<14)|(1<<22)

  local function router(track)
    if not track or not r.ValidatePtr2(0,track,"MediaTrack*") then return end
    for fx=0,r.TrackFX_GetCount(track)-1 do
      local _,ident=r.TrackFX_GetNamedConfigParm(track,fx,"fx_ident")
      if ident and ident:find(effect,1,true) then return fx end
    end
  end

  local function is_sampler_send(track,index)
    local flags=math.floor(r.GetTrackSendInfo_Value(track,0,index,"I_MIDIFLAGS"))
    if (flags~=sampler_flags and flags~=matrix_flags) or r.GetTrackSendInfo_Value(track,0,index,"I_SRCCHAN")~=-1 then return false end
    local destination=r.GetTrackSendInfo_Value(track,0,index,"P_DESTTRACK")
    if not destination then return false end
    local _,tag=r.GetSetMediaTrackInfo_String(destination,"P_EXT:FrankMappaSampleDeck","",false)
    local deck=tonumber(tag)
    return deck and deck>=1 and deck<=6 and deck%1==0
  end

  local target_param=67

  local function integrated(track,index)
    if not index then return false end
    local ok,name=r.TrackFX_GetParamName(track,index,target_param,"")
    return ok and name=="Keyboard target"
  end

  local function migrate(track,index,legacy)
    if not legacy or r.GetPlayState()~=0 then return false end
    local before=r.TrackFX_GetParam(track,index,target_param)
    local enabled=r.TrackFX_GetEnabled(track,legacy) and not r.TrackFX_GetOffline(track,legacy)
    local value=enabled and r.TrackFX_GetParam(track,legacy,0)>=0.5 and 1 or 0
    local project=r.EnumProjects(-1,"")
    r.Undo_BeginBlock2(project)
    local copied=r.TrackFX_SetParam(track,index,target_param,value)
    local removed=copied and r.TrackFX_Delete(track,legacy)
    if copied and not removed then r.TrackFX_SetParam(track,index,target_param,before) end
    r.Undo_EndBlock2(project,"Frank Mappa: integrate keyboard routing",-1)
    if removed then r.MarkProjectDirty(project) end
    return removed
  end

  local function set_target(matrix)
    local wanted=matrix and matrix_flags or sampler_flags
    local found,source,mappa_fx=pcall(find_source)
    if not found or not source then return "Use one active Frank Mappa instrument before switching the keyboard target." end
    if not integrated(source,mappa_fx) then return "Reload Frank Mappa before switching the keyboard target." end
    local legacy=router(source)
    if legacy then
      if not migrate(source,mappa_fx,legacy) then return "Stop transport to update the keyboard routing." end
      if legacy<mappa_fx then mappa_fx=mappa_fx-1 end
    end
    if not matrix and r.TrackFX_GetParam(source,mappa_fx,target_param)>=0.5 then
      if not r.TrackFX_SetParam(source,mappa_fx,target_param,0) then return "Could not return the keyboard to Matrix." end
      r.MarkProjectDirty(r.EnumProjects(-1,""))
      return
    end

    local bank,duplicates=find_decks()
    if next(duplicates) then return "Resolve duplicate deck tracks before routing keyboard MIDI." end
    if not next(bank) then return "Create or enable at least one Samples from Hell deck first." end

    local rewrites,receivers,missing={},{},{}
    for send=0,r.GetTrackNumSends(source,0)-1 do
      local flags=math.floor(r.GetTrackSendInfo_Value(source,0,send,"I_MIDIFLAGS"))
      local bus=(flags>>14)&255
      local dest_bus=(flags>>22)&255
      local source_chan=flags&31
      if is_sampler_send(source,send) then
        if flags==wanted then receivers[r.GetTrackSendInfo_Value(source,0,send,"P_DESTTRACK")]=true end
      elseif source_chan~=31 and (bus==0 or bus==15 or bus==16) then
        local standard=flags==(source_chan|32) and source_chan>=1 and source_chan<=16
          and bus==0 and dest_bus==0 and r.GetTrackSendInfo_Value(source,0,send,"I_SRCCHAN")==-1
        if not standard then
          return "A custom MIDI send on the Frank Mappa track uses all buses or buses 15–16. No routing was changed."
        end
        rewrites[#rewrites+1]={send=send,flags=flags}
      end
    end
    for _,deck in pairs(bank) do
      local ok,name=r.TrackFX_GetParamName(deck.track,deck.fx,45,"")
      if not ok or name~="Keyboard enabled" then return "Reload the Samples from Hell deck FX before enabling keyboard input." end
      if not receivers[deck.track] then missing[#missing+1]=deck.track end
    end
    local needs_setup= #rewrites>0 or #missing>0
    if needs_setup and r.GetPlayState()~=0 then return "Stop transport for the first keyboard routing setup." end

    local project=r.EnumProjects(-1,"")
    local created={}
    if needs_setup then r.Undo_BeginBlock2(project) end
    local applied=0
    local ok=xpcall(function()
      for _,entry in ipairs(rewrites) do
        assert(r.SetTrackSendInfo_Value(source,0,entry.send,"I_MIDIFLAGS",entry.flags|(1<<14)))
        applied=applied+1
      end
      for _,track in ipairs(missing) do
        local send=r.CreateTrackSend(source,track)
        assert(send>=0)
        created[#created+1]=send
        assert(r.SetTrackSendInfo_Value(source,0,send,"I_SRCCHAN",-1))
        assert(r.SetTrackSendInfo_Value(source,0,send,"I_MIDIFLAGS",wanted))
      end
      if not matrix then assert(r.TrackFX_SetParam(source,mappa_fx,target_param,1)) end
    end,debug.traceback)
    if not ok then
      for i=#created,1,-1 do r.RemoveTrackSend(source,0,created[i]) end
      for i=applied,1,-1 do
        local entry=rewrites[i]
        r.SetTrackSendInfo_Value(source,0,entry.send,"I_MIDIFLAGS",entry.flags)
      end
    end
    if needs_setup then r.Undo_EndBlock2(project,"Frank Mappa: keyboard routing",-1) end
    if not ok then return "REAPER rejected the sampler routing. The new sends were rolled back." end
    r.MarkProjectDirty(project)
  end

  local function mode(source,index)
    local legacy=router(source)
    if integrated(source,index) then
      if legacy and migrate(source,index,legacy) then
        if legacy<index then index=index-1 end
        legacy=nil
      end
      if not legacy then return r.TrackFX_GetParam(source,index,target_param)>=0.5 and 1 or 0 end
    end
    return legacy and r.TrackFX_GetEnabled(source,legacy) and not r.TrackFX_GetOffline(source,legacy)
      and r.TrackFX_GetParam(source,legacy,0)>=0.5 and 1 or 0
  end

  local function installed(source)
    if router(source) then return true end
    for send=0,r.GetTrackNumSends(source,0)-1 do
      if is_sampler_send(source,send) then return true end
    end
    return false
  end

  return {matrix=function() return set_target(true) end,toggle=set_target,mode=mode,installed=installed,is_sampler_send=is_sampler_send}
end
