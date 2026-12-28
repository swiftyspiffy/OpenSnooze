# Everyday guides

[All guides](README.md)

## Morning notification

OpenSnooze can use the end of therapy as a wake-up cue. Here’s how to get a message ten minutes after OpenSnooze confirms the session ended. The wait starts after your break allowance, which defaults to five minutes.

<img src="Images/morning.png" width="384" alt="After a session ends is selected. Wait is ten minutes. Duration and Score are checked.">

1. [Connect your AirSense 11](Machines.md#airsense-11-pairing). Under **Settings → Machines → AirSense 11**, turn on **Keep connected**. Turn on **Save nights automatically** if you also want to keep the report in History.
2. Open **Settings → Notifications → Sleep summary**. Choose **After a session ends**, set **Wait** to **0 hours, 10 minutes** and select the days you want.
3. Turn on **Show my numbers** and pick **Duration**, **Score**, **AHI** or **Leak** to see your results. Keep the default title for a morning greeting or add your own words. Tap **Hide all** to keep numbers off your Lock Screen.
4. Tap **Send this preview as a test**. Allow notifications if asked. Check the wording, then tap **Turn on**. Testing alone leaves the schedule unchanged.

If you start therapy again during the wait, OpenSnooze cancels the pending summary. If you selected readings, OpenSnooze asks the machine for them. If it’s still writing the report, you may see how much therapy OpenSnooze tracked if you selected **Duration**. Leave the notification in Notification Center to let late readings replace it quietly.

**Prefer an instant message?** Choose **Settings → Notifications → Session ended** and write a short message without numbers. For immediate stops, set **Settings → Connection & activity → Allow a break of** to **No delay**. This also disables the timer pause and affects smart home routines.

**Importing reports?** Choose **After saving a report** in **Sleep summary**. The timer starts when you save, even if you import in the afternoon. You can choose a zero-minute wait.

## Scheduled reports

<img src="Images/schedule.png" width="384" alt="At a set time is selected with 8 AM on Tuesday and Friday.">

- **Tuesday and Friday mornings.** Open **Settings → Notifications → Sleep summary → At a set time**. Set **8 AM** and tap the day buttons until only Tuesday and Friday are selected. Turn on **Show my numbers** if desired, choose your readings, then tap **Turn on** or **Save changes**.
- **One weekly recap.** Open **Settings → Notifications → 7-day recap**. Select just Monday, choose a time and turn it on. The recap averages available readings from the previous seven reporting dates.

Use **Add summary** or **Add recap** to keep separate weekday and weekend schedules, each with its own readings. Tap a schedule to edit or remove it. A delivery with no eligible report is skipped.

## Equipment reminders

<img src="Images/supplies.png" width="384" alt="A Sunday 9 AM reminder to check your mask, tubing and supplies.">

1. Open **Settings → Notifications → Equipment care**.
2. Choose a day and time, such as Sunday morning. Write a reminder like “Check mask, tubing and supplies.”
3. Try **Send this preview as a test**, then tap **Turn on**.

If your imported report lists future replacement dates, open **Equipment → Replacement dates** and tap **Remind on due date** for the part you want. Tap **Cancel reminder** to stop it.

## Ask Siri

<img src="Images/siri.png" width="384" alt="With Shortcuts on, say “Siri, read my latest night in OpenSnooze.”">

1. Save a real report and open **Settings → At a glance**. Turn on **Shortcuts**.
2. Somewhere private, say “Siri, read my latest night in OpenSnooze.” Unlock your device if asked.
3. Listen for the date first. The shortcut reads your latest saved night from the selected machine view. It doesn’t start a new sync.

For just one number, use **Get latest night measurement** in Apple Shortcuts and choose a measurement such as **Therapy time in minutes**.

## Sleep stages

<img src="Images/stages.png" width="384" alt="In this example, a gap in therapy lines up with time awake between two stretches of Core sleep.">

1. Open **Night** and select a date that has sleep data in Apple Health.
2. Tap **Sleep Stages** and allow read access to sleep data if prompted. If you hid the card, open **Settings → Customize Night** and show it again.
3. If **Source** appears, choose the app or device you want to compare. Look for the **Therapy** row alongside the sleep stages.

The therapy row needs recorded start and end times. A nightly total alone can’t show when the mask was on. If no stages appear, check the date and sleep access in Health on this device. [Nearby sync](Devices.md#nearby-sync) leaves Apple Health samples on the original device.

With enough timing information, **Recorded sleep** separates time asleep during recorded therapy, before the first session, between sessions and after the final one. It combines overlapping sleep intervals within one selected source. Missing, partial or ambiguous timing can prevent the calculation. A gap in the record alone does not establish what happened.

Enable **Heart rate** or **Blood oxygen** separately. Choose a source for each chart. Dots show individual readings, with the typical interval between readings below. Slide across the charts to compare times. The closest measurement is shown only within a minute of the cursor, with its actual time. No line connects readings across gaps.

## Weekly goal

In the chart view of **History**, expand **Weekly goal**. Turn on **Weekly usage goal**, choose a duration and choose how many of the seven nights should reach it. The window ends on the date selected in History. A confirmed zero counts below the target. Missing, partial, estimated and conflicting records remain unknown. Changing this goal leaves scores and the separate PDF goal alone.

## Missing night

In **Settings → Notifications → Missing report**, choose a time after you normally wake up. The Night card shows the expected machine, the last saved night and the last check when available. A Bluetooth connection can be active while the report is still pending. Tap **Check again** to retry a connected Micro or AirSense when automatic reads are available. Otherwise the app opens the matching connection or import screen. OpenSnooze suggests the machine with the most recent recorded use, even when you’re browsing a different history. On the same reporting date it uses the later session end when both are known. A new sync from an idle machine does not replace a travel night. Tap **Using another machine?** on the card to choose a different one.

If you have two or more saved machines, open **Settings → Machines → Home and travel** and turn on **Use a home radius**. Pick a home machine and a travel machine. Tap the map to place the center or use your current location, choose a radius and tap **Save**. Inside the circle you’ll see the home machine, outside you’ll see the travel machine. If the location is unavailable or too close to the boundary to tell, the last machine you used wins.

The same choice controls **Missing report**, the **Find my Micro** or **Find my AirSense** shortcut on Night, and which saved Micro can reconnect. For example, if Home is your AirSense 11 and Travel is your Micro, returning home switches the shortcut back to the AirSense even if your latest night was on the Micro. This leaves your history filter, Bluetooth pairings and AirSense **Keep connected** setting alone. Location is checked only while OpenSnooze is open. Turn off the radius and save to return to the last-used machine.

<img src="Images/missing.png" width="384" alt="Last contact was today but Last sync was yesterday. Look for Read last 14 days on the AirSense screen.">

1. If you use more than one machine, choose **Settings → Machines → Show nights from → All machines**. Check the dates around the one you expected. An overnight report can have the date you went to bed.
2. For AirSense 11, open **Settings → Connection & activity**. Compare **Last contact** with **Last sync**. Recent contact alone doesn’t mean a new report has been saved. Look for **AirSense nights saved** in **Recent activity**.
3. With the machine idle and nearby, open **Settings → Machines → AirSense 11**. Reconnect if needed, tap **Read last 14 days**, review the dates and tap **Save nights**.
4. If the night is on your iPhone but missing on iPad or Mac, open both apps nearby and tap **Sync now** in **Settings → Nearby sync**. Leave the machine paired with the iPhone.

For other machines, [check the import method](Machines.md#getting-data-in). If the night is still missing, [send feedback](Privacy.md#help-and-feedback) with what you tried. Leave out personal details and sleep results. Review any logs before sending them. To get an email reply, turn on **I’d like an email reply** and send a text-only message.

## Appointment report

<img src="Images/appointment.png" width="384" alt="Select 30d and set the end date. Tap Report, then Share PDF.">

1. If you have multiple machines, open **Settings → Machines**. Choose one machine or **All machines** for a combined history.
2. Open **History**, choose **30d** and tap **Ends** to pick the last date.
3. Beside **Recorded nights**, tap **Report**. Adjust **From** and **Through** independently. Check the number of recorded dates and open **Review travel nights** for the combined view.
4. Optionally set **Personal usage goal** to a duration and percentage. The target rounds up to whole nights. Missing, partial, estimated and conflicting dates are unknown. A confirmed zero falls below the target. The PDF includes the goal only while the switch is on.
5. To add a question, open **History → … → Appointment bookmarks**. Select a bar first or use the period end date. For a specific time, add a bookmark from the graph explorer. Return to the report for the same machine selection and check each bookmark you want to include. Other questions and journal entries stay private.
6. Tap **Share PDF** and choose **Save to Files** or a trusted recipient. Use **Manufacturer reports** for device-specific instructions.

If you have multiple machines, **Combine all machines in PDF** switches the full report to the combined history and adds daily totals, machine names, missing dates and overlap flags. Only bookmarks for the combined history are available in this mode. A total counts once even when the same date has several machine rows. When sessions overlap or lack times, the longest report counts. Review machine names before sharing.

The first page shows averages and usage and event charts. The following pages show individual dates, with an asterisk beside partial nights. The PDF contains personal information. It’s an independent summary. If you need an official compliance report, check what the recipient accepts.

## Backup and restore

<img src="Images/backup.png" width="384" alt="Back up Selected report · JSON with Save to Files. Restore with Import from Files. Keep the file private.">

1. If you have multiple machines, select one under **Settings → Machines**. Back up each machine separately so you keep the original readings for overlapping dates.
2. Open **Settings → Reports & files → Export & share → Selected report · JSON**. Choose **Save to Files** and a private location you control. Repeat for each machine, using distinct filenames.
3. On the new device, choose **Import from Files**. Review the dates and destination machine. If you see **Send this night to my smart home**, turn it off to keep the restore private. Tap **Save nights** for each file.
4. Compare the earliest and latest dates with the old device before deleting anything. Set up connections, reminders and sharing separately on the new device.

Export filenames include the report dates. Keep these files private. The exports are unencrypted. A CSV contains nightly totals and a PDF is for reading. Use JSON to restore detailed reports.

---

<p align="center">
  <strong>English</strong>&nbsp; <a href="../Languages/bg/Guides/Daily.md">Български</a>&nbsp; <a href="../Languages/de/Guides/Daily.md">Deutsch</a>&nbsp; <a href="../Languages/es/Guides/Daily.md">Español</a>&nbsp; <a href="../Languages/fr/Guides/Daily.md">Français</a>&nbsp; <a href="../Languages/it/Guides/Daily.md">Italiano</a>&nbsp; <a href="../Languages/ja/Guides/Daily.md">日本語</a><br>
  <a href="../Languages/ko/Guides/Daily.md">한국어</a>&nbsp; <a href="../Languages/pt/Guides/Daily.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../Languages/ru/Guides/Daily.md">Русский</a>&nbsp; <a href="../Languages/fi/Guides/Daily.md">Suomi</a>&nbsp; <a href="../Languages/uk/Guides/Daily.md">Українська</a>&nbsp; <a href="../Languages/zh-Hans/Guides/Daily.md">简体中文</a>
</p>
