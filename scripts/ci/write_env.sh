#!/usr/bin/env bash
# CI(Codemagic)에서 환경 변수로 .env와 iOS용 Env.xcconfig를 만든다.
# 값은 Codemagic → 앱 → Environment variables → 그룹 app_env 에 넣어 둔다.
# 로컬은 .env를 직접 만들고(.env.example 참고), iOS 빌드를 할 때만 이 스크립트의 xcconfig 부분이 필요하다.
set -euo pipefail
cd "$(dirname "$0")/../.."

KEYS=(SUPABASE_URL SUPABASE_PUBLISHABLE_KEY KAKAO_NATIVE_APP_KEY)

if [ ! -f .env ]; then
  MISSING=()
  for KEY in "${KEYS[@]}"; do
    [ -n "${!KEY:-}" ] || MISSING+=("$KEY")
  done
  if [ ${#MISSING[@]} -gt 0 ]; then
    echo "환경 변수가 없습니다: ${MISSING[*]}"
    echo "Codemagic → 앱 → Environment variables → 그룹 app_env 에 넣고, 워크플로 environment.groups에 app_env가 있는지 확인하세요."
    exit 1
  fi
  : > .env
  for KEY in "${KEYS[@]}"; do
    echo "$KEY=${!KEY}" >> .env
  done
  echo ".env 만듦 (${KEYS[*]})"
fi

# iOS Info.plist의 카카오 scheme(kakao$(KAKAO_NATIVE_APP_KEY))용. xcconfig는 // 를 주석으로 읽으므로 URL은 넣지 않는다.
KAKAO=$(grep -E '^KAKAO_NATIVE_APP_KEY=' .env | head -n 1 | cut -d= -f2- | tr -d '\r')
echo "KAKAO_NATIVE_APP_KEY=$KAKAO" > ios/Flutter/Env.xcconfig
echo "ios/Flutter/Env.xcconfig 만듦"
