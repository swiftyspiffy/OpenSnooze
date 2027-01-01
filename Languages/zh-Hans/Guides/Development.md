# 开发

[全部指南](README.md) · [构建和测试](#build-and-test) · [翻译](#translating-the-app) · [AirMini](#checking-airmini-bluetooth-compatibility) · [客户端 API](#client-api) · [检查清单](Review.md)

<a name="build-and-test"></a>

## 构建和测试

在 Xcode 中打开 OpenSnooze.xcodeproj。 该应用程序使用 HealthKit。 iOS 应用程序和扩展程序使用 group.com.swiftyspiffy.OpenSnooze。 嵌入的手表应用程序的 bundle ID 为 com.swiftyspiffy.OpenSnooze.watchkitapp，并且需要自己的签名配置文件才能进行分发。 XcodeGen 会在文件列表或构建设置发生更改时，从 project.yml 重新生成项目。 只有合成数据应该存储在这个仓库中。

英文指南的配图使用与应用相同的 SwiftUI 视图。修改示例后，请在 Mac 上运行 [RenderExamples.swift](../../../Guides/RenderExamples.swift) 中的命令，并提交更新后的图片。

```sh
swift test
xcodebuild -project OpenSnooze.xcodeproj -scheme OpenSnooze -configuration Debug -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
xcodebuild -project OpenSnooze.xcodeproj -scheme OpenSnooze -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

我们对 AirSense 蓝牙协议和摘要解码器进行了修改，参考了 Marcelo Oliveira de Araujo 的 MIT 许可版本 [hass-resmed-airsense 项目](https://github.com/maroliar/hass-resmed-airsense/tree/01dae572e9fe0732905e11427fed826266f91354)。 OpenSnooze Swift 的实现使用了 BigInt 6.0.1、CryptoKit、CommonCrypto 和 Security。 详情请参见 [第三方通知](../../../App/AirSenseNotices.txt)。 测试使用了合成数据对、加密帧、会话更改、恢复的监控状态以及摘要片段。 绝对不要提交真实的配对信息或治疗数据。

我们使用 Swift 语言编写了 Transcend Micro 阅读器，参考了 [sjbowden 的公开协议说明](https://github.com/sjbowden/transcend-mini-CPAP/blob/main/PROTOCOL.md)。 此外，这些蓝牙阅读器均不使用任何厂商提供的 SDK。

数据层已在本地的 HMS-CPAP 9.1.1 实例上进行了测试，该实例使用了模拟数据。此外，还测试了 myAir 账户的 ZIP 文件、PDF 报告和 JSON 报告，以及 Transcend Micro 的数据。直接蓝牙读取、HealthKit 集成、小部件刷新和通知推送需要在已授权的设备上进行测试。

<a name="translating-the-app"></a>

## 翻译应用程序

该应用程序、手表应用程序和插件共享 [Localizable.xcstrings](../../../Localization/Localizable.xcstrings)。 iOS 应用程序还使用 [InfoPlist.xcstrings](../../../Localization/InfoPlist.xcstrings) 来显示权限提示，以及 [AppShortcuts.xcstrings](../../../Localization/AppShortcuts.xcstrings) 来支持 Siri 语音指令。

使用 SwiftUI 字符串字面量或 `String(localized:)` 来完整表达短语。保持标识符、导出字段和事件名称的稳定性。对于从存储值派生的标签，添加手动条目，并在显示时使用 `localizedTitle` 或 `localizedLabel`。在翻译“泄漏 (leak)”、“压力 (pressure)”和“会话 (session)”等术语之前，请检查上下文。最初的翻译是机器辅助的，需要母语人士进行审查。

使用 Xcode 构建项目以提取新的字符串。 从项目根目录使用 Python 3.9 或更高版本运行这些检查。

```sh
python3 tools/localization/validate_catalog.py
python3 -m unittest discover -s tools/localization
```

为了检查编译器提取的字符串以及所有三个构建包中的翻译，请在上面的“调试模拟器构建”中添加“`-derivedDataPath build`”，然后运行。

```sh
python3 tools/localization/validate_catalog.py \
    --stringsdata-root build/Build/Intermediates.noindex/OpenSnooze.build \
    --app build/Build/Products/Debug-iphonesimulator/OpenSnooze.app
```

一个可选的开发者工具列出了未翻译的界面字符串，可以在 `python3 tools/localization/translate_catalog.py` 中查看。 使用本地的 Ollama 实例运行 `translategemma:12b`，然后将 `--language es --write` 添加到草稿中，以补全缺失的西班牙语文本。 在 Xcode 中审查草稿，然后再标记为已翻译。 请分别处理复数形式、权限提示和 Siri 语音。 该应用仅使用内置的翻译文件。

<a name="checking-airmini-bluetooth-compatibility"></a>

## 检查 AirMini 的蓝牙兼容性

仅在调试版本中，选择 <strong>设置 → 设备 → AirMini → 检查Bluetooth的兼容性</strong>。 应用商店版本提供截图、用户手册和文件导入功能。 此可选功能使用 Core Bluetooth 技术。 它无法导入睡眠数据。

1. 在治疗结束后，请保持 AirMini 设备处于开启状态。请在设置中保持现有的蓝牙连接。如果未连接，请按下 AirMini 设备的蓝牙按钮，并寻找闪烁的蓝色指示灯。
2. 点击 <strong>找到我的AirMini</strong>。仅选择您认识的设备。如果设备名称有六位数字，请将其与序列号的末尾进行比较。 其他 ResMed 品牌的设备也可能出现。 取消任何意外的配对提示。
3. OpenSnooze 会列出 iOS 可见的各项服务和特性，然后关闭自身的连接。它不会发送任何设备指令，也不会读取特性值或订阅更新。<strong>查看技术细节</strong> 预览了可以通过 <strong>分享检查结果</strong> 获取的精确文本。分享是可选的。报告包含发现方法、服务和特性的 UUID 以及属性。报告中省略了名称、设备标识符、广告信息和睡眠数据。

[AirMini 用户手册，第 27-28 页](https://document.resmed.com/en-us/documents/products/machine/airmini/user-guide/airmini_user-guide_amer_eng.pdf#page=27) 列出了 BT121 设备的无线电和 GATT 信息。[苹果公司支持通过经典蓝牙（Classic）以及低功耗蓝牙（LE）进行GATT协议的通信](https://developer.apple.com/videos/play/wwdc2019/901/)。已知 [AirMini 设备的配置和使用方法](https://github.com/ananthb/airsupply/blob/main/docs/protocol.md) 使用串行蓝牙或 iAP2 技术来传输治疗数据。目前尚未有经过验证的将 GATT 特性映射到治疗记录的方法。

此检查会查找与所选服务相匹配的附近广告和系统连接。[FD56](https://www.bluetooth.com/wp-content/uploads/Files/Specification/HTML/Assigned_Numbers/out/en/index-en.html) 标识了 ResMed。 [1A700001](https://github.com/plusmalias/rfwatch/blob/60abc7f6fcdc7b0f0e523eefb97a1b124aaf049c/core/src/main/resources/devices/uuid128.tsv#L125) 是一个未经验证的社区提示。两者都没有标识特定的型号。 如果某个非标准服务同时包含写入和通知/指示功能，则需要进行调查，但无法确定协议兼容性。 负面检查结果无法确定，因为 iOS 可以过滤服务，并且检查会跳过未识别的设备名称。

## AirMini 蓝牙开发版本

标准项目不包含 AirMini 附件协议及其 SDK 依赖项。对于本地硬件测试，请生成单独的项目，使用 `xcodegen generate --spec project-airmini.yml` 中的方法，并在 OpenSnoozeAirMini.xcodeproj 中选择“OpenSnooze”方案，并选择“调试”模式。使用标准项目进行 TestFlight 和 App Store 分发。 [苹果公司的外部配件文档](https://developer.apple.com/documentation/externalaccessory) 解释了制造商授权。在分发附件支持之前，请确认 ResMed 的 MFi 认证，并查看加密声明。

该开发项目使用了 [AirMiniKit](https://github.com/psychoticbeef/AirMiniKit) 0.1.0 和 [libairmini](https://github.com/psychoticbeef/libairmini)，并通过 iOS 外部配件以及 com.resmed.rpc 进行连接。请参考 [许可协议](../../../AirMiniDevelopment/AirMiniNotices.txt)。 OpenSnooze 直接使用传输层和设备包装器。当可用的稳定配件标识符时，它会将重连密钥保存在本地密钥链中。它不会持久保存四位数的密钥或原始消息。

使用完毕后，关闭 AirMini 应用程序，打开 <strong>AirMini → 通过蓝牙进行读取</strong>，按下设备的蓝牙按钮，然后在 iOS 设备上选择该设备。首次连接时，输入设备背面上的四位数字 ([ResMed iOS 用户指南](https://document.resmed.com/documents/products/machine/airmini/patient-ehelp/airmini_patient-ehelp-ios_row_eng.pdf#page=8))。保持屏幕常亮。 OpenSnooze 会请求最多 30 天的面罩事件、呼吸事件、一分钟的压力和漏气数据。它会在查看数据前关闭连接，并会丢弃中断的传输。该应用程序不会暴露任何治疗控制选项。

<a name="client-api"></a>

## 客户端 API

只有使用 OpenSnooze 官方团队和应用包标识符创建的发布归档才能使用生产环境的 API。在开发版本、模拟器及使用自有签名设置的分支中，匿名计数始终关闭，反馈只能预览。请使用 `SupportTests.swift` 中的测试传输代码在本地验证提交行为。

该服务独立维护，地址为 opensnooze.app。所有请求均使用 HTTPS 协议传输 JSON 数据，不使用 Cookie、凭据、持久客户端标识符或重定向。成功的响应必须是 HTTP 204 或带有 `{"accepted":true}` 的 2xx 响应。其他类型的响应，包括 HTML，均未确认。如果收到 413 错误，表示发送者需要缩短报告或删除图像。

| POST 接口 | 身体 |
| --- | --- |
| `https://opensnooze.app/api/metrics` | `version`、`build` 和 `counts` 具有非零总数，分别对应于 `launches`、`samplesOpened`、`importsSaved` 和 `errors`。此外，还定义了 `AppCount` 中描述的 17 个屏幕类别和 11 个问题类别。计数数据在内存中批量处理，最多持续一分钟，并在应用程序进入后台时刷新。失败的批次数据将被丢弃。 |
| `https://opensnooze.app/api/feedback` | `category` (问题、想法、问题或其他) 以及 `message`。 已知问题可以直接发送，无需输入。 对于回复，请仅添加 `email`。 如果没有电子邮件，则可选字段包括：`context` (屏幕、问题)，`app` (版本、构建、系统)，`recentScreens`，`developerLogs` (最多 2000 步，已审查)，`logs` (已审查的诊断事件，包含经过时间、已修复的标签、目标类型、HTTP 状态、网络错误代码和重试延迟)，以及 `screenshotJPEG` (Base64 编码，长边最多 1600 像素，编码前最多 3 MB)。 |

该服务使用内存中的网络地址进行流量控制。它仅保留每日使用总计数据，保存365天，并按版本和构建进行分组，适用于最初的四个计数器。对于每个新的类别，则跨所有构建进行统计。反馈信息是独立的，并在90天后过期。在发布前，请务必检查应用程序隐私声明，以确保其与上述流程相符。捆绑的隐私声明文件记录了应用程序对用户偏好的使用情况。测试使用注入的传输方式和模拟数据。

[全部指南](README.md)

---

<p align="center">
  <a href="../../../Guides/Development.md">English</a>&nbsp; <a href="../../bg/Guides/Development.md">Български</a>&nbsp; <a href="../../de/Guides/Development.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Development.md">Español</a>&nbsp; <a href="../../fr/Guides/Development.md">Français</a>&nbsp; <a href="../../it/Guides/Development.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Development.md">日本語</a><br>
  <a href="../../ko/Guides/Development.md">한국어</a>&nbsp; <a href="../../pt/Guides/Development.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Development.md">Русский</a>&nbsp; <a href="../../fi/Guides/Development.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Development.md">Українська</a>&nbsp; <strong>简体中文</strong>
</p>
