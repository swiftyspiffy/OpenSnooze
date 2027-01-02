# Your nightly report

[All guides](README.md) · [Read a night](#reading-a-night) · [Score](#opensnooze-estimate) · [Journal and equipment](#journal-and-equipment) · [Bedside mode](#bedside-mode) · [Notifications](#notifications)

## Reading a night

Swipe across the score card or use the date arrows to move between recorded nights. Tap **Latest** to return to your most recent report. Tap the date for the calendar. Switch between **Score** and **Hours** when scores are available. The rings show scores out of 100. If the report has no scores, the tiles show therapy time. Tap the score to see its breakdown. The sky follows the local time on your device.

Tap the score for an animated breakdown when the component readings are available. Small graphs beside the four measurements cover seven reporting dates, leaving gaps for missing readings. Calendar tiles use a dashed outline for partial nights, plain dim dates for missing reports and a plane for use of a travel machine. A plane means the source was an AirMini or Transcend Micro, even if you were at home.

For a simpler dashboard, choose **Settings → Customize Night → Just the numbers → Done**. This shows usage, events and leak, with the scores and milestones hidden. **Restore my layout** brings back your previous cards. Your milestones are still in History.

Tap **Events / hour** to see the rates your machine reports and counts from any timed events it recorded. A partial timeline can have fewer events than the full report. Tap **Leak** or **Mask seal** to see additional readings. If a graph is available, tap the time of the highest sample to inspect the surrounding 30 minutes. **Night details** also shows the mean and range of recorded pressure samples when available. A machine can miss peaks between samples.

Tap **What changed?** on a completed night to compare it with up to 30 earlier nights. Each measurement needs at least five prior nights with that reading. The shaded range in History shows the middle half of your own readings. A solid line appears when those values match. The range describes your history and doesn’t set a treatment goal.

Slide along **Nightly timeline** or tap **Next event** to see what happened at that time. Saved signals and available sleep stages follow the same time marker. Open **Compare overnight signals** or **Sleep Stages** and drag across a graph to line up readings. Stage comparisons need Apple Health access. Signals require timed samples from an import or an AirSense with **Live readings** and **Save overnight graphs** enabled. Daily averages alone can’t produce a timeline.

**Night details** shows up to three highlights. For AirSense 11, these are the typical (median) breathing rate, mask leak and mask pressure when available. The mask seal score still uses the 95th percentile leak. Tap the card for therapy minutes by hour, available live or imported signals and the complete list of readings. Only sessions with known start and end times contribute to the hourly graph.

Open **Night → … → Compare nights** and tap either date to change it. Signed changes show how the second night differs from the first when readings are comparable. **Settings → Customize Night** lets you drag cards into order or tap one to pin or hide it. The layout stays on this device. **Milestones** shows 16 built-in awards alongside imported milestones. Use **Show nights from** to review one machine or **All machines** without changing your Night selection. Only completed nights count. You can earn awards for 3, 7, 14 or 30 nights in a row, for 1, 10, 30, 50, 100, 180 or 365 total nights, for 100, 500 or 1,000 hours of therapy, for a perfect score and for your first travel night. OpenSnooze keeps the dates, writes its own titles and descriptions, and uses a general message for milestones it doesn’t recognize. This applies to saved histories and new exports, too. A travel night means a recorded night on a Transcend Micro or AirMini.

On iPad and Mac, a wide window keeps the calendar beside the report. Choose **Hide calendar** to make room for charts, then select the report date to bring it back. Narrow windows switch to a single reading order. History gives charts extra space, and Settings and Equipment use two columns when they fit.

With a keyboard, use **⌘1–4** for Night, History, Equipment and Settings. **⌘←** and **⌘→** move between recorded nights. **⌘O** opens the file picker. You can also drop one supported report file from Finder or Files onto the app. Review it before saving. Use the dedicated SD card importer for card folders and recordings.

Each device keeps a local library. For the same reports on multiple devices, use [nearby sync](Devices.md#nearby-sync) with an iPhone or transfer an OpenSnooze JSON backup.

## Exploring graphs on iPad and Mac

Choose the waveform button in **Night** to open **Explore graphs**. For two nights, open **Compare nights** first and choose the same button. Both nights need timed signals or events. Elapsed time uses the first recorded therapy interval, falling back to the first timestamp. Clock time aligns both nights at noon in your device’s current time zone. Session and event times also use your device’s time zone. Report dates and the sessions included in each night still follow the original report. Across a daylight saving change, the graphs preserve the actual time between samples.

- Hover or drag to line up the readings. Pinch, scroll over a plot, or use the magnifying glasses to zoom. The diagonal arrows expand one graph. Press **Done** to return.
- Turn on **Range** and drag across a plot. Each signal shows the count, sample mean and minimum–maximum for that interval. Event counts include the recorded timeline markers. Gaps stay empty. Select **Zoom to selection** for a closer view.
- Tap a marker or choose an item from **Events**. The inspector stays on that event while you move the cursor. Recorded airflow appears only when the source includes a waveform for that time.
- On a saved night, place the cursor with your finger or Apple Pencil and tap the bookmark. A double-tap on a compatible Pencil over the graph also opens the timestamped appointment note.

In **History**, choose **Table** to search by date or machine. Select a column heading to sort, drag its edge to resize, and use **Columns** to reorder, hide or reset columns. The calendar’s measure menu also includes AHI, leak, total leak, therapy pressure and machine. Therapy pressure is the mean of recorded therapy pressure samples in cmH₂O. A dash indicates an unavailable value.

## OpenSnooze estimate

The **OpenSnooze estimate** is our own score out of 100. OpenSnooze calculates it on your device for new and previously saved AirSense 11 Bluetooth reports. Tap the score on the Night screen to see how the four readings add up. Scores supplied by other apps can differ and keep their original source labels.

| Measurement | Points |
| --- | --- |
| Usage | Under an hour earns 0. Otherwise round minutes divided by 6 to the nearest point, with halves up, capped at 70. |
| 95th percentile leak | Below 17 L/min earns 20. Deduct one at 17 and another every 2 L/min, down to 0 at 55. |
| Events per hour | Start at 5 and deduct one at each of 7, 10, 13, 16 and 19. |
| Mask on/off count | One or two earns 5, three earns 4, four earns 3, five earns 1, and six or more earns 0. |

An empty day still in progress is skipped when a previous night is available. A completed zero-use day earns 0. A night with usage needs all four measurements. OpenSnooze preserves supplied scores and skips combined sessions. The estimates follow your existing widget, Watch, notification and smart home sharing choices. Loading older nights does not send them again.

## Micro estimate

For new and previously saved **Transcend Micro** nights, the app adds usage (70 points), events per hour (5) and completed therapy sessions (5). Session counts use the same point bands as mask on/off counts above. The Micro reports total leak, which includes mask vent flow. The app shows that reading separately and leaves it out of the score.

OpenSnooze divides the sum by 80, multiplies by 100 and rounds to the nearest whole point. For example, six hours, two events per hour and one session earn 60 + 5 + 5 points. That gives 70/80, displayed as **88/100**. Missing AHI or session count leaves the night unscored. History keeps Micro estimates separate from other score types when calculating averages and differences.

On the Night screen and in History, the ring fills in proportion to the score. The moon changes from a violet crescent to blue at 80, mint at 90 and peach at 97. OpenSnooze gives 100 a full golden moon. The animation respects Reduce Motion. Partial nights use provisional wording. An AHI above 5 or a 95th percentile mask leak of at least 24 L/min prompts a closer look at the relevant reading. The leak rule excludes total leak. The score describes recorded therapy and cannot measure sleep quality.

### Share one graph

Tap **Share graph** in the History chart or beside a signal in **Explore graphs**. For part of a night, zoom in or turn on **Range** and drag across the graph first. A selection takes priority over the visible window. Review the image before sharing. The PNG uses elapsed time or numbered days and excludes calendar dates, profile names, journal entries and Apple Health readings. The graph still contains personal therapy data.

## Journal and equipment

- **History → … → Sleep journal** saves tags and a note for the chosen date across machines. In **History → Journal & comparisons**, use **+** to pick a date and write or edit its entry. Drafts survive app lock and sync, but closing the app can discard them. In **History → Journal & comparisons**, select a tag to compare completed therapy nights with other journal entries. Unlogged dates are excluded.
- In the journal, enter a **Mask name** or choose a mask from earlier entries or the equipment log. **Equipment → Compare masks** and **History → Journal & comparisons → Compare masks** show usage, event rate, leak and morning ratings for each mask you logged. The count next to each average tells you how many nights had that reading. Total leak and mask leak are kept separate. A mask applies to the whole journal date across machines. Leave it blank if you switched masks that night.
- **History → Journal & comparisons → Rest and therapy** groups the most recent 90 reporting days by morning rating. Expand a group’s recorded nights to see individual dates. On iPhone and iPad, turn on **Include Apple Health sleep** to compare recorded time asleep from one source. The app merges overlapping sleep samples and leaves missing readings blank. The averages describe your records and cannot explain what caused a difference.
- **Equipment → Equipment log & spares** records first use and replacements by machine. Enter the date shown on the first report using that part. Usage counts all recorded minutes on that machine from the latest replacement, including partial nights. Expand the part and tap a date to compare up to 14 completed therapy nights before and after it. The change date counts as after. If you rated your mornings, the comparison shows the average rating and number of rated nights on each side. If you log a replacement by mistake, tap **Undo replacement** to restore the previous dates and spare count. You can also compare any date from History.
- Expand a part and tap **Spares & usage goal** to count the extras you have on hand. Choose **Notify when low** for a reminder at your chosen level. When recording a replacement, leave **Take one from my spares** on if you used one. Entering the same date twice uses only one spare.
- The journal and equipment log stay on this device in a protected file excluded from backups, report exports, feedback and nearby sync. Deleting all reports clears both. Deleting one machine removes its parts and keeps shared journal entries.

## Bedside mode

<img src="Images/bedside.png" width="384" alt="A dim clock showing 10:30 with Keep screen on switched on.">

To go straight to the clock, say “Siri, open Bedside Mode in OpenSnooze” or choose **Open Bedside Mode** in Shortcuts. Unlock OpenSnooze if prompted. You can open the clock before therapy starts. The shortcut doesn’t start the machine.

1. [Connect your AirSense 11](Machines.md#airsense-11-pairing) and turn on **Keep connected**. Bedside opens when the machine confirms therapy and OpenSnooze is active and unlocked. If you set a delay under **Confirm start after**, Bedside waits for confirmation.
2. Tap **Done** to leave Bedside for this session. To disable automatic opening, go to **Settings → Customize Bedside → Style**, turn off **Open Bedside when therapy starts** and tap **Save**. Tapping a **Session started** notification opens Bedside even with that setting off. Unlock the app first if prompted. You can also open it from **Night → … → Bedside mode** or **Settings → Connection & activity → Bedside mode**.
3. Swipe up to brighten Bedside or down to dim it. The sun button switches between dim and full brightness. The app remembers the level without changing your phone’s brightness.
4. Tap the clock or readings to cycle through this design’s colors and reveal the controls. **Keep screen on** keeps Bedside awake during therapy. Controls fade after eight seconds unless you disable fading or use VoiceOver or Switch Control.

**Taking a break?** Bedside shows **Therapy paused** and holds the timer. Resume in under five minutes to continue from the same time. The original start time stays visible and the break adds no therapy time. You can change the allowance under **Settings → Connection & activity → Allow a break of**. The nightly report still shows the intervals recorded by your machine.

**Live readings** require both **Settings → Connection & activity → Live readings** and **Customize Bedside → Readings → Show live readings**. Choose which readings to show. Portrait and landscape use the same selection. A dash means that reading is missing.

On iPad, turn on **Landscape dashboard** in **Customize Bedside → Style**, then use a wide landscape window. The dashboard shows the time, session length, mask pressure, leak and breathing rate. It uses the connection’s **Live readings** setting independently of the standard face. The optional pressure line uses up to five minutes of fresh readings held in memory. A stale or interrupted stream clears it.

**Tent mode** puts the clock, therapy timer, status and selected readings on black in compact iPhone landscape. On iPhone Duo with iOS 27.1 or later, it appears only when the hinge is partially open. To use your regular design instead, tap the screen name and turn off **Tent mode in landscape**.

Open **Settings → Customize Bedside** or tap **Customize** in Bedside. Tap the design name to switch, duplicate, rename or reset designs.

- In **Style → Main color**, tap a swatch to select it. Choose **Edit color** or **Add color**. Drag across the spectrum, tap a preset or open **Advanced** to enter a six-digit hex code or RGB values from 0 to 255.
- Use **…** to move or remove the selected color or reset the palette. Keep one color to stop the clock from changing color when tapped.
- In **Layout**, drag to reorder or tap an item to change its size, alignment or color. Individual colors stay fixed when you cycle the main color. Turn on **Use main color** to include an item again.

Tap the preview for a full-size sample. Tap **Save** to keep changes on this device.

During a Bluetooth interruption, Bedside mode shows that it’s checking therapy for up to two minutes. If the same machine confirms ongoing therapy during that window, the clock keeps the original start time. A longer gap starts a fresh clock when therapy is detected again. Leaving Bedside mode or ending therapy releases the screen. Lock Screen and StandBy use the separate Live Activity setting.

If the screen goes dark overnight, open **Settings → Connection & activity → Recent activity** and set **Filter** to **Bedside mode**. **Bedside · Auto-Lock allowed** shows when and why OpenSnooze stopped keeping the screen awake. **Bedside · Keeping screen awake** shows when it started again. These entries describe what the app requested. They can’t tell you whether the phone actually locked.

The last 2,000 activity events stay on your device across launches. To report an overnight issue, choose **Help & feedback → Report a problem**, turn on **Include app logs** and tap **Review message**. You can inspect the full activity log before sending. The filter only affects the on-screen list. No developer recording is needed.

## Reports and alerts

**Night** shows therapy duration, available scores and component points, event counts, timed intervals, measurements and an event list. Local estimates, CpapDash and imported myAir scores have separate labels. Missing measurements remain blank. Choose a signal, then touch the chart to inspect its nearest sample. The charts use data supplied by the selected source. For example, a summary file cannot supply a breathing waveform. Tap the score for the point breakdown or a metric for an explanation, the latest reading and a 14-day chart. Changes compare with the preceding night with recorded use, skipping blank days and incompatible measurements. The moon and stars move while the app is active unless Reduce Motion is enabled.

**Sleep Stages** shows a preview when Apple Health provides sleep data. Tap to connect, change the source or compare with the recorded therapy sessions. This read-only view starts at local noon in the reporting time zone, selects one source at a time and counts overlapping sleep only once. It excludes in-bed entries and keeps Health samples out of exports.

**History** has a calendar, a list, 7/30/90/365-day comparisons and a PDF for the selected period. Averages include only nights reporting that measurement. Signal trends average the samples for each night before averaging across nights. No interpolation fills missing nights. Streaks and achievements appear when provided.

Dashed lines give context. The [adult sleep study reference](https://pmc.ncbi.nlm.nih.gov/articles/PMC10359192/) is 5 events per hour. The [ResMed unintended leak references](https://pmc.ncbi.nlm.nih.gov/articles/PMC5447296/) apply to the nightly 95th percentile for nasal and full-face masks. Total leak includes vent flow and uses the user’s own average. Usage and mask on/off lines explain the estimated scoring rules where applicable. These comparisons do not set individual treatment goals.

### Notifications

Open **Settings → Notifications** or **Help & feedback → Notifications** on the welcome screen. Each alert is optional. Choose one, edit the title, message and sound, then tap **Turn on**. **Send this preview as a test** sends a one-time test without enabling the schedule. Anyone who can see Lock Screen previews may see the message and numbers. New alerts keep results private. Turn on **Show my numbers** to choose readings, or turn it off to omit dates and numbers. Existing selections are preserved. Check your custom text too. Tap a summary to open its night, a recap to open its seven-day chart, or a low-stock alert to see the part. Unlock the app first if prompted.

- **Add summary** and **Add recap** let you set up to four additional schedules, each with separate days, timing, wording, readings and sound. Open an additional schedule to edit or remove it.
- **Missing report** checks yesterday’s reporting date across your machines. Choose a time after your usual wake-up. Tap the reminder to open the machine you last used. You can also [set a home radius](Daily.md#missing-night). Reminders are planned one week ahead and refreshed when you open the app and save reports.
- **Sleep summary** can arrive at a local time every day or on selected days. For example, choose Tuesday and Friday at 8 AM. The next summary uses the most recent night dated on or after the previous scheduled day. With no qualifying report, that delivery is skipped.
- **After saving a report** starts a timer on a confirmed import or an automatic AirSense save. Choose hours and minutes, or zero for immediate delivery. A newer save replaces the pending summary. The selected weekdays apply to delivery, including delays that cross midnight.
- **After a session ends** uses a stop detected by AirSense 11 or HMS-CPAP. A restart cancels the wait. With **Keep connected** on and readings selected, OpenSnooze asks the AirSense for a matching report. If automatic saving is off, the read only fills in the notification. It does not save or forward a report. For HMS-CPAP, save a fresh report during the wait. If they’re late, the message can include the session time OpenSnooze observed when **Duration** is selected. A matching report can update that message quietly for two hours if it is still in Notification Center. Closing the connection before a stop prevents detection.
- **7-day recap** averages the readings available for each measurement over the seven reporting dates before the chosen day. Missing days are skipped. A recap requires at least one recorded night. Duration means machine usage. AHI, leak, score and mask on/off counts appear only when available and selected. Partial nights are labeled.
- In **Bedtime**, turn on **Skip if therapy has started** to skip the next reminder when OpenSnooze observes AirSense 11 or HMS-CPAP therapy within six hours beforehand. Monitoring must be active. OpenSnooze schedules the same weekday for the following week and restores its repeating schedule on a later session or app visit.
- **Bedtime** and **Equipment care** repeat on the selected weekdays until disabled. **Replacement dates** uses the same 9 AM reminders as Equipment. You can also customize alerts for a saved report and the start and end of a session.

OpenSnooze schedules notifications locally. Fixed-time summaries use saved reports. They do not automatically sync a machine or fetch new data at delivery time. Changing the selected report refreshes calendar summaries. Removing a machine clears equipment reminders. Removing all history also turns off summaries and scheduled reminders.

AirSense monitoring subscribes to state changes and rechecks every minute in the foreground. Background listening is opt-in and relies on Bluetooth updates. A link loss never counts as a stop. If therapy ended during a gap, a reconnect can recover the matching night without replaying a live automation. Mask fit tests and test drives are excluded. **HMS-CPAP → Watch this session** checks the realtime endpoint every 15 seconds while that screen is open and active. The first observation and reconnections establish a baseline. HMS checks pause when the phone is locked.

[Back to all guides](README.md)

---

<p align="center">
  <strong>English</strong>&nbsp; <a href="../Languages/bg/Guides/Nights.md">Български</a>&nbsp; <a href="../Languages/de/Guides/Nights.md">Deutsch</a>&nbsp; <a href="../Languages/es/Guides/Nights.md">Español</a>&nbsp; <a href="../Languages/fr/Guides/Nights.md">Français</a>&nbsp; <a href="../Languages/it/Guides/Nights.md">Italiano</a>&nbsp; <a href="../Languages/ja/Guides/Nights.md">日本語</a><br>
  <a href="../Languages/ko/Guides/Nights.md">한국어</a>&nbsp; <a href="../Languages/pt/Guides/Nights.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../Languages/ru/Guides/Nights.md">Русский</a>&nbsp; <a href="../Languages/fi/Guides/Nights.md">Suomi</a>&nbsp; <a href="../Languages/uk/Guides/Nights.md">Українська</a>&nbsp; <a href="../Languages/zh-Hans/Guides/Nights.md">简体中文</a>
</p>
