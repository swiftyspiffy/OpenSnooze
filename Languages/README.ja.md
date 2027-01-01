<p align="center">
  <a href="../LICENSE"><img alt="MIT ライセンス" src="https://img.shields.io/badge/License-MIT-13796B?style=for-the-badge"></a>
  <img alt="13言語に対応" src="https://img.shields.io/badge/Languages-13-5953A6?style=for-the-badge">
</p>

<h1 align="center">
  <a href="https://opensnooze.app/"><img src="../Art/Mark.svg" width="108" alt="OpenSnooze 公式サイト"></a><br>
  OpenSnooze
</h1>

<p align="center"><strong>iPhone、iPad、Apple Watch で使える無料のオープンソース CPAP 記録アプリ。</strong></p>

<p align="center">
  <a href="../Art/Overview.png"><img src="../Art/Overview.png" width="100%" alt="OpenSnooze のサンプルデータ。iPad にはカレンダーと一晩のレポート、2台の iPhone には30日間の使用状況と一晩の測定値のグラフが表示されています。"></a>
</p>

<p align="center">
  <a href="../README.md">English</a>&nbsp; <a href="README.bg.md">Български</a>&nbsp; <a href="README.de.md">Deutsch</a>&nbsp; <a href="README.es.md">Español</a>&nbsp; <a href="README.fr.md">Français</a>&nbsp; <a href="README.it.md">Italiano</a>&nbsp; <a href="README.ja.md"><strong>日本語</strong></a><br>
  <a href="README.ko.md">한국어</a>&nbsp; <a href="README.pt.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="README.ru.md">Русский</a>&nbsp; <a href="README.fi.md">Suomi</a>&nbsp; <a href="README.uk.md">Українська</a>&nbsp; <a href="README.zh-Hans.md">简体中文</a>
</p>

<p align="center">
  <a href="https://opensnooze.app/sample">記録例</a> ·
  <a href="ja/COMPATIBILITY.md">対応機器</a> ·
  <a href="ja/SUPPORT.md">サポート</a> ·
  <a href="ja/PRIVACY.md">プライバシー</a>
</p>

自宅用と旅行用の CPAP 機器のレポートをまとめて管理できます。昨夜の測定値を普段の範囲と比較したり、朝に結果の通知を受け取ったり、使用終了時にブラインドが自動で開くよう設定したりできます。

**アカウントは不要です。** 初期設定ではレポートはお使いの端末に保存されます。同期や共有の対象はご自身で選べます。

OpenSnooze は ResMed や Transcend とは独立したコミュニティプロジェクトです。CPAP 機器の製造は行っていません。このアプリはレポートの閲覧用で、治療設定の変更や医療上の助言は行いません。

## ✅ 動作環境

- **iPhone または iPad**（iOS 18 以降または iPadOS 18 以降）。Apple Watch 版を使う場合は、watchOS 11 以降とペアリング済みの iPhone が必要です。
- **対応機器またはレポート**。お手元にない場合も、最初の画面で「**サンプルデータを見る**」を選ぶとアプリを試せます。

## 🚀 主な機能

| | 機能 |
| :---: | --- |
| 📡 | **AirSense 11** に Bluetooth で接続できます。**Transcend Micro** の記録は使用後に読み取れます。 [DreamStation 2](ja/Guides/Machines.md#dreamstation-2) (実験的なBluetooth接続) |
| 📥 | **myAir** のレポート、**AirMini** のダッシュボードのスクリーンショット、**HMS-CPAP** のデータを取り込めます。 |
| 🌙 | 使用時間、マスクの密着度、1時間あたりのイベント数、マスクを外した回数がスコアにどう反映されたかを確認できます。 |
| 📈 | 1年間の推移を確認し、使用時間帯と Apple の**ヘルスケア**に記録された睡眠ステージを比較できます。 |
| 🛏️ | ベッドサイドの時計は、明るさや表示する測定項目を変更できます。 |
| 🔔 | 朝のまとめ、週ごとのレポート、消耗品の交換時期を知らせる通知を設定できます。 |
| 🏠 | **Home Assistant**、**Node-RED**、**n8n**、**MQTT** ブローカーへのイベント送信を機器ごとに設定できます。 |
| ⌚ | **Apple Watch** やウィジェットで結果を確認したり、**Siri** に尋ねたりできます。 |
| 🔄 | 近くにある iPhone と iPad の間でレポートを直接同期できます。 |
| 📄 | 受診用の PDF 作成、測定値の CSV 出力、レポートの JSON バックアップに対応しています。 |

## 📚 使い方

**[ガイドを読む →](ja/Guides/README.md)**

アプリの「**設定 → 使い方**」で手順を確認できます。こちらには図解、トラブルの解決方法、ビルド手順もあります。

## ⚖️ ライセンス

OpenSnooze 独自のコードには [MIT ライセンス](../LICENSE) が適用されます。外部のライブラリとフォントにはそれぞれの利用条件が適用されます。このライセンスは、商標、ロゴ、開発者の写真、Apple のシンボルやデバイス画像に関する権利を付与するものではありません。

[AirSense & BigInt](../App/AirSenseNotices.txt) · [MQTT & Promise](../App/MQTTNotices.txt) · [Manrope](../App/ManropeLicense.txt) · [AirMini](../AirMiniDevelopment/AirMiniNotices.txt) · [DreamStation 2](../App/DreamStationNotices.txt)
