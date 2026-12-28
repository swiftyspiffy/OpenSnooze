# OpenSnooze の対応機器とファイル

<p align="center">
  <a href="../../COMPATIBILITY.md">English</a>&nbsp; <a href="../bg/COMPATIBILITY.md">Български</a>&nbsp; <a href="../de/COMPATIBILITY.md">Deutsch</a>&nbsp; <a href="../es/COMPATIBILITY.md">Español</a>&nbsp; <a href="../fr/COMPATIBILITY.md">Français</a>&nbsp; <a href="../it/COMPATIBILITY.md">Italiano</a>&nbsp; <strong>日本語</strong><br>
  <a href="../ko/COMPATIBILITY.md">한국어</a>&nbsp; <a href="../pt/COMPATIBILITY.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../ru/COMPATIBILITY.md">Русский</a>&nbsp; <a href="../fi/COMPATIBILITY.md">Suomi</a>&nbsp; <a href="../uk/COMPATIBILITY.md">Українська</a>&nbsp; <a href="../zh-Hans/COMPATIBILITY.md">简体中文</a>
</p>

[OpenSnooze](../README.ja.md) · [使い方](Guides/README.md) · [サポート](SUPPORT.md) · [プライバシー](PRIVACY.md)

このアプリを使用するには、iOSまたはiPadOS 18以降を搭載したiPhoneまたはiPadが必要です。オプションのApple Watchアプリを使用するには、ペアリングされたiPhoneとwatchOS 11以降が必要です。デバイスがない状態でアプリを試したい場合は、ウェルカム画面で<strong>サンプルデータを見る</strong>を選択してください。

## どの機種が利用できますか？

### ResMed AirSense 11

[Bluetoothで接続します](Guides/Machines.md#airsense-11-pairing) 最大14日間までのデータを閲覧したり、新しいデータを自動的に保存したりできます。接続中は、リアルタイムでのデータ更新が可能です。

<strong>すでにmyAirまたはHome AssistantをBluetooth経由で使用されていますか？</strong> AirSense 11とOpenSnoozeを連携すると、既存の接続が置き換わる可能性があります。スキャン機能のみを使用しても、接続状態は変わりません。連携を維持するには、ファイルをインポートするか、既存のHMS-CPAPサーバーを使用してください。

AirSense 11 の概要には、利用状況、マスクの交換間隔、圧力、漏れ、および利用可能な場合は、1時間あたりのイベント数などが含まれます。OpenSnooze は、これらのデータから [スコアを推定する](Guides/Nights.md#opensnooze-estimate) を行うことができます。 今後のセッション中にグラフを収集するには、<strong>リアルタイム測定値</strong> と <strong>夜間グラフを保存</strong> を有効にしてください。

### Philips DreamStation 2

[実験的なBluetooth接続](Guides/Machines.md#dreamstation-2) · iPhone、iPad、Mac で終了したセッションを読み込めます。試験的な機能で、リアルタイムのデータは表示されません。 ペアリングすると、DreamMapperや他の機器との接続が変更される場合があります。ペアリングせずに検索することもできます。

セッションの概要が必要です。詳細がなくても読み込めます。未対応の使用状況記録があると読み取りを停止します。

### Transcend Micro

[Bluetooth経由で、完了したセッションのデータを確認できます](Guides/Machines.md#getting-data-in) 治療後。お使いの機器のファームウェアによって、利用可能なデータが変わります。ライブセッションの更新は利用できません。

### ResMed AirMini

Bluetooth で受信した1分間隔の漏れの測定値は L/s から L/min に変換します。同じ夜の元のレポートと比較してください。単位表記のない JSON ファイルは引き続き L/min として扱います。

[使用ログを読み込む](Guides/Machines.md#experimental-usage-log) ファイルにはシリアル番号が含まれる場合があります。端末上で最大30日分を読み取ります。テストには模擬データのみを使用しています。

[英語のダッシュボード画面のスクリーンショットをインポートします](Guides/Machines.md#airmini) で、値を手動で入力するか、airmini-sync の JSON ファイルを使用してください。 iPhoneとiPadでは、iOSがアクセスを許可した場合、治療後にAirMiniからBluetoothで記録を読み込む試験機能を利用できます。リアルタイムのデータには対応していません。

### HMS-CPAP および CpapDash

[HTTPS経由でサーバーに接続します](Guides/Machines.md#getting-data-in) 最大365日分のデイリーサマリーと、90夜分の詳細データを確認できます。ライブアップデート機能は、<strong>このセッションを見る</strong> が起動しており、画面がアクティブな状態でのみ利用可能です。

<a name="which-files-can-i-open"></a>

## どの種類のファイルを開くことができますか？

ウェルカム画面の<strong>「ファイル」から読み込む</strong>または<strong>設定 → レポートとファイル</strong>の項目から選択してください。保存する前に、日付と接続先の機器を確認してください。

- <strong>[myAir アカウントの ZIP ファイル](SUPPORT.md#myair-account-zip)</strong> には、毎晩のサマリー、スコア、マスクの使用回数、達成状況、および利用可能なリーク率や呼吸イベント発生率が表示されます。ただし、個々のイベントが発生した時刻の情報は含まれていません。
- <strong>[myAir の睡眠治療レポート（PDF）](SUPPORT.md#myair-sleep-therapy-pdf)</strong> には、印刷された概要が含まれています。OpenSnoozeは、グラフから、最大365日間の使用状況と、1時間あたり30日分のイベントデータを推定します。オリジナルの1ページの英語PDFをご利用ください。
- <strong>[myAir JSON](Guides/Machines.md#getting-data-in)</strong> 互換性のあるバージョン1のレポート形式で、毎晩のデータを取り込みます。
- <strong>[AirMini JSON](Guides/Machines.md#airmini)</strong> airmini-sync `sleep_data.json` ファイルには、セッション時間、呼吸イベント、圧力、および漏れに関する情報が含まれる場合があります。
- <strong>[OpenSnooze の JSON または CSV](Guides/Daily.md#backup-and-restore)</strong> 保存されたレポートを復元し、JSONファイルから詳細情報、またはCSVファイルから日ごとの集計データを読み込みます。アポイントメントのPDFファイルは、共有用です。

## 他にどのような機器と接続できますか？

- [Apple Health](Guides/Daily.md#sleep-stages) 保存された睡眠データに対して、睡眠段階を付加します。ただし、この機能だけでCPAPレポートを作成することはできません。
- [近い同期](Guides/Devices.md#sync-iphone--ipad) iPhoneとiPadで、同じCPAP機器に接続しなくても、保存されたレポートを共有することができます。
- [Home Assistant](Guides/HomeAssistant.md)、[MQTT、Node-RED、およびn8n](Guides/Workflows.md) は、選択されたデータやイベントを受信できます。ライブイベントは、ライブ配信が必要です。配信には遅延が発生したり、配信が途絶えたりする場合があります。

他の機種やファイル形式については、ウェルカム画面にある<strong>対応機器</strong>または<strong>対応アプリとファイル</strong>の項目をタップし、<strong>リクエスト</strong>を選択してください。機種ごとの詳細なヘルプについては、[メーカーのマニュアル](Guides/Hardware.md)を参照してください。
