on run argv
 set wanted to item 1 of argv
 set instrumentName to item 2 of argv
 tell application "System Events"
  if not UI elements enabled then return "ACCESSIBILITY_REQUIRED"
  set candidates to {}
  repeat with p in (application processes whose name contains "REAPER")
   repeat with w in windows of p
    try
     if (name of w as text) contains instrumentName then set end of candidates to w
    end try
   end repeat
  end repeat
  if (count of candidates) is not 1 then return "WINDOW_NOT_UNIQUE"
  set targetWindow to item 1 of candidates
  set matches to {}
  repeat with e in (entire contents of targetWindow)
   try
    if role of e is in {"AXButton", "AXRow", "AXCell"} then
     if (name of e as text) is wanted then set end of matches to e
    end if
   end try
  end repeat
  if (count of matches) is not 1 then return "PATCH_CONTROL_NOT_UNIQUE_OR_EXPOSED"
  perform action "AXPress" of item 1 of matches
  return "PRESS_ATTEMPTED"
 end tell
end run
