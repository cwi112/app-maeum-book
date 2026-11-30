# QA — 테스트 케이스

마음장부 1.2.10의 테스트 케이스와 테스트 전략. 원본은 [test_cases.csv](test_cases.csv), 엑셀 파일은 [test_cases.xlsx](test_cases.xlsx) (필터 · 우선순위 / 상태 색 · 요약 시트, CSV를 고친 뒤 `fvm dart run tool/qa_cases_to_xlsx.dart`로 다시 만듦). Notion 데이터베이스로도 옮겨 관리한다.

## 요약 (2026-11-30)

| 구분 | 개수 |
|---|---|
| 테스트 케이스 | 102 |
| 자동화 — 단위 | 37 |
| 자동화 — 위젯 | 43 |
| Appium 예정 (실기기 E2E) | 6 |
| 수동 | 16 |
| 자동 테스트 실행 결과 | `flutter test` 145개 전부 통과 |

| 우선순위 | 개수 | 기준 |
|---|---|---|
| P1 | 38 | 핵심 흐름 · 데이터 손실 위험 — 실패 시 릴리스 중단 |
| P2 | 42 | 주요 기능 · 예외 처리 |
| P3 | 22 | 부가 기능 · UI |

## 테스트 레벨

| 레벨 | 도구 | 대상 | 위치 |
|---|---|---|---|
| 단위 | flutter_test | 저장소 · 계산 · 변환 함수 | `test/core`, `test/data`, `test/*.dart` |
| 위젯 | flutter_test + 가짜 객체(`test/fakes`) | 화면 동작 · 상태 전이 | `test/widget_test.dart`, `test/ui` |
| E2E | Appium (UiAutomator2) | 실제 앱 핵심 흐름 | 예정 |
| 수동 | 실기기 | 기기 호환 · 외부 로그인 · 탐색적 테스트 | — |

CI(Codemagic)는 빌드 전에 `flutter test`를 돌리고, 하나라도 실패하면 배포하지 않는다.

## TC 서식

| 열 | 설명 |
|---|---|
| TC ID | `MB-모듈-번호` (예: `MB-ENT-005`) |
| 모듈 / 기능 / 시나리오 | 무엇을 검사하는지 (모듈 → 기능 → 시나리오로 세분화) |
| 우선순위 | P1 · P2 · P3 |
| 유형 | 기능 · 예외 · 경계값 · UI · 호환성 · 데이터 무결성 · 회귀 · 보안 · 데이터 보호 |
| 설계 기법 | 동등 분할 · 경계값 분석 · 상태 전이 · 결정 테이블 |
| 사전 조건 · 테스트 데이터 · 테스트 단계 · 기대 결과 | 재현 가능한 수준으로 |
| 자동화 · 자동화 위치 | 단위 / 위젯 / Appium 예정 / 수동 + 테스트 파일 (요구사항 → TC → 코드 추적) |
| 플랫폼 | Android · iOS |

## 모듈 코드

| 코드 | 모듈 | TC | 코드 | 모듈 | TC |
|---|---|---|---|---|---|
| ONB | 시작 | 4 | STA | 통계 | 6 |
| NAV | 탐색 | 3 | XLS | 엑셀 | 7 |
| ENT | 기록 입력 | 18 | SET | 설정 | 12 |
| LST | 목록 · 검색 · 필터 | 11 | AUT | 로그인 · 계정 | 13 |
| EVT | 받아요 · 행사 | 7 | SYN | 동기화 | 7 |
| PHO | 행사 사진 | 9 | UPD · DAT | 업데이트 · 데이터 | 5 |

## 실행

```powershell
fvm flutter test                                   # 전체
fvm flutter test test/data/ledger_repository_test.dart   # 파일 하나
fvm flutter test --coverage                        # 커버리지 (coverage/lcov.info)
```
