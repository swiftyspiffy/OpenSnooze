# Connect other tools

[All guides](README.md) · [Node-RED](#bedtime-lamp) · [n8n](#nightly-log) · [MQTT](#mqtt-dashboard)

Each destination has its own switches in **Settings → Smart home**. Start with automatic sharing off. Choose only the readings you want to share. Keep addresses private and use a receiver you trust. A **Connection check** tests the route without sending your report. Other test events use made-up readings and can still run real actions.

## Bedtime lamp

Use this if you already control a dimmable lamp from Node-RED. You’ll need a live session source, such as an [AirSense 11 with Keep connected](Machines.md#airsense-11-pairing). No nightly measurements are needed.

<img src="Images/lamp.png" width="384" alt="When a session starts, skip test events and dim the lamp to 15 percent for real events.">

1. Import the [Node-RED flow](../Examples/Node-RED.json). In **Choose a private path**, replace the placeholder with a long random value. Restrict access to your network and deploy.
2. In OpenSnooze, select **Settings → Smart home → Other webhook**. Paste the full HTTPS address of that path, name it “Bedtime lamp” and tap **Save connection**.
3. Open **Bedtime lamp → Test events → Connection check → Send test event**. Look for `test` in Node-RED’s Debug sidebar.
4. In the flow, connect the **second** output of **Night / Start / End / Test / Connection / Live** to a temporary Debug node showing only `msg.payload.event_type`. Deploy and send **Test events → Session started**. Expect `session_started`.
5. Replace that temporary node with a [Switch node](https://nodered.org/docs/user-guide/nodes#switch) that passes only messages where `msg.payload.simulated` **is null**. Real events omit this field. Test events set it to `true`. After the switch, replace the incoming payload with the command your existing lamp flow expects, such as a fixed 15% brightness. A fixed level is safe to repeat if a message arrives twice.
6. Deploy and repeat the simulated start. The lamp should stay unchanged. In OpenSnooze, turn on **Session started** under **Live events** for this destination. Check the lamp at your next real session.

If you also use your machine for naps, add an evening time condition in your lamp flow.

## Nightly log

Use n8n to keep one row per reporting date. This example assumes a single machine. Reports from different machines with the same date can overwrite each other. Choose a private [n8n project](https://docs.n8n.io/data/data-tables/) whose members may see your data.

<img src="Images/nightlyLog.png" width="384" alt="A single entry for December 21 shows 6 hours 30 minutes as 6.5 hours in n8n.">

1. [Set up the included n8n workflow](SmartHome.md#n8n) and check the connection. In that project, create a data table with a text column named `night` and a number column named `hours`.
2. Connect a [Filter](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.filter/) to the [regular output](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.respondtowebhook/) of **Night saved**. Use a Boolean condition and require the following expression to be true. It excludes tests and missing usage while preserving a reported zero.

   ```js
   {{ $json.body.simulated !== true && !!$json.body.date && typeof $json.body.usage_minutes === 'number' }}
   ```

3. Connect the filter to a [Data Table node](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.datatable/rows/). Choose **Row → Upsert** and the table you created. Match `night` against `{{ $json.body.date }}`. Map `night` to that same value and `hours` to `{{ $json.body.usage_minutes / 60 }}`. Publish the workflow.
4. In the saved OpenSnooze destination, send **Test events → Completed night**. The table should stay empty. Then under **Nightly results**, select only **Usage time**. Tap **Review & send latest night**, check the date and destination, and send a real report when ready.
5. Check the table for the date and hours. Sending the same report again should update the same row. If you want this to happen automatically, enable **Send after each save**.

A partial night can change on the next save. To log only complete reports, add `&& $json.body.partial === false` to the filter expression. Check the table itself because the workflow responds before it writes the row.

## MQTT dashboard

Use this if your dashboard can read JSON from an MQTT broker.

<img src="Images/mqtt.png" width="384" alt="Select Usage time, review and send the latest night, then check the same duration on the dashboard.">

1. In **Settings → Smart home → MQTT**, enter your broker address and a dedicated account, then tap **Save connection**. Use the broker’s TLS port with `mqtts://`.
2. Open the saved destination and expand **MQTT details**. Copy the topic ending in `/#`. Give the app permission to publish to that channel and your dashboard permission to read it.
3. Start the dashboard subscriber first. Send **Test events → Connection check** and look for `test` on the topic ending in `/test`. The broker doesn’t retain these messages for later subscribers.
4. For your dashboard, replace the final `/#` with `/night`. Show the report’s `date`, `usage_minutes` and `partial` flag. Ignore messages where `simulated` is true. Show a dash if a reading is missing.
5. In OpenSnooze, select **Usage time**, clear any unwanted fields and tap **Review & send latest night**. Verify the date and value on the dashboard before enabling **Send after each save**.

For a live routine, subscribe to `/session` instead and enable the two session switches. Check [message fields](SmartHome.md#message-format) and [MQTT discovery](SmartHome.md#mqtt-and-home-assistant-discovery) for more options.

[Back to all guides](README.md)

---

<p align="center">
  <strong>English</strong>&nbsp; <a href="../Languages/bg/Guides/Workflows.md">Български</a>&nbsp; <a href="../Languages/de/Guides/Workflows.md">Deutsch</a>&nbsp; <a href="../Languages/es/Guides/Workflows.md">Español</a>&nbsp; <a href="../Languages/fr/Guides/Workflows.md">Français</a>&nbsp; <a href="../Languages/it/Guides/Workflows.md">Italiano</a>&nbsp; <a href="../Languages/ja/Guides/Workflows.md">日本語</a><br>
  <a href="../Languages/ko/Guides/Workflows.md">한국어</a>&nbsp; <a href="../Languages/pt/Guides/Workflows.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../Languages/ru/Guides/Workflows.md">Русский</a>&nbsp; <a href="../Languages/fi/Guides/Workflows.md">Suomi</a>&nbsp; <a href="../Languages/uk/Guides/Workflows.md">Українська</a>&nbsp; <a href="../Languages/zh-Hans/Guides/Workflows.md">简体中文</a>
</p>
