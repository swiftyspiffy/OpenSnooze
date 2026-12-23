# 개발

[모든 사용 안내](README.md) · [구축 및 테스트](#build-and-test) · [번역](#translating-the-app) · [AirMini](#checking-airmini-bluetooth-compatibility) · [클라이언트 API (Client API)](#client-api) · [확인 사항 목록](Review.md)

<a name="build-and-test"></a>

## 구축 및 테스트

Xcode에서 OpenSnooze.xcodeproj을 엽니다. 이 앱은 HealthKit을 사용합니다. iOS 앱과 위젯 확장 프로그램은 group.com.swiftyspiffy.OpenSnooze를 사용합니다. 내장된 워치 앱은 번들 ID가 com.swiftyspiffy.OpenSnooze.watchkitapp이며, 배포를 위해서는 자체 서명 프로필이 필요합니다. XcodeGen은 파일 목록이나 빌드 설정이 변경될 때마다 project.yml로부터 프로젝트를 다시 생성합니다. 이 저장소에는 합성 데이터만 포함되어야 합니다.

영어 안내 그림에는 앱과 동일한 SwiftUI 뷰를 사용합니다. 예시를 변경한 후 Mac에서 [RenderExamples.swift](../../../Guides/RenderExamples.swift)의 명령을 실행하고 갱신된 이미지를 커밋하세요.

```sh
swift test
xcodebuild -project OpenSnooze.xcodeproj -scheme OpenSnooze -configuration Debug -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
xcodebuild -project OpenSnooze.xcodeproj -scheme OpenSnooze -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

저희는 Marcelo Oliveira de Araujo의 MIT 라이선스 [hass-resmed-airsense 프로젝트](https://github.com/maroliar/hass-resmed-airsense/tree/01dae572e9fe0732905e11427fed826266f91354)에서 제공하는 AirSense 블루투스 프로토콜 및 요약 디코더를 적용했습니다. OpenSnooze Swift 구현은 BigInt 6.0.1, CryptoKit, CommonCrypto 및 Security를 사용합니다. 자세한 내용은 [제3자 고지 사항](../../../App/AirSenseNotices.txt)를 참조하십시오. 테스트는 가상 페어링, 암호화된 프레임, 세션 변경, 복원된 모니터링 상태 및 요약 조각을 사용합니다. 실제 페어링 정보나 치료 기록을 절대 커밋하지 마십시오.

저희는 Transcend Micro 리더를 Swift 프로그래밍 언어를 사용하여 개발했습니다 ([sjbowden 님의 공개 프로토콜 관련 메모](https://github.com/sjbowden/transcend-mini-CPAP/blob/main/PROTOCOL.md)). 또한, 해당 블루투스 리더는 특정 제조사의 SDK와 연결되어 있지 않습니다.

데이터 레이어는 실제 환경과 유사하게 구성된 HMS-CPAP 9.1.1 로컬 인스턴스에서 테스트되었습니다. 이 인스턴스는 가상 세션 데이터로 채워져 있으며, myAir 계정 정보, PDF 및 JSON 보고서, 그리고 Transcend Micro에서 생성된 데이터도 포함합니다. 블루투스 연결, HealthKit 연동, 위젯 업데이트 및 알림 전송 기능은 서명된 기기에서 추가적인 테스트가 필요합니다.

<a name="translating-the-app"></a>

## 앱 번역하기

이 앱, 워치 앱 및 위젯은 [Localizable.xcstrings](../../../Localization/Localizable.xcstrings)을 공유합니다. 또한 iOS 앱은 권한 요청 시 [InfoPlist.xcstrings](../../../Localization/InfoPlist.xcstrings)를 사용하고, Siri 기능 사용 시 [AppShortcuts.xcstrings](../../../Localization/AppShortcuts.xcstrings)을 활용합니다.

SwiftUI 문자열 리터럴 또는 `String(localized:)`을 사용하여 완전한 문구를 사용하십시오. 식별자, 내보내기 필드 및 이벤트 이름을 안정적으로 유지하십시오. 저장된 값에서 파생된 레이블의 경우, 수동으로 항목을 추가하고 표시 시점에 `localizedTitle` 또는 `localizedLabel`을 사용하십시오. "누출(leak)", "압력(pressure)", "세션(session)"과 같은 용어를 번역하기 전에 문맥을 확인하십시오. 초기 번역은 기계 번역을 기반으로 하며, 원어민 검토가 필요합니다.

Xcode를 사용하여 새로운 문자열을 추출합니다. 이 검사를 실행하려면 프로젝트의 최상위 디렉토리에서 Python 3.9 이상 버전을 사용해야 합니다.

```sh
python3 tools/localization/validate_catalog.py
python3 -m unittest discover -s tools/localization
```

컴파일러가 추출한 문자열과 세 가지 빌드 번들 내의 번역 내용을 확인하려면, 위의 디버그 시뮬레이터 빌드에 `-derivedDataPath build`을 추가한 후 실행하십시오.

```sh
python3 tools/localization/validate_catalog.py \
    --stringsdata-root build/Build/Intermediates.noindex/OpenSnooze.build \
    --app build/Build/Products/Debug-iphonesimulator/OpenSnooze.app
```

선택 사항으로 제공되는 개발 도구는 아직 번역되지 않은 UI 문자열을 `python3 tools/localization/translate_catalog.py`에 표시합니다. 누락된 스페인어 텍스트를 작성하려면, 로컬 Ollama 인스턴스에서 `translategemma:12b`을 실행하고 `--language es --write`를 추가하여 초안을 작성하십시오. 작성된 초안은 Xcode에서 확인한 후 번역 완료로 표시해야 합니다. 복수형, 권한 요청 및 Siri 관련 문구는 별도로 처리해야 합니다. 이 앱은 내장된 번역 파일만 사용합니다.

<a name="checking-airmini-bluetooth-compatibility"></a>

## AirMini 기기의 블루투스 호환성 확인하기

디버그 빌드에서만 <strong>설정 → 기기 → AirMini → Bluetooth 호환성 확인</strong>을 선택하십시오. 앱 스토어 버전은 스크린샷, 매뉴얼 및 파일 가져오기 기능을 제공합니다. 이 선택 사항은 Core Bluetooth를 사용하며, 수면 데이터 가져오기 기능은 지원하지 않습니다.

1. 세션이 끝나면, AirMini 기기를 켜진 상태로 두십시오. 설정에서 기존 블루투스 연결을 유지하십시오. 그렇지 않으면 AirMini의 블루투스 버튼을 누르고 깜박이는 파란색 불빛이 나타나는지 확인하십시오.
2. <strong>내 AirMini을 찾아</strong>을 탭하여 기기를 선택합니다. 인지하는 기기만 선택하십시오. 기기 이름이 6자리 숫자로 되어 있다면, 이 숫자들을 시리얼 번호의 뒷부분과 비교해 보세요. 다른 ResMed 기기가 표시될 수도 있습니다. 예상치 못한 페어링 요청이 나타나면 취소하십시오.
3. OpenSnooze는 iOS에서 보이는 서비스 및 특성 정보를 나열한 후, 자체 연결을 종료합니다. 이 앱은 기기에 명령을 보내지 않으며, 특성 값을 읽거나 업데이트를 구독하지 않습니다. <strong>기술적 세부사항을 참조하십시오</strong>은 <strong>확인 결과를 공유</strong>를 통해 제공되는 정확한 텍스트 내용을 미리 보여줍니다. 공유 기능은 선택 사항입니다. 보고서에는 검색 방법, 서비스 및 특성 UUID, 그리고 특성 정보가 포함되어 있습니다. 보고서에서는 이름, 장치 식별자, 광고 정보, 그리고 수면 데이터는 제외됩니다.

[AirMini 사용 설명서, 27~28페이지](https://document.resmed.com/en-us/documents/products/machine/airmini/user-guide/airmini_user-guide_amer_eng.pdf#page=27)에서는 BT121 라디오 및 GATT 정보를 나열합니다. [애플은 LE(Low Energy) 뿐만 아니라 Classic 방식도 GATT 프로토콜을 지원합니다](https://developer.apple.com/videos/play/wwdc2019/901/). 현재까지 알려진 정보에 따르면, [AirMini 제품 사용 안내](https://github.com/ananthb/airsupply/blob/main/docs/protocol.md)은 치료 데이터를 전송하기 위해 시리얼 블루투스 또는 iAP2를 사용합니다. 아직까지 GATT 특성 정보와 치료 기록 간의 공식적인 매핑 정보는 제공되지 않습니다.

이 확인 기능은 선택한 서비스와 일치하는 주변 광고 및 시스템 연결을 찾습니다. [FD56](https://www.bluetooth.com/wp-content/uploads/Files/Specification/HTML/Assigned_Numbers/out/en/index-en.html)은 ResMed를 나타냅니다. [1A700001](https://github.com/plusmalias/rfwatch/blob/60abc7f6fcdc7b0f0e523eefb97a1b124aaf049c/core/src/main/resources/devices/uuid128.tsv#L125)는 확인되지 않은 커뮤니티 힌트입니다. 둘 다 특정 모델을 명시하지 않습니다. 하나의 비표준 서비스에서 "쓰기" 및 "알림/표시" 기능이 함께 나타나는 경우, 추가 조사가 필요하지만 프로토콜 호환성을 확정할 수는 없습니다. 부정적인 확인 결과는 iOS가 서비스를 필터링할 수 있고, 확인 과정에서 인식되지 않는 장치 이름을 건너뛰기 때문에 명확한 결론을 내릴 수 없습니다.

## AirMini 블루투스 개발 버전

표준 프로젝트는 AirMini 액세서리 프로토콜 및 관련 SDK 종속성을 포함하지 않습니다. 로컬 하드웨어 테스트를 위해서는 `xcodegen generate --spec project-airmini.yml`에서 별도의 프로젝트를 생성하고, OpenSnoozeAirMini.xcodeproj에서 "OpenSnooze" 스키임을 선택한 후 "디버그" 모드를 사용하십시오. TestFlight 및 앱 스토어 배포에는 표준 프로젝트를 사용하십시오. [애플의 외부 액세서리 관련 문서](https://developer.apple.com/documentation/externalaccessory)에서는 제조업체 인증에 대한 설명을 제공합니다. 액세서리 지원을 제공하기 전에 ResMed의 MFi 승인 여부를 확인하고 암호화 관련 정보를 검토하십시오.

이 개발 프로젝트는 [AirMiniKit](https://github.com/psychoticbeef/AirMiniKit) 0.1.0 버전과 [libairmini](https://github.com/psychoticbeef/libairmini)를 iOS 외부 액세서리 및 com.resmed.rpc를 통해 사용합니다. 자세한 내용은 [라이선스](../../../AirMiniDevelopment/AirMiniNotices.txt)을 참조하십시오. OpenSnooze는 전송 및 장치 래퍼를 직접 사용합니다. 안정적인 액세서리 식별자가 사용 가능할 때, 로컬 키체인에 재연결 키를 저장합니다. 4자리 키 또는 원시 메시지는 저장되지 않습니다.

세션이 끝나면 AirMini 앱을 닫고, <strong>AirMini → 블루투스를 통해 내용을 확인하세요</strong>을 열고, 기기의 블루투스 버튼을 누른 다음 iOS 기기에서 해당 기기를 선택합니다. 처음 연결할 때는 기기 뒷면에 있는 네 자리 숫자를 입력합니다 ([ResMed iOS 사용 설명서](https://document.resmed.com/documents/products/machine/airmini/patient-ehelp/airmini_patient-ehelp-ios_row_eng.pdf#page=8)). 화면을 켜둔 상태를 유지하십시오. OpenSnooze는 최대 30일 동안의 마스크 사용 기록, 호흡 관련 기록, 1분 단위의 압력 및 누출 정보를 요청합니다. 검토 전에 연결을 종료하며, 중단된 데이터 전송은 삭제됩니다. 치료 관련 설정은 노출되지 않습니다.

<a name="client-api"></a>

## 클라이언트 API (Client API)

OpenSnooze 공식 팀과 번들 ID로 만든 릴리스 아카이브만 운영 API를 사용할 수 있습니다. 개발 빌드, 시뮬레이터, 자체 서명 설정을 쓰는 포크에서는 익명 집계가 꺼져 있으며 의견은 미리 보기만 가능합니다. 로컬에서 전송을 테스트하려면 `SupportTests.swift`의 테스트용 전송 코드를 사용하세요.

이 서비스는 opensnooze.app에서 별도로 관리됩니다. 모든 요청은 쿠키, 인증 정보, 영구적인 클라이언트 식별자 또는 리디렉션을 사용하지 않고 HTTPS를 통해 JSON 형식으로 전송됩니다. 성공적인 응답은 HTTP 204 또는 `{"accepted":true}`에 명시된 2xx 응답 코드여야 합니다. HTML을 포함한 다른 응답들은 유효하지 않은 것으로 간주됩니다. 413 오류는 보고서의 길이를 줄이거나 이미지를 삭제하도록 요청하는 메시지입니다.

| POST 엔드포인트 | 본체 |
| --- | --- |
| `https://opensnooze.app/api/metrics` | `version`, `build`, 그리고 `counts` 항목은 `launches`, `samplesOpened`, `importsSaved` 및 `errors` 항목에 대해 0이 아닌 총합을 가지며, `AppCount`에 정의된 17개의 화면 카테고리와 11개의 문제 카테고리를 포함합니다. 데이터는 최대 1분 동안 메모리에 일괄적으로 저장되며, 백그라운드로 전환될 때 삭제됩니다. 실패한 일괄 데이터는 삭제됩니다. |
| `https://opensnooze.app/api/feedback` | `category` (문제, 아이디어, 질문, 기타) 및 `message`. 알려진 문제는 입력 없이도 전송할 수 있습니다. 답변의 경우, `email`만 추가하십시오. 이메일 주소를 입력하지 않으면 선택 항목인 `context` (화면, 문제), `app` (버전, 빌드, 시스템), `recentScreens`, `developerLogs` (최대 2,000개의 검토된 단계), `logs` (경과 시간, 수정된 레이블, 대상 유형, HTTP 상태, 네트워크 오류 코드 및 재시도 지연이 포함된 검토된 진단 이벤트) 및 `screenshotJPEG` (Base64 인코딩, 긴 변의 최대 1600 픽셀, 인코딩 전 최대 3MB) 필드는 비활성화됩니다. |

이 서비스는 속도 조절을 위해 메모리에 저장된 네트워크 주소를 사용합니다. 서비스는 원본 4가지 항목에 대해 버전 및 빌드별로, 그리고 각 새로운 항목에 대해 모든 빌드에 걸쳐 일일 사용량 총계를 365일 동안 보관합니다. 피드백은 별도로 저장되며 90일 후에 만료됩니다. 출시 전에 앱 개인 정보 보호 정책이 이러한 흐름과 일치하는지 확인하십시오. 함께 제공되는 개인 정보 보호 매니페스트는 앱 설정 사용 내역을 기록합니다. 테스트는 가상 트랜스포트 및 합성 데이터를 사용합니다.

[모든 사용 안내](README.md)

---

<p align="center">
  <a href="../../../Guides/Development.md">English</a>&nbsp; <a href="../../bg/Guides/Development.md">Български</a>&nbsp; <a href="../../de/Guides/Development.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Development.md">Español</a>&nbsp; <a href="../../fr/Guides/Development.md">Français</a>&nbsp; <a href="../../it/Guides/Development.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Development.md">日本語</a><br>
  <strong>한국어</strong>&nbsp; <a href="../../pt/Guides/Development.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Development.md">Русский</a>&nbsp; <a href="../../fi/Guides/Development.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Development.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Development.md">简体中文</a>
</p>
