# 업데이트 안내 창 켜기 · 끄기 (앱을 다시 배포하지 않음)
#
#   .\scripts\update-popup.ps1                     지금 상태 보기 (앱이 실제로 읽는 값 + App Store 버전)
#   .\scripts\update-popup.ps1 force 1.2.11        강제: 1.2.11보다 낮은 앱은 닫을 수 없는 업데이트 창
#   .\scripts\update-popup.ps1 recommend 1.2.11    권장: 1.2.11보다 낮은 앱에 "나중에"가 있는 창 (버전마다 한 번)
#   .\scripts\update-popup.ps1 force off           강제 끄기
#   .\scripts\update-popup.ps1 recommend off       권장 끄기
#   .\scripts\update-popup.ps1 off                 둘 다 끄기
#
# 하는 일: 저장소의 app_version.json(minVersion · recommendVersion)을 고쳐 PR → 병합.
#   지금 폴더의 작업 중인 파일은 건드리지 않는다. (임시 폴더에서 main을 받아 고침)
#   병합 후 앱에 반영되기까지 최대 약 5분(GitHub 캐시) + 사용자가 앱을 켜거나 돌아올 때.
# 안전장치: App Store에 아직 없는 버전으로 강제하면 아무도 업데이트할 수 없어 앱을 못 쓰게 되므로 멈춘다. (-Force로 무시)
# 자세한 설명: docs/UPDATE_POPUP.md
param(
    [Parameter(Position = 0)][ValidateSet('force', 'recommend', 'off', '')][string]$Kind = '',
    [Parameter(Position = 1)][string]$Version = '',
    [switch]$Force,
    [switch]$Yes
)
$ErrorActionPreference = 'Stop'

function Assert-LastExit([string]$what) {
    if ($LASTEXITCODE -ne 0) { throw "$what 실패 (exit $LASTEXITCODE)" }
}

# 점으로 나눈 숫자를 앞자리부터 비교 (앱의 AppUpdateRepository.isNewer와 같은 규칙). a > b 면 1, 같으면 0, 작으면 -1
function Compare-AppVersion([string]$a, [string]$b) {
    $x = @($a.Split('.') | ForEach-Object { [int]$_ })
    $y = @($b.Split('.') | ForEach-Object { [int]$_ })
    for ($i = 0; $i -lt [Math]::Max($x.Count, $y.Count); $i++) {
        $p = if ($i -lt $x.Count) { $x[$i] } else { 0 }
        $q = if ($i -lt $y.Count) { $y[$i] } else { 0 }
        if ($p -ne $q) { if ($p -gt $q) { return 1 } else { return -1 } }
    }
    return 0
}

function Show-Value([string]$v) { if ([string]::IsNullOrWhiteSpace($v)) { '(꺼짐)' } else { $v } }

$repo = 'cwi112/app-maeum-book'
$appStoreId = '6839007793'
[Console]::OutputEncoding = [Text.Encoding]::UTF8

# ── 지금 상태: 앱이 실제로 읽는 파일 + App Store에 공개된 버전 ──
$live = Invoke-RestMethod "https://raw.githubusercontent.com/$repo/main/app_version.json?t=$([DateTime]::Now.Ticks)"
$storeVersion = $null
try {
    $lookup = Invoke-RestMethod "https://itunes.apple.com/lookup?id=$appStoreId&country=kr"
    if ($lookup.resultCount -gt 0) { $storeVersion = $lookup.results[0].version }
} catch { }

Write-Host ''
Write-Host '── 지금 상태 ──────────────────────'
Write-Host "  최신 버전(latestVersion)      : $($live.latestVersion)"
Write-Host "  강제 업데이트(minVersion)     : $(Show-Value $live.minVersion)"
Write-Host "  권장 업데이트(recommendVersion): $(Show-Value $live.recommendVersion)"
Write-Host "  App Store에 공개된 버전       : $(if ($storeVersion) { $storeVersion } else { '(확인 실패)' })"
Write-Host ''
if ($Kind -eq '') { return }

# ── 바꿀 값 정하기 ──
$newMin = [string]$live.minVersion
$newRecommend = [string]$live.recommendVersion
if ($Kind -eq 'off') {
    $newMin = ''; $newRecommend = ''
} else {
    if ($Version -eq '') { throw "버전을 입력하세요. 예) .\scripts\update-popup.ps1 $Kind 1.2.11  (끄기: $Kind off)" }
    if ($Version -eq 'off') {
        $value = ''
    } else {
        if ($Version -notmatch '^\d+\.\d+\.\d+$') { throw "버전은 1.2.3 형식으로 입력하세요. 입력값: $Version" }
        if ((Compare-AppVersion $Version $live.latestVersion) -gt 0) {
            throw "$Version 은 최신 버전($($live.latestVersion))보다 높습니다. 아직 없는 버전으로는 켤 수 없습니다."
        }
        if (-not $storeVersion) {
            if (-not $Force) { throw "App Store 버전을 확인하지 못했습니다. 인터넷을 확인하거나, 확실하면 -Force를 붙여 다시 실행하세요." }
        } elseif ((Compare-AppVersion $Version $storeVersion) -gt 0) {
            $why = "$Version 이 아직 App Store에 없습니다(공개 버전 $storeVersion). 지금 켜면 업데이트할 곳이 없는데 창이 뜹니다."
            if ($Kind -eq 'force' -and -not $Force) { throw "$why 강제는 앱을 아예 못 쓰게 되므로 멈춥니다. (정말이면 -Force)" }
            Write-Warning $why
        }
        $value = $Version
    }
    if ($Kind -eq 'force') { $newMin = $value } else { $newRecommend = $value }
}

if ($newMin -eq [string]$live.minVersion -and $newRecommend -eq [string]$live.recommendVersion) {
    Write-Host '바뀌는 것이 없습니다.'
    return
}

Write-Host '── 바꿀 값 ────────────────────────'
Write-Host "  강제(minVersion)       : $(Show-Value $live.minVersion) → $(Show-Value $newMin)"
Write-Host "  권장(recommendVersion) : $(Show-Value $live.recommendVersion) → $(Show-Value $newRecommend)"
if ($newMin) { Write-Host "  → $newMin 보다 낮은 앱은 켜자마자 '업데이트가 필요해요' 창이 뜨고 닫을 수 없습니다." -ForegroundColor Yellow }
Write-Host '  ※ 이 창은 업데이트 안내 기능이 들어간 버전(1.2.11) 이상 앱에만 뜹니다. 1.2.10 이하 앱에는 뜨지 않습니다.'
if (-not $Yes) {
    $answer = Read-Host '진행할까요? (y/N)'
    if ($answer -ne 'y') { Write-Host '취소했습니다.'; return }
}

# ── 임시 폴더에서 main을 받아 고치고 PR → 병합 ──
Set-Location (Split-Path $PSScriptRoot -Parent)
git fetch origin main -q; Assert-LastExit 'main 가져오기'
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$branch = "chore/update-popup-$stamp"
$work = Join-Path ([IO.Path]::GetTempPath()) "maeum-update-popup-$stamp"
git worktree add -q -b $branch $work origin/main; Assert-LastExit '임시 폴더 만들기'
try {
    $jsonPath = Join-Path $work 'app_version.json'
    $json = [IO.File]::ReadAllText($jsonPath)
    foreach ($pair in @(@('minVersion', $newMin), @('recommendVersion', $newRecommend))) {
        $key = $pair[0]; $val = $pair[1]
        if ($json -match "`"$key`"\s*:") {
            $json = [regex]::Replace($json, "`"$key`"\s*:\s*`"[^`"]*`"", "`"$key`": `"$val`"")
        } else {
            $json = [regex]::Replace($json, '("latestVersion"\s*:\s*"[^"]*")', "`$1,`n  `"$key`": `"$val`"")
        }
    }
    $null = $json | ConvertFrom-Json  # JSON 형식이 깨졌으면 여기서 멈춤
    [IO.File]::WriteAllText($jsonPath, $json, (New-Object System.Text.UTF8Encoding $false))

    $summary = "강제 $(Show-Value $newMin) · 권장 $(Show-Value $newRecommend)"
    git -C $work commit -qam "업데이트 안내 변경: $summary"; Assert-LastExit '커밋'
    git -C $work push -q -u origin $branch; Assert-LastExit 'push'
    gh pr create --repo $repo --base main --head $branch --title "업데이트 안내 변경: $summary" --body "app_version.json의 minVersion(강제) · recommendVersion(권장)을 바꿉니다. scripts/update-popup.ps1로 만든 PR입니다."
    Assert-LastExit 'PR 생성'
    gh pr merge $branch --repo $repo --merge --delete-branch; Assert-LastExit 'PR 병합'
} finally {
    # 정리 (실패해도 괜찮음: 임시 폴더 · 로컬 브랜치)
    Set-Location (Split-Path $PSScriptRoot -Parent)
    $ErrorActionPreference = 'Continue'
    git worktree remove --force $work | Out-Null
    git branch -D $branch -q | Out-Null
}

Write-Host ''
Write-Host "완료: $summary" -ForegroundColor Green
Write-Host '  앱에는 약 5분 안에 반영됩니다. (앱을 켜거나, 30분 넘게 나갔다 돌아올 때 확인)'
