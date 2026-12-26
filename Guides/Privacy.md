# Your data and support

[All guides](README.md) · [Export and privacy](#export-and-privacy) · [Help and feedback](#help-and-feedback) · [Privacy policy](../PRIVACY.md)

## Export and privacy

**Settings → Appearance & app lock → App lock** and **Help & feedback → Privacy & sharing** offer the same optional lock for this device. It starts off. Verify with Face ID, Touch ID or the device passcode to turn it on or off. Once enabled, OpenSnooze asks you to unlock on launch and each time you return from the background. Cancel to keep the app locked, then tap Unlock to try again.

App lock protects the iPhone and iPad interface. It leaves widgets, Apple Watch, notification previews, Shortcuts and Live Activities under their existing settings. Bluetooth monitoring and smart home delivery can continue in the background.

Use **Settings → Reports & files → Export & share** and select Save to Files. The JSON file exports the selected view. A combined view can contain profile names and does not preserve both originals on overlapping dates. Export each machine separately for a full backup. An individual JSON report contains the normalized history with its source, time zone, event times, traces, measurements, equipment and achievements. It excludes credentials, raw captures, HealthKit samples, server settings, widget preferences and notifications. The format has kind opensnooze and version 1. Dates use Swift Codable seconds since 2001-01-01 UTC. The nightly CSV carries the following columns in order, with a blank for missing observations, flags as 0 or 1, and a YYYY-MM-DD reporting date.

```csv
date,usage_minutes,score,ahi,apnea_index,hypopnea_index,leak_p95_lpm,total_leak_p95_lpm,mask_pairs,provisional,sample,score_source,reading_scope
```

OpenSnooze also reads the earlier 11-column CSV. `score_source` distinguishes `estimated`, `micro`, `myAir`, `mini`, `dashboard` and `imported`. For a noon split, `reading_scope` is `noon_weighted_rates` for combined rates with the first report’s leak, or `noon_machine_day` for machine-day readings. Nightly webhook and MQTT messages may include these fields with the corresponding readings. The value `pdf_chart` marks estimates from myAir PDF charts. A blank scope means no recorded adjustment or chart estimate.

**Remove all reports and reminders** lets you keep Bluetooth monitoring and smart home settings, or select **Remove and stop sharing** to turn off monitoring and automatic sends too. Both options clear queued sends. Neither recalls copies already delivered.

Exports contain unencrypted health information. Store and share them carefully. The report directory is excluded from device backups. By default the local snapshot uses complete file protection, and automatic AirSense saves use a separate file that can be created while locked and reopened after unlock. With locked sync enabled, [iOS file protection after first unlock](https://support.apple.com/guide/security/data-protection-classes-secb010e978a/web) lets OpenSnooze access these encrypted files while locked, including existing reports and new saves. Updates to the widget, Watch and calendar summaries wait until unlock. Sharing the latest night with the optional widget copies the reporting date, usage, score, source and partial status to the protected App Group. Anyone who can see the Home Screen may see those fields. Selecting a machine updates shared views. Removing all reports revokes sharing and clears reminders. iOS controls widget refresh timing.

This app is an independent viewer. Verify results against your source. It provides no medical alarms, treatment advice, compliance certification or machine setting controls.

## Help and feedback

The **Help & feedback** menu is on Welcome and in Settings. Look for the question mark on other screens. **About OpenSnooze** includes Cole’s profile photo, contact links, build number and **Licenses & credits**. Open a Bluetooth reader, library or font to see its source and any bundled license text. You can read the licenses offline.

On the US App Store storefront, About also offers an optional **Buy Me a Coffee** link. It opens Cole’s public page in the browser and unlocks nothing. OpenSnooze has no in-app purchases. The app checks the current StoreKit storefront when About opens, when it changes and before opening the link. The link stays hidden if the storefront is unavailable or outside the US. The storefront is never stored or included in metrics or feedback.

- On first launch, choose whether to share anonymous counts. **Privacy & sharing** lets you change that decision at any time. Counts stay off until you opt in. Anyone who agreed to the earlier four counts is asked again before OpenSnooze sends the expanded set. A prior refusal stays in place. Switching off clears unsent totals and cancels pending delivery.
- **Report this problem** opens a draft with a short description of what failed. **Send feedback** also accepts ideas, questions and general comments. Review the exact text and optional details before tapping **Send**. No therapy files, HealthKit records, device identifiers, pairing credentials, server addresses or raw errors are attached automatically.
- **Include app logs** starts off. Shared logs can reveal session lengths and feature use. Both log attachments omit feedback delivery entries and share one elapsed timeline, starting at zero. The wire format encodes offsets relative to January 1, 1970 UTC. They omit readings, names, machine IDs, URLs, credentials, pairing codes and raw errors. Opening the log in Review shows the exact snapshot sent. Editing and reviewing again refreshes it. Clear local logs under **Settings → Connection & activity**. Logs are separate from anonymous counters.
- For a harder problem, open **Help & feedback → About OpenSnooze → Troubleshooting** below **Licenses & credits**. Pick **15 minutes**, **1 hour**, or **12 hours** and tap **Start recording**. Repeat the problem, return and tap **Stop recording**. The recording can continue across relaunches until the timer ends. It captures only while iOS lets the app run.
- **View developer logs** lets you search, filter by feature and show only problems. The newest 2,000 steps stay on the device until cleared. Entries use fixed labels, UTC times, screen names, operation counts and elapsed milliseconds. For example, a read records the number of Bluetooth fragments, the decode step counts reports, and the clock check records the match outcome. These details can reveal session times. They exclude readings, device IDs, network addresses, raw Bluetooth data and credentials.
- **Review & send developer logs** opens a draft with the developer attachment selected. Describe what happened and tap **Review message** to inspect a snapshot of every included entry. Filtering the viewer does not filter that snapshot. You can change either log selection independently before sending. Regular feedback leaves both off. **Clear developer logs** stops recording and erases the local steps.
- In Debug builds only, **Show splash screen** lets you request support for a machine, app or file type without changing your current setup. You can review each request before sending it. **Preview sharing prompt** leaves your sharing choice unchanged. **Test a night across noon** checks a sample report and can send a local example notification. Smart home tests use your real destination and can trigger automations.
- The email reply switch starts off. Turn it on to send just your message, category and email. Leave it off to attach app and system versions, the current screen and issue, up to five recent screen names during timed diagnostic recording, eligible app logs as of review (up to 2,000 events with elapsed times), and one image. Even without an email, a message or screenshot can identify you. Leave out personal and medical details. The app re-encodes the image without its original file name or metadata. Failed sends stay editable while the form is open. You can retry or copy the text and use the [website feedback form](https://opensnooze.app/feedback). The website opens a blank form. Closing the draft discards it.
- The first time you connect a machine or save an import, OpenSnooze waits for setup and import screens to close, then asks StoreKit once to show a rating prompt. Sample data doesn’t count. Apple decides whether the prompt appears. [TestFlight ignores rating requests](https://developer.apple.com/documentation/storekit/requestreviewaction).

[Back to all guides](README.md)

---

<p align="center">
  <strong>English</strong>&nbsp; <a href="../Languages/bg/Guides/Privacy.md">Български</a>&nbsp; <a href="../Languages/de/Guides/Privacy.md">Deutsch</a>&nbsp; <a href="../Languages/es/Guides/Privacy.md">Español</a>&nbsp; <a href="../Languages/fr/Guides/Privacy.md">Français</a>&nbsp; <a href="../Languages/it/Guides/Privacy.md">Italiano</a>&nbsp; <a href="../Languages/ja/Guides/Privacy.md">日本語</a><br>
  <a href="../Languages/ko/Guides/Privacy.md">한국어</a>&nbsp; <a href="../Languages/pt/Guides/Privacy.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../Languages/ru/Guides/Privacy.md">Русский</a>&nbsp; <a href="../Languages/fi/Guides/Privacy.md">Suomi</a>&nbsp; <a href="../Languages/uk/Guides/Privacy.md">Українська</a>&nbsp; <a href="../Languages/zh-Hans/Guides/Privacy.md">简体中文</a>
</p>
