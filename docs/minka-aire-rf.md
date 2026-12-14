# Minka Aire ceiling fans over RF (CC1101)

Three Minka Aire fans have wall-box RF controls: Den and East Bedroom (older
style: High/Med/Low/Off, Reverse, one Light toggle) and West Bedroom (newer
ring style: speeds in a ring, Reverse, Light On and Light Off). An ESP32 with
a CC1101 sends their codes and hears the wall controls, so HA can drive the
fans and see presses at the wall.

| File | What it is |
| --- | --- |
| `common/minka-rf-radio.yaml` | CC1101, transmitter, receiver, frame decoder, `minka_send` |
| `common/minka-fan-classic.yaml` | One fan on the older control (fan, light, reverse, wall event) |
| `common/minka-fan-ring.yaml` | One fan on the ring control |
| `den-fan-rf.yaml` | Den node: the Den fan |
| `bedroom-fans-rf.yaml` | Node between the bedrooms: East and West fans |

## The signal

Captured 2026-12-10 with an RTL-SDR on a Mac:

```bash
nix run nixpkgs#rtl_433 -- -f 303.9M -s 1024k -A -S unknown
```

- OOK. Older controls ≈ 303.85 MHz, the ring control ≈ 303.65 MHz (offsets
  from `rtl_433`'s 303.9 MHz centre: −46 kHz and −245 kHz).
- 13 bits per frame, MSB first, ≈ 983 µs per bit: `0` = ~300 µs high then
  ~680 µs low, `1` = ~630 µs high then ~360 µs low. No sync pulse.
- Frames repeat every ~12 ms while a button is held; on release a control
  sends a few frames with the command bits all 0.
- Fixed codes (no rolling code), so replaying them works.
- Frame = 7-bit address (the DIP switches in the control and the fan's
  receiver) + 6-bit command. Each room has its own address.
- The older controls (Den, East: UC-9051) have 4 DIP switches. Den reads
  `1111` → `0111110`, East `1101` → `0111010` (checked 2026-12-11). Both
  fit switches 1–4 = frame bits 2–5 in order, on = 1, with `01` before them
  and `0` after; that's from two settings, not a full mapping. The firmware
  takes the address as heard, so it doesn't depend on it.

A Broadlink RM Pro+ can't do these: it's 315/433 MHz only, and its sweep
finds the signal but never learns a code.

## Codes

### Den — older control, address `0111110`

| Button | Frame | Hex |
| --- | --- | --- |
| Fan High | `0111110 100000` | `0x0FA0` |
| Fan Medium | `0111110 010000` | `0x0F90` |
| Fan Low | `0111110 001000` | `0x0F88` |
| Fan Off | `0111110 000010` | `0x0F82` |
| Light toggle | `0111110 000001` | `0x0F81` |
| Fan Reverse | `0111110 000100` | `0x0F84` |

### East Bedroom — older control, address `0111010`

Same commands as the Den; the address differs in one bit.

| Button | Frame | Hex |
| --- | --- | --- |
| Fan High | `0111010 100000` | `0x0EA0` |
| Fan Medium | `0111010 010000` | `0x0E90` |
| Fan Low | `0111010 001000` | `0x0E88` |
| Fan Off | `0111010 000010` | `0x0E82` |
| Light toggle | `0111010 000001` | `0x0E81` |
| Fan Reverse | `0111010 000100` | `0x0E84` |

On both older controls a tap on Light toggles it; holding Light cycles the
brightness up to full, down to dim and back up, for as long as it's held.
A hold with the light off turns it on first (tested on the Den), so a hold
always leaves the light on.

### West Bedroom — ring control (UC9040T), address `01111111`

An 8-bit address from 8 DIP switches, then a 5-bit command (not one bit per
button). The switches read `11111110` (1–8, checked 2026-12-11) and the
frame sends them 8 first, on = 1, so the address is `01111111`. Release is
command 0 (`0x0FE0`).

| Button | Frame | Hex |
| --- | --- | --- |
| Fan High | `01111111 01000` | `0x0FE8` |
| Fan Medium | `01111111 00100` | `0x0FE4` |
| Fan Low | `01111111 00010` | `0x0FE2` |
| Fan Off | `01111111 01010` | `0x0FEA` |
| Fan Reverse | `01111111 00001` | `0x0FE1` |
| Light On | `01111111 00101` | `0x0FE5` |
| Light Off | `01111111 01001` | `0x0FE9` |

Light On and Light Off were confirmed on 2026-12-11, both tapped and held.
A held button keeps repeating the same code, and release sends `0x0FE0`.
Dimming has no code of its own: the fan's receiver times how long a code
keeps arriving. A tap on Light On turns the light on at its last brightness
and a tap on Light Off turns it off; holding Light On brightens and holding
Light Off dims. The firmware exposes an on/off light that sends a tap, so
HA's on keeps whatever brightness was last set, plus **West Bedroom Fan
Light Brighten** and **Dim** buttons that hold the code for ~1 s (44
frames). The fan never reports brightness, so they step it rather than set
it; tune the 44 in `common/minka-fan-ring.yaml` at bring-up.

## How the firmware behaves

- **State is assumed.** The fans never report back, so HA shows what the node
  last sent or heard. A press the node misses leaves HA wrong until the next
  one. To bring them back in line:
  - **Fan speed, West light:** press the right button at the wall, or press
    `<Room> Fan Resend` in HA, which sends the speed (and West's light) as HA
    shows them even if nothing changed. (Setting HA to the state it already
    shows sends nothing.)
  - **Den and East light:** it only toggles, so if HA has it the wrong way
    round, every press, wall or HA, flips both and they stay opposite.
    Press `<Room> Fan Light Out of Sync`, which flips HA's state without
    sending anything.
- **Wall presses** update the fan and light entities and fire the
  `<Room> Fan Wall Control` event. Held-button repeats and release frames are
  ignored, except for the light buttons: a light press waits 0.6 s to see
  whether the code is still arriving. A tap toggles (older controls) or turns
  the light on/off (ring); a hold changes brightness and fires
  `light_hold` (older; it also turns an off light on) or `light_brighten` / `light_dim` (ring). Older
  controls: HA's light changes only once the press is classified, and an HA
  light command in that window waits until then (the toggle it would send
  depends on whether the wall press was a tap). Ring: the press shows in HA
  at once, as a tap, and is undone if a Light Off was a hold; an HA command
  in the window is always sent, as On/Off are explicit.
- **Brightness from HA:** `<Room> Fan Light Brightness Step` (Den, East) and
  `West Bedroom Fan Light Brighten` / `Dim` hold the light code for ~1 s.
  The fan never reports brightness, so these step it, and on the older
  controls the step goes whichever way the fan's cycle is heading.
- **Each fan and light remembers what it last sent or heard**, and sends a
  command only when the new state differs. A wall press sets that first, so
  syncing HA from it isn't echoed back, and other fans' commands are never
  held up. It also means turning on a light HA already shows on sends
  nothing, which matters for the older controls' toggle.
- **Boot:** each light's first output write is its restored state, applied
  at boot; it's remembered but not sent, so a reboot can't toggle a fan
  light. Every later command (HA or the device's web UI) goes out.
- **Sending:** each command goes out 12 times (~275 ms), like a short press,
  followed by 3 release frames as a wall control sends when let go.
  One radio frequency (303.75 MHz) serves both control generations; tune it
  if a fan won't respond (below).

## Bring-up checklist

1. Wire per the header of the device file: GDO0 carries transmit data and
   GDO2 received data (the CC1101 docs' recommended two-pin wiring). The
   CC1101 is **3.3 V only**. Both nodes are the same build: D1 Mini32,
   D1 mini protoshield carrying the CC1101 (E07-M1101D), OLED shield on top.
2. Flash over USB the first time: `esphome run <device>.yaml --device /dev/cu.usbserial-XXXX`.
3. `esphome logs <device>.yaml` and press each wall button: every press should
   log `Heard 0x....` with the address and command above.
4. Toggle each fan and light from HA: the fan should follow, and the log
   should show `Sent 0x....`.
5. Lights: tap and hold each wall light button and check HA's light state
   toggles on a tap and ends up on after a hold (raise the 0.6 s if a tap
   reads as a hold).
   Then press the brightness buttons in HA and check each moves the light
   about one step; change their frame count (44) if not.
   The OLED should show each fan's speed and light and blank 30 s after the
   last change. If it stays dark at boot, check the shield's I2C address
   jumper (0x3C here).
6. If a fan doesn't respond, try `frequency: 303.85MHz` (older controls) or
   `303.65MHz` (ring control) in `common/minka-rf-radio.yaml`, then raise
   `send_times`.
7. Reserve the node an address in NetBox, add its MAC to the device file, and
   remove any matching automations on the old Broadlink.
