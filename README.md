# Frank Mappa

Frank Mappa is a MIDI performance JSFX for REAPER. It routes a keyboard or MIDI track to an ensemble and turns a played line into chords, repeating figures, and layered loops. Put a MIDI instrument after it in the FX chain or route its output to instrument tracks.

- **Looper** records and overdubs MIDI, with REAPER sync, undo, redo, speed, reverse, and MIDI export.
- **Harmony** builds voiced chords from single notes and can spread voices across MIDI channels.
- **Ostinato** generates repeating accompaniment in several meters and subdivisions.
- **Sequencer** creates timed figures from held notes, with an optional key and scale.

## Install with ReaPack

1. Install [ReaPack](https://reapack.com/) for your REAPER build and restart REAPER.
2. In REAPER, choose **Extensions → ReaPack → Import repositories** and paste this URL:

   `https://raw.githubusercontent.com/Eido13/Frank-Mappa/main/index.xml`
3. Open **Extensions → ReaPack → Browse packages**, search for **Frank Mappa**, mark it for installation, and click **Apply**.
4. Add **Frank Mappa 5.6.4** from the JSFX browser before an instrument. To enable native recording, MIDI export, instrument loading, and the in-FX manual button, run **Frank_Mappa_5.6.1_setup.lua** from the Action List in each REAPER session.
5. Use **Extensions → ReaPack → Synchronize packages** for updates. Reload open instances or restart REAPER after updating.

## Manual install

Unzip the release installation package. In REAPER, open **Options → Show REAPER resource path in explorer/finder**. Merge the archive’s **Effects**, **Scripts**, and **Data** directories into that resource path. Restart REAPER, then load `Scripts/Frank Mappa/MIDI/Frank_Mappa_5.6.1_setup.lua` in the Action List and run it. Use one installation method per REAPER resource directory.

## Compatibility

The release targets REAPER 7 on Apple silicon macOS. Arturia and SWAM features require the corresponding separately installed instruments. The Arturia browser bridge uses macOS AppleScript. Existing sessions that point to a flat, manually installed JSFX path may require keeping the existing effect or migrating the instance. Save a project copy and check parameter automation when migrating.

[Owner’s manual](Data/Frank-Mappa/Owners-Manual.pdf)

## Screenshots

These screenshots show the engine tabs in Frank Mappa 5.5.5.

![Looper](docs/screenshots/looper.png)
![Harmony](docs/screenshots/harmony.png)
![Ostinato](docs/screenshots/ostinato.png)
![Sequencer](docs/screenshots/sequencer.png)
