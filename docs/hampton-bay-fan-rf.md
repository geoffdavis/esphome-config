# Hampton Bay fan RF (TX052 handheld)

The carport fan's handheld remote, TX052 (FCC ID A25-TX052, DawnSun
Electronic Technology, granted 2024-08-04; label code DD50984). No DIP
switches: the fan learned the remote's ID when it was paired. Node:
`carport-fan-rf.yaml`, package `common/hampton-bay-fan-433.yaml`.

## Signal

Captured with an RTL-SDR on 2026-12-19 (`rtl_433 -f 433.92M -s 1024k -A`),
three rounds covering every button, the light button three times running.

- 433.92 MHz OOK (measured about 19 kHz low). Fixed codes: repeat presses
  send identical frames. No rolling code, no checksum.
- A press sends 7-11 identical frames, about 10 ms of silence between them.
- A frame is one ~380 us lead pulse, then 24 bits MSB first, each a gap then
  a pulse:
  - 1 = 380 us gap + 760 us pulse
  - 0 = 760 us gap + 380 us pulse

  so every bit cell is ~1140 us and a frame ~28 ms.
- The first 16 bits are the remote's ID, `D5D2` for the carport remote; the
  last 8 the button.

## Buttons

| Button | Code | Button | Code |
| --- | --- | --- | --- |
| Fan on/off | `F5` | Light on/off | `E4` |
| Speed + | `FD` | Light + | `E3` |
| Speed - | `FC` | Light - | `E2` |
| Breeze | `CF` | Color temp | `B4` |
| 2 h timer | `DE` | Summer | `F1` |
| 4 h timer | `DD` | Winter | `F0` |
| 8 h timer | `DC` | All on/off | `65` |

A full frame is the ID and the code, e.g. light on/off = `0xD5D2E4`.

## The fan

Six speeds. Every button but Summer/Winter is a toggle or a step, and the
fan never reports back, so the node keeps its own idea of the fan's state,
updated by what it sends and what it hears from the handheld.

Still to verify at the fan (the package marks each as "Assumed"): the fan
comes back at its last speed when turned on; Speed +/- do nothing while
it's off; All on/off turns everything off if anything is on, else both on;
a timer turns off the fan only.
