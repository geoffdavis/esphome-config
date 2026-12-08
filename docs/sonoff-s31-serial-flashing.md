# Flashing a Sonoff S31 over serial

How to serial-flash a Sonoff S31 plug (`washer.yaml`, `dryer.yaml`,
`filament-dryer.yaml`, all on `common/sonoff_s31.yaml`) with the FTDI adapter
and pogo-pin clamp. Use this for a new plug, or one that can't be reached over
the network. Anything reachable takes an OTA instead (`task upload -- <device>`).

![S31 flashing rig: FTDI adapter wired to a 6-pin pogo clamp](images/sonoff-s31-flashing-rig.jpg)

## Hardware

- **USB-to-TTL adapter:** blue FTDI FT232RL board in a clear case, with a
  3V3/5V "TTL LEVEL" jumper by the USB end and a 6-pin header labelled
  CTS, RTS, RXD, TXD, GND, VCC.
- **Pogo-pin clamp:** orange spring clip with a single row of six pogo pins,
  which clamps onto the S31's pads, so nothing needs soldering.
- **Dupont leads:** four in use (orange, brown, black, red). The green and yellow
  leads in the photo aren't connected.

## Wiring

From the photo: one 4-way Dupont housing sits on the adapter's RXD, TXD, GND
and VCC pins (CTS and RTS are empty). At the clamp, black is on pin 1, pins 2
and 3 are empty, and orange, brown and red are on pins 4, 5 and 6.

| FTDI pin | Lead | Clamp pin | S31 pad |
| --- | --- | --- | --- |
| GND | black | 1 | GND |
| — | — | 2, 3 | not used |
| RXD | orange | 4 | TX |
| TXD | brown | 5 | RX |
| VCC (3.3 V) | red | 6 | VCC (3.3 V) |

TX and RX cross: the adapter's RXD goes to the plug's TX and its TXD to the
plug's RX.

**To confirm against the rig** (the photo can't settle these):

- The jumper's position. It has to be on **3V3**; the photo doesn't show
  which pair it bridges.
- The lead order on the adapter header. It's read from the colours where they
  leave the housing (orange, brown, black, red from the RXD end), and the clamp
  end is traced by colour, not followed wire by wire.
- Which S31 pad each clamp pin lands on. The S31 column is from the S31's
  published pinout (one row of pads marked VCC, RX, TX, GND on the edge of its
  board), not from the photo; it's consistent with the clamp wiring above.

## Before you start

- **Unplug the S31 from the wall** and keep it unplugged. Mains and a USB
  adapter on the same board can kill the adapter, the computer, or you.
- **3.3 V only.** 5 V on VCC can kill the ESP8266.
- The FT232RL's 3.3 V output is weak (about 50 mA). Flashing usually works, but
  if the chip resets partway or isn't detected, power the plug from a separate
  3.3 V supply with a common ground.
- Opening the S31: pry off the grey end cap, slide the two side rails off the
  corners, then remove the three screws to get at the board (S31 teardown, not
  shown in the photo).

## Flash

1. **Seat the clamp** on the pads, matching the table above.
2. **Enter flash mode:** hold the S31's button (GPIO0) while plugging the
   adapter into USB, which powers the plug, then let go.
3. **Back up the stock firmware** (a new plug only; 1 MB flash):

   ```bash
   uvx esptool --port /dev/cu.usbserial-XXXX --baud 115200 --before no-reset \
     read-flash 0 0x100000 ~/Documents/s31/s31-stock-<mac>.bin
   ```

   Then unplug, hold the button, and plug in again before flashing; the stub
   resets the chip when it finishes.

4. **Flash the device config:**

   ```bash
   esphome run filament-dryer.yaml --device /dev/cu.usbserial-XXXX
   ```

   Use the plug's own file. For a new plug, copy `filament-dryer.yaml` and set
   `name`, `friendly_name`, `restore_mode` and `idle_wattage` first.

5. **Unclamp, reassemble, plug in.** The package sets `logger: baud_rate: 0`
   (the CSE7766 power chip uses the UART), so there are no serial logs once it
   boots; check it from `esphome logs <device>.yaml` over Wi-Fi or in HA.
