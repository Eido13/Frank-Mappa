# SSL UF8 Expression in Frank Mappa 5.7.7

This guide describes the tested Rea-Sixty setup for an SSL UF8 and SWAM ensemble. It assumes your UF8 layers and SWAM plug-in maps have already been configured.

## Control the whole ensemble

1. On the UF8, select **Layer 3** and its first MIDI CC page.
2. Move **fader 2**, labeled **Express**. It sends MIDI Expression (CC11) via REAPER’s virtual MIDI keyboard.
3. The armed Frank Mappa control track must accept that MIDI input and route MIDI to the SWAM destinations. In the tested setup, the same expression message reached all 16 SWAM instruments with REAPER stopped.

## Control one instrument

1. Select the SWAM instrument’s track in REAPER.
2. On the UF8, select **Layer 1**. Hold the physical **FINE** button, tap the physical **PLUGIN** button, then release **FINE**.
3. Move **fader 2**, labeled **Expr**, to adjust the selected instrument.
4. To return to ensemble control, use **FINE + PLUGIN** to exit Plug-in Mode, then select **Layer 3** and move **Express**.

## Browse individual controls

| Top soft key | Group | Typical controls |
| --- | --- | --- |
| 1 | Play | Vibrato, attack, portamento |
| 2 | Artic | Legato, mute selection, tremolo |
| 3 | Detail | Breath or bow noise, mute amount, release |
| 4 | Tone | Resonance and EQ |
| 5 | Advanced | Response, breath tracking, vibrato behavior |
| 6 | Model | Pipe or string model, gesture, section size |
| 7 | Room | Microphone position, distance, ambience |
| 8 | Pitch | Tuning, transpose, pitch bend |

Press **BANK left** for Bank A and **BANK right** for Bank B. Use the top soft keys to choose a group and the round encoders to adjust its displayed parameters. The fader assignments stay in place while browsing. Available controls vary with the instrument, play mode, and Rea-Sixty map. Some Room assignments did not respond in testing.

[Rea-Sixty Plug-in Mode manual](https://reasixty.com/manual/#uf8-plug-in-mode)
