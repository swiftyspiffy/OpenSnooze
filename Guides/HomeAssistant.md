# Home Assistant routines

[All guides](README.md) · [Morning shades](#morning-shades) · [Bedtime door check](#bedtime-door-check) · [Travel](#keep-home-routines-off-when-traveling) · [Troubleshooting](#trace-a-missed-routine)

These examples use the **OpenSnooze integration** in Home Assistant. Your phone talks to your AirSense 11 and tells Home Assistant when therapy starts or ends. You can leave the nightly results and live measurements private. For an existing webhook automation, see [Home Assistant webhooks](SmartHome.md#home-assistant-webhooks).

## Connect once

Check that the pairing link starts with `https://`. For an older HTTP link, see [Secure address](#secure-address).

If your phone already appears under **OpenSnooze** in Home Assistant and you have a saved destination in the app, skip steps 2 and 3.

1. On your phone, [pair your AirSense 11](Machines.md#airsense-11-pairing) and turn on **Keep connected**. Open **Settings → Connection & activity** and look for **Listening for session changes** before bed.
2. In Home Assistant, [install the integration](https://github.com/swiftyspiffy/hass-opensnooze#install) if needed. Open **Settings → Devices & services → Add integration → OpenSnooze**. Already added your phone? Select the gear next to it, then **Show pairing code**.
3. In OpenSnooze, open **Settings → Smart home → Home Assistant → Scan QR code**. Scan the code on another screen or paste the address. Keep it private. Check the address, tap **Save connection** and finish setup in Home Assistant.
4. Open your saved destination in OpenSnooze. Under **Live events**, switch on **Session started** and **Session ended**. Leave the phone’s session **notifications** off if you don’t want a separate alert.
5. If existing routines respond to tests, use a separate OpenSnooze entry and destination for practice. Choose **Test events → Connection check → Send test event**. In Home Assistant, look at the OpenSnooze phone’s **Update** entry. Check for a new timestamp and the event type `test`. The **Connected** indicator tracks Bluetooth separately.

**Test with a message first.** A simulated session can run real routines. Both guides below start with the connection check and a notification.

## Secure address

If a connection says **Paused**, your routines won’t receive updates until you save a secure address.

1. Check the pairing code in Home Assistant. Use an HTTPS address for the same Home Assistant server, reachable from your phone with a trusted certificate. A local HTTP address can appear if Home Assistant has no secure internal URL configured.
2. Ask the person who manages your server for its secure address. Don’t just change the letters in the old link. Keep the original private `/api/webhook/…` path, and never share the code with another site.
3. In **Settings → Smart home**, choose the destination and **Edit name or address**. Paste the full secure link, check the host and save. Changing the address clears queued messages and rotates machine identifiers. Check any routines that target one machine.
4. Disable real actions before using **Test events → Connection check**. Verify receipt in Home Assistant, then re-enable only the routines you want.

## When Home Assistant opens but updates are missing

If OpenSnooze shows **Delivery unconfirmed**, Home Assistant replied but didn’t say whether it received the event. Check your phone’s **Update** time in Home Assistant before trying again. If you made a webhook automation yourself, check its trace instead. It may have already run.

**Using Tailscale?** Keep the current HTTPS address. On your iPhone or iPad you can pair with a six-digit code.

1. In Home Assistant, open **Settings → Devices & services → OpenSnooze**. Tap the gear next to your device. Choose **Allow Tailscale devices → Pair with a connection check**. Keep that page open.
2. Within three minutes, open your saved destination in OpenSnooze. Tap **Test events → Connection check → Send test event**.
3. Enter the six digits from OpenSnooze into Home Assistant, then choose **Approve device**. Send a second check and look for an **Update** with event type `test`.

If your app doesn’t show a code, [choose the device by name or enter the address](https://github.com/swiftyspiffy/hass-opensnooze#using-tailscale). Home Assistant needs to see the device’s own address. **Review or remove approved devices** lets you stop Tailscale access for a lost or replaced device.

**Using Home Assistant Link?** If you have a subscription, you can send events through Nabu Casa. In the gear menu, choose **Home Assistant Cloud (Link)**, turn it on and save. Open the gear again and choose **Show cloud pairing code**. Scan that private code in OpenSnooze and save. Test with a connection check. Turn off cloud access in the same menu to retire the address. The home network option stays available.

These options require version 0.3.0 or later of the OpenSnooze integration.

## Recover a missed night

Use a destination paired with the [OpenSnooze integration](https://github.com/swiftyspiffy/hass-opensnooze) version 0.4.0 or later. A direct automation webhook can run actions on any message.

1. Open **Settings → Smart home**, select your Home Assistant destination and tap **Replay previous night**.
2. Check the machine, date and recorded start and end times. Tap **Recorded night** to pick another date. Only saved reports with complete intervals are available.
3. Leave **Run live routines now** off. Tap **Save to calendar** and confirm. In Home Assistant, open **Calendar** and select **Therapy history**. You’ll see each session on its original date. Your score, pressure and other readings stay private.

**Want the lights or shades to respond now?** In Home Assistant, open **Settings → Devices & services → OpenSnooze**. Tap the gear next to your device, enable **Allow live replay** and save. In OpenSnooze, check that both session events are on and the machine is allowed. Choose the night, turn on **Run live routines now**, tap **Save and run routines** and confirm. Check your surroundings first. Real devices may move.

OpenSnooze checks the saved session against your sharing and wake-up settings. Home Assistant runs one start and one end about a second apart, even for a night with breaks. Home Assistant checks the current time and records new actions now. Active therapy and previously replayed sessions can block a replay. If delivery is uncertain, check **Calendar** and the automation’s **Traces** before trying again. The app never queues a replay to run later.

## Morning shades

The cue is the machine stopping therapy. A morning time window keeps a 3 AM mask break from raising the shades.

<img src="Images/shades.png" width="384" alt="When a session ends between 6 AM and 1 PM, open the bedroom shades.">

1. [Connect once](#connect-once). In Home Assistant open **Settings → Automations & scenes → Create automation → Create new automation**.
2. Under **When**, choose **Add trigger → By target**. Pick the OpenSnooze phone’s **Update** entity, select [Event received](https://www.home-assistant.io/triggers/event.received/) and choose the event type `test`.
3. Under **Then do**, add [Create persistent notification](https://www.home-assistant.io/integrations/persistent_notification/) with the message “The shades would open now.” Save the automation.
4. Send another **Connection check** from OpenSnooze. Look for the message in Home Assistant. If it’s missing, [check the trace](#trace-a-missed-routine) before continuing.
5. Edit the automation. Replace `test` with **only** `session_ended`. Under **And if**, add a [Time condition](https://www.home-assistant.io/conditions/time/). Try **after 6 AM** and **before 1 PM**, or choose a window that fits your mornings.
6. Leave the notification in place for a morning to check the timing. When it works, replace that action with [Open cover](https://www.home-assistant.io/actions/cover.open_cover/) and select **only the bedroom shades**. Save.

**Getting up briefly in the morning?** In OpenSnooze, **Settings → Connection & activity → Allow a break of → 5 min** gives you time to restart therapy. This delay affects other session routines and alerts too. It requires another confirmation from the machine, which can be delayed or missed while the phone is locked. Use **No delay** for the quickest response.

## Bedtime door check

Get one reminder if a lock or garage door needs attention, including when a device can’t report its state. This routine only checks and sends a message. It never moves a door or operates a lock.

<img src="Images/doors.png" width="384" alt="If the garage door is open when a session starts, send a reminder.">

1. [Connect once](#connect-once). Create a **new** automation. Under **When**, choose **Add trigger → By target**. Select the phone’s **Update** entity, then **Event received** and the event type `test`.
2. Under **And if**, add **Blocks → Not**. Inside **Not**, choose **Blocks → And** once. Inside that group, add a [State condition](https://www.home-assistant.io/conditions/state/) for each device you want to check.
   - Front door [lock](https://www.home-assistant.io/integrations/lock/) is **Locked**.
   - Back door lock is **Locked**.
   - Each garage [door](https://www.home-assistant.io/integrations/cover/) is **Closed**.
   - To check whether a door is physically shut, include its door contact sensor as **Closed** too. A lock alone reports the bolt position.
3. Under **Then do**, choose [Send a notification to your phone](https://companion.home-assistant.io/docs/notifications/notifications-basic/) if you have the Home Assistant companion app, or **Create persistent notification** for a message inside Home Assistant. Try “Please check the doors. A lock or garage door couldn’t be confirmed.”
4. Save and send a **Connection check**. If all states match, the [automation trace](https://www.home-assistant.io/docs/automation/testing/) should stop at the condition. To test the alert without touching a door, temporarily change one condition from **Locked** to **Unlocked** while that lock reports **Locked**. Save, send another check and confirm the notification arrives.
5. Restore **Locked** and change the trigger from `test` to **only** `session_started`. Save. Add an evening time window if you’d like to skip naps.

**Why the two groups?** [And](https://www.home-assistant.io/conditions/and/) asks whether every device reports the expected state. [Not](https://www.home-assistant.io/conditions/not/) reverses that one answer. A single unlocked, jammed, open, unknown or unavailable device is enough to get a reminder.

Use this as an extra reminder. A missed event, an outdated sensor reading or a delayed notification can leave you with no message. Silence doesn’t confirm the house is secure.

## Keep home routines off when traveling

Choose the machine that stays in your bedroom. This works with Home Assistant, MQTT, Node-RED and n8n. You can still see both machines together in Night and History.

<img src="Images/homeOnly.png" width="384" alt="Only selected machines is on. Only Home is checked and Only Travel is unchecked.">

1. Open **Settings → Smart home**. Tap the connection that runs your home routines.
2. Tap **Machines** and turn on **Only selected machines**.
3. Under **Use just one machine**, tap **Only Home**. If you haven’t named your machine, look for its model instead.
4. Check **Session started** for bedtime and **Session ended** for waking up. Tap **Save**. The same event switches must also be on in the connection. Repeat for each home connection.
5. Back in **Smart home**, open **Automation simulator**. Choose a saved night from your travel machine. Look for **Machine excluded**. This preview sends nothing. **Test events** can trigger real routines.

New machines stay off until you select them. This setting follows the machine, so if you take the bedroom machine on a trip, turn it off in this list before you leave. HMS-CPAP combines its live sessions under one choice. A Transcend Micro can share saved reports only.

## Trace a missed routine

Check these in order to see where the signal stopped.

<img src="Images/trace.png" width="384" alt="Look for Session ended, then Smart home update sent, then check the automation in Home Assistant.">

1. **Did OpenSnooze see it?** In **Settings → Connection & activity → Recent activity**, look for **Session started** or **Session ended** at the expected time. A Bluetooth disconnect doesn’t count as a stop. Reopen OpenSnooze if you swiped it away.
2. **Did the phone send it?** Look for **Smart home update sent**, **Waiting to resend** or **Delivery failed**. Check the switches under **Settings → Smart home →** your destination. A saved report can arrive later without replaying a missed session change.
3. **Did Home Assistant receive it?** Check the phone’s **Update** time and event type. Send a **Connection check** if needed. This verifies the path to Home Assistant. A finished routine listening only for session events should ignore it.
4. **What ran?** Open the automation’s [trace](https://www.home-assistant.io/docs/automation/testing/) for that time. Check the selected phone, event type, time window and each condition. Avoid running the final actions manually while troubleshooting moving shades.

[Back to all guides](README.md)

---

<p align="center">
  <strong>English</strong>&nbsp; <a href="../Languages/bg/Guides/HomeAssistant.md">Български</a>&nbsp; <a href="../Languages/de/Guides/HomeAssistant.md">Deutsch</a>&nbsp; <a href="../Languages/es/Guides/HomeAssistant.md">Español</a>&nbsp; <a href="../Languages/fr/Guides/HomeAssistant.md">Français</a>&nbsp; <a href="../Languages/it/Guides/HomeAssistant.md">Italiano</a>&nbsp; <a href="../Languages/ja/Guides/HomeAssistant.md">日本語</a><br>
  <a href="../Languages/ko/Guides/HomeAssistant.md">한국어</a>&nbsp; <a href="../Languages/pt/Guides/HomeAssistant.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../Languages/ru/Guides/HomeAssistant.md">Русский</a>&nbsp; <a href="../Languages/fi/Guides/HomeAssistant.md">Suomi</a>&nbsp; <a href="../Languages/uk/Guides/HomeAssistant.md">Українська</a>&nbsp; <a href="../Languages/zh-Hans/Guides/HomeAssistant.md">简体中文</a>
</p>
