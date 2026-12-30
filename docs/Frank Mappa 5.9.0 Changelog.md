# Frank Mappa 5.9.0 Public Beta

## Start playing

- Run the setup action once per REAPER session. On first use it reports detected tools and offers **Play Now** in a separate project tab. Select a MIDI input on track one, or use the virtual MIDI keyboard. Play four short notes to hear Glass Keys, Warm Reed, Velvet Pad and Soft Pulse take turns through a shared room. Only Frank Mappa, ReaSynth and ReaVerbate are required. Save a copy for your own work.
- Open **Frank Mappa - Play Now.RPP** again from Data/Frank-Mappa, or run the Play Now action. Adding Frank Mappa to a track does not populate your project.
- In General, use **Load Instruments → System Check → Rescan** after REAPER detects new instruments. The report does not establish licensing. On-screen controls work without a hardware controller. Drag vertically to turn an encoder and click without dragging to press it.

## Build Matrix and Master Search

- Stop playback and monitor the MIDI source. Open **Load Instruments → Build Matrix** to see the 16 destinations. Select a free slot, browse by manufacturer or use Quickies. Add to Plan stages choices. Review the slot names before **Build Ensemble** creates tracks.
- **Master Search** is available from the manufacturer page and the plan. It lists installed instruments, available Tukan factory presets and named host presets learned as you confirm individual auditions. The index stays local. Plug-ins with private libraries may require their own browser. Your results depend on what is installed.
- Click Search and enter part of a name. Try “sax” or “pad”. Turn the first dial to audition a result, then press it to stage one sound. The fourth dial filters sound families inferred from names. Press it to clear the family filter. With the optional ReaImGui extension, Patch Finder also shows a scrollable list and a readiness indicator. The macOS version includes a Dictate entry point for system dictation.
- The per-instrument browser offers host presets by name or number, Go to #, and Native Browser. A preset number is a list position, not a MIDI Program Change. More Controls includes Capture Patch for labels. Back cancels the temporary audition. Finish or cancel before saving or switching projects. Patches on an existing track edits that instrument directly.
- SWAM auditions initialize exposed Expression controls after a short delay. Match AU or VST3 to the appropriate UF8 map. Imported maps and third-party software remain optional.

## Free instruments and mixing

- With ReaPack available, the first setup offers the [free Tukan Studios collection](https://github.com/TukanStudios/TUKAN_STUDIOS_PLUGINS). Accepting enables automatic installation of current and future packages from that repository. Review the transaction report and restart REAPER. You can decline and continue with stock sounds.
- Tukan → Search Sounds reads the locally installed preset lists. The test system had 223 named sounds across POLY 24, December Synth and WTFM Synth, plus POLY-G and Pads as default instruments. Flex Rack prefers Reason Rack when listed, then the four Tukan synths in that order, then ReaSynth. A listed but unlicensed instrument may need manual substitution.
- In a project copy, Mix Setup can group selected stereo tracks without paid console effects. With Tukan installed, this path adds a wet Red Lexikan S2 room with group sends at -24 dB and a bypassed Bus Comp S2 on each group. The optional paid console path uses The Analog Molecule Deluxe and The Hot Summer Plus. Start Fresh requires both and works on a separate project copy.

## Installation and testing

[Installation instructions](https://github.com/Eido13/Frank-Mappa#install-or-update) · [ReaPack repository](https://raw.githubusercontent.com/Eido13/Frank-Mappa/main/index.xml) · [Report an issue](https://github.com/Eido13/Frank-Mappa/issues)

Keep the existing registered filenames when upgrading. The macOS Stream Deck companion remains at 5.8.0. The illustrated owner’s manual includes practical exercises, controller workflows, optional equipment and substitutes, developer contacts, a linked index and the history of the Mapper.

Tested in REAPER 7.86 on Apple silicon macOS with ReaPack 1.2.6. Checks covered installation, upgrade settings, the demo, routing, Matrix staging, a Tukan patch recall, and MIDI playback through Harmony, Looper, Sequencer and Ostinato. Preset checks do not establish audio quality for every sound. Windows, Linux, Intel Mac, physical control surfaces, macOS voice input in the public dialog and every third-party library have not been verified for this build. Personal studio templates, licensed libraries and private patch catalogs are excluded.
