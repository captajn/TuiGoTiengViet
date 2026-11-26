<#
.SYNOPSIS
    Đồng bộ repo local lên đúng bản GitHub mới nhất (fetch -> fast-forward),
    tự giữ lại code đang sửa dở.

.DESCRIPTION
    An toàn: không rewrite history, không commit, không push, không xoá file untracked.
    - Stash tự động phần file tracked đang sửa/chưa commit, fast-forward, rồi pop lại.
    - Pop bị conflict -> giữ nguyên stash, in rõ file cần xử lý, exit code 3.
    - Local có commit riêng (diverged) -> dừng, exit code 2 (không tự merge/rebase).

.PARAMETER RepoPath
    Repo cần sync. Mặc định: thư mục cha của scripts\ (repo chứa file này).

.PARAMETER Remote
    Tên remote, mặc định origin.

.PARAMETER Branch
    Tên branch, mặc định main.

.PARAMETER Discard
    Vứt bỏ thay đổi chưa commit của file tracked (git reset --hard) rồi sync.
    File untracked vẫn được giữ.

.PARAMETER NoFetch
    Không gọi git fetch, chỉ dùng trạng thái origin/* đang có sẵn.

.EXAMPLE
    powershell -File scripts/sync-github.ps1

.EXAMPLE
    powershell -File scripts/sync-github.ps1 -Discard

.EXAMPLE
    powershell -File scripts/sync-github.ps1 -RepoPath E:\Code\Khac
#>
[CmdletBinding()]
param(
    [string]$RepoPath,
    [string]$Remote = 'origin',
    [string]$Branch = 'main',
    [switch]$Discard,
    [switch]$NoFetch
)

$ErrorActionPreference = 'Continue'

function Write-Step($text) { Write-Host "[sync] $text" -ForegroundColor Cyan }
function Write-Ok($text) { Write-Host "[sync] $text" -ForegroundColor Green }
function Write-Warn2($text) { Write-Host "[sync] $text" -ForegroundColor Yellow }
function Write-Err2($text) { Write-Host "[sync] $text" -ForegroundColor Red }

function Resolve-Git {
    $cmd = Get-Command git -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { return $cmd.Source }
    $candidates = @(
        (Join-Path $env:LOCALAPPDATA 'Programs\MinGit\cmd\git.exe'),
        'C:\Program Files\Git\cmd\git.exe',
        'C:\Program Files (x86)\Git\cmd\git.exe',
        (Join-Path $env:LOCALAPPDATA 'Programs\Git\cmd\git.exe')
    )
    foreach ($c in $candidates) { if (Test-Path -LiteralPath $c) { return $c } }
    return $null
}

<#
    Gọi git trong repo. Trả về object Code/Text (Text gộp cả stderr).
    Luôn truyền tham số dạng mảng: Invoke-Git -GitArgs @('status','--porcelain')
#>
function Invoke-Git {
    param([string[]]$GitArgs)
    $raw = & $script:Git -C $script:Repo @GitArgs 2>&1
    $code = $LASTEXITCODE
    # TrimEnd (không Trim) để giữ nguyên cột XY của "git status --porcelain".
    $text = ((($raw | ForEach-Object { $_.ToString() }) -join "`n") -replace "`r", "").TrimEnd()
    return [pscustomobject]@{ Code = $code; Text = $text }
}

function Get-GitLines {
    param([string[]]$GitArgs)
    $r = Invoke-Git -GitArgs $GitArgs
    if (-not $r.Text) { return @() }
    return @($r.Text -split "`n" | Where-Object { $_ -ne '' })
}

# ---- 0. Xác định repo và git -------------------------------------------------
if (-not $RepoPath) { $RepoPath = Split-Path -Parent $PSScriptRoot }
if (-not (Test-Path -LiteralPath $RepoPath)) {
    Write-Err2 "Không tìm thấy đường dẫn: $RepoPath"
    exit 1
}
$script:Repo = (Resolve-Path -LiteralPath $RepoPath).Path

$script:Git = Resolve-Git
if (-not $script:Git) {
    Write-Err2 'Không tìm thấy git. Cài Git for Windows, hoặc đặt MinGit tại %LOCALAPPDATA%\Programs\MinGit.'
    exit 1
}

$inside = Invoke-Git -GitArgs @('rev-parse', '--is-inside-work-tree')
if ($inside.Code -ne 0) {
    if ($inside.Text -match 'dubious ownership') {
        Write-Warn2 "Repo thuộc user Windows khác -> thêm safe.directory cho $($script:Repo)"
        $null = Invoke-Git -GitArgs @('config', '--global', '--add', 'safe.directory', $script:Repo)
        $inside = Invoke-Git -GitArgs @('rev-parse', '--is-inside-work-tree')
    }
    if ($inside.Code -ne 0) {
        Write-Err2 "Không phải git repo: $($script:Repo)"
        Write-Host $inside.Text
        exit 1
    }
}

Write-Step "Repo: $($script:Repo)"
$ver = Invoke-Git -GitArgs @('--version')
Write-Step "Git : $($script:Git) ($($ver.Text))"

$target = "$Remote/$Branch"

if ((Invoke-Git -GitArgs @('rev-parse', '--verify', '--quiet', "refs/remotes/$target")).Code -ne 0 -and $NoFetch) {
    Write-Err2 "Chưa có $target. Bỏ -NoFetch để fetch lần đầu."
    exit 1
}

$tagsBefore = @(Get-GitLines -GitArgs @('for-each-ref', '--format=%(refname:short)', 'refs/tags'))
$branchesBefore = @(Get-GitLines -GitArgs @('for-each-ref', '--format=%(refname:short)', "refs/remotes/$Remote") | Where-Object { $_ -ne $Remote -and $_ -ne "$Remote/HEAD" })

# ---- 1. Fetch ---------------------------------------------------------------
if ($NoFetch) {
    Write-Step 'Bỏ qua fetch (-NoFetch)'
} else {
    Write-Step "Fetch $Remote ..."
    $fetch = Invoke-Git -GitArgs @('fetch', $Remote, '--prune', '--tags')
    if ($fetch.Code -ne 0) {
        Write-Err2 "Fetch thất bại (mạng / quyền truy cập?):"
        Write-Host $fetch.Text
        exit 1
    }
}

if ((Invoke-Git -GitArgs @('rev-parse', '--verify', '--quiet', "refs/remotes/$target")).Code -ne 0) {
    Write-Err2 "Remote không có branch $target."
    exit 1
}

$tagsAfter = @(Get-GitLines -GitArgs @('for-each-ref', '--format=%(refname:short)', 'refs/tags'))
$branchesAfter = @(Get-GitLines -GitArgs @('for-each-ref', '--format=%(refname:short)', "refs/remotes/$Remote") | Where-Object { $_ -ne $Remote -and $_ -ne "$Remote/HEAD" })
$newTags = @($tagsAfter | Where-Object { $tagsBefore -notcontains $_ })
$newBranches = @($branchesAfter | Where-Object { $branchesBefore -notcontains $_ })

$headBefore = (Invoke-Git -GitArgs @('rev-parse', 'HEAD')).Text
$behind = [int](Invoke-Git -GitArgs @('rev-list', '--count', "HEAD..$target")).Text
$ahead = [int](Invoke-Git -GitArgs @('rev-list', '--count', "$target..HEAD")).Text

# ---- 2. Kết luận sơ bộ -----------------------------------------------------
if ($behind -eq 0 -and $ahead -eq 0) {
    Write-Ok "$Branch đã ở bản mới nhất ($($headBefore.Substring(0, 7)))."
    if ($newTags.Count) { Write-Step ("Tag mới: " + ($newTags -join ', ')) }
    exit 0
}

if ($ahead -gt 0) {
    Write-Err2 "Local có $ahead commit chưa có trên $target -> KHÔNG tự merge/rebase."
    Write-Warn2 "Xử lý tay: git pull --rebase    hoặc    git merge $target"
    exit 2
}

$incomingFiles = @(Get-GitLines -GitArgs @('diff', '--name-only', 'HEAD', $target))
$incomingCommits = @(Get-GitLines -GitArgs @('log', '--oneline', '--no-decorate', "HEAD..$target"))

Write-Step "$behind commit mới trên $target ($($incomingFiles.Count) file thay đổi)"
$incomingCommits | Select-Object -First 20 | ForEach-Object { Write-Host "        $_" }
if ($incomingCommits.Count -gt 20) { Write-Host "        ... (+$($incomingCommits.Count - 20) commit nữa)" }

# ---- 3. Xử lý thay đổi chưa commit -----------------------------------------
$porcelain = @(Get-GitLines -GitArgs @('status', '--porcelain'))
$dirtyTracked = @()
foreach ($line in $porcelain) {
    if ($line -match '^\?\?') { continue }
    $path = $line.Substring(3).Trim()
    if ($path -match ' -> ') { $path = ($path -split ' -> ')[-1].Trim('"') }
    else { $path = $path.Trim('"') }
    $dirtyTracked += $path
}
$overlap = @($dirtyTracked | Where-Object { $incomingFiles -contains $_ })

$stashed = $false
if ($Discard) {
    if ($dirtyTracked.Count) {
        Write-Warn2 "Vứt bỏ thay đổi chưa commit của $($dirtyTracked.Count) file tracked (-Discard):"
        $dirtyTracked | ForEach-Object { Write-Host "        $_" }
        $reset = Invoke-Git -GitArgs @('reset', '--hard', 'HEAD')
        if ($reset.Code -ne 0) {
            Write-Err2 'reset --hard thất bại:'
            Write-Host $reset.Text
            exit 1
        }
    }
} elseif ($dirtyTracked.Count) {
    if ($overlap.Count) {
        Write-Warn2 "File đang sửa dở mà commit mới cũng đụng tới -> stash rồi pop lại sau:"
        $overlap | ForEach-Object { Write-Host "        $_" }
    } else {
        Write-Step "Giữ $($dirtyTracked.Count) file đang sửa dở (không trùng commit mới)."
    }
    $stash = Invoke-Git -GitArgs @('stash', 'push', '-m', 'sync-github: auto stash')
    if ($stash.Code -ne 0) {
        Write-Err2 'Không stash được, dừng để tránh mất code:'
        Write-Host $stash.Text
        exit 1
    }
    $stashed = ($stash.Text -notmatch 'No local changes to save')
}

# ---- 4. Fast-forward -------------------------------------------------------
Write-Step "Fast-forward $Branch -> $target ..."
$merge = Invoke-Git -GitArgs @('merge', '--ff-only', $target)
if ($merge.Code -ne 0) {
    Write-Err2 'Fast-forward thất bại:'
    Write-Host $merge.Text
    if ($stashed) { Write-Warn2 'Code đang sửa dở vẫn nằm trong stash. Lấy lại: git stash pop' }
    exit 1
}

$headAfter = (Invoke-Git -GitArgs @('rev-parse', 'HEAD')).Text
Write-Ok "Xong: $($headBefore.Substring(0, 7)) -> $($headAfter.Substring(0, 7))"
Write-Host "        $((Invoke-Git -GitArgs @('log', '--oneline', '-1', '--no-decorate')).Text)"
$shortstat = (Invoke-Git -GitArgs @('diff', '--shortstat', 'HEAD@{1}', 'HEAD')).Text
if ($shortstat) { Write-Host "        $shortstat" }

if ($newTags.Count) { Write-Step ("Tag mới: " + ($newTags -join ', ')) }
if ($newBranches.Count) { Write-Step ("Branch remote mới: " + ($newBranches -join ', ')) }

# ---- 5. Trả lại code đang sửa dở ------------------------------------------
if ($stashed) {
    Write-Step 'Pop lại code đang sửa dở ...'
    $pop = Invoke-Git -GitArgs @('stash', 'pop')
    if ($pop.Code -ne 0) {
        $conflicts = @(Get-GitLines -GitArgs @('diff', '--name-only', '--diff-filter=U'))
        Write-Err2 'Pop bị conflict. Stash vẫn được giữ (không mất gì).'
        if ($conflicts.Count) {
            Write-Host '        File conflict:'
            $conflicts | ForEach-Object { Write-Host "        $_" }
        }
        Write-Warn2 'Sửa dấu <<<<<<< / ======= / >>>>>>> rồi: git add <file> ; git stash drop'
        exit 3
    }
    Write-Ok 'Đã trả lại toàn bộ code đang sửa dở (không conflict).'
}

$remaining = @(Get-GitLines -GitArgs @('status', '--porcelain') | Where-Object { $_ -notmatch '^\?\?' })
if ($remaining.Count) {
    Write-Step "Còn $($remaining.Count) file thay đổi chưa commit (giữ nguyên như trước khi sync)."
}
Write-Ok 'Đồng bộ hoàn tất.'
exit 0
