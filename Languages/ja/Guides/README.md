# OpenSnooze の使い方

<p align="center">
  <a href="../../../Guides/README.md">English</a>&nbsp; <a href="../../bg/Guides/README.md">Български</a>&nbsp; <a href="../../de/Guides/README.md">Deutsch</a>&nbsp; <a href="../../es/Guides/README.md">Español</a>&nbsp; <a href="../../fr/Guides/README.md">Français</a>&nbsp; <a href="../../it/Guides/README.md">Italiano</a>&nbsp; <strong>日本語</strong><br>
  <a href="../../ko/Guides/README.md">한국어</a>&nbsp; <a href="../../pt/Guides/README.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/README.md">Русский</a>&nbsp; <a href="../../fi/Guides/README.md">Suomi</a>&nbsp; <a href="../../uk/Guides/README.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/README.md">简体中文</a>
</p>

[OpenSnooze に戻る](../../README.ja.md) · [対応機器を確認](../COMPATIBILITY.md) · [サポート](../SUPPORT.md)

<strong>OpenSnoozeをご利用になるのは初めてですか？</strong> ウェルカム画面で<strong>サンプルデータを見る</strong>を選択すると、機器に接続しなくてもグラフを試すことができます。準備ができたら、[機器と接続する、またはレポートをインポートする](Machines.md#getting-data-in)をクリックしてください。

アプリ内の<strong>設定 → 使い方</strong>を開き、以下の19個の操作手順を検索します。手順を確認しながら進め、適切な画面にジャンプできます。表示されたら<strong>ガイドを表示</strong>をタップして、次の操作項目をハイライト表示します。どの画像もタップすると拡大表示されます。これらの例では、サンプルデータを使用しており、お客様の設定は変更されません。

## 就寝前の準備

- [AirSense 11 の記録を毎晩自動保存する](Machines.md#airsense-11-pairing)
- [自宅用と旅行用の機器の履歴をまとめて見る](Machines.md#multiple-machines)
- [iPhone と iPad を同期する](Devices.md#sync-iphone--ipad)
- [治療中に枕元で暗めの時計を表示する](Nights.md#bedside-mode)
- [マスク、チューブ、消耗品の点検をリマインダーで知らせる](Daily.md#equipment-reminders)

<strong>今夜の準備</strong> には、AirSenseとの接続状況、自動保存設定、通知アクセス、およびスマートホーム連携先が表示されます。各項目をタップすると詳細を確認できます。連携先名の横にチェックマークが表示されている場合、その設定がデバイス上で行われていることを意味します。[接続確認](SmartHome.md#test-events) をタップして、正常にデータが送信されるかテストしてください。

## 起床時に、その日の睡眠データを確認します

- [朝の通知に表示する測定値を選ぶ](Daily.md#morning-notification)
- [火曜と金曜のサマリーや週ごとのまとめを受け取る](Daily.md#scheduled-reports)
- [Siri に最新の結果を読み上げてもらう](Daily.md#ask-siri)
- [睡眠ステージと機器の使用時間を比べる](Daily.md#sleep-stages)
- [見当たらない夜の記録を探す](Daily.md#missing-night)
- [診察用に30日分のレポートをPDFにする](Daily.md#appointment-report)
- [機種変更の前にレポートをバックアップする](Daily.md#backup-and-restore)

## スマートホーム その他のツール

- [起床時に Home Assistant でブラインドを開ける](HomeAssistant.md#morning-shades)
- [就寝時に施錠とガレージのドアを確認する](HomeAssistant.md#bedtime-door-check)
- [旅行中は自宅の自動化を動かさないようにする](HomeAssistant.md#keep-home-routines-off-when-traveling)
- [自動化が実行されなかった原因を調べる](HomeAssistant.md#trace-a-missed-routine)
- [就寝時に Node-RED で照明を暗くする](Workflows.md#bedtime-lamp)
- [毎晩の使用時間を n8n に記録する](Workflows.md#nightly-log)
- [MQTT ダッシュボードに結果を表示する](Workflows.md#mqtt-dashboard)

## 参考情報

| テーマ | このガイドでわかること |
| --- | --- |
| [機器とデータの取り込み](Machines.md) | Bluetoothペアリング、myAirファイル、AirMiniのスクリーンショット、HMS-CPAP、および履歴の組み合わせ |
| [機器の取扱説明書](Hardware.md) | 各機種に関するメーカーからの指示とサポート情報 |
| [夜間レポート](Nights.md) | スコア、グラフ、記録、機器情報、ベッドサイドモード、およびアラート機能 |
| [デバイスと設定](Devices.md) | 近隣での同期、iPhone Duo、Apple Watch、ウィジェット、ショートカット、外観と言語設定 |
| [スマートホーム連携機能](SmartHome.md) | Home Assistant、ウェブフック、MQTT、テスト、およびイベント形式 |
| [お客様のデータとサポートについて](Privacy.md) | アプリのロック機能、エクスポート機能、レポートの削除機能、フィードバック機能、およびオプションのログ機能 |
| [開発](Development.md) | OpenSnoozeの構築、テスト、および翻訳作業 |
| [レビューと確認](Review.md) | アプリをサンプルレポートでテストし、プライバシー設定を確認します |
