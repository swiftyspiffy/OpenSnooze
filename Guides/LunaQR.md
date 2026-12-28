# Luna G3X QR+ reader notes

For setup, see [Scan iCode QR+](Machines.md#luna-g3x). The target is the [G3 X APAP G4600](https://www.reacthealth.com/uploads/userfiles/files/documents/G3%20X%20APAP%20manual%20V1_0.pdf#page=29). The reader is experimental.

## Evidence and scope

The [React Health Plus](https://apps.apple.com/us/app/react-health-plus/id1039068820) iOS app supports several devices. Static inspection of its 5.8.5 Flutter build traced QR input through the ARM64 record readers and the daily report fields. Ghidra and independent disassembly were used to check date packing, use time and field offsets. This establishes formats recognized by that app. A physical G3X is still needed to identify which variants it produces and compare the values against a real report.

The Swift reader has no dependency on the vendor app or its service. It accepts Base64, URL-safe Base64, or an HTTPS envelope with a `msg` query value beginning with `rh`. It reads the data locally without following the URL.

## Report layout

- Integer fields are little-endian. In the 40-byte header, byte 0 selects the format and byte 1 gives the expected code count. Bytes 4–35 identify related codes in memory. The report day at offset 38 packs the year since 2000 in the top seven bits, month in the next four, and day in the lowest five.
- Formats 1, 2 and 16 carry a two-byte total length at offset 36. Format 4 uses the actual decoded length. The last two bytes are opaque. The reader skips them and makes no integrity claim about them.
- Each eight-byte block header carries type, stride and row count at offsets 1, 2 and 3. Compact blocks provide a base date at offset 4. The reader skips recognized configuration blocks and rejects unknown layouts, truncated records, impossible dates and conflicting pages.

| Format | Type | Bytes per row | Daily values |
| --- | --- | --- | --- |
| 1, 2 | 12 | 8 | Use, pressure, AHI, apnea and central apnea indices, high-leak minutes |
| 16 | 12 | 12 | Same compact fields with average leak in L/min in place of high-leak minutes |
| 4 | 28 | 24 | Dated use, pressure, AHI, apnea and hypopnea indices including central indices, periodic breathing, oxygen, pulse and average leak |
| 4 | 29 | 30 | Extended daily row with tidal volume, respiratory rate and minute ventilation |

Compact records combine a five-bit day offset with eleven bits of minutes. Format 4 has a packed date followed by a separate usage word. The reader converts pressure in half cmH₂O, event indices in fifths per hour, average leak in tenths of L/min and compact high-leak duration in two-minute increments. It keeps mean leak separate from percentile leak. No event timestamps, waveforms or manufacturer score are inferred.

## Verification

Run `swift test --filter luna` for the [generated fixtures](../Tests/LunaQRTests.swift). They exercise all four versions, malformed input, multipart scans, a 40-day rescan, backup and reminder eligibility. The simulator also decoded generated images through the photo picker. No personal codes are included.

For a hardware check, compare the same date range on the machine, in React Health Plus and in OpenSnooze’s **View details** before saving. Check use minutes, pressure, leak units, event rates and absent sensor values. Repeat with a second scan and confirm that unchanged days are retained. Test a rotating report if available. Keep original codes, serial numbers and photos private.
