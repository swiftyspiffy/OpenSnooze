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
  <a href="COMPATIBILITY.md">Compatibility</a> ·
  <a href="SUPPORT.md">Support</a> ·
  <a href="PRIVACY.md">Privacy</a>
</p>

Keep reports from your home and travel CPAPs in one place. Compare last night with your usual range, wake up to a summary, or have your shades open when therapy ends.

**No account required.** Reports stay on your device by default. You choose what to sync or share.

OpenSnooze is a community project. We’re independent of Philips, ResMed and Transcend and don’t manufacture CPAP machines. The app reads reports without changing therapy settings or giving medical advice.

## ✅ Requirements

- **iPhone or iPad** running iOS or iPadOS 18 or later. The optional Apple Watch app requires a paired iPhone and watchOS 11 or later.
- **Mac** running macOS 15 or later. The [Mac Catalyst build](Guides/Development.md#build-and-test) shares the iPad interface and adds Mac menus and keyboard shortcuts.
- **A compatible machine or report.** To try the app without either, choose **Explore sample nights** on the welcome screen.

## 🚀 Features

| | Feature |
| :---: | --- |
| 📡 | Connect by Bluetooth to an **AirSense 11** or, after therapy, a **Transcend Micro**. Try the experimental [DreamStation 2](Guides/Machines.md#dreamstation-2) and [Luna TravelPAP](Guides/Machines.md#luna-travelpap) readers on iPhone, iPad and Mac, or the [AirMini reader](Guides/Machines.md#airmini) on iPhone and iPad. |
| 💾 | Read [Löwenstein prisma SMART and SOFT](Guides/Machines.md#löwenstein-prisma) SD cards. The plus and max variants also have experimental Bluetooth history and live readings. |
| 📥 | Import **myAir** reports, **AirMini** screenshots in batches, **AirSense 10 and 11** SD card recordings or **HMS-CPAP** data. |
| 📷 | Scan iCode QR+ on a [Luna G3X](Guides/Machines.md#luna-g3x) or [Luna G3 BPAP](Guides/Machines.md#luna-g3-bpap) or open a photo to review daily summaries. Optional weekly scan reminders are available for these QR+ models. |
| 🌙 | See how usage, mask seal, events per hour and mask removals add up to your score. |
| 📈 | On iPhone and iPad, compare therapy with **Apple Health** sleep, heart rate and blood oxygen. Review travel dates and prepare a custom appointment PDF. |
| 🛏️ | Customize a dim bedside clock with the readings you want to see during therapy. |
| 🔔 | Choose when to get a morning summary, a weekly recap or a reminder to replace supplies. |
| 🏠 | Send events by machine to **Home Assistant**, **Node-RED**, **n8n** or an **MQTT** broker. |
| ⌚ | Check your latest night on the **Apple Watch** face, rate your rest, add a widget or ask **Siri**. |
| 🔄 | Sync reports directly between an iPhone and a nearby iPad or Mac. |
| 📄 | Create a PDF for an appointment, export readings as CSV or back up reports as JSON. |

## 📚 Guides

**[Browse the OpenSnooze guides →](Guides/README.md)**

Find illustrated walkthroughs, troubleshooting tips and instructions for building the app. For step-by-step help on your device, open **Settings → Guides**.

## ⚖️ License

OpenSnooze’s original code is available under the [MIT License](LICENSE). Third-party code and fonts retain their own terms. See the notices for [AirSense and BigInt](App/AirSenseNotices.txt), [MQTT and Promise](App/MQTTNotices.txt), [Manrope](App/ManropeLicense.txt) [AirMiniKit and libairmini](App/AirMiniNotices.txt) and [DreamStation 2](App/DreamStationNotices.txt).

The license grants no rights to trademarks, service logos, the developer’s photograph, or Apple’s symbols and device artwork.
