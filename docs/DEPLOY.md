# 배포 파이프라인

> 스토어 제출(App Store 심사 · Google Play)은 [STORE_RELEASE.md](STORE_RELEASE.md) — `scripts/submit-store.ps1`.
>
> 현재 상태: iOS(Codemagic → TestFlight) 사용 중. CI와 Android 릴리스(GitHub Actions)는 준비 중 — 워크플로 파일을 올리려면 `gh auth refresh -h github.com -s workflow`로 gh 권한을 먼저 추가해야 한다.

```
feature 브랜치 ──PR──▶ CI(분석·테스트) ──통과──▶ main 병합
                                                   │
                           .\scripts\release.ps1 1.0.1
                                                   │
                  pubspec 버전 올림 → PR → CI → 병합 → 태그 v1.0.1 push
                                                   │
                 ┌─────────────────────────────────┴──────────────────────────────┐
                 ▼                                                                ▼
   GitHub Actions (release-android.yml)                        Codemagic (codemagic.yaml)
   테스트 → 서명된 APK → GitHub Release                         테스트 → IPA → TestFlight
                 ▼                                                                ▼
   폰에서 Releases 페이지의 APK를 받아 설치                      iPhone TestFlight 앱에서 업데이트
```

| 단계 | 언제 | 어디서 | 설정 파일 |
|---|---|---|---|
| CI | PR 생성·수정, main push | GitHub Actions | `.github/workflows/ci.yml` |
| Android 배포 | `v*` 태그 push | GitHub Actions | `.github/workflows/release-android.yml` |
| iOS 배포 | `v*` 태그 push (수동 실행도 가능) | Codemagic | `codemagic.yaml` |

## 새 버전 배포하기

**배포 전에 할 일 (매번)**
1. `docs/RELEASE_NOTES.md` 맨 위에 새 버전 소식을 추가한다. (사용자용 · 이모지 섹션 ✨ 새로워졌어요 / 🛠 고쳤어요)
2. 저장소 맨 위 `release_notes.json`의 `ko` · `en-US` 문구를 같은 내용으로 짧게 바꾼다.
   - Codemagic이 이 파일을 자동으로 읽어 TestFlight **테스트할 내용(What to Test)** 에 넣는다. (App Store 심사 제출을 켜면 **이번 버전의 새로운 기능**에도)
   - **이모지(💌 ✨ 등)와 `<` `>`는 쓰지 않는다.** Apple이 409 오류로 거부해서 문구 등록만 실패한다(빌드 업로드는 성공). 구분은 `[새로워졌어요]`처럼 대괄호로, 목록은 `•`로. 4000자 이하.
   - **따옴표 안의 줄 바꿈은 `\n`으로 적는다.** 엔터로 줄을 바꾸면 Codemagic이 파일을 통째로 무시해 옛 문구가 그대로 남는다. (1.2.9 ~ 1.2.13에서 생긴 문제. 테스트와 `release.ps1`이 막아 준다)
   - 문구는 새 버전 번호로 시작한다. (예: `1.2.14 · ...`)
   - `release.ps1`은 앱 업로드와 문구 처리를 따로 확인한다. 문구가 무시됐거나 확인하지 못하면 실패로 끝난다. (앱은 올라가 있을 수 있다)
   - `docs/RELEASE_NOTES.md`는 문서라 이모지를 써도 된다.
3. 화면이 바뀌었으면 스토어 스크린샷을 다시 만든다 → 아래 "스토어 스크린샷"

main에 원하는 변경이 모두 병합된 상태에서:

```powershell
.\scripts\release.ps1 1.0.1
```

- 버전 규칙: `주.부.수` — 버그 수정은 마지막 자리(1.0.**1**), 기능 추가는 가운데(1.**1**.0), 큰 개편은 앞자리(**2**.0.0)
- 빌드 번호(`pubspec.yaml`의 `+` 뒤 숫자)는 스크립트가 매번 자동으로 1씩 올린다. 손으로 고치지 않는다.
  Android·iOS 모두 빌드 번호가 이전보다 커야 업데이트로 인식된다.
- 배포가 끝나면
  - Android: GitHub 저장소 → **Releases** → 해당 버전의 `maeum_book-v1.0.1.apk`
  - iOS: Codemagic 빌드 성공 후 5~30분 뒤 TestFlight 앱에 새 빌드

### 실패했을 때

- **CI 실패**: 스크립트가 멈춘다. 고친 뒤 `release/v1.0.1` 브랜치에 push → CI 통과 확인 → 병합 → 태그를 직접 push
  (`git tag -a v1.0.1 -m "릴리스 v1.0.1"; git push origin v1.0.1`)
- **Codemagic 토큰이 맞지 않다고 멈춤**: 저장된 값을 지웠으니 다시 실행해서 새로 붙여 넣는다. (아무것도 바꾸기 전에 멈춘다)
- **빌드가 실패했다고 나옴**: 출력된 링크에서 로그를 보고 고친 뒤 **새 버전**으로 다시 배포한다. (같은 버전으로 다시 빌드하려면 Codemagic 화면 → Start new build → Build tag)
- **Android/iOS 빌드만 실패**: 원인을 고쳐 main에 병합하고 **새 버전**(예: 1.0.2)으로 다시 배포한다.
  같은 태그를 지우고 다시 쓰지 않는다.

## 처음 한 번만 하는 설정

### 앱 연결 값 (.env)

Supabase 주소·공개 키, 카카오 네이티브 앱 키는 코드에 적지 않고 프로젝트 루트의 `.env`에서 넣는다. `.env`는 Git에 올라가지 않는다.

- **로컬**: `.env.example`을 복사해 `.env`를 만들고 값을 채운다. Android Studio 실행 설정(main.dart)의 Additional run args에 `--dart-define-from-file=.env`가 들어 있어야 한다. 터미널은 `fvm flutter run --dart-define-from-file=.env`
- **Codemagic**: 앱 → Environment variables → 그룹 `app_env`에 `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `KAKAO_NATIVE_APP_KEY` 3개를 넣는다. 빌드 때 `scripts/ci/write_env.sh`가 `.env`와 `ios/Flutter/Env.xcconfig`를 만든다. 값이 없으면 그 단계에서 멈춘다.
- 카카오 키는 Android(`build.gradle.kts` → AndroidManifest)와 iOS(`Env.xcconfig` → Info.plist)의 로그인 scheme에도 자동으로 들어간다.
- 값이 빠진 채 실행하면 앱이 켜질 때 "환경 값이 없습니다" 오류로 바로 알려 준다.

### Android 서명 키

- 키 위치: `C:\Users\dnjsd\keys\maeum_book\` (`upload-keystore.jks`, `key.properties`) — **저장소 밖, 반드시 별도 백업**
  키를 잃어버리면 같은 앱으로 업데이트를 낼 수 없다(삭제 후 재설치만 가능).
- 로컬 빌드: `android/key.properties`(깃 제외)가 이 키를 가리킨다. 없으면 디버그 키로 서명된다.
- GitHub Secrets (저장소 Settings → Secrets and variables → Actions):

  | 이름 | 값 |
  |---|---|
  | `ANDROID_KEYSTORE_BASE64` | `upload-keystore.jks`를 base64로 바꾼 문자열 |
  | `ANDROID_KEYSTORE_PASSWORD` | `key.properties`의 `storePassword` |
  | `ANDROID_KEY_ALIAS` | `upload` |

  PowerShell에서 한 번에 등록:

  ```powershell
  $dir = "C:\Users\dnjsd\keys\maeum_book"
  $props = Get-Content "$dir\key.properties" | ConvertFrom-StringData
  [Convert]::ToBase64String([IO.File]::ReadAllBytes("$dir\upload-keystore.jks")) | gh secret set ANDROID_KEYSTORE_BASE64
  $props.storePassword | gh secret set ANDROID_KEYSTORE_PASSWORD
  "upload" | gh secret set ANDROID_KEY_ALIAS
  ```

### iOS (Codemagic)

1. Apple Developer: Identifiers에 번들 ID `com.maeumbook.maeumBook` 등록
2. App Store Connect: 신규 앱 생성, 사용자 및 액세스 → 통합 → App Store Connect API → 팀 키 생성(App Manager)
3. Codemagic: GitHub로 가입 → 저장소 추가 → Personal Account → Settings → Integrations → Developer Portal에
   키 이름 **`maeum_book_asc`** 로 Issuer ID / Key ID / `.p8` 등록
4. 배포 인증서: Codemagic → Code signing identities → **iOS certificates** → Generate certificate
   (API 키 `maeum_book_asc`, 종류 **Apple Distribution**). 인증서 파일·비밀번호는 키 폴더에 백업
5. 프로비저닝 프로파일: Apple Developer → Profiles → + → Distribution **App Store Connect** →
   App ID `com.maeumbook.maeumBook` → 4번 인증서 선택 → 이름 `MaeumBook AppStore` → Generate
6. Codemagic → Code signing identities → **iOS provisioning profiles** → Fetch profiles →
   `MaeumBook AppStore` 선택, reference name `maeum_appstore`로 저장
7. App Store Connect → TestFlight → 내부 테스트 그룹을 만들고 본인을 테스터로 추가
8. Codemagic → 앱 `maeum_book` → 설정(톱니바퀴) → **Webhooks** → **Update webhook**
   → GitHub 저장소 Settings → Webhooks에 `api.codemagic.io/hooks/...`가 생긴다.
   이게 없으면 태그를 push해도 Codemagic이 알지 못해 빌드가 자동으로 시작되지 않는다.
   (확인: `gh api repos/cwi112/app-maeum-book/hooks --jq '.[].config.url'`)
   웹훅이 없을 때 이미 push한 태그는 Codemagic → Start new build → **Build tag**에서 태그를 골라 수동 실행한다.

`codemagic.yaml`의 `ios_signing`은 6번에서 가져온 프로파일을 번들 ID·배포 종류로 찾아 쓴다.
4~6번을 빠뜨리면 빌드가 `No matching profiles found for bundle identifier ...`로 실패한다.
인증서는 1년마다 만료되므로, 만료되면 4~6번을 다시 한다.

### 외부 테스터에게 배포하려면

지금은 `codemagic.yaml`의 `submit_to_testflight: false`라서 **내부 테스터(7번 그룹)만** 새 빌드를 받는다.
외부 테스터(이메일·공개 링크로 초대한 사람)가 필요해지면:

1. App Store Connect → TestFlight → **테스트 정보**에서 피드백 이메일, 심사 담당자 이름·전화번호·이메일 입력
2. `codemagic.yaml`의 `submit_to_testflight`를 `true`로 바꿔 main에 병합
3. 이후 배포부터 빌드가 외부 테스트 심사에 자동 제출된다 (첫 심사는 보통 하루 안팎)

1번을 빼먹으면 업로드는 되지만 Codemagic 빌드가 `post-processing failed`로 끝난다.

## 스토어 스크린샷

실제 앱 화면(샘플 데이터)을 기기 틀에 넣고 소개 문구를 얹은 이미지를 규격별로 만든다. 결과는 `store_assets/`.

```powershell
fvm flutter test screenshots/store_screenshots_test.dart --update-goldens
fvm dart run tool/flatten_store_assets.dart   # 투명도(알파) 채널 제거 — App Store가 알파 있는 스크린샷을 거부
```

새로 만든 뒤에는 `C:\Users\dnjsd\workspace\_shared\projects\app-maeum-book\store`에도 복사해 보관한다.

| 폴더 | 크기 | 올리는 곳 |
| --- | --- | --- |
| `ios_iphone_6.3` | 1206 × 2622 | App Store Connect › 앱 › iOS 앱 › 앱 미리보기 및 스크린샷 › **Dynamic Island 지원 iPhone (중형 디스플레이)** (필수) |
| `ios_iphone_6.9` | 1320 × 2868 | 같은 곳 › 미디어 관리에서 모든 크기 보기 › 대형 디스플레이 (선택) |
| `ios_iphone_6.5` | 1284 × 2778 | 같은 곳 › 미디어 관리 › 6.5" (선택) |
| `ios_ipad_13` | 2064 × 2752 | 같은 곳 › **iPad 33.0cm 디스플레이** (iPad 지원 앱이라 필수) |
| `android_phone` | 1080 × 1920 | Play Console › 기본 스토어 등록정보 › 휴대전화 스크린샷 (2~8장) |
| `ios_header.png` | 3840 × 1646 | App Store Connect › 앱 버전 › **헤더** (iOS 27~, 선택) |
| `ios_search_result.png` | 3840 × 2560 | 같은 곳 › **검색 결과** (iOS 27~, 선택) |
| `android_feature_graphic.png` | 1024 × 500 | Play Console › 그래픽 이미지 (필수) |

- 소개 문구 · 순서는 `screenshots/store_screenshots_test.dart`의 `_shots`에서 바꾼다.
- TestFlight 자체는 스크린샷이 필요 없다. (App Store 출시 · Play 출시 때 필요)

## 기능별 기획 · 디자인 페이지

기능마다 규칙과 실제 앱 화면(상태별)을 모은 HTML 파일 하나를 만든다. 약 1분 걸린다.

```powershell
fvm dart run tool/build_feature_spec.dart ..\_shared\projects\app-maeum-book\spec\maeum_book_feature_spec_v01.html
```

- 글과 화면 상태는 `screenshots/feature_spec/features.dart`에서 고친다. 앱의 문구 · 규칙을 바꾸면 같이 고친다.
- 다시 만들 때는 파일 이름 끝의 번호를 올린다. (`_v02`, `_v03`) 용량이 커서 Git에는 올리지 않는다.

## 출시 후: 업데이트 안내 창

스토어에 공개된 뒤 옛 버전 사용자에게 업데이트 창을 띄우려면 `.\scripts\update-popup.ps1 recommend <버전>`(권장) 또는 `force <버전>`(강제). 릴리스 스크립트는 이 값을 건드리지 않는다. 자세한 내용은 [UPDATE_POPUP.md](UPDATE_POPUP.md)

점검 · 소식 같은 공지는 Supabase `notices` 표에 한 줄 넣어 띄운다. (배포 필요 없음) 자세한 내용은 [NOTICE_POPUP.md](NOTICE_POPUP.md)
