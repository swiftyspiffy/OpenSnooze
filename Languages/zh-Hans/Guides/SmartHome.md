# 智能家居连接

[全部指南](README.md) · [Home Assistant](#local-home-assistant-integration) · [MQTT](#mqtt-and-home-assistant-discovery) · [Webhooks](#other-webhooks) · [测试事件](#test-events) · [消息格式](#message-format)

<a name="set-up-a-destination"></a>

## 设置目的地

> [!IMPORTANT]
> <strong>是否在使用 Tailscale 与 Home Assistant？</strong> Home Assistant 应用可以在即使 OpenSnooze 更新被阻止的情况下正常工作。点击 <strong>设置 → 设备与服务 → OpenSnooze → 设备旁的齿轮图标 → 允许 Tailscale 设备连接</strong>。选择 <strong>与设备配对，并进行连接检查</strong> 以便在不查找其 IP 地址的情况下批准您的 iPhone 或 iPad。[请按照以下步骤操作](HomeAssistant.md#when-home-assistant-opens-but-updates-are-missing)。

<strong>重新安装？</strong> 首次安装时，会自动暂停自动发送和 AirSense 监控功能，即使配对信息和目的地仍然保存在钥匙链中。请检查每个目的地，并启用您希望启用的功能。 正常的升级操作会保留您的设置。

<strong>您是从本地 HTTP 连接升级吗？</strong> [更新目标地点](HomeAssistant.md#secure-address) 在依赖您的早晨或睡前习惯之前。 现在所有webhook都需要使用HTTPS，并且所有代理服务器都需要使用MQTTS。

在欢迎界面上，选择 <strong>设置 → 智能家居</strong> 或 <strong>帮助与反馈 → 智能家居</strong>。 可以添加任意数量的目的地。 选择每个目的地，以选择其对应的事件和数据。 使用 <strong>编辑名称或地址</strong> 可以重命名或更换接收器。 重命名会保留待更新的信息。 更改地址或凭据会清除待更新的信息，并保留您的共享设置。 更改 MQTT 代理需要重新输入其凭据。 使用 <strong>Home Assistant</strong> 可以设置常规任务，使用 <strong>MQTT</strong> 可以查看仪表盘上的传感器数据，或使用 <strong>其他网络连接</strong> 配置 JSON 接收器。 不需要进行新的蓝牙配对或自定义集成。

1. 保存目标地址。所有自动发送选项默认关闭。<strong>测试事件 → 连接检查</strong> 只会发送简单的测试消息，不包含测量值。请先检查接收端会执行哪些操作。
2. 选择使用情况、AHI（睡眠呼吸暂停指数）、漏气量、评分或呼吸面罩使用次数。 <strong>预览并发送最新数据</strong> 显示发送前的目标值和读数。样本库存储在设备上。
3. 您可以选择启用 <strong>每次保存后发送</strong>。 在导入审查过程中，您可以跳过单个手动发送。 AirSense 自动保存发送，无需提示。 这会将最新的报告日期和数据保存到报告中，包括在手动导入旧历史记录时。 如果所有选定的读数都缺失，则会跳过空置的临时日期，并且不发送任何数据。 最新且完全相同的结果将被抑制。 更改后的结果可以再次发送。
4. <strong>治疗已开始</strong> 和 <strong>治疗已结束</strong> 的功能与通知设置独立运作。它们需要 AirSense 11 或 HMS-CPAP 上的实时监控。首次观察，即断开连接和重新连接，不会触发事件。如果 iPhone 处于离线或暂停状态，可能会错过某些变化。自动重试结果最多 24 小时，会话事件持续 90 秒。新的会话变化会覆盖旧的会话变化。数据传输取决于 iOS 授予的执行时间。仅将这些事件用于便捷功能。

## 设备、唤醒过滤器和送货历史

- [选择您的家用呼吸机](HomeAssistant.md#keep-home-routines-off-when-traveling) 在 <strong>智能家居 → 目的地 → 设备</strong> 下方。您可以分别设置启动和停止事件。启用每个事件，然后选择哪些设备可以发送该事件。启用过滤功能后，无法手动发送组合视图。保存一份初始报告，以便可以选择导入的设备。HMS 直播会话具有独立的单一数据源。
- 现有的目标地址不会显示设备ID，除非您选择启用此功能。选定的数据源会发送一个随机的、特定于目标地址的`machine_id`和一个`machine_type`。[Home Assistant 集成](https://github.com/swiftyspiffy/hass-opensnooze)可以根据实际事件创建独立的设备。MQTT主题保持不变。接收器可以根据这些字段进行分支处理。编辑地址会轮换设备ID。更改共享选项会清除该目标地址的待处理数据。
- <strong>唤醒过滤器</strong> 可选地，可以对 <strong>治疗已结束</strong> 进行限制，使其仅在本地时间窗口内有效，并限制观察到的会话长度。 如果另一个接收器需要记录每个停止事件，请使用专用的接收器进行早晨例行记录。 过滤停止事件可能会导致配对的启动/停止传感器保持活动状态。 您可以独立地将类似的过滤器应用于会话结束警报或延迟的摘要。
- <strong>允许休息</strong> 此设置适用于所有警报和目的地。 及时恢复可以取消已设定的停止。 确认的停止会使用原始的停止时间作为唤醒窗口。 延迟可能需要重新读取，并且在暂停期间可能会被忽略。 对于即时事件，请将其保留在 <strong>无延迟</strong> 的设置下。
- <strong>智能家居 → 自动化模拟器</strong> 预览 OpenSnooze 将根据您当前的设置，为一次保存的睡眠记录发送的数据。当前没有发送任何事件。它假设持续的监测以及治疗结束后进行保存。Home Assistant 和其他接收器会分别应用自己的规则。
- <strong>智能家居 → 自动化历史</strong> 显示最近的会话更改、跳过的发送、尝试次数、重试次数以及结果。可以通过目标地址进行筛选，以进行故障排除。收据确认已送达。请检查接收方的跟踪记录，以了解实际操作情况。

<a name="test-events"></a>

## 测试事件

打开已保存的目标，点击 <strong>测试事件</strong>，然后选择一个示例，查看其目标值和读数。点击 <strong>发送测试事件</strong> 可以发送一次。您可以进行连接检查，连接或断开连接，开始或结束一个会话，发送实时快照，或者发送部分夜间数据、完整夜间数据或漏气量过大的夜间数据。示例数据使用昨天的日期。即使在禁用共享的情况下，示例数据也会使用虚构的读数。这些示例数据永远不会读取您的报告，保存夜间数据，更改您的设置，或进入离线队列。

<strong>测试可以触发实际操作，并覆盖传感器读取到的数值。</strong> 如果您想保护现有的历史记录，请使用一个独立的测试目标。 消息会使用标准的事件名称和 MQTT 主题，并包含 `simulated: true` 和一个新的事件 ID。 Webhook 自动化可以根据此标志进行过滤。 当前的 Home Assistant 集成会将类似示例的事件视为真实的事件。 建议先尝试部分夜的数据，然后再尝试完整的夜的数据，因为 Home Assistant 会跳过较旧的夜的数据，并且会忽略已完成日期的部分更新。 请检查传感器或接收器的自动化跟踪，以确认哪些操作已执行。

<a name="home-assistant-webhooks"></a>

## Home Assistant Webhook 功能

使用 [Webhook trigger](https://www.home-assistant.io/triggers/webhook/) 创建自动化，保持启用 POST 和本地访问，然后将完整的 HTTPS 网址粘贴到 OpenSnooze 中。每个 Webhook ID 只能用于一个自动化。使用 `trigger.json.event_type` 选择操作。测试后检查自动化的追踪记录。直接配置的自动化即使已运行，也可能返回 HTTP 200。Home Assistant 在 Webhook 被拦截或无法识别时也返回相同的响应。遇到这种情况，OpenSnooze 会显示 <strong>配送未确认</strong>，且不会自动重试。

对于一个现成的接收器，请在新的自动化设置中使用 [HomeAssistant.yaml](../../../Examples/HomeAssistant.yaml) 中的 <strong>使用 YAML 格式进行编辑</strong>。 在保存之前，将占位符替换为私有的、随机生成的 ID。 测试会创建一个 Home Assistant 通知。 其他消息会触发本地事件 `opensnooze_data`。 在第二个自动化设置中，使用事件触发器 `opensnooze_data`，并指定事件数据 `{"type":"session_started"}`，例如，用于调暗灯光。 夜间数据可以在 `trigger.event.data.result` 中查看。

<a name="local-home-assistant-integration"></a>

## 本地 Home Assistant 集成

[OpenSnooze 整合](https://github.com/swiftyspiffy/hass-opensnooze) 会创建一个本地的webhook，设备、事件实体，以及治疗和连接相关的二进制传感器，还能提供实时数据和夜间传感器数据。无需建立第二个蓝牙连接。

<strong>漏掉了一晚？</strong> 使用 0.4.0 或更高版本的集成时，请打开已保存的目标，选择 <strong>重新播放上一个夜晚</strong>。[将已记录的睡眠数据保存到日历中，或者立即开始执行实时治疗方案](HomeAssistant.md#recover-a-missed-night)。实时事件重放默认关闭。启用后，重放前还需确认。

集成过程确认已接受的更新，状态码为 HTTP 204。 如果您在再次发送之前看到 <strong>配送未确认</strong> 或 [检查连接，选择“Tailscale”或“Home Assistant Link”选项](HomeAssistant.md#when-home-assistant-opens-but-updates-are-missing)，请注意。

如果这是您第一次连接，请首先在 Home Assistant 中进行 [安装集成组件](https://github.com/swiftyspiffy/hass-opensnooze#install) 的设置。

1. 在 Home Assistant 中，打开 <strong>设置 → 设备与服务 → OpenSnooze</strong>。选择您 iPhone 或 iPad 旁边的齿轮图标，然后点击 <strong>显示配对码</strong>。该代码在初始设置时也会显示。版本 0.3.0 的集成添加了该菜单中的可选 <strong>允许 Tailscale 设备连接</strong> 和 <strong>Home Assistant Cloud (Link)</strong> 选项。
2. 在 OpenSnooze 中，打开 <strong>设置 → 智能家居 → Home Assistant → 扫描QR号码</strong>。 将摄像头对准另一个屏幕上的代码。 如果您是在一个设备上进行设置，请复制并粘贴地址。 扫描操作在设备上进行。 它只会填充私有地址。
3. 检查目标地址，然后点击 <strong>保存连接</strong>。 在发送测试之前，请先在 Home Assistant 中完成设置。 启用“治疗状态”下的两个会话切换选项。 连接更改和实时读数有独立的开关。

离线队列可以存储每个目的地的最多 64 个自动更新，这些更新存储在一个备份排除的文件中，该文件可在首次解锁后使用。每次重试都会保留其事件 ID。启用连接共享时，会发送最近已知的链接，并在检测到新的前台信息或持续连接 4 小时后刷新该链接。连接更新的重试时间最长为 90 秒，与会话更改无关。仅重试最新的链接状态。一个新的进程会等待新的蓝牙连接。手动发送、实时快照、测试和传感器设置都是一次性尝试。更改某个目的地的共享选项或将其从列表中删除会清除其队列。接收器即使在收到回复时丢失的情况下，也可以处理请求，因此在触发操作之前，请根据事件 ID 进行去重。

<a name="mqtt-and-home-assistant-discovery"></a>

## MQTT 和 Home Assistant 的自动发现功能

连接到加密的服务器，例如 `mqtts://broker.example.com:8883`。请与服务器管理员确认 TLS 端口。使用专用的账户。 <strong>MQTT 详细信息</strong> 显示此连接分配的随机主题。仅授予该账户对以下主题的发布权限，以及（如果需要）其发现主题。

对于 Home Assistant，请将 [MQTT 集成](https://www.home-assistant.io/integrations/mqtt/) 连接到同一个代理服务器，并启用默认前缀下的自动发现功能。 仅需选择 <strong>添加或刷新传感器</strong> 一次，等待 OpenSnooze 设备出现，然后发送“夜间”数据。 八个传感器报告包括：报告日期、部分状态、使用情况、AHI（睡眠呼吸暂停指数）、漏气、总漏气量、评分和呼吸面罩数量。 在更改实时数据或连接共享设置后，请刷新自动发现功能以添加相应的传感器。 独立的 [事件实体](https://www.home-assistant.io/integrations/event.mqtt/) 组件用于显示会话状态变化。 缺失的数据将显示为“未知”。 如果传感器在 48 小时内没有更新，则会失效。

- 结果使用 `opensnooze/<channel>/night`，会话变更使用 `opensnooze/<channel>/session`，实时快照使用 "live" 后缀，连接变更使用 "connection" 后缀，连接检查使用 `opensnooze/<channel>/test`。消息使用 QoS 1，不保留历史数据。订阅者必须在线。自动化流程应能够容忍重复发送。
- 仅保留设备描述部分，位于 `homeassistant/device/opensnooze_<channel>/config`。 如果您希望删除该设置，请在忘记之前选择 <strong>移除传感器</strong>。 这不会删除订阅者记录的历史数据。

<a name="other-webhooks"></a>

## 其他webhook

使用一个私有的 HTTPS JSON POST 接口，该接口应返回 HTTP 2xx 状态码。对于 [Node-RED](https://cookbook.nodered.org/http/post-json-data-to-a-flow)，导入 [Node-RED.json](../../../Examples/Node-RED.json)，将占位符路径替换为一段随机字符串，限制网络访问，然后进行部署。开关的输出顺序为：夜间、开始、结束、测试、连接和实时。只有“测试”输出具有调试节点，该节点仅显示事件名称。

### n8n

1. 导入 [n8n.json](../../../Examples/n8n.json)。打开 <strong>接收 OpenSnooze</strong>，将路径中的占位符替换为一段较长的随机值，并限制访问权限，仅允许受信任的客户端访问。 任何知道可访问的 webhook URL 的人都可以触发它。
2. 发布工作流程。将 HTTPS 地址 [产品链接](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.webhook/) 复制到 <strong>设置 → 智能家居 → 其他网络连接</strong> 中。保存并选择 <strong>测试事件 → 连接检查</strong>。
3. 连接您的操作，操作顺序为 <strong>Night saved</strong>、<strong>治疗已开始</strong>、<strong>治疗已结束</strong>、<strong>连接已更改</strong> 或 <strong>实时读数</strong>。 请将 <strong>已收到测试结果</strong> 单独处理。 从输入中读取诸如 `$json.body.usage_minutes` 的值，并检查每个可选字段是否存在。 成功的响应仅确认路由已完成。

该工作流程支持第一版本的六种事件类型，如果遇到未知事件或版本，则返回 HTTP 400 错误。它会禁用保存执行历史记录，但 n8n 仍然可以在 [删除执行数据](https://docs.n8n.io/hosting/scaling/execution-data/) 之前临时存储请求内容。在发送健康数据之前，请务必检查数据保留、备份和访问权限。

<a name="message-format"></a>

## 消息格式

两种传输方式都使用相同版本的 JSON 格式。以下数据为模拟数据。

```json
{
  "version": 1, "event_type": "night_saved", "time": "2026-10-19T14:15:00Z",
  "date": "2026-10-18", "partial": false,
  "usage_minutes": 411, "ahi": 1.4, "leak_l_min": 8.5, "score": 93, "mask_count": 3
}
```

`time` 是事件发生的时间（UTC），`date` 是来源报告的日期。使用时长指治疗时间，AHI 指每小时的事件次数。总漏气量使用 `total_leak_l_min` 而非 `leak_l_min`。未选择或缺失的数值会被省略。会话状态变化和连接检查不包含夜间数据。自动发送的消息和测试事件包含唯一的 `event_id`，也会通过 HTTP 请求头 `Idempotency-Key` 发送。连接更新包含 `connected`。实时消息每分钟最多可发送两次，可能包含 `pressure_cm_h2o`, `live_leak_l_min`, `respiratory_rate`, `tidal_volume_ml`, `minute_ventilation_l_min`。

地址和凭据都保存在此设备的“钥匙串”中。需要使用HTTPS或MQTTS协议，包括在本地网络中。现有的未加密的目标地址仍然可以编辑。自动发送、重试和测试功能将在提供安全端点之前暂停。Webhook不会跟踪重定向。OpenSnooze直接发送到选定的目标地址，并且不包含账户信息、硬件ID、原始信号和HealthKit数据。目标地址可能会记录或存储数据。共享设置会在报告更改时保持不变。<strong>忘记连接</strong> 将停止未来的发送，并删除已保存的凭据。

[全部指南](README.md)

---

<p align="center">
  <a href="../../../Guides/SmartHome.md">English</a>&nbsp; <a href="../../bg/Guides/SmartHome.md">Български</a>&nbsp; <a href="../../de/Guides/SmartHome.md">Deutsch</a>&nbsp; <a href="../../es/Guides/SmartHome.md">Español</a>&nbsp; <a href="../../fr/Guides/SmartHome.md">Français</a>&nbsp; <a href="../../it/Guides/SmartHome.md">Italiano</a>&nbsp; <a href="../../ja/Guides/SmartHome.md">日本語</a><br>
  <a href="../../ko/Guides/SmartHome.md">한국어</a>&nbsp; <a href="../../pt/Guides/SmartHome.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/SmartHome.md">Русский</a>&nbsp; <a href="../../fi/Guides/SmartHome.md">Suomi</a>&nbsp; <a href="../../uk/Guides/SmartHome.md">Українська</a>&nbsp; <strong>简体中文</strong>
</p>
