# Frank Mappa 5.7.3

- Load Instruments now fills six sampler slots without asking for a count. The old picker was reported to create two decks when one was selected, three when two were selected, and so on. Zero was untested. Missing deck slots start empty, existing deck tracks and settings are retained, and empty decks skip sampler audio processing.
- Stream Deck + XL Page 1 retains the sampler effect controls and dial banks. Page 2 aligns six deck selectors, individual stop keys, and dedicated volume dials. The master level scales the sampler output while preserving the deck balance.
- Both pages put the red MASTER STOP in the same position. It silences all sampler decks and echo tails while REAPER transport and the MIDI engines continue running.
- The Harmony transport label now reads AUTOMATION RECORD OFF or AUTOMATION RECORD ON.

- Browse / Relink remembers the last sample folder across decks and REAPER sessions.
