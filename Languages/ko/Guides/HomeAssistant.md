# Home Assistant 루틴 설정 안내

[모든 사용 안내](README.md) · [아침에 블라인드 올리기](#morning-shades) · [자기 전 문 확인](#bedtime-door-check) · [여행용](#keep-home-routines-off-when-traveling) · [문제 해결](#trace-a-missed-routine)

이 예제들은 Home Assistant의 <strong>OpenSnooze 통합</strong> 기능을 사용합니다. 사용자의 스마트폰이 AirSense 11과 통신하여 치료 시작 또는 종료 시점을 Home Assistant에 알려줍니다. 사용자는 매일 밤의 결과 및 실시간 측정 데이터를 비공개로 설정할 수 있습니다. 기존 웹훅 자동화 설정에 대한 자세한 내용은 [Home Assistant 웹훅(Webhook) 기능](SmartHome.md#home-assistant-webhooks)를 참조하십시오.

<a name="connect-once"></a>

## 한 번 연결하세요

페어링 링크가 "`https://`"로 시작하는지 확인하십시오. 이전 버전의 HTTP 링크는 "[안전한 주소](#secure-address)"를 참조하십시오.

만약 귀하의 휴대폰이 이미 Home Assistant의 <strong>OpenSnooze</strong> 항목에 표시되고, 앱에 저장된 목적지가 있다면 2단계와 3단계를 건너뛰십시오.

1. 휴대폰에서 [AirSense 11 기기를 페어링하세요](Machines.md#airsense-11-pairing)을 실행하고 <strong>연결 유지</strong> 기능을 켜세요. 잠자리에 들기 전에 <strong>설정 → 연결 및 활동</strong> 앱을 열고 <strong>세션 변경 감지 중</strong>를 확인하세요.
2. Home Assistant에서, 필요한 경우 [통합 기능을 설치하세요](https://github.com/swiftyspiffy/hass-opensnooze#install)을 클릭합니다. <strong>설정 → 기기 및 서비스 안내 → 통합 추가 → OpenSnooze</strong>를 엽니다. 휴대폰이 이미 추가되어 있습니까? 그렇다면 해당 휴대폰 옆의 설정 아이콘을 클릭한 다음 <strong>페어링 코드를 표시합니다</strong>을 선택합니다.
3. OpenSnooze 앱에서 <strong>설정 → 스마트 홈 → Home Assistant → 스캔 코드 QR</strong>을 엽니다. 다른 화면에 표시된 코드를 스캔하거나 주소를 복사하여 붙여넣습니다. 이 정보는 개인 정보이므로 주의하십시오. 주소를 확인한 후 <strong>연결 저장</strong>을 탭하여 Home Assistant에서 설정을 완료합니다.
4. OpenSnooze 앱에서 저장된 목적지를 엽니다. <strong>실시간 이벤트</strong>에서 <strong>치료 시작</strong>와 <strong>치료 종료</strong>을 켜고, 별도의 알림을 원하지 않으면 휴대폰의 세션 <strong>알림</strong>은 끄십시오.
5. 기존 설정이 테스트에 정상적으로 반응하는 경우, 연습을 위해 별도의 OpenSnooze 항목과 목적지를 사용하십시오. <strong>테스트 이벤트 → 연결 확인 → 테스트 이벤트를 전송</strong>을 선택합니다. Home Assistant에서 OpenSnooze 앱의 <strong>업데이트</strong> 항목을 확인하십시오. 새로운 타임스탬프와 이벤트 유형 `test`이 있는지 확인합니다. <strong>연결된</strong> 표시등은 블루투스 연결 상태를 별도로 표시합니다.

<strong>먼저 메시지 테스트를 먼저 진행해 보세요.</strong> 시뮬레이션 모드에서는 실제 사용 환경과 유사한 기능을 사용할 수 있습니다. 아래의 모든 가이드에서는 연결 확인 및 알림으로 시작합니다.

<a name="secure-address"></a>

## 안전한 주소

연결 상태가 "<strong>일시 정지됨</strong>"이라고 표시되면, 안전한 주소를 저장할 때까지 장치의 설정이 업데이트되지 않습니다.

1. Home Assistant에서 페어링 코드를 확인하세요. 동일한 Home Assistant 서버에 접속하려면 HTTPS 주소를 사용해야 하며, 이는 신뢰할 수 있는 인증서를 통해 휴대폰에서 접속 가능해야 합니다. Home Assistant가 안전한 내부 URL을 설정하지 않은 경우, 로컬 HTTP 주소가 표시될 수 있습니다.
2. 서버를 관리하는 담당자에게 안전한 주소를 문의하십시오. 기존 링크의 글자만 변경하지 마십시오. 원래의 비공개 경로 `/api/webhook/…`를 유지하고, 절대 다른 사이트와 코드를 공유하지 마십시오.
3. <strong>설정 → 스마트 홈</strong>에서 목적지 및 <strong>이름 또는 주소 편집</strong>를 선택합니다. 전체 보안 링크를 붙여넣고, 호스트를 확인한 후 저장합니다. 주소를 변경하면 대기 중인 메시지가 삭제되고 기기 식별자가 변경됩니다. 특정 기기를 대상으로 하는 모든 설정을 확인하십시오.
4. <strong>테스트 이벤트 → 연결 확인</strong>을 사용하기 전에 실제 작동 기능을 비활성화하십시오. Home Assistant에서 수신 확인을 한 후, 원하는 루틴만 다시 활성화하십시오.

<a name="when-home-assistant-opens-but-updates-are-missing"></a>

## Home Assistant가 실행되지만 업데이트가 없는 경우

OpenSnooze에서 <strong>배송 확인 불가</strong>이 표시되면, Home Assistant가 응답했지만 이벤트 수신 여부는 명시하지 않았을 수 있습니다. 다시 시도하기 전에 Home Assistant에서 휴대폰의 <strong>업데이트</strong> 시간을 확인하십시오. 직접 웹훅 자동화를 설정한 경우, 해당 자동화의 로그를 확인해 보십시오. 이미 실행되었을 수도 있습니다.

<strong>Tailscale 사용 중인가요?</strong> 현재 HTTPS 주소를 그대로 유지하십시오. iPhone 또는 iPad에서 6자리 코드를 사용하여 연결할 수 있습니다.

1. Home Assistant에서 <strong>설정 → 기기 및 서비스 안내 → OpenSnooze</strong>을 엽니다. 장치 옆에 있는 톱니바퀴 아이콘을 누릅니다. <strong>Tailscale 장치 연결 허용 → 연결 확인과 함께 페어링을 진행합니다</strong>를 선택합니다. 해당 페이지를 열어둔 상태로 유지합니다.
2. 3분 이내에, OpenSnooze에 저장된 목적지를 엽니다. <strong>테스트 이벤트 → 연결 확인 → 테스트 이벤트를 전송</strong> 버튼을 누릅니다.
3. OpenSnooze에서 얻은 6자리 숫자를 Home Assistant에 입력한 다음, <strong>장치 승인</strong>을 선택합니다. 두 번째 확인을 보내고, 이벤트 유형이 `test`인 <strong>업데이트</strong>를 찾습니다.

앱에서 코드가 표시되지 않는 경우, [장치 이름을 선택하거나, 주소를 입력하세요](https://github.com/swiftyspiffy/hass-opensnooze#using-tailscale) Home Assistant는 장치의 고유 주소를 확인해야 합니다. <strong>승인된 기기 목록을 확인하거나 삭제합니다</strong>는 분실되거나 교체된 장치의 Tailscale 접속을 중단할 수 있도록 해줍니다.

<strong>Home Assistant 링크를 사용하시나요?</strong> 구독을 하신 경우, Nabu Casa를 통해 데이터를 전송할 수 있습니다. 설정 메뉴에서 <strong>Home Assistant Cloud (Link)</strong>를 선택하고, 기능을 켜서 저장합니다. 다시 설정 메뉴를 열고 <strong>클라우드 페어링 코드를 표시합니다</strong>을 선택합니다. OpenSnooze에서 해당 개인 코드를 스캔하고 저장합니다. 연결 상태를 확인하여 테스트합니다. 동일한 메뉴에서 클라우드 접속 기능을 끄면 해당 주소는 더 이상 사용되지 않습니다. 홈 네트워크 옵션은 계속 사용 가능합니다.

이 기능들은 OpenSnooze 연동 모듈의 0.3.0 버전 이상이 필요합니다.

<a name="recover-a-missed-night"></a>

## 놓친 밤의 데이터를 복구하세요

[OpenSnooze 통합](https://github.com/swiftyspiffy/hass-opensnooze) 버전 0.4.0 이상과 호환되는 디바이스를 사용하십시오. 직접 자동화 웹훅을 사용하면 모든 메시지에 대해 특정 작업을 실행할 수 있습니다.

1. <strong>설정 → 스마트 홈</strong>을 열고, Home Assistant(Home Assistant) 연결 대상을 선택한 후 <strong>이전 밤 다시 재생</strong>를 누릅니다.
2. 기기, 날짜, 그리고 기록된 시작 및 종료 시간을 확인하십시오. 다른 날짜를 선택하려면 <strong>기록된 밤</strong>을 누르세요. 저장된 보고서 중에는 완전한 측정 구간을 포함하는 보고서만 사용할 수 있습니다.
3. <strong>실시간 루틴 실행</strong>을 끄십시오. <strong>캘린더에 저장</strong>를 탭하여 확인합니다. Home Assistant에서 <strong>캘린더</strong>을 열고 <strong>치료 기록</strong>를 선택합니다. 각 세션은 원래 날짜에 표시됩니다. 귀하의 점수, 압력 및 기타 측정값은 개인 정보로 보호됩니다.

<strong>지금 조명이나 커튼/블라인드를 작동시키고 싶으신가요?</strong> Home Assistant에서 <strong>설정 → 기기 및 서비스 안내 → OpenSnooze</strong>를 엽니다. 장치 옆의 톱니바퀴 아이콘을 누르고, <strong>실시간 재생 기능을 허용합니다</strong>을 활성화한 후 저장합니다. OpenSnooze에서 세션 이벤트가 모두 활성화되어 있는지, 그리고 기기가 연결될 수 있도록 설정되어 있는지 확인합니다. 사용할 날짜를 선택하고, <strong>실시간 루틴 실행</strong>를 켜고, <strong>저장하고 루틴 실행</strong>를 누른 다음 확인합니다. 먼저 주변 환경을 확인하십시오. 실제 장치는 움직일 수 있습니다.

OpenSnooze는 저장된 세션을 사용자의 공유 및 기상 설정과 비교합니다. Home Assistant는 시작 및 종료 이벤트를 약 1초 간격으로 실행하며, 심지어 휴식 시간이 있는 밤에도 그렇습니다. Home Assistant는 현재 시간을 확인하고 새로운 동작을 기록합니다. 활성 치료 중이거나 이전에 재생된 세션은 재생을 방해할 수 있습니다. 배송이 확실하지 않은 경우, 다시 시도하기 전에 <strong>캘린더</strong>과 자동화 설정 <strong>기록 (또는 기록 정보)</strong>을 확인하십시오. 이 앱은 나중에 실행될 재생을 예약하지 않습니다.

<a name="morning-shades"></a>

## 아침에 블라인드 올리기

기기는 치료를 중단할 때 알림을 제공합니다. 아침 시간 설정에서는 새벽 3시에 마스크를 벗는 기능을 활성화해도 화면 밝기를 자동으로 조절하여 눈부심을 방지합니다.

<img src="Images/shades.png" width="384" alt="CPAP 사용 세션이 오전 6시부터 오후 1시 사이에 종료되면, 침실 창문을 열어 햇빛이 들어오도록 하십시오.">

1. [한 번 연결하세요](#connect-once). Home Assistant에서 <strong>설정 → 자동화 및 장면 설정 → 자동화 설정 만들기 → 새로운 자동화 설정 만들기</strong>를 엽니다.
2. <strong>언제</strong> 항목에서 <strong>트리거 추가 → 대상별</strong>를 선택합니다. OpenSnooze 휴대폰의 <strong>업데이트</strong> 항목을 선택하고, [이벤트 수신 완료](https://www.home-assistant.io/triggers/event.received/)를 선택한 다음, 이벤트 유형 `test`를 선택합니다.
3. <strong>다음 단계를 진행하세요</strong> 아래에 [지속적인 알림 생성하기](https://www.home-assistant.io/integrations/persistent_notification/)를 추가하고, 메시지로 "이제 덮개가 열립니다."라고 입력합니다. 자동화 설정을 저장합니다.
4. OpenSnooze에서 보내는 다른 메시지 <strong>연결 확인</strong>을 확인하세요. 해당 메시지가 Home Assistant에 있는지 확인합니다. 만약 메시지가 없다면, [기록을 확인하세요](#trace-a-missed-routine)를 수행한 후 계속 진행하십시오.
5. 자동화 설정을 편집합니다. "`test`"을 "<strong>만</strong>" 및 "`session_ended`"으로 바꿉니다. "<strong>그리고 만약</strong>" 아래에 "[시간 조건](https://www.home-assistant.io/conditions/time/)"를 추가합니다. "<strong>오전 6시 이후</strong>" 또는 "<strong>오후 1시 이전</strong>"을 사용해 보거나, 아침 시간에 맞는 창을 선택하세요.
6. 알림을 그대로 둔 채로 아침 시간을 확인해 보세요. 제대로 작동하면 해당 동작을 "[덮개를 엽니다](https://www.home-assistant.io/actions/cover.open_cover/)"로 바꾸고 "<strong>침실 창문 가리개만</strong>"를 선택합니다. 저장합니다.

<strong>아침에 잠시 일어나는 경우?</strong> OpenSnooze 앱에서, <strong>설정 → 연결 및 활동 → 휴식 시간 → 5분</strong> 기능은 치료를 재개할 시간을 제공합니다. 이 지연 시간은 다른 세션 기능 및 알림에도 영향을 미칩니다. 이 기능은 기기로부터 추가적인 확인을 필요로 하며, 휴대폰이 잠겨 있는 동안 이 확인이 지연되거나 누락될 수 있습니다. 가장 빠른 응답을 원하시면 <strong>지연 없음</strong> 기능을 사용하십시오.

<a name="bedtime-door-check"></a>

## 자기 전 문 확인

문이나 차고 문에 문제가 발생했을 경우, 또는 장치가 상태를 보고하지 못하는 경우, 알림을 한 번 받으세요. 이 기능은 상태를 확인하고 메시지를 보내는 것만 수행하며, 문을 열거나 잠금 장치를 작동하지 않습니다.

<img src="Images/doors.png" width="384" alt="CPAP 세션이 시작될 때, 만약 차고 문이 열려 있다면 알림을 보내도록 설정할 수 있습니다.">

1. [한 번 연결하세요](#connect-once). <strong>새</strong> 자동화 기능을 생성합니다. <strong>언제</strong>에서 <strong>트리거 추가 → 대상별</strong>를 선택합니다. 휴대폰의 <strong>업데이트</strong> 항목을 선택한 다음, <strong>이벤트 수신 완료</strong>을 선택하고 이벤트 유형을 `test`로 설정합니다.
2. <strong>그리고 만약</strong> 항목 아래에 <strong>블록 (Blocks) → 아니요</strong>를 추가합니다. <strong>아니요</strong> 내부에서 <strong>블록 (Blocks) → 그리고</strong>를 한 번 선택합니다. 해당 그룹 내에서, 확인하려는 각 장치마다 [상태 정보 표시](https://www.home-assistant.io/conditions/state/)를 추가합니다.
   - 정면 문 [잠금](https://www.home-assistant.io/integrations/lock/)은 <strong>잠금 상태</strong>입니다.
   - 후면 잠금 장치는 <strong>잠금 상태</strong>입니다.
   - 각각의 차고 [문](https://www.home-assistant.io/integrations/cover/)은 <strong>닫힘</strong>입니다.
   - 문이 실제로 닫혀 있는지 확인하려면, 문의 접촉 센서도 "<strong>닫힘</strong>" 항목에 포함시켜야 합니다. 잠금 장치는 볼트의 위치만 알려줍니다.
3. <strong>다음 단계를 진행하세요</strong> 항목에서, 호메 어시스턴트(Home Assistant) 동반 앱을 사용하시는 경우 [휴대폰으로 알림을 보내세요](https://companion.home-assistant.io/docs/notifications/notifications-basic/)를 선택하고, 호메 어시스턴트 내부에 메시지를 표시하려면 <strong>지속적인 알림 생성하기</strong>을 선택하세요. 예를 들어 "문이 잠겨 있는지 확인해주세요. 잠금 장치 또는 차고 문이 제대로 작동하는지 확인되지 않았습니다."와 같은 메시지를 사용할 수 있습니다.
4. <strong>연결 확인</strong>을 저장하고 전송합니다. 모든 조건이 일치하면, [자동화 추적 기록](https://www.home-assistant.io/docs/automation/testing/)는 해당 조건에서 작동을 멈춰야 합니다. 문에 직접 손을 대지 않고 경고 기능을 테스트하려면, 잠시 동안 <strong>잠금 상태</strong> 조건을 <strong>잠금 해제됨</strong>로 변경하고, 해당 잠금 장치가 <strong>잠금 상태</strong> 상태로 보고하도록 설정합니다. 저장하고, 다른 확인 요청을 보내고, 알림이 제대로 도착하는지 확인합니다.
5. <strong>잠금 상태</strong> 복원 버튼을 누르고, `test`에서 <strong>만</strong>으로 트리거를 변경합니다. `session_started` 버튼을 눌러 저장합니다. 낮잠을 건너뛰고 싶다면, 저녁 시간대를 추가할 수 있습니다.

<strong>두 그룹으로 나누는 이유는 무엇인가요?</strong> [그리고](https://www.home-assistant.io/conditions/and/)는 모든 장치가 예상되는 상태를 정확하게 보고하는지 확인합니다. [아니요](https://www.home-assistant.io/conditions/not/)은 위 질문에 대한 답변을 반전시킵니다. 잠금 상태이거나, 작동이 멈추거나, 열려 있거나, 상태가 불분명하거나, 사용 불가능한 단 하나의 장치라도 알림이 발생할 수 있습니다.

이 안내를 추가적인 알림으로 활용하십시오. 이벤트 누락, 센서 데이터 오류 또는 알림 지연은 중요한 정보를 놓치게 할 수 있습니다. 침묵은 집이 안전하다는 것을 의미하지 않습니다.

<a name="keep-home-routines-off-when-traveling"></a>

## 여행 중에는 집에서 사용하는 자동 설정 기능을 끄십시오

침실에 위치할 CPAP 기기를 선택하세요. 이 앱은 Home Assistant, MQTT, Node-RED 및 n8n과 호환됩니다. "나이트" 및 "히스토리" 화면에서 두 기기의 데이터를 함께 확인할 수 있습니다.

<img src="Images/homeOnly.png" width="384" alt="선택된 기기만 켜져 있습니다. &quot;홈&quot; 옵션만 선택되어 있고 &quot;여행&quot; 옵션은 선택 해제되어 있습니다.">

1. <strong>설정 → 스마트 홈</strong>을 엽니다. 홈 루틴을 실행하는 연결을 선택합니다.
2. <strong>기기</strong>을 터치하고 <strong>선택된 장치만</strong>를 켜세요.
3. <strong>단 하나의 장치를 사용하세요</strong> 항목 아래에서 <strong>집에서 쓰는 기기만</strong>를 누릅니다. 기기에 이름을 지정하지 않은 경우, 모델명을 찾아보세요.
4. 취침 시간은 <strong>치료 시작</strong>에서 확인하고, 기상 시간은 <strong>치료 종료</strong>에서 설정합니다. <strong>저장</strong>을 탭하세요. 연결 설정에서 동일한 이벤트 스위치가 켜져 있어야 합니다. 각 홈 연결에 대해 이 과정을 반복합니다.
5. <strong>스마트 홈</strong>으로 돌아가서, <strong>자동화 시뮬레이터</strong>를 엽니다. 여행용 기기에 저장된 수면 설정을 선택합니다. <strong>기계를 제외</strong>을 찾아보세요. 이 미리보기 기능은 아무런 데이터도 전송하지 않습니다. <strong>테스트 이벤트</strong>는 실제 작동 방식을 시뮬레이션할 수 있습니다.

새로운 기기는 사용자가 선택하기 전까지는 작동하지 않습니다. 이 설정은 기기에 연결되어 있으므로, 침실용 기기를 여행에 가져갈 경우, 출발 전에 이 목록에서 해당 기기를 끄도록 하십시오. HMS-CPAP은 모든 실시간 세션을 하나의 옵션으로 통합합니다. Transcend Micro 모델은 저장된 보고서만 공유할 수 있습니다.

<a name="trace-a-missed-routine"></a>

## 미흡한 일정을 추적하라

다음 항목들을 순서대로 확인하여, 신호가 중단된 지점을 파악하십시오.

<img src="Images/trace.png" width="384" alt="&quot;세션 종료&quot; 메시지가 표시되면 &quot;스마트 홈 업데이트 발송&quot; 메시지가 나타나는지 확인하고, Home Assistant에서 자동화 설정을 확인하십시오.">

1. <strong>OpenSnooze 앱이 이를 감지했습니까?</strong> <strong>설정 → 연결 및 활동 → 최근 활동</strong>에서, 예상 시간에 <strong>치료 시작</strong> 또는 <strong>치료 종료</strong>를 확인하십시오. 블루투스 연결이 끊어진 것은 작동 중단으로 간주되지 않습니다. OpenSnooze 앱이 화면에서 사라졌다면 다시 실행하십시오.
2. <strong>휴대폰에서 전송되었나요?</strong> <strong>스마트 홈 업데이트 전송</strong>, <strong>다시 보내기를 기다리고 있습니다</strong> 또는 <strong>배달 실패</strong>를 찾아보세요. <strong>설정 → 스마트 홈 →</strong> 목적지 아래에 있는 스위치를 확인하십시오. 저장된 보고서는 놓친 세션 변경 사항을 다시 재생하지 않고도 나중에 도착할 수 있습니다.
3. <strong>Home Assistant에 해당 정보가 제대로 전달되었나요?</strong> 휴대폰의 <strong>업데이트</strong> 시간 및 이벤트 유형을 확인합니다. 필요한 경우 <strong>연결 확인</strong>을 전송합니다. 이는 Home Assistant로의 연결 경로를 확인하는 과정입니다. 세션 이벤트만 감지하도록 설정된 루틴은 이 과정을 무시해야 합니다.
4. <strong>어떤 프로그램이 실행되었나요?</strong> 해당 시간대의 자동화 설정 [추적 기록](https://www.home-assistant.io/docs/automation/testing/)을 엽니다. 선택된 전화번호, 이벤트 유형, 시간 범위 및 각 조건을 확인하십시오. 자동화된 블라인드 작동 문제를 해결하는 동안에는 최종 작업을 수동으로 실행하지 마십시오.

[모든 사용 안내](README.md)

---

<p align="center">
  <a href="../../../Guides/HomeAssistant.md">English</a>&nbsp; <a href="../../bg/Guides/HomeAssistant.md">Български</a>&nbsp; <a href="../../de/Guides/HomeAssistant.md">Deutsch</a>&nbsp; <a href="../../es/Guides/HomeAssistant.md">Español</a>&nbsp; <a href="../../fr/Guides/HomeAssistant.md">Français</a>&nbsp; <a href="../../it/Guides/HomeAssistant.md">Italiano</a>&nbsp; <a href="../../ja/Guides/HomeAssistant.md">日本語</a><br>
  <strong>한국어</strong>&nbsp; <a href="../../pt/Guides/HomeAssistant.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/HomeAssistant.md">Русский</a>&nbsp; <a href="../../fi/Guides/HomeAssistant.md">Suomi</a>&nbsp; <a href="../../uk/Guides/HomeAssistant.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/HomeAssistant.md">简体中文</a>
</p>
