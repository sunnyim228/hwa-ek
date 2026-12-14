<p align="center">
  <img src="docs/assets/hwaek_clean.png" width="136" alt="hwa-EK! Mascot" />
</p>

<h1 align="center">hwa-EK! (홱!)</h1>

<p align="center">
  <strong>어려운 맥북 청소, 햇님이를 쭈욱— 당겨 3초 만에 끝.</strong><br/>
  <em>Peel away Mac clutter in 3 seconds — a 10MB free native macOS menu-bar cleaner.</em>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Release-v1.3.0-FF4484?style=flat-square" alt="v1.3.0" />
  <img src="https://img.shields.io/badge/macOS-14%2B%20Apple%20Silicon-111111?style=flat-square&logo=apple" alt="macOS 14+" />
  <img src="https://img.shields.io/badge/Pure%20Swift-AppKit%20%2B%20CoreAnimation-FF6B4A?style=flat-square&logo=swift&logoColor=white" alt="Pure Swift" />
  <img src="https://img.shields.io/badge/Size-~10MB%20(DMG)-16C993?style=flat-square" alt="10MB" />
  <img src="https://img.shields.io/badge/Safety-18%2F18%20Verified%20%C2%B7%20AlDente%20Safe-F59C2E?style=flat-square" alt="Safety Verified" />
  <img src="https://img.shields.io/badge/License-MIT%20(Free%20Forever)-3B82F6?style=flat-square" alt="MIT License" />
</p>

<p align="center">
  <a href="https://sunnyim228.github.io/hwa-ek/"><strong>🌐 브라우저에서 바로 당겨보기 (라이브 랜딩페이지)</strong></a> &nbsp;·&nbsp;
  <a href="https://github.com/sunnyim228/hwa-ek/releases/latest"><strong>📦 무료 다운로드 v1.3.0 (.dmg)</strong></a>
</p>

<p align="center">
  <img src="docs/assets/hwaek_demo.gif" width="760" alt="hwa-EK! v1.1.0 10시·2시·6시 360° 껌 늘리기 데모 GIF" />
</p>

---

## 📸 한눈에 보는 앱 화면 (Screenshots)

<table>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/screenshot_clock.png" alt="10시·2시·6시 360도 자유 풍선껌 늘리기" /><br/>
      <strong>10시 · 2시 · 6시 360° 자유 풍선껌 늘리기</strong><br/>
      <sub>메뉴바 아래 햇님이를 잡고 어느 방향으로든 쭈욱— 유연하게 당기면<br/>광택 껌이 휘어지며 3가지 청소를 즉시 실행해요.</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/assets/screenshot_drawer.png" alt="오픈에어 기본 모드와 밀키 유리 세부 정리 서랍" /><br/>
      <strong>오픈에어 기본 모드 & 밀키 유리 세부 정리</strong><br/>
      <sub>평소엔 칸·테두리 ZERO로 귀엽게 떠 있다가,<br/><code>∨</code>를 누르면 큰 파일 · 무거운 앱 미리보기 카드가 펼쳐져요.</sub>
    </td>
  </tr>
</table>

---

## 🆕 v1.3.0 업데이트 하이라이트

- **🔄 숨은 자동 실행(`LaunchAgents`) 스위치 관리**: `무거운 앱 → 자동 실행` 탭에서 맥북을 켤 때 몰래 실행되는 백그라운드 업데이터·헬퍼를 한눈에 보고 스위치 하나로 끄고 켤 수 있습니다. *(파일을 삭제하지 않고 `.hwaek_disabled`로 이름만 바꿔 100% 원복 가능 · Apple 시스템 및 AlDente 자동 보호!)*
- **🤖 AI 앱 캐시 & 이미 지운 앱 ‘고아 찌꺼기’ 정리**: `6시 한방 청소`에 **Claude · Antigravity · ChatGPT · Muse · Linear · Raycast**의 재생성 가능한 웹/코드/GPU 캐시와, 이미 삭제한 앱의 `Saved State / HTTPStorages / WebKit` 찌꺼기(휴지통 이동 · 원클릭 Undo)를 추가했습니다.
- **📱 숨은 대용량 미리보기**: `큰 파일` 탭에서 옛날 **아이폰·아이패드 로컬 백업** 및 **메시지 대용량 첨부파일**을 자동 삭제 없이 안전하게 찾아 미리 보고 결정할 수 있습니다.
- **⚡ 진짜 느림 해결 엔진 + 바탕화면 형식별 자동 폴더링**: 전체 프로세스 트리(Helper/Renderer 포함) RAM·CPU 합산, 창 없는 유령 앱 자동 정리, 실시간 RAM 압력 카드, `홱 정리함` 6종 형식별 자동 분류까지 18/18 자동 안전 검증 통과!

---

## ✨ 10시 · 2시 · 6시, 햇님이 하나로 끝나는 3방향 청소

복잡한 설정창이나 무거운 대시보드 대신, 메뉴바 아래 **칸 없이 자유롭게 떠 있는 햇님이**를 잡고 원하는 시계 방향으로 쭈욱— 늘렸다가 놓으세요!

| 당기는 방향 | 기능 | 무엇을 해주나요? |
| :--- | :--- | :--- |
| **↖ 10시 방향** (민트-스카이) | **바탕화면 자동 폴더링** (`Desktop Tidy`) | 흩어진 바탕화면 파일만 형식별로 `~/Desktop/홱 정리함/` 아래 **`스크린샷 · 이미지 · 문서 · 영상·오디오 · 압축·설치 · 기타`**로 1초 자동 분류! 기존 폴더·앱은 그대로 + 원클릭 원위치 |
| **↓ 6시 방향** (딸기핑크) | **한방 청소** (`Quick Clean`) | Chrome·Arc·Firefox·Slack·Notion·VS Code·Cursor·카카오톡·Adobe·Xcode·Homebrew 등 재생성 가능한 캐시 + `.dmg` + 중복 사본 + 7일 지난 캡쳐를 한 번에 정리 |
| **↗ 2시 방향** (바이올렛-골드) | **느림 해결** (`Speed Up`) | 모든 Helper/Renderer 자식 프로세스 합산 RAM·CPU%를 측정해 **창 없는(`⌘W`)·숨겨둔(`⌘H`) 무거운 앱을 안전 종료**하고, 실시간 RAM 압력·압축 메모리 카드를 바로 열어 버벅임을 해결 |

> 💡 **평소엔 칸·테두리 ZERO** — 햇님이가 화면 위에 자유롭게 떠 있다가, 아래 `∨`를 눌러 세부 목록을 펼칠 때만 글자가 또렷하게 읽히는 **밀키 프로스트 유리 카드**가 열립니다.

---

## 🫧 맥린이도 0.1초 만에 이해하는 쉬운 디테일

- **쉬운 용어 + 120Hz 쫀득 슬라이드 탭**: 어려운 컴퓨터 용어 대신 **`큰 파일`** (`Big Files`) ↔ **`무거운 앱`** (`Heavy Apps`) 두 가지로 깔끔하게 정리했습니다. 하얀 알약을 좌우로 쭈욱 밀거나 톡 눌러 바로 전환해요.
- **청소 전 미리 보기 (`홱! 대상 목록 보기`)**: 햇님이를 당기기 전에 지워질 캐시·파일 목록을 체크박스로 직접 보고 원하지 않는 항목은 제외할 수 있습니다.
- **앱 안에서 바로 파일 미리보기 (QuickLook)**: Finder 창을 띄우지 않고 목록을 클릭하면 밀키 유리 안에서 사진·영상·PDF 썸네일을 바로 보고 `비우기` 또는 `숨기기`를 결정합니다.
- **드래그 & 드롭 꿀꺽 삭제**: 지우고 싶은 파일이나 `.app`을 햇님이 위로 던지면, 실행 중인 앱은 먼저 안전 종료한 뒤 `~/Library` 속 숨겨진 잔여물까지 함께 휴지통으로 옮깁니다.
- **매일 케어 기본 탑재**: 실시간 **한글 / English 전환**, **맥북 켤 때 자동 실행 (`SMAppService`)**, **매일 모닝 청소 알림**, **100% 읽기 전용 배터리 수명 표시**.

---

## ⚖️ 유료 맥북 클리너(CleanMyMac 등)와 솔직 비교

| 항목 | **hwa-EK! (홱!)** | 일반 유료 클리너 |
| :--- | :--- | :--- |
| **가격 & 라이선스** | **평생 무료 · MIT 오픈소스** | 연간 구독제 / 고가 라이선스 |
| **앱 용량** | **~10MB 순수 Swift** (무거운 상주 데몬 없음) | 300~500MB+ & 상시 백그라운드 헬퍼 |
| **캐시 커버리지** | 브라우저·컨테이너·개발·미디어 캐시 (경로 중복 카운팅 0건) | 지원 (시스템 영역 포함) |
| **확보 용량 표기** | **삭제 전후 실제 디스크 차이(`before − after`)만 정직 집계** | 추정치 기반 표기 |
| **실수 방지 안전망** | **휴지통 영구 비우기 기본 OFF + 원클릭 되돌리기(Undo)** | 즉시 영구 삭제 항목 혼재 |
| **알단테(AlDente) 호환** | **100% 읽기 전용(`IOKit`) · SMC 미접근 · 충돌 0%** | 별도 모니터링 에이전트 |

---

## ☀️ 메뉴바를 열 때마다 반겨주는 9가지 애플 기기 표정

<p align="center">
  <img src="docs/assets/hwaek_airpods.png" width="90" alt="AirPods Max" />
  <img src="docs/assets/hwaek_vision.png" width="90" alt="Vision Pro" />
  <img src="docs/assets/hwaek_iphone.png" width="90" alt="iPhone Pro" />
  <img src="docs/assets/hwaek_ipad_sleepy.png" width="90" alt="Sleepy iPad" />
  <img src="docs/assets/hwaek_idle.png" width="90" alt="MacBook Ready" />
  <img src="docs/assets/hwaek_clean.png" width="90" alt="Spotless Moon" />
  <img src="docs/assets/hwaek_hot.png" width="90" alt="Ice Pack Cool" />
  <img src="docs/assets/hwaek_overloaded.png" width="90" alt="Dizzy Clutter" />
  <img src="docs/assets/hwaek_blast.png" width="90" alt="Confetti Blast" />
</p>

---

## 🛡️ 맥린이 안심 4대 약속

1. **애플 시스템 절대 보호**: `com.apple.*` 캐시, `/System`, `/Applications`, 홈 루트 경로는 코드 레벨에서 접근이 차단됩니다.
2. **휴지통 우선 + 원클릭 복구**: 사용자 파일은 기본 영구 삭제하지 않으며, 휴지통 비우기도 설정에서 직접 켜야만 동작합니다.
3. **정직한 용량 계산**: 잠긴 캐시 파일까지 지웠다고 부풀리지 않고 실제로 줄어든 크기만 계산합니다.
4. **100% 오프라인 오픈소스**: 외부 서버 전송 0바이트, 광고·추적기 0개.

---

## 🚀 10초 설치 가이드

### 방법 1: `.dmg` 파일로 바로 설치 (추천)
1. **[Releases](https://github.com/sunnyim228/hwa-ek/releases/latest)**에서 `hwa-EK-1.3.0.dmg`를 내려받습니다.
2. **`HWAEK.app`** 을 **`Applications(응용 프로그램)`** 폴더로 드래그합니다.
3. Spotlight(`⌘ + Space` → `HWAEK`)로 실행하면 상단 메뉴바에 **늘어나는 햇님이 아이콘**이 나타납니다.

> **첫 실행 안내 (오픈소스 로컬 서명 앱)**: macOS에서 ‘확인되지 않은 개발자’ 경고가 뜨면 `HWAEK.app`을 **우클릭 → 열기** 한 번만 눌러주시거나, 터미널에서 아래 명령을 실행하세요.
> ```bash
> xattr -dr com.apple.quarantine /Applications/HWAEK.app
> ```

### 방법 2: Xcode 없이 소스에서 바로 빌드
```bash
git clone https://github.com/sunnyim228/hwa-ek.git
cd hwa-ek
./scripts/build_app.sh
open build/HWAEK.app
```

### 18개 자동 안전 검증 테스트 실행
```bash
swiftc -parse-as-library -target arm64-apple-macosx14.0 \
  -framework AppKit -framework CoreServices -framework IOKit \
  Sources/HWAEK/Models/*.swift \
  Sources/HWAEK/Services/*.swift \
  tests/verify_hwaek.swift -o /tmp/verify_hwaek && /tmp/verify_hwaek
```

---

## 🌐 인터랙티브 제품 랜딩 페이지 (GitHub Pages)

브라우저에서 직접 **10시 · 2시 · 6시 360° 햇님이 늘리기 · 6종 표정 전환 · 한/영 전환**을 체험해 볼 수 있습니다:
👉 **[https://sunnyim228.github.io/hwa-ek/](https://sunnyim228.github.io/hwa-ek/)**

---

## License

MIT © 2026 hwa-EK! Contributors. See [`LICENSE`](LICENSE).
