# 스마트 홈 연결 기능

[모든 사용 안내](README.md) · [Home Assistant](#local-home-assistant-integration) · [MQTT](#mqtt-and-home-assistant-discovery) · [Webhooks](#other-webhooks) · [테스트 이벤트](#test-events) · [메시지 형식](#message-format)

<a name="set-up-a-destination"></a>

## 목적지 설정하기

> [!IMPORTANT]
> <strong>테일스케일(Tailscale)을 Home Assistant(Home Assistant)와 함께 사용하시나요?</strong> Home Assistant 앱은 OpenSnooze 업데이트가 차단되어도 정상적으로 작동할 수 있습니다. <strong>설정 → 기기 및 서비스 안내 → OpenSnooze → 기기 옆의 톱니바퀴 → Tailscale 장치 연결 허용</strong>를 열고, <strong>연결 확인과 함께 페어링을 진행합니다</strong>을 선택하여 iPhone 또는 iPad의 IP 주소를 확인하지 않고도 기기를 인증할 수 있습니다. [다음 단계를 따르세요](HomeAssistant.md#when-home-assistant-opens-but-updates-are-missing).

<strong>재설치하시겠습니까?</strong> 앱을 새로 설치하면 자동 전송 및 AirSense 모니터링이 일시 중단됩니다. 키체인에 페어링 정보나 설정된 목적지 정보가 남아있더라도 마찬가지입니다. 각 목적지 설정을 확인하고 원하는 이벤트만 활성화하십시오. 일반적인 업데이트는 사용자가 설정한 기존 설정을 유지합니다.

<strong>로컬 HTTP 연결에서 업그레이드하시나요?</strong> [목적지 업데이트](HomeAssistant.md#secure-address) 매일 아침 또는 잠자리에 들기 전의 기존 습관에 의존하기 전에 다음 사항을 확인하십시오. 모든 웹훅은 이제 HTTPS를 사용해야 하며, 브로커는 MQTTS를 요구합니다.

환영 화면에서 <strong>설정 → 스마트 홈</strong> 또는 <strong>도움말 및 피드백 → 스마트 홈</strong>를 선택하세요. 필요한 만큼의 장치를 추가할 수 있습니다. 각 장치를 선택하여 해당 장치의 이벤트 및 설정을 구성하세요. <strong>이름 또는 주소 편집</strong>을 사용하여 장치의 이름을 변경하거나 수신기를 교체할 수 있습니다. 이름을 변경하면 대기 중인 업데이트는 유지됩니다. 주소 또는 인증 정보를 변경하면 대기 중인 업데이트가 삭제되고, 공유 설정이 초기화됩니다. MQTT 브로커를 변경하려면 해당 브로커의 인증 정보를 다시 입력해야 합니다. <strong>Home Assistant</strong>를 사용하여 일반 설정을 시작하거나, <strong>MQTT</strong>를 사용하여 대시보드 센서를 설정하거나, <strong>다른 웹호크</strong>을 사용하여 JSON 수신기를 설정할 수 있습니다. 새로운 블루투스 페어링이나 사용자 정의 통합은 필요하지 않습니다.

1. 목적지를 저장합니다. 기본적으로 모든 자동 전송 기능은 비활성화되어 있습니다. <strong>테스트 이벤트 → 연결 확인</strong>은 측정값 없이 간단한 테스트 신호를 보냅니다. 먼저 수신 동작을 확인하십시오.
2. 사용 시간, AHI (수면 무호흡 지수), 누출량, 점수 또는 마스크 사용 횟수 등을 선택할 수 있습니다. <strong>최신 기록 검토 및 전송</strong>에서 전송하기 전에 목적지와 측정값을 확인할 수 있습니다. 샘플 라이브러리는 기기 내부에 저장됩니다.
3. 선택적으로 <strong>저장할 때마다 보내기</strong> 기능을 활성화할 수 있습니다. 데이터 가져오기 검토 단계에서 개별 수동 전송을 건너뛸 수 있습니다. 자동 AirSense는 사용자 확인 없이 데이터를 저장합니다. 이렇게 하면 저장된 보고서에 최신 보고 날짜와 함께 데이터가 포함되며, 오래된 기록을 수동으로 가져오는 경우에도 적용됩니다. 데이터가 없는 날짜는 건너뛰고, 선택한 모든 측정값이 누락된 경우 아무것도 전송하지 않습니다. 가장 최근의 동일한 자동 결과는 표시되지 않습니다. 변경된 결과는 다시 전송할 수 있습니다.
4. <strong>치료 시작</strong>과 <strong>치료 종료</strong>는 알림 설정과 관계없이 독립적으로 작동합니다. 이 기능들은 AirSense 11 또는 HMS-CPAP에서 실시간 모니터링이 필요합니다. 처음 발생하는 연결 해제 및 재연결은 이벤트로 기록되지 않습니다. 오프라인 상태이거나 일시 중지된 iPhone은 변경 사항을 놓칠 수 있습니다. 자동 재시도는 최대 24시간 동안, 세션 이벤트는 90초 동안 유지됩니다. 새로운 세션 변경 사항은 이전의 변경 사항을 대체합니다. 데이터 전송은 iOS에서 실행 시간을 허용하는지에 따라 달라집니다. 이러한 이벤트는 편의 기능에만 사용하십시오.

## 기기, 알람 필터 및 배송 내역

- [집에서 사용하는 CPAP 기기를 선택하세요](HomeAssistant.md#keep-home-routines-off-when-traveling) <strong>스마트 홈 → 목적지 → 기기</strong> 아래에 있습니다. 시작 및 중지 기능을 각각 개별적으로 설정할 수 있습니다. 각 기능을 활성화한 후, 해당 기능을 전송할 수 있는 기기를 선택합니다. 필터링 기능을 켜면, 통합된 뷰는 수동으로 전송할 수 없습니다. 가져온 기기를 선택 가능하게 하려면, 먼저 보고서를 저장해야 합니다. HMS 라이브 세션은 단일 독립적인 소스를 사용합니다.
- 기존 설정에서는 기기 ID가 표시되지 않으며, 사용자가 직접 선택해야 합니다. 선택된 소스는 임의의, 해당 목적지에 특화된 `machine_id`과 `machine_type`를 전송합니다. [Home Assistant 연동 기능](https://github.com/swiftyspiffy/hass-opensnooze)은 실제 이벤트로부터 별도의 기기를 생성할 수 있습니다. MQTT 토픽은 변경되지 않습니다. 수신 장치는 이러한 필드를 기준으로 분기 처리를 할 수 있습니다. 주소를 편집하면 ID가 변경됩니다. 공유 옵션을 변경하면 해당 목적지로 예정된 데이터 전송이 취소됩니다.
- <strong>기상 필터</strong> 선택적으로 <strong>치료 종료</strong>를 특정 시간 범위와 측정된 세션 길이로 제한할 수 있습니다. 다른 수신기가 모든 이벤트를 받아야 하는 경우, 아침 루틴에는 별도의 수신기를 사용하십시오. 특정 이벤트를 필터링하면 연결된 시작/정지 센서가 계속 활성화될 수 있습니다. 유사한 필터를 세션 종료 알림 또는 지연된 요약에 개별적으로 적용할 수 있습니다.
- <strong>휴식 시간</strong>은 모든 알림과 목적지에 적용됩니다. 적시에 일시 중지를 해제하면 보류 중인 정지를 취소할 수 있습니다. 확인된 정지는 원래 설정된 정지 시간을 사용하여 기상 알림 시간을 설정합니다. 지연이 발생하면 추가적인 측정이 필요하며, 일시 중지 상태에서는 해당 정보가 누락될 수 있습니다. 즉각적인 이벤트의 경우 <strong>지연 없음</strong>로 설정해 두십시오.
- <strong>스마트 홈 → 자동화 시뮬레이터</strong> OpenSnooze는 현재 설정에 따라 저장된 특정 밤의 데이터를 미리 보여줍니다. 이 미리보기에서는 어떤 이벤트도 전송되지 않습니다. OpenSnooze는 중단 없는 모니터링과 치료 후 저장이라는 전제하에 작동하며, Home Assistant 및 기타 수신 장치는 자체 규칙에 따라 데이터를 처리합니다.
- <strong>스마트 홈 → 자동화 기록</strong>에서는 최근 세션 변경 내역, 전송 실패 건수, 시도 횟수, 재시도 횟수 및 결과 등을 보여줍니다. 문제 해결을 위해 대상(destination)별로 필터링하여 확인할 수 있습니다. 수신 확인은 영수증을 통해 가능합니다. 실제 동작 확인을 위해 수신자의 기록(trace)을 확인하십시오.

<a name="test-events"></a>

## 테스트 이벤트

저장된 목적지를 열고, <strong>테스트 이벤트</strong>을 탭한 다음, 예시를 선택하여 해당 목적지와 측정값을 확인합니다. <strong>테스트 이벤트를 전송</strong>을 탭하면 해당 데이터를 한 번만 전송할 수 있습니다. 연결 상태 확인, 연결/연결 해제, 세션 시작/종료, 실시간 스냅샷 전송, 또는 부분적인 밤, 전체 밤, 또는 누출이 발생한 밤 데이터를 전송하는 기능을 사용할 수 있습니다. 예시 데이터는 어제 날짜를 사용합니다. 공유 기능이 꺼져 있어도 예시 데이터는 임의의 측정값을 사용합니다. 예시 데이터는 사용자의 보고서를 읽거나, 밤 데이터를 저장하거나, 설정을 변경하거나, 오프라인 대기열에 추가하지 않습니다.

<strong>테스트 기능은 실제 작동을 유발하고 센서 값을 덮어쓸 수 있습니다.</strong> 기존 기록을 보호하려면 별도의 테스트 대상으로 설정하십시오. 메시지는 일반 이벤트 이름과 MQTT 토픽을 사용하며, `simulated: true`와 함께 새로운 이벤트 ID를 포함합니다. 웹훅 자동화는 이 플래그를 기준으로 필터링할 수 있습니다. 현재 Home Assistant 통합은 예시를 실제 이벤트로 처리합니다. 전체 테스트 전에 부분적인 테스트를 먼저 시도해 보세요. Home Assistant는 이전 날짜의 데이터를 건너뛰고, 완료된 날짜에 대한 부분적인 업데이트는 무시합니다. 센서 또는 수신기의 자동화 기록을 확인하여 실제로 실행된 내용을 확인하십시오.

<a name="home-assistant-webhooks"></a>

## Home Assistant 웹훅(Webhook) 기능

[Webhook trigger](https://www.home-assistant.io/triggers/webhook/)을 사용하여 자동화 설정을 만들고, "POST" 및 "로컬 접근" 옵션을 활성화한 후, 생성된 자동화의 전체 HTTPS URL을 OpenSnooze에 붙여넣습니다. 각 웹훅 ID는 하나의 자동화에 속합니다. `trigger.json.event_type`를 사용하여 작업을 선택할 수 있습니다. 테스트 후 자동화 실행 기록을 확인하십시오. 직접 실행되는 자동화는 실행 중에도 HTTP 200 응답을 반환할 수 있는데, 이는 Home Assistant가 차단되거나 알 수 없는 웹훅에 대해 보내는 응답과 동일합니다. OpenSnooze는 <strong>배송 확인 불가</strong>을 표시하며, 해당 응답에 대해 자동으로 재시도를 수행하지 않습니다.

완성된 수신기를 사용하려면, 새로운 자동화 설정에서 <strong>YAML 형식으로 편집하기</strong>의 [HomeAssistant.yaml](../../../Examples/HomeAssistant.yaml)을 사용하십시오. 저장하기 전에 자리 표시자를 임의로 생성된 고유 ID로 바꾸십시오. 테스트를 실행하면 Home Assistant 알림이 생성됩니다. 다른 메시지는 로컬 이벤트 `opensnooze_data`을 트리거합니다. 두 번째 자동화 설정에서는 `opensnooze_data`에 대한 이벤트 트리거를 사용하고, 이벤트 데이터 `{"type":"session_started"}`를 함께 사용하여, 예를 들어 조명을 어둡게 만드는 기능을 구현할 수 있습니다. 야간 수면 데이터는 `trigger.event.data.result`에서 확인할 수 있습니다.

<a name="local-home-assistant-integration"></a>

## 로컬 Home Assistant 연동 기능

[OpenSnooze 통합](https://github.com/swiftyspiffy/hass-opensnooze)은 로컬 웹훅, 장치, 이벤트 엔티티, 수면 치료 및 연결 상태를 나타내는 바이너리 센서, 실시간 데이터 및 야간 센서 기능을 제공합니다. 별도의 블루투스 연결은 필요하지 않습니다.

<strong>밤새기 쉬웠나요?</strong> 0.4.0 버전 이상의 통합 기능을 사용하는 경우, 저장된 대상 위치에서 <strong>이전 밤 다시 재생</strong>를 선택합니다. [기록된 세션을 캘린더에 저장하거나, 지금 바로 실시간 루틴을 실행할 수 있습니다](HomeAssistant.md#recover-a-missed-night). 실시간 이벤트 재생은 기본적으로 비활성화되어 있습니다. 활성화하려면 재생을 확인해야 합니다.

업데이트가 성공적으로 적용되었는지 확인하는 경우 HTTP 204 상태 코드가 표시됩니다. 다시 전송하기 전에 "<strong>배송 확인 불가</strong>" 또는 "[연결 상태를 확인하세요. Tailscale 및 Home Assistant Link 옵션을 확인하십시오](HomeAssistant.md#when-home-assistant-opens-but-updates-are-missing)"가 표시되는지 확인하십시오.

처음 연결하는 경우, 먼저 Home Assistant([통합 기능을 설치하세요](https://github.com/swiftyspiffy/hass-opensnooze#install))에 연결하십시오.

1. Home Assistant에서 <strong>설정 → 기기 및 서비스 안내 → OpenSnooze</strong>을 엽니다. iPhone 또는 iPad 옆에 있는 톱니바퀴 아이콘을 선택한 다음, <strong>페어링 코드를 표시합니다</strong>를 선택합니다. 초기 설정 과정에서도 해당 코드가 표시됩니다. 버전 0.3.0의 통합 기능은 해당 메뉴에서 선택 가능한 <strong>Tailscale 장치 연결 허용</strong> 및 <strong>Home Assistant Cloud (Link)</strong> 옵션을 추가합니다.
2. OpenSnooze 앱을 실행하고 <strong>설정 → 스마트 홈 → Home Assistant → 스캔 코드 QR</strong>을 탭합니다. 카메라를 사용하여 다른 화면에 표시된 코드를 스캔합니다. 하나의 기기에서 설정하는 경우, 주소를 복사하여 붙여넣으세요. 스캔 작업은 기기에서 수행됩니다. 스캔을 통해 개인 주소만 입력됩니다.
3. 목적지를 확인한 후 <strong>연결 저장</strong> 버튼을 누릅니다. 테스트를 보내기 전에 Home Assistant에서 설정을 완료하십시오. 치료 상태에 대한 세션 전환 기능을 모두 활성화합니다. 연결 변경 및 실시간 측정값은 각각 독립적인 스위치를 가지고 있습니다.

오프라인 대기열은 각 목적지에 대해 최대 64개의 자동 업데이트를 백업에서 제외된 파일로 저장하며, 이는 처음으로 잠금을 해제한 후에 사용할 수 있습니다. 재시도 시도는 각각 고유한 이벤트 ID를 유지합니다. 연결 공유 기능은 활성화되면 마지막으로 알려진 링크를 전송하며, 새로운 연결 시도 또는 4시간 동안의 지속적인 연결 후에는 링크를 새로 고칩니다. 연결 업데이트는 세션 변경과 관계없이 최대 90초 동안 재시도하며, 최신 링크 상태만 재시도됩니다. 새로운 프로세스는 새로운 블루투스 연결을 기다립니다. 수동 전송, 실시간 스냅샷, 테스트 및 센서 설정은 한 번만 시도할 수 있습니다. 목적지의 공유 설정을 변경하거나 삭제하면 해당 대기열이 초기화됩니다. 수신 장치는 응답이 손실되더라도 요청을 처리할 수 있으므로, 작업을 실행하기 전에 이벤트 ID를 기준으로 중복을 제거해야 합니다.

<a name="mqtt-and-home-assistant-discovery"></a>

## MQTT 및 Home Assistant 자동 검색 기능

`mqtts://broker.example.com:8883`과 같이 암호화된 브로커에 연결합니다. 브로커 운영자에게 TLS 포트를 확인하십시오. 별도의 계정을 사용하십시오. <strong>MQTT 세부 사항</strong>는 이 연결에 할당된 임의의 토픽을 보여줍니다. 해당 계정에게는 필요한 토픽과, 필요한 경우, 디스커버리 토픽에 대한 게시 권한만 부여하십시오.

Home Assistant를 사용하는 경우, [MQTT 통합 기능](https://www.home-assistant.io/integrations/mqtt/)을 기본 설정 접두사에서 디스커버리 기능을 활성화한 동일한 브로커에 연결합니다. <strong>센서 추가/갱신</strong>를 한 번 선택하고, OpenSnooze 장치가 나타날 때까지 기다린 후, "night" 명령을 전송합니다. 8개의 센서가 보고 날짜, 부분 상태, 사용량, AHI (수면 무호흡-저호흡 지수), 누출, 총 누출량, 점수 및 마스크 개수 정보를 제공합니다. 실시간 데이터 또는 연결 공유 설정을 변경한 경우, 디스커버리를 새로 고쳐 해당 센서들을 추가하십시오. 별도의 [이벤트 엔티티](https://www.home-assistant.io/integrations/event.mqtt/)은 세션 변경 사항을 표시합니다. 데이터가 누락되면 "알 수 없음"으로 표시됩니다. 센서는 48시간 동안 업데이트가 없으면 만료됩니다.

- 결과는 `opensnooze/<channel>/night`을 사용하고, 세션 변경은 `opensnooze/<channel>/session`를 사용하며, 실시간 스냅샷은 "live" 접미사를 사용하고, 연결 변경은 "connection" 접미사를 사용하며, 연결 확인은 `opensnooze/<channel>/test`을 사용합니다. 메시지는 보존 없이 QoS 1을 사용합니다. 구독자는 온라인 상태여야 합니다. 자동화 기능은 중복 전송을 허용해야 합니다.
- `homeassistant/device/opensnooze_<channel>/config`에 표시된 기기 설명만 유지됩니다. 삭제하고 싶으시다면 <strong>센서 제거</strong>를 선택한 후 삭제를 진행하십시오. 이는 구독자가 기록한 이력 정보는 삭제하지 않습니다.

<a name="other-webhooks"></a>

## 기타 웹훅 설정

HTTPS JSON POST 방식을 사용하여 HTTP 2xx 응답을 받는 개인용 엔드포인트를 사용합니다. [Node-RED](https://cookbook.nodered.org/http/post-json-data-to-a-flow)을 가져온 후, [Node-RED.json](../../../Examples/Node-RED.json)에서 자리 표시자 경로를 긴 무작위 값으로 대체하고, 네트워크 접근을 제한한 다음, 배포합니다. 스위치 출력은 순서대로 "밤", "시작", "종료", "테스트", "연결" 및 "실시간"입니다. "테스트" 출력에만 디버그 노드가 있으며, 이 노드는 이벤트 이름만 표시합니다.

### n8n

1. [n8n.json](../../../Examples/n8n.json) 가져오기. <strong>OpenSnooze 앱을 다운로드 받으세요</strong> 열기. 경로에 있는 자리 표시자를 임의의 긴 값으로 바꾸고, 신뢰할 수 있는 클라이언트만 접근하도록 제한하십시오. 접근 가능한 웹훅 URL을 아는 사람은 누구나 이를 실행할 수 있습니다.
2. 작업 흐름을 게시합니다. HTTPS 주소 [제조사 웹사이트 주소](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.webhook/)을 <strong>설정 → 스마트 홈 → 다른 웹호크</strong>에 복사합니다. 저장하고 <strong>테스트 이벤트 → 연결 확인</strong>을 선택합니다.
3. <strong>Night saved</strong>, <strong>치료 시작</strong>, <strong>치료 종료</strong>, <strong>연결 상태가 변경되었습니다</strong> 또는 <strong>실시간 측정값</strong> 이후의 동작을 연결합니다. <strong>수신된 테스트 결과</strong>은 별도로 설정하십시오. 입력에서 `$json.body.usage_minutes`과 같은 값을 읽고, 모든 선택 필드가 존재하는지 확인하십시오. 성공적인 응답은 라우팅 정보만 포함합니다.

이 워크플로우는 버전 1의 6가지 이벤트 유형을 지원하며, 알 수 없는 이벤트 또는 버전의 경우 HTTP 400 오류를 반환합니다. 실행 기록 저장은 비활성화되어 있지만, n8n은 [실행 데이터 삭제하기](https://docs.n8n.io/hosting/scaling/execution-data/) 이전 단계에서 요청 본문을 일시적으로 저장할 수 있습니다. 건강 데이터를 전송하기 전에 보존 기간, 백업 및 접근 권한을 확인하십시오.

<a name="message-format"></a>

## 메시지 형식

두 가지 전송 방식 모두 동일한 버전의 JSON 형식을 사용합니다. 아래에 제시된 값들은 시뮬레이션된 데이터입니다.

```json
{
  "version": 1, "event_type": "night_saved", "time": "2026-10-19T14:15:00Z",
  "date": "2026-10-18", "partial": false,
  "usage_minutes": 411, "ahi": 1.4, "leak_l_min": 8.5, "score": 93, "mask_count": 3
}
```

`time`은 이벤트 발생 시각(UTC)이며 `date`는 원본 보고서의 날짜입니다. 사용 시간은 치료 시간이고 AHI는 시간당 이벤트 수입니다. 총 누출량에는 `leak_l_min` 대신 `total_leak_l_min`을 사용합니다. 선택하지 않았거나 누락된 측정값은 제외합니다. 세션 변경 및 연결 확인에는 야간 측정값이 포함되지 않습니다. 자동 전송과 테스트 이벤트에는 고유한 `event_id`가 포함되며 HTTP 헤더 `Idempotency-Key`로도 전송됩니다. 연결 업데이트에는 `connected`가 포함됩니다. 실시간 메시지에는 분당 최대 두 번 `pressure_cm_h2o`, `live_leak_l_min`, `respiratory_rate`, `tidal_volume_ml`, `minute_ventilation_l_min` 항목이 포함될 수 있습니다.

주소 및 인증 정보는 이 장치의 키체인에 저장됩니다. 로컬 네트워크를 포함하여 HTTPS 또는 MQTTS 연결이 필요합니다. 기존에 암호화되지 않은 설정은 편집 가능합니다. 안전한 연결 지점이 제공될 때까지 자동 전송, 재시도 및 테스트는 일시 중지됩니다. 웹훅은 리디렉션을 따르지 않습니다. OpenSnooze는 선택한 대상으로 직접 데이터를 전송하며, 계정 정보, 하드웨어 ID, 원시 데이터 및 HealthKit 데이터를 포함하지 않습니다. 대상 시스템은 데이터를 기록하거나 보관할 수 있습니다. 공유 설정은 보고서 변경 사항에도 유지됩니다. <strong>연결 삭제</strong>을 누르면 향후 전송이 중단되고 저장된 인증 정보가 삭제됩니다.

[모든 사용 안내](README.md)

---

<p align="center">
  <a href="../../../Guides/SmartHome.md">English</a>&nbsp; <a href="../../bg/Guides/SmartHome.md">Български</a>&nbsp; <a href="../../de/Guides/SmartHome.md">Deutsch</a>&nbsp; <a href="../../es/Guides/SmartHome.md">Español</a>&nbsp; <a href="../../fr/Guides/SmartHome.md">Français</a>&nbsp; <a href="../../it/Guides/SmartHome.md">Italiano</a>&nbsp; <a href="../../ja/Guides/SmartHome.md">日本語</a><br>
  <strong>한국어</strong>&nbsp; <a href="../../pt/Guides/SmartHome.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/SmartHome.md">Русский</a>&nbsp; <a href="../../fi/Guides/SmartHome.md">Suomi</a>&nbsp; <a href="../../uk/Guides/SmartHome.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/SmartHome.md">简体中文</a>
</p>
