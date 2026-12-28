# 日常使用指南

[全部指南](README.md)

<a name="morning-notification"></a>

## 早晨通知

OpenSnooze 可以将治疗结束作为唤醒提示。它无法判断您是否已经醒来，或者只是暂时停止治疗。以下是如何在您的 AirSense 11 停止工作后 10 分钟收到提醒消息的方法。

<img src="Images/morning.png" width="384" alt="在会话结束后，会选择“等待”选项，等待时间为十分钟。然后会检查“持续时间”和“得分”等参数。">

1. [连接您的 AirSense 11 设备](Machines.md#airsense-11-pairing)。在<strong>设置 → 设备 → AirSense 11</strong>下，开启<strong>保持连接</strong>。如果您也希望将报告保存在历史记录中，请开启<strong>自动保存夜间记录</strong>。
2. 打开 <strong>设置 → 通知 → 睡眠摘要</strong>。选择 <strong>在治疗结束后</strong>，将 <strong>等待</strong> 设置为 <strong>0 小时，10 分钟</strong>，并选择您需要的日期。
3. 打开 <strong>显示我的数据</strong>，然后选择 <strong>时长</strong>、<strong>评分</strong>、<strong>AHI</strong> 或 <strong>漏气量</strong> 以查看您的结果。您可以保留默认的标题作为早安问候语，也可以添加您自己的文字。点击 <strong>隐藏所有</strong> 以在锁屏界面上隐藏数字。
4. 点击 <strong>将此预览作为测试发送</strong>。如果系统提示，请允许接收通知。仔细阅读提示内容，然后点击 <strong>启用</strong>。单独进行测试不会改变您的治疗计划。

如果在等待期间您重新开始治疗，OpenSnooze 会取消正在进行的汇总。 如果您选择了读取数据，OpenSnooze 会向设备请求这些数据。 如果设备仍在生成报告，您可能会看到 OpenSnooze 跟踪了多少治疗数据（如果您选择了“<strong>时长</strong>”）。 将通知保留在通知中心，以便延迟读取的数据可以静默地替换它。

<strong>如果您更喜欢即时消息，请选择以下方式：</strong> 选择 <strong>设置 → 通知 → 治疗已结束</strong>，然后输入一条简短的文字信息，信息中不要包含数字。如果您只想接收延迟的总结报告，请跳过此步骤。

<strong>导入报告？</strong> 在 <strong>睡眠摘要</strong> 中选择 <strong>在保存报告后</strong>。 定时器在您保存时开始计时，即使您是在下午导入数据。 您可以选择零分钟的延迟。

<a name="scheduled-reports"></a>

## 预定报告

<img src="Images/schedule.png" width="384" alt="选择一个固定时间，例如周二和周五的早上8点。">

- <strong>星期二和星期五的早上。</strong> 打开 <strong>设置 → 通知 → 睡眠摘要 → 在一个定时</strong>。设置 <strong>8:00</strong>，然后点击日期按钮，直到只选择了星期二和星期五。如果需要，开启 <strong>显示我的数据</strong>，选择您的参数，然后点击 <strong>启用</strong> 或 <strong>保存更改。</strong>。
- <strong>每周一次的总结报告。</strong> 打开 <strong>设置 → 通知 → 7 天回顾</strong>。选择仅限周一，选择一个时间，然后启用该功能。 概览显示过去七个报告日期的平均读数。

使用 <strong>添加摘要</strong> 或 <strong>添加摘要</strong> 可以设置不同的工作日和周末计划，每个计划都有自己的参数设置。点击一个计划即可编辑或删除它。 如果某个治疗周期没有符合条件的报告，则会被跳过。

<a name="equipment-reminders"></a>

## 设备提醒功能

<img src="Images/supplies.png" width="384" alt="一个周日早上9点的提醒，用于检查您的面罩、导管和耗材。">

1. 打开 <strong>设置 → 通知 → 设备护理</strong>。
2. 选择一个日期和时间，例如星期天早上。设置一个提醒，例如“检查面罩、导管和耗材”。
3. 请点击 <strong>将此预览作为测试发送</strong>，然后点击 <strong>启用</strong>。

如果您的导入报告中列出了未来的更换日期，请打开 <strong>设备与耗材 → 更换日期</strong>，然后点击 <strong>提醒到期日</strong> 以选择您想要更换的部件。点击 <strong>取消提醒</strong> 即可停止该操作。

<a name="ask-siri"></a>

## 询问 Siri

<img src="Images/siri.png" width="384" alt="启用快捷方式后，您可以对 Siri 说：“Siri，请读取我在 OpenSnooze 上的最新睡眠数据。”">

1. 保存一份实际报告，然后打开 <strong>设置 → 一览</strong>。 开启 <strong>快捷方式</strong>。
2. 在私密的环境下，说“Siri，朗读我在 OpenSnooze 上的最新睡眠数据”。如果被要求，请解锁您的设备。
3. 首先，请注意日期。快捷方式会显示您在所选设备视图中保存的最新一次睡眠数据。它不会启动新的同步。

对于单个数值，请在苹果快捷指令中使用 <strong>获取最新的夜间测量</strong>，并选择一种测量单位，例如 <strong>在几分钟内治疗时间</strong>。

<a name="sleep-stages"></a>

## 睡眠阶段

<img src="Images/stages.png" width="384" alt="在这个例子中，治疗中断的时间与两次“核心睡眠”阶段之间的清醒时间相吻合。">

1. 打开 <strong>夜间</strong>，选择一个包含睡眠数据的日期，该日期必须在 Apple Health 中有记录。
2. 点击 <strong>睡眠阶段</strong>，如果提示，请允许应用程序读取睡眠数据。 如果您隐藏了卡片，请打开 <strong>夜间 → … → 自定义夜间设置</strong>，然后重新显示它。
3. 如果出现“<strong>来源</strong>”，请选择您想要比较的应用程序或设备。在睡眠阶段旁边查找“<strong>治疗</strong>”行。

治疗记录行需要记录开始和结束时间。仅显示每日总时长无法显示面罩佩戴的时间。如果未显示任何阶段，请检查此设备上的“健康”应用中的日期和睡眠访问权限。[接近同步](Devices.md#sync-iphone--ipad) 会将 Apple Health 数据保留在原始设备上。

## 每周目标

**历史记录 → 每周目标** 设置截至所选日期的七天内，每晚的目标使用时长和达标夜数。 缺失、不完整、估算或重叠的夜晚仍视为未知。评分和 PDF 目标保持不变。

<a name="missing-night"></a>

## 查找缺失的夜间记录

在“<strong>设置 → 通知 → 失踪报告</strong>”中，选择一个您通常起床后的时间。点击“提醒”以检查连接状态。检查会使用昨天的日期，并且当您打开应用程序时，它会刷新下周的提醒。

如果缺少报告，请核对预期设备的 **上次检查** 和 **最近保存的夜晚**，然后轻点 **重新检查**。

<img src="Images/missing.png" width="384" alt="上次连接是今天，但上次同步是昨天。请在“AirSense”屏幕上查找“查看最近14天”的选项。">

1. 如果您使用了多台设备，请选择“<strong>设置 → 设备 → 显示以下设备的夜间记录 → 所有设备</strong>”。请检查您期望日期附近的日期。夜间报告可能包含您入睡的日期。
2. 对于 AirSense 11 设备，请打开 <strong>设置 → 连接与活动</strong>。将 <strong>最后联系</strong> 与 <strong>最后同步</strong> 进行比较。仅仅最近的连接并不意味着已保存了新的报告。请在 <strong>最近活动</strong> 中查找 <strong>AirSense个节省的夜晚</strong>。
3. 当机器处于空闲状态且在附近时，打开 <strong>设置 → 设备 → AirSense 11</strong>。如果需要，请重新连接，点击 <strong>读取最近 14 天</strong>，查看日期，然后点击 <strong>保存夜间数据</strong>。
4. 如果您的 CPAP 设备在 iPhone 上可以正常工作，但在 iPad 上无法使用，请同时打开 iPhone 和 iPad 上的应用程序，然后在 <strong>设置 → 同步iPhone和iPad</strong> 中点击 <strong>立即同步</strong>。 请保持设备与 iPhone 的连接。

对于其他型号的机器，请参考[检查导入方式](Machines.md#getting-data-in)。如果夜间数据仍然缺失，请尝试[发送反馈](Privacy.md#help-and-feedback)，并附上您尝试过的操作。请勿在报告中包含个人信息和睡眠结果。在发送报告之前，请仔细检查所有日志。要接收电子邮件回复，请启用<strong>我想要一个电子邮件回复</strong>，并发送纯文本消息。

<a name="appointment-report"></a>

## 预约报告

<img src="Images/appointment.png" width="384" alt="选择“30天”选项，并设置结束日期。点击“报告”，然后选择“分享PDF”。">

1. 如果您有多个设备，请打开 <strong>设置 → 设备</strong>。您可以选择一个设备，或者选择 <strong>所有设备</strong> 以查看合并的历史记录。
2. 打开 <strong>历史记录</strong>，选择 <strong>30d</strong>，然后点击 <strong>结束</strong> 以选择最近的日期。
3. 除了<strong>已记录的夜间</strong>，点击<strong>报告</strong>。检查<strong>从</strong>、<strong>经过</strong>以及已记录的睡眠天数。30天的范围可能包含间隔。
4. 点击 <strong>共享 PDF</strong>，然后选择 <strong>保存到文件中</strong> 或一个可信任的接收者。

第一页显示平均值、使用情况以及事件图表。 随后的页面显示每个单独的日期，并在部分睡眠夜旁边显示星号。 该PDF文件包含个人信息。 这是一个独立的总结报告。 如果您需要正式的合规性报告，请确认接收方接受的格式。

**历史记录 → 报告 → 将所有设备合并到同一份 PDF** 包括所有设备名称、使用时长和缺失的日期。如果记录重叠或缺少起止时间，则采用最长的记录。 没有记录与记录为零不同。

<a name="backup-and-restore"></a>

## 备份与恢复

<img src="Images/backup.png" width="384" alt="备份选定的报告：将报告以 JSON 格式保存到文件。 恢复：从文件导入。 请将文件保存在私有位置。">

1. 如果您有多个设备，请在“<strong>设置 → 设备</strong>”下选择其中一个。请分别为每个设备进行备份，以便保留重叠日期的原始数据。
2. 打开 <strong>设置 → 报告与文件 → 导出与分享 → 选择报告 · JSON</strong>。选择 <strong>保存到文件中</strong>，以及一个您控制的私有位置。对于每台机器，重复此操作，并使用不同的文件名。
3. 在新设备上，选择 <strong>从“文件”导入</strong>。 检查日期和目标设备。 如果您看到 <strong>将本次数据发送到我的智能家居</strong>，请将其关闭以保持恢复过程的私密性。 依次点击 <strong>保存夜间数据</strong> 来处理每个文件。
4. 在删除任何数据之前，请务必将旧设备上的最早和最晚日期与新设备进行比较。请在新设备上分别设置连接、提醒和共享功能。

请将这些文件保密。导出的文件未加密。一个 CSV 文件包含每日总计数据，一个 PDF 文件用于阅读。使用 JSON 文件来恢复详细报告。

---

<p align="center">
  <a href="../../../Guides/Daily.md">English</a>&nbsp; <a href="../../bg/Guides/Daily.md">Български</a>&nbsp; <a href="../../de/Guides/Daily.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Daily.md">Español</a>&nbsp; <a href="../../fr/Guides/Daily.md">Français</a>&nbsp; <a href="../../it/Guides/Daily.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Daily.md">日本語</a><br>
  <a href="../../ko/Guides/Daily.md">한국어</a>&nbsp; <a href="../../pt/Guides/Daily.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Daily.md">Русский</a>&nbsp; <a href="../../fi/Guides/Daily.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Daily.md">Українська</a>&nbsp; <strong>简体中文</strong>
</p>
