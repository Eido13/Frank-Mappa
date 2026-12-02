# Frank Mappa 5.7.1

- Samples from Hell continuously wraps the selected range, including the entire file. The old deck clamped the playback cursor to the last integer frame on every sample. Below one source frame per output frame, the cursor stalled before the end condition. The deck now keeps the fractional cursor and bounds interpolation separately. Larger Wrap regions crossfade the join, and Ping Pong reflects overshoot.
- The waveform's Play and Direction controls show Playing/Stopped and Forward/Reverse. The deck sends automation notifications to the slider that actually changed.
- Stream Deck + XL uses six relative dials per page. General is followed by Matrix. The existing mixer automation remains on the six Matrix dials.
- Each sample deck keeps its own playback state. Use REAPER's Record Output (stereo) workflow to capture the processed signal. Sample browsing opens at the active project's configured media folder, or its last valid sample path within that folder.

## Dials, left to right

| Page | 1 | 2 | 3 | 4 | 5 | 6 |
| --- | --- | --- | --- | --- | --- | --- |
| General | Notes per instrument | Trigger | Order | Performance mode | Split note | Generated dynamics |
| Matrix | Solo | Sequencer | Ostinato | Looper | Hold | Master |
| Harmony | Voices | Harmony type | Routing | Direction | Inversion | Chord voice cap |
| Sequencer | Division | Rhythm | Pattern | Gate | Tuplet notes | Tuplet time |
| Ostinato | Pattern | Progression | Key | Progression bars | Speed | Latch |
| Looper | Measures | Meter top | Meter unit | Quantize grid | Quantize strength | Speed |
| Mapping | Map mode | Map channel | Low note | High note | Low velocity | High velocity |
| Scenes | Scene bank | Recall CC | Next scene CC | Entry channel | Entry program | Entry CC value |
| Control | CC transform | CC channel | Source CC | Target CC | Output minimum | Output maximum |
| Samples from Hell · Main | Speed in octaves | Grain pitch | Formant filter | Granular mix | Chaos | Deck volume |
| Samples from Hell · Grain | Start | End | Grain size | Scatter | Density | Glitch |
| Samples from Hell · FX | Bit depth | Rate reduction | Ring modulation | Drive | Stereo width | Echo |
| Samples from Hell · Motion | Position LFO | LFO rate | Sync beats | Slices | Spectral brightness | Effect morph |
| Samples from Hell · Tone | Frequency shift | Resonance | Resonator frequency | Pan | Stereo width | Deck volume |

Turn the sample dials after selecting a deck. The Dials button advances the sample bank. On Scenes, entry channel, program, and CC value edit the current scene's existing MIDI entry settings. Use the REAPER Control page to choose the scene or set its entry CC number. Tuplet controls apply in Tuplet rhythm, quantize settings apply when Looper quantize is enabled, and mapping and CC values apply in their respective enabled modes.

To reorder a page's six dials, put a JSON object in `Data/FrankMappa561/dial-order.json` under the REAPER resource path and restart Stream Deck. Use the page name and a permutation of 1–6, for example `{"Harmony":[2,1,3,4,5,6],"Samples Main":[1,2,3,4,6,5]}`. The sample bank names are Samples Main, Samples Grain, Samples FX, Samples Motion, and Samples Tone. Matrix always uses its fixed order.

## Installation and media

For a manual macOS installation, unzip the ReaperPkg and run **Install Frank Mappa 5.7.1.command**, then restart REAPER. The Stream Deck installer may prompt to install or update the companion and its + XL profile. Stream Deck 7.6 or later is required. The existing REAPER FX and script filenames still contain 5.6.1 to preserve project references, registered actions and existing automation. The product version displayed in REAPER and Stream Deck is 5.7.1.

Choose zero to six decks in Load Instruments. Stop REAPER's transport before loading or replacing audio. A deck reads mono or stereo files that the host's JSFX audio reader can decode and leaves the source file in place. REAPER Media Explorer supports additional formats, and the browser filter does not guarantee deck decoding. Convert unsupported files to PCM WAV. The limit is 3,932,160 interleaved sample values per deck, about 41 seconds of stereo or 82 seconds of mono at 48 kHz. Export a shorter excerpt for longer sources. A saved project remembers its sample file path and boundaries and reopens with sample playback stopped.

## Verification on macOS

Tested in REAPER 7.86 on Apple silicon with generated audio. PCM WAV at 22.05, 44.1 and 48 kHz and stereo FLAC loaded successfully. The tested little-endian AIFF encoding, three-channel WAV and an over-limit WAV were rejected. A failed replacement preserved the current sample.

Full-file Wrap, partial Wrap, reverse at −6 octaves, forward at +4 octaves, live direction and boundary changes, changing Wrap to One Shot, six simultaneous decks, and independent Stop passed. The native stereo output workflow produced a non-silent two-channel WAV. The saved project reopened with the assigned sample and waveform boundaries, and the deck resumed when Play was pressed. The sample control smoke test confirmed parameter readback and finite audio output during changes. It did not assess every effect's audible character or certify click-free joins.

All six dials on each of the nine main pages were exercised through the Lua and JSFX bridge. A mock Stream Deck connection exercised page and deck transitions, sample-bank rotations, labels and values. Physical dial feel and profile import on the hardware, a clean ReaPack install and in-place ReaPack update, and other platforms remain unverified.
