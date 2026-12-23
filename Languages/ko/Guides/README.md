# OpenSnooze 사용 안내

<p align="center">
  <a href="../../../Guides/README.md">English</a>&nbsp; <a href="../../bg/Guides/README.md">Български</a>&nbsp; <a href="../../de/Guides/README.md">Deutsch</a>&nbsp; <a href="../../es/Guides/README.md">Español</a>&nbsp; <a href="../../fr/Guides/README.md">Français</a>&nbsp; <a href="../../it/Guides/README.md">Italiano</a>&nbsp; <a href="../../ja/Guides/README.md">日本語</a><br>
  <strong>한국어</strong>&nbsp; <a href="../../pt/Guides/README.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/README.md">Русский</a>&nbsp; <a href="../../fi/Guides/README.md">Suomi</a>&nbsp; <a href="../../uk/Guides/README.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/README.md">简体中文</a>
</p>

[OpenSnooze로 돌아가기](../../README.ko.md) · [호환성 확인](../COMPATIBILITY.md) · [도움말](../SUPPORT.md)

<strong>OpenSnooze를 처음 사용하시나요?</strong> 환영 화면에서 <strong>예시 기록 살펴보기</strong>를 선택하여 기기를 연결하지 않고도 그래프를 미리 보실 수 있습니다. 준비가 되셨다면, [기기를 연결하거나 보고서를 가져오세요](Machines.md#getting-data-in)을 누르세요.

앱에서 <strong>설정 → 사용 안내</strong>을 열어 아래의 19가지 사용 가이드 항목을 검색하고, 각 단계를 완료하면 체크 표시를 하고 해당 화면으로 이동할 수 있습니다. <strong>가이드 제공</strong>가 나타나면 탭하여 다음 기능을 강조 표시합니다. 그림을 탭하면 확대하여 볼 수 있습니다. 예시는 샘플 데이터를 사용하며, 실제 설정은 변경되지 않습니다.

## 취침 준비하기

- [AirSense 11의 밤 기록 자동 저장하기](Machines.md#airsense-11-pairing)
- [가정용과 여행용 기기의 기록을 한곳에서 보기](Machines.md#multiple-machines)
- [iPhone과 iPad 동기화하기](Devices.md#sync-iphone--ipad)
- [치료 중 침대 옆에 은은한 시계 띄우기](Nights.md#bedside-mode)
- [마스크, 호스, 소모품 점검 알림 받기](Daily.md#equipment-reminders)

<strong>오늘 준비됨</strong>에서는 AirSense 연결 상태, 자동 저장 설정, 알림 접근 권한 및 스마트 홈 연결 정보를 확인할 수 있습니다. 각 항목을 확인하려면 해당 행을 터치하세요. 설정된 항목 옆에는 체크 표시가 나타납니다. [연결 확인](SmartHome.md#test-events)를 사용하여 정상적으로 작동하는지 테스트해 보세요.

## 아침에 일어나 밤 동안의 수면 데이터를 확인하기

- [아침 알림에 표시할 측정값 선택하기](Daily.md#morning-notification)
- [화요일과 금요일에 요약 받기 또는 주간 요약 받기](Daily.md#scheduled-reports)
- [Siri에게 최근 결과를 읽어 달라고 요청하기](Daily.md#ask-siri)
- [수면 단계와 기기 사용 시간 비교하기](Daily.md#sleep-stages)
- [누락된 밤 기록 찾기](Daily.md#missing-night)
- [진료에 사용할 30일간의 PDF 보고서 만들기](Daily.md#appointment-report)
- [휴대폰을 바꾸기 전에 보고서 백업하기](Daily.md#backup-and-restore)

## 스마트 홈 및 기타 도구

- [일어날 때 Home Assistant로 블라인드 올리기](HomeAssistant.md#morning-shades)
- [잠들기 전 문 잠금 상태와 차고 문 확인하기](HomeAssistant.md#bedtime-door-check)
- [여행 중 집의 자동화가 실행되지 않도록 하기](HomeAssistant.md#keep-home-routines-off-when-traveling)
- [자동화가 실행되지 않은 이유 확인하기](HomeAssistant.md#trace-a-missed-routine)
- [잠자리에 들 때 Node-RED로 조명 어둡게 하기](Workflows.md#bedtime-lamp)
- [매일 밤 사용 시간을 n8n에 기록하기](Workflows.md#nightly-log)
- [MQTT 대시보드에 결과 표시하기](Workflows.md#mqtt-dashboard)

## 참고 정보

| 주제 | 이 가이드에서 무엇을 찾을 수 있을까요? |
| --- | --- |
| [기기 및 데이터 가져오기](Machines.md) | 블루투스 페어링, myAir 파일, AirMini 스크린샷, HMS-CPAP 및 병합 기록 |
| [기기 사용 설명서](Hardware.md) | 각 기기에 대한 제조업체의 사용 설명서 및 기술 지원 정보 |
| [야간 보고서](Nights.md) | 점수, 그래프, 일지 기록, 장비 정보, 침대 옆 모드 및 알림 기능 |
| [장치 및 설정](Devices.md) | 근처 기기 동기화, iPhone Duo, Apple Watch, 위젯, 바로 가기, 디자인 및 언어 설정 |
| [스마트 홈 연결 기능](SmartHome.md) | Home Assistant, 웹훅, MQTT, 테스트 및 이벤트 형식 |
| [귀하의 데이터 및 지원 안내](Privacy.md) | 앱 잠금 기능, 데이터 내보내기, 보고서 삭제, 피드백 및 선택적 로그 기록 |
| [개발](Development.md) | OpenSnooze 프로그램의 개발, 테스트 및 현지화 작업 |
| [검토 및 확인](Review.md) | 앱을 샘플 보고서로 테스트하고, 개인 정보 설정 항목을 확인합니다 |
