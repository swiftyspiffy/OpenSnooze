# OpenSnooze 兼容性

<p align="center">
  <a href="../../COMPATIBILITY.md">English</a>&nbsp; <a href="../bg/COMPATIBILITY.md">Български</a>&nbsp; <a href="../de/COMPATIBILITY.md">Deutsch</a>&nbsp; <a href="../es/COMPATIBILITY.md">Español</a>&nbsp; <a href="../fr/COMPATIBILITY.md">Français</a>&nbsp; <a href="../it/COMPATIBILITY.md">Italiano</a>&nbsp; <a href="../ja/COMPATIBILITY.md">日本語</a><br>
  <a href="../ko/COMPATIBILITY.md">한국어</a>&nbsp; <a href="../pt/COMPATIBILITY.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../ru/COMPATIBILITY.md">Русский</a>&nbsp; <a href="../fi/COMPATIBILITY.md">Suomi</a>&nbsp; <a href="../uk/COMPATIBILITY.md">Українська</a>&nbsp; <strong>简体中文</strong>
</p>

[OpenSnooze](../README.zh-Hans.md) · [使用指南](Guides/README.md) · [支持](SUPPORT.md) · [隐私政策](PRIVACY.md)

您需要一台运行 iOS 或 iPadOS 18 或更高版本的 iPhone 或 iPad。可选的 Apple Watch 应用需要一台配对的 iPhone 和 watchOS 11 或更高版本的 Apple Watch。如果您想在没有设备的情况下试用该应用，请在欢迎界面选择 <strong>查看示例数据</strong>。

## 我可以使用哪些型号的机器？

### ResMed AirSense 11

[通过蓝牙连接](Guides/Machines.md#airsense-11-pairing) 可以一次读取长达14天的数据，或者自动保存每天的睡眠数据。在连接时，您可以实时查看睡眠会话的更新。

<strong>您是否已经在使用 myAir 或 Home Assistant，并且通过蓝牙连接？</strong> 将您的 AirSense 11 设备与 OpenSnooze 配对可能会取代现有的连接。仅进行扫描操作不会改变现有连接。为了保留您的配对设置，请导入文件或使用您现有的 HMS-CPAP 服务器。

AirSense 11 的摘要信息包括使用情况、面罩更换间隔、压力、漏气量以及每小时的事件数量（如果可用）。OpenSnooze 可以 [估算得分](Guides/Nights.md#opensnooze-estimate) 从这些数据中获取信息。为了在未来的使用过程中收集图表，请启用 <strong>实时读数</strong> 和 <strong>保存夜间图表</strong>。

### Philips DreamStation 2

[实验性蓝牙连接](Guides/Machines.md#dreamstation-2) · 您可以在 iPhone、iPad 或 Mac 上读取已结束的治疗记录。此功能尚处于试验阶段，不显示实时数据。 配对可能会取代与 DreamMapper 或其他设备的连接。 您可以选择不配对，直接搜索。

需要治疗摘要，详细记录为可选项。遇到不支持的依从性记录时，读取会停止。

### Transcend Micro

[通过蓝牙查看已完成的治疗记录](Guides/Machines.md#getting-data-in) 治疗结束后。 您的机器的固件决定了哪些数据可用。 实时会话更新不可用。

### ResMed AirMini

通过蓝牙收到的每分钟漏气采样值会从 L/s 转换为 L/min。请与同一晚的原始报告核对。未标明单位的 JSON 文件仍按 L/min 处理。

[导入使用日志](Guides/Machines.md#experimental-usage-log) 文件可能含有序列号。最多可在本机读取 30 个日期的记录。目前仅使用模拟数据进行过测试。

[导入英文仪表盘截图](Guides/Machines.md#airmini)，您可以手动输入数值，也可以使用 airmini-sync 的 JSON 文件。 如果 iOS 允许访问，您可以在治疗结束后，在 iPhone 和 iPad 上试用通过蓝牙读取 AirMini 记录的功能。不支持实时数据。

### HMS-CPAP 和 CpapDash

[通过 HTTPS 连接到您的服务器](Guides/Machines.md#getting-data-in) 可以记录长达365天的每日数据，以及90个详细的睡眠夜段。实时更新功能仅在<strong>观看本次治疗</strong>应用程序打开且屏幕处于活动状态时有效。

<a name="which-files-can-i-open"></a>

## 我可以打开哪些文件？

在欢迎界面选择 <strong>从“文件”导入</strong>，或者在 <strong>设置 → 报告与文件</strong> 选项下进行设置。保存前，请务必检查日期和目标设备。

- <strong>[myAir 账户 ZIP 压缩包](SUPPORT.md#myair-account-zip)</strong> 包含每日总结、评分、使用次数、成就以及可用的漏气率和呼吸事件发生率。它不包含单个事件的具体时间。
- <strong>[myAir 睡眠治疗 PDF 报告](SUPPORT.md#myair-sleep-therapy-pdf)</strong> 包含打印的摘要。OpenSnooze 软件可以从图表中估算高达 365 天的使用时间和每小时 30 天的事件记录。请使用原始的英文单页 PDF 文件。
- <strong>[myAir JSON](Guides/Machines.md#getting-data-in)</strong> 导入兼容版本 1 的夜间使用数据报告。
- <strong>[AirMini JSON](Guides/Machines.md#airmini)</strong> 从 airmini-sync `sleep_data.json` 文件中可以包含的信息包括：使用时长、呼吸事件、压力和漏气情况。
- <strong>[OpenSnooze JSON 或 CSV 文件](Guides/Daily.md#backup-and-restore)</strong> 恢复已保存的报告，可以从 JSON 文件中读取详细信息，或从 CSV 文件读取每日汇总数据。PDF 格式的报告文件用于分享。

## 我还可以连接哪些设备？

- [Apple Health](Guides/Daily.md#sleep-stages) 在已保存的睡眠记录中，如果睡眠阶段的时间重叠，该功能会自动添加睡眠阶段。它本身无法生成 CPAP 报告。
- [接近同步](Guides/Devices.md#sync-iphone--ipad) 允许 iPhone 和 iPad 设备共享已保存的报告，无需将两台设备都连接到同一台机器。
- [Home Assistant](Guides/HomeAssistant.md)、[MQTT、Node-RED 和 n8n](Guides/Workflows.md) 可以接收选定的数据或事件。直播活动需要实时数据源，传输可能出现延迟或中断。

对于其他型号或文件类型，请在欢迎界面点击“<strong>支持的设备</strong>”或“<strong>支持的软件与文件</strong>”下方的“<strong>申请</strong>”。 如需了解特定设备的帮助信息，请参阅“[制造商手册](Guides/Hardware.md)”。
