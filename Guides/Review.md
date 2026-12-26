# Reviewing OpenSnooze 1.0

[All guides](README.md)

OpenSnooze is a free, independent viewer for personal PAP reports. It imports readings, estimates a score if supported, shows trends and can send data to destinations the user selects. It cannot set therapy pressure, make a diagnosis or provide an emergency alarm. Check readings with the original report and talk to a clinician before making medical decisions. This project is independent of the manufacturers and services named here.

See [official machine resources](Hardware.md) for the manufacturer manuals and the separate limits of each reader.

## Try it without a machine

1. On a fresh installation, choose **No thanks** when asked about usage counts. Choose **Explore sample nights**. No account or Health access is needed.
2. Tap the score and each metric on **Night**. Try **History**, a different date and the timeline. Check both a night with detailed signals and one without them. A dash indicates a missing reading.
3. For a saved history, use a separate installation without personal reports, nearby sync or smart home connections. In Files, unzip the review attachment. Select **Import from Files** on Welcome or in **Settings → Reports & files**. Choose [Review-Synthetic.csv](../Examples/Review-Synthetic.csv). It contains seven invented nights and deliberately imports as an ordinary report so that sharing controls can be tested. Never mix it into a personal history.
4. Review the dates and save. January 7 shows 6 h 45 min of use, an imported score of 98, 1.2 events per hour, leak of 7.2 L/min and one mask pair. This file has no individual event times, sleep stages or waveforms.
5. On iPhone, choose **Settings → At a glance → Apple Watch** and open the companion on a paired Watch. Test widgets separately. Turning on app lock protects the phone or tablet interface. Review each surface’s visibility before enabling it.
6. Open **Settings → Smart home → Automation simulator** to explore locally. For a real transmission, use an isolated HTTPS webhook or MQTTS broker and a receiver with no real actions. The optional [Home Assistant integration](https://github.com/swiftyspiffy/hass-opensnooze#install) is public. Try [a connection check](HomeAssistant.md#connect-once) before [simulating events](SmartHome.md#test-events). A test event can change a real sensor or run a routine.
7. Only on the dedicated review installation, remove test reports in **Settings → Reports & files**. Delete the downloaded files, destination copies and any test sensors separately.

## Reading the results

- Usage is time on therapy. A person can be awake while using a machine. Sleep stages are a separate, optional read-only comparison from Apple Health. The app requests sleep analysis for the selected interval and does not write Health data.
- The [OpenSnooze estimate](Nights.md#opensnooze-estimate) combines usage, 95th percentile unintentional leak, events per hour and mask pairs. The published breakdown and boundary tests document the approximation. Imported manufacturer scores can differ. No claim of clinical validation is made. Total leak, which includes intentional vent flow, is a separate quantity.
- Compare the source date, time zone, missing values and partial status. For a continuous AirSense session split at noon, add only the minutes the machine reported. In the fictional example, 06:29–11:59 and 12:00–12:18 add up to 348 minutes (5 h 48 min). The one-minute gap does not count toward usage.
- The [compatibility guide](../COMPATIBILITY.md) distinguishes Bluetooth reads, file imports, screenshot recognition and HTTPS servers. AirMini Bluetooth diagnostics are excluded from the release build. HMS-CPAP requires a user-configured server. An account with a machine manufacturer is unnecessary for the built-in examples.

## Background and privacy checks

| Feature | Enable and verify | Stop and verify |
| --- | --- | --- |
| AirSense 11 | With a compatible idle machine, review the warning that pairing may replace a client. Enable **Keep connected**. Verify that the first observation, a disconnect and a reconnect do not create a false start or end. Test optional automatic saving separately. | Turn listening off. Confirm no further automatic reads. Forget the pairing on the test device when finished. |
| Transcend Micro | After a session, connect and read completed sessions. Compare times and total leak to an independent report from the same unit. | Leave the reader. Verify no continuing discovery. |
| Nearby reports | Enable **Sync iPhone & iPad** on both devices, beginning with iPhone. First sync while both are open. Test **Try in the background** separately and explicitly enable locked sync only for a device that may share while locked. Only the pairing key uses iCloud Keychain. Report transfer is direct over authenticated TLS. | Disable background sync. Confirm the filtered scan and advertising stop. Disable sync on both devices before deleting test data. |
| Smart home | Check an isolated secure destination. Test machine filtering, replacing an address and offline recovery. Automatic nights expire after 24 hours and session events after 90 seconds. Tests and live readings do not retry. | Confirm insecure legacy addresses can be edited but do not transmit. Verify that invalid certificates and redirects fail. Forget the test connection after removing any discovery sensors. |
| Logs and feedback | Open a problem report before starting a recording. Confirm both log switches start off. Enable **Include detailed logs** and review **Recent steps**. Under **Help & feedback → About OpenSnooze → Troubleshooting**, start timed diagnostics. Check the indicator and Stop action. Open **Review & send developer logs**, opt in and switch between the two sources. Check each attachment separately and together. Filtering must leave the full selection intact. Verify email replies include only topic, message and email. | Stop capture and verify the saved recording stops growing while recent steps continue. Relaunch to verify only the recording persists. Clear developer logs separately from **Connection & activity**. Cancel the draft. Decline usage counts and verify no metrics upload. |
| Bedside | During a real overnight test, record device, OS, duration and battery change. Exercise light and dark modes, charging and unplugging, Low Power Mode, display fade, larger text and a short reconnect. | Verify normal Auto-Lock after leaving, editing, backgrounding, exceeding the reconnect grace period or ending therapy. Serious or critical thermal state must release the idle timer. Do not deliberately heat hardware. |

Nearby discovery uses pairing-specific Bluetooth service filters, with foreground advertising limited to 60 seconds per attempt. The app limits a background exchange to 18 seconds and honors earlier OS expiration. Confirm with a device trace that disabling both sync options prevents discovery after relaunch. Background refresh, Bluetooth wakeups and locked operation are best effort. Do not use an automation as a safety check.

The [privacy policy](../PRIVACY.md) covers optional counts, support data, on-device logs, retention, disclosure and removal. Compare the signed archive to the [manifest](../App/PrivacyInfo.xcprivacy) after any SDK change. Check that the release candidate matches the [App Store privacy answers](https://developer.apple.com/app-store/app-privacy-details/).

- **Linked** covers Email Address and Customer Support. A request for a reply saves the email and message together. Verify the server rejects any such request that also includes attachments, app details or screen context.
- **Not linked** covers Health, Photos or Videos, Product Interaction, Performance Data and Other Diagnostic Data. Optional logs can reveal session lengths. Verify elapsed offsets and the exclusion of feedback delivery entries on both log attachments. Apple Health samples stay on the device. Confirm the app strips image metadata and excludes contact, device and account identifiers before uploading diagnostics.
- All categories serve app functionality. Product Interaction and Other Diagnostic Data also serve analytics. Keep counts separate from support reports and never try to identify a sender. No category is used for tracking.

## Before a release

- Use a clean installation and a normal upgrade separately. Check that an upgrade preserves the selected machine and destinations. On a reinstall with retained credentials, confirm the local test receiver stays quiet until you opt in again. Test removal with and without **Remove and stop sharing**.
- Take a test Watch offline. Disable sharing, relaunch the phone app and check that removal stays pending. Reconnect the Watch and wait for its acknowledgment. Test **Clear this Watch** while the phone is unavailable.
- With VoiceOver and large text, try setup, importing, pairing, charts, feedback, exporting and both removal options. Repeat in light and dark appearance with increased contrast. Check phone portrait and landscape, Duo inside and outside, iPad windows and Watch. Verify that the timed recording notice and Stop action remain accessible through sheets and after foregrounding.
- The optional internal build flag `OVERNIGHT_TEST` enables a local Bedside battery log. Confirm the battery icon, inspect a report in **Send feedback** and check that turning on email replies excludes it. Compare unplugged runs at the same brightness with and without the screen awake, live readings and nearby sync. Check interruption, temperature and charging intervals. Build without this flag for distribution.

## Release evidence

- Keep the [Bluetooth and BigInt notices](../App/AirSenseNotices.txt), [MQTT and Promise notices](../App/MQTTNotices.txt) and [Manrope license](../App/ManropeLicense.txt) available offline in **About OpenSnooze → Licenses & credits**. Review the resolved dependency versions against these notices. Keep third-party permissions and service terms in private release records. A code license does not confer endorsement, permission to use a brand logo or rights to proprietary services.
- Keep [Apple device frames](https://developer.apple.com/design/resources/) in finished promotional images of the matching Apple device running OpenSnooze. Use the supplied frame unmodified and scale it proportionally. Follow the terms supplied with each download and [Apple’s marketing guidelines](https://developer.apple.com/app-store/marketing/guidelines/). Leave source templates and font files out of the app and repository.
- Use [SF Symbols](https://developer.apple.com/sf-symbols/) through system APIs for interface elements. Keep the app icon and brand artwork original. Check individual symbol restrictions in the SF Symbols app. Exclude Apple resources, third-party marks and separately licensed materials from any license grant for our own code.
- The U.S. [AirSense 11 model 39001 listing](https://accessgudid.nlm.nih.gov/devices/00619498390014) and [FDA report 12912717](https://api.fda.gov/device/event.json?search=mdr_report_key%3A12912717&limit=1) cross-reference [K203126, S10 Kirra](https://www.accessdata.fda.gov/cdrh_docs/pdf20/K203126.pdf). The report provides a model reference only. The [Transcend Micro device record](https://accessgudid.nlm.nih.gov/devices/M950303069) lists [K132127, Transcend Auto](https://www.accessdata.fda.gov/cdrh_docs/pdf13/K132127.pdf). These documents concern specific U.S. hardware. They do not establish worldwide authorization, interoperability or the app’s regulatory status.
- Before submission, verify model and territory coverage, obtain applicable manufacturer evidence and prepare physical pairing demonstrations using test data. Keep private addresses, serial numbers, codes and personal reports out of recordings. See [Apple’s review guidance](https://developer.apple.com/app-store/review/).
- Check the signed app, widget and Watch versions, signing and privacy manifests. Confirm the active encryption declaration covers Bluetooth authentication and encryption, local storage and the nearby TLS connection. Verify its status with Apple separately from build processing. Run the signed candidate on real devices before release. Keep manual release enabled until the remaining checks are complete.

---

<p align="center">
  <strong>English</strong>&nbsp; <a href="../Languages/bg/Guides/Review.md">Български</a>&nbsp; <a href="../Languages/de/Guides/Review.md">Deutsch</a>&nbsp; <a href="../Languages/es/Guides/Review.md">Español</a>&nbsp; <a href="../Languages/fr/Guides/Review.md">Français</a>&nbsp; <a href="../Languages/it/Guides/Review.md">Italiano</a>&nbsp; <a href="../Languages/ja/Guides/Review.md">日本語</a><br>
  <a href="../Languages/ko/Guides/Review.md">한국어</a>&nbsp; <a href="../Languages/pt/Guides/Review.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../Languages/ru/Guides/Review.md">Русский</a>&nbsp; <a href="../Languages/fi/Guides/Review.md">Suomi</a>&nbsp; <a href="../Languages/uk/Guides/Review.md">Українська</a>&nbsp; <a href="../Languages/zh-Hans/Guides/Review.md">简体中文</a>
</p>
