# Home Assistant の自動化機能

[ガイド一覧](README.md) · [朝にブラインドを開ける](#morning-shades) · [就寝前のドアの確認](#bedtime-door-check) · [旅行用](#keep-home-routines-off-when-traveling) · [トラブルシューティング](#trace-a-missed-routine)

これらの例では、Home Assistantの<strong>OpenSnooze 統合</strong>を使用しています。スマートフォンがAirSense 11と通信し、Home Assistantに治療の開始または終了を通知します。毎晩の結果やリアルタイムの測定値を非公開にすることも可能です。既存のWebhook自動化の設定については、[Home Assistant Webhook機能](SmartHome.md#home-assistant-webhooks)を参照してください。

<a name="connect-once"></a>

## 一度接続してください

ペアリングリンクが`https://`で始まることを確認してください。古いHTTPリンクについては、[安全なアクセス先](#secure-address)を参照してください。

もし、お使いのスマートフォンがHome Assistantの<strong>OpenSnooze</strong>に既に表示されており、アプリ内に保存済みの目的地がある場合は、ステップ2とステップ3をスキップしてください。

1. スマートフォンで、[AirSense 11 をペアリングします](Machines.md#airsense-11-pairing) を操作し、<strong>接続を維持</strong> をオンにします。<strong>設定 → 接続とアクティビティ</strong> を開き、就寝前に <strong>セッション変更をモニタリング中</strong> を確認してください。
2. Home Assistantで、必要に応じて[統合機能をインストールしてください](https://github.com/swiftyspiffy/hass-opensnooze#install)を開きます。<strong>設定 → デバイスとサービス → 統合を追加します → OpenSnooze</strong>を開きます。すでにスマートフォンを登録していますか？登録済みのデバイスの横にある歯車アイコンを選択し、<strong>ペアリングコードを表示します</strong>をクリックします。
3. OpenSnoozeアプリを開き、<strong>設定 → スマートホーム → Home Assistant → スキャンコードQR</strong> をタップします。 別の画面に表示されているコードを読み取ります。または、アドレスをコピーして貼り付けます。 この情報は機密情報ですので、注意してください。 アドレスを確認し、<strong>接続を保存</strong> をタップして、Home Assistantでの設定を完了します。
4. OpenSnoozeで、保存済みの設定を開きます。 <strong>ライブイベント</strong> の項目で、<strong>治療開始</strong> と <strong>治療終了</strong> のスイッチをオンにします。 個別のアラートが必要ない場合は、<strong>通知</strong> の「セッション」機能をオフにしてください。
5. 既存のルーチンがテストに反応する場合は、OpenSnoozeの設定で、練習用の別のエントリーと宛先を使用してください。<strong>テストイベント → 接続確認 → テストイベントを送信する</strong> Home Assistantでは、OpenSnooze対応スマートフォンの<strong>アップデート</strong>というエントリーを確認してください。新しいタイムスタンプとイベントの種類`test`が表示されているか確認してください。<strong>接続された</strong>のインジケーターは、Bluetoothの状態を個別に表示します。

<strong>まず、メッセージを使ってテストを行ってください。</strong> シミュレーションセッションでは、実際の使用手順を体験できます。以下のいずれかのガイドでも、最初に接続確認と通知が表示されます。

<a name="secure-address"></a>

## 安全なアクセス先

もし接続状況が「<strong>一時停止</strong>」と表示されている場合、設定したルーチンは、安全なアドレスを保存するまで更新されません。

1. Home Assistantでペアリングコードを確認してください。スマートフォンからアクセス可能な、信頼された証明書を使用するHTTPSアドレスで、同じHome Assistantサーバーを指定してください。Home Assistantに安全な内部URLが設定されていない場合、ローカルのHTTPアドレスが表示されることがあります。
2. サーバーを管理している担当者に、セキュアなアドレスを確認してください。古いリンクの文字を単純に変更するだけでは不十分です。元のプライベート`/api/webhook/…`パスを維持し、コードを他のサイトと共有しないでください。
3. <strong>設定 → スマートホーム</strong> で送信先を選び、<strong>名前または住所を編集</strong> をタップします。安全なリンク全体を貼り付け、ホスト名を確認して保存します。アドレスを変えると送信待ちのメッセージが消え、機器の識別子が変わります。特定の機器に設定した自動化を確認してください。
4. <strong>テストイベント → 接続確認</strong>を使用する前に、実際の動作を無効にしてください。Home Assistantで受信を確認した後、必要なルーチンのみを再度有効にしてください。

<a name="when-home-assistant-opens-but-updates-are-missing"></a>

## Home Assistantが起動したにもかかわらず、アップデートが見当たらない場合

もしOpenSnoozeに<strong>配送未確認</strong>と表示される場合、Home Assistantからの応答があったものの、イベントが受信されたかどうかは示されていません。再度試す前に、Home Assistantでスマートフォンの<strong>アップデート</strong>時刻が正しく設定されているか確認してください。ご自身でWebhookの自動化を設定された場合は、その動作履歴を確認してください。すでに実行されている可能性があります。

<strong>Tailscaleを使用していますか？</strong> 現在のHTTPSアドレスをそのままにしておいてください。iPhoneまたはiPadでは、6桁のコードを使用して接続できます。

1. Home Assistantで、<strong>設定 → デバイスとサービス → OpenSnooze</strong>を開きます。デバイス名の横にある歯車アイコンをタップします。 <strong>Tailscale デバイスへのアクセスを許可する → 接続確認とペアリングを行います</strong>を選択します。 そのページを開いたままにしておいてください。
2. 3分以内に、OpenSnoozeで保存済みの目的地を開きます。<strong>テストイベント → 接続確認 → テストイベントを送信する</strong> をタップしてください。
3. OpenSnoozeから取得した6桁の数字をHome Assistantに入力し、<strong>デバイスを承認する</strong>を選択します。次に、再度チェックを行い、イベントタイプが`test`の<strong>アップデート</strong>を探します。

アプリにコードが表示されない場合は、[デバイス名を選択するか、アドレスを入力してください](https://github.com/swiftyspiffy/hass-opensnooze#using-tailscale) Home Assistantは、デバイス自身のIPアドレスを認識する必要があります。<strong>承認済みのデバイスを確認または削除します</strong> この機能を使用すると、紛失または交換されたデバイスに対するTailscaleへのアクセスを停止できます。

<strong>Home Assistant Linkをご利用ですか？</strong> サブスクリプションをお持ちの場合、Nabu Casaを通じてイベントを送信できます。設定メニューで<strong>Home Assistant Cloud (Link)</strong>を選択し、オンにして保存します。再度設定メニューを開き、<strong>クラウド連携コードを表示します</strong>を選択します。OpenSnoozeで表示される秘密コードを読み取り、保存します。接続テストを実行してください。同じメニューでクラウドアクセスをオフにすると、そのアドレスは使用されなくなります。ホームネットワークのオプションは引き続き利用可能です。

これらのオプションを使用するには、OpenSnooze連携機能のバージョン0.3.0以降が必要です。

<a name="recover-a-missed-night"></a>

## 見逃した夜のデータを復元する

[OpenSnooze 統合](https://github.com/swiftyspiffy/hass-opensnooze) バージョン 0.4.0 以降のアプリケーションと連携して使用してください。ダイレクトオートメーションのWebhookを使用すると、あらゆるメッセージに対してアクションを実行できます。

1. <strong>設定 → スマートホーム</strong> を開き、Home Assistant の接続先を選択し、<strong>前の夜を再表示</strong> をタップしてください。
2. 機器、日付、および記録された開始時間と終了時間を確認してください。<strong>記録された夜</strong> をタップすると、別の日付を選択できます。利用可能なのは、完全な記録期間を持つ保存されたレポートのみです。
3. <strong>ライブルーチンを実行</strong> をオフにします。<strong>カレンダーに保存</strong> をタップして確認します。Home Assistant で、<strong>カレンダー</strong> を開き、<strong>治療履歴</strong> を選択します。各セッションは、それぞれの開始日に表示されます。あなたのスコア、圧力、その他のデータは、プライベートな状態に保たれます。

<strong>照明やブラインドを今すぐ操作したいですか？</strong> Home Assistant で <strong>設定 → デバイスとサービス → OpenSnooze</strong> を開きます。デバイスの横の歯車をタップし、<strong>ライブ再生を許可する</strong> をオンにして保存します。OpenSnooze でセッション開始と終了の両方のイベントがオンになり、対象の機器が許可されていることを確認します。実際に機器が動く場合があるため、まず周囲の安全を確認してください。対象の夜を選び、<strong>ライブルーチンを実行</strong> をオンにして <strong>保存してルーチンを実行</strong> をタップし、確定します。

OpenSnoozeは、保存されたセッションを、お客様の共有設定と起床設定と照合します。Home Assistantは、開始と終了のイベントを、約1秒間隔で実行します。これは、中断がある夜の場合でも同様です。Home Assistantは、現在の時刻を確認し、新しいアクションを記録します。アクティブな治療中、または過去に再生されたセッション中は、再開がブロックされる場合があります。配送が確実でない場合は、<strong>カレンダー</strong>と、自動化の設定<strong>記録</strong>を確認してから、再度お試しください。このアプリは、後で実行するために再開をキューに入れることはありません。

<a name="morning-shades"></a>

## 朝にブラインドを開ける

この機能は、CPAP機器が治療を停止した際に作動します。また、午前中の特定の時間帯（3時）には、マスクの使用を一時中断させ、照明を点灯させることができます。

<img src="Images/shades.png" width="384" alt="午前6時から午後1時の間にセッションが終了した場合、寝室のブラインドを開けてください。">

1. [一度接続してください](#connect-once). Home Assistantを開き、<strong>設定 → 自動化機能とシーン設定 → 自動化の設定を作成します → 新しい自動化設定を作成します</strong> を選択します。
2. <strong>「とき」</strong> の項目を選択し、<strong>トリガーを追加 → 対象別</strong> をクリックします。OpenSnooze 搭載の電話機の <strong>アップデート</strong> の項目を選択し、[イベントを受信しました](https://www.home-assistant.io/triggers/event.received/) を選択した後、イベントの種類を `test` から選びます。
3. <strong>その後、以下の手順を実行してください</strong> の下に追加ボタン [常時表示通知を作成します](https://www.home-assistant.io/integrations/persistent_notification/) をクリックし、「遮光板が今開きます」というメッセージを入力します。その後、自動化設定を保存してください。
4. OpenSnoozeから別の<strong>接続確認</strong>を送信してください。Home Assistantでそのメッセージを探してください。もしメッセージが見当たらない場合は、[記録を確認する](#trace-a-missed-routine)を実行してから、次の手順に進んでください。
5. 自動化の設定を編集します。 "`test`" を "<strong>のみ</strong>" および "`session_ended`" に置き換えてください。 "<strong>そして、もし</strong>" の下に、"[使用時間に関する条件](https://www.home-assistant.io/conditions/time/)" を追加してください。 "<strong>午前6時以降</strong>" または "<strong>午前1時まで</strong>" を試してみるか、ご自身の起床時間に合わせて最適なウィンドウを選択してください。
6. 通知設定はそのままにして、朝の時間を確認してください。正常に動作するようであれば、その設定を「[カバーを開く](https://www.home-assistant.io/actions/cover.open_cover/)」に置き換え、「<strong>寝室のブラインドのみ</strong>」を選択してください。保存します。

<strong>朝、少しだけ起きることがありますか？</strong> OpenSnoozeでは、<strong>設定 → 接続とアクティビティ → の休憩を許可 → 5分</strong> が、治療を再開するための猶予時間を与えます。この遅延は、他のセッションのルーチンやアラートにも影響します。これは、デバイスからの追加の確認を必要とし、電話がロックされている間は、その確認が遅れたり、見逃されたりする可能性があります。<strong>遅延なし</strong> を使用すると、最も迅速な応答が得られます。

<a name="bedtime-door-check"></a>

## 就寝前のドアの確認

特定のドアやガレージドアに注意が必要な場合、またはデバイスが状態を報告できない場合に、1つの通知を受け取ります。この機能は、状態を確認し、メッセージを送信するだけで、ドアの開閉やロックの操作は行いません。

<img src="Images/doors.png" width="384" alt="CPAPセッション開始時に、もしガレージのドアが開いている状態であれば、リマインダーを送信します。">

1. [一度接続してください](#connect-once). <strong>新しい</strong> オートメーションを作成します。 <strong>「とき」</strong> の下で、<strong>トリガーを追加 → 対象別</strong> を選択します。 次に、電話の <strong>アップデート</strong> エンティティを選択し、<strong>イベントを受信しました</strong> を選択して、イベントの種類を `test` に設定します。
2. <strong>そして、もし</strong> の下に追加ボタン <strong>ブロック → Not</strong> をクリックします。次に、<strong>Not</strong> を開き、<strong>ブロック → そして</strong> を一度選択します。そのグループ内で、確認したい各デバイスごとに [状態の条件](https://www.home-assistant.io/conditions/state/) を追加してください。
   - 正面のドア[ロック](https://www.home-assistant.io/integrations/lock/)は<strong>ロックされています</strong>です。
   - 背面側のロックは<strong>ロックされています</strong>です。
   - 各ガレージ[ドア](https://www.home-assistant.io/integrations/cover/)は<strong>閉じる</strong>です。
   - ドアが実際に閉まっているかどうかを確認するには、ドアの接触センサーも「<strong>閉じる</strong>」として含めてください。ロックだけでは、ボルトの位置しか報告されません。
3. <strong>その後、以下の手順を実行してください</strong> の項目で、Home Assistantの連携アプリをお持ちの場合は [スマートフォンに通知を送信します](https://companion.home-assistant.io/docs/notifications/notifications-basic/) を選択し、Home Assistant内にメッセージを表示したい場合は <strong>常時表示通知を作成します</strong> を選択してください。例えば、「ドアの確認をお願いします。鍵またはガレージドアの状態が確認できませんでした。」というメッセージを試してみてください。
4. <strong>接続確認</strong>を保存し、送信します。すべての状態が一致した場合、[自動化プロセス追跡機能](https://www.home-assistant.io/docs/automation/testing/)は指定された条件で停止します。ドアに触れずにアラートをテストするには、一時的に<strong>ロックされています</strong>の状態を<strong>解除済み</strong>に変更し、そのロックが<strong>ロックされています</strong>の状態であることを確認します。保存し、別のチェックを送信して、通知が届くことを確認してください。
5. <strong>ロックされています</strong> を復元し、トリガーを `test` から <strong>のみ</strong> に変更します `session_started`。保存します。昼寝をスキップしたい場合は、夜間の時間帯を設定してください。

<strong>なぜ2つのグループに分けられるのでしょうか？</strong> [そして](https://www.home-assistant.io/conditions/and/) は、すべてのデバイスが期待される状態を報告しているかどうかを確認します。[Not](https://www.home-assistant.io/conditions/not/) は、その回答を反転させます。ロックされている、動作不良、開いている、不明、または利用できないデバイスが一つでも存在すると、通知が表示されます。

これは、追加のリマインダーとしてご利用ください。イベントの見落とし、センサーデータの古さ、または通知の遅延は、情報が届かない原因となります。沈黙は、家が安全であることを保証するものではありません。

<a name="keep-home-routines-off-when-traveling"></a>

## 旅行中は、自宅での設定をオフにしてください

寝室に設置するCPAP機器を選択してください。このアプリは、Home Assistant、MQTT、Node-RED、およびn8nと連携できます。ナイトモードや履歴画面では、両方の機器をまとめて表示できます。

<img src="Images/homeOnly.png" width="384" alt="選択された機種のみが有効になっています。 「ホーム」にチェックが入っており、「トラベル」にはチェックが入りません。">

1. <strong>設定 → スマートホーム</strong> を開きます。次に、ご自宅のルーチンを実行している接続をタップしてください。
2. <strong>機器</strong> をタップし、<strong>選択された装置のみ</strong> をオンにします。
3. <strong>1つのデバイスのみを使用してください</strong> の項目をタップし、<strong>自宅用のみ</strong> を選択します。もし、機器に名前を付けていない場合は、代わりに機種名を探してください。
4. 就寝時には<strong>治療開始</strong>、起床時には<strong>治療終了</strong>を確認してください。<strong>保存</strong>をタップします。接続設定では、同じイベント切り替え設定が有効になっていることを確認してください。各接続先について、この操作を繰り返してください。
5. <strong>スマートホーム</strong> の画面に戻り、<strong>自動化シミュレーター</strong> を開きます。旅行用のデバイスに保存されている睡眠データを選択します。 <strong>機械を除く</strong> を探してください。このプレビューは、データ送信を行いません。<strong>テストイベント</strong> を使用すると、実際の機能が実行されます。

新しい機器は、選択するまで動作しません。この設定は機器に紐づいているため、もし寝室の機器を旅行に持っていく場合は、出発前にこのリストでオフにしてください。HMS-CPAPは、ライブセッションをまとめて一つの選択肢にまとめています。Transcend Microは、保存されたレポートのみを共有できます。

<a name="trace-a-missed-routine"></a>

## 欠落したルーティンを追跡する

信号が途絶えた場所を確認するために、以下の項目を順番に確認してください。

<img src="Images/trace.png" width="384" alt="「セッション終了」というメッセージが表示されたら、「スマートホームのアップデートが送信されました」というメッセージを確認し、その後、Home Assistantの自動化設定を確認してください。">

1. <strong>OpenSnooze はそれを認識しましたか？</strong> <strong>設定 → 接続とアクティビティ → 最近の活動</strong> の設定画面で、予定時刻に <strong>治療開始</strong> または <strong>治療終了</strong> が表示されるか確認してください。 Bluetooth接続が切断されたとしても、それは記録が停止したことにはなりません。 もし OpenSnooze アプリが画面から消えてしまった場合は、再度起動してください。
2. <strong>電話から送信されましたか？</strong> <strong>スマートホーム更新が送信されました</strong>、<strong>送信を待っています</strong>、または<strong>配達失敗</strong>を探してください。目的地にある<strong>設定 → スマートホーム →</strong>のスイッチを確認してください。保存されたレポートは、後で自動的に送信され、見逃したセッションの変更内容も再送される場合があります。
3. <strong>Home Assistant にデータが受信されましたか？</strong> スマートフォンの<strong>アップデート</strong>時刻とイベントの種類を確認してください。必要に応じて、<strong>接続確認</strong>を送信します。これにより、Home Assistantへの接続経路が確認されます。セッションイベントのみを監視するように設定された場合、このメッセージは無視されるはずです。
4. <strong>何が実行されましたか？</strong> その時間帯の自動化設定を開きます。[トレース](https://www.home-assistant.io/docs/automation/testing/) で、選択された電話、イベントの種類、時間帯、および各条件を確認してください。自動移動ブラインドのトラブルシューティング中は、最終的なアクションを手動で実行しないようにしてください。

[ガイド一覧](README.md)

---

<p align="center">
  <a href="../../../Guides/HomeAssistant.md">English</a>&nbsp; <a href="../../bg/Guides/HomeAssistant.md">Български</a>&nbsp; <a href="../../de/Guides/HomeAssistant.md">Deutsch</a>&nbsp; <a href="../../es/Guides/HomeAssistant.md">Español</a>&nbsp; <a href="../../fr/Guides/HomeAssistant.md">Français</a>&nbsp; <a href="../../it/Guides/HomeAssistant.md">Italiano</a>&nbsp; <strong>日本語</strong><br>
  <a href="../../ko/Guides/HomeAssistant.md">한국어</a>&nbsp; <a href="../../pt/Guides/HomeAssistant.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/HomeAssistant.md">Русский</a>&nbsp; <a href="../../fi/Guides/HomeAssistant.md">Suomi</a>&nbsp; <a href="../../uk/Guides/HomeAssistant.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/HomeAssistant.md">简体中文</a>
</p>
