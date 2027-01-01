<p align="center">
  <a href="../LICENSE"><img alt="MIT 许可证" src="https://img.shields.io/badge/License-MIT-13796B?style=for-the-badge"></a>
  <img alt="支持 13 种语言" src="https://img.shields.io/badge/Languages-13-5953A6?style=for-the-badge">
</p>

<h1 align="center">
  <a href="https://opensnooze.app/"><img src="../Art/Mark.svg" width="108" alt="OpenSnooze 网站"></a><br>
  OpenSnooze
</h1>

<p align="center"><strong>一款免费开源的 CPAP 记录应用，支持 iPhone、iPad 和 Apple Watch。</strong></p>

<p align="center">
  <a href="../Art/Overview.png"><img src="../Art/Overview.png" width="100%" alt="OpenSnooze 示例数据。iPad 显示日历和单晚报告，两部 iPhone 分别显示 30 天的使用记录和整晚的监测曲线。"></a>
</p>

<p align="center">
  <a href="../README.md">English</a>&nbsp; <a href="README.bg.md">Български</a>&nbsp; <a href="README.de.md">Deutsch</a>&nbsp; <a href="README.es.md">Español</a>&nbsp; <a href="README.fr.md">Français</a>&nbsp; <a href="README.it.md">Italiano</a>&nbsp; <a href="README.ja.md">日本語</a><br>
  <a href="README.ko.md">한국어</a>&nbsp; <a href="README.pt.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="README.ru.md">Русский</a>&nbsp; <a href="README.fi.md">Suomi</a>&nbsp; <a href="README.uk.md">Українська</a>&nbsp; <a href="README.zh-Hans.md"><strong>简体中文</strong></a>
</p>

<p align="center">
  <a href="https://opensnooze.app/sample">单晚示例</a> ·
  <a href="zh-Hans/COMPATIBILITY.md">兼容性</a> ·
  <a href="zh-Hans/SUPPORT.md">支持</a> ·
  <a href="zh-Hans/PRIVACY.md">隐私政策</a>
</p>

在同一处查看家用和旅行用呼吸机的报告。你可以把昨晚的数据与平时的范围作比较，早晨收到摘要，或设置在治疗结束时自动打开窗帘。

**无需注册。** 报告默认保存在你的设备上。你可以自行选择要同步或分享的内容。

OpenSnooze 是独立的社区项目，与 ResMed 和 Transcend 没有关联。我们不生产 CPAP 呼吸机。本应用用于读取报告，不会更改治疗设置，也不提供医疗建议。

## ✅ 使用要求

- **iPhone 或 iPad**，系统版本为 iOS 18、iPadOS 18 或更高版本。如需使用 Apple Watch 版，还需要 watchOS 11 或更高版本以及已配对的 iPhone。
- **兼容的呼吸机或报告**。如果暂时没有，可以在欢迎页面选择“**查看示例数据**”来体验应用。

## 🚀 主要功能

| | 功能 |
| :---: | --- |
| 📡 | 通过蓝牙连接 **AirSense 11**，或在治疗结束后读取 **Transcend Micro** 的数据。 [DreamStation 2](zh-Hans/Guides/Machines.md#dreamstation-2) (实验性蓝牙连接) |
| 📥 | 导入 **myAir** 报告、**AirMini** 仪表板截图或 **HMS-CPAP** 数据。 |
| 🌙 | 查看使用时长、面罩密封性、每小时事件数和摘下面罩的次数对评分的影响。 |
| 📈 | 查看一年来的变化趋势，将治疗时段与 Apple 的“**健康**”应用中的睡眠阶段进行对比。 |
| 🛏️ | 自定义低亮度床头时钟，选择治疗期间要显示的数据。 |
| 🔔 | 设置早晨摘要、每周回顾和耗材更换提醒的发送时间。 |
| 🏠 | 按呼吸机选择要发送到 **Home Assistant**、**Node-RED**、**n8n** 或 **MQTT** 代理服务器的事件。 |
| ⌚ | 在 **Apple Watch** 或小组件上查看结果，也可以询问 **Siri**。 |
| 🔄 | 在相邻的 iPhone 和 iPad 之间直接同步报告。 |
| 📄 | 生成就诊用的 PDF 文件，将测量数据导出为 CSV，或以 JSON 格式备份报告。 |

## 📚 使用指南

**[浏览所有指南 →](zh-Hans/Guides/README.md)**

在应用中打开“**设置 → 使用指南**”即可逐步操作。这里还提供图解、故障排查方法和应用构建说明。

## ⚖️ 许可证

OpenSnooze 的原创代码采用 [MIT 许可证](../LICENSE)。第三方库和字体遵循各自的许可条款。本许可证不授予与商标、标志、开发者照片、Apple 符号或设备图片有关的任何权利。

[AirSense & BigInt](../App/AirSenseNotices.txt) · [MQTT & Promise](../App/MQTTNotices.txt) · [Manrope](../App/ManropeLicense.txt) · [AirMini](../AirMiniDevelopment/AirMiniNotices.txt) · [DreamStation 2](../App/DreamStationNotices.txt)
