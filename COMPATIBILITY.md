# OpenSnooze compatibility

<p align="center">
  <strong>English</strong>&nbsp; <a href="Languages/bg/COMPATIBILITY.md">Български</a>&nbsp; <a href="Languages/de/COMPATIBILITY.md">Deutsch</a>&nbsp; <a href="Languages/es/COMPATIBILITY.md">Español</a>&nbsp; <a href="Languages/fr/COMPATIBILITY.md">Français</a>&nbsp; <a href="Languages/it/COMPATIBILITY.md">Italiano</a>&nbsp; <a href="Languages/ja/COMPATIBILITY.md">日本語</a><br>
  <a href="Languages/ko/COMPATIBILITY.md">한국어</a>&nbsp; <a href="Languages/pt/COMPATIBILITY.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="Languages/ru/COMPATIBILITY.md">Русский</a>&nbsp; <a href="Languages/fi/COMPATIBILITY.md">Suomi</a>&nbsp; <a href="Languages/uk/COMPATIBILITY.md">Українська</a>&nbsp; <a href="Languages/zh-Hans/COMPATIBILITY.md">简体中文</a>
</p>

[OpenSnooze](README.md) · [Guides](Guides/README.md) · [Support](SUPPORT.md) · [Privacy](PRIVACY.md)

OpenSnooze supports iOS 18, iPadOS 18 and macOS 15 or later. The Mac version uses Mac Catalyst. The optional Apple Watch app needs a paired iPhone and watchOS 11 or later. To try the app without a machine, choose **Explore sample nights** on the welcome screen.

## Which machines can I use?

### ResMed AirSense 10

Choose **Connect my CPAP → AirSense 10** to [read an SD card](Guides/Machines.md#airsense-10-and-11-sd-cards). The experimental reader imports completed 25 Hz airflow recordings and available pressure, leak and event data from the DATALOG folder or its ZIP. It has been tested with synthetic files. Validation against a physical AirSense 10 card is pending. Bluetooth pairing is unavailable for this model.

### ResMed AirSense 11

[Connect by Bluetooth](Guides/Machines.md#airsense-11-pairing) to read up to 14 days at a time or save new nights automatically. Live session updates are available while connected.

**Already using myAir or Home Assistant over Bluetooth?** Pairing your AirSense 11 with OpenSnooze may replace that connection. Scanning alone leaves it unchanged. To keep your pairing, import a file or use your existing HMS-CPAP server.

AirSense 11 summaries include usage, mask intervals, pressure, leak and events per hour when available. OpenSnooze can [estimate a score](Guides/Nights.md#opensnooze-estimate) from these readings. To collect graphs during future sessions, enable **Live readings** and **Save overnight graphs**.

[Read an AirSense 11 SD card](Guides/Machines.md#airsense-10-and-11-sd-cards) from a DATALOG folder or ZIP. This experimental reader covers completed, uncompressed BRP EDF records at 25 Hz, with optional EVE events and PLD signals. It still needs comparison with physical cards and matching manufacturer reports.

### Löwenstein prisma SMART and SOFT

The [experimental reader](Guides/Prisma.md) imports SD card summaries and detailed recordings for SMART, SMART plus, SMART max, SOFT, SOFT plus and SOFT max on iPhone, iPad and Mac. The four plus/max models also have direct Bluetooth for usage history and live values. Pairing can displace prisma APP. Use SD for daily component indices, RECOVER and waveforms. Physical hardware validation is pending. prismaLINE devices are outside this reader’s scope.

### React Health Luna TravelPAP

The experimental [LT2000 Bluetooth reader](Guides/Machines.md#luna-travelpap) runs on iPhone, iPad and Mac. Start a read in standby and review the dated summaries before saving. Reports include therapy time, event indices, pressure, leak, LightTrip scores and any supported sensors and detail counts the machine supplies. Hardware verification is pending. [Reader notes](Guides/TravelPAP.md) explain the limits on event timing, leak comparisons and firmware support.

### React Health Luna G3X

The experimental [iCode QR+ reader](Guides/Machines.md#luna-g3x) targets the G3 X APAP (G4600). Scan with a supported iPhone or iPad, or choose a photo on iPhone, iPad or Mac. Readings can include daily use, AHI, event indices, pressure, average leak or high-leak time, periodic breathing, pulse, oxygen and ventilation. Availability depends on the record format.

This reader works with daily summaries only. It doesn’t import plain iCode text, SD files, live Bluetooth or cloud data. [Format notes and validation limits](Guides/LunaQR.md) describe the generated test cases. Physical machine testing is pending.

### React Health Luna G3 BPAP

Choose **Luna G3 BPAP** for the [25A or 30VT QR+ setup](Guides/Machines.md#luna-g3-bpap). The experimental reader supports camera and photo import, separate machine histories and weekly reminders. Extended records can include both mean and 95th-percentile pressures for inhalation (IPAP) and exhalation (EPAP), tidal volume, breathing rate and minute ventilation. Testing has used generated codes. Physical BPAP verification is pending.

React Health published a [pressure reporting notice for certain LG3800-30VT units](https://www.reacthealth.com/blog/post/medical-device-correction-update) with Targeted VT enabled. OpenSnooze cannot determine whether your device is affected.

### Philips DreamStation 2

The experimental [Bluetooth reader](Guides/Machines.md#dreamstation-2) for iPhone, iPad and Mac imports completed nights for review. It requires session summaries and can import them without a detail log. When available, details add timed events, delivered pressure, interval averages and total leak. A nonempty compliance log has an unsupported format and stops the read. No live monitoring, flow waveform or automatic sync. Pairing may replace a DreamMapper connection. Hardware verification is pending.

### Transcend Micro

[Read completed sessions over Bluetooth](Guides/Machines.md#getting-data-in) after therapy. Experimental [automatic sync](Guides/Machines.md#automatic-micro-sync) checks for new sessions when the saved Micro reconnects. Background timing depends on the firmware and operating system. Live session updates aren’t available.

### ResMed AirMini

On iPhone and iPad, [Read over Bluetooth](Guides/Machines.md#airmini) can request up to 30 days after therapy. This experimental reader needs iOS to expose the AirMini data service and the machine to identify each download. Interrupted reads are discarded. **Check machine status** is a separate one-time read for saved pairings. Live readings, high-resolution data and settings history are unavailable. Bluetooth leak units still need comparison with a real machine.

On all platforms you can import up to 30 English Dashboard screenshots, enter the values yourself or use an airmini-sync JSON file. The experimental [usage log importer](Guides/Machines.md#experimental-usage-log) recognizes clearly labeled dates and durations in text files. Actual feedback exports still need verification.

### HMS-CPAP and CpapDash

[Connect to your server over HTTPS](Guides/Machines.md#getting-data-in) for up to 365 daily summaries and 90 detailed nights. Live updates work only while **Watch this session** is open and the screen is active.

## Which files can I open?

Choose **Use another source → Files → Import from Files** on the welcome screen or **Settings → Reports & files → Import from Files**. Check the dates and the destination machine before saving.

- **[myAir account ZIP](SUPPORT.md#myair-account-zip)** includes nightly summaries, scores, mask counts, achievements and available leak and breathing event rates. It omits individual event times.
- **[myAir sleep therapy PDF](SUPPORT.md#myair-sleep-therapy-pdf)** includes printed summaries. OpenSnooze estimates up to 365 days of usage and 30 days of events per hour from the charts. Use the original one-page English PDF.
- **[myAir JSON](Guides/Machines.md#getting-data-in)** imports the nightly readings in compatible version 1 reports.
- **[AirMini JSON](Guides/Machines.md#airmini)** from an airmini-sync `sleep_data.json` file can include session times, breathing events, pressure and leak.
- **[OpenSnooze JSON or CSV](Guides/Daily.md#backup-and-restore)** restores a saved report with available details from JSON or nightly totals from CSV. The appointment PDF is for sharing.

## What else can I connect?

- [Apple Health](Guides/Daily.md#sleep-stages) can show recorded sleep inside and outside timed sessions, heart rate and blood oxygen. It can’t supply a CPAP report by itself.
- [Nearby sync](Guides/Devices.md#nearby-sync) lets an iPhone share saved reports with an iPad or Mac without pairing both devices to the same machine. Keep both apps open for Mac transfers.
- Use Apple Health and Live Activities on supported mobile devices. On Mac, paste the secure address to connect Home Assistant.
- [Home Assistant](Guides/HomeAssistant.md), [MQTT, Node-RED and n8n](Guides/Workflows.md) can receive selected readings or events. Live events require a live source. Delivery can be delayed or missed.

For other models or file types, choose **Request a machine** under **Connect my CPAP** or **Request software or a file type** under **Use another source**. For machine-specific help, see the [manufacturer manuals](Guides/Hardware.md).
