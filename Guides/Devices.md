# Devices and preferences

[All guides](README.md) · [iPad and Mac](#ipad-and-mac) · [Nearby sync](#nearby-sync) · [iPhone Duo](#iphone-duo) · [Apple Watch and widgets](#apple-watch-widgets-and-shortcuts) · [Appearance](#appearance) · [Languages](#languages)

## iPad and Mac

Use **Sidebar** to make room for a report. When the sidebar is hidden, the menu beside that button switches sections. Drag the handles between the calendar, summary and graphs to resize them. Double-click or double-tap a handle to reset it. The calendar appears in the report when there’s enough room. In a smaller window, select the report date to open it.

In **Settings → Appearance & app lock**, try **Compact layout** or choose actions under **Customize toolbar**. On iPad, **Left-handed controls** moves the toolbar actions and Bedside controls to the opposite side. On Mac, ⌘, opens a separate Settings window. **Show readings in menu bar** is off by default and unavailable with App Lock on. Anyone who can see your screen can read the menu bar and its popover.

| Shortcut | Action |
| --- | --- |
| ⌥⌘S | Toggle the sidebar |
| ⌘1 through ⌘4 | Night, History, Equipment, Settings |
| ⌘F | Find a night by date or report source |
| ⌘T / ⇧⌘T | Today, if recorded / latest usable night |
| ⌘← / ⌘→ | Previous / next recorded night |
| ⇧⌘C | Compare nights |
| ⌘N | Open the current saved night in a separate window |
| ⇧⌘M | Cycle through machines and the combined view |
| ⌘O / ⌘E | Import / export |
| ⌘R / ⌘B | Nearby sync / Bedside |
| Esc | Close a sheet or leave an expanded graph |

Right-click or long-press a night in History or the calendar to compare, copy a summary or prepare a report. Saved reports also support bookmarks and separate windows on devices that allow them. A separate window has its own machine and date. Changing them leaves the main report, Watch and widget selection alone.

Drop a supported report on the app or use Finder’s **Open With** or the Dock icon. For an AirSense card, drop the folder, check the machine time zone and end date, then choose **Review import**. For AirMini, drag up to 30 Dashboard screenshots from Photos. Check the extracted dates and numbers before saving.

On Mac, **Export & share → Save As…** writes a PDF, nightly CSV or JSON backup. Select **Reveal in Finder** to locate the saved file. Use **Print…** for a preview and printer selection. Check the selected machine, dates and contents before sharing an unencrypted export.

## Nearby sync

Start on the iPhone. Either an iPad or a Mac can sync with it. To transfer data directly between an iPad and a Mac, export a JSON backup for each machine and import it on the other device.

On Mac, keep OpenSnooze open and active while syncing. Background and locked sync are available on iPhone and iPad. Apple Health, Live Activities and camera pairing stay on supported mobile devices. For Home Assistant on Mac, paste the secure address.

<img src="Images/sync.png" width="384" alt="On both your iPhone and iPad, turn on Sync nearby reports.">

1. Use the same Apple Account on both devices. Enable Passwords & Keychain in iCloud and turn on Wi-Fi.
2. On iPhone, open **Settings → Nearby sync** and turn on **Sync nearby reports**. Allow local network access.
3. Open OpenSnooze on iPad or Mac and choose **Use another source → Nearby sync** on the welcome screen or **Nearby sync** in Settings. Enable the same switch. Keep both apps open and unlocked nearby until both show **Connected**. The first pairing may take a few minutes.
4. For iPhone and iPad, after the first successful sync, you can enable **Try in the background** on both devices. Keep Wi-Fi, Bluetooth and Background App Refresh on. OpenSnooze can then try to sync while you use other apps, even with App Lock enabled. By default the devices must also be unlocked.
5. To open OpenSnooze on the iPad and leave the iPhone locked, enable **Sync while this iPhone is locked** on the phone. This is optional and separate on each device. After restarting, unlock that device once before trying background sync.
6. For an immediate update, open both apps nearby. **Sync now** restarts discovery. If connection fails, check Local Network permission and try the same Wi-Fi network on both devices. Each device keeps working offline.

On iPhone and iPad, opening either app briefly advertises a rotating Bluetooth identifier when background sync is enabled. The other device can recognize it using a filtered scan. Bluetooth never carries reports. Each device also requests short [background refresh opportunities](https://developer.apple.com/documentation/backgroundtasks/choosing-background-strategies-for-your-app) and can finish an exchange in progress or try after a local save. iOS controls discovery and scheduling. When both apps are in the background their execution windows must overlap, so sync can be delayed. After force-quitting, reopen the app. **Last sync** records the most recent confirmed exchange on this device.

Only the iPhone creates the random pairing key. [iCloud Keychain](https://developer.apple.com/documentation/security/ksecattrsynchronizable) shares that key between devices. OpenSnooze stores no reports in iCloud, in keeping with [App Review Guideline 5.1.3(ii)](https://developer.apple.com/app-store/review/guidelines/#health-and-health-research). Pairing is opt-in on each device. Turning it off stops the local connection and leaves the shared Keychain item in place. A change to the paired key pauses sync until you verify the Apple Account and turn the switch off and on.

Locked sync keeps a device-only copy of the pairing key accessible after the first unlock. It checks that key against the original pairing on this installation. While unlocked, OpenSnooze always checks the iCloud Keychain item. When the app sees a changed or missing key it disables locked sync. Turning off locked sync, background sync or nearby sync removes the local copy and restores the normal report protections.

The devices discover each other using Bonjour and transfer saved machine histories directly over a mutually authenticated TLS connection. This includes machine names, nights, recorded events, readings, graphs, equipment and achievements. Samples, Bluetooth credentials, Apple Health data, device settings, alert rules and smart home destinations stay local. You can leave the AirSense connected to your iPhone. A replicated night cannot replay a smart home routine or a session alert.

OpenSnooze compares weekly blocks, validates each changed block and saves the merged library atomically. Changes during transfer trigger a retry from the latest local copy. Completed nights take priority over provisional readings. Ambiguous machines stay separate. Verified blocks can be reused across connection drops while the apps remain active, up to 32 MB in memory. The exchange supports up to 256 MB of encoded night data per library and 128 MB per weekly block. Larger histories can be transferred separately using Reports & files.

Deleting a machine leaves the other device’s copy alone and prevents the removed history from being synced back while this library exists. Clearing the last report turns off nearby sync and clears that exclusion list. Turning sync back on can restore data from the other device.

## iPhone Duo

On iOS 27.1 and later, open the phone like a book for side-by-side pages or set it down with the fold horizontal for stacked pages. Closing the phone brings the report back to one page. OpenSnooze keeps your selected date, signal, time and History range, and brings the card or row you were reading into view.

- **Night** — Tap the date in book layout to keep the calendar beside the report. Tap several dates to browse, then tap **Hide calendar** to return to the two report pages. In narrow windows or with accessibility text sizes the date opens the regular picker.
- **Compare nights** — Open Night options using the sliders button. Tap either date to change it. Scroll either side to move both nights together. Highlighted differences show how the second night compares with the first.
- **Overnight signals** — Open **Compare overnight signals**. In tabletop position, drag the slider below the fold to inspect the graphs above it. Choose one signal or **All**. A dash means there is no nearby sample. Tap **Clear** to return to the averages.
- **History** — Lay the phone flat to expand the chart. Partially fold it to see recorded nights beside or below the chart. Tap a bar to preview that night.
- **Sleep journal** — Keep the night’s readings visible beside the editor. In tabletop position the note and tags sit below the fold when there’s room. The note stays attached to its original date.
- **Review import** — Check the report dates on one side and the destination machine and changes on the other. After saving, **View imported nights** and **Undo** stay together in one pane.

## Apple Watch, widgets and Shortcuts

**Settings → At a glance → Widget gallery** previews all eight widgets with your saved results. Choose light or dark wallpaper and a Home Screen or Lock Screen size. Opening the gallery leaves sharing unchanged.

**Settings → At a glance** has separate permissions for each of the following.

- **Apple Watch** uses WatchConnectivity to send the selected view’s latest 14 calendar days to your paired watch. View nightly details and a seven-day average without opening a second CPAP connection. When you switch sharing off, check the pending removal notice until the Watch confirms removal. You can also use **Clear this Watch → Clear and pause** on the Watch itself. It stays paused until you resume it.
- On the Watch, turn on **Show on watch face**, then add OpenSnooze to a compatible face. The complication shows the reporting date and duration. A return arrow marks older reports, an asterisk marks a partial report and ≈ marks an estimate. Changes can take until the next refresh.
- Use **Morning check-in** on the latest complete report to rate your rest from 1 to 5. The paired iPhone must be reachable. A success message means the rating was saved in the phone’s local sleep journal. If delivery fails, open OpenSnooze on the phone and retry. You can change or remove the rating in the journal.
- **Nightly score** keeps its existing three fields. **Detailed widgets** enables Therapy time, AHI, Leak, Mask on/off, My week, Two weeks and Night at a glance. The detailed widgets and Watch receive date, duration, score, AHI, leak type and value, partial status and mask count. Device names, credentials, event timelines and HealthKit samples are excluded. Lock Screen support depends on the widget size.
- **Shortcuts** enables an authenticated summary or a single measurement from the latest night. Missing values never become zeros. **Open connection status** and [**Open Bedside Mode**](Nights.md#bedside-mode) work even when sharing is off.
- **Live Activity** shows tracked AirSense therapy time. It pauses during short breaks and resumes from the same time. The app must be active to start it. Session end and connection loss dismiss it. The system may end it earlier.

## Appearance

Open **Settings → Appearance & app lock** to switch between System, Light and Dark. OpenSnooze follows your device by default.

**Settings → Appearance & app lock → Comfortable reading** raises the minimum text size, gives controls more space and simplifies chart labels. Larger system text sizes still apply. The same page has separate switches for **High contrast**, **Morning greeting**, **Milestone animations** and **Milestone haptics**.

## Languages

OpenSnooze follows your device’s language. To use a different language on your iPhone or iPad, open **Settings → Appearance & app lock → Language** in OpenSnooze. Choose your language on the iOS settings page that opens. If the option is missing, add a second language in **Settings → General → Language & Region** first.

The interface supports English, Bulgarian, Finnish, French, German, Italian, Japanese, Korean, Portuguese (Brazil), Russian, Simplified Chinese, Spanish and Ukrainian. English is the fallback. Changing languages leaves your notes, custom notifications and saved readings intact. Import formats and smart home event names stay the same.

[Back to all guides](README.md)

---

<p align="center">
  <strong>English</strong>&nbsp; <a href="../Languages/bg/Guides/Devices.md">Български</a>&nbsp; <a href="../Languages/de/Guides/Devices.md">Deutsch</a>&nbsp; <a href="../Languages/es/Guides/Devices.md">Español</a>&nbsp; <a href="../Languages/fr/Guides/Devices.md">Français</a>&nbsp; <a href="../Languages/it/Guides/Devices.md">Italiano</a>&nbsp; <a href="../Languages/ja/Guides/Devices.md">日本語</a><br>
  <a href="../Languages/ko/Guides/Devices.md">한국어</a>&nbsp; <a href="../Languages/pt/Guides/Devices.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../Languages/ru/Guides/Devices.md">Русский</a>&nbsp; <a href="../Languages/fi/Guides/Devices.md">Suomi</a>&nbsp; <a href="../Languages/uk/Guides/Devices.md">Українська</a>&nbsp; <a href="../Languages/zh-Hans/Guides/Devices.md">简体中文</a>
</p>
