# Machines and imports

[All guides](README.md) · [Import a report](#getting-data-in) · [AirSense SD cards](#airsense-10-and-11-sd-cards) · [AirSense 11](#airsense-11-pairing) · [AirMini](#airmini) · [DreamStation 2](#dreamstation-2) · [Luna TravelPAP](#luna-travelpap) · [Luna G3X](#luna-g3x) · [Luna G3 BPAP](#luna-g3-bpap) · [Multiple machines](#multiple-machines) · [Machine manuals](Hardware.md)

## Getting data in

On the welcome screen, choose **Connect my CPAP** for a machine or **Use another source** for Files, SD card, CpapDash, HMS-CPAP or Nearby sync. Each choice opens instructions before you connect or import. Use **Back** to change paths.

From a saved report, use **Settings → Machines** to connect a machine or **Settings → Reports & files → Import from Files** to open a file.

When several machines match, choose the destination before saving. Check the counts of new, updated and unchanged nights. If a save fails, tap **Retry** to use the same report. Saving keeps your machine selection. Tap **View imported nights** on the confirmation to open the imported history.

**Picked the wrong file?** Tap **Undo** on the confirmation or open **Settings → Reports & files → Undo last import** to restore the previous reports on this device. Undo lasts until the app closes or the saved machine records change. It also removes equipment entries for machines added by that import. Copies already sent or synced can’t be recalled and may sync back.

If you don’t see your machine, app or file type, choose **Request a machine** or **Request software or a file type** at the end of the corresponding list. Enter the brand and model or the software name and review your request before sending.

- **AirSense 11 over Bluetooth**. Choose **Connect my CPAP → AirSense 11** on the welcome screen or **AirSense 11** in **Settings → Machines** or Equipment. This read-only connection works directly from the phone or iPad. Read the [pairing instructions](#airsense-11-pairing) before connecting.
- **AirSense 10 and 11 SD cards**. Choose **Use another source → SD card** for the [read-only card guide](#airsense-10-and-11-sd-cards). **Connect my CPAP → AirSense 10** opens the guide with AirSense 10 already selected.
- **ResMed AirMini**. On iPhone and iPad, choose **Connect my CPAP → AirMini** for Bluetooth. On Mac this opens the Dashboard importer. On all platforms, **Use another source → Files → AirMini · Dashboard** lets you review screenshots, enter a night or try a usage log. Choose **Import from Files** for an airmini-sync JSON export.
- **myAir account ZIP**. Request a copy of your account data from myAir. Save the original ZIP to Files. In OpenSnooze tap **Settings → Reports & files → Import from Files**, choose the ZIP without unzipping it, check the dates and counts, then tap **Save nights**. Select **myAir account export** under **Machines** to see its scores separately. The ZIP has more daily detail than the PDF.
  - OpenSnooze reads daily use, AHI (events per hour), myAir scores and points, mask counts, leak percentiles, milestones and available streaks. Archived nights with recorded use count. Deleted records and days with no use are skipped. AHI does not give the time of each event.
  - Only the therapy tables are read, on your device. Account details, machine identifiers and other health records are excluded. Saving the ZIP history won’t trigger a new night alert or a smart home send. Reimporting the same ZIP updates the same dates. If you also imported a PDF, recorded nights take priority over chart estimates.
- **myAir reports**. On the myAir website, open **Library**, download the English **Sleep therapy report** PDF and save it to Files. In OpenSnooze choose **Settings → Reports & files → Import from Files** or **Use another source → Files → Import from Files** on the welcome screen. Review the dates, tap **Check PDF summaries**, then **Save nights**. The original one-page PDF is read on your device. Scans and locked copies are unsupported. Compatible version 1 JSON reports also work.
  - Select the myAir PDF under **Machines** and open **History → myAir PDF summaries** for the printed 30-, 90- and 365-day figures. Daily usage estimates come from up to 365 days of bars. Daily events per hour (AHI) are plotted only for the most recent 30 days. Days without recorded use are skipped. The PDF does not give individual event times, daily leak or nightly scores.
  - OpenSnooze checks chart positions and totals before importing. It keeps the readings and summaries without copying your PDF, name or serial number. In **All machines**, a recorded night takes priority over PDF estimates for that date. PDF estimates do not trigger smart home sends.
- **[HMS-CPAP / CpapDash](https://github.com/hms-homelab/hms-cpap)**. Choose **Use another source → CpapDash** or **HMS-CPAP**. Both connect to the same self-hosted dashboard API. Copy the direct HTTPS address, select the time zone used by the server and tap **Fetch & review**. Pick up to 365 recent daily summaries and up to 90 detailed nights. The client reads sessions, events, signals, vitals and optional myAir comparisons. It does not edit the server. A live or partial night can change on the next fetch. Oximetry-only rows are excluded.
- **Philips DreamStation 2**. [Read completed sessions over Bluetooth](#dreamstation-2) on iPhone, iPad or Mac. Pairing may disconnect DreamMapper.
- **Löwenstein prisma SMART and SOFT**. [Import an SD card or pair a plus/max over Bluetooth](#löwenstein-prisma).
- **Luna TravelPAP LT2000**. [Read daily reports over Bluetooth](#luna-travelpap) on iPhone, iPad or Mac.
- **React Health Luna**. Scan iCode QR+ on a [G3X](#luna-g3x) or [G3 BPAP](#luna-g3-bpap), or choose a photo. No account or pairing is needed.
- **Transcend Micro**. Import a Transcend Bluetooth capture or choose **Transcend Micro** from **Connect my CPAP**, **Settings → Machines** or Equipment. After your session, close MySleepDash and follow the illustrated steps. With the Micro plugged in, check the light over the Bluetooth button. If white, press the button briefly. Green means a device is already connected. When blue, tap **Find my Micro** and choose your machine. See the [Micro manual, pages 12–14](https://cdn.shopify.com/s/files/1/0670/0272/8513/files/104149-Rev-F.pdf#page=12). Stay on the screen while it reads the log. Confirm compatibility on your model and firmware before relying on Bluetooth. It requests R01 and R02 only. The Micro records events to the minute. Matching entries show a count, such as Hypopnea × 2. Completed sessions are grouped by start time from local noon to noon. Total leak includes the mask vent. The nightly leak statistic uses the 95th percentile of positive five-minute averages. The separate MySleepDash cloud summary contains period totals and cannot restore nightly events.
- **OpenSnooze files**. Import a full JSON backup or an OpenSnooze nightly CSV. Review the source, date range and destination machine before saving.

An HMS server needs to be reachable directly. Use a direct HTTPS origin with a certificate trusted by iOS. HTTP is blocked, including on local networks. The app declines credentials in URLs, redirects, paths and Home Assistant ingress tokens. It does not install or configure a Home Assistant integration.

## Löwenstein prisma

![Example of the prisma machine and connection choices](Images/prisma.png)

Choose **Connect my CPAP → Löwenstein prisma**. Both methods are experimental. Check the first report against your machine before saving.

### SD card for all SMART and SOFT variants

1. Once the machine has finished writing, use a card reader or a ZIP of the card. Keep the original folder structure.
2. Choose **SD card → prisma SMART · SOFT**. Set the machine’s time zone and the last date of the recording week. Select the card folder or ZIP. For summaries alone, open statistic.psstat.
3. Check the machine and nightly dates. A session starting at 1 a.m. belongs to the previous date. Review and save. Choose the same profile and zone to add recordings from another week.

In Night details, RECOVER is the machine’s estimate of deep sleep. High leak is a percentage of therapy time. P90 is an observed pressure. The recorded event index is calculated using hours of recordings with event files. [How to interpret the readings](Prisma.md)

### Bluetooth for SMART plus/max and SOFT plus/max

Pairing may replace the connection to prisma APP. To keep that pairing, use the card instead. OpenSnooze remembers one prisma pairing on this phone, tablet or Mac.

1. In standby, enable Bluetooth pairing on the machine. Tap **Find my prisma**. Check the last digits against the label and confirm. Enter the four digits on the display.
2. Keep the device nearby. The reader waits for standby before requesting history. Check dates and minutes, then save. Add the SD card to see event and pressure data.
3. To reconnect and save usage after therapy ends, reopen **Löwenstein prisma** and enable **Save nights automatically**. Leave Bluetooth on. Background delivery depends on the system. After an interruption, wake the machine and reopen OpenSnooze. Use **Read nights** to retry.
4. If the code is requested again, use **Forget pairing**, then pair in standby. A stale system bond may also need removal in Bluetooth settings. To remove the saved reader key without deleting therapy history, choose **Forget pairing**.

## Luna G3 BPAP

For a 25A or 30VT, choose **Connect my CPAP → Luna G3 BPAP** or **Settings → Machines → Luna G3 BPAP · QR+**. Press Home to reach standby. Use the dial to open **Report**. If you see **iCode QR/QR+**, open it and choose **iCode QR+**. Follow the [scan steps below](#scan-icode-qr) from step 2. The [manufacturer’s guide](Hardware.md#react-health-luna-g3-bpap) covers both models.

Open **View details** before saving. IPAP is the pressure when you breathe in and EPAP is the pressure when you breathe out. On extended reports, each has its own average and P95. Check the [30VT pressure reporting notice](https://www.reacthealth.com/blog/post/medical-device-correction-update) if you use that model. The BPAP and G3X have separate histories, even when dates overlap.

## Luna G3X

Choose **Connect my CPAP → Luna G3X** or **Settings → Machines → Luna G3X · QR+**.

## Scan iCode QR+

**Experimental.** Check the readings against your machine before saving. The reader has been tested with generated codes. Verification on physical G3X and G3 BPAP machines is still needed.

1. After therapy, leave the machine in standby. Turn the dial to **Report**, press it and select **iCode QR+**. See the [G3X](Hardware.md#react-health-luna-g3x) or [G3 BPAP](Hardware.md#react-health-luna-g3-bpap) instructions.
2. Tap **Scan iCode QR+** on a supported iPhone or iPad. Keep the entire square in view. On Mac, or if the camera is unavailable, use **Choose QR+ photo**. Use one clear image per code.
3. If the display cycles through several codes, capture each one from the same report. They can arrive in any order. Wait for **Review import**, then open **View details** to compare dates, usage and readings.
4. Check the destination and counts before saving. A rescan merges overlapping dates into the chosen history. For a second Luna, choose **Save as a different machine**.

React Health’s [Luna patient FAQ, page 3](https://www.reacthealth.com/uploads/userfiles/files/documents/Luna%20%20PAP%20Devices%20Frequently%20Asked%20Patient%20Questions%20v_2%281%29.pdf#page=3) estimates about 40 days per code. The number varies. A report can span multiple codes. OpenSnooze reads them locally and does not send a compliance report to your provider.

When the Luna is in use, the latest night has a scan shortcut. An in-app reminder appears seven days after the last recorded use. For an optional weekly notification, turn on **Weekly Luna scan reminder** on the scan screen or in **Settings → Notifications**. Saving a more recent night restarts the week. Reminders pause when OpenSnooze identifies another machine as active.

## Luna TravelPAP

**Experimental.** The LT2000 reader has been tested offline. Compare dates and readings with [LightTrip (US)](Hardware.md#react-health-luna-travelpap) before saving.

<img src="Images/travelPAP.png" width="308" alt="Silver Luna TravelPAP with the blue Bluetooth button on the left of the top panel and a 30-second timer">

1. After therapy, leave the machine plugged in and idle. Close LightTrip. Turn on Bluetooth and keep your iPhone, iPad or Mac nearby.
2. Choose **Connect my CPAP → Luna TravelPAP** or **Settings → Machines → Luna TravelPAP**. Press the machine’s Bluetooth button once. Tap **Find my TravelPAP** while the blue light flashes for about 30 seconds.
3. Match the name to the serial number on the machine label. Only select your own LT2000. Tap **Pair and read** and keep this screen open.
4. Check **View details**, the destination machine and any updated dates. Choose **Save nights**. To keep a different machine separate, choose **Save as a different machine** when offered.
5. In **Night**, tap the LightTrip score for the breakdown or open **Night details** for more readings. In **History**, select the machine, range and end date. Open **Luna TravelPAP** below the chart for the period score and usage percentages.

If the light goes out, press the Bluetooth button again and repeat the search. On a repeat connection, **Read all available nights** starts from the oldest available report. A canceled, interrupted or rejected read leaves saved reports unchanged. A service or firmware warning means OpenSnooze could not verify the expected interface. See [reader notes and hardware checks](TravelPAP.md).

## DreamStation 2

**Experimental.** Pairing a new device may replace your existing DreamMapper pairing. Searching alone leaves that connection in place. OpenSnooze can read completed sessions while this screen is open. It doesn’t change the machine’s clock or therapy settings.

<img src="Images/dreamStation.png" width="308" alt="DreamStation 2 with its dark lid, round button and hose port, next to an example PR BT listing">

1. Wait until therapy ends, close DreamMapper and leave the machine plugged in. On the machine’s **Last Session** screen open **Settings** and check that **Airplane Mode** is off. See [Philips’ pairing guide, page 2](https://www.documents.philips.com/assets/20210407/2b047b7271df4cc39229ad0301343b57.pdf#page=2).
2. Open **DreamStation 2** under **Connect my CPAP**, in **Settings → Machines** or under **Equipment → Bluetooth**. Tap **Find my DreamStation 2**. Choose your own machine, usually listed as **PR BT** followed by digits.
3. Choose **Pair and read**. If prompted, compare the six digits on both devices and confirm only if they match, within 30 seconds. Use the code on your machine.
4. Stay nearby with OpenSnooze open. A first read may take several minutes. Review the dates and usage against the machine before saving. If you cancel, the next read starts from the last saved position.

OpenSnooze groups mask periods by local start time from noon to noon and excludes mask-off breaks. It calculates AHI from the summary’s obstructive apneas, clear-airway apneas and main hypopneas per hour of mask time. Alternate hypopneas appear separately. Missing counts stay blank. Detailed records can add timed events, including variable breathing. Delivered pressure and interval average pressure have separate graphs. Large leak marks show intervals. The leak number is the 95th percentile of two-minute readings, including mask vent flow. There’s no live monitoring or airflow waveform over this connection.

Repeat reads include recent sessions so another session on the same night can be included. To retry an older date, enable **Read all available sessions** on the machine list. Some machines may return summaries without event details. OpenSnooze keeps previously saved details for matching sessions and mask intervals. A failed check or an unsupported compliance record stops the import. Acknowledging a packet may advance the machine’s own read position even if you cancel. Undo restores only your local history and saved positions.

## Automatic Micro sync

1. Close MySleepDash and save one Bluetooth read from your Micro on this device. If you already did this in build 40 or later, the app remembers your choice.
2. In **Settings → Machines → Transcend Micro**, leave **Reconnect automatically** on. By default, OpenSnooze checks for changes while open and asks you to review them.
3. For hands-free saves, turn on **Sync after therapy** and tap **Done**. Optionally enable **Settings → Notifications → Report saved**. Use one device at a time. Turn off **Reconnect automatically** before using MySleepDash.
4. Leave Bluetooth on, keep your device nearby and leave the Micro powered after use. Avoid force-quitting OpenSnooze. If the Micro reconnects after therapy, the app checks its log for completed sessions. A connection alone never counts as a session. While locked, a protected file holds the report until unlock.

By default, this experimental feature follows the Micro used for the latest night. If you set a [home radius](Daily.md#missing-night), the app uses the machine assigned to your location instead. Open OpenSnooze after arriving so it can check your location before you lock the screen. Save a Bluetooth read once for each Micro. If location is uncertain, the last-used machine wins.

Firmware may keep the link open, and iOS can delay or interrupt a background read. Reopen OpenSnooze to check again. **Settings → Connection & activity** shows Bluetooth connections, automatic reads, unchanged logs and saves. If needed, use **Find my Micro** for a manual read.

## AirSense 11 pairing

**Check your existing connection first.** The [community AirSense Bluetooth integration](https://github.com/maroliar/hass-resmed-airsense) reports that the machine remembers one pairing. Pairing OpenSnooze can disconnect myAir, another iOS device or Home Assistant and interrupt automations. If you rely on that connection, use a file import or HMS-CPAP instead. Scanning alone leaves pairing unchanged.

1. Tap the AirSense screen to wake it. The [Bluetooth symbol in the upper right](https://document.resmed.com/documents/products/machine/airsense-11/user-guide/398291_airsense-11_user-guide_amer_multi.pdf#page=10) means a device is connected. If you want to switch, close the connected app or pause its Bluetooth connection first.
2. In OpenSnooze, tap **Find my AirSense** and choose your machine. Confirm pairing only if you’re ready to replace the existing link. When prompted, enter the four digits displayed by the machine, including any leading zero. If the code is missing, try **+ More → myAir App** under **Connectivity** ([ResMed’s pairing help](https://www.resmed.com/en-us/products/cpap/machines/airsense-11/)). If the machine shows a message about mask fitting videos, tap **OK**. If there’s still no code, cancel in OpenSnooze and retry.
3. For a one-time import, select **Read last 14 days** and review the dates. Manual reads add to this pairing’s history. Use **Reconnect** for later reads.
4. For overnight use, turn on **Keep connected**. You can tap **Done**, switch apps or lock the screen. OpenSnooze asks iOS to reconnect to this machine when it comes back into range. Choose **Disconnect and stop listening** to end monitoring, including automatic saves. **Forget pairing** removes the local key.
5. Turn on **Save nights automatically** to check for new readings after therapy stops. To send the results as well, choose your destination and fields in **Smart home** and enable **Send after each save**. **Session started** and **Session ended** are separate switches. Neither includes measurements.

<img src="Images/airSense.png" width="384" alt="For automatic saves, both Keep connected and Save nights automatically are on.">

OpenSnooze verifies the machine before saving the pairing and local Bluetooth identifier in this device’s Keychain. Keep connected allows access to the pairing after the first unlock, including while locked. Turning it off restores the unlocked-only setting. Monitoring stores the most recent session state, timing and pending read with the pairing. Codes, keys, local history IDs and raw Bluetooth messages are excluded from exports.

After a stop, the machine may still be writing the latest session. OpenSnooze requests three days of summaries, checks for a matching completed mask interval and ignores incomplete transfers, stale readings and duplicate stops. It retries with increasing delays while iOS grants time, and rechecks pending work on subsequent wakes or when you reopen the app, for up to eight attempts within a day. Starting another session cancels the pending read. If results stay unavailable, try **Read last 14 days**. A reporting day may still be marked partial until it closes.

**Sleeping past noon.** AirSense reports whole minutes. If a mask interval ends in the 11:59 a.m. or noon minute and the next report starts in the noon minute, OpenSnooze groups them on the original night. Only recorded minutes count. This also works for previously saved reports without another sync. Only the first interval moves, so later sessions stay on their own date. The timeline, usage, mask count and estimated score reflect the change. When the second report contains only the continuation, event rates are weighted by minutes. If it includes another session, the machine’s daily rates stay with their original dates. Leak percentiles and detailed readings always use the original reporting day. JSON backups and device sync retain the raw machine days.

Automatic saves keep older dates from the same pairing and time zone. After reconnecting while the app is open or returning to the foreground, an idle machine can also backfill up to 14 days, with a 15-minute interval between successful checks. Incomplete transfers and unclosed intervals are skipped. Recovery does not synthesize live transitions. A changed latest night that ended in the past day can still trigger the selected after-save actions.

Open **Settings → Connection & activity** to see the AirSense link, recent sync, retry count and last 2,000 local events. Under **Session timing**, starts are immediate and **Allow a break of** defaults to **5 min**. If you resume before the break ends, the same timer continues and excludes the break. Choose **No delay** to end sessions immediately. A delayed transition needs another observation from the device. A confirmation more than 90 seconds late skips the routine. For HMS, timing follows the foreground polling interval.

Enable **Live readings** to request mask pressure, leak, respiratory rate, tidal volume and minute ventilation every five seconds during therapy. Values disappear after a stop or disconnect and are marked stale after 20 seconds. This experimental stream is independent of nightly summaries. It can increase battery use. By default, these readings are transient.

For future nights turn on **Settings → Connection & activity → Live readings → Save overnight graphs**. Stay connected during therapy and sync afterward. OpenSnooze buffers up to 36 hours of readings in memory, at most one snapshot per minute. A sync saves only samples inside recorded sessions from that pairing. Stored graphs are included in JSON exports. Turning off recording clears the temporary buffer. It leaves previously saved graphs intact. Interruptions can cause gaps and stopping the app before sync can lose samples. Nightly summaries cannot reconstruct past pressure or leak curves.

OpenSnooze registers for [Core Bluetooth state restoration](https://developer.apple.com/documentation/technotes/tn3115-bluetooth-state-restoration-app-relaunch-rules) at launch. If iOS reclaims memory, a Bluetooth event can relaunch the app. It verifies the saved machine, opens a fresh authenticated session and subscribes again. After force-quitting, reopen OpenSnooze. After a restart, unlock the device first. A disconnected machine, a suspended app or an unavailable network can delay or prevent delivery.

Summaries include usage, mask intervals, respiratory indices, leak in L/min, pressure and other measurements when supplied. Dates use the reporting-day start and the time zone saved with this pairing. OpenSnooze uses a matching history’s time zone when available, otherwise the phone’s zone at the first read. If you change the machine’s clock, check the dates against its own display. A day still in progress is marked partial. The machine summary omits the myAir score, individual respiratory event times and continuous waveforms.

<a id="airsense-11-sd-card"></a>

## AirSense 10 and 11 SD cards

1. After therapy, wait until the card light stops flashing before removing the card. Connect a card reader or use a ZIP copy of the DATALOG folder. See the [AirSense 10 manual](https://document.resmed.com/en-us/documents/products/machine/airsense-series/user-guide/airsense-10-device-with-humidifier_user-guide_amer_eng.pdf#page=11).
2. Choose **Use another source → SD card → Continue** or **Settings → Reports & files → AirSense 10 & 11 · SD card**. Check the model on the machine and select it in OpenSnooze. A DATALOG folder alone may not identify the model. Set the machine’s time zone and the last reporting date. The selection covers seven reporting dates, each starting at local noon.
3. Tap **Choose folder or ZIP** and pick the card, its **DATALOG** folder, a dated subfolder or a ZIP of those files. Check the proposed nights before saving. Choose a different machine for a different card. The reader never writes to the card.
4. Open the SD history, select a night and tap **Breath by breath** on the timeline. Choose a session, drag the time slider or tap an event, and switch between 10, 30 and 60 seconds. A bookmark saves a time and optional question for a future report.

The experimental reader uses 25 Hz flow from BRP records. It can show pressure and leak samples at one-minute intervals and flags from EVE. Usage comes from the length of the flow recordings. Event rates use recognized apneas and hypopneas. A missing event file leaves the rate unknown. These calculations can differ from machine reports. The reader does not use STR summaries, individual gzip files or encrypted ZIPs. The ZIP limit is 128 MB, with up to 64 MB of selected EDF data and 16 MB per file. Keep the original card files. If a growing history exceeds the JSON backup limit, save subsequent imports separately.

**All machines** can add airflow to a single matching HMS summary or, for AirSense 11, a Bluetooth summary. The date, usage and every recorded interval must match. AirSense 10 and 11 card histories are separate. Overlapping records with uncertain timing keep their separate histories and use the longest duration in the combined view. Card imports and multi-night Dashboard imports skip new-night alerts and smart home deliveries.

## AirMini

### Experimental Bluetooth on iPhone and iPad

1. After therapy, close ResMed’s AirMini app. Keep the machine plugged in and nearby. In **Settings → Machines → AirMini**, choose the time zone for your nights and tap **Read over Bluetooth**.
2. Press the machine’s Bluetooth button. When the light flashes blue, tap **Find my AirMini**. Choose your machine in the iOS picker if prompted and select it in OpenSnooze.
3. To pair, enter the four digits on the back of the machine and tap **Pair and read**. Pairing may interrupt another app’s connection. For a saved pairing, tap **Read**.
4. Keep the screen open. Check the dates, usage and destination before saving. The reader requests up to 30 days of completed sessions, breathing events, pressure and leak where available.

If a read stops, reconnect and tap **Read** again. Each attempt checks the last 30 days. The app discards an unfinished download and keeps saved nights. A missing channel can leave a measurement blank. A reported zero remains visible.

For a saved pairing, **Check machine status** requests the software version and current settings separately. OpenSnooze shows only a recognized state and a numeric version when available. It closes the connection after this one-time check. It never changes machine settings.

A Bluetooth connection alone may leave the data service unavailable. If the protocol list is empty, wait a few seconds and try again. A Simplicity-only connection cannot be used for this read. If opening the connection fails, close other apps using the machine. Forget a saved pairing only if you need to pair again.

The experimental reader converts the one-minute Bluetooth leak signal from L/s to L/min. It uses the 95th percentile of the available samples. Compare the same night with a known report before relying on it. Older saved nights are left as recorded until you review and save a fresh download. Unlabelled JSON files keep the existing L/min interpretation. Check the exporter's units, especially if the same night differs by a factor of 60.

If iOS doesn’t make the accessory available, try **Check Bluetooth compatibility** after a failed connection or use one of the imports below. The check lists services only. To remove a saved connection, select the AirMini and tap **Forget pairing**.

### Experimental usage log

If you have saved a text attachment from the AirMini app’s feedback draft, choose **AirMini → Import usage log**. You can try a summary or a numbered log without sending the feedback. Some versions contain only diagnostic messages. Keep the file private because it may contain device identifiers.

OpenSnooze looks for up to 30 dates with explicitly labeled durations, such as `2026-12-12 Usage: 6h 15m`. It skips dates already saved for an AirMini. Check the suggested dates and hours, skip any unwanted rows and review the import. Only the values you confirm are saved. This experimental reader has been tested with synthetic rows. If it can’t find usable entries, use screenshots or enter the values manually.

### Screenshots, manual entry and files

In ResMed’s AirMini app, let the machine sync, then choose a date on the [Dashboard](https://document.resmed.com/documents/products/machine/airmini/patient-ehelp/airmini_patient-ehelp-ios_row_eng.pdf#page=13). Take a screenshot showing the date, score and four score rows. In OpenSnooze, choose the screenshot and check every field before saving. Apple Vision reads English screenshots locally. OpenSnooze keeps only the values you approve. You can enter the numbers yourself for other languages. If the date lacks a year, OpenSnooze suggests a date only when its weekday, month and day match a night in the last 30 days.

Choose the time zone and select up to 30 screenshots in order. Review each row, fill missing fields and correct or skip duplicate dates. Saving adds or updates only the listed dates in the chosen AirMini Dashboard report. If the saved time is too long, enter the corrected time and confirm **Replace**. Other machines remain in **Settings → Machines**. A mask seal score is never treated as a measured leak rate.

For more detail, use **Import from Files** with the [airmini-sync](https://github.com/adityachandak287/airmini-sync) sleep_data.json file. OpenSnooze groups completed mask sessions by start time from local noon to noon. It calculates events per hour from recorded apnea and hypopnea endings and time in those sessions. The leak statistic uses the 95th percentile of available one-minute samples. Pressure, leak and breathing events appear when available. There are no live session alerts for AirMini.

## Travel review

Open **History → Review travel nights**. For a custom period use **History → Report**, set **From** and **Through**, then open **Review travel nights**. Check days recorded per machine and compare the originals on dates marked for review. **Tag recorded nights as Travel** adds the existing Travel tag to dates with recorded use and preserves other journal content. Remove individual tags in the sleep journal.

## Multiple machines

<img src="Images/machines.png" width="384" alt="Under Show nights from, All machines is selected to see both Home and Travel.">

1. [Add or import](#getting-data-in) the first machine, then add your travel machine. In the import review, use **Save as a different machine** if a suggested match is actually a separate device. Tap **Save nights**.
2. In **Settings → Machines**, tap each machine and choose **Personalize**. Try “Home” with a house and “Travel” with an airplane. Pick a color for each. The icon and color stay on this device.
3. Under **Show nights from**, select **All machines** to see both histories together. Choose a single machine to see its original readings. The same selection is available from Night and History.

Selecting a machine in **Equipment** only changes that tab. If you’re viewing the latest night when you switch to **All machines** in Night, you’ll see the newest report across your machines. If you’re browsing an older night, tap **Latest** to catch up.

New imports retain existing history. Older single-report files are read on launch. Direct AirSense pairing IDs stay local. Reports with different time zones are kept separate so travel cannot shift a recorded date.

All machines shows one row per reporting date. Non-overlapping sessions with complete intervals are added together and AHI is weighted by minutes when both sources provide it. Scores and leak percentiles cannot be reconstructed for a split night. When intervals overlap or timing is unknown the longer report is shown and labeled. When an AirSense session crosses noon, a matching myAir summary can repeat the minutes moved to the prior night. All machines counts those minutes once when the Bluetooth timeline confirms the split and the original daily totals match. Choose an individual machine to inspect either original. Total leak and leak have separate trends and are never averaged together.

AirSense histories can be linked again after a pairing change or backup restore. This requires a single match with identical completed, timed readings on at least two dates, the same machine type and time zone, and no conflicting readings. Distinct dates and saved graphs are preserved. Existing duplicates are checked on load using the current pairing. Ambiguous records and new imports explicitly saved as separate machines stay separate.

[Back to all guides](README.md)

---

<p align="center">
  <strong>English</strong>&nbsp; <a href="../Languages/bg/Guides/Machines.md">Български</a>&nbsp; <a href="../Languages/de/Guides/Machines.md">Deutsch</a>&nbsp; <a href="../Languages/es/Guides/Machines.md">Español</a>&nbsp; <a href="../Languages/fr/Guides/Machines.md">Français</a>&nbsp; <a href="../Languages/it/Guides/Machines.md">Italiano</a>&nbsp; <a href="../Languages/ja/Guides/Machines.md">日本語</a><br>
  <a href="../Languages/ko/Guides/Machines.md">한국어</a>&nbsp; <a href="../Languages/pt/Guides/Machines.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../Languages/ru/Guides/Machines.md">Русский</a>&nbsp; <a href="../Languages/fi/Guides/Machines.md">Suomi</a>&nbsp; <a href="../Languages/uk/Guides/Machines.md">Українська</a>&nbsp; <a href="../Languages/zh-Hans/Guides/Machines.md">简体中文</a>
</p>
