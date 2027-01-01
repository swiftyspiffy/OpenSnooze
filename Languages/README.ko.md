<p align="center">
  <a href="../LICENSE"><img alt="MIT 라이선스" src="https://img.shields.io/badge/License-MIT-13796B?style=for-the-badge"></a>
  <img alt="13개 언어 지원" src="https://img.shields.io/badge/Languages-13-5953A6?style=for-the-badge">
</p>

<h1 align="center">
  <a href="https://opensnooze.app/"><img src="../Art/Mark.svg" width="108" alt="OpenSnooze 웹사이트"></a><br>
  OpenSnooze
</h1>

<p align="center"><strong>iPhone, iPad, Apple Watch에서 양압기(CPAP) 사용 기록을 확인하는 무료 오픈 소스 앱입니다.</strong></p>

<p align="center">
  <a href="../Art/Overview.png"><img src="../Art/Overview.png" width="100%" alt="OpenSnooze의 예시 데이터입니다. iPad에는 달력과 하루치 야간 보고서가, iPhone 두 대에는 30일간의 사용 기록과 밤사이 측정값을 보여 주는 그래프가 표시됩니다."></a>
</p>

<p align="center">
  <a href="../README.md">English</a>&nbsp; <a href="README.bg.md">Български</a>&nbsp; <a href="README.de.md">Deutsch</a>&nbsp; <a href="README.es.md">Español</a>&nbsp; <a href="README.fr.md">Français</a>&nbsp; <a href="README.it.md">Italiano</a>&nbsp; <a href="README.ja.md">日本語</a><br>
  <a href="README.ko.md"><strong>한국어</strong></a>&nbsp; <a href="README.pt.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="README.ru.md">Русский</a>&nbsp; <a href="README.fi.md">Suomi</a>&nbsp; <a href="README.uk.md">Українська</a>&nbsp; <a href="README.zh-Hans.md">简体中文</a>
</p>

<p align="center">
  <a href="https://opensnooze.app/sample">예시</a> ·
  <a href="ko/COMPATIBILITY.md">지원 기기</a> ·
  <a href="ko/SUPPORT.md">도움말</a> ·
  <a href="ko/PRIVACY.md">개인정보 처리방침</a>
</p>

집에서 쓰는 양압기와 여행용 양압기의 기록을 한곳에서 관리하세요. 어젯밤 측정값을 평소 범위와 비교하고, 아침에 요약 알림을 받거나 양압기 사용을 마치면 블라인드가 자동으로 올라가게 설정할 수 있습니다.

**계정이 필요하지 않습니다.** 기본적으로 보고서는 내 기기에 저장됩니다. 동기화하거나 공유할 데이터는 직접 선택합니다.

OpenSnooze는 ResMed 및 Transcend와 제휴 관계가 없는 독립 커뮤니티 프로젝트입니다. 저희는 양압기를 제조하지 않습니다. 앱은 보고서를 읽기만 하며 치료 설정을 변경하거나 의학적 조언을 제공하지 않습니다.

## ✅ 사용 조건

- **iPhone 또는 iPad**에 iOS 18 이상 또는 iPadOS 18 이상이 필요합니다. Apple Watch 앱을 사용하려면 watchOS 11 이상과 페어링된 iPhone이 필요합니다.
- **지원 기기 또는 보고서**가 없어도 시작 화면에서 **예시 기록 살펴보기**를 선택하면 앱을 체험할 수 있습니다.

## 🚀 주요 기능

| | 기능 |
| :---: | --- |
| 📡 | Bluetooth로 **AirSense 11**에 연결하거나 사용을 마친 뒤 **Transcend Micro**의 기록을 읽어 옵니다. [DreamStation 2](ko/Guides/Machines.md#dreamstation-2) (실험용 블루투스) |
| 📥 | **myAir** 보고서, **AirMini** 대시보드 스크린샷 또는 **HMS-CPAP** 데이터를 가져옵니다. |
| 🌙 | 사용 시간, 마스크 밀착도, 시간당 이벤트 수, 마스크를 벗은 횟수가 점수에 어떻게 반영되는지 확인합니다. |
| 📈 | 1년간의 추이를 살펴보고 양압기 사용 시간대와 **Apple 건강** 앱의 수면 단계를 비교합니다. |
| 🛏️ | 침대 옆에 두는 시계의 밝기와 표시할 측정 항목을 선택합니다. |
| 🔔 | 아침 요약, 주간 보고서, 소모품 교체 알림을 받을 시간을 정합니다. |
| 🏠 | **Home Assistant**, **Node-RED**, **n8n** 또는 **MQTT** 브로커에 이벤트를 보낼 기기를 선택합니다. |
| ⌚ | **Apple Watch**나 위젯으로 결과를 확인하거나 **Siri**에게 물어봅니다. |
| 🔄 | 가까이 있는 iPhone과 iPad 간에 보고서를 직접 동기화합니다. |
| 📄 | 진료용 PDF를 만들고, 측정값을 CSV로 내보내거나 보고서를 JSON으로 백업합니다. |

## 📚 사용 안내

**[사용 안내 보기 →](ko/Guides/README.md)**

앱에서 **설정 → 사용 안내** 메뉴를 열면 단계별로 따라 할 수 있습니다. 여기에는 그림 설명, 문제 해결 방법, 앱 빌드 방법도 있습니다.

## ⚖️ 라이선스

OpenSnooze의 자체 코드에는 [MIT 라이선스](../LICENSE)가 적용됩니다. 외부 라이브러리와 글꼴에는 각각의 이용 조건이 적용됩니다. 이 라이선스는 상표, 로고, 개발자의 사진, Apple의 기호 및 기기 이미지에 대한 권리를 부여하지 않습니다.

[AirSense & BigInt](../App/AirSenseNotices.txt) · [MQTT & Promise](../App/MQTTNotices.txt) · [Manrope](../App/ManropeLicense.txt) · [AirMini](../AirMiniDevelopment/AirMiniNotices.txt) · [DreamStation 2](../App/DreamStationNotices.txt)
