# OpenSnooze 호환성

<p align="center">
  <a href="../../COMPATIBILITY.md">English</a>&nbsp; <a href="../bg/COMPATIBILITY.md">Български</a>&nbsp; <a href="../de/COMPATIBILITY.md">Deutsch</a>&nbsp; <a href="../es/COMPATIBILITY.md">Español</a>&nbsp; <a href="../fr/COMPATIBILITY.md">Français</a>&nbsp; <a href="../it/COMPATIBILITY.md">Italiano</a>&nbsp; <a href="../ja/COMPATIBILITY.md">日本語</a><br>
  <strong>한국어</strong>&nbsp; <a href="../pt/COMPATIBILITY.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../ru/COMPATIBILITY.md">Русский</a>&nbsp; <a href="../fi/COMPATIBILITY.md">Suomi</a>&nbsp; <a href="../uk/COMPATIBILITY.md">Українська</a>&nbsp; <a href="../zh-Hans/COMPATIBILITY.md">简体中文</a>
</p>

[OpenSnooze](../README.ko.md) · [사용 안내](Guides/README.md) · [도움말](SUPPORT.md) · [개인정보 처리방침](PRIVACY.md)

이 앱을 사용하려면 iOS 또는 iPadOS 18 이상이 설치된 iPhone 또는 iPad이 필요합니다. 선택 사항인 Apple Watch 앱을 사용하려면 페어링된 iPhone과 watchOS 11 이상이 필요합니다. 기기 없이 앱을 사용해 보고 싶으신 경우, 시작 화면에서 <strong>예시 기록 살펴보기</strong>을 선택하세요.

## 어떤 기기를 사용할 수 있나요?

### ResMed AirSense 11

[블루투스를 통해 연결하기](Guides/Machines.md#airsense-11-pairing) 최대 14일까지의 데이터를 확인하거나, 새로운 데이터를 자동으로 저장할 수 있습니다. 기기가 연결되어 있는 동안 실시간 세션 업데이트를 제공합니다.

<strong>myAir 또는 Home Assistant를 블루투스를 통해 이미 사용하고 계신가요?</strong> AirSense 11 기기를 OpenSnooze와 연결하는 경우, 기존 연결이 대체될 수 있습니다. 스캔 기능만으로는 연결 상태가 변경되지 않습니다. 연결을 유지하려면 파일을 가져오거나 기존 HMS-CPAP 서버를 사용하십시오.

AirSense 11 요약 정보에는 사용 시간, 마스크 교체 주기, 압력, 누출량, 그리고 시간당 이벤트 횟수 등이 포함됩니다 (해당 정보가 있는 경우). OpenSnooze는 이러한 측정값을 기반으로 [점수를 예측합니다](Guides/Nights.md#opensnooze-estimate) 기능을 수행할 수 있습니다. 향후 세션 동안 그래프를 수집하려면 <strong>실시간 측정값</strong> 및 <strong>밤별 그래프 저장</strong> 기능을 활성화하십시오.

### Philips DreamStation 2

[실험용 블루투스](Guides/Machines.md#dreamstation-2) · iPhone, iPad 또는 Mac에서 완료된 치료 세션을 불러올 수 있습니다. 실험적 기능이며 실시간 데이터는 표시되지 않습니다. 페어링하면 DreamMapper 또는 다른 기기와 연결이 바뀔 수 있습니다. 페어링하지 않고도 검색할 수 있습니다.

세션 요약이 필요합니다. 세부 기록은 선택 사항입니다. 지원되지 않는 순응도 기록이 있으면 읽기를 중지합니다.

### Transcend Micro

[블루투스를 통해 완료된 수면 기록을 확인하세요](Guides/Machines.md#getting-data-in) 치료 후. 기기의 펌웨어 버전에 따라 제공되는 측정 항목이 달라질 수 있습니다. 실시간 세션 업데이트 기능은 제공되지 않습니다.

### ResMed AirMini

Bluetooth로 받은 1분 간격의 누출 측정값은 L/s에서 L/min으로 변환됩니다. 같은 날의 원본 보고서와 비교하세요. 단위가 없는 JSON 파일은 계속 L/min으로 해석합니다.

[사용 로그 가져오기](Guides/Machines.md#experimental-usage-log) 파일에 일련번호가 포함될 수 있습니다. 기기에서 최대 30일분을 읽습니다. 모의 데이터로만 테스트했습니다.

[영어 대시보드 화면 캡처 이미지를 가져오기](Guides/Machines.md#airmini)에서 값을 직접 입력하거나, airmini-sync JSON 파일을 사용하십시오. iPhone과 iPad에서는 iOS가 접근을 허용하는 경우 치료 후 AirMini의 데이터를 Bluetooth로 읽는 실험 기능을 사용할 수 있습니다. 실시간 데이터는 지원하지 않습니다.

### HMS-CPAP 및 CpapDash

[HTTPS를 통해 서버에 연결합니다](Guides/Machines.md#getting-data-in) 최대 365일치의 일일 요약 정보와 90일치의 상세 수면 데이터를 확인할 수 있습니다. 실시간 업데이트 기능은 <strong>이 세션 보기</strong> 앱이 실행 중이고 화면이 켜져 있는 동안만 작동합니다.

<a name="which-files-can-i-open"></a>

## 어떤 파일을 열 수 있나요?

환영 화면에서 <strong>파일에서 가져오기</strong>을 선택하거나 <strong>설정 → 보고서 및 파일</strong>에서 해당 옵션을 찾으세요. 저장하기 전에 날짜와 연결할 기기(머신) 정보를 확인하십시오.

- <strong>[myAir 계정 ZIP 파일](SUPPORT.md#myair-account-zip)</strong>에는 매일 밤의 요약 정보, 점수, 마스크 사용 횟수, 달성 내역, 그리고 누락 및 호흡 관련 이벤트 발생률이 포함됩니다. 하지만 개별 이벤트 발생 시간은 포함되지 않습니다.
- <strong>[myAir 수면 치료 보고서 PDF](SUPPORT.md#myair-sleep-therapy-pdf)</strong>에는 인쇄된 요약 정보가 포함되어 있습니다. OpenSnooze는 차트 데이터를 기반으로 사용 기간을 최대 365일까지, 이벤트 발생 빈도를 시간당 최대 30회까지 추정합니다. 원본 영어 PDF 파일(1페이지)을 사용하십시오.
- <strong>[myAir JSON](Guides/Machines.md#getting-data-in)</strong> 호환되는 버전 1 형식의 보고서를 통해 매일 밤의 수면 데이터를 가져옵니다.
- <strong>[AirMini JSON](Guides/Machines.md#airmini)</strong> airmini-sync `sleep_data.json` 파일에는 수면 시간, 호흡 패턴, 압력 및 누출 정보 등이 포함될 수 있습니다.
- <strong>[OpenSnooze JSON 또는 CSV](Guides/Daily.md#backup-and-restore)</strong> 저장된 보고서를 복원하며, JSON 파일에서 상세 정보 또는 CSV 파일에서 일일 총합 데이터를 불러옵니다. 예약 관련 PDF 파일은 공유를 위해 제공됩니다.

## 다른 어떤 기기를 연결할 수 있나요?

- [Apple Health](Guides/Daily.md#sleep-stages) 저장된 수면 기록에서 시간대가 겹치는 경우, 수면 단계를 추가합니다. 이 앱은 자체적으로 CPAP 보고서를 생성할 수 없습니다.
- [근접 동기화](Guides/Devices.md#sync-iphone--ipad) iPhone과 iPad에서 저장된 보고서를 공유할 수 있으며, 두 기기를 동일한 기기에 연결하지 않아도 됩니다.
- [Home Assistant](Guides/HomeAssistant.md), [MQTT, Node-RED 및 n8n](Guides/Workflows.md)는 선택된 측정값 또는 이벤트를 수신할 수 있습니다. 실시간 이벤트는 실시간 데이터 소스가 필요하며, 데이터 전송이 지연되거나 누락될 수 있습니다.

다른 모델이나 파일 형식의 경우, 시작 화면에서 <strong>지원 기기</strong> 또는 <strong>지원 앱 및 파일</strong> 아래의 <strong>요청</strong>을 터치하세요. 해당 기기 모델에 대한 자세한 도움말은 [제조사 사용 설명서](Guides/Hardware.md)를 참조하십시오.
