# OpenSnooze サポート

<p align="center">
  <a href="../../SUPPORT.md">English</a>&nbsp; <a href="../bg/SUPPORT.md">Български</a>&nbsp; <a href="../de/SUPPORT.md">Deutsch</a>&nbsp; <a href="../es/SUPPORT.md">Español</a>&nbsp; <a href="../fr/SUPPORT.md">Français</a>&nbsp; <a href="../it/SUPPORT.md">Italiano</a>&nbsp; <strong>日本語</strong><br>
  <a href="../ko/SUPPORT.md">한국어</a>&nbsp; <a href="../pt/SUPPORT.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../ru/SUPPORT.md">Русский</a>&nbsp; <a href="../fi/SUPPORT.md">Suomi</a>&nbsp; <a href="../uk/SUPPORT.md">Українська</a>&nbsp; <a href="../zh-Hans/SUPPORT.md">简体中文</a>
</p>

[OpenSnooze](../README.ja.md) · [対応機器](COMPATIBILITY.md) · [使い方](Guides/README.md) · [プライバシー](PRIVACY.md)

アプリでの操作手順については、<strong>設定 → 使い方</strong> を開いてご確認ください。ウェルカム画面にまだいらっしゃる場合は、<strong>ヘルプとフィードバック</strong> をタップしてください。

## 見当たらない夜の記録を探す

1. <strong>設定 → 機器 → 表示する機器</strong>を開き、<strong>すべての機器</strong>を選択してください。
2. 就寝日と起床日を確認してください。正午以降に継続したセッションは、より早い日付で「1晩」として記録される場合があります。
3. AirSense 11 の場合、治療が終了するまでお待ちください。 <strong>設定 → 機器 → AirSense 11</strong> を開き、<strong>過去14日間を読み込む</strong> をタップし、日付を確認して <strong>記録を保存</strong> をタップしてください。

[最終的に正常に保存されたデータを確認してください](Guides/Daily.md#missing-night) · [自動保存の設定を行います](Guides/Machines.md#airsense-11-pairing) · [iPhoneとiPadを同期する](Guides/Devices.md#sync-iphone--ipad)

## 機器を接続します

- <strong>AirSense 11.</strong> <strong>AirSenseを探す</strong> をタップし、お使いの機器を選択します。ペアリングを行うことで、既存のBluetooth接続を置き換えることができます。もし切り替えをご希望の場合は、機器に表示されている4桁の数字をすべて入力してください。先頭に0が付いている場合は、その0も入力してください。[ペアリングに関するヘルプ](Guides/Machines.md#airsense-11-pairing)
- <strong>Transcend Micro.</strong> 治療後、MySleepDash アプリを閉じ、機器をコンセントに接続したままにしてください。緑色のランプが点灯している場合は、他のデバイスが接続されています。ランプが白色の場合は、Bluetooth ボタンを短く押してください。青色に点灯したら、<strong>Microを探す</strong> をタップしてください。[接続オプションを確認してください](COMPATIBILITY.md#transcend-micro)
- <strong>AirMini.</strong> まず、AirMiniアプリと同期させてください。ダッシュボードで日付を選択し、スコアとすべての4つの行が表示されているスクリーンショットを撮影し、次にOpenSnoozeで<strong>AirMini</strong>を選択します。[夜間のデータを確認し、保存します](Guides/Machines.md#airmini)
- <strong>HMS-CPAP または CpapDash。</strong> 信頼できる証明書を持つ、直接のHTTPSサーバーアドレスを使用してください。リダイレクトやHome Assistantのイングレスリンクは機能しません。[インポートに関する指示](Guides/Machines.md#getting-data-in)

## myAirレポートをインポートする

<a name="myair-account-zip"></a>

### myAir アカウントの ZIP ファイル

myAirからアカウントデータのコピーをリクエストしてください。元のZIPファイルを「ファイル」に保存し、圧縮されたままにしておきます。OpenSnoozeで、<strong>設定 → レポートとファイル → 「ファイル」から読み込む</strong>を選択し、ZIPファイルを選択して、日付を確認します。アーカイブが破損している場合、またはパスワードで保護されている場合は、新しいエクスポートをリクエストしてください。

<a name="myair-sleep-therapy-pdf"></a>

### myAir の睡眠治療レポート（PDF）

ブラウザでmyAirにログインし、<strong>ライブラリ → 睡眠療法レポート</strong>を開きます。元の英語版PDFファイルを「ファイル」に保存してください。OpenSnoozeで<strong>「ファイル」から読み込む</strong>を選択します。スキャンデータ、スクリーンショット、再印刷されたコピー、およびロックされたPDFファイルは使用できません。

<strong>ファイルが間違っていますか？</strong> アプリを閉じたり、保存された機器の設定を変更する前に、<strong>設定 → レポートとファイル → 最後のインポートを取り消す</strong>を使用してください。[各フォーマットに含まれる内容を確認してください](COMPATIBILITY.md#which-files-can-i-open)

## 機能に関するサポートを受ける

- [毎晩の睡眠スコアとグラフを理解する](Guides/Nights.md)
- [朝の通知に表示する測定値を選ぶ](Guides/Daily.md#morning-notification)
- [Home Assistantとの接続](Guides/HomeAssistant.md#connect-once) または [ルーティンが実行されなかった場合のトラブルシューティング](Guides/HomeAssistant.md#trace-a-missed-routine)
- [Home Assistantが起動した際に、アップデートが見当たらない場合は、Tailscaleの設定を確認してください](Guides/HomeAssistant.md#when-home-assistant-opens-but-updates-are-missing)
- [アプリの言語を変更したり、文字を読みやすくしたりすることができます](Guides/Devices.md#appearance)
- [レポートのバックアップまたは復元を行います](Guides/Daily.md#backup-and-restore)
- [共有設定の管理と、保存されたデータの削除を行います](PRIVACY.md#your-reports-and-devices)

## 開発者にお問い合わせください

エラーが発生した場合は、<strong>ヘルプとフィードバック → フィードバックを送信</strong> を選択するか、<strong>問題を報告</strong> をタップしてください。アプリのバージョン、試したこと、そしてその結果を記載してください。また、[フィードバックフォーム](https://opensnooze.app/feedback) を利用するか、[swiftyspiffy@gmail.com](mailto:swiftyspiffy@gmail.com) にメールすることもできます。

<strong>個人情報を保護してください。</strong> 健康状態に関する詳細情報、レポート、シリアル番号、パスワード、ペアリングコード、およびWebhookアドレスは記載しないでください。また、ログやスクリーンショットを公開されているGitHubのissueに投稿することは避けてください。

アプリ内でのメール返信について：メール返信機能を使用するには、<strong>メールで返信したい</strong> をオンにし、テキストのみのメッセージを送信してください。返信をオフにすると、トリミングされたスクリーンショットや [オプションのログ記録機能](Guides/Privacy.md#help-and-feedback) を追加できます。[フィードバックの取り扱いについて](PRIVACY.md#diagnostics-and-feedback) 送信する前に、内容をすべて確認してください。
