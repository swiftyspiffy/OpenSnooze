# Smart home connections

[All guides](README.md) · [Home Assistant](#local-home-assistant-integration) · [MQTT](#mqtt-and-home-assistant-discovery) · [Webhooks](#other-webhooks) · [Test events](#test-events) · [Message format](#message-format)

## Set up a destination

> [!IMPORTANT]
> **Using Tailscale with Home Assistant?** The Home Assistant app can work even when OpenSnooze updates are blocked. Open **Settings → Devices & services → OpenSnooze → gear next to your device → Allow Tailscale devices**. Choose **Pair with a connection check** to approve your iPhone or iPad without looking up its IP address. [Follow the steps](HomeAssistant.md#when-home-assistant-opens-but-updates-are-missing).

**Reinstalling?** A fresh installation pauses automatic sending and AirSense monitoring even if the pairing or destinations remain in Keychain. Review each destination and enable the events you want. An ordinary upgrade preserves your choices.

**Upgrading from a local HTTP connection?** [Update the destination](HomeAssistant.md#secure-address) before relying on your morning or bedtime routines. Every webhook now requires HTTPS, and brokers require MQTTS.

Choose **Settings → Smart home** or **Help & feedback → Smart home** on the welcome screen. Add as many destinations as needed. Select each one to choose its own events and readings. Use **Edit name or address** to rename it or replace the receiver. Renaming preserves waiting updates. Changing the address or credentials clears waiting updates and keeps your sharing choices. Changing an MQTT broker requires entering its credentials again. Start with **Home Assistant** for a routine, **MQTT** for dashboard sensors, or **Other webhook** for a JSON receiver. No new Bluetooth pairing or custom integration is required.

1. Save the destination. All automatic sends start off. **Test events → Connection check** sends a simple test without readings. Review the receiving actions first.
2. Select usage, AHI, leak, score or mask counts. **Review & send latest night** shows the destination and readings before sending. The sample library stays on the device.
3. Optionally enable **Send after each save**. You can skip individual manual sends in the import review. Automatic AirSense saves send without a prompt. This publishes the latest reporting date with data in the saved report, including when saving a manual import of older history. It skips an empty provisional day and sends nothing if all selected readings are missing. The latest identical automatic result is suppressed. A changed result can be sent again.
4. **Session started** and **Session ended** work independently of notification settings. They require live monitoring in AirSense 11 or HMS-CPAP. The first observation, a disconnect and a reconnection do not trigger events. An iPhone that is offline or suspended can miss a change. Automatic results retry for up to 24 hours, session events for 90 seconds. New session changes supersede old ones. Delivery depends on iOS granting execution time. Use these events for convenience routines only.

## Machines, wake-up filters and delivery history

- [Choose just your home machine](HomeAssistant.md#keep-home-routines-off-when-traveling) under **Smart home → destination → Machines**. You can allow starts and stops separately. Turn on each event at the destination, then choose which machines may send it. With filtering on, a combined view cannot be sent manually. Save a first report to make an imported machine selectable. HMS live sessions have a single separate source.
- Existing destinations omit machine IDs until you opt in. Selected sources send a random, destination-specific `machine_id` and a `machine_type`. The [Home Assistant integration](https://github.com/swiftyspiffy/hass-opensnooze) can create separate devices from real events. MQTT topics are unchanged. Receivers can branch on these fields. Editing an address rotates the IDs. Changing sharing options clears pending deliveries for that destination.
- **Wake-up filter** optionally limits **Session ended** to a local time window and an observed session length. Use a dedicated receiver for morning routines if another receiver needs every stop. Filtering a stop can leave a paired start/stop sensor active. You can apply a similar filter independently to a session-end alert or a delayed summary.
- **Allow a break of** defaults to five minutes and applies to every alert and destination. Resuming in time cancels the pending stop. The wake-up filter excludes breaks from session length and uses the original stop time. A delay requires another reading and may be missed during suspension. Choose **No delay** for immediate events.
- **Smart home → Automation simulator** previews what OpenSnooze would send for one saved night using your current settings. No event is sent. It assumes uninterrupted monitoring and a save after therapy. Home Assistant and other receivers apply their own rules separately.
- **Smart home → Automation history** shows recent session changes, skipped sends, attempts, retries and outcomes. Filter by destination to troubleshoot. A receipt confirms delivery. Check the receiver’s trace for the actual action.

## Test events

Open a saved destination, tap **Test events**, then choose an example and review its destination and readings. Tap **Send test event** to send it once. Try a connection check, connect or disconnect, start or end a session, send a live snapshot, or send a partial night, a complete night or a night with total leak. Night examples use yesterday’s date. The examples use made-up readings even when sharing is off. They never read your reports, save a night, change your settings, or enter the offline queue.

**Tests can trigger real actions and overwrite sensor values.** Use a separate test destination if you want to protect existing history. The message uses the regular event name and MQTT topic, with `simulated: true` and a fresh event ID. Webhook automations can filter on this flag. The current Home Assistant integration treats examples like real events. Try the partial night before the complete one because Home Assistant skips older nights and ignores partial updates for a completed date. Check sensors or the receiver’s automation trace to confirm what ran.

## Home Assistant webhooks

Create an automation with a [Webhook trigger](https://www.home-assistant.io/triggers/webhook/), leave POST and local access enabled, then paste its full HTTPS URL into OpenSnooze. Each webhook ID belongs to one automation. Use `trigger.json.event_type` to choose actions. Check the automation trace after testing. Direct automations can return HTTP 200 even when they run, the same response Home Assistant sends for a blocked or unknown webhook. OpenSnooze shows **Delivery unconfirmed** and won’t automatically retry that response.

For a ready-made receiver, use [HomeAssistant.yaml](../Examples/HomeAssistant.yaml) in **Edit in YAML** on a new automation. Replace the placeholder with a private, randomly generated ID before saving. A test creates a Home Assistant notification. Other messages fire the local event `opensnooze_data`. In a second automation, use an Event trigger for `opensnooze_data` with event data `{"type":"session_started"}`, for example to dim a light. Night results are available under `trigger.event.data.result`.

## Local Home Assistant integration

The [OpenSnooze integration](https://github.com/swiftyspiffy/hass-opensnooze) creates a local webhook, device, event entity, therapy and connectivity binary sensors, live readings and nightly sensors. No second Bluetooth link is needed.

**Missed a night?** With integration 0.4.0 or later, choose **Replay previous night** on your saved destination. [Save recorded sessions to Calendar or deliberately run live routines now](HomeAssistant.md#recover-a-missed-night). Live replay starts off and asks for confirmation.

The integration confirms accepted updates with HTTP 204. If you see **Delivery unconfirmed**, [check the connection, Tailscale and Home Assistant Link options](HomeAssistant.md#when-home-assistant-opens-but-updates-are-missing) before sending again.

If this is your first time connecting, [install the integration](https://github.com/swiftyspiffy/hass-opensnooze#install) in Home Assistant first.

1. In Home Assistant, open **Settings → Devices & services → OpenSnooze**. Select the gear next to your iPhone or iPad, then **Show pairing code**. The code is also shown during initial setup. Integration 0.3.0 adds optional **Allow Tailscale devices** and **Home Assistant Cloud (Link)** options in that menu.
2. In OpenSnooze, open **Settings → Smart home → Home Assistant → Scan QR code**. Point the camera at the code on another screen. If you’re setting up on one device, copy and paste the address instead. Scanning happens on the device. It only fills in the private address.
3. Check the destination, then tap **Save connection**. Finish setup in Home Assistant before sending a test. Enable both session switches for therapy state. Connection changes and live readings have independent switches.

The offline queue stores up to 64 automatic updates per destination in a backup-excluded file available after first unlock. Each retry keeps its event ID. Connection sharing sends the last known link when enabled and refreshes it on fresh foreground observations or after four hours of continued contact. Connection updates retry for up to 90 seconds, independently of session changes. Only the latest link state is retried. A new process waits for a fresh Bluetooth observation. Manual sends, live snapshots, tests and sensor setup are one-time attempts. Changing a destination’s sharing choices or forgetting it clears its queue. A receiver can process a request even if the reply is lost, so deduplicate by event ID before triggering actions.

## MQTT and Home Assistant discovery

Connect to an encrypted broker such as `mqtts://broker.example.com:8883`. Confirm the TLS port with the broker operator. Use a dedicated account. **MQTT details** shows the random topic assigned to this connection. Give the account publish access only to those topics and, if needed, its discovery topic.

For Home Assistant, connect the [MQTT integration](https://www.home-assistant.io/integrations/mqtt/) to the same broker with discovery enabled at the default prefix. Choose **Add or refresh sensors** once, wait for the OpenSnooze device to appear, then send a night. Eight sensors cover report date, partial status, usage, AHI, leak, total leak, score and mask count. Refresh discovery after changing live or connection sharing to add the corresponding sensors. A separate [event entity](https://www.home-assistant.io/integrations/event.mqtt/) exposes session changes. Missing readings become unknown. The sensors expire after 48 hours without an update.

- Results use `opensnooze/<channel>/night`, session changes use `opensnooze/<channel>/session`, live snapshots use the live suffix, connection changes use the connection suffix, and connection checks use `opensnooze/<channel>/test`. Messages use QoS 1 without retention. Subscribers must be online. Automations should tolerate duplicate deliveries.
- Only the device description at `homeassistant/device/opensnooze_<channel>/config` is retained. Choose **Remove sensors** before forgetting if you want that setup removed. This does not erase history recorded by subscribers.

## Other webhooks

Use a private HTTPS JSON POST endpoint that responds with HTTP 2xx. For [Node-RED](https://cookbook.nodered.org/http/post-json-data-to-a-flow), import [Node-RED.json](../Examples/Node-RED.json), replace the placeholder path with a long random value, restrict network access, then deploy. The switch outputs are night, start, end, test, connection and live in that order. Only the test output has a debug node, which displays just the event name.

### n8n

1. Import [n8n.json](../Examples/n8n.json). Open **Receive OpenSnooze**, replace the placeholder in the path with a long random value and restrict access to trusted clients. Anyone who knows a reachable webhook URL can trigger it.
2. Publish the workflow. Copy the HTTPS [Production URL](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.webhook/) into **Settings → Smart home → Other webhook**. Save and choose **Test events → Connection check**.
3. Connect your actions after **Night saved**, **Session started**, **Session ended**, **Connection changed** or **Live readings**. Leave **Test received** separate. Read values such as `$json.body.usage_minutes` from the input and check that each optional field exists. A successful response acknowledges routing only.

The workflow accepts the six version 1 event types and returns HTTP 400 for unknown events or versions. It disables saving execution history, but n8n can still store request bodies temporarily before [deleting execution data](https://docs.n8n.io/hosting/scaling/execution-data/). Review retention, backups and access before sending health data.

## Message format

Both transports use the same versioned JSON. The following readings are synthetic.

```json
{
  "version": 1, "event_type": "night_saved", "time": "2026-10-19T14:15:00Z",
  "date": "2026-10-18", "partial": false,
  "usage_minutes": 411, "ahi": 1.4, "leak_l_min": 8.5, "score": 93, "mask_count": 3
}
```

`time` is the event time in UTC. `date` is the source reporting day. Usage is therapy time. AHI is events per hour. Total leak uses `total_leak_l_min` instead of `leak_l_min`. Unselected or missing readings are omitted. Session changes and connection checks carry no nightly values. Automatic deliveries and test events include a unique `event_id`, also sent as the HTTP `Idempotency-Key`. Connection updates carry `connected`. Live messages can include `pressure_cm_h2o`, `live_leak_l_min`, `respiratory_rate`, `tidal_volume_ml` and `minute_ventilation_l_min` up to twice per minute.

Addresses and credentials are kept in this device’s Keychain. HTTPS or MQTTS is required, including on local networks. Existing unencrypted destinations stay editable. Automatic delivery, retries and tests pause until a secure endpoint is provided. Webhooks do not follow redirects. OpenSnooze sends directly to the chosen destination and excludes account details, hardware IDs, raw signals and HealthKit data. The destination may log or keep data. Sharing settings persist across report changes. **Forget connection** stops future sends and removes the saved credentials.

[Back to all guides](README.md)

---

<p align="center">
  <strong>English</strong>&nbsp; <a href="../Languages/bg/Guides/SmartHome.md">Български</a>&nbsp; <a href="../Languages/de/Guides/SmartHome.md">Deutsch</a>&nbsp; <a href="../Languages/es/Guides/SmartHome.md">Español</a>&nbsp; <a href="../Languages/fr/Guides/SmartHome.md">Français</a>&nbsp; <a href="../Languages/it/Guides/SmartHome.md">Italiano</a>&nbsp; <a href="../Languages/ja/Guides/SmartHome.md">日本語</a><br>
  <a href="../Languages/ko/Guides/SmartHome.md">한국어</a>&nbsp; <a href="../Languages/pt/Guides/SmartHome.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../Languages/ru/Guides/SmartHome.md">Русский</a>&nbsp; <a href="../Languages/fi/Guides/SmartHome.md">Suomi</a>&nbsp; <a href="../Languages/uk/Guides/SmartHome.md">Українська</a>&nbsp; <a href="../Languages/zh-Hans/Guides/SmartHome.md">简体中文</a>
</p>
