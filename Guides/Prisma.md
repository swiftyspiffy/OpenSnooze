# Löwenstein prisma reader

[Setup and troubleshooting](Machines.md#löwenstein-prisma) · [Manufacturer resources](Hardware.md#löwenstein-prisma) · [Privacy](../PRIVACY.md)

The reader targets SMART and SOFT in the WM090TD family. It uses Swift, CoreBluetooth, CryptoKit, the system Keychain and the app’s bounded ZIP reader. Both SD and Bluetooth are experimental. There has been no end-to-end test with a production machine.

| Model | SD card | Direct Bluetooth |
| --- | --- | --- |
| prisma SMART, prisma SOFT | Summaries and recordings | No |
| prisma SMART plus, prisma SMART max | Summaries and recordings | Usage history and live readings |
| prisma SOFT plus, prisma SOFT max | Summaries and recordings | Usage history and live readings |

prismaLINE machines such as prisma20A use a separate storage format. This reader excludes their PDAT and PCFG containers.

## Summary data

The P28 reader recognizes decimal or hex device IDs 146 and 274 (SMART), 145 and 273 (SOFT), and extensions 2 (plus) and 3 (max). It checks identity across configuration, statistics and the selected machine. The serial is reduced to a matching digest. A profile contains a single machine and reporting zone. Keep the same machine zone when traveling. The date label is computed directly from the device wall time minus twelve hours. Time zones only enter the conversion of recording times to instants.

| SD field | Interpretation |
| --- | --- |
| 5, 6 | Wall-clock seconds and therapy minutes. Usage below three minutes has no derived daily readings. |
| 16 | Obstructive AHI, rounded events per therapy hour. |
| 17 or 38 | Central AHI, with 38 used from firmware 3.0. Both require known firmware. |
| 41 | High-pressure event rate from firmware 3.5. Negative placeholders are omitted. |
| 21 | Histogram with 33 bins. P05, P50 and P90 use the first bin strictly exceeding each cumulative percentage, starting at 4 hPa in 0.5 hPa steps. |
| 10 | Two seconds per count in bins 14 through 19. Round to minutes before calculating the rounded share of therapy time. |
| 18, 42 | RERA count and device-estimated deep-sleep minutes (prisma RECOVER). |
| Nested daily configuration | Mode 1 exposes fixed pressure. Mode 2 exposes minimum and maximum settings. Divide values in Pa by 100 to display hPa. |

The six synthetic JOURNAL cases cover P90, leak, use, RECOVER, firmware changes and day boundaries. P05 and P50 use the same histogram convention. They still need comparison with a report. OpenSnooze leaves total AHI, mask leak P95 and score empty. It never sums rounded component indices.

## Detailed recordings

Choose a seven-day window for recordings. All available statistics are read on every import. Use earlier end dates to add more recordings. The app accepts up to 128 MiB per ZIP, 16 MiB per selected file, 64 MiB of selected card data and 128 MiB per encoded backup. Large histories may need a summary-only import.

The reader pairs numeric signal and event suffixes under the serial, day and session folder or under the matching therapy signals and events date folders. It checks the folder against the local recording start. The WMEDF reader supports versions 0 and 1, explicit one- and two-byte channels, signed and unsigned ranges, and separate sample counts. A record count of −1 is inferred from complete strides. Contradictory counts, overlaps and unknown encodings are rejected.

The waveform uses RespFlow with FlowFull as a fallback. Whole sample rates from 1 through 100 Hz fit the native breath view. Identity-scaled flow is shown in relative units. Calibrated flow uses the header’s linear transform and converts L/s to L/min. Other traces are minute means, with separate delivered and measured pressure. The optional trendCurves.tc file has a JSON header with a payload offset. No independently verified binary sample map was available, so no measurements come from it.

The event parser reads timed respiratory marks in tenths of a second, retains onset precision and rounds displayed durations to seconds. It maps obstructive and central apneas, both hypopnea types to the common hypopnea marker, RERAs, snoring, flow limitation, large leak, periodic breathing and Cheyne–Stokes respiration. Epoch summaries and device events are excluded. The recorded event index divides timed apneas and hypopneas by recorded hours. It requires event coverage for every included session. Where only recordings exist, usage is based on recording length. A later device summary takes precedence.

## Bluetooth

The reader subscribes to the data and credit characteristics on FEFB, grants credits in batches of 40, reassembles WmLite 2.8 messages, checks frame lengths and CRC-32, and acknowledges complete messages. It registers an app-generated P-256 public key after the four-digit challenge. On reconnect it presents the saved public key and checks the device identity. Requests are signed with CryptoKit. Pairing, credit grants, acknowledgements and read requests are the only outbound operations. There are no treatment, settings, clock, firmware or cloud commands. Transport integrity checks do not authenticate the manufacturer's certificate or cloud signature.

The reader asks for history when idle and unlocked, including immediately after therapy stops. A reconnect uses the last saved day minus one day, with a full read fallback if the dated request is refused. Incomplete packets never advance that date. Live pressure is provisionally displayed as hPa from P divided by 100. LFM is displayed in L/min, ML as the machine’s numeric mask-fit level, and BF in breaths per minute. The first duration counter is today’s use. The second is cumulative and stays separate. Live data is transient.

The local parser accepts nested JSON text or objects in a pscloud statistics envelope. Only fields 5 and 6 have sufficient evidence for wireless daily use. Field 47, event tallies and histograms remain unverified. An SD import enriches the same days with statistics and recordings. Neither cloud upload nor a Löwenstein login is needed.

## Verification on hardware

1. Check model, firmware, machine clock and reporting zone. Compare a complete SD copy with JOURNAL, including a short use, a no-use day, two sessions, and a session after midnight. Confirm the serial folder and noon boundary.
2. Check pressure against known machine values, airflow scaling against a calibrated export, leak units and event positions and durations against a detailed report. Check optional channels only on units that have them.
3. On each plus/max model, confirm the pairing warning, serial suffix, code prompt, service, characteristics, credit behavior and signed reads. Test wrong-code recovery, reconnect after relaunch and forgetting a pairing. Check whether prisma APP needs pairing again.
4. During normal use compare pressure, breathing rate, mask level, leak and duration with the device. Verify the history read waits for idle and unlocked state. Check again with the phone locked, in the background and after waking the machine from standby.
5. Interrupt a download, reconnect, then compare overlapping Bluetooth and SD imports in both orders. Check for one night with unchanged detailed recordings. Compare matched histogram totals and device indices before enabling any extra wireless metrics. Confirm no machine settings or clock values changed.

## References

The implementation uses the [manufacturer’s local viewer](https://www.prismajournal.com/), the [prisma APP](https://apps.apple.com/gb/app/prisma-app/id1473392991) 1.23.00240 protocol observations, [HMS-CPAP at the reviewed revision](https://github.com/hms-homelab/hms-cpap/tree/93c8dfadcfec2dcaded4ce93c622116420eb625a), [oscar-js measurements](https://github.com/ZacSadan/oscar-js), and [prisma-smart-utils](https://github.com/axt/prisma-smart-utils) as format references. The Swift implementation and artwork are original. No vendor binaries, private captures or third-party parser source are bundled.
