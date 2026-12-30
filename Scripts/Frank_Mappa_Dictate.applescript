use framework "AppKit"
use scripting additions
on run argv
 set outputFile to POSIX file (item 1 of argv)
 set resultText to ""
 try
  current application's NSApplication's sharedApplication()'s activateIgnoringOtherApps:true
  set resultText to text returned of (display dialog "Type a sound name or use macOS Dictation." default answer "" with title "Frank Mappa - Master Search" buttons {"Cancel", "Search"} default button "Search" giving up after 115)
 end try
 set handle to open for access outputFile with write permission
 try
  set eof handle to 0
  write (resultText & linefeed) to handle as «class utf8»
 end try
 close access handle
end run
