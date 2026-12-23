<img src="assets/icon/app_icon.png" width="88" align="right" alt="마음장부 아이콘"/>

# 마음장부

경조사 때 주고받은 돈을 기록하는 앱입니다.

**[App Store에서 받기](https://apps.apple.com/kr/app/id6839007793)** · Android는 출시 준비 중입니다.

| 보내요 | 받아요 | 통계 | 엑셀 내보내기 |
|:---:|:---:|:---:|:---:|
| <img src="store_assets/ios_iphone_6.3/01_sent.png" width="190" alt="보내요 화면"/> | <img src="store_assets/ios_iphone_6.3/02_received.png" width="190" alt="받아요 화면"/> | <img src="store_assets/ios_iphone_6.3/04_stats.png" width="190" alt="통계 화면"/> | <img src="store_assets/ios_iphone_6.3/05_excel.png" width="190" alt="엑셀 내보내기 화면"/> |

## 주요 기능

- 보낸 돈은 기록별로, 받은 돈은 내 행사별로 정리
- 월별 · 종류별 · 관계별 통계, 검색과 필터
- 엑셀 파일로 내보내기
- 행사별 화환 · 꽃 사진 보관
- 카카오 · Apple 로그인과 서버 저장, 로그인 없이도 사용 가능

## 사용 기술

| 영역 | 기술 |
|---|---|
| 앱 | Flutter, Riverpod, go_router |
| 데이터 | Drift(SQLite), Supabase |
| 오류 기록 · 분석 | Firebase Crashlytics, Analytics |
| 배포 | Codemagic → TestFlight, App Store |

## 해결한 문제

- **미리보기에서 엑셀 합계가 빈칸**: 파일을 직접 만들어 함수와 계산값을 함께 저장했습니다.
- **방금 넣은 사진이 사라짐**: 서버에서 받아 오는 사이 저장이 있었으면 덮어쓰지 않고 다시 받게 했습니다.
- **DB 구조 변경**: 쓰던 기록이 사라지지 않도록 옮기는 과정을 만들고 테스트로 확인했습니다.

## 실행

```bash
cp .env.example .env    # Supabase · 카카오 키를 채웁니다
fvm flutter pub get
fvm flutter run --dart-define-from-file=.env
```

## 더 보기

[설계 기록](docs/DESIGN_NOTES.md) · [배포 방법](docs/DEPLOY.md) · [업데이트 소식](docs/RELEASE_NOTES.md) · [Appium 자동화 테스트](https://github.com/cwi112/qa-maeum-book)
