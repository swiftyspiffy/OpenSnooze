# 開発

[ガイド一覧](README.md) · [構築とテスト](#build-and-test) · [翻訳](#translating-the-app) · [AirMini](#checking-airmini-bluetooth-compatibility) · [クライアントAPI](#client-api) · [確認チェックリスト](Review.md)

<a name="build-and-test"></a>

## 構築とテスト

OpenSnooze.xcodeproj を Xcode で開きます。このアプリは HealthKit を使用します。iOS アプリとウィジェット拡張機能は group.com.swiftyspiffy.OpenSnooze を使用します。組み込みの Apple Watch アプリはバンドル ID が com.swiftyspiffy.OpenSnooze.watchkitapp であり、配布には独自の署名プロファイルが必要です。XcodeGen は、ファイルリストまたはビルド設定が変更された場合に、project.yml からプロジェクトを再生成します。このリポジトリには、合成データのみを格納してください。

英語版の図にはアプリと同じ SwiftUI ビューを使用しています。例を変更したら、Mac で [RenderExamples.swift](../../../Guides/RenderExamples.swift) にあるコマンドを実行し、更新された画像をコミットしてください。

```sh
swift test
xcodebuild -project OpenSnooze.xcodeproj -scheme OpenSnooze -configuration Debug -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
xcodebuild -project OpenSnooze.xcodeproj -scheme OpenSnooze -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

Marcelo Oliveira de Araujo氏がMITライセンスで公開している[hass-resmed-airsense プロジェクト](https://github.com/maroliar/hass-resmed-airsense/tree/01dae572e9fe0732905e11427fed826266f91354)のAirSense Bluetoothプロトコルと概要デコーダーを、本アプリで使用しています。OpenSnooze Swiftの実装では、BigInt 6.0.1、CryptoKit、CommonCrypto、およびSecurityを使用しています。詳細は[第三者からの通知](../../../App/AirSenseNotices.txt)をご覧ください。テストでは、合成データペア、暗号化されたフレーム、セッション変更、復元されたモニタリング状態、および概要フラグメントを使用します。実際のペアリング情報や治療データは絶対にコミットしないでください。

「Transcend Micro」リーダーは、[sjbowden氏による公開プロトコルに関するメモ](https://github.com/sjbowden/transcend-mini-CPAP/blob/main/PROTOCOL.md) を参考に Swift で開発されました。また、いずれの Bluetooth リーダーも、特定のメーカーの SDK との連携はサポートしていません。

データ層は、合成データが登録されたローカルのHMS-CPAP 9.1.1環境でテストを実施しました。また、myAirアカウントのZIPファイル、PDFレポート、JSONレポート、およびTranscend Microのキャプチャデータも使用しました。Bluetooth経由での直接データ読み込み、HealthKitとの連携、ウィジェットの更新、および通知の配信については、認証済みのデバイスでのテストが必要です。

<a name="translating-the-app"></a>

## アプリの翻訳

このアプリ、ウォッチアプリ、およびウィジェットは、[Localizable.xcstrings](../../../Localization/Localizable.xcstrings)を共有しています。また、iOSアプリは、パーミッションのプロンプト表示に[InfoPlist.xcstrings](../../../Localization/InfoPlist.xcstrings)、Siriの音声コマンドに[AppShortcuts.xcstrings](../../../Localization/AppShortcuts.xcstrings)を使用しています。

SwiftUIの文字列リテラルまたは`String(localized:)`を使用して、完全なフレーズを記述してください。識別子、エクスポートフィールド、およびイベント名は、変更しないようにしてください。保存された値から派生したラベルの場合、手動でエントリを追加し、表示時に`localizedTitle`または`localizedLabel`を使用してください。 "leak"（漏れ）、"pressure"（圧力）、"session"（セッション）などの用語を翻訳する前に、文脈を確認してください。初期の翻訳は機械翻訳を利用したものであり、ネイティブスピーカーによるレビューが必要です。

Xcodeでプロジェクトをビルドし、新しい文字列を抽出します。これらのチェックは、Python 3.9以降のバージョンを使用して、プロジェクトのルートディレクトリから実行してください。

```sh
python3 tools/localization/validate_catalog.py
python3 -m unittest discover -s tools/localization
```

コンパイラによって抽出された文字列と、3つのビルドバンドルに含まれる翻訳を確認するには、上記のデバッグシミュレータビルドに`-derivedDataPath build`を追加し、実行してください。

```sh
python3 tools/localization/validate_catalog.py \
    --stringsdata-root build/Build/Intermediates.noindex/OpenSnooze.build \
    --app build/Build/Products/Debug-iphonesimulator/OpenSnooze.app
```

オプションの開発者向けツールには、未翻訳のUI文字列が`python3 tools/localization/translate_catalog.py`にリスト表示されます。ローカルのOllamaインスタンスを実行して`translategemma:12b`、不足しているスペイン語のテキストを`--language es --write`を使って下書きを作成します。下書きをXcodeで確認してから、翻訳済みとしてマークしてください。複数形、許可ダイアログ、Siriのフレーズは、それぞれ個別に処理してください。このアプリで使用されるのは、同梱されている翻訳ファイルのみです。

<a name="checking-airmini-bluetooth-compatibility"></a>

## AirMini Bluetoothの互換性確認について

デバッグビルドの場合のみ、<strong>設定 → 機器 → AirMini → Bluetooth 互換性を確認する</strong> を選択してください。App Store で配布されるバージョンでは、スクリーンショット、マニュアル、およびファイルのインポートが可能です。このオプション機能は、Core Bluetooth を使用します。ナイトデータのインポートはできません。

1. 使用後、AirMiniの電源はオフにせず、そのままにしておいてください。設定で既存のBluetooth接続を維持してください。もし接続が切れている場合は、AirMiniのBluetoothボタンを押して、点滅する青色のランプを探してください。
2. <strong>私のAirMiniを見つけ</strong> をタップします。認識できる機器のみを選択してください。機器名が6桁の数字で始まる場合、その数字がシリアル番号の末尾と一致するかどうかを確認してください。その他のResMed製の機器も表示されることがあります。予期しないペアリングのプロンプトが表示された場合は、キャンセルしてください。
3. OpenSnoozeは、iOSから見えるサービスと特性を表示し、その後、自身の接続を閉じます。このアプリは、機器へのコマンド送信や、特性値の読み取り、更新の購読は行いません。<strong>技術的な詳細を見る</strong>は、<strong>チェック結果を共有する</strong>を通じて利用可能な正確なテキストを示しています。共有はオプションです。レポートには、検出方法、サービスおよび特性のUUID、およびプロパティが含まれています。名前、デバイス識別子、広告、および睡眠データは含まれません。

[AirMini 取扱説明書、27～28ページ](https://document.resmed.com/en-us/documents/products/machine/airmini/user-guide/airmini_user-guide_amer_eng.pdf#page=27) には、BT121の無線通信機能とGATTに関する情報が記載されています。[Appleは、Bluetooth Classicだけでなく、LE（Low Energy）にもGATTをサポートしています](https://developer.apple.com/videos/play/wwdc2019/901/)。現在までに確認されている[AirMiniの活用方法について](https://github.com/ananthb/airsupply/blob/main/docs/protocol.md)の機種では、シリアルBluetoothまたはiAP2を使用して治療データを送受信しています。GATTの特性と治療記録との対応関係については、現時点では検証された情報はありません。

このチェック機能は、選択されたサービスに合致する近隣の広告やシステム接続を検索します。[FD56](https://www.bluetooth.com/wp-content/uploads/Files/Specification/HTML/Assigned_Numbers/out/en/index-en.html) はResMedを示します。[1A700001](https://github.com/plusmalias/rfwatch/blob/60abc7f6fcdc7b0f0e523eefb97a1b124aaf049c/core/src/main/resources/devices/uuid128.tsv#L125) は検証されていないコミュニティからの情報です。いずれも特定のモデルを特定するものではありません。1つの非標準サービスにおいて、書き込みと通知/表示の組み合わせが見られる場合は調査が必要ですが、プロトコルの互換性を確立することはできません。また、チェックの結果がマイナスの場合、iOSがサービスをフィルタリングしている可能性や、チェックが認識できないデバイス名をスキップしている可能性があるため、結果は不確定です。

## AirMini Bluetooth 開発版

標準プロジェクトには、AirMiniのアクセサリプロトコルおよび関連するSDKは含まれていません。ローカルでのハードウェアテストを行う場合は、`xcodegen generate --spec project-airmini.yml`で別のプロジェクトを作成し、OpenSnoozeAirMini.xcodeprojでOpenSnoozeのビルド設定を選択し、Debug（デバッグ）モードを選択して使用してください。TestFlightやApp Storeでの配信には、標準プロジェクトを使用してください。[Appleの外部アクセサリに関するドキュメント](https://developer.apple.com/documentation/externalaccessory)では、メーカーの認証について説明しています。アクセサリのサポートを提供する前に、ResMedのMFi認証を確認し、暗号化に関する情報を必ず確認してください。

この開発プロジェクトでは、[AirMiniKit](https://github.com/psychoticbeef/AirMiniKit) 0.1.0 および [libairmini](https://github.com/psychoticbeef/libairmini) を、iOSの外部アクセサリ機能と "com.resmed.rpc" を通じて使用します。詳細は [ライセンス](../../../AirMiniDevelopment/AirMiniNotices.txt) を参照してください。OpenSnoozeは、直接的にトランスポート機能とデバイスラッパーを使用します。安定したアクセサリ識別子がある場合、再接続キーをローカルのキーチェーンに保存します。ただし、4桁のキーや生データメッセージは保存しません。

セッション終了後、AirMiniアプリを閉じ、<strong>AirMini → Bluetooth経由で読み込みます</strong>を開きます。次に、機器のBluetoothボタンを押して、iOSの選択画面で該当の機器を選択します。初めて接続する際は、機器の背面にある4桁の数字を入力します ([ResMed iOS ユーザーガイド](https://document.resmed.com/documents/products/machine/airmini/patient-ehelp/airmini_patient-ehelp-ios_row_eng.pdf#page=8))。画面を開いたままにしておいてください。OpenSnoozeは、最大30日分のマスクイベント、呼吸イベント、1分ごとの圧力とリークに関するデータを取得します。レビューの前に接続を閉じ、中断されたデータ転送は破棄されます。治療に関する設定項目は表示されません。

<a name="client-api"></a>

## クライアントAPI

本番 API を使用できるのは、OpenSnooze の公式チームとバンドル ID で作成したリリースアーカイブだけです。開発用ビルド、シミュレータ、独自の署名設定を使うフォークでは、匿名の集計は無効のままで、フィードバックはプレビューのみ可能です。送信をローカルで確認するには、`SupportTests.swift` のテスト用通信処理を使用してください。

このサービスは、opensnooze.app で個別に管理されています。すべてのリクエストは、Cookie、認証情報、永続的なクライアント識別子、またはリダイレクトを使用せずに、HTTPS経由のJSON形式で行われます。正常な応答は、HTTP 204 または `{"accepted":true}` に記載されている2xxの応答コードである必要があります。HTMLを含むその他の応答は、確認されていません。413エラーは、送信者にレポートの短縮または画像の削除を促します。

| POST エンドポイント | 本体 |
| --- | --- |
| `https://opensnooze.app/api/metrics` | `version`、`build`、および`counts`の合計値が0でない場合、`launches`、`samplesOpened`、`importsSaved`、および`errors`のデータが処理され、さらに`AppCount`で定義されている17種類の画面カテゴリと11種類の問題カテゴリが適用されます。データは最大1分間メモリ内でバッチ処理され、バックグラウンドに移行するとフラッシュされます。処理に失敗したバッチは破棄されます。 |
| `https://opensnooze.app/api/feedback` | `category` (問題、アイデア、質問、その他) と `message`。既知の問題については、入力しなくても送信できます。返信の際は、`email` のみを追加してください。メールアドレスがない場合、オプション項目として `context` (画面、問題)、`app` (バージョン、ビルド、システム)、`recentScreens`、`developerLogs` (最大2,000ステップのレビュー履歴)、`logs` (経過時間、修正されたラベル、宛先タイプ、HTTPステータス、ネットワークエラーコード、および再試行遅延を含む診断イベントのレビュー履歴) および `screenshotJPEG` (Base64エンコード、長い辺で最大1600ピクセル、エンコード前で最大3MB) があります。 |

このサービスは、ネットワークアドレスをメモリ内に保持し、帯域制御に使用します。日ごとの利用合計データのみを、バージョンとビルドごとに最大365日間保持します。オリジナル版の4つのカウンターについては、バージョンとビルドごとに、その他の新しいカテゴリについては、すべてのビルドに対して保持します。フィードバックは別個に保存され、90日後に期限が切れます。リリース前に、アプリのプライバシーに関する記述がこれらのデータフローと一致していることを確認してください。同梱されているプライバシーマニフェストは、アプリの設定の使用状況を記録します。テストでは、仮想的な通信経路とデータペイロードを使用します。

[ガイド一覧](README.md)

---

<p align="center">
  <a href="../../../Guides/Development.md">English</a>&nbsp; <a href="../../bg/Guides/Development.md">Български</a>&nbsp; <a href="../../de/Guides/Development.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Development.md">Español</a>&nbsp; <a href="../../fr/Guides/Development.md">Français</a>&nbsp; <a href="../../it/Guides/Development.md">Italiano</a>&nbsp; <strong>日本語</strong><br>
  <a href="../../ko/Guides/Development.md">한국어</a>&nbsp; <a href="../../pt/Guides/Development.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Development.md">Русский</a>&nbsp; <a href="../../fi/Guides/Development.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Development.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Development.md">简体中文</a>
</p>
