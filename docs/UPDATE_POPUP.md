# 업데이트 안내 창 (강제 · 권장)

앱을 다시 배포하지 않고, 명령 한 줄로 **옛 버전 사용자에게 업데이트 창**을 띄우거나 끈다.

| 종류 | 언제 뜨나 | 모양 |
|---|---|---|
| **강제** | 설치된 버전이 정한 버전보다 낮을 때 | 닫을 수 없음. "업데이트" 버튼만 있고, 뒤의 앱은 누를 수 없음 |
| **권장** | 설치된 버전이 정한 버전보다 낮을 때 | "나중에"로 닫을 수 있음. 같은 버전으로는 한 번만 뜸 |

- 앱을 켤 때 확인하고, 앱으로 돌아올 때는 30분에 한 번만 다시 확인한다.
- 인터넷이 없으면 창을 띄우지 않는다. (확인을 못 했다고 앱을 막지 않음)
- **이 기능은 1.2.11부터 들어 있다.** 1.2.10 이하 앱에는 창이 뜨지 않는다.

## 쓰는 법 (PowerShell, 프로젝트 폴더에서)

```powershell
.\scripts\update-popup.ps1
```
지금 상태 보기. 앱이 실제로 읽는 값과 App Store에 공개된 버전이 나온다. 아무것도 바꾸지 않는다.

```powershell
.\scripts\update-popup.ps1 force 1.2.11
```
강제 켜기: 1.2.11보다 낮은 앱은 업데이트해야만 쓸 수 있다.

```powershell
.\scripts\update-popup.ps1 recommend 1.3.0
```
권장 켜기: 1.3.0보다 낮은 앱에 "나중에"가 있는 창.

```powershell
.\scripts\update-popup.ps1 force off
```
강제만 끄기. (`recommend off`는 권장만, `off`는 둘 다)

실행하면 바꿀 내용을 보여 주고 `진행할까요? (y/N)`을 묻는다. `y`를 누르면 스크립트가 저장소의 `app_version.json`을 고쳐 PR을 만들고 병합까지 한다. 지금 작업 중인 파일은 건드리지 않는다.
**병합 후 약 5분 안에** 앱에 반영된다. (GitHub가 파일을 잠깐 저장해 두기 때문)

## 언제 쓰나

| 상황 | 할 일 |
|---|---|
| 새 버전을 냈고, 써 보라고 알리고 싶다 | 스토어 공개 **후** `recommend <새 버전>` |
| 옛 버전에 심각한 문제(데이터 손실 · 보안)가 있다 | 고친 버전이 스토어에 공개된 **후** `force <고친 버전>` |
| 옛 주소 · 옛 서버를 정리하고 싶다 (예: cwi112.github.io의 maeum_book 넘겨 주기 페이지) | `force <새 버전>` → 충분히 지난 뒤 정리 |
| 잘못 켰다 | `force off` / `off` (5분 안에 풀림) |

## 꼭 지킬 것

1. **스토어에 공개된 다음에 켠다.** 아직 심사 중인 버전으로 강제하면 업데이트할 곳이 없어서 아무도 앱을 못 쓴다.
   스크립트가 App Store 공개 버전을 확인해서, 아직 없는 버전으로 강제하려 하면 멈춘다.
   (Android는 스토어 출시 전이라 확인하지 않는다. Android 출시 후에는 직접 확인할 것)
2. 릴리스 스크립트(`release.ps1`)는 **최신 버전(latestVersion)만** 올리고, 강제 · 권장은 건드리지 않는다. 출시 후 직접 켠다.
3. 강제는 사용자에게 불편하다. 꼭 필요할 때만 쓰고, 평소에는 권장을 쓴다.

## 동작 원리 (코드 위치)

| 무엇 | 어디 |
|---|---|
| 앱이 읽는 파일 | 저장소 [app_version.json](../app_version.json): `minVersion`(강제) · `recommendVersion`(권장), 비우면 꺼짐 |
| 버전 비교 · 강제/권장 고르기 | [app_update_repository.dart](../lib/data/repositories/app_update_repository.dart) `checkPrompt` · `promptFor` |
| 창 띄우기 (모든 화면 위) | [update_gate.dart](../lib/ui/update/update_gate.dart) — [app.dart](../lib/app.dart)에서 앱 전체를 감쌈 |
| 확인 시점 · "나중에" 기억 | [update_gate_view_model.dart](../lib/ui/update/update_gate_view_model.dart) |
| 업데이트 버튼이 가는 곳 | `app_version.json`의 `iosUrl` · `androidUrl` |
| 켜기 · 끄기 스크립트 | [scripts/update-popup.ps1](../scripts/update-popup.ps1) |

`app_version.json`을 GitHub 웹에서 직접 고쳐도 같은 효과가 난다. 다만 스크립트는 잘못된 버전 · 스토어에 없는 버전을 막아 주므로 스크립트를 쓴다.
