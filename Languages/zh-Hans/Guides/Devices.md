# 设备和偏好设置

[全部指南](README.md) · [接近同步](#sync-iphone--ipad) · [iPhone Duo](#iphone-duo) · [Apple Watch 和小部件](#apple-watch-widgets-and-shortcuts) · [外观](#appearance) · [语言](#languages)

<a name="sync-iphone--ipad"></a>

## 同步iPhone和iPad

<img src="Images/sync.png" width="384" alt="在您的 iPhone 和 iPad 上，请开启“同步附近报告”功能。">

1. 请在两个设备上使用相同的 Apple 账户。请在 iCloud 中启用“密码与密钥串”，并开启 Wi-Fi。
2. 在 iPhone 上，打开 <strong>设置 → 同步iPhone和iPad</strong> 并启用 <strong>同步附近设备的报告</strong>。 允许访问本地网络。
3. 在 iPad 上打开 OpenSnooze，从欢迎界面或设置中选择 <strong>同步iPhone和iPad</strong>，并启用相同的开关。保持两个应用程序都处于打开状态，并将 iPad 放在呼吸机附近，直到两个应用程序都显示 <strong>连接</strong>。 首次配对可能需要几分钟。
4. 首次同步成功后，您可以在两个设备上启用 <strong>在后台试试</strong>。请保持 Wi-Fi、蓝牙和后台应用刷新功能开启。OpenSnooze 可以在您使用其他应用程序时尝试同步，即使启用了应用锁定功能。默认情况下，两个设备也必须处于解锁状态。
5. 要在 iPad 上打开 OpenSnooze 应用，同时保持 iPhone 处于锁定状态，请在手机上启用 <strong>在您的 iPhone 被锁定时同步数据</strong>。 这是一个可选功能，并且需要在每个设备上单独设置。 重启后，在尝试后台同步之前，请先解锁该设备一次。
6. 为了立即更新，请同时打开两个应用程序，并确保它们在附近。 <strong>立即同步</strong> 会重新启动设备搜索。 如果连接失败，请检查“本地网络”权限，并尝试在两个设备上使用相同的 Wi-Fi 网络。 每个设备都可以在离线状态下继续工作。

启用后台同步后，打开任一设备上的应用都会短暂广播一个定期更换的蓝牙标识符，另一台设备可以通过筛选扫描来识别它。报告不会通过蓝牙传输。每台设备还会向系统申请短暂的[后台刷新机会](https://developer.apple.com/documentation/backgroundtasks/choosing-background-strategies-for-your-app)，以便完成正在进行的交换或在本地保存后尝试同步。iOS 控制设备发现和任务调度。两个应用都在后台时，只有运行时间重叠才能同步，因此可能会有延迟。强制退出后，请重新打开应用。<strong>最后同步</strong> 会显示本机最近一次确认完成交换的时间。

只有 iPhone 会生成随机配对密钥。[iCloud Keychain](https://developer.apple.com/documentation/security/ksecattrsynchronizable) 会在设备之间共享该密钥。OpenSnooze 不会将任何报告存储在 iCloud 中，这符合 [应用评测指南 5.1.3(ii)](https://developer.apple.com/app-store/review/guidelines/#health-and-health-research) 的规定。配对功能需要在每个设备上单独启用。禁用该功能会停止本地连接，但会保留共享的密钥链条目。如果配对密钥发生更改，同步将暂停，直到您验证 Apple 账户，并关闭再打开该开关。

“锁定同步”功能会在首次解锁后，保留设备上的配对密钥的副本，并在每次启动时检查该密钥与原始配对信息是否一致。当处于解锁状态时，OpenSnooze 会始终检查 iCloud 密钥链中的项目。如果应用程序检测到密钥已更改或丢失，它将禁用“锁定同步”功能。关闭“锁定同步”、后台同步或附近同步功能，将删除本地副本，并恢复正常的报告保护机制。

设备之间通过 Bonjour 协议自动发现，并通过经过双向身份验证的 TLS 连接直接传输已保存的设备历史记录。这些历史记录包括设备名称、睡眠记录、记录事件、数据读数、图表、设备信息和成就。样本数据、蓝牙凭据、Apple Health 数据、设备设置、警报规则以及智能家居连接信息都存储在本地。您可以将 AirSense 连接到您的 iPhone。复制的睡眠记录无法重放智能家居程序或会话警报。

OpenSnooze 会比较每周的数据块，验证每个已更改的数据块，并以原子方式保存合并后的数据。传输过程中发生的更改会触发重试，从最新的本地副本开始。已完成的睡眠数据优先于临时数据。不明确的设备数据会保持分离。已验证的数据块可以在连接中断时被重复使用，只要应用程序保持活动状态，最多可使用 32 MB 的内存。数据交换支持每个数据库最多 256 MB 的编码睡眠数据，以及每个每周数据块最多 128 MB 的数据。更大的历史数据可以通过“报告和文件”功能单独传输。

删除设备不会影响其他设备的备份，并且可以防止已删除的历史记录通过此库重新同步。清除最后一次报告会关闭附近的同步功能，并清除该排除列表。重新开启同步功能可以恢复来自其他设备的数据。

## iPhone Duo

在 iOS 27.1 及更高版本中，欢迎、夜间模式、历史记录和日历使用 SwiftUI 报告的折叠区域和摄像头区域。展开手机以同时显示两个页面。垂直折叠将页面并排显示，水平折叠则将它们堆叠。每个页面可以独立滚动。封面显示的内容相同，并按照单一的阅读顺序排列。

触摸信号或时间轴，可以比较选定时间点的读数。比较结果会在没有相邻数据点的通道上显示空白。点击“清除”按钮返回到总览界面。在“历史”选项中，选择一个柱状图可以预览某一天的数据，并打开完整的报告。时间范围、选择的日期和选择的信号会始终显示在页面布局的外部，不会随着页面布局的变化而改变。

<a name="apple-watch-widgets-and-shortcuts"></a>

## Apple Watch、小组件和快捷指令

<strong>设置 → 一览 → 小部件库</strong> 预览所有八个小部件，并显示您已保存的结果。您可以选择浅色或深色壁纸，以及主屏幕或锁屏的尺寸。打开图库不会改变分享设置。

<strong>设置 → 一览</strong> 对于以下各项，有独立的权限设置。

- <strong>Apple Watch</strong> 使用 WatchConnectivity 功能，将所选视图的最近 14 天的数据发送到您的配对手表。 您可以在手表上查看每日详细信息和七天平均值，而无需打开第二个 CPAP 连接。 当您关闭共享功能时，请查看待删除的通知，直到手表确认已删除。 您也可以在手表上直接使用 <strong>清除这间钟 → 清晰和暂停</strong> 功能。 该功能会保持暂停状态，直到您恢复它。
- <strong>夜间评分</strong> 保留现有的三个字段。 <strong>详细小部件</strong> 提供“治疗时长”、“AHI（睡眠呼吸暂停指数）”、“漏气”、“面罩开启/关闭”、“我的周报”、“两周报表”和“夜间概览”功能。 详细的小部件和手表显示日期、时长、评分、AHI、漏气类型和数值、部分状态以及面罩使用次数。 设备名称、凭据、事件时间线和健康数据（HealthKit）样本不包含在内。 锁屏支持取决于小部件的大小。
- <strong>快捷方式</strong> 可以显示经过身份验证的摘要信息，或来自最新一晚的单个测量数据。 连接快捷方式会打开状态界面。 缺失的数据值不会被显示为零。
- <strong>实时活动</strong> 显示自检测到一次 AirSense 使用时段以来的经过时间。应用必须处于活动状态才能启动此功能。使用时段结束或连接中断时，此功能将自动停止。系统可能会在之前结束此功能。

<a name="appearance"></a>

## 外观

打开 <strong>设置 → 外观与应用锁</strong> 即可在“系统”、“明亮”和“深色”模式之间切换。 OpenSnooze 默认会跟随您的设备。

<strong>设置 → 外观与应用锁 → 舒适度</strong> 提高了最小文本大小，为控件提供了更多空间，并简化了图表标签。更大的系统文本大小仍然适用。同一页面有独立的开关，分别对应 <strong>高对比度</strong>、<strong>早上问候</strong>、<strong>里程碑动画</strong> 和 <strong>里程碑触感</strong>。

<a name="languages"></a>

## 语言

OpenSnooze 会自动跟随您设备的语言设置。如果您想在 iPhone 或 iPad 上使用不同的语言，请在 OpenSnooze 中打开 <strong>设置 → 外观与应用锁 → 语言</strong>。在打开的 iOS 设置页面中，选择您想要的语言。如果该选项缺失，请先在 <strong>设置 → 通用设置 → 语言与地区设置</strong> 中添加第二种语言。

界面支持英语、保加利亚语、芬兰语、法语、德语、意大利语、日语、韩语、葡萄牙语（巴西）、俄语、简体中文、西班牙语和乌克兰语。 英语为默认语言。 更改语言设置不会影响您的笔记、自定义通知和已保存的记录。 导入格式和智能家居事件名称保持不变。

[全部指南](README.md)

---

<p align="center">
  <a href="../../../Guides/Devices.md">English</a>&nbsp; <a href="../../bg/Guides/Devices.md">Български</a>&nbsp; <a href="../../de/Guides/Devices.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Devices.md">Español</a>&nbsp; <a href="../../fr/Guides/Devices.md">Français</a>&nbsp; <a href="../../it/Guides/Devices.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Devices.md">日本語</a><br>
  <a href="../../ko/Guides/Devices.md">한국어</a>&nbsp; <a href="../../pt/Guides/Devices.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Devices.md">Русский</a>&nbsp; <a href="../../fi/Guides/Devices.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Devices.md">Українська</a>&nbsp; <strong>简体中文</strong>
</p>
