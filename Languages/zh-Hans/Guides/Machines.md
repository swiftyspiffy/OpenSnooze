# 设备与数据导入

[全部指南](README.md) · [导入报告](#getting-data-in) · [AirSense 11](#airsense-11-pairing) · [AirMini](#airmini) · [DreamStation 2](#dreamstation-2) · [多台设备](#multiple-machines) · [设备说明书](Hardware.md)

<a name="getting-data-in"></a>

## 获取数据

从已保存的报告中，可以使用 <strong>设置 → 设备</strong> 连接设备，或者使用 <strong>设置 → 报告与文件 → 从“文件”导入</strong> 打开文件。

<strong>选择到错误的文件了吗？</strong> 点击 <strong>设置 → 报告与文件 → 撤销上次导入</strong> 以恢复此设备上的先前报告。撤销操作会持续到应用程序关闭或保存的机器记录发生更改。此外，它还会删除通过该导入添加的设备的条目。 已经发送或同步的副本无法撤销，并且可能会重新同步。

如果您在列表中没有找到您的设备、应用程序或文件类型，请点击欢迎屏幕上的 <strong>申请</strong>，然后选择 <strong>支持的设备</strong> 或 <strong>支持的软件与文件</strong>。 输入品牌和型号，或者输入软件名称，并在发送之前仔细检查您的请求。

- <strong>通过蓝牙连接 AirSense 11</strong>. 在欢迎界面选择 <strong>支持的设备 → AirSense 11</strong>，或者在 <strong>设置 → 设备</strong> 或“设备”中选择 <strong>AirSense 11</strong>。 这种只读连接可以直接从手机或 iPad 使用。 在连接之前，请阅读 [配对说明](#airsense-11-pairing)。
- <strong>ResMed AirMini</strong>. 在欢迎界面选择 <strong>支持的设备 → AirMini</strong>，或者在 <strong>设置 → 设备</strong> 或“设备”中选择 <strong>AirMini</strong>。查看仪表盘的截图，或者输入一晚的数据。选择 <strong>从“文件”导入</strong> 以导出 airmini-sync 的 JSON 文件。
- <strong>myAir 账户 ZIP 压缩包</strong>. 从 myAir 应用中请求您的账户数据副本。将原始 ZIP 文件保存到“文件”中。在 OpenSnooze 应用中，点击 <strong>设置 → 报告与文件 → 从“文件”导入</strong>，选择 ZIP 文件（无需解压），检查日期和计数，然后点击 <strong>保存夜间数据</strong>。在 <strong>设备</strong> 下选择 <strong>myAir 账户导出数据</strong> 以单独查看其评分。ZIP 文件包含比 PDF 文件更详细的每日数据。
  - OpenSnooze 可以读取每日使用情况、AHI（每小时事件次数）、myAir 的评分和积分、呼吸面罩使用次数、漏气百分比、里程碑和连续使用天数。已存档的夜间数据会显示使用次数。已删除的记录以及未使用天数会被跳过。AHI 不会显示每个事件的具体时间。
  - 只有治疗数据会被读取，存储在您的设备上。账户信息、设备标识符和其他健康记录不会被包含。保存 ZIP 历史记录不会触发新的夜间警报，也不会发送到智能家居设备。重新导入相同的 ZIP 文件会更新相同的日期。如果同时导入了 PDF 文件，实际记录的治疗数据将优先于图表估算的数据。
- <strong>myAir 报告</strong>. 在 myAir 网站上，打开 <strong>资料库</strong>，下载英文 <strong>睡眠治疗报告</strong> PDF 文件并将其保存到“文件”中。在 OpenSnooze 中，在欢迎界面选择 <strong>设置 → 报告与文件 → 从“文件”导入</strong> 或 <strong>从“文件”导入</strong>。 检查日期，然后点击 <strong>检查PDF个总结</strong>，再点击 <strong>保存夜间数据</strong>。 原始的单页 PDF 文件将在您的设备上显示。 不支持扫描和锁定副本。 兼容版本 1 的 JSON 报告也有效。
  - 选择“<strong>设备</strong>”下的“myAir PDF”并打开“<strong>历史记录 → myAir PDF 总结</strong>”，即可查看30天、90天和365天的打印报告。 每日使用情况的估算数据来自最多365天的图表。 每日平均呼吸暂停指数（AHI）仅显示最近30天的数据。 没有记录使用情况的日期将被跳过。 PDF报告不提供单个事件的时间、每日漏气量或夜间评分。
  - OpenSnooze 在导入数据之前会检查图表位置和总数。它会保存数据和摘要，而不会复制您的 PDF 文件、姓名或序列号。在 <strong>所有设备</strong> 中，记录的睡眠数据会优先于该日期的 PDF 估算值。PDF 估算值不会触发智能家居设备的联动。
- <strong>[HMS-CPAP / CpapDash](https://github.com/hms-homelab/hms-cpap)</strong>. 选择 <strong>HMS-CPAP</strong>，输入服务器的直接地址，选择仪表盘使用的时区，然后点击 <strong>获取并查看</strong>。您可以选择最多 365 天的每日摘要数据，以及最多 90 个详细的睡眠记录。客户端会读取会话、事件、信号、生命体征以及可选的 myAir 比较数据。客户端不会修改服务器上的数据。实时数据或部分睡眠记录可能会在下次刷新时发生变化。仅包含血氧饱和度数据的记录将被排除。
- <strong>Transcend Micro</strong>. 导入 Transcend 蓝牙采集数据，或者从欢迎界面 <strong>Transcend Micro</strong>、<strong>设置 → 设备</strong> 或设备选项中选择。 会话结束后，关闭 MySleepDash，并按照图示步骤操作。 确保 Micro 设备已连接，检查蓝牙按钮上的指示灯。 如果指示灯为白色，请短按该按钮。 如果指示灯为绿色，表示设备已连接。 如果指示灯为蓝色，请点击 <strong>查找我的 Micro</strong>，然后选择您的设备。 请参考 [微型用户手册，第12-14页](https://cdn.shopify.com/s/files/1/0670/0272/8513/files/104149-Rev-F.pdf#page=12)。 在读取日志时，请保持在屏幕上。 在依赖蓝牙连接之前，请确认您的设备型号和固件版本是否兼容。 它仅需要 R01 和 R02 数据。 已完成的会话按开始时间分组，从当地时间中午到中午。 总漏气量包括面罩的排气口。 每日漏气统计使用正向五分钟平均值的 95% 百分位数。 独立的 MySleepDash 云端摘要包含周期总计，无法恢复每日事件。
- <strong>OpenSnooze 文件</strong>. 导入完整的 JSON 备份文件，或导入 OpenSnooze 软件的夜间 CSV 数据。在保存之前，请仔细检查数据来源、日期范围和目标设备。

为了使应用程序正常工作，需要能够直接访问 HMS 服务器。请使用一个由 iOS 信任的证书颁发的 HTTPS 源。HTTP 连接将被阻止，包括在本地网络中。应用程序不会从 URL、重定向、路径或 Home Assistant 入口令牌中读取凭据。它不会安装或配置 Home Assistant 集成。

<a name="airsense-11-pairing"></a>

## AirSense 11 配对

<strong>首先，请检查您当前的连接状态。</strong> [社区开发的 AirSense 蓝牙集成](https://github.com/maroliar/hass-resmed-airsense) 报告显示，设备只能记住一个配对。配对 OpenSnooze 可能会断开 myAir、其他 iOS 设备或 Home Assistant 的连接，并中断自动化流程。如果您依赖这些连接，请使用文件导入或 HMS-CPAP。仅进行扫描不会改变配对状态。

1. 点击 AirSense 屏幕唤醒设备。“[右上角显示蓝牙符号](https://document.resmed.com/documents/products/machine/airsense-11/user-guide/398291_airsense-11_user-guide_amer_multi.pdf#page=10)” 表示设备已连接。如果需要切换设备，请先关闭已连接的应用程序，或暂停其蓝牙连接。
2. 在 OpenSnooze 应用中，点击 <strong>查找我的 AirSense</strong>，然后选择您的设备。 仅在您准备好替换现有连接时才确认配对。 当系统提示时，输入设备上显示的四位数字，包括任何前导零。 如果缺少代码，请尝试在 <strong>连接性</strong> 下的 <strong>更多信息 → myAir 应用程序</strong> ([ResMed 的配对助手](https://www.resmed.com/en-us/products/cpap/machines/airsense-11/))。 如果设备显示有关面罩适配的视频信息，请点击 <strong>确定</strong>。 如果仍然没有代码，请在 OpenSnooze 中取消操作，然后重试。
3. 对于一次性导入，请选择“<strong>读取最近 14 天</strong>”并检查日期。 手动读取的数据会添加到此配对的历史记录中。 使用“<strong>重新连接</strong>”进行后续读取。
4. 为了夜间使用，请打开 <strong>保持连接</strong>。您可以点击 <strong>完成</strong>、切换应用程序或锁定屏幕。 OpenSnooze 会请求 iOS 在设备重新连接范围内时，自动重新连接到该设备。选择 <strong>断开连接并停止监听</strong> 以结束监测，包括自动保存数据。 <strong>忘记配对</strong> 会删除本地密钥。
5. 打开“<strong>自动保存夜间记录</strong>”以在治疗停止后检查新的数据。要发送结果，请在“<strong>智能家居</strong>”中选择您的目标和字段，并启用“<strong>每次保存后发送</strong>”。“<strong>治疗已开始</strong>”和“<strong>治疗已结束</strong>”是独立的开关。两者都不包含测量数据。

<img src="Images/airSense.png" width="384" alt="为了自动保存数据，请确保“保持连接”和“自动保存夜间数据”这两个选项都已开启。">

OpenSnooze 会在将配对信息和设备的本地蓝牙标识符保存到设备密钥链之前，先验证设备。 “保持连接” 允许在首次解锁后继续访问配对信息，即使设备处于锁定状态。 禁用此选项会恢复仅允许解锁状态的设置。 “监控” 功能会存储最近的会话状态、时间以及待读取的数据，并与配对信息相关联。 代码、密钥、本地历史记录 ID 以及原始蓝牙消息不会包含在导出数据中。

在停止使用后，设备可能仍在记录最新的使用情况。OpenSnooze 会请求三天的数据摘要，检查是否存在完整的呼吸面罩使用周期，并忽略不完整的传输、过时的读数和重复的停止记录。在 iOS 允许的情况下，它会尝试重新读取，每次尝试的延迟会逐渐增加，并在后续唤醒或您重新打开应用程序时，会重新检查未完成的任务，最多尝试八次，每次都在一天内。开始新的使用会取消正在进行的读取。如果结果仍然无法获取，请尝试 <strong>读取最近 14 天</strong>。报告的一天可能仍然显示为“部分完成”，直到其完成。

<strong>睡到中午 12 点以后。</strong> AirSense 报告以整分钟为单位。如果一个面罩使用周期在上午11:59或中午开始，并且下一个报告从中午开始，OpenSnooze会将它们归为同一晚。只有实际记录的分钟数才会被计算。这同样适用于之前保存的报告，无需再次同步。只有第一个使用周期会被移动，后续的治疗会保留在各自的日期。时间轴、使用情况、面罩使用次数和估算分数会反映这些变化。如果第二个报告只包含延续部分，事件发生率会根据分钟数进行加权。如果报告包含另一个治疗周期，设备的每日数据会保留在原始日期。泄漏百分位数和详细数据始终使用原始的报告日期。JSON备份和设备同步会保留原始的设备日期。

自动保存功能会保留来自相同配对和时区的较早日期。当应用程序处于打开状态或返回到前台时，即使设备处于空闲状态，也可以回填最多14天的历史数据，且每次成功检查之间间隔15分钟。不完整的传输和未关闭的时间段会被跳过。恢复过程不会合成实时数据。即使最近一晚的数据结束于过去一天，仍然可以触发选定的保存后操作。

打开 <strong>设置 → 连接与活动</strong> 可以查看 AirSense 连接状态、最近同步情况、重试次数以及最近 2000 条本地事件记录。您可以设置启动的最小持续时间，或者在发送停止指令前允许短暂的暂停。默认情况下，治疗立即开始，允许休息 5 分钟。在休息时间结束前恢复治疗，计时器会继续计时，休息时间不计入治疗时间。延迟切换需要设备提供额外的观测数据。如果确认时间超过 90 秒，则会跳过该流程。对于 HMS，时间同步遵循前台轮询间隔。

启用“<strong>实时读数</strong>”功能，可以在治疗过程中每五秒钟记录一次面罩压力、漏气量、呼吸频率、潮气量和分钟通气量。这些数值在停止治疗或断开连接后会消失，并且在20秒后会被标记为“过期”。这个实验性数据流与夜间总结数据独立，可能会增加电池消耗。默认情况下，这些读数是临时的。

对于未来的夜晚，请开启 <strong>设置 → 连接与活动 → 实时读数 → 保存夜间图表</strong>。 在治疗过程中保持连接，并在结束后同步数据。 OpenSnooze 可以在内存中缓存最多 36 小时的数据，最多每分钟记录一次快照。 同步操作只会保存来自该配对的记录会话中的数据样本。 存储的图表包含在 JSON 导出文件中。 关闭录制功能会清除临时缓存。 它会保留之前保存的图表。 中断可能会导致数据缺失，如果在同步前停止应用程序，可能会丢失数据样本。 每日总结无法重建过去的压力或漏气曲线。

OpenSnooze 在启动时会注册 [Core Bluetooth 状态恢复](https://developer.apple.com/documentation/technotes/tn3115-bluetooth-state-restoration-app-relaunch-rules)。如果 iOS 重新分配内存，一个蓝牙事件可能会重新启动应用程序。它会验证已保存的设备，打开一个新的已验证的会话，并再次订阅。强制退出后，重新打开 OpenSnooze。重启设备后，请先解锁设备。如果设备未连接、应用程序被暂停或网络不可用，可能会延迟或阻止数据传输。

摘要信息包括使用情况、面罩更换间隔、呼吸指标、漏气量（单位：升/分钟）、压力和其他测量数据。 日期以报告日开始，并使用与此设备配对时保存的时区。 OpenSnooze 会在可用时使用匹配历史记录的时区，否则使用手机的时区（首次读取时）。 如果您更改了设备的时钟，请检查日期是否与设备自身的显示一致。 正在进行中的一天会标记为“部分”。 设备摘要中省略了 myAir 评分、单个呼吸事件的时间以及连续波形图。

## DreamStation 2

您可以在 iPhone、iPad 或 Mac 上读取已结束的治疗记录。此功能尚处于试验阶段，不显示实时数据。

<img src="Images/dreamStation.png" width="308" alt="DreamStation 2 · PR BT · 检查配对码">

**配对可能会取代与 DreamMapper 或其他设备的连接。 您可以选择不配对，直接搜索。**

1. 治疗结束后，请关闭 DreamMapper 应用，并确保您的 DreamStation 2 仍然连接电源。 在机器的设置中，请确认“飞行模式”已关闭。 [Philips (PDF)](https://www.documents.philips.com/assets/20210407/2b047b7271df4cc39229ad0301343b57.pdf#page=2)
2. **设置 → 设备 → DreamStation 2 → 查找我的DreamStation 2**. 选择您的DreamStation 2。 查找名称以“PR BT”开头的设备。
3. **配对并读取**. 请确认设备上的六位验证码，并在30秒内输入。
4. 请保持此界面显示。读取历史记录可能需要几分钟。 保存前请核对每晚的记录。

需要治疗摘要，详细记录为可选项。遇到不支持的依从性记录时，读取会停止。 另一类低通气不计入 AHI。输送压力和区间平均压力分开显示。中断后请重新连接。撤销操作只能恢复本地数据，机器上的读取位置可能已经前移。

## AirMini

**通过蓝牙读取** 治疗结束后，关闭 AirMini App 并选择自己的设备。读取中断时，请重新连接后再试。已保存的夜间记录会保留。

通过蓝牙收到的每分钟漏气采样值会从 L/s 转换为 L/min。请与同一晚的原始报告核对。未标明单位的 JSON 文件仍按 L/min 处理。

**检查设备状态** 可选。读取版本和设置以显示当前状态，不保存任何数据。

在 ResMed 的 AirMini 应用程序中，首先让设备同步，然后选择一个日期，在 [控制面板](https://document.resmed.com/documents/products/machine/airmini/patient-ehelp/airmini_patient-ehelp-ios_row_eng.pdf#page=13) 上。 截取包含日期、分数和四个分数行的屏幕截图。 在 OpenSnooze 中，选择该屏幕截图，并在保存之前检查每个字段。 Apple Vision 会本地读取英文屏幕截图。 OpenSnooze 只保留您批准的值。 您可以手动输入其他语言的数值。 如果日期缺少年份，OpenSnooze 仅在星期几、月份和日期与过去 30 天的某一天相同时才会建议日期。

保存操作会将一个日期添加到当前 AirMini 仪表盘报告中，或者更新已有的日期。 其他设备仍然保持在 <strong>设置 → 设备</strong> 的状态。 呼吸面罩的密封度评分永远不会被视为实际的漏气率。

如需更多详细信息，请参考<strong>从“文件”导入</strong>，并使用[airmini-sync](https://github.com/adityachandak287/airmini-sync)sleep_data.json文件。OpenSnooze 会根据当地时间中午到中午的时间段，将已完成的面罩使用记录进行分组。它会根据记录到的呼吸暂停和低呼吸结束时间以及相应时间段，计算每小时的事件数量。漏气统计使用可用的一分钟样本的第95百分位数。压力、漏气和呼吸事件会在数据可用时显示。AirMini 设备不支持实时会话提醒。

<a name="experimental-usage-log"></a>

### 导入使用日志

实验性功能。选择从 AirMini 反馈中保存的文本文件。保存前请检查日期和使用时长。将跳过已有 AirMini 记录的日期。 文件可能含有序列号。最多可在本机读取 30 个日期的记录。目前仅使用模拟数据进行过测试。

`2026-12-12 Usage: 6h 15m`

<a name="multiple-machines"></a>

## 多台设备

<img src="Images/machines.png" width="384" alt="在“显示夜数”选项中，选择“所有设备”，即可同时查看家用设备和旅行设备的数据。">

1. [添加或导入](#getting-data-in) 首先添加您的主设备，然后添加您的旅行设备。在导入过程中，如果系统建议的匹配结果实际上是不同的设备，请使用 <strong>保存为其他设备</strong>。点击 <strong>保存夜间数据</strong>。
2. 在“<strong>设置 → 设备</strong>”中，点击每个设备，然后选择“<strong>个性化</strong>”。尝试使用带有房屋的“家庭”选项，以及使用带有飞机的“旅行”选项。为每个选项选择一个颜色。图标和颜色将保存在此设备上。
3. 在“<strong>显示以下设备的夜间记录</strong>”下，选择“<strong>所有设备</strong>”可以同时查看两个历史记录。选择一台设备，可以查看其原始数据。相同的选择选项也适用于“夜间”和“历史”页面。

新导入的数据会保留已有的历史记录。较早的单报告文件会在启动时被读取。AirSense设备的配对ID信息会保存在本地。具有不同时区设置的报告会被分开存储，以防止旅行导致记录的日期发生变化。

所有设备都以一行显示每个报告日期的数据。不重叠且完整的时间段会被加总，如果两个数据源都提供AHI值，则AHI值会根据分钟数进行加权。对于分段治疗的夜晚，无法重建分数和泄漏百分位数。当时间段重叠或时间未知时，会显示较长的报告，并在旁边标注。当AirSense设备的使用时间跨越中午时，myAir的汇总报告可能会重复显示移动到前一晚的分钟数。所有设备都会统计这些分钟数一次，当蓝牙时间线确认分段且原始每日总数匹配时。您可以选择单个设备来查看原始数据。总泄漏和泄漏具有不同的趋势，并且永远不会被平均。

AirSense 的历史记录可以在配对更改或备份恢复后再次关联。这需要至少在两个日期上，通过至少两个设备，找到完全一致且带有时间戳的读数，并且设备类型和时区相同，且没有冲突的读数。不同的日期和已保存的图表会被保留。加载时，会使用当前的配对信息检查已存在的重复记录。 具有歧义的记录以及显式保存为独立设备的新的导入记录，将保持独立。

[全部指南](README.md)

---

<p align="center">
  <a href="../../../Guides/Machines.md">English</a>&nbsp; <a href="../../bg/Guides/Machines.md">Български</a>&nbsp; <a href="../../de/Guides/Machines.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Machines.md">Español</a>&nbsp; <a href="../../fr/Guides/Machines.md">Français</a>&nbsp; <a href="../../it/Guides/Machines.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Machines.md">日本語</a><br>
  <a href="../../ko/Guides/Machines.md">한국어</a>&nbsp; <a href="../../pt/Guides/Machines.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Machines.md">Русский</a>&nbsp; <a href="../../fi/Guides/Machines.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Machines.md">Українська</a>&nbsp; <strong>简体中文</strong>
</p>
