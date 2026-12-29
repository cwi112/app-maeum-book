# 새 버전 배포 스크립트
#   사용법: .\scripts\release.ps1 1.0.1
#
# 하는 일:
#   1. main 최신화 → release/v<버전> 브랜치에서 pubspec.yaml 버전을 <버전>+<빌드번호+1>로 올림
#      app_version.json의 latestVersion도 <버전>으로 올림 (앱의 업데이트 확인용)
#   2. PR 생성 → CI 통과 확인 → 병합
#   3. main에 v<버전> 태그 push → Codemagic이 자동으로 ios-testflight 빌드 시작 (웹훅)
#   4. 토큰으로 그 빌드를 찾아 끝날 때까지 기다려 성공 · 실패를 알려 줌
#   5. TestFlight 테스트 설명(release_notes.json)이 처리됐는지 따로 확인. 무시됐거나 확인하지 못하면 실패로 끝남
param(
    [Parameter(Mandatory = $true)][string]$Version
)
$ErrorActionPreference = 'Stop'

function Assert-LastExit([string]$what) {
    if ($LASTEXITCODE -ne 0) { throw "$what 실패 (exit $LASTEXITCODE)" }
}

if ($Version -notmatch '^\d+\.\d+\.\d+$') { throw "버전은 1.2.3 형식으로 입력하세요. 입력값: $Version" }
$tag = "v$Version"

Set-Location (Split-Path $PSScriptRoot -Parent)

. "$PSScriptRoot/lib/Codemagic.ps1"
# 토큰이 없으면 아무것도 바꾸기 전에 여기서 멈춘다.
$codemagic = Get-CodemagicConfig

if (git status --porcelain) { throw "커밋하지 않은 변경이 있습니다. 먼저 정리하세요." }

# TestFlight 문구(release_notes.json) 검사: Apple은 이모지와 < > 를 거부한다(문구 등록만 409로 실패).
$notesPath = Join-Path (Get-Location) 'release_notes.json'
if (Test-Path $notesPath) {
    $notes = [IO.File]::ReadAllText($notesPath)
    $parsed = $notes | ConvertFrom-Json  # JSON 형식이 깨졌으면 여기서 멈춤
    # PowerShell은 따옴표 안의 진짜 줄 바꿈을 봐주지만, Codemagic은 파일을 통째로 무시한다. (1.2.9 ~ 1.2.13에서 문구가 안 올라간 원인)
    if ($notes -match '"(?:[^"\\\x00-\x1f]|\\.)*[\x00-\x1f](?:[^"\\]|\\.)*"\s*[,}\]:]' ) {
        throw 'release_notes.json의 따옴표 안에 진짜 줄 바꿈이 있습니다. 줄 바꿈은 \n 으로 적어 주세요.'
    }
    # 지난 버전 문구를 그대로 올리는 실수 막기
    foreach ($note in $parsed) {
        if (-not $note.text.StartsWith("$Version ")) { throw "release_notes.json($($note.language))의 문구가 '$Version '으로 시작하지 않습니다. 새 버전 소식으로 바꿔 주세요." }
    }
    $bad = [regex]::Matches($notes, '[\uD800-\uDBFF][\uDC00-\uDFFF]|[☀-➿]|[<>]') | ForEach-Object { $_.Value } | Select-Object -Unique
    if ($bad) { throw "release_notes.json에 TestFlight가 거부하는 문자가 있습니다: $($bad -join ' ')  (이모지 · < > 를 빼 주세요)" }
}

git checkout main; Assert-LastExit 'main 체크아웃'
git pull --ff-only; Assert-LastExit 'main 최신화'
git fetch --tags -q; Assert-LastExit '태그 가져오기'
if (git tag -l $tag) { throw "$tag 태그가 이미 있습니다. 다른 버전 번호를 쓰세요." }

# pubspec.yaml 버전 올리기 (빌드 번호는 항상 +1: TestFlight·Android 모두 이전보다 커야 업데이트됨)
$pubspecPath = Join-Path (Get-Location) 'pubspec.yaml'
$pubspec = [IO.File]::ReadAllText($pubspecPath)
$m = [regex]::Match($pubspec, '(?m)^version:[ \t]*(\d+\.\d+\.\d+)\+(\d+)[ \t]*(?=\r?$)')
if (-not $m.Success) { throw "pubspec.yaml에서 version: x.y.z+n 줄을 찾지 못했습니다." }
$oldVersion = $m.Groups[1].Value
$build = [int]$m.Groups[2].Value + 1
$newLine = "version: $Version+$build"
$pubspec = $pubspec.Remove($m.Index, $m.Length).Insert($m.Index, $newLine)
[IO.File]::WriteAllText($pubspecPath, $pubspec, (New-Object System.Text.UTF8Encoding $false))
Write-Host "버전: $oldVersion+$($build - 1) → $Version+$build"

# 앱의 "설정 > 앱 정보"가 읽는 최신 버전 정보도 함께 올린다. (main에 병합되면 앱이 새 버전을 알게 됨)
$versionJsonPath = Join-Path (Get-Location) 'app_version.json'
$versionJson = [IO.File]::ReadAllText($versionJsonPath)
$versionJson = [regex]::Replace($versionJson, '"latestVersion"\s*:\s*"[^"]*"', "`"latestVersion`": `"$Version`"")
[IO.File]::WriteAllText($versionJsonPath, $versionJson, (New-Object System.Text.UTF8Encoding $false))

$branch = "release/$tag"
git checkout -b $branch; Assert-LastExit '브랜치 생성'
git commit -am "릴리스 $tag ($Version+$build)"; Assert-LastExit '커밋'
git push -u origin $branch; Assert-LastExit 'push'

gh pr create --base main --head $branch --title "릴리스 $tag" --body "pubspec 버전을 $Version+$build 로 올립니다. 병합 후 $tag 태그로 Android(GitHub Release)·iOS(TestFlight) 배포가 시작됩니다."
Assert-LastExit 'PR 생성'

Write-Host 'CI 결과를 기다립니다...'
# CI(.github/workflows/ci.yml)가 없는 저장소면 체크가 생기지 않으므로 1분 기다려 보고 건너뛴다.
$hasChecks = $false
for ($i = 0; $i -lt 6; $i++) {
    Start-Sleep -Seconds 10
    $count = (gh pr view $branch --json statusCheckRollup -q '.statusCheckRollup | length')
    if ([int]$count -gt 0) { $hasChecks = $true; break }
}
if ($hasChecks) {
    gh pr checks $branch --watch --fail-fast; Assert-LastExit 'CI'
} else {
    Write-Warning 'CI 체크가 없어 기다리지 않고 진행합니다.'
}

gh pr merge $branch --merge --delete-branch; Assert-LastExit 'PR 병합'
git checkout main; Assert-LastExit 'main 체크아웃'
git pull --ff-only; Assert-LastExit 'main 최신화'

$tagPushedAt = Get-Date
git tag -a $tag -m "릴리스 $tag"; Assert-LastExit '태그 생성'
git push origin $tag; Assert-LastExit '태그 push'

# 태그를 보고 Codemagic이 자동으로 시작한 iOS 빌드(TestFlight)를 찾아, 끝날 때까지 기다린다.
Write-Host ""
Write-Host "배포 시작: $tag ($Version+$build) - Codemagic이 빌드를 만들기를 기다립니다"
$started = Find-CodemagicBuild $codemagic 'ios-testflight' $tag $tagPushedAt
if (-not $started) {
    throw "5분이 지나도 Codemagic 빌드가 생기지 않았습니다. Codemagic 화면에서 Start new build → Build tag → $tag 로 직접 시작하세요."
}
Write-Host '  빌드가 끝날 때까지 기다립니다. (보통 15~25분, Ctrl+C로 그만 기다려도 빌드는 계속됨)'
if (Wait-CodemagicBuilds $codemagic @($started)) {
    Write-Host ""
    Write-Host "앱 업로드: 완료 - $Version ($build)"
    # 앱이 올라간 것과 테스트 설명이 들어간 것은 따로 확인한다.
    Write-Host '테스트 설명이 처리되는지 확인합니다. (Apple 처리까지 보통 5~30분)'
    $check = Test-CodemagicReleaseNotes $codemagic $started.Id $Version
    if ($check.Result -eq 'Failed') { throw "앱은 올라갔지만 테스트 설명은 들어가지 않았습니다. $($check.Reason)" }
    if ($check.Result -ne 'Ok') { throw "앱은 올라갔지만 테스트 설명은 확인하지 못했습니다. TestFlight에서 직접 확인하세요. $($check.Reason)" }
    Write-Host "테스트 설명: 전달 완료 ($($check.Reason)). TestFlight 앱에서 $Version 문구가 보이는지 한 번 확인하세요."
    Write-Host "확인이 끝나면 스토어 제출: .\scripts\submit-store.ps1 $Version"
} else {
    throw "iOS 빌드가 실패했습니다. 위 링크에서 로그를 확인하세요. (태그 $tag 는 이미 올라가 있으니 고친 뒤 새 버전으로 배포)"
}
