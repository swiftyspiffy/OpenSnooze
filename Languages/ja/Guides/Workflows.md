# ほかのツールと連携する

[ガイド一覧](README.md) · [Node-RED](#bedtime-lamp) · [n8n](#nightly-log) · [MQTT](#mqtt-dashboard)

各設定項目には、<strong>設定 → スマートホーム</strong> に記載されているように、それぞれ個別のスイッチがあります。まず、自動共有機能をオフにしてください。共有したいデータのみを選択してください。住所情報は非公開にし、信頼できる受信機を使用してください。 <strong>接続確認</strong> は、レポートを送信せずに経路をテストする機能です。その他のテスト機能では、架空のデータを使用しますが、実際の動作を実行することも可能です。

<a name="bedtime-lamp"></a>

## 就寝用ランプ

Node-REDから調光可能なランプをすでに制御している場合は、この機能をご利用ください。動作には、[AirSense 11とKeep connected機能について](Machines.md#airsense-11-pairing)のようなライブセッションデータが必要です。毎晩の測定は不要です。

<img src="Images/lamp.png" width="384" alt="セッションが開始されると、テストイベントはスキップされ、実際のイベントが発生した際にはランプの明るさを15パーセントに下げます。">

1. [Node-RED フロー](../../../Examples/Node-RED.json) をインポートします。 <strong>Choose a private path</strong> では、プレースホルダーを長いランダムな値で置き換えます。ネットワークへのアクセスを制限し、展開を実行します。
2. OpenSnoozeアプリで、<strong>設定 → スマートホーム → 他のウェブフック</strong> を選択します。次に、そのパスの完全なHTTPSアドレスをコピーして貼り付け、「ベッドサイドランプ」という名前を付け、<strong>接続を保存</strong> をタップしてください。
3. <strong>就寝用ランプ → テストイベント → 接続確認 → テストイベントを送信する</strong>を開きます。`test`を、Node-REDのデバッグサイドバー内で探します。
4. 手順は以下の通りです。<strong>Night / Start / End / Test / Connection / Live</strong>の<strong>第二</strong>という出力端子を、`msg.payload.event_type`のみを表示する一時的なデバッグノードに接続します。そして、<strong>テストイベント → 治療開始</strong>をデプロイし、送信します。`session_started`が出力されることを確認してください。
5. 一時的なノードを、`msg.payload.simulated`と<strong>is null</strong>の条件を満たすメッセージのみを通過させる[切り替えノード](https://nodered.org/docs/user-guide/nodes#switch)に置き換えます。実際のイベントでは、このフィールドは省略されます。テストイベントでは、この値を`true`に設定します。スイッチング後、受信したデータ（ペイロード）を、既存のランプ制御が期待するコマンドに置き換えます。例えば、固定の15%の明るさなどです。固定値を使用すると、メッセージが2回受信された場合でも安全に繰り返すことができます。
6. シミュレーションを開始し、何度か繰り返してください。ランプの状態が変化しないことを確認してください。OpenSnoozeでは、<strong>ライブイベント</strong>にある<strong>治療開始</strong>の項目を、この設定先に対してオンにしてください。次の実際の使用時に、ランプの状態を確認してください。

もし、CPAP マシンを昼寝にも使用する場合、ランプフローの設定に「夜間」の条件を追加してください。

<a name="nightly-log"></a>

## 毎夜の記録

n8nを使用して、レポートごとに1行を確保してください。この例では、単一の機器を使用していることを前提としています。同じ日付の異なる機器からのレポートが重複する可能性があります。プライベートな[n8n プロジェクト](https://docs.n8n.io/data/data-tables/)を選択し、そのメンバーがあなたのデータを見ることができるようにしてください。

<img src="Images/nightlyLog.png" width="384" alt="12月21日のデータを見ると、6時間30分がn8nでは6.5時間として記録されています。">

1. [同梱されているn8nのワークフローを設定します](SmartHome.md#n8n) を確認し、接続状態を確認してください。 そのプロジェクトで、`night` というテキスト型の列と `hours` という数値型の列を持つデータテーブルを作成してください。
2. <strong>Night saved</strong>の[定期的な出力](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.respondtowebhook/)に[Filter](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.filter/)を接続します。ブール条件を使用し、以下の式が真となるように設定します。これにより、テストや未利用の状態を除外しつつ、報告されたゼロ値は保持されます。

   ```js
   {{ $json.body.simulated !== true && !!$json.body.date && typeof $json.body.usage_minutes === 'number' }}
   ```

3. フィルターを[データテーブルノード](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.datatable/rows/)に接続します。 <strong>Row → Upsert</strong>を選択し、作成したテーブルを選択します。 `night`を`{{ $json.body.date }}`と対応させます。 `night`を同じ値にマッピングし、`hours`を`{{ $json.body.usage_minutes / 60 }}`にマッピングします。 ワークフローを公開します。
4. 保存されたOpenSnoozeの宛先に、<strong>テストイベント → 完成した夜</strong> を送信します。テーブルは空のままになるはずです。次に、<strong>毎日の結果</strong> の項目で、<strong>使用時間</strong> のみを選択します。<strong>最新の夜のデータを確認＆送信</strong> をタップし、日付と宛先を確認し、準備ができたら、実際のレポートを送信してください。
5. 日付と時間を確認するには、表を参照してください。同じレポートを再度送信すると、同じ行が更新されます。これを自動的に行いたい場合は、<strong>保存ごとに送信</strong> を有効にしてください。

部分的な夜のデータは、次の保存時に変更される可能性があります。完全なレポートのみを記録したい場合は、フィルター式に「`&& $json.body.partial === false`」を追加してください。ワークフローは、データが書き込まれる前に実行されるため、表自体を確認してください。

<a name="mqtt-dashboard"></a>

## MQTT ダッシュボード

この機能は、ダッシュボードがMQTTブローカーからJSON形式のデータを受信できる場合に利用してください。

<img src="Images/mqtt.png" width="384" alt="使用時間を選択し、最新の睡眠データを確認して送信した後、ダッシュボードで同じ期間のデータをご確認ください。">

1. <strong>設定 → スマートホーム → MQTT</strong> に、証券会社の住所と専用のアカウント情報を入力し、<strong>接続を保存</strong> をタップしてください。 `mqtts://` を使用して、証券会社のTLSポートに接続します。
2. 保存した宛先を開き、<strong>MQTT 詳細</strong> を展開します。 "`/#`" で終わる項目をコピーします。 アプリに、そのチャンネルへの投稿権限と、ダッシュボードがそれを読み取る権限を付与してください。
3. まず、ダッシュボードのサブスクライバーを開始してください。メッセージ <strong>テストイベント → 接続確認</strong> を送信し、トピックの末尾が `/test` で終わるものの中で、`test` を探してください。ブローカーは、これらのメッセージを後続のサブスクライバーのために保持しません。
4. ダッシュボードでは、最後の「`/#`」を「`/night`」に置き換えてください。レポートの「`date`」、「`usage_minutes`」および「`partial`」のフラグを表示します。 「`simulated`」が真の場合のメッセージは無視してください。 測定値が欠落している場合は、ハイフン「-」を表示します。
5. OpenSnoozeアプリで、<strong>使用時間</strong> を選択し、不要な項目はクリアして、<strong>最新の夜のデータを確認＆送信</strong> をタップしてください。 <strong>保存ごとに送信</strong> を有効にする前に、ダッシュボードに表示されている日付と数値を必ず確認してください。

リアルタイムでの使用をご希望の場合は、`/session` に登録し、2つのセッション切り替え機能を有効にしてください。さらに詳しいオプションについては、[メッセージ入力欄](SmartHome.md#message-format) および [MQTT ディスカバリー機能](SmartHome.md#mqtt-and-home-assistant-discovery) をご確認ください。

[ガイド一覧](README.md)

---

<p align="center">
  <a href="../../../Guides/Workflows.md">English</a>&nbsp; <a href="../../bg/Guides/Workflows.md">Български</a>&nbsp; <a href="../../de/Guides/Workflows.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Workflows.md">Español</a>&nbsp; <a href="../../fr/Guides/Workflows.md">Français</a>&nbsp; <a href="../../it/Guides/Workflows.md">Italiano</a>&nbsp; <strong>日本語</strong><br>
  <a href="../../ko/Guides/Workflows.md">한국어</a>&nbsp; <a href="../../pt/Guides/Workflows.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Workflows.md">Русский</a>&nbsp; <a href="../../fi/Guides/Workflows.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Workflows.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Workflows.md">简体中文</a>
</p>
