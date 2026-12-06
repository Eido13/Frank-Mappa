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
4. Add **Frank Mappa 5.7.7** from the JSFX browser before an instrument. To enable native recording, MIDI export, instrument loading, and the in-FX manual button, run **Frank_Mappa_5.6.1_setup.lua** from the Action List in each REAPER session.
5. Use **Extensions → ReaPack → Synchronize packages** for updates. Reload open instances or restart REAPER after updating.

## Manual install

Unzip the release installation package. In REAPER, open **Options → Show REAPER resource path in explorer/finder**. Merge the archive’s **Effects**, **Scripts**, and **Data** directories into that resource path. Restart REAPER, then load `Scripts/Frank Mappa/MIDI/Frank_Mappa_5.6.1_setup.lua` in the Action List and run it. Use one installation method per REAPER resource directory.

## Samples from Hell

Load instruments to create six empty sampler decks, or choose **Create sample decks only** from the instrument browser. Existing deck tracks keep their samples and settings. On the Stream Deck + XL, open **Samples from Hell**. All three pages place **Play 1–6**, **Select 1–6**, and **Stop 1–6** in the same six columns. **Browse** opens the selected deck's sample picker, and **Master Stop** stops the whole bank. The red key in the bottom-right corner switches pages.

- **Page 1** puts Speed, Granular Pitch, Formant, Glitch, Chaos, and Drive on the six dials. **Deck FX Reset** restores those six values on the selected deck, and **Global FX Reset** restores them across the bank. Speed returns to 1x. **More FX** shows the additional sampler controls and dial banks. **Back to Tabs** restores the main FX dials.
- **Page 2** assigns one dial to each deck and includes master volume buttons.
- **Page 3** assigns one pan dial to each deck.

On macOS, the Stream Deck plugin installer is included under `Data/Frank-Mappa/StreamDeck` in the release ZIP and REAPER resource directory. Open it with Stream Deck software 7.6 or later to install the bundled profile. Reload the REAPER helper and select the **Frank Mappa 5.7.7** profile for the Stream Deck + XL after upgrading.

## Compatibility

The release targets REAPER 7 on Apple silicon macOS. Arturia and SWAM features require the corresponding separately installed instruments. The Arturia browser bridge uses macOS AppleScript. Existing sessions that point to a flat, manually installed JSFX path may require keeping the existing effect or migrating the instance. Save a project copy and check parameter automation when migrating.

[Owner’s manual](Data/Frank-Mappa/Owners-Manual.pdf)

[SSL UF8 Expression Quick Reference](docs/5.7.7-beta/UF8-Quick-Reference.md)

## Screenshots

These screenshots show the engine tabs in Frank Mappa 5.5.5.

![Looper](docs/screenshots/looper.png)
![Harmony](docs/screenshots/harmony.png)
![Ostinato](docs/screenshots/ostinato.png)
![Sequencer](docs/screenshots/sequencer.png)

[GitHub Issues](https://github.com/Eido13/Frank-Mappa/issues)

## 5.7.7 public beta

Samples from Hell includes Effects, Volume, and Pan pages for six sample decks.
Matrix Solo adds Together and Rotate. The Record tab exposes destination names
and arm states, along with protected punch and Printed and Live playback.
New Looper captures support positioned starts using saved seek anchors.
Complete performance recall across all engines and legacy loop seek backfill
remain outside the verified coverage. Windows, Linux, Intel Mac, and physical
Stream Deck operation have not been verified for this candidate.
