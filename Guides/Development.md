# Development

[All guides](README.md) · [Build and test](#build-and-test) · [Translation](#translating-the-app) · [AirMini](#checking-airmini-bluetooth-compatibility) · [DreamStation 2](#dreamstation-2-bluetooth) · [Client API](#client-api) · [Review checklist](Review.md)

## Build and test

Open OpenSnooze.xcodeproj in Xcode. The iOS app uses HealthKit. The iOS and Mac apps, widgets, Watch app and complication use group.com.swiftyspiffy.OpenSnooze. Enable the group for the Watch app (com.swiftyspiffy.OpenSnooze.watchkitapp) and its WidgetKit extension (com.swiftyspiffy.OpenSnooze.watchkitapp.NightComplication). Both need distribution profiles. XcodeGen regenerates the project from project.yml when the file list or build settings change. Only synthetic data belongs in this repository.

For macOS 15 or later, select **My Mac (Mac Catalyst)** with the OpenSnooze scheme. The app and widget use the same bundle identifiers and App Group as on iOS. Use a Mac signing profile with the group enabled for each target to test sharing. Only the iOS build embeds the Watch app. The Mac build uses the Mac interface idiom and a sandbox with access to user-selected files, printing, Bluetooth, location and outgoing connections. XcodeGen embeds the MacTools bundle only for Catalyst. Its AppKit implementation handles the menu bar, window frame, Save As and print panel through the shared DesktopInterface protocol. Check that the signed Mac build loads the bundle and that the iOS build omits it.

The owner can run [Source guard](https://github.com/swiftyspiffy/OpenSnooze/actions/workflows/manual-source-guard.yml) on `main` with **Run workflow**. Each check needs a fresh request. The dedicated Linux runner checks committed history for ignored files and common credential patterns, then validates translations. Keep real therapy data out of every commit. The reviewed synthetic CSV is the only exception for ignored files.

To check a full clone locally, run `python3 -I .github/scripts/check_source.py` and the [translation checks](#translating-the-app).

The English guide pictures use the same SwiftUI views as the app. After changing an example, run the command in [RenderExamples.swift](RenderExamples.swift) on a Mac and commit the updated images.

```sh
swift test
xcodebuild -project OpenSnooze.xcodeproj -scheme OpenSnooze -configuration Debug -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
xcodebuild -project OpenSnooze.xcodeproj -scheme OpenSnooze -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
xcodebuild -project OpenSnooze.xcodeproj -scheme OpenSnooze -configuration Release -destination 'platform=macOS,variant=Mac Catalyst' CODE_SIGNING_ALLOWED=NO build
```

We adapted the AirSense Bluetooth protocol and summary decoder from Marcelo Oliveira de Araujo’s MIT-licensed [hass-resmed-airsense project](https://github.com/maroliar/hass-resmed-airsense/tree/01dae572e9fe0732905e11427fed826266f91354). The OpenSnooze Swift implementation uses BigInt 6.0.1, CryptoKit, CommonCrypto and Security. See [third-party notices](../App/AirSenseNotices.txt). The tests use synthetic pairs, encrypted frames, session changes, restored monitoring state and summary fragments. Never commit real pairing material or therapy captures.

We wrote the Transcend Micro reader in Swift using [sjbowden’s public protocol notes](https://github.com/sjbowden/transcend-mini-CPAP/blob/main/PROTOCOL.md). Neither Bluetooth reader links a manufacturer SDK.

The data layer has been exercised against a local HMS-CPAP 9.1.1 instance seeded with synthetic sessions, plus myAir account ZIPs, PDF and JSON reports and Transcend Micro captures. Direct Bluetooth reads, HealthKit, widget refresh and notification delivery need testing on a signed device.

## Translating the app

The app, Watch app and widgets share [Localizable.xcstrings](../Localization/Localizable.xcstrings). The iOS app also uses [InfoPlist.xcstrings](../Localization/InfoPlist.xcstrings) for permission prompts and [AppShortcuts.xcstrings](../Localization/AppShortcuts.xcstrings) for Siri phrases.

Use SwiftUI string literals or `String(localized:)` for complete phrases. Keep identifiers, export fields and event names stable. For labels derived from stored values, add a manual entry and use `localizedTitle` or `localizedLabel` at the point of display. Check the context before translating terms such as leak, pressure and session. The initial translations were machine-assisted and need native-speaker review.

Build in Xcode to extract new strings. Run these checks from the project root with Python 3.9 or later.

```sh
python3 tools/localization/validate_catalog.py
python3 -m unittest discover -s tools/localization
```

To check the strings extracted by the compiler and the translations in all three built bundles, add `-derivedDataPath build` to the Debug simulator build above, then run

```sh
python3 tools/localization/validate_catalog.py \
    --stringsdata-root build/Build/Intermediates.noindex/OpenSnooze.build \
    --app build/Build/Products/Debug-iphonesimulator/OpenSnooze.app
```

An optional developer tool lists untranslated UI strings with `python3 tools/localization/translate_catalog.py`. Add `--language es --write` to draft missing Spanish text using a local Ollama instance running `translategemma:12b`. Review the drafts in Xcode before marking them translated. Handle plural forms, permission prompts and Siri phrases separately. The app uses only bundled translations.

## Checking AirMini Bluetooth compatibility

On iPhone and iPad, choose **Check Bluetooth compatibility** after a failed AirMini connection. In Debug, you can also open the check directly from **Settings → Machines → AirMini**. This optional check uses Core Bluetooth. It cannot import nights.

1. After your session, leave the AirMini powered on. Keep an existing Bluetooth connection in Settings. Otherwise press the AirMini Bluetooth button and look for the flashing blue light.
2. Tap **Find my AirMini**. Select only a machine you recognize. If the name has six digits, compare them with the end of the serial number. Other ResMed machines can appear. Cancel any unexpected pairing prompt.
3. OpenSnooze lists the services and characteristic properties visible to iOS, then closes its own connection. It sends no machine commands and does not read characteristic values or subscribe to updates. **View technical details** previews the exact text available through **Share check results**. Sharing is optional. The report contains the discovery method, service and characteristic UUIDs, and properties. It omits names, device identifiers, advertisements, and sleep data.

The [AirMini manual, pages 27–28](https://document.resmed.com/en-us/documents/products/machine/airmini/user-guide/airmini_user-guide_amer_eng.pdf#page=27) lists the BT121 radio and GATT. [Apple supports GATT over Classic as well as LE](https://developer.apple.com/videos/play/wwdc2019/901/). Known [AirMini implementations](https://github.com/ananthb/airsupply/blob/main/docs/protocol.md) use serial Bluetooth or iAP2 for therapy data. No verified mapping from GATT characteristics to therapy records is available yet.

The check looks for nearby advertisements and system connections matching selected services. [FD56](https://www.bluetooth.com/wp-content/uploads/Files/Specification/HTML/Assigned_Numbers/out/en/index-en.html) identifies ResMed. [1A700001](https://github.com/plusmalias/rfwatch/blob/60abc7f6fcdc7b0f0e523eefb97a1b124aaf049c/core/src/main/resources/devices/uuid128.tsv#L125) is an unverified community hint. Neither identifies a specific model. A write and notify/indicate pair in one nonstandard service warrants investigation, but cannot establish protocol compatibility. A negative check is inconclusive because iOS can filter services and the check skips unrecognized device names.

## AirMini Bluetooth reader

The main OpenSnooze scheme includes the experimental reader on iPhone and iPad. Check the built app’s `UISupportedExternalAccessoryProtocols` for `com.resmed.rpc`. Mac Catalyst keeps screenshot, manual and JSON imports and omits the accessory protocol and SDK. [Apple’s External Accessory documentation](https://developer.apple.com/documentation/externalaccessory) explains manufacturer authorization. Confirm ResMed’s MFi approval and review encryption disclosures before distribution.

The reader uses [AirMiniKit](https://github.com/psychoticbeef/AirMiniKit) 0.1.0 and [libairmini](https://github.com/psychoticbeef/libairmini) 0.1.0. See the [licenses](../App/AirMiniNotices.txt). OpenSnooze uses the transport and device wrapper directly. It keeps reconnect keys in the local Keychain when a stable accessory identifier is available. It does not persist the four-digit code or raw messages.

After a session, close the AirMini app, open **AirMini → Read over Bluetooth**, press the machine’s Bluetooth button and select it in the iOS picker. On first connection, enter the four digits on the back of the machine ([ResMed’s iOS guide](https://document.resmed.com/documents/products/machine/airmini/patient-ehelp/airmini_patient-ehelp-ios_row_eng.pdf#page=8)). Keep the screen open. OpenSnooze requests up to 30 days of mask events, respiratory events, one-minute pressure and leak. It closes the connection before review and discards interrupted transfers. No therapy controls are exposed.

### AirMini read verification

Static checks used AirMini iOS 1.8.0 build 2881.15.16. Addresses below are unslid ARM64 virtual addresses. These observations describe the app and the pinned dependencies. Real accessory publication, firmware variations and agreement with a completed night still need hardware checks.

| Evidence | OpenSnooze behavior and test |
|---|---|
| The app intersects published protocols at `0x100042eb0`, opens a session at `0x1000b9018` and reads chunks at `0x1000b9764`. Intersection order gives no preference. | [AirMiniReader](../App/AirMiniReader.swift) uses only the RPC service supported by the kit. Simplicity alone is insufficient. [AirMiniGATTTests](../Tests/AirMiniGATTTests.swift) covers discovery and both orders of stream opening. On kit upgrades recheck the two [open notifications](https://github.com/psychoticbeef/AirMiniKit/blob/04034f01558e7eeaaf91febfa0cc6135b3aed213/Sources/AirMiniKit/EATransport.swift) before submitting a code. |
| Request `0x100066264`, routing `0x10006c234`, acceptance `0x100066414`, data `0x10006caf0`, stream check `0x100072a8c`, per-channel close `0x100066820`. [libairmini](https://github.com/psychoticbeef/libairmini/blob/45742cca83c6cb64b69c120ad0a457edbc63a19d/src/airmini.c#L188-L212) matches the RPC ID and passes the result body and full notifications separately. | [AirMiniLog](../Core/AirMiniLog.swift) requires a numeric stream ID on acceptance, ignores unidentified or other streams, buffers at most 128 early packets or 512 KiB and times out after 35 seconds without progress. A new attempt opens a fresh connection. No cursor is persisted. [AirMiniTests](../Tests/AirMiniTests.swift) covers stale completions, early and duplicate rows, terminal payloads and rejected channels. |
| Mask and power `0x100072e0c`, respiratory events `0x1000738f4`, duplicate check `0x100073ce0`. The original event time selects the session before CSR backdating. | The importer bounds the corrected time at mask-on, preserves coincident types and prefers a classification over its generic apnea. Tests cover fractional timestamps, gaps, noon, both DST transitions and retries. Dates follow the selected local zone. |
| One-minute storage `0x100073190` passes each value through. The machine data mapper at `0x10001dad4` pairs leak and pressure. Its leak path reads the same stored values, rounds to two decimals at `0x10001ffec` and assigns **litresPerSecond** at `0x10001dfbc` with period **PT1M**. The pressure path assigns **cmH2O** at `0x10001e4f0`. Selection `0x10005d564` feeds nearest-rank p95. Leak `0x10005d3f4` multiplies by 60, pressure `0x10005d4a8` does not. | The pinned client passes numeric samples through. Convert Bluetooth minute leak exactly once for both traces and summary. Test 0.10, 0.20, 0.40 → 6, 12, 24 L/min, plus a 20-sample outlier. The [airmini-sync exporter](https://github.com/adityachandak287/airmini-sync/blob/46fc2072bbef8a6eb9d5e8d93cd5fe5866d7c870/android-app/app/src/main/java/com/airmini/sync/AirMiniClient.kt#L116-L130) copies rows. Unlabelled files cannot establish prior conversion. Keep legacy file scaling and never infer units from magnitude. |

**Optional reads.** Version handling at `0x1000461dc` and the state group at `0x100081440` support a separate paired check. Only known textual states are accepted. Status notifications at `0x10006278c` and live data at `0x100085154` use separate subscriptions and timing. The high-resolution branch at `0x1000767e4` has distinct routing. Metrics at `0x1000bb9b4`, errors and settings history at `0x10009956c` have different payloads and privacy requirements. None of these additional streams is requested. The Swift wrapper exposes neither the required subscriptions nor dedicated metrics and settings-history calls.

**Hardware check.** With the owner's own machine, check discovery, stream opening and authorization. Compare one completed night with the same time zone and mask intervals, including usage, events, pressure and leak with units. Interrupt the next read, verify the saved history is unchanged and retry twice. Check for one entry per date and no lost measurements. Keep codes, identifiers, raw packets and readings out of diagnostics.

## DreamStation 2 Bluetooth

The experimental Swift reader uses Core Bluetooth on iPhone, iPad and Mac. [Philips documents Bluetooth pairing with DreamMapper](https://www.documents.philips.com/assets/20210407/2b047b7271df4cc39229ad0301343b57.pdf#page=2). The [CpapDash protocol notes and C++17 library](https://github.com/hms-homelab/cpapdash-ds2-ble/tree/v0.1.2) document completed session summaries and events. The live session and flow waveform are unavailable over this connection. See also the [desktop Bluetooth reader](https://github.com/hms-homelab/hms-cpap/blob/042f45c7a08543795fc2234cb1d229a035a2b4dc/src/clients/Ds2BleReader.cpp), [night import](https://github.com/hms-homelab/hms-cpap/blob/042f45c7a08543795fc2234cb1d229a035a2b4dc/src/services/Ds2NightImport.cpp) and [session parser](https://github.com/hms-homelab/hms-cpapdash-parser/blob/e3341bd0cd5fe961051c2f7980374182d1d13656/include/cpapdash/parser/PhilipsBleCard.h).

[DreamStationTransfer](../Core/DreamStationTransfer.swift) requests summary and event streams only, after the identity exchange and empty stream zero. It sends no clock or settings commands. [DreamStationLog](../Core/DreamStationLog.swift) validates frame contents, session IDs, block lengths, header sums and CRCs. The [MIT notice](../App/DreamStationNotices.txt) covers the adapted protocol, parser and synthetic test records. The local cursor for each stream advances only after a successful save. The newest nights are replayed to include later mask periods. Undo restores the prior cursors.

Run `swift test --filter dreamStation` for the synthetic checks. On real hardware, verify the [pairing steps](Machines.md#dreamstation-2), compare usage, events and dates with the device, interrupt a read, repeat a saved read, then add another session. Test a full reread and confirm that the original machine profile and older nights are preserved. Automatic sync is off for this reader.

## Client API

Only release archives built with the official OpenSnooze team and bundle ID can use the production API. In development builds, simulators and forks with their own signing settings, anonymous counts stay off and feedback is preview-only. Use the test transport in `SupportTests.swift` to check submissions locally.

The service is maintained separately at opensnooze.app. Both requests use JSON over HTTPS, without cookies, credentials, persistent client identifiers or redirects. A successful response must be HTTP 204 or a 2xx response with `{"accepted":true}`. Other responses, including HTML, are unconfirmed. A 413 asks the sender to shorten the report or remove the image.

| POST endpoint | Body |
| --- | --- |
| `https://opensnooze.app/api/metrics` | `version`, `build`, and `counts` with nonzero totals for `launches`, `samplesOpened`, `importsSaved` and `errors`, plus 17 screen categories and 11 problem categories defined in `AppCount`. Counts are batched in memory for up to a minute and flushed on backgrounding. Failed batches are dropped. |
| `https://opensnooze.app/api/feedback` | `category` (problem, idea, question, other) and `message`. A known issue can be sent without typing. Optional fields include `email` for replies, `context` (screen, issue), `app` (version, build, system), `recentScreens`, `developerLogs` (up to 2,000 reviewed steps), `logs` (reviewed diagnostic events with elapsed times, fixed labels, destination type, HTTP status, network error code and retry delay) and `attachments` (up to 10 objects with `kind` and Base64 `data`). JPEGs (`jpeg`) are limited to 1600 pixels and 3 MB. Up to two MP4 videos (`mp4`) may each be 15 seconds and 12 MB. Older clients can still send one `screenshotJPEG`. |

Both log switches start off in every draft. `DeveloperLog` keeps the latest 2,000 steps from the last two hours in process memory. A timed capture also saves its own latest 2,000 steps on device. Choose one source per report. `ActivityHistory` is independent. At review, `FeedbackDraft.snapshot` excludes feedback delivery events, replaces wall times with offsets encoded from January 1, 1970 UTC and renumbers operations within the report. Send and retry use the same snapshot. Requesting a reply keeps the chosen details and attachments.

Use `DeveloperLog.shared.begin` and `finish` to pair concurrent operations. Pass the operation to intermediate steps. Record success, cancellation and failures with fixed labels, optional `AppIssue` values and bounded processing counts. Thermal state uses the system enum's numeric value. Never log health values, input text, identifiers, paths, raw errors or payloads. Avoid per-sample logging. Update the service allowlist in `diagnostics.go` and deploy it before distributing a build that sends new fields or labels.

The service uses the network address in memory for throttling. It retains only daily usage totals for 365 days, grouped by version and build for the original four counters and across all builds for each new category. Feedback is separate and expires after 90 days. Check App Privacy disclosures against these flows before launch. The bundled privacy manifest records use of app preferences. Tests use an injected transport and synthetic payloads.

[Back to all guides](README.md)

---

<p align="center">
  <strong>English</strong>&nbsp; <a href="../Languages/bg/Guides/Development.md">Български</a>&nbsp; <a href="../Languages/de/Guides/Development.md">Deutsch</a>&nbsp; <a href="../Languages/es/Guides/Development.md">Español</a>&nbsp; <a href="../Languages/fr/Guides/Development.md">Français</a>&nbsp; <a href="../Languages/it/Guides/Development.md">Italiano</a>&nbsp; <a href="../Languages/ja/Guides/Development.md">日本語</a><br>
  <a href="../Languages/ko/Guides/Development.md">한국어</a>&nbsp; <a href="../Languages/pt/Guides/Development.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../Languages/ru/Guides/Development.md">Русский</a>&nbsp; <a href="../Languages/fi/Guides/Development.md">Suomi</a>&nbsp; <a href="../Languages/uk/Guides/Development.md">Українська</a>&nbsp; <a href="../Languages/zh-Hans/Guides/Development.md">简体中文</a>
</p>

## Card verification before distribution

The reader follows the [EDF header and record layout](https://www.edfplus.info/specs/edf.html) and [EDF+ annotations](https://www.edfplus.info/specs/edfplus.html). See also the community notes on [AirSense 11 signals](https://github.com/m-kozlowski/airbreak-plus/blob/master/docs/as11/edf_signals.md) and [event records](https://github.com/m-kozlowski/airbreak-plus/blob/master/docs/as11/edf_annotations.md). The reader validates sizes and ZIP checksums. It does not validate the device-specific Crc16 signal. Tests build synthetic files in memory.

Before relying on the experimental import, compare a privately held AirSense 11 recording against OSCAR and the corresponding manufacturer report. Check recording start and stop times, time zone, flow sign and scale, event time and duration, missing events and a night with several sessions. Review discrepancies in usage and event rate separately. Confirm that reimporting the same dates leaves usage unchanged. Do not commit patient data.
