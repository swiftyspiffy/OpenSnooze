<p align="center">
  <a href="LICENSE"><img alt="MIT License" src="https://img.shields.io/badge/License-MIT-13796B?style=for-the-badge"></a>
  <img alt="Available in 13 languages" src="https://img.shields.io/badge/Languages-13-5953A6?style=for-the-badge">
</p>

<h1 align="center">
  <a href="https://opensnooze.app/"><img src="Art/Mark.svg" width="108" alt="OpenSnooze website"></a><br>
  OpenSnooze
</h1>

<p align="center"><strong>A free, open-source CPAP companion for iPhone, iPad, Mac and Apple Watch.</strong></p>

<p align="center">
  <a href="Art/Overview.png"><img src="Art/Overview.png" width="100%" alt="OpenSnooze with sample data. An iPad shows a calendar and nightly report. Two iPhones show 30 days of usage and overnight graphs of pressure, leak and breathing rate."></a>
</p>

<p align="center">
  <a href="README.md"><strong>English</strong></a>&nbsp; <a href="Languages/README.bg.md">Български</a>&nbsp; <a href="Languages/README.de.md">Deutsch</a>&nbsp; <a href="Languages/README.es.md">Español</a>&nbsp; <a href="Languages/README.fr.md">Français</a>&nbsp; <a href="Languages/README.it.md">Italiano</a>&nbsp; <a href="Languages/README.ja.md">日本語</a><br>
  <a href="Languages/README.ko.md">한국어</a>&nbsp; <a href="Languages/README.pt.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="Languages/README.ru.md">Русский</a>&nbsp; <a href="Languages/README.fi.md">Suomi</a>&nbsp; <a href="Languages/README.uk.md">Українська</a>&nbsp; <a href="Languages/README.zh-Hans.md">简体中文</a>
</p>

<p align="center">
  <a href="https://opensnooze.app/sample">Sample night</a> ·
  <a href="#compatibility">Compatibility</a> ·
  <a href="SUPPORT.md">Support</a> ·
  <a href="PRIVACY.md">Privacy</a>
</p>

Keep reports from your home and travel CPAPs in one place. Compare last night with your usual range, wake up to a summary, or have your shades open when therapy ends.

**No account required.** Reports stay on your device by default. You choose what to sync or share.

OpenSnooze is a community project independent of CPAP manufacturers. The app reads reports without changing therapy settings or giving medical advice.

## ✅ Requirements

- **iPhone or iPad** running iOS or iPadOS 18 or later. The optional Apple Watch app requires a paired iPhone and watchOS 11 or later.
- **Mac** running macOS 15 or later. The [Mac Catalyst build](Guides/Development.md#build-and-test) shares the iPad interface and adds Mac menus and keyboard shortcuts.
- **A compatible machine or report.** To try the app without either, choose **Explore sample nights** on the welcome screen.

## Compatibility

Choose **Connect my CPAP** to start with your machine or **Use another source** for files, an SD card, a server or a nearby device.

### Supported machines

A dagger (†) marks experimental features. Check your first import against the machine’s own report. Bluetooth pairing may replace an existing app connection. See the [full compatibility guide](COMPATIBILITY.md) for model and firmware limits.

| Machine | Connection or import | What you can read |
| --- | --- | --- |
| [ResMed AirSense 10](Guides/Machines.md#airsense-10-and-11-sd-cards) | SD card† (DATALOG folder or ZIP) | Airflow, pressure, leak and events. No Bluetooth pairing. |
| [ResMed AirSense 11](Guides/Machines.md#airsense-11-pairing) | Bluetooth or [SD card†](Guides/Machines.md#airsense-10-and-11-sd-cards) | Summaries, live readings and automatic saves over Bluetooth. Breath-by-breath airflow from SD. |
| [ResMed AirMini](Guides/Machines.md#airmini) | Dashboard screenshots, manual entry, JSON or text logs† | Review scores and usage from the AirMini app. Import detailed sessions from compatible JSON files. |
| [Transcend Micro](Guides/Machines.md#automatic-micro-sync) | Bluetooth or a JSON capture | Completed sessions, events and total leak. Optional automatic sync† after therapy. |
| [Philips DreamStation 2](Guides/Machines.md#dreamstation-2) | Bluetooth† | Completed sessions and available event details. |
| [React Health Luna TravelPAP (LT2000)](Guides/Machines.md#luna-travelpap) | Bluetooth† | Daily reports and LightTrip scores for a night or a date range. |
| [React Health Luna G3X (G4600)](Guides/Machines.md#luna-g3x) | iCode QR+† | Daily summaries. Scan on iPhone or iPad, or open a photo on iPhone, iPad or Mac. |
| [React Health Luna G3 BPAP (25A, 30VT)](Guides/Machines.md#luna-g3-bpap) | iCode QR+† | Daily summaries from scans or photos. Extended reports include separate inhale and exhale pressures. |
| [Löwenstein prisma SMART and prisma SOFT](Guides/Machines.md#löwenstein-prisma) | SD card† (folder, ZIP or `statistic.psstat`) | Daily summaries and detailed recordings. The statistics file alone provides summaries. |
| [Löwenstein prisma SMART plus, SMART max, SOFT plus and SOFT max](Guides/Prisma.md) | SD card† or Bluetooth† | The same SD card data, plus usage history, live readings and automatic usage sync over Bluetooth. |

### Supported software and files

| Software | What you can do |
| --- | --- |
| [CpapDash and HMS-CPAP](Guides/Machines.md#getting-data-in) | Connect to your own HTTPS server for up to 365 daily summaries and 90 detailed nights. Watch a live session while the screen is active. |
| [ResMed myAir](COMPATIBILITY.md#which-files-can-i-open) | Import an account ZIP, an original one-page English sleep therapy PDF or a compatible version 1 JSON report. |
| [ResMed AirMini app and airmini-sync](Guides/Machines.md#airmini) | Review up to 30 English Dashboard screenshots, try a text usage log or open an airmini-sync `sleep_data.json` export. |
| [OpenSnooze](Guides/Daily.md#backup-and-restore) | Restore a JSON backup, import a nightly CSV or [sync directly](Guides/Devices.md#nearby-sync) between an iPhone and a nearby iPad or Mac. |
| [Apple Health](Guides/Daily.md#sleep-stages) | Compare sleep stages, heart rate and blood oxygen with an existing therapy report on iPhone or iPad. |
| [Home Assistant](Guides/HomeAssistant.md), [Node-RED, n8n and MQTT](Guides/Workflows.md) | Send selected readings and events to a smart home integration, an HTTPS webhook or an MQTT broker over TLS. |
| [Siri and Shortcuts](Guides/Devices.md#apple-watch-widgets-and-shortcuts) | Ask for a summary, get a single measurement or open the connection status screen. |

Missing a model or format? Choose **Request a machine** under **Connect my CPAP** or **Request software or a file type** under **Use another source**.

## 🚀 Features

| | Feature |
| :---: | --- |
| 📥 | Preview new and updated nights before saving. View one machine’s history or combine several. |
| 📷 | Turn on weekly scan reminders for Luna G3X and G3 BPAP. |
| 🌙 | See how usage, mask seal, events per hour and mask removals contribute to your myAir score. |
| 📈 | Compare nights, review travel dates and track how often you meet your weekly goal. |
| 🛏️ | Customize a dim bedside clock with the readings you want to see during therapy. |
| 🔔 | Choose when to get a morning summary, a weekly recap or a reminder to replace supplies. |
| 🏠 | Choose which machines can trigger smart home routines. |
| ⌚ | Check your latest night on the **Apple Watch** face, rate your rest, add a widget or ask **Siri**. |
| 🔄 | Sync reports directly between an iPhone and a nearby iPad or Mac. |
| 📄 | Create a PDF for an appointment, export readings as CSV or back up reports as JSON. |

## 📚 Guides

**[Browse the OpenSnooze guides →](Guides/README.md)**

Find illustrated walkthroughs, troubleshooting tips and instructions for building the app. For step-by-step help on your device, open **Settings → Guides**.

## ⚖️ License

OpenSnooze’s original code is available under the [MIT License](LICENSE). Third-party code and fonts retain their own terms. See the notices for [AirSense and BigInt](App/AirSenseNotices.txt), [MQTT and Promise](App/MQTTNotices.txt), [Manrope](App/ManropeLicense.txt) and [DreamStation 2](App/DreamStationNotices.txt). The optional development project also includes [AirMiniKit and libairmini](AirMiniDevelopment/AirMiniNotices.txt).

The license grants no rights to trademarks, service logos, the developer’s photograph, or Apple’s symbols and device artwork.
