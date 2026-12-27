# OpenSnooze 支持

<p align="center">
  <a href="../../SUPPORT.md">English</a>&nbsp; <a href="../bg/SUPPORT.md">Български</a>&nbsp; <a href="../de/SUPPORT.md">Deutsch</a>&nbsp; <a href="../es/SUPPORT.md">Español</a>&nbsp; <a href="../fr/SUPPORT.md">Français</a>&nbsp; <a href="../it/SUPPORT.md">Italiano</a>&nbsp; <a href="../ja/SUPPORT.md">日本語</a><br>
  <a href="../ko/SUPPORT.md">한국어</a>&nbsp; <a href="../pt/SUPPORT.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../ru/SUPPORT.md">Русский</a>&nbsp; <a href="../fi/SUPPORT.md">Suomi</a>&nbsp; <a href="../uk/SUPPORT.md">Українська</a>&nbsp; <strong>简体中文</strong>
</p>

[OpenSnooze](../README.zh-Hans.md) · [兼容性](COMPATIBILITY.md) · [使用指南](Guides/README.md) · [隐私政策](PRIVACY.md)

如需在应用程序中获得分步指导，请打开 <strong>设置 → 使用指南</strong>。 如果您仍在欢迎界面，请点击 <strong>帮助与反馈</strong>。

## 查找缺失的夜间记录

1. 打开 <strong>设置 → 设备 → 显示以下设备的夜间记录</strong>，然后选择 <strong>所有设备</strong>。
2. 请检查您入睡的日期以及您醒来的日期。如果治疗持续到中午之后，可能会在较早的日期下显示为一个治疗周期。
3. 对于 AirSense 11 设备，请等待治疗停止。打开 <strong>设置 → 设备 → AirSense 11</strong>，点击 <strong>读取最近 14 天</strong>，查看日期，然后点击 <strong>保存夜间数据</strong>。

[检查上次成功保存的时间](Guides/Daily.md#missing-night) · [设置自动保存](Guides/Machines.md#airsense-11-pairing) · [同步 iPhone 和 iPad](Guides/Devices.md#sync-iphone--ipad)

## 连接设备

- <strong>AirSense 11.</strong> 点击 <strong>查找我的 AirSense</strong>，然后选择您的机器。配对操作可以替换现有的蓝牙连接。如果您决定进行切换，请输入机器上的所有四个数字，包括任何前导零。[配对帮助](Guides/Machines.md#airsense-11-pairing)
- <strong>Transcend Micro.</strong> 治疗结束后，关闭 MySleepDash 应用，并保持机器连接电源。绿色表示已连接其他设备。如果指示灯呈白色，请短暂按下蓝牙按钮。当指示灯变为蓝色时，点击 <strong>查找我的 Micro</strong>。[检查连接选项](COMPATIBILITY.md#transcend-micro)
- <strong>AirMini.</strong> 首先，请与 AirMini 应用程序同步。在主界面上选择一个日期，截取一张包含分数以及所有四行数据的屏幕截图，然后在 OpenSnooze 中选择 <strong>AirMini</strong>。[查看并保存一个夜晚的睡眠数据](Guides/Machines.md#airmini)
- <strong>HMS-CPAP 或 CpapDash。</strong> 请使用带有您设备信任的证书的直接 HTTPS 服务器地址。 无法使用重定向或 Home Assistant 入口链接。 [导入说明](Guides/Machines.md#getting-data-in)

## 导入 myAir 报告

<a name="myair-account-zip"></a>

### myAir 账户 ZIP 压缩包

从 myAir 应用请求您的账户数据副本。将原始 ZIP 文件保存到“文件”中，并保持压缩状态。在 OpenSnooze 中，选择 <strong>设置 → 报告与文件 → 从“文件”导入</strong>，选择 ZIP 文件并查看日期。如果存档已损坏或受密码保护，请重新请求导出。

<a name="myair-sleep-therapy-pdf"></a>

### myAir 睡眠治疗 PDF 报告

在浏览器中，登录 myAir 账号，然后打开 <strong>资料库 → 睡眠治疗报告</strong>。将原始的英文单页 PDF 文件保存到“文件”中。在 OpenSnooze 中，选择 <strong>从“文件”导入</strong>。扫描件、屏幕截图、重新打印的副本以及受保护的 PDF 文件无法使用。

<strong>选择到错误的文件了吗？</strong> 在关闭应用程序或更改已保存的机器记录之前，请务必使用 <strong>设置 → 报告与文件 → 撤销上次导入</strong>。[查看每个格式包含的内容](COMPATIBILITY.md#which-files-can-i-open)

## 获取关于某个功能的帮助

- [了解夜间睡眠评分和图表](Guides/Nights.md)
- [选择早晨通知中显示的数据](Guides/Daily.md#morning-notification)
- [连接 Home Assistant](Guides/HomeAssistant.md#connect-once) 或 [解决因未按计划执行而出现的问题](Guides/HomeAssistant.md#trace-a-missed-routine)
- [检查当 Home Assistant 启动时，Tailscale 设置是否正确，但同时确认没有缺少任何更新](Guides/HomeAssistant.md#when-home-assistant-opens-but-updates-are-missing)
- [更改应用程序的语言，或调整文本以使其更易于阅读](Guides/Devices.md#appearance)
- [备份或恢复我的报告](Guides/Daily.md#backup-and-restore)
- [控制共享功能，并删除已保存的数据](PRIVACY.md#your-reports-and-devices)

## 联系开发者

在出现错误后，请选择 <strong>帮助与反馈 → 发送反馈</strong> 或点击 <strong>报告问题</strong>。请提供您的应用程序版本、您尝试的操作以及发生的情况。您也可以使用 [反馈表单](https://opensnooze.app/feedback) 或发送电子邮件至 [swiftyspiffy@gmail.com](mailto:swiftyspiffy@gmail.com)。

<strong>请保护个人信息，确保其隐私。</strong> 请不要在应用中包含健康数据、报告、序列号、密码、配对码以及 webhook 地址。请避免在公共 GitHub 问题中发布日志或截图。

无论是否请求邮件回复，您都可以附上技术详情、日志、截屏和视频。如果请求回复，您的邮箱地址会与所有选定内容一同保存。最多可添加 10 个附件，其中最多可有 2 个视频，每个视频最长 15 秒。请检查画面和声音中是否包含隐私信息。[可选日志](Guides/Privacy.md#help-and-feedback) [反馈的处理方式](PRIVACY.md#diagnostics-and-feedback)
