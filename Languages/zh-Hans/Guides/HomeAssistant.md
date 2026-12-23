# Home Assistant 自动化流程

[全部指南](README.md) · [早晨升起百叶窗](#morning-shades) · [睡前检查门锁](#bedtime-door-check) · [旅行](#keep-home-routines-off-when-traveling) · [故障排除](#trace-a-missed-routine)

这些示例使用了 Home Assistant 中的 <strong>OpenSnooze 整合</strong> 功能。 您的手机与 AirSense 11 设备进行通信，并告知 Home Assistant 治疗何时开始或结束。 您可以选择将夜间数据和实时测量结果设置为私有。 如果您已经设置了 webhook 自动化，请参考 [Home Assistant Webhook 功能](SmartHome.md#home-assistant-webhooks)。

<a name="connect-once"></a>

## 连接一次

请检查配对链接是否以“`https://`”开头。如果使用的是较旧的 HTTP 链接，请参考“[安全地址](#secure-address)”。

如果您的手机已经在 Home Assistant 的 <strong>OpenSnooze</strong> 中显示，并且您已经在应用程序中保存了目的地，请跳过第 2 步和第 3 步。

1. 在您的手机上，[将您的 AirSense 11 设备与应用程序配对](Machines.md#airsense-11-pairing) 并开启 <strong>保持连接</strong>。 打开 <strong>设置 → 连接与活动</strong>，并在睡前查找 <strong>监听治疗状态变化</strong>。
2. 在 Home Assistant 中，[安装集成组件](https://github.com/swiftyspiffy/hass-opensnooze#install) 如果需要，请打开 <strong>设置 → 设备与服务 → 添加集成 → OpenSnooze</strong>。 您的手机是否已添加？ 如果已添加，请选择它旁边的齿轮图标，然后点击 <strong>显示配对码</strong>。
3. 在 OpenSnooze 中，打开 <strong>设置 → 智能家居 → Home Assistant → 扫描QR号码</strong>。扫描另一个屏幕上的二维码，或者复制并粘贴地址。请注意保护您的隐私。检查地址，点击 <strong>保存连接</strong>，然后在 Home Assistant 中完成设置。
4. 在 OpenSnooze 中打开您已保存的目标。在 <strong>实时事件</strong> 处，开启 <strong>治疗已开始</strong> 和 <strong>治疗已结束</strong>。如果您不想收到独立的提醒，请保持手机的会话 <strong>通知</strong> 处于关闭状态。
5. 如果现有的设置能够响应测试，请使用单独的 OpenSnooze 条目和目标地址进行练习。选择 <strong>测试事件 → 连接检查 → 发送测试事件</strong>。 在 Home Assistant 中，查看 OpenSnooze 手机的 <strong>更新</strong> 条目。 检查是否有新的时间戳和事件类型 `test`。 <strong>连接</strong> 指示器独立地跟踪蓝牙状态。

<strong>首先，先用一条消息进行测试。</strong> 模拟会话可以运行真实的程序。以下两个指南都以连接检查和通知开始。

<a name="secure-address"></a>

## 安全地址

如果连接状态显示“<strong>暂停</strong>”，您的设置将无法自动更新，直到您保存一个安全地址。

1. 请在 Home Assistant 中检查配对码。使用 HTTPS 地址连接到相同的 Home Assistant 服务器，该服务器应通过受信任的证书，能够从您的手机访问。如果 Home Assistant 没有配置安全的内部 URL，可能会显示一个本地 HTTP 地址。
2. 请向管理您服务器的人员询问其安全地址。不要简单地更改旧链接中的字母。请保留原始的私有`/api/webhook/…`路径，并且永远不要将代码分享到其他网站。
3. 在 <strong>设置 → 智能家居</strong> 中，选择目标地址和 <strong>编辑名称或地址</strong>。粘贴完整的安全链接，检查主机信息并保存。更改地址会清除排队的消息，并轮换设备标识符。检查任何针对单个设备的设置。
4. 在使用 <strong>测试事件 → 连接检查</strong> 之前，请先禁用所有实际操作。在 Home Assistant 中确认已接收到数据，然后仅重新启用您希望启用的流程。

<a name="when-home-assistant-opens-but-updates-are-missing"></a>

## 当 Home Assistant 启动，但缺少更新时

如果 OpenSnooze 显示 <strong>配送未确认</strong>，Home Assistant 已经响应，但没有明确说明是否接收到事件。在再次尝试之前，请检查 Home Assistant 中手机的 <strong>更新</strong> 时间设置。 如果您自己创建了 webhook 自动化，请检查其日志，看看它是否已经运行。

<strong>使用 Tailscale 吗？</strong> 请保留当前的 HTTPS 地址。您可以在 iPhone 或 iPad 上使用六位数的配对码进行连接。

1. 在 Home Assistant 中，打开 <strong>设置 → 设备与服务 → OpenSnooze</strong>。点击您设备旁边的齿轮图标。选择 <strong>允许 Tailscale 设备连接 → 与设备配对，并进行连接检查</strong>。保持该页面处于打开状态。
2. 三分钟内，在 OpenSnooze 中打开您已保存的目的地。点击 <strong>测试事件 → 连接检查 → 发送测试事件</strong>。
3. 将 OpenSnooze 中的六位数字输入到 Home Assistant 中，然后选择 <strong>批准设备</strong>。发送第二次检查，并查找带有事件类型 `test` 的 <strong>更新</strong>。

如果您的应用程序没有显示代码，请参考[选择设备，可以通过名称或输入地址](https://github.com/swiftyspiffy/hass-opensnooze#using-tailscale)。 Home Assistant 需要看到设备的自身地址。<strong>审核或移除已批准的设备</strong> 允许您停止对已丢失或更换的设备的 Tailscale 访问。

<strong>正在使用 Home Assistant Link 吗？</strong> 如果您有订阅服务，可以通过 Nabu Casa 发送数据。在设置菜单中，选择 <strong>Home Assistant Cloud (Link)</strong>，启用并保存。再次打开设置菜单，选择 <strong>显示云端配对码</strong>。在 OpenSnooze 中扫描该私有代码并保存。通过连接检查进行测试。在同一菜单中关闭云访问功能以取消该地址。家庭网络选项仍然可用。

这些选项需要 OpenSnooze 集成的 0.3.0 版本或更高版本。

<a name="recover-a-missed-night"></a>

## 恢复遗漏的睡眠数据

请使用与 [OpenSnooze 整合](https://github.com/swiftyspiffy/hass-opensnooze) 版本 0.4.0 或更高版本兼容的设备。 Webhook 可以直接自动化执行任何消息的操作。

1. 打开 <strong>设置 → 智能家居</strong>，选择您的 Home Assistant 目标，然后点击 <strong>重新播放上一个夜晚</strong>。
2. 检查设备、日期以及记录的开始和结束时间。点击“<strong>记录的夜晚</strong>”选择其他日期。只有包含完整时间段的已保存报告才可用。
3. 关闭 <strong>立即运行实时程序</strong>。点击 <strong>保存到日历</strong> 并确认。在 Home Assistant 中，打开 <strong>日历</strong> 并选择 <strong>治疗历史</strong>。您将看到每个使用记录的原始日期。您的分数、压力和其他数据保持私密。

<strong>想立即控制灯光或遮光帘吗？</strong> 在 Home Assistant 中，打开 <strong>设置 → 设备与服务 → OpenSnooze</strong>。点击您设备旁边的齿轮图标，启用 <strong>允许实时回放</strong>，然后保存。在 OpenSnooze 中，确认两个会话事件都已启用，并且设备已获得授权。选择要使用的夜晚，打开 <strong>立即运行实时程序</strong>，点击 <strong>保存并运行程序</strong> 并确认。首先检查周围环境。真实的设备可能会移动。

OpenSnooze 会检查已保存的睡眠记录，并与您的共享和唤醒设置进行比对。 Home Assistant 会在开始和结束时分别执行一次操作，间隔大约一秒，即使在有中断的睡眠期间也是如此。 Home Assistant 会检查当前时间，并记录新的操作。 正在进行的治疗以及之前重放的睡眠记录可能会阻止再次重放。 如果传输不稳定，请在再次尝试之前，检查 <strong>日历</strong> 和自动化设置 <strong>追踪记录</strong>。 该应用程序永远不会将重放操作排队以供稍后执行。

<a name="morning-shades"></a>

## 早晨升起百叶窗

当机器停止治疗时，会触发相应的提示。 早上设置的时间范围可以防止在凌晨3点自动抬起遮阳帘。

<img src="Images/shades.png" width="384" alt="当治疗在早上 6 点到中午 1 点之间结束时，请打开卧室的窗帘。">

1. [连接一次](#connect-once). 在 Home Assistant 中，打开 <strong>设置 → 自动化设置与场景 → 创建自动化设置 → 创建新的自动化设置</strong>。
2. 在“<strong>当</strong>”下，选择“<strong>添加触发器 → 按目标</strong>”。选择OpenSnooze手机的“<strong>更新</strong>”选项，选择“[已接收到事件](https://www.home-assistant.io/triggers/event.received/)”，然后选择事件类型“`test`”。
3. 在“<strong>然后，请执行以下操作</strong>”下，添加“[创建永久通知](https://www.home-assistant.io/integrations/persistent_notification/)”，并输入以下消息：“遮光帘现在会打开。” 保存自动化设置。
4. 从 OpenSnooze 发送另一个 <strong>连接检查</strong>。在 Home Assistant 中查找该消息。如果消息丢失，请先 [检查记录](#trace-a-missed-routine)，然后再继续。
5. 编辑自动化设置。将“`test`”替换为“<strong>仅</strong>”和“`session_ended`”。在“<strong>如果..</strong>”下，添加一个“[时间条件](https://www.home-assistant.io/conditions/time/)”。尝试“<strong>早上 6 点之后</strong>”和“<strong>下午1点之前</strong>”，或者选择一个适合您早晨的窗口。
6. 请保持通知显示一段时间，以便检查时间设置。当设置正确后，将该操作替换为“[打开盖子](https://www.home-assistant.io/actions/cover.open_cover/)”，并选择“<strong>仅限卧室遮光</strong>”。保存。

<strong>早上是否需要短暂起床？</strong> 在 OpenSnooze 中，<strong>设置 → 连接与活动 → 允许休息 → 5 分钟</strong> 允许您有时间重新开始治疗。这个延迟也会影响其他会话流程和警报。它需要从设备获取额外的确认，而当手机被锁定时，这个确认可能会被延迟或错过。使用 <strong>无延迟</strong> 可以获得最快的响应。

<a name="bedtime-door-check"></a>

## 睡前检查门锁

您将收到一条提醒，告知您门或车库门是否需要维护，包括当设备无法报告其状态时。此功能仅用于检查并发送消息，它不会移动门或操作锁。

<img src="Images/doors.png" width="384" alt="如果当治疗开始时，车库门是打开的，请发送提醒。">

1. [连接一次](#connect-once). 创建一个 <strong>新的</strong> 自动化流程。 在 <strong>当</strong> 下，选择 <strong>添加触发器 → 按目标</strong>。 选择手机的 <strong>更新</strong> 实体，然后选择 <strong>已接收到事件</strong> 以及事件类型 `test`。
2. 在“<strong>如果..</strong>”下，添加“<strong>障碍物 → Not</strong>”。在“<strong>Not</strong>”中，选择“<strong>障碍物 → And</strong>”，仅选择一次。在该组中，为每个您想要检查的设备添加一个“[设备状态](https://www.home-assistant.io/conditions/state/)”。
   - 前门 [锁定](https://www.home-assistant.io/integrations/lock/) 的位置是 <strong>已锁定</strong>。
   - 后门锁的位置是 <strong>已锁定</strong>。
   - 每个车库[门](https://www.home-assistant.io/integrations/cover/)是<strong>已关闭</strong>。
   - 为了检查门是否实际关闭，请将门的门接触传感器也包含在 <strong>已关闭</strong> 中。单独的锁只能报告锁舌的位置。
3. 在“<strong>然后，请执行以下操作</strong>”选项下，如果安装了 Home Assistant 伴侣应用程序，请选择“[向您的手机发送通知](https://companion.home-assistant.io/docs/notifications/notifications-basic/)”，或者选择“<strong>创建永久通知</strong>”以在 Home Assistant 中显示消息。可以尝试输入“请检查门。无法确认门锁或车库门的状态。”
4. 保存并发送一个<strong>连接检查</strong>。如果所有状态都匹配，则[自动化跟踪记录](https://www.home-assistant.io/docs/automation/testing/)应停止在某个条件处。为了测试警报，而无需触摸门，暂时将一个条件从<strong>已锁定</strong>更改为<strong>已解锁</strong>，同时该锁报告<strong>已锁定</strong>。保存，发送另一个检查，并确认通知已到达。
5. 恢复 <strong>已锁定</strong>，并将触发器从 `test` 更改为 <strong>仅</strong> `session_started`。保存。如果您希望跳过午睡，可以添加一个晚上时间段。

<strong>为什么分为这两个组？</strong> [And](https://www.home-assistant.io/conditions/and/) 询问是否每个设备都报告了预期的状态。 [Not](https://www.home-assistant.io/conditions/not/) 反转了上述一个答案。 即使只有一个设备处于解锁、堵塞、打开、未知或不可用状态，也会触发提醒。

请将此功能用作额外的提醒。 错过某个事件、传感器读数过时或通知延迟都可能导致您未收到任何消息。 沉默并不能保证房屋安全。

<a name="keep-home-routines-off-when-traveling"></a>

## 旅行时，请关闭家庭模式设置

选择放置在您卧室中的设备。该应用与 Home Assistant、MQTT、Node-RED 和 n8n 兼容。您仍然可以在“夜间”和“历史”页面中同时查看两台设备的数据。

<img src="Images/homeOnly.png" width="384" alt="只有选定的设备已开启。 仅选中“家庭”选项，而“旅行”选项未被选中。">

1. 打开 <strong>设置 → 智能家居</strong>。点击运行您家庭例程的连接。
2. 点击 <strong>设备</strong> 并打开 <strong>仅选定的设备</strong>。
3. 在“<strong>只使用一个设备</strong>”下方，点击“<strong>仅家用设备</strong>”。 如果您尚未为您的机器命名，请查找其型号。
4. 请在 <strong>治疗已开始</strong> 处设置睡眠时间，在 <strong>治疗已结束</strong> 处设置起床时间。点击 <strong>保存</strong>。 确保连接中的相同事件开关也已启用。对于每个家庭连接，请重复以上步骤。
5. 在 <strong>智能家居</strong> 界面中，打开 <strong>自动化模拟器</strong>。 从您的旅行设备中选择一个已保存的睡眠记录。 查找 <strong>机器除外</strong>。 此预览功能不会发送任何数据。 <strong>测试事件</strong> 可以触发实际的治疗流程。

新的设备在您选择它们之前是处于关闭状态的。此设置会跟随设备，因此，如果您将卧室的设备带到旅行中，请在离开前在此列表中将其关闭。HMS-CPAP 将其直播课程整合在一个选项中。 Transcend Micro 型号只能共享已保存的报告。

<a name="trace-a-missed-routine"></a>

## 追踪错过的常规

请按照以下顺序检查，以确定信号中断的位置。

<img src="Images/trace.png" width="384" alt="查找“会话结束”的提示，然后查找“智能家居更新已发送”的提示，之后请检查 Home Assistant 中的自动化设置。">

1. <strong>OpenSnooze 软件是否检测到了这个情况？</strong> 在 <strong>设置 → 连接与活动 → 最近活动</strong> 中，请在预定的时间查找 <strong>治疗已开始</strong> 或 <strong>治疗已结束</strong>。 蓝牙连接中断不被视为停止。 如果您滑动关闭了 OpenSnooze，请重新打开它。
2. <strong>手机是否发送了该信息？</strong> 查找 <strong>智能家居更新发送</strong>、<strong>在等待再发送</strong> 或 <strong>交货失败</strong>。 检查您目的地下的开关 <strong>设置 → 智能家居 →</strong>。 即使您错过了某个会话，保存的报告也可以稍后发送，而无需重新播放。
3. <strong>Home Assistant 接收到了吗？</strong> 检查手机的 <strong>更新</strong> 时间和事件类型。如果需要，发送一个 <strong>连接检查</strong>。这用于验证连接到 Home Assistant 的路径。一个只监听会话事件的已完成程序应该忽略此信息。
4. <strong>运行了哪些程序？</strong> 打开该自动化的 [追踪记录](https://www.home-assistant.io/docs/automation/testing/) 设置。检查所选的手机、事件类型、时间范围以及每个条件。在排查移动遮阳帘问题时，请避免手动执行最终操作。

[全部指南](README.md)

---

<p align="center">
  <a href="../../../Guides/HomeAssistant.md">English</a>&nbsp; <a href="../../bg/Guides/HomeAssistant.md">Български</a>&nbsp; <a href="../../de/Guides/HomeAssistant.md">Deutsch</a>&nbsp; <a href="../../es/Guides/HomeAssistant.md">Español</a>&nbsp; <a href="../../fr/Guides/HomeAssistant.md">Français</a>&nbsp; <a href="../../it/Guides/HomeAssistant.md">Italiano</a>&nbsp; <a href="../../ja/Guides/HomeAssistant.md">日本語</a><br>
  <a href="../../ko/Guides/HomeAssistant.md">한국어</a>&nbsp; <a href="../../pt/Guides/HomeAssistant.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/HomeAssistant.md">Русский</a>&nbsp; <a href="../../fi/Guides/HomeAssistant.md">Suomi</a>&nbsp; <a href="../../uk/Guides/HomeAssistant.md">Українська</a>&nbsp; <strong>简体中文</strong>
</p>
