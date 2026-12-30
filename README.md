# Frank Mappa 5.9.0 Public Beta

Try sounds before building an ensemble, browse unnamed presets by number and check what your setup supports. The optional Stream Deck companion stays at 5.8.0.

I’m Eido, a musician, artist and composer. Frank Mappa is my idea, and I designed how it works musically. ChatGPT wrote the code. I spend a lot of time at the keyboard playing and testing each build, reporting what goes wrong and working with ChatGPT to refine the next version.

I understand why people have concerns about AI, and I’m sorry if I gave the impression that I wrote the code myself. For me, having help turning a musical idea into a working instrument has been a godsend. ChatGPT helped me develop the software. When I sit down to play, I choose the harmony and play the music.

I designed Frank Mappa for live orchestration in REAPER. I wanted to play a phrase and hear it pass from flute to viola while a piano stays with me on every note. I decide how to voice each chord and which instruments play. Frank Mappa takes incoming MIDI from my controller or a recorded part and distributes the notes across the ensemble as I play.

Every tab has a **Manual** button. With the helper running, it opens the relevant section inside REAPER, even offline.

**Frank Mappa is under heavy development.** I’m still testing it, and known issues remain. I’d love to hear from anyone using it. Tell me what you played, what you expected and what you heard on the [REAPER forum](https://forum.cockos.com/showthread.php?t=313263) or in [GitHub Issues](https://github.com/Eido13/Frank-Mappa/issues).

I designed Frank Mappa specifically for SWAM instruments and hands-on performance. I recommend an [Elgato Stream Deck + XL](https://help.elgato.com/hc/en-us/articles/44835542537617-Elgato-Stream-Deck-XL-Technical-Specifications) and SSL controllers for the way I play. You can use other MIDI instruments in REAPER and learn the control grid with a mouse before moving to physical keys and dials.

## Setup checklist

- **First session** — REAPER, Frank Mappa, its included helper and a sound source. Try Tukan POLY 24 or the bundled ReaSynth. Use a recorded MIDI part or a MIDI controller.
- **My orchestral setup** — SWAM instruments, installed separately. Harmony voices a chord from a single note. The Sequencer plays patterns from held notes and the Looper lets you build parts in passes.
- **Hands-on control** — The optional macOS Stream Deck + XL companion follows the on-screen layout. For SSL UF8 control, install [Rea-Sixty](https://reasixty.com/install). For RME TotalMix FX, I also use [ORC](https://reasixty.com/orc).
- **SWAM mappings** — I’ve mapped all 39 instruments in my setup for both AU and VST3. Back up your own mappings first. In Rea-Sixty, open FX Learn and use Import for the matching file under Data/Frank-Mappa/UF8. Select the SWAM track and press Fine + Plug-in on UF8 Layer 1. These maps control the instruments. Use General → MIDI Controller for Frank Mappa’s Rea-Sixty input.
- **Optional Mix Setup** — For console processing, install [Doc Shadrach’s The Analog Molecule Deluxe and The Hot Summer Plus](https://ko-fi.com/docshadrach/shop) separately. The package includes the routing action. Physical controllers and individual map imports still need testing on this build.

## Play Now and Master Search

Run setup to open the optional four-player demo in a separate tab. Select a MIDI controller on the first track or use the virtual MIDI keyboard. Save a project copy. To replay it later, use the Play Now action or [open the example project](Data/Frank-Mappa/Frank%20Mappa%20-%20Play%20Now.RPP).

Stop transport. Choose **General → Load Instruments → Build Matrix** for a 16-slot plan. **Master Search** looks across installed instrument names, Tukan factory presets and named host sounds you have confirmed locally. Try “sax” or “pad”. Use dial one to audition and press it to stage. Dial four filters families. Build Ensemble creates the planned tracks. The optional ReaImGui extension adds the Patch Finder window. See the [full update notes](docs/Frank%20Mappa%205.9.0%20Changelog.md) for limitations and testing.

## Free Tukan setup

With ReaPack installed, accept the first-run offer to install Tukan Studios and enable automatic installation of future packages. Allow about 600 MB. For manual installation, import the [Tukan repository](https://raw.githubusercontent.com/TukanStudios/TUKAN_STUDIOS_PLUGINS/main/index2.xml) and select the packages yourself. Restart REAPER and rescan. Choose **Load Instruments → Tukan → Search Sounds**, try “pad” and select a result. For Flex Rack without Reason the order is POLY 24, December Synth, WTFM Synth, POLY-G, then ReaSynth. Pads is available separately.

When the paid console pair is absent, Mix Setup uses stereo buses. If installed, Red Lexikan S2 provides a wet hall return with group sends at -24 dB and Bus Comp S2 starts bypassed on the groups. Review the routing before applying.

## Try an instrument

On first run, check what REAPER detected. **General → Load Instruments → System Check → Rescan** refreshes the report after installing instruments. You can use the on-screen controls without a Stream Deck. Flex Rack selects Reason Rack when listed and uses Tukan when Reason is absent, then ReaSynth. If Reason is listed but unavailable to you, choose Cockos → ReaSynth directly.

Stop playback and monitor your Frank Mappa track. Choose a free start slot, manufacturer and instrument. Drag the first dial vertically to audition host presets. Click the dial without dragging to keep a sound, set Copies, then choose **Add to Plan → Build Ensemble**. Back cancels a temporary audition. Finish or cancel before saving or changing projects. **Patches** on an existing destination edits it directly.

If names are missing, use preset numbers. For plug-ins with no host presets, use **Native Browser** and type a label under **More Controls → Capture Patch**. See [the changes in 5.9.0](docs/Frank%20Mappa%205.9.0%20Changelog.md) and the manual’s last page for optional equipment and substitutions.

![Patch audition in the on-screen browser](docs/5.9.0-beta/browser.png)

## Mixing an older session

Save a backup. Stop playback and select only the top-level stereo audio or instrument tracks to group. Choose **General → Mix Setup** on screen or on the matching Stream Deck profile. You can also run **Frank_Mappa_Mix_Setup.lua** in REAPER’s Action List. Review the proposed group assignments before confirming.

- **Yes** keeps current effects, faders and pans. It sends the selected tracks through new group buses and a new 2 Buss, adding Doc’s processors when both are available. Without them, use native stereo routing. Use tracks with direct master output and no sends.
- With both processors installed, **No** chooses **Start Fresh**. Confirm the removal list to create a separate project copy in a new tab. The copy uses the same media. The action strips listed post-instrument effects and audio sends from selected sources, resets their faders, centers pans and suspends pan automation before adding the new mix routing. Save the result in the new tab after checking levels.
- **Cancel** leaves your mix alone. Existing master effects, unrelated tracks and old buses stay in place. Complex routing, unidentified effects and existing console setups may need manual review. Start monitoring at a low level.

![Frank Mappa Matrix with six decks](docs/5.8.0-beta/decks.png)

## What’s new since 5.7.7

- **New control grid and offline help.** Use the on-screen keys and six dials with a mouse. Click Manual on any tab for that topic. The illustrated owner’s manual is included.
- **Samples from Hell joins the Matrix.** Each of the six sample decks can take a turn alongside up to 16 instrument destinations. With the helper running, load a sound, choose Matrix as the keyboard target and select Decks with ENC MODE. Click a D1–D6 dial to include or remove that deck. Drag or scroll to change its volume. On the optional Stream Deck + XL, press or turn the corresponding dial.
- **Matrix Layers** lets you pin up to six instruments or decks. Pinned sounds follow every playable note while the other enabled destinations take turns. Choose Matrix Layers, browse with a dial and press to pin.
- **Playable samples.** Record or load a WAV, trim it and use it as a one-shot or a pitched keyboard instrument. Set its root note and range, then save the instrument with its audio.
- **Sequencer rhythm.** Choose which beats sound, add rests to individual steps and adjust the probability of a note playing.

## Install or update

1. Install [ReaPack](https://reapack.com/), restart REAPER and choose **Extensions → ReaPack → Import repositories**. Paste the address below.

   `https://raw.githubusercontent.com/Eido13/Frank-Mappa/main/index.xml`

2. In **Browse packages**, find Frank Mappa, select Install and Apply. For an existing install, synchronize packages. Restart REAPER after updating.
3. Run **Frank_Mappa_5.6.1_setup.lua** from the Action List once per session. The filename preserves existing shortcuts. Look for **Helper Connected** when the FX is open.
4. On a blank track, add **Frank Mappa 5.9.0** followed by **ReaSynth**. Start at low volume. Draw a few notes in a MIDI item and play it, or arm the track and monitor a MIDI input. Frank Mappa sends MIDI. ReaSynth makes the sound.

For a manual install, extract the installation ZIP and merge **Effects**, **Scripts** and **Data** into the directory shown by **Options → Show REAPER resource path**. Restart REAPER. In the Action List choose **New action → Load ReaScript** and select `Scripts/Frank Mappa/MIDI/Frank_Mappa_5.6.1_setup.lua`. Use one installation method per resource folder.

The [illustrated owner’s manual](Data/Frank-Mappa/Owners-Manual.pdf) is also installed locally. **Manual** opens a scrollable topic. **Topics** lists all sections and **Full PDF** opens the illustrated guide.

For the optional macOS Stream Deck + XL companion, open `Data/Frank-Mappa/StreamDeck/Frank_Mappa_5.8.0.streamDeckPlugin` and select its matching profile. Supply your own samples and third-party instruments. The UF8 folder contains individual SWAM maps.

## Beta limitations

Work on a project copy. Channel Lock is reserved in this build. Check legacy scenes, envelopes and sounds after upgrading. Full performance recall at arbitrary transport positions remains in testing. Protect, Overdub and Touch Replace have different effects on existing material. Check recording destinations and punch boundaries before committing a pass.

The current test platform is Apple silicon macOS with REAPER 7.86 and ReaPack 1.2.6. Intel Mac, Windows, Linux and physical control surfaces are unverified for this build.

## Thanks

Two people whose work inspires me are [Frank Acklin](https://reasixty.com/about) and [Doc Shadrach](https://ko-fi.com/docshadrach/shop). Frank’s [Rea-Sixty](https://reasixty.com/install) and [ORC for RME TotalMix FX](https://reasixty.com/orc), along with Doc’s [The Hot Summer Plus and The Analog Molecule Deluxe](https://ko-fi.com/docshadrach/shop), are essential parts of my own setup. Thanks to both of you for making them.


[REAPER forum](https://forum.cockos.com/showthread.php?t=313263) · [GitHub Issues](https://github.com/Eido13/Frank-Mappa/issues)

ReaPack import URL

`https://raw.githubusercontent.com/Eido13/Frank-Mappa/main/index.xml`
