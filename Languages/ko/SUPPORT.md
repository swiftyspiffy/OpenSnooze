# OpenSnooze 지원

<p align="center">
  <a href="../../SUPPORT.md">English</a>&nbsp; <a href="../bg/SUPPORT.md">Български</a>&nbsp; <a href="../de/SUPPORT.md">Deutsch</a>&nbsp; <a href="../es/SUPPORT.md">Español</a>&nbsp; <a href="../fr/SUPPORT.md">Français</a>&nbsp; <a href="../it/SUPPORT.md">Italiano</a>&nbsp; <a href="../ja/SUPPORT.md">日本語</a><br>
  <strong>한국어</strong>&nbsp; <a href="../pt/SUPPORT.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../ru/SUPPORT.md">Русский</a>&nbsp; <a href="../fi/SUPPORT.md">Suomi</a>&nbsp; <a href="../uk/SUPPORT.md">Українська</a>&nbsp; <a href="../zh-Hans/SUPPORT.md">简体中文</a>
</p>

[OpenSnooze](../README.ko.md) · [지원 기기](COMPATIBILITY.md) · [사용 안내](Guides/README.md) · [개인정보 처리방침](PRIVACY.md)

앱에서 단계별 도움말을 보려면 <strong>설정 → 사용 안내</strong>을 엽니다. 아직 시작 화면에 있다면 <strong>도움말 및 피드백</strong>를 터치하세요.

## 누락된 밤 기록 찾기

1. <strong>설정 → 기기 → 밤 기록을 표시할 기기</strong>을 열고 <strong>모든 기기</strong>를 선택하세요.
2. 취침 시간과 기상 시간을 모두 확인하세요. 만약 사용자가 정오를 넘겨 수면을 유지했다면, 이전 날짜로 설정된 "하루"로 기록될 수 있습니다.
3. AirSense 11 기기의 경우, 치료가 완료될 때까지 기다립니다. <strong>설정 → 기기 → AirSense 11</strong>을 열고, <strong>최근 14일 데이터 읽기</strong>를 탭한 다음, 날짜를 확인하고 <strong>밤 수</strong>을 탭합니다.

[최근 성공적으로 저장된 데이터를 확인하세요](Guides/Daily.md#missing-night) · [자동 저장 기능 설정하기](Guides/Machines.md#airsense-11-pairing) · [iPhone과 iPad 동기화하기](Guides/Devices.md#sync-iphone--ipad)

## 기기 연결하기

- <strong>AirSense 11.</strong> <strong>내 AirSense 찾기</strong> 버튼을 누르고 기기를 선택합니다. 페어링은 기존 블루투스 연결을 대체할 수 있습니다. 기기를 변경하기로 결정했다면, 기기에 표시된 네 자리 숫자를 모두 입력하세요. 앞자리가 0인 경우에도 0을 포함하여 입력해야 합니다. [페어링 도움말](Guides/Machines.md#airsense-11-pairing)
- <strong>Transcend Micro.</strong> 치료가 완료되면 MySleepDash 앱을 닫고 기기를 전원에 연결한 상태로 두십시오. 녹색 불빛은 다른 장치가 연결되어 있음을 의미합니다. 불빛이 흰색이면, 잠시 동안 블루투스 버튼을 누르십시오. 파란색으로 바뀌면 <strong>내 Micro 찾기</strong>를 누르십시오. [연결 옵션을 확인하세요](COMPATIBILITY.md#transcend-micro)
- <strong>AirMini.</strong> 먼저 AirMini 앱과 동기화합니다. 앱의 대시보드에서 날짜를 선택한 후, 점수와 모든 네 개의 행이 표시된 스크린샷을 찍고, <strong>AirMini</strong>를 OpenSnooze에서 선택합니다. [밤 동안의 데이터를 확인하고 저장하세요](Guides/Machines.md#airmini)
- <strong>HMS-CPAP 또는 CpapDash.</strong> 인증서를 통해 신뢰할 수 있는 직접 HTTPS 서버 주소를 사용하십시오. 리디렉션 및 Home Assistant 인그레스 링크는 작동하지 않습니다. [가져오기 안내](Guides/Machines.md#getting-data-in)

## myAir 보고서 가져오기

<a name="myair-account-zip"></a>

### myAir 계정 ZIP 파일

myAir에서 계정 데이터 복사본을 요청하세요. 원본 ZIP 파일을 "파일" 폴더에 저장하고 압축 상태를 유지하세요. OpenSnooze에서 "<strong>설정 → 보고서 및 파일 → 파일에서 가져오기</strong>"을 선택하고, ZIP 파일을 선택한 후 날짜를 확인하세요. 만약 파일이 손상되었거나 암호로 보호되어 있다면, 새로운 데이터 내보내기를 요청하세요.

<a name="myair-sleep-therapy-pdf"></a>

### myAir 수면 치료 보고서 PDF

웹 브라우저에서 myAir에 로그인하고 <strong>라이브러리 (도서관) → 수면 치료 보고서</strong>을 엽니다. 원래의 영어 PDF 파일을 "파일" 폴더에 저장합니다. OpenSnooze에서 <strong>파일에서 가져오기</strong>를 선택합니다. 스캔본, 스크린샷, 재인쇄된 문서, 그리고 암호화된 PDF 파일은 사용할 수 없습니다.

<strong>잘못된 파일을 선택하셨나요?</strong> 앱을 종료하거나 저장된 기기 기록을 변경하기 전에 <strong>설정 → 보고서 및 파일 → 마지막 가져오기 취소</strong>를 사용하십시오. [각 형식에 포함된 내용을 확인하세요](COMPATIBILITY.md#which-files-can-i-open)

## 기능 사용에 대한 도움말을 받으세요

- [매일 밤의 수면 점수와 그래프를 이해하세요](Guides/Nights.md)
- [아침 알림에 표시할 측정값 선택하기](Guides/Daily.md#morning-notification)
- [Home Assistant 연결](Guides/HomeAssistant.md#connect-once) 또는 [정상적인 작동을 하지 않을 때 문제 해결하기](Guides/HomeAssistant.md#trace-a-missed-routine)
- [Home Assistant가 실행되지만 업데이트가 없을 경우, Tailscale 설정이 제대로 되어 있는지 확인하십시오](Guides/HomeAssistant.md#when-home-assistant-opens-but-updates-are-missing)
- [앱의 언어를 변경하거나, 텍스트를 더 쉽게 읽을 수 있도록 설정하세요](Guides/Devices.md#appearance)
- [보고서 백업 또는 복원하기](Guides/Daily.md#backup-and-restore)
- [공유 기능을 관리하고 저장된 데이터를 삭제합니다](PRIVACY.md#your-reports-and-devices)

## 개발자에게 문의하기

오류 발생 시 <strong>도움말 및 피드백 → 피드백 보내기</strong>을 선택하거나 <strong>문제 보고</strong>를 탭하여 정보를 입력하세요. 앱 버전, 시도한 내용, 그리고 발생한 상황을 자세히 기록해주세요. 또한, [피드백 양식](https://opensnooze.app/feedback)을 이용하거나 [swiftyspiffy@gmail.com](mailto:swiftyspiffy@gmail.com)로 이메일을 보내서 문의할 수도 있습니다.

<strong>개인 정보를 안전하게 보호하세요.</strong> 건강 관련 정보, 보고서, 시리얼 번호, 비밀번호, 페어링 코드 및 웹훅 주소는 기재하지 마십시오. 공개된 GitHub 이슈에 로그나 스크린샷을 게시하는 것을 피하십시오.

이메일 회신 요청 여부에 관계없이 기술 정보, 로그, 스크린샷 및 동영상을 첨부할 수 있습니다. 회신을 요청하면 이메일 주소가 선택한 모든 항목과 함께 저장됩니다. 최대 10개까지 첨부할 수 있으며, 동영상은 각각 15초 이내로 최대 2개까지 가능합니다. 화면과 소리에 개인정보가 포함되어 있지 않은지 확인하세요. [선택적 기록 기능](Guides/Privacy.md#help-and-feedback) [피드백 처리 방법](PRIVACY.md#diagnostics-and-feedback)
