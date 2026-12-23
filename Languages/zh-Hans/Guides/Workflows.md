# 连接其他工具

[全部指南](README.md) · [Node-RED](#bedtime-lamp) · [n8n](#nightly-log) · [MQTT](#mqtt-dashboard)

每个目的地都有自己的开关，位于<strong>设置 → 智能家居</strong>中。首先，关闭自动共享功能。仅选择您想要共享的读数。请保护您的地址信息，并使用您信任的接收设备。 <strong>连接检查</strong>功能可以测试连接，而不会发送您的报告。其他测试功能会使用模拟读数，但仍然可以执行实际操作。

<a name="bedtime-lamp"></a>

## 床头灯

如果您的设备已经可以通过 Node-RED 控制一个可调光灯，可以使用此功能。您需要一个实时数据源，例如 [AirSense 11，并保持连接](Machines.md#airsense-11-pairing)。 不需要进行夜间测量。

<img src="Images/lamp.png" width="384" alt="当会话开始时，跳过测试事件，并将灯光亮度调整到15%以用于实际事件。">

1. 导入 [Node-RED 流程](../../../Examples/Node-RED.json)。在 <strong>Choose a private path</strong> 中，将占位符替换为一段随机生成的长字符串。限制对您网络的访问，然后进行部署。
2. 在 OpenSnooze 中，选择 <strong>设置 → 智能家居 → 其他网络连接</strong>。 粘贴该路径的完整 HTTPS 地址，将其命名为“床头灯”，然后点击 <strong>保存连接</strong>。
3. 打开 <strong>床头灯 → 测试事件 → 连接检查 → 发送测试事件</strong>。 在 Node-RED 的调试侧边栏中，查找 `test`。
4. 在流程中，将 <strong>Night / Start / End / Test / Connection / Live</strong> 的 <strong>第二</strong> 输出连接到一个临时的调试节点，该节点仅显示 `msg.payload.event_type`。部署并发送 <strong>测试事件 → 治疗已开始</strong>。预期结果为 `session_started`。
5. 将该临时节点替换为[切换节点](https://nodered.org/docs/user-guide/nodes#switch)，该节点仅传递满足`msg.payload.simulated`和<strong>is null</strong>条件的消息。实际事件会省略此字段。测试事件会将此字段设置为`true`。切换后，将接收到的数据包内容替换为现有灯具系统期望的命令，例如固定的15%亮度。使用固定值是安全的，因为如果消息到达两次，重复该值不会造成问题。
6. 部署并重复模拟启动。指示灯应保持不变。在 OpenSnooze 中，在 <strong>实时事件</strong> 下，为该目标启用 <strong>治疗已开始</strong>。在您下一次实际使用时，检查指示灯。

如果您也使用您的机器进行午睡，请在您的呼吸机设置中添加一个晚间时间的条件。

<a name="nightly-log"></a>

## 夜间记录

使用 n8n 工具，确保每个报告日期对应一行数据。这个示例假设只有一个设备。来自不同设备，但日期相同的报告可能会互相覆盖。选择一个私有[n8n 项目](https://docs.n8n.io/data/data-tables/)群组，其成员可以查看您的数据。

<img src="Images/nightlyLog.png" width="384" alt="一个12月21日的记录显示，持续时间为6小时30分钟，但在n8n应用程序中被记录为6.5小时。">

1. [设置包含的 n8n 工作流程](SmartHome.md#n8n)，并检查连接。在该项目中，创建一个数据表，其中包含一个名为`night`的文本列和一个名为`hours`的数字列。
2. 将 [Filter](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.filter/) 连接到 <strong>Night saved</strong> 的 [常规输出](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.respondtowebhook/)。 使用一个布尔条件，并要求以下表达式为真。 这将排除测试数据和缺失的使用记录，同时保留报告的零值。

   ```js
   {{ $json.body.simulated !== true && !!$json.body.date && typeof $json.body.usage_minutes === 'number' }}
   ```

3. 将过滤器连接到 [数据表格节点](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.datatable/rows/)。选择 <strong>Row → Upsert</strong> 以及您创建的表格。将 `night` 与 `{{ $json.body.date }}` 进行匹配。将 `night` 映射到相同的值，并将 `hours` 映射到 `{{ $json.body.usage_minutes / 60 }}`。发布工作流程。
4. 在已保存的 OpenSnooze 目的地中，发送 <strong>测试事件 → 完成的夜晚</strong>。 表格应保持为空。 然后，在 <strong>每日结果</strong> 下，仅选择 <strong>使用时长</strong>。 点击 <strong>预览并发送最新数据</strong>，检查日期和目的地，准备好后发送实际报告。
5. 请查看表格中的日期和时间。再次发送相同的报告应该会更新同一行。 如果您希望自动执行此操作，请启用 <strong>每次保存后发送</strong>。

部分夜的数据可能会在下次保存时发生变化。如果只想记录完整的报告，请在过滤表达式中添加“`&& $json.body.partial === false`”。请检查表格本身，因为工作流程会在写入行之前就开始执行。

<a name="mqtt-dashboard"></a>

## MQTT 控制面板

如果您的控制面板可以从 MQTT 消息代理读取 JSON 数据，请使用此功能。

<img src="Images/mqtt.png" width="384" alt="选择“使用时长”，查看并发送最新的睡眠数据，然后检查仪表盘上显示的相同时长。">

1. 在 <strong>设置 → 智能家居 → MQTT</strong> 中，输入您的经纪商地址和专用的账户，然后点击 <strong>保存连接</strong>。 使用经纪商的 TLS 端口，具体设置请参考 `mqtts://`。
2. 打开已保存的目标位置，展开 <strong>MQTT 详细信息</strong>。复制以 `/#` 结尾的主题。授予应用程序发布到该频道的权限，并授予您的仪表盘读取该频道的权限。
3. 首先启动仪表盘订阅者。发送 <strong>测试事件 → 连接检查</strong>，并在以 `/test` 结尾的主题中查找 `test`。 代理服务器不会为后续订阅者保留这些消息。
4. 对于您的控制面板，将最后的“`/#`”替换为“`/night`”。显示报告中的“`date`”、“`usage_minutes`”和“`partial`”标志。忽略“`simulated`”为真时的消息。如果某个读数缺失，则显示一个短横线。
5. 在 OpenSnooze 中，选择 <strong>使用时长</strong>，清除任何不需要的字段，然后点击 <strong>预览并发送最新数据</strong>。 在启用 <strong>每次保存后发送</strong> 之前，请在仪表盘上确认日期和数值。

要设置一个实时治疗方案，请订阅 `/session`，并启用两个治疗时段的切换功能。 更多选项请参考 [消息字段](SmartHome.md#message-format) 和 [MQTT 自动发现功能](SmartHome.md#mqtt-and-home-assistant-discovery)。

[全部指南](README.md)

---

<p align="center">
  <a href="../../../Guides/Workflows.md">English</a>&nbsp; <a href="../../bg/Guides/Workflows.md">Български</a>&nbsp; <a href="../../de/Guides/Workflows.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Workflows.md">Español</a>&nbsp; <a href="../../fr/Guides/Workflows.md">Français</a>&nbsp; <a href="../../it/Guides/Workflows.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Workflows.md">日本語</a><br>
  <a href="../../ko/Guides/Workflows.md">한국어</a>&nbsp; <a href="../../pt/Guides/Workflows.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Workflows.md">Русский</a>&nbsp; <a href="../../fi/Guides/Workflows.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Workflows.md">Українська</a>&nbsp; <strong>简体中文</strong>
</p>
