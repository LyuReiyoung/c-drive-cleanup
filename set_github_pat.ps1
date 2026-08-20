# Universal push script for the c-drive-cleanup repo.
# - If a PAT is already embedded in the remote URL -> push directly.
# - If not -> ask the user once for a PAT (AsSecureString, not echoed),
#             embed it, then push.
# The token is NEVER written to any log file. It lives only in .git/config.

$ErrorActionPreference = 'Continue'

$logFile = Join-Path $PSScriptRoot 'push_log.txt'
$repoDir = $PSScriptRoot
$gitExe  = 'C:\Users\Huawei\.workbuddy\binaries\PortableGit\versions\1.2.0\mingw64\bin\git.exe'

function New-Logger {
    $utf8Bom = New-Object System.Text.UTF8Encoding $true
    $s = [System.IO.File]::OpenWrite($logFile)
    $w = New-Object System.IO.StreamWriter($s, $utf8Bom)
    $w.WriteLine("========================================")
    $w.WriteLine("Push c-drive-cleanup skill to GitHub")
    $w.WriteLine("Time: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
    $w.WriteLine("========================================")
    return @{ Writer = $w; Stream = $s }
}

function Write-Log($logger, $msg) {
    $logger.Writer.WriteLine($msg)
    Write-Host $msg
}

function Get-CurrentRemote($logger, $gitExe, $repoDir) {
    Push-Location $repoDir
    try { (& $gitExe remote get-url origin 2>&1) | Out-String } finally { Pop-Location }
}

$logger = New-Logger

try {
    Write-Log $logger ""
    Write-Log $logger "[Step 1] Inspect existing remote..."
    $remote = (Get-CurrentRemote $logger $gitExe $repoDir).Trim()
    # Redact anything between : and @ in the URL
    $masked = $remote -replace '(?<=:\/\/[^:]+:)[^@]+(?=@)', '****REDACTED****'
    Write-Log $logger "  remote -> $masked"

    $hasToken = $remote -match '(?<=:\/\/[^:]+:)[^@]+(?=@)'

    if (-not $hasToken) {
        Write-Log $logger ""
        Write-Log $logger "[Step 2] No token in remote URL. Need to set one."
        Write-Log $logger "  Create a classic token at: https://github.com/settings/tokens"
        Write-Log $logger "  Required scope: 'repo'. Copy the token (starts with ghp_...)."
        Write-Log $logger "  Note: input is HIDDEN on screen (SecureString)."
        Write-Log $logger ""
        $secure = Read-Host "Paste your GitHub PAT then press Enter" -AsSecureString
        if (-not $secure -or $secure.Length -eq 0) {
            throw "No token entered. Aborting."
        }

        $BSTR = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
        $token = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($BSTR)
        [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($BSTR)

        if (-not ($token.StartsWith('ghp_') -or $token.StartsWith('github_pat_'))) {
            Write-Log $logger "  WARN: Token doesn't start with ghp_ or github_pat_. Trying anyway..."
        }

        $newRemote = "https://LyuReiyoung:${token}@github.com/LyuReiyoung/c-drive-cleanup.git"
        Push-Location $repoDir
        & $gitExe remote set-url origin $newRemote 2>&1 | ForEach-Object { Write-Log $logger "  $_" }
        Pop-Location

        $verifyRemote = (Get-CurrentRemote $logger $gitExe $repoDir).Trim()
        $verifyMasked = $verifyRemote -replace '(?<=:\/\/[^:]+:)[^@]+(?=@)', '****REDACTED****'
        Write-Log $logger "  verified remote -> $verifyMasked"
    } else {
        Write-Log $logger "  Token already embedded in remote. Skipping setup."
    }

    Write-Log $logger ""
    Write-Log $logger "[Step 3] Ensure helper scripts are committed..."
    Push-Location $repoDir
    & $gitExe add -A 2>&1 | ForEach-Object { Write-Log $logger "  $_" }
    $dirty = (& $gitExe status --porcelain 2>&1) | Out-String
    if ($dirty.Trim()) {
        Write-Log $logger "  -> committing..."
        & $gitExe commit -m "Update push helpers" 2>&1 | ForEach-Object { Write-Log $logger "  $_" }
    } else {
        Write-Log $logger "  nothing to commit"
    }

    Write-Log $logger ""
    Write-Log $logger "[Step 4] git push -u origin main"
    $pushOutput = & $gitExe push -u origin main 2>&1
    foreach ($line in $pushOutput) { Write-Log $logger "  $line" }
    if ($LASTEXITCODE -ne 0) {
        Write-Log $logger ""
        Write-Log $logger "  push exit code = $LASTEXITCODE"
        Write-Log $logger "  Debug hints:"
        Write-Log $logger "   - Token expired?  Regenerate at https://github.com/settings/tokens"
        Write-Log $logger "   - Token scope missing 'repo'?  Edit the token and add it."
        Write-Log $logger "   - Owner mismatch?  Confirm repo https://github.com/LyuReiyoung/c-drive-cleanup exists."
        throw "push failed"
    }

    Write-Log $logger ""
    Write-Log $logger "========================================"
    Write-Log $logger "RESULT: SUCCESS"
    Write-Log $logger "Repo URL: https://github.com/LyuReiyoung/c-drive-cleanup"
    Write-Log $logger "========================================"
} catch {
    Write-Log $logger ""
    Write-Log $logger "========================================"
    Write-Log $logger "RESULT: FAILED"
    Write-Log $logger "Error: $_"
    Write-Log $logger "========================================"
} finally {
    Pop-Location -ErrorAction SilentlyContinue
    $logger.Writer.Close()
    $logger.Stream.Close()
    Start-Process notepad.exe $logFile
}
