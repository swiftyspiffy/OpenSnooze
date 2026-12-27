# 您的数据和支持

[全部指南](README.md) · [导出和隐私设置](#export-and-privacy) · [帮助与反馈](#help-and-feedback) · [隐私政策](../PRIVACY.md)

<a name="export-and-privacy"></a>

## 导出和隐私设置

<strong>设置 → 外观与应用锁 → 应用锁</strong> 和 <strong>帮助与反馈 → 隐私与共享</strong> 都提供相同的可选锁定功能。该应用程序默认情况下是未锁定的。通过面部识别、指纹识别或设备密码来启用或禁用此功能。启用后，OpenSnooze 会在启动时以及每次从后台返回时要求您解锁。选择“取消”以保持应用程序锁定状态，然后点击“解锁”以再次尝试。

应用锁保护 iPhone 和 iPad 的界面。它会保留小组件、Apple Watch、通知预览、快捷指令和实时活动，并保持它们的原有设置。蓝牙监控和智能家居功能可以在后台继续运行。

使用 <strong>设置 → 报告与文件 → 导出与分享</strong> 并选择“保存到文件”。JSON 文件会导出所选视图。一个组合视图可以包含配置文件名称，并且不会保留在重叠日期上的原始数据。为了完整备份，请分别导出每台设备。单个 JSON 报告包含标准化后的历史记录，以及其来源、时区、事件时间、跟踪数据、测量结果、设备信息和成就。它不包含凭据、原始数据、HealthKit 数据、服务器设置、小部件偏好设置和通知。该格式的类型为 "OpenSnooze"，版本为 1。日期使用 Swift Codable 格式，以自 2001-01-01 UTC 以来的秒数表示。每日 CSV 文件包含以下列，缺失的数据为空，标志位为 0 或 1，报告日期格式为 YYYY-MM-DD。

```csv
date,usage_minutes,score,ahi,apnea_index,hypopnea_index,leak_p95_lpm,total_leak_p95_lpm,mask_pairs,provisional,sample,score_source,reading_scope
```

OpenSnooze 还可以读取之前的 11 列 CSV 文件。`score_source` 区分 `estimated`、`myAir`、`mini`、`dashboard` 和 `imported`。对于中午分段，`reading_scope` 表示的是结合了第一份报告的漏气数据，或者 `noon_weighted_rates` 表示的是机器每日的读数。`noon_machine_day` 用于表示机器每日的读数。 每日的 webhook 和 MQTT 消息可能包含这些字段以及相应的读数。 值 `pdf_chart` 表示来自 myAir PDF 图表的估算值。 如果某个字段为空，则表示没有记录任何调整或图表估算值。

<strong>删除所有报告和提醒</strong> 允许您保留蓝牙监控和智能家居设置，或者选择 <strong>移除并停止共享</strong> 以关闭监控和自动发送功能。 两种选项都会清除排队的发送任务。 无论选择哪种，都不会撤销已发送的副本。

导出的文件包含未加密的健康信息。请谨慎存储和分享这些文件。报告目录不包含在设备备份中。默认情况下，本地快照使用完整的文件保护，而自动 AirSense 保存使用单独的文件，该文件可以在锁定状态下创建，并在解锁后重新打开。启用锁定同步后，[首次解锁后的 iOS 文件保护](https://support.apple.com/guide/security/data-protection-classes-secb010e978a/web) 允许 OpenSnooze 在锁定状态下访问这些加密文件，包括现有的报告和新的保存文件。小部件、手表和日历摘要的更新将在解锁后进行。使用可选的小部件分享最新的睡眠数据时，会复制报告日期、使用情况、评分、来源和部分状态到受保护的应用程序组。任何可以查看主屏幕的人都可能看到这些字段。选择一台设备会更新共享视图。删除所有报告会取消共享并清除提醒。iOS 控制小部件的刷新时间。

本应用程序是一个独立的查看器。请务必将显示结果与您的原始数据进行核对。它不提供任何医疗警报、治疗建议、合规性认证或机器设置控制功能。

<a name="help-and-feedback"></a>

## 帮助与反馈

“<strong>帮助与反馈</strong>” 菜单位于欢迎界面和设置中。在其他界面，请查找问号图标。 “<strong>关于 OpenSnooze</strong>” 包含科尔的个人照片、联系方式、版本号以及 “<strong>许可与鸣谢</strong>”。 打开蓝牙读取器、库或字体文件，可以查看其源代码以及任何捆绑的许可文本。 您可以在离线状态下阅读这些许可协议。

在美国的App Store应用商店中，“关于”页面还提供一个可选的<strong>感谢支持</strong>链接。点击该链接会在浏览器中打开Cole的公共页面，但不会解锁任何内容。OpenSnooze应用内没有购买项目。当“关于”页面打开时，以及当应用商店信息发生变化或在打开链接之前，该应用会检查当前的StoreKit应用商店信息。如果应用商店不可用或不在美国，该链接将保持隐藏状态。应用商店的信息永远不会被存储，也不会包含在任何统计数据或反馈中。

- 首次启动时，您可以选择是否分享匿名统计数据。<strong>隐私与共享</strong> 允许您随时更改此选择。统计功能默认关闭，直到您选择启用。所有同意过之前四项统计的用户，在 OpenSnooze 发送扩展的统计数据时，会被再次询问。之前的拒绝仍然有效。关闭统计功能会清除未发送的统计数据，并取消正在进行的发送。
- <strong>报告问题</strong> 打开一个草稿，其中包含对失败情况的简短描述。 <strong>发送反馈</strong> 也可以接受建议、问题和一般性意见。在点击 <strong>发送</strong> 之前，请仔细阅读文本和可选的详细信息。 请注意，不会自动附加任何治疗文件、健康数据（HealthKit）记录、设备标识符、配对凭据、服务器地址或原始错误信息。
- 默认情况下，选项 <strong>包含应用日志</strong> 是禁用的。共享日志可以显示会话时长和功能使用情况。所有日志附件都省略了反馈发送记录，并且共享一个时间线，从零开始。数据格式使用相对于 1970 年 1 月 1 日 UTC 的偏移量进行编码。它们省略了读数、名称、设备 ID、URL、凭据、配对码和原始错误信息。在“查看”中打开日志文件，可以显示发送的确切快照。编辑并再次查看会刷新该快照。在 <strong>设置 → 连接与活动</strong> 下清除本地日志。日志数据与匿名计数器是分开的。
- 如果问题比较复杂，请在 <strong>许可与鸣谢</strong> 下方打开 <strong>帮助与反馈 → 关于 OpenSnooze → 故障排除</strong>。选择 <strong>15分钟</strong>、<strong>1 时间</strong> 或 <strong>12个小时</strong>，然后轻点 <strong>开始录音</strong>。重现问题后返回，轻点 <strong>停止录音</strong>。在计时结束前，即使重新打开应用也能继续记录，但仅在 iOS 允许应用运行时才会收集信息。
- <strong>查看开发者日志</strong> 允许您搜索、按功能进行筛选，并仅显示问题。最新的 2000 条记录会保留在设备上，直到您手动清除。每个记录条目使用固定的标签，包括 UTC 时间、屏幕名称、操作次数和经过的毫秒数。例如，读取记录会记录蓝牙分片的数量，解码步骤报告会显示相关计数，时钟检查记录会显示匹配结果。这些细节可以揭示会话时长。这些记录不包含读取数据、设备 ID、网络地址、原始蓝牙数据以及凭据。
- <strong>审查和发送开发人员日志</strong> 打开一个草稿，并选择“开发者附加信息”。描述发生了什么，然后点击 <strong>审查信息</strong> 以查看包含的每个条目的快照。查看器的过滤设置不会影响该快照。您可以在发送之前独立地更改日志选择。默认情况下，这两个选项都已禁用。 <strong>清除开发人员日志</strong> 停止录制并清除本地记录。
- 仅在调试版本中，<strong>显示闪光屏</strong> 允许您请求对设备、应用程序或文件类型的支持，而无需更改当前的设置。您可以在发送请求之前查看每个请求。<strong>预览共享提示</strong> 保持您的共享设置不变。<strong>一个午夜的测试</strong> 可以检查一个示例报告，并发送一个本地示例通知。智能家居测试会使用您的实际目的地，并可能触发自动化操作。
- 请求邮件回复的选项默认关闭。无论是否请求邮件回复，您都可以附上技术详情、日志、截屏和视频。如果请求回复，您的邮箱地址会与所有选定内容一同保存。最多可添加 10 个附件，其中最多可有 2 个视频，每个视频最长 15 秒。请检查画面和声音中是否包含隐私信息。即使不填写邮箱，消息或截图也可能暴露您的身份。请去除个人信息和医疗信息。应用会重新编码图片，移除原文件名和元数据。如果发送失败，只要表单仍打开，您就可以继续编辑。您可以重试，也可以复制文字并使用[网站反馈表单](https://opensnooze.app/feedback)。网站会打开一个空白表单。关闭草稿后，草稿会被丢弃。
- 首次连接设备或保存导入的数据后，OpenSnooze 会等到设置和导入页面关闭，再向 StoreKit 请求显示评分提示。此请求只会发出一次，示例数据不计入。是否显示提示由 Apple 决定。[TestFlight 会忽略评分请求](https://developer.apple.com/documentation/storekit/requestreviewaction)

[全部指南](README.md)

---

<p align="center">
  <a href="../../../Guides/Privacy.md">English</a>&nbsp; <a href="../../bg/Guides/Privacy.md">Български</a>&nbsp; <a href="../../de/Guides/Privacy.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Privacy.md">Español</a>&nbsp; <a href="../../fr/Guides/Privacy.md">Français</a>&nbsp; <a href="../../it/Guides/Privacy.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Privacy.md">日本語</a><br>
  <a href="../../ko/Guides/Privacy.md">한국어</a>&nbsp; <a href="../../pt/Guides/Privacy.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Privacy.md">Русский</a>&nbsp; <a href="../../fi/Guides/Privacy.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Privacy.md">Українська</a>&nbsp; <strong>简体中文</strong>
</p>
