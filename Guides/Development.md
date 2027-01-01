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

## What’s New

The first announcement covers user-facing changes since the 1.0 App Store submission (build 33). Its four highlights appear above the full list, grouped by topic. The installed marketing version selects the card. Builds of 1.0 have no public entry. To preview the newest card without changing the version or seen state, open **Help & feedback → About OpenSnooze → Troubleshooting → What’s New** in Debug.

For a feature update, compare with the submitted App Store build, then prepend a patch to [WhatsNew.announcements](../Core/WhatsNew.swift) and add its localized rows to [WhatsNewView](../App/WhatsNewView.swift). Use a short version such as `1.1` for the first entry, then a full version such as `1.1.2` for a later announcement. The latest entry opens with earlier patches in the same series collapsed. Leave the list alone for fixes and rebuilds.

Verify a fresh install skips the announcement and an upgrade shows it once after unlock. Check **About OpenSnooze → What’s New** to reopen it. Launching into an import, notification or Bedside session should take priority. Check the layout with large text and Reduce Motion, and keep platform-specific features on the platforms that support them.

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

In the [AirMini development project](#airmini-bluetooth-reader), choose **Settings → Machines → AirMini → Check Bluetooth compatibility**. This optional check uses Core Bluetooth. It cannot import nights.

1. After your session, leave the AirMini powered on. Keep an existing Bluetooth connection in Settings. Otherwise press the AirMini Bluetooth button and look for the flashing blue light.
2. Tap **Find my AirMini**. Select only a machine you recognize. If the name has six digits, compare them with the end of the serial number. Other ResMed machines can appear. Cancel any unexpected pairing prompt.
3. OpenSnooze lists the services and characteristic properties visible to iOS, then closes its own connection. It sends no machine commands and does not read characteristic values or subscribe to updates. **View technical details** previews the exact text available through **Share check results**. Sharing is optional. The report contains the discovery method, service and characteristic UUIDs, and properties. It omits names, device identifiers, advertisements, and sleep data.

The [AirMini manual, pages 27–28](https://document.resmed.com/en-us/documents/products/machine/airmini/user-guide/airmini_user-guide_amer_eng.pdf#page=27) lists the BT121 radio and GATT. [Apple supports GATT over Classic as well as LE](https://developer.apple.com/videos/play/wwdc2019/901/). Known [AirMini implementations](https://github.com/ananthb/airsupply/blob/main/docs/protocol.md) use serial Bluetooth or iAP2 for therapy data. No verified mapping from GATT characteristics to therapy records is available yet.

The check looks for nearby advertisements and system connections matching selected services. [FD56](https://www.bluetooth.com/wp-content/uploads/Files/Specification/HTML/Assigned_Numbers/out/en/index-en.html) identifies ResMed. [1A700001](https://github.com/plusmalias/rfwatch/blob/60abc7f6fcdc7b0f0e523eefb97a1b124aaf049c/core/src/main/resources/devices/uuid128.tsv#L125) is an unverified community hint. Neither identifies a specific model. A write and notify/indicate pair in one nonstandard service warrants investigation, but cannot establish protocol compatibility. A negative check is inconclusive because iOS can filter services and the check skips unrecognized device names.

## AirMini Bluetooth reader

The standard project excludes the AirMini accessory protocol and its SDK dependencies. For local hardware testing, generate the separate project with `xcodegen generate --spec project-airmini.yml` and use the OpenSnooze scheme in OpenSnoozeAirMini.xcodeproj with Debug selected. Use the standard project for TestFlight and App Store distribution. [Apple’s External Accessory documentation](https://developer.apple.com/documentation/externalaccessory) explains manufacturer authorization. Confirm ResMed’s MFi approval and review encryption disclosures before distributing accessory support. The development project builds its own Info.plist from App/Info.plist and rejects archive and Release builds.

The reader uses [AirMiniKit](https://github.com/psychoticbeef/AirMiniKit) 0.1.0 and [libairmini](https://github.com/psychoticbeef/libairmini) 0.1.0. See the [licenses](../AirMiniDevelopment/AirMiniNotices.txt). OpenSnooze uses the transport and device wrapper directly. It keeps reconnect keys in the local Keychain when a stable accessory identifier is available. It does not persist the four-digit code or raw messages.

After a session, close the AirMini app, open **AirMini → Read over Bluetooth**, press the machine’s Bluetooth button and select it in the iOS picker. On first connection, enter the four digits on the back of the machine ([ResMed’s iOS guide](https://document.resmed.com/documents/products/machine/airmini/patient-ehelp/airmini_patient-ehelp-ios_row_eng.pdf#page=8)). Keep the screen open. OpenSnooze requests up to 30 days of mask events, respiratory events, one-minute pressure and leak. It closes the connection before review and discards interrupted transfers. No therapy controls are exposed.

### AirMini read verification

Static checks used AirMini iOS 1.8.0 build 2881.15.16. Addresses below are unslid ARM64 virtual addresses. These observations describe the app and the pinned dependencies. Real accessory publication, firmware variations and agreement with a completed night still need hardware checks.

| Evidence | OpenSnooze behavior and test |
|---|---|
| The app intersects published protocols at `0x100042eb0`, opens a session at `0x1000b9018` and reads chunks at `0x1000b9764`. Intersection order gives no preference. | [AirMiniReader](../AirMiniDevelopment/AirMiniReader.swift) uses only the RPC service supported by the kit. Simplicity alone is insufficient. [AirMiniGATTTests](../Tests/AirMiniGATTTests.swift) covers discovery and both orders of stream opening. On kit upgrades recheck the two [open notifications](https://github.com/psychoticbeef/AirMiniKit/blob/04034f01558e7eeaaf91febfa0cc6135b3aed213/Sources/AirMiniKit/EATransport.swift) before submitting a code. |
| Request `0x100066264`, routing `0x10006c234`, acceptance `0x100066414`, data `0x10006caf0`, stream check `0x100072a8c`, per-channel close `0x100066820`. [libairmini](https://github.com/psychoticbeef/libairmini/blob/45742cca83c6cb64b69c120ad0a457edbc63a19d/src/airmini.c#L188-L212) matches the RPC ID and passes the result body and full notifications separately. | [AirMiniLog](../Core/AirMiniLog.swift) requires a numeric stream ID on acceptance, ignores unidentified or other streams, buffers at most 128 early packets or 512 KiB and times out after 35 seconds without progress. A new attempt opens a fresh connection. No cursor is persisted. [AirMiniTests](../Tests/AirMiniTests.swift) covers stale completions, early and duplicate rows, terminal payloads and rejected channels. |
| Mask and power `0x100072e0c`, respiratory events `0x1000738f4`, duplicate check `0x100073ce0`. The original event time selects the session before CSR backdating. | The importer bounds the corrected time at mask-on, preserves coincident types and prefers a classification over its generic apnea. Tests cover fractional timestamps, gaps, noon, both DST transitions and retries. Dates follow the selected local zone. |
| One-minute storage `0x100073190` passes each value through. The machine data mapper at `0x10001dad4` pairs leak and pressure. Its leak path reads the same stored values, rounds to two decimals at `0x10001ffec` and assigns **litresPerSecond** at `0x10001dfbc` with period **PT1M**. The pressure path assigns **cmH2O** at `0x10001e4f0`. Selection `0x10005d564` feeds nearest-rank p95. Leak `0x10005d3f4` multiplies by 60, pressure `0x10005d4a8` does not. | The pinned client passes numeric samples through. Convert Bluetooth minute leak exactly once for both traces and summary. Test 0.10, 0.20, 0.40 → 6, 12, 24 L/min, plus a 20-sample outlier. The [airmini-sync exporter](https://github.com/adityachandak287/airmini-sync/blob/46fc2072bbef8a6eb9d5e8d93cd5fe5866d7c870/android-app/app/src/main/java/com/airmini/sync/AirMiniClient.kt#L116-L130) copies rows. Unlabelled files cannot establish prior conversion. Keep legacy file scaling and never infer units from magnitude. |

**Optional reads.** Version handling at `0x1000461dc` and the state group at `0x100081440` support a separate paired check. Only known textual states are accepted. Status notifications at `0x10006278c` and live data at `0x100085154` use separate subscriptions and timing. The high-resolution branch at `0x1000767e4` has distinct routing. Metrics at `0x1000bb9b4`, errors and settings history at `0x10009956c` have different payloads and privacy requirements. None of these additional streams is requested. The Swift wrapper exposes neither the required subscriptions nor dedicated metrics and settings-history calls.

**Hardware check.** With the owner's own machine, check discovery, stream opening and authorization. Compare one completed night with the same time zone and mask intervals, including usage, events, pressure and leak with units. Interrupt the next read, verify the saved history is unchanged and retry twice. Check for one entry per date and no lost measurements. Keep codes, identifiers, raw packets and readings out of diagnostics.

## DreamStation 2 Bluetooth

The experimental Swift reader uses Core Bluetooth on iPhone, iPad and Mac. [Philips documents Bluetooth pairing with DreamMapper](https://www.documents.philips.com/assets/20210407/2b047b7271df4cc39229ad0301343b57.pdf#page=2). The [CpapDash protocol notes and C++17 library](https://github.com/hms-homelab/cpapdash-ds2-ble/tree/v0.1.2) document completed session summaries and events. The live session and flow waveform are unavailable over this connection. See also the [desktop Bluetooth reader](https://github.com/hms-homelab/hms-cpap/blob/042f45c7a08543795fc2234cb1d229a035a2b4dc/src/clients/Ds2BleReader.cpp), [night import](https://github.com/hms-homelab/hms-cpap/blob/042f45c7a08543795fc2234cb1d229a035a2b4dc/src/services/Ds2NightImport.cpp) and [session parser](https://github.com/hms-homelab/hms-cpapdash-parser/blob/e3341bd0cd5fe961051c2f7980374182d1d13656/include/cpapdash/parser/PhilipsBleCard.h).

[DreamStationReader](../App/DreamStationReader.swift) waits for a notification subscription and respects the negotiated write size and backpressure. A pairing disconnect can restart setup within the original deadline. A disconnect during transfer discards the request, partial frame and staged history. Reconnect manually to start a new read. Automatic sync is off.

[DreamStationTransfer](../Core/DreamStationTransfer.swift) reads identity, interfaces, firmware version, model, maximum session and log capabilities. It opens only advertised history logs, in order 00, 01, 02. Summary 01 is required. The importer stops before acknowledging a nonempty compliance packet. It never requests device logs, errors or waveforms, and never sets the clock, updates firmware or writes settings. An acknowledgement can change the machine’s read position. Never replay an acknowledgement or send an offline test exchange to a machine.

### DreamStation 2 evidence and limits

These are unslid ARM64 addresses in DreamMapper 3.4.0 (455) and its bundled frameworks. High confidence applies to the inspected code paths. Protocol behavior across firmware versions remains unverified. Test names below refer to [DreamStationTests](../Tests/DreamStationTests.swift) with the `dreamStation` prefix.

| Evidence | Decision and coverage |
|---|---|
| PRBTLib 2.0.6 at `0x11c54` checks ATT 5 and 15 and branches to recovery at `0x102a8`. The value callback at `0x16b68` reads UUID and value. DeviceConnect 2.0.9 at `0xed68` calls the RaspKit parser then dispatches by message ID at `0x1ead8`. | Retain system pairing. Bind callbacks to the active peripheral, service and characteristic. Pause writes when the system queue fills. `BackpressureNeverReplaysAnAcknowledgement` covers the queue. Pairing and callback order require a device. |
| RaspKit 2.0.1 at `0xb878`, `0x791c`, `0x4074` and `0x47a4` frames the ID and value separately and consumes two raw check bytes. | One pending three-byte ID, 128 KiB wire limit and incremental DLE state. `ChecksRawTrailersAndEverySplit` and `RejectsInvalidRepliesAndNeverPublishesAnInterruptedRead` cover splitting, corruption and unsolicited replies. |
| DreamMapper `0x100188eb8` supplies the memory budget. DeviceConnect `0xfd0c` advances six bytes, reverses the size word at `0xff78` and tests the flag for zero at `0x100f0`. The additional Ghidra trace from DreamMapper `0x1001880c0` enters `0x10018cdd0`. Its iterator passes the descriptor ID in w1 at `0x10018d048` to the selector at `0x10018d088`. The continuation at `0x10018d184` advances the same iterator at `0x10018d9cc`. The membership test is at `0x100189300`. | High confidence that the caller walks returned descriptors. Absent IDs are skipped. Crucial flags and sizes do not imply support for other logs. Reject conflicts, coalesce identical duplicates. `DescriptorsSelectOnlyAdvertisedHistory` and `ComplianceMustBeExactlyEmptyBeforeAcknowledgement` cover the policy. The exact meaning of size and nonempty compliance content is unresolved. |
| DreamMapper `0x100429ad0` tests byte membership. DeviceConnect `0x4418` returns bytes. HMS interprets pairs. | Entry width remains uncertain. Never require DreamMapper’s entire interface list for read-only access. The subsequent descriptor query controls log selection. |
| DeviceConnect `0x13558` reads three BE32 fields. The byte count at `0x190b0` selects blocks or acknowledgement. `0x19288` checks the index, `0x19358` reverses it and `0x1971c` appends returned bytes. No echoed index was found. | Require exactly 12 bytes, acknowledge a zero header without requesting a block, and validate every stored block before a data acknowledgement. Limits are 1 MiB per packet and 32 MiB per read. See `IndependentOpenHeaderAndEmbeddedRecords`, `InvalidBodiesStopBeforeAcknowledgement` and `ValidatesEveryBlockAndRejectsShortCursor`. |
| DeviceConnect `0x12a8c` selects the acknowledgement. Its callback reaches `0x49b0` through `0x12db0`. At `0x19a6c` returned data becomes the next key. The framework does not establish a universal key length. [HMS v0.1.2](https://github.com/hms-homelab/cpapdash-ds2-ble/blob/7816a38135ca59c30cb59e6a02f813429c2c5bb2/src/SyncSession.cpp) supplies the ten-byte profile and exhaustion behavior. | Use opaque ten-byte record keys. Only a summary or detail open or its empty tail may treat status-only 06 as exhaustion. Accept status-only success or a ten-byte echo on the empty tail without advancing the cursor. Tail variants are a compatibility inference. See `RejectionIsPhaseSpecific` and `CursorCycleAndUncommittedRetry`. |

[DreamStationLog](../Core/DreamStationLog.swift) uses the independent [HMS v3 family 0 revision 6 profile](https://github.com/hms-homelab/hms-cpapdash-parser/blob/e3341bd0cd5fe961051c2f7980374182d1d13656/docs/PHILIPS_FORMAT.md#98-events-b02). Confidence is based on the parser fixtures and published comparisons. DreamMapper’s retrieval code treats the body as bytes. The [MIT notice](../App/DreamStationNotices.txt) covers the adapted protocol, parser and synthetic records.

- Summary records use the size declared in the block. The [reference parser](https://github.com/hms-homelab/hms-cpapdash-parser/blob/e3341bd0cd5fe961051c2f7980374182d1d13656/src/PhilipsParser_Summary.cpp#L175-L189) accepts a 24-byte counter prefix. `SummaryUsesDeclaredRecordBoundaries` checks that prefix, malformed nested lengths and short pressure rows. Summary words 1, 3 and 8 supply the numerator for AHI. Word 9 stays separate. Incomplete counters yield no rate. Only mask time contributes to the denominator. See `MissingAndZeroStatistics` and `LocalNoonAssignsEachPeriodIndependently`.
- Code 0B marks an alternate hypopnea end. Its extra byte remains unknown. Codes 0E, 0F and 10 are distinct intervals. Code 12 consumes no time, 14 carries a duration and delayed marks never shift the next clock delta. Code 01 is delivered pressure. Code 11 is interval average pressure and total leak. See `EventTypesAndCountersAreIndependent`.
- Session sequence numbers and per-period counts travel with the night to join exact mask spans on a reread. Older backups without those fields remain readable. Bluetooth identifiers and positions stay local. Review and failed saves leave positions untouched. Saving commits the report first. Undo restores the previous map. See `ReviewSummaryReplayAndLateSession`, `SaveFailureUndoAndDeviceIsolation` and `OnlyResumesBeforeRecentNights`.

Run `swift test --filter dreamStation` offline. On an owner-authorized machine, follow the [pairing steps](Machines.md#dreamstation-2) after therapy. Compare usage, breaks, local dates, counts, pressure types and total leak for the same night. Save, repeat with no new sessions, interrupt another read and reconnect. Check the full reread, a late mask period and undo. Verify the device’s own cursor behavior separately from the local checkpoint. Keep identifiers, codes, keys, raw packets and measurements out of diagnostics.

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
