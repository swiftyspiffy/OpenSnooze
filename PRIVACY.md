# OpenSnooze privacy policy

<p align="center">
  <strong>English</strong>&nbsp; <a href="Languages/bg/PRIVACY.md">Български</a>&nbsp; <a href="Languages/de/PRIVACY.md">Deutsch</a>&nbsp; <a href="Languages/es/PRIVACY.md">Español</a>&nbsp; <a href="Languages/fr/PRIVACY.md">Français</a>&nbsp; <a href="Languages/it/PRIVACY.md">Italiano</a>&nbsp; <a href="Languages/ja/PRIVACY.md">日本語</a><br>
  <a href="Languages/ko/PRIVACY.md">한국어</a>&nbsp; <a href="Languages/pt/PRIVACY.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="Languages/ru/PRIVACY.md">Русский</a>&nbsp; <a href="Languages/fi/PRIVACY.md">Suomi</a>&nbsp; <a href="Languages/uk/PRIVACY.md">Українська</a>&nbsp; <a href="Languages/zh-Hans/PRIVACY.md">简体中文</a>
</p>

[OpenSnooze](README.md) · [Compatibility](COMPATIBILITY.md) · [Support](SUPPORT.md) · [Published policy](https://opensnooze.app/privacy)

This policy covers the OpenSnooze app and **opensnooze.app**. References to “this website” and its footer refer to opensnooze.app.

OpenSnooze is a free, independent community app by Cole Jelinek. No OpenSnooze account is needed. We don’t sell your data, show ads or track you across other companies’ apps and websites.

**Your reports stay on your devices unless you choose to share them.** The app can send optional usage counts and feedback to opensnooze.app. Neither is required to use the app.

## Your reports and devices

**Share graph** creates a new PNG with relative time or numbered days. It contains therapy readings and excludes dates, machine names and journal notes. A combined PDF can include the names you gave your machines. Check these before sharing. The experimental AirMini log importer processes text locally, extracts dates and durations for review and leaves the original file where you chose it.

You can keep several machines, compare their histories and add notes and equipment details. Your sleep journal and per-machine equipment log stay on this device. Both are excluded from backup, report exports, feedback and nearby sync. On iPhone and iPad, reports use Apple file protection. On Mac, reports use a private directory in the app sandbox. The report folder is excluded from backups. OpenSnooze does not save your machine’s serial number in the report. Some files and queued updates remain accessible to the app while locked after the first unlock, so chosen background features can work.

To delete saved reports and reminders, open **Settings → Reports & files → Remove all reports and reminders**. Turn off nearby sync on both devices first and remove reports on each one. A copy on another device can sync back. Both removal options clear your journal, parts log, local activity and developer logs, reminders and queued sends. **Remove** keeps Bluetooth listening and live sharing as configured. **Remove and stop sharing** also turns off monitoring and automatic sends. Removing one machine clears its parts log and keeps shared journal entries. This does not erase the machine, your original files, separately saved exports or copies already delivered.

**Settings → Appearance & app lock** lets you require Face ID, Touch ID or the device passcode. This protects the app interface. It leaves background connections, Apple Watch, widgets, Shortcuts, notifications and Live Activities under their own controls.

## myAir account exports and PDF reports

The [myAir account ZIP](SUPPORT.md#myair-account-zip) can contain personal details, device identifiers, notifications and other health information alongside your nightly records. The [sleep therapy PDF](SUPPORT.md#myair-sleep-therapy-pdf) can include your name, date of birth and machine serial number. Keep both files private.

This website doesn’t accept report uploads. Leave the ZIP, its individual files, the PDF and screenshots of these records out of feedback. For an import problem, tell us which format you used, your app version and the error message.

From the ZIP, OpenSnooze reads only the nightly records, achievements and streaks on your device. It skips other files in the archive. Account IDs and machine serial numbers stay out of the saved history.

For PDFs, OpenSnooze saves the summaries and daily estimates without keeping the PDF, your name, birth date or serial number. Removing reports in OpenSnooze leaves your original downloads in Files.

## Connections you choose

- **Bluetooth.** OpenSnooze reads AirSense 11 or Transcend Micro reports. Pairing AirSense can replace another connection. The AirSense key stays in this device’s Keychain. Choose **Forget pairing** to remove it. Optional AirSense listening can detect session changes and save reports in the background. After you save a Micro Bluetooth read, OpenSnooze remembers its Bluetooth identifier locally so it can reconnect while the app is open. Optional **Sync after therapy** lets OpenSnooze reconnect in the background and save new sessions without review. A protected local file holds reports received while locked until you unlock the device. Turn off **Reconnect automatically** in Micro setup to stop these checks. Removing the machine clears its identifier.
- **Home and travel.** If you set a home radius, the app checks your location while open to choose a machine for connection shortcuts, Micro reconnection and missing reports. Background Micro sync can continue using that choice while the device is locked. The saved center, radius and machine choices stay in the protected notebook on this device. OpenSnooze keeps no location history and excludes the circle from reports, sync and feedback. Apple Maps supplies the map in the editor. To remove the circle, turn off **Use a home radius** in **Settings → Machines → Home and travel** and tap **Save**.
- **Löwenstein prisma.** SD and Bluetooth reports are decoded locally. The app displays the last digits of an advertised serial during selection. Saved reports, backups and nearby sync can include a stable digest of the machine number for matching. Treat this as a pseudonymous identifier. They may also include firmware, dated readings, event times and airflow. The code, raw serial, original card files and Bluetooth payloads are excluded. The app-generated key and peripheral identifier stay in this device’s Keychain, accessible after first unlock. **Forget pairing** removes them. Pairing may replace prisma APP. Automatic reads are optional and may run in the background. A pending automatic report can wait in memory until unlock. Only explicitly enabled destinations for this profile can receive a new automatic usage summary. No Löwenstein account or cloud service is used.
- **Luna TravelPAP Bluetooth.** A foreground read uses the advertised name for selection and checks the serial field and firmware in memory. OpenSnooze discards the name, serial and Bluetooth packets. Reports retain daily readings, record numbers, detail counts and available run time. After you save, the app remembers the system Bluetooth identifier and last record position locally. Removing that machine clears the association. No LightTrip account or cloud upload is involved.
- **DreamStation 2 Bluetooth.** You start each read and review completed nights before saving. System pairing can replace another connection. OpenSnooze discards the serial number and doesn’t receive the pairing code. Reports can include a session sequence number and counts for each mask period to match repeat imports. After you save, OpenSnooze keeps a local Bluetooth identifier and positions in the machine’s session history for the next read. These stay out of reports, nearby sync and feedback. Removing the machine clears them. The system manages its own pairing separately.
- **AirMini Bluetooth.** On iPhone and iPad you can request completed sessions while the reader is open. Pairing may interrupt another app’s connection. OpenSnooze never saves the four-digit code. When the accessory supplies a stable identifier, the app stores the pairing key in this device’s Keychain using a hash of the serial number. To remove it, select the connected AirMini and choose **Forget pairing**. Reports go to review before saving. For a saved pairing, **Check machine status** separately requests version and settings data. Only the recognized state and a numeric software version can appear on screen. The app discards the rest and keeps these details out of logs and reports. The optional compatibility check lists Bluetooth services without reading reports. You choose whether to share those details.
- **Luna G3X and G3 BPAP.** A QR+ code can contain therapy data and machine identifiers. Keep codes and pictures private. OpenSnooze reads the code on this device without opening embedded links. It uses identifiers in memory to match parts of a report. It saves only the reviewed daily summaries and report information, excluding the code, photo and identifiers. The original photo remains in your library. A scan does not trigger an automatic smart home send. Optional weekly reminders can show the Luna name on your lock screen.
- **Camera and pictures.** Scanning a [Home Assistant pairing code](Guides/HomeAssistant.md#connect-once) and reading an AirMini Dashboard picture happen on this device. OpenSnooze does not upload these images. Sending screenshots or videos with feedback is a separate choice.
- **HMS-CPAP.** The app requests reports over HTTPS from the server you enter. Its operator can see those requests.
- **SD cards.** OpenSnooze reads the selected folder or ZIP locally. A saved card report includes raw airflow samples, event times and available signals. Original paths, EDF patient identifiers and header text are discarded. Saved waveforms are included in detailed JSON backups and optional nearby sync.
- **Apple Health.** With permission, the app reads sleep stages and, separately, optional heart rate and blood oxygen samples to compare with therapy times on this device. Rest and therapy can also match sleep durations to morning ratings for up to 90 reporting dates in memory. It does not write to Health or include Health samples in reports, smart home updates, usage counts or logs. Revoke permission in Health.
- **Nearby sync.** When enabled on an iPhone and a nearby iPad or Mac, all saved machine histories, including names, dates, graphs and readings, travel directly between them over an encrypted connection. Only a random pairing key uses iCloud Keychain. OpenSnooze does not store health records in iCloud. On Mac, keep the app open and active to sync. On iPhone and iPad, after your first sync, you can enable background transfers, then separately allow [sync while locked](Guides/Devices.md#nearby-sync) on each device. Disable these choices in **Settings → Nearby sync**.

## Optional smart home sharing

Open **Settings → Smart home** to [add a destination](Guides/SmartHome.md#set-up-a-destination). You can choose different machines, events and readings for each connection. The app sends directly to your HTTPS webhook or encrypted MQTT broker. The address and credentials are saved in this device’s Keychain. Keep pairing links, QR codes and broker details private.

Nightly updates can include the report date, partial status, send time, therapy minutes, leak, score, breathing events per hour and mask count. Updates can also identify the score’s source and how the app handled an interval split at noon. Other switches can send session and connection changes with times, or live pressure, leak, breathing rate, tidal volume and ventilation. Selecting individual machines can include a model and a random identifier specific to that destination. The [OpenSnooze integration](https://github.com/swiftyspiffy/hass-opensnooze) can create a Home Assistant device per identified machine. With All machines, the phone device receives the latest accepted values. The app excludes machine serial numbers and Apple Health samples.

Automatic sharing starts off. Pending automatic messages are protected on your device. Session and connection updates expire after 90 seconds and nightly updates after 24 hours. Live readings aren’t retried. If you enable Send after each save, automatic AirSense saves can send without a prompt while locked. Delivery can be delayed or missed. **Test events use example data but can trigger real routines.**

Anyone with access to the receiving service may see or keep these details. To stop sharing, turn off the switches or use **Forget connection**. For MQTT discovery, remove sensors first. Delete copies at the destination separately. To revoke a Home Assistant pairing URL, remove the phone entry in Devices & services. Forgetting on the phone alone leaves the URL active. Recorder history and backups can retain readings. [Replacing a leaked address and managing retained data](https://github.com/swiftyspiffy/hass-opensnooze/blob/main/SECURITY.md).

## What others can see

Under **Settings → At a glance**, you can choose what to share with widgets, Shortcuts and Apple Watch. The score widget can show the date, usage, score, source and partial status. Detailed widgets and the Watch can use up to 14 days of results. When you turn off Watch sharing, check for confirmation or use Clear this Watch → Clear and pause. Widgets can retain their last display until refresh. A Siri shortcut can speak results aloud after authentication. [Choose which displays can show results](Guides/Devices.md#apple-watch-widgets-and-shortcuts). Live Activities can show session times. Local notifications can appear on the Lock Screen and Watch. Review your message and **Show my numbers** in Notifications.

The Watch face has a separate opt-in on your Watch. Its complication uses a protected local copy of the latest date, duration, partial status and estimate flag. Clearing Watch data removes this copy when the Watch receives the request. A morning rating goes from the Watch to the paired iPhone for the selected date and is saved in the phone’s journal. Appointment bookmarks stay local unless individually selected for a PDF. An enabled personal goal appears in that PDF.

CSV, JSON and PDF exports can contain unencrypted health information and machine names. You decide where to save them and who receives them. Shared copies follow the receiving service’s own privacy and deletion rules.

## Optional usage counts

Sharing is off unless you opt in. Choose **No thanks** to skip it. To turn it off later and clear unsent counts, go to **Help & feedback → Privacy & sharing**.

If you agree, the app sends totals for launches, sample previews, saved imports and errors with the app version and build. Newer versions also count views of selected screens and types of errors, such as a connection problem. The app asks again before expanding what you share.

Counts exclude health data, names, device identifiers, machine details, event times, actual error messages and feedback. We keep daily totals for a year. We add up screen views and types of errors across all app versions. We can’t separate one person’s contribution from a total.

## Diagnostics and feedback

OpenSnooze keeps up to 2,000 recent diagnostic steps in memory for two hours or until the app closes. You can review or clear them under **About OpenSnooze → Troubleshooting**. To keep a recording across launches, start a 15-minute, one-hour or 12-hour recording there. The latest 2,000 recorded steps stay on your device until cleared or replaced. Separately, **Connection & activity** retains up to 2,000 events on this device and lets you clear them.

Both log attachments start off. Choose **Include detailed logs** to attach recent steps or a saved recording. **Include app logs** adds the separate activity history. Check each list before sending. Filters only change what you see. Editing the message and reviewing again refreshes the selection. Sending and retrying use the reviewed copy. Feedback delivery events are excluded.

Logs can show screens, features, connection types, session changes, processing counts, errors, operation numbers, elapsed times, device heat and power states. These can reveal how you use the app and how long sessions lasted. Operation numbers link related steps within that report. Current versions share elapsed time from the first included event. Older versions may include clock times. Logs exclude therapy readings, Apple Health samples, journal content, messages, file names, addresses, identifiers, passwords and pairing codes.

In the app, you can include the issue, current screen, app and system versions, recent screen names, optional logs and up to 10 screenshots or videos. Up to two of those files can be videos, each 15 seconds or shorter. If you request a reply, your email address is stored with the message and everything you include. Reports and Health records aren’t attached automatically.

Even without an email address, your words, pictures or voice could identify you. Check the preview, including any audio, and leave out names, contact details, passwords and medical information. The [website form](https://opensnooze.app/feedback) accepts text and an optional reply email. Cole reviews submissions for support and improvements. A private alert links to a new report without the message, email, files or logs. Feedback, attachments and internal notes are scheduled for deletion after 90 days and may be removed sooner.

To request access, correction or earlier deletion, [contact Cole](mailto:swiftyspiffy@gmail.com?subject=OpenSnooze%20privacy) with the approximate date and topic. You don’t need to resend your health data. A submission without contact details can be difficult to identify. Clearing your local logs doesn’t recall a submission.

Services that help operate OpenSnooze must protect personal data to the same standard. Services you connect or send files to yourself are separate. Review their privacy policies before sharing.

## Optional website analytics

Google Analytics is off unless you choose **Allow analytics** in the footer. If you agree, Google receives the public page name and address, browser and device information and your IP address when you connect. We leave out query strings, form entries, app reports and admin pages. Google uses first-party analytics cookies to recognize repeat visits. Advertising features are disabled.

We remember your choice for 180 days in a first-party preference cookie. Choose **Change → Keep off** in the footer to stop analytics and clear those analytics cookies. This choice is separate from sharing usage counts in the app.

## This website and support

The feedback form loads Cloudflare Turnstile to check for spam using browser and network information. The private admin area uses sign-in cookies. The demo uses simulated data and runs locally in your browser. There’s no report upload. Cloudflare and the hosting server process ordinary request details such as your IP address and the requested page. Cloudflare also measures traffic and network errors to operate the service.

If you [email us](mailto:swiftyspiffy@gmail.com?subject=OpenSnooze%20privacy), we receive your email address and message so we can respond. Please leave out health information, reports and pairing codes.
