# Luna TravelPAP LT2000 reader notes

[Setup and troubleshooting](Machines.md#luna-travelpap) · [React Health manuals](Hardware.md#react-health-luna-travelpap)

**Experimental.** The wire format and reports are based on the US LightTrip 1.02.01 (10) application. The reader has no dependency on that app or its cloud service. The [G3 QR+ formats](LunaQR.md) use different fields and scales.

## Connection

The user selects an advertised name and checks it against the LT2000 label. The scan accepts M1A, BMC, LT2000 and TravelPAP names, including the manufacturer string on the Hi variant. A name or service alone cannot establish the model. The reader requires one complete service with both a notification or indication characteristic and a writer supporting acknowledged writes of at least 12 bytes.

| Service | Input | Output |
| --- | --- | --- |
| FFF0 | FFF1 | FFF2 |
| FE60 | FE64 | FE64 |

The reader subscribes before sending any queries. [TravelPAPTransfer](../Core/TravelPAPTransfer.swift) limits outgoing frames to these operations. The numbers in the table are hexadecimal.

| Request | Reply | Purpose |
| --- | --- | --- |
| 01/42 | 81/42 | Check the serial field at payload offset 8 and four version bytes at 140. Accept the first version byte from 1 through 4, as recognized by the US app. |
| 01/46 | 81/46 | Require state byte 0. LightTrip shows active therapy for state 1. |
| 01/44 | 81/44 | Require zero mask-test flags at offsets 5 and 8 in the 32-byte status block. |
| 01/49 | 81/49 | Highest available record as an unsigned 32-bit integer. |
| 08/49 | 88/49–50 | Request stored reports after the four-byte cursor. |
| 06/00 | 86/00 | Empty five-second heartbeat while receiving history. An acknowledgement cannot extend the history timeout. |

Frames start with `A5 5A`, then family, two-byte payload length, item, payload and two-byte CRC. Integer fields are little-endian. CRC-16/XMODEM covers the whole frame except the CRC itself, starting at zero with polynomial `1021`. The maximum frame is 512 bytes. The app sends no clock, mask-test, configuration, treatment, reset, calibration or firmware commands.

A new device starts at zero. Subsequent reads start one record before the last saved number to pick up a revised day. A lower maximum or **Read all available nights** restarts at zero without deleting saved dates. The first retained record can exceed 1. Subsequent records must be consecutive. The reader accepts per-record and batch end markers and requires a final empty 88/50 after the advertised maximum. It rejects conflicting fragments and incomplete reads. Canceling, backgrounding, disconnecting or failing review leaves the saved position unchanged.

A later report can correct a day even if its duration did not change. Import review flags shortened replacements for confirmation. A repeat summary for the same record and duration retains previously received detail groups if omitted. The Bluetooth identifier and resume position are local to this installation. A restored report keeps its daily record numbers, without acquiring a Bluetooth connection. Review the destination after a fresh read.

## Reading a report

The date is the outer Gregorian year, month and day. The next four header bytes and the inner date and checksum are opaque. The following offsets are decimal relative to the 64-byte row starting at payload byte 8.

| Offset | Reading |
| --- | --- |
| 6, 7 | Mean and P95 pressure in half cmH₂O |
| 8, 10 | High-leak and therapy minutes, 16 bits each |
| 12, 15, 26 | Mean pulse, mean oxygen and 16-bit oximetry minutes. Only valid readings with positive recording time are displayed. |
| 20 | Record number, 32 bits |
| 24, 46, 56 | AHI, central apnea and apnea indices in tenths per hour. Hypopnea index is AHI minus apnea index when nonnegative. |
| 44, 58 | Mean and P95 leak in tenths of L/min. Total versus excess leak remains unknown, so general mask-leak comparisons exclude these values. |

An explicit unused day scores zero. Absent measurements remain blank. A missing AHI or average leak on a used day prevents a complete score. The reader ignores the cumulative time field.

Each detail group has a packed date, analysis word, fragment count and one-based index. The reader joins fragments before parsing rows. Pressure pairs contain a value and time weight. Nonzero pressure values contribute their weights to recorded run time. Apnea, hypopnea and central apnea use three one-byte fields. Snore and leak use a two-byte start field and two one-byte values. OpenSnooze retains separate record counts and the supported run-time statistic. It discards opaque event fields and never infers clock times, event durations, session boundaries or airflow. Apnea and central apnea counts may overlap.

Live BF/41 packets use ramp bytes 51 and 50 in display order, with the top bit of byte 51 indicating Auto. Pressure is in tenths from the word at 60, falling back to byte 52 when zero. A value of 255 is a placeholder. Receiving live data stops the read. OpenSnooze never requests streaming or stores live readings as historical samples.

## LightTrip score

Use **History → Luna TravelPAP** for the selected period. The displayed average use divides treatment minutes by used days. Usage and four-hour percentages divide qualifying days by all selected calendar days. Missing dates therefore affect the score even if only part of the period has been downloaded.

- **Usage, 60 points.** Average treatment time across all selected days. The first hour earns 5 points. Each additional complete half hour earns 5 more, capped at 390 minutes.
- **Mean leak, 20 points.** Subtract 5 at each threshold of 10, 15, 20 and 25 L/min.
- **AHI, 20 points.** Subtract 4 at each threshold of 5, 10, 15, 20 and 25 events per hour.

[TravelPAP.swift](../Core/TravelPAP.swift) scores the unrounded minute-weighted leak and AHI for the period. A three-day range with 480 and 120 minutes of therapy, mean leaks of 5 and 30, and AHIs of 2 and 22 gives 300 minutes per used day, 200 per selected day, weighted leak 10 and AHI 6. The score is 25 + 15 + 16 = **56**.

Range pressures use the integer quotient in half-unit steps. P95 fields average daily percentiles by treatment minutes. High-leak percentage uses summary leak minutes divided by the larger of treatment and run time. For missing run time the reader uses treatment minutes. Pulse and oxygen are weighted by oximetry minutes. PDF reports show period values, the machine CSV adds named readings, and OpenSnooze backups preserve the full supported report.

## Verification

Run `swift test --filter travelPAP` for the [synthetic tests](../Tests/TravelPAPTests.swift). The offline reference decoder and isolated ARM64 checks verified 12 getters, 2,431 scoring combinations, range examples, CRCs, summary parsing, fragment reassembly and six dispatch paths. No vendor software, device captures or patient records are required by the tests.

On a physical LT2000, check these items before treating the reader as verified.

1. Confirm the matching name, service and characteristic properties, version family and minimum query sequence while idle. Keep serials, device identifiers and payloads private.
2. Compare a used day and a seven-day period with a gap against LightTrip. Check report dates, minutes, scores, pressure, leak, event rates and any oximetry.
3. Repeat unchanged, then read again after another session on the same report day. Confirm one updated date. Cancel a read, reconnect and compare the result with a full read.
4. Check the oldest retained date, record order, end markers, populated groups, pressure weights, leak basis and date rollover across time zones. Event units and overlap still need independent confirmation.
