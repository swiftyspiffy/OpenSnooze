# 다른 도구 연결하기

[모든 사용 안내](README.md) · [Node-RED](#bedtime-lamp) · [n8n](#nightly-log) · [MQTT](#mqtt-dashboard)

각 설정 항목은 <strong>설정 → 스마트 홈</strong>에서 별도의 스위치로 관리됩니다. 자동 공유 기능을 먼저 끄십시오. 공유하고 싶은 측정값만 선택하십시오. 주소는 비공개로 유지하고, 신뢰할 수 있는 수신기를 사용하십시오. <strong>연결 확인</strong> 기능은 보고서를 전송하지 않고 경로를 테스트합니다. 다른 테스트 기능은 가상의 측정값을 사용하지만, 실제 기능을 실행할 수 있습니다.

<a name="bedtime-lamp"></a>

## 취침등

Node-RED을 사용하여 조광 기능을 지원하는 램프를 이미 제어하고 있는 경우에 이 기능을 사용하십시오. [AirSense 11과 Keep 연결 기능](Machines.md#airsense-11-pairing)과 같은 실시간 세션 정보가 필요합니다. 매일 밤 측정하는 과정은 필요하지 않습니다.

<img src="Images/lamp.png" width="384" alt="세션이 시작되면, 테스트 이벤트는 건너뛰고 실제 이벤트 발생 시 램프 밝기를 15%로 조절합니다.">

1. [Node-RED 흐름](../../../Examples/Node-RED.json) 파일을 가져옵니다. <strong>Choose a private path</strong>에서 자리 표시자를 임의의 긴 값으로 바꿉니다. 네트워크 접근을 제한하고 배포합니다.
2. OpenSnooze 앱에서 <strong>설정 → 스마트 홈 → 다른 웹호크</strong>을 선택합니다. 해당 경로의 전체 HTTPS 주소를 복사하여 붙여넣고, 이름을 "취침등"으로 지정한 후 <strong>연결 저장</strong>을 누릅니다.
3. <strong>취침등 → 테스트 이벤트 → 연결 확인 → 테스트 이벤트를 전송</strong>을 엽니다. Node-RED의 디버그 사이드바에서 `test`를 찾습니다.
4. 다음 순서에 따라, <strong>Night / Start / End / Test / Connection / Live</strong>의 <strong>두 번째</strong>번 출력을 임시 디버그 노드에 연결하고, 해당 노드에서 `msg.payload.event_type`만 표시하도록 설정합니다. 그런 다음, <strong>테스트 이벤트 → 치료 시작</strong>를 배포하고 실행합니다. 예상되는 결과는 `session_started`입니다.
5. 임시 노드를 [스위치 노드](https://nodered.org/docs/user-guide/nodes#switch)로 대체합니다. 이 노드는 `msg.payload.simulated` 및 <strong>is null</strong> 조건을 만족하는 메시지만 통과시킵니다. 실제 이벤트의 경우 이 필드는 생략됩니다. 테스트 이벤트의 경우 이 값을 `true`로 설정합니다. 전환 후, 수신되는 데이터(payload)를 기존 램프 제어 시스템이 예상하는 명령으로 대체합니다. 예를 들어, 고정된 15% 밝기 값을 사용할 수 있습니다. 고정된 값은 메시지가 두 번 도착하는 경우에도 안전하게 반복 사용할 수 있습니다.
6. 시뮬레이션 시작을 실행하고 반복합니다. 램프의 상태는 변하지 않아야 합니다. OpenSnooze 프로그램에서, <strong>실시간 이벤트</strong> 항목 아래의 <strong>치료 시작</strong>을 해당 설정으로 켜십시오. 다음 실제 사용 시에 램프 상태를 확인하십시오.

만약 사용하시는 기기를 낮잠 시에도 사용하신다면, 램프 흐름 설정에 "저녁 시간" 조건을 추가해 주세요.

<a name="nightly-log"></a>

## 야간 사용 기록

n8n을 사용하여 보고서 날짜별로 한 행씩 기록하도록 설정합니다. 이 예시는 단일 장비를 기준으로 합니다. 동일한 날짜의 서로 다른 장비에서 생성된 보고서가 서로 덮어쓸 수 있습니다. 데이터를 볼 수 있는 사용자를 포함하는 비공개 [n8n 프로젝트](https://docs.n8n.io/data/data-tables/) 그룹을 선택하십시오.

<img src="Images/nightlyLog.png" width="384" alt="12월 21일의 단일 기록에서, 6시간 30분은 n8n에서 6.5시간으로 표시됩니다.">

1. [제공된 n8n 워크플로우를 설정합니다](SmartHome.md#n8n)을 확인하고 연결 상태를 점검하십시오. 해당 프로젝트에서, `night`라는 이름의 텍스트 열과 `hours`이라는 이름의 숫자 열을 포함하는 데이터 테이블을 생성하십시오.
2. <strong>Night saved</strong>의 [정상적인 출력 결과](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.respondtowebhook/)에 [Filter](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.filter/)을 연결합니다. 부울 조건을 사용하여 다음 표현식이 참이 되도록 설정합니다. 이 설정은 테스트 데이터와 누락된 사용 데이터를 제외하고, 보고된 0 값을 유지합니다.

   ```js
   {{ $json.body.simulated !== true && !!$json.body.date && typeof $json.body.usage_minutes === 'number' }}
   ```

3. 필터를 [데이터 테이블 노드](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.datatable/rows/)에 연결합니다. <strong>Row → Upsert</strong>를 선택하고, 생성한 테이블을 지정합니다. `night`을 `{{ $json.body.date }}`와 연결합니다. `night`를 동일한 값으로 매핑하고, `hours`을 `{{ $json.body.usage_minutes / 60 }}`과 연결합니다. 워크플로우를 게시합니다.
4. 저장된 OpenSnooze 설정 위치에서 <strong>테스트 이벤트 → 완성된 밤</strong>을 전송합니다. 표는 비어 있어야 합니다. 그런 다음 <strong>매일 결과</strong>에서 <strong>사용 시간</strong>만 선택합니다. <strong>최신 기록 검토 및 전송</strong>을 탭하여 날짜와 목적지를 확인하고, 준비가 되면 실제 보고서를 전송합니다.
5. 날짜와 시간을 확인하려면 표를 참조하십시오. 동일한 보고서를 다시 보내면 해당 행이 업데이트됩니다. 이 기능을 자동으로 활성화하려면 <strong>저장할 때마다 보내기</strong>을 선택하십시오.

일부 밤의 데이터는 다음 저장 시 변경될 수 있습니다. 전체 보고서만 기록하려면 필터 식에 "`&& $json.body.partial === false`"을 추가하십시오. 워크플로우가 데이터를 실제로 기록하기 전에 테이블 자체가 먼저 반응하므로 테이블을 직접 확인하십시오.

<a name="mqtt-dashboard"></a>

## MQTT 대시보드

MQTT 브로커로부터 JSON 데이터를 읽어올 수 있는 대시보드를 사용하는 경우, 이 기능을 활용하십시오.

<img src="Images/mqtt.png" width="384" alt="사용 시간, 검토 내용을 확인하고, 가장 최근의 수면 데이터를 전송한 후, 대시보드에서 동일한 사용 시간을 확인하십시오.">

1. <strong>설정 → 스마트 홈 → MQTT</strong>에 증권사 주소와 지정된 계정 정보를 입력하고, <strong>연결 저장</strong> 버튼을 누릅니다. `mqtts://`을 사용하여 증권사의 TLS 포트를 사용합니다.
2. 저장된 경로를 열고 <strong>MQTT 세부 사항</strong>을 확장합니다. "`/#`"로 끝나는 항목을 복사합니다. 앱에 해당 채널에 게시할 수 있는 권한을 부여하고, 대시보드에서 해당 정보를 읽을 수 있는 권한을 부여합니다.
3. 먼저 대시보드 구독자를 시작합니다. <strong>테스트 이벤트 → 연결 확인</strong>을 보내고, 주제 이름이 `/test`으로 끝나는 항목에서 `test`를 찾습니다. 브로커는 이러한 메시지를 나중에 구독하는 사용자를 위해 보관하지 않습니다.
4. 대시보드에서는 마지막 "`/#`"을 "`/night`"로 바꾸십시오. 보고서의 "`date`", "`usage_minutes`" 및 "`partial`" 플래그를 표시하십시오. "`simulated`"이 참인 경우 메시지는 무시하십시오. 측정값이 누락된 경우 대시(-)를 표시하십시오.
5. OpenSnooze 앱에서 <strong>사용 시간</strong>을 선택하고, 필요 없는 항목은 모두 삭제한 후 <strong>최신 기록 검토 및 전송</strong>을 누릅니다. <strong>저장할 때마다 보내기</strong>을 활성화하기 전에 대시보드에서 날짜와 값을 확인하십시오.

실시간 루틴을 사용하려면 `/session`에 구독하고, 두 세션 전환 기능을 활성화하세요. 더 많은 옵션은 [메시지 필드](SmartHome.md#message-format)와 [MQTT 자동 검색 기능](SmartHome.md#mqtt-and-home-assistant-discovery)을 참조하십시오.

[모든 사용 안내](README.md)

---

<p align="center">
  <a href="../../../Guides/Workflows.md">English</a>&nbsp; <a href="../../bg/Guides/Workflows.md">Български</a>&nbsp; <a href="../../de/Guides/Workflows.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Workflows.md">Español</a>&nbsp; <a href="../../fr/Guides/Workflows.md">Français</a>&nbsp; <a href="../../it/Guides/Workflows.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Workflows.md">日本語</a><br>
  <strong>한국어</strong>&nbsp; <a href="../../pt/Guides/Workflows.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Workflows.md">Русский</a>&nbsp; <a href="../../fi/Guides/Workflows.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Workflows.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Workflows.md">简体中文</a>
</p>
