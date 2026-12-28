# OpenSnooze support

<p align="center">
  <strong>English</strong>&nbsp; <a href="Languages/bg/SUPPORT.md">Български</a>&nbsp; <a href="Languages/de/SUPPORT.md">Deutsch</a>&nbsp; <a href="Languages/es/SUPPORT.md">Español</a>&nbsp; <a href="Languages/fr/SUPPORT.md">Français</a>&nbsp; <a href="Languages/it/SUPPORT.md">Italiano</a>&nbsp; <a href="Languages/ja/SUPPORT.md">日本語</a><br>
  <a href="Languages/ko/SUPPORT.md">한국어</a>&nbsp; <a href="Languages/pt/SUPPORT.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="Languages/ru/SUPPORT.md">Русский</a>&nbsp; <a href="Languages/fi/SUPPORT.md">Suomi</a>&nbsp; <a href="Languages/uk/SUPPORT.md">Українська</a>&nbsp; <a href="Languages/zh-Hans/SUPPORT.md">简体中文</a>
</p>

[OpenSnooze](README.md) · [Compatibility](COMPATIBILITY.md) · [Guides](Guides/README.md) · [Privacy](PRIVACY.md)

For step-by-step help in the app, open **Settings → Guides**. If you’re still on the welcome screen, tap **Help & feedback**.

## Find a missing night

1. Open **Settings → Machines → Show nights from** and choose **All machines**.
2. Check the date you went to bed as well as the date you woke up. A session that continued past noon may appear as one night under the earlier date.
3. For AirSense 11, wait until therapy has stopped. Open **Settings → Machines → AirSense 11**, tap **Read last 14 days**, review the dates and tap **Save nights**.

[Check the last successful save](Guides/Daily.md#missing-night) · [Set up automatic saves](Guides/Machines.md#airsense-11-pairing) · [Sync an iPhone with an iPad or Mac](Guides/Devices.md#nearby-sync)

## Connect a machine

- **AirSense 11.** Tap **Find my AirSense** and select your machine. Pairing can replace an existing Bluetooth connection. If you decide to switch, enter all four digits on the machine, including any leading zero. [Pairing help](Guides/Machines.md#airsense-11-pairing)
- **Löwenstein prisma.** Use [the SD card steps](Guides/Machines.md#löwenstein-prisma) for all SMART and SOFT models. Try statistic.psstat alone if detailed recordings fail. For plus/max Bluetooth, close other readers, wake the machine and wait for standby. Pairing may displace prisma APP.
- **Luna TravelPAP LT2000.** After therapy, close LightTrip and press the Bluetooth button once. Search while the blue light flashes and match the name to the machine label. For a gap or interrupted read, reconnect and select **Read all available nights** if offered. See the [illustrated steps](Guides/Machines.md#luna-travelpap). Please omit serial numbers and Bluetooth data from feedback.
- **DreamStation 2.** Wait until therapy ends. Close DreamMapper and check that Airplane Mode is off on the machine. Stay nearby with the app open. If a repeat read misses older nights, choose **Read all available sessions**. See the [illustrated steps](Guides/Machines.md#dreamstation-2) before pairing.
- **Transcend Micro.** After therapy, close MySleepDash and leave the machine plugged in. Green means another device is connected. If the light is white, briefly press Bluetooth. When it turns blue, tap **Find my Micro**. [Check connection options](COMPATIBILITY.md#transcend-micro)
- **AirMini.** Sync with the AirMini app first. Select a date on its Dashboard, take a screenshot showing the score and all four rows, then choose **AirMini** in OpenSnooze. [Review and save a night](Guides/Machines.md#airmini)
- **HMS-CPAP or CpapDash.** Use the direct HTTPS server address with a certificate your device trusts. Redirects and Home Assistant ingress links won’t work. [Import instructions](Guides/Machines.md#getting-data-in)

## Import a myAir report

### myAir account ZIP

Request a copy of your account data from myAir. Save the original ZIP to Files and leave it zipped. In OpenSnooze, choose **Settings → Reports & files → Import from Files**, select the ZIP and review the dates. If the archive is damaged or password protected, request a fresh export.

### myAir sleep therapy PDF

In a browser, sign in to myAir and open **Library → Sleep therapy report**. Save the original one-page English PDF to Files. Choose **Import from Files** in OpenSnooze. Scans, screenshots, reprinted copies and locked PDFs won’t work.

**Picked the wrong file?** Use **Settings → Reports & files → Undo last import** before closing the app or changing saved machine records. [See what each format includes](COMPATIBILITY.md#which-files-can-i-open)

## Get help with a feature

- [Understand the nightly score and graphs](Guides/Nights.md)
- [Choose which readings appear in my morning notification](Guides/Daily.md#morning-notification)
- [Connect Home Assistant](Guides/HomeAssistant.md#connect-once) or [troubleshoot a missed routine](Guides/HomeAssistant.md#trace-a-missed-routine)
- [Check the Tailscale setting when Home Assistant opens but updates are missing](Guides/HomeAssistant.md#when-home-assistant-opens-but-updates-are-missing)
- [Change the app language or make text easier to read](Guides/Devices.md#appearance)
- [Back up or restore my reports](Guides/Daily.md#backup-and-restore)
- [Control sharing and delete saved data](PRIVACY.md#your-reports-and-devices)

## Contact the developer

Choose **Help & feedback → Send feedback** or tap **Report this problem** after an error. Include your app version, what you tried and what happened. You can also use the [feedback form](https://opensnooze.app/feedback) or email [swiftyspiffy@gmail.com](mailto:swiftyspiffy@gmail.com).

**Keep personal information private.** Leave out health details, reports, serial numbers, passwords, pairing codes and webhook addresses. Avoid posting logs or screenshots in public GitHub issues.

Turn on **I’d like an email reply** to include a reply address with your message. You can also attach [optional logs](Guides/Privacy.md#help-and-feedback) and up to 10 screenshots or videos, with at most two videos of up to 15 seconds each. Review everything before sending. [How feedback is handled](PRIVACY.md#diagnostics-and-feedback)
