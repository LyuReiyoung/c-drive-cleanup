# Push c-drive-cleanup skill to GitHub
# Pure PowerShell entry, UTF-8 BOM log output, no cmd encoding traps.

$ErrorActionPreference = 'Continue'

$logFile = Join-Path $PSScriptRoot 'push_log.txt'
$repoDir = $PSScriptRoot
$gitExe  = 'C:\Users\Huawei\.workbuddy\binaries\PortableGit\versions\1.2.0\mingw64\bin\git.exe'

# Build a clean ASCII log with a UTF-8 BOM so Notepad shows Chinese correctly.
$utf8Bom = New-Object System.Text.UTF8Encoding $true
$stream = [System.IO.File]::OpenWrite($logFile)
$writer = New-Object System.IO.StreamWriter($stream, $utf8Bom)
$writer.WriteLine("========================================")
$writer.WriteLine("Push c-drive-cleanup skill to GitHub")
$writer.WriteLine("Repo:  $repoDir")
$writer.WriteLine("Time:  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
$writer.WriteLine("========================================")
$writer.WriteLine("")

$ok = $true

# ----- Step 1: Make sure push_to_github.bat and push_to_github.ps1 are committed -----
$writer.WriteLine("[Step 1] Add helper scripts (bat + ps1) to commit if missing...")
Push-Location $repoDir
try {
    & $gitExe add push_to_github.bat push_to_github.ps1 2>&1 | ForEach-Object { $writer.WriteLine("  $_") }
    $status = & $gitExe status --porcelain 2>&1
    if ($status) {
        $writer.WriteLine("  -> committing changes...")
        & $gitExe commit -m "Add GitHub push helper script" 2>&1 | ForEach-Object { $writer.WriteLine("  $_") }
    } else {
        $writer.WriteLine("  -> nothing new to commit")
    }
} catch {
    $writer.WriteLine("  ERROR: $_")
    $ok = $false
}

# ----- Step 2: Push to GitHub -----
$writer.WriteLine("")
$writer.WriteLine("[Step 2] Push to GitHub (https://github.com/LyuReiyoung/c-drive-cleanup)...")
$writer.WriteLine("  If a login window pops up, complete the GitHub auth there.")
$writer.WriteLine("")
try {
    $pushOutput = & $gitExe push -u origin main 2>&1
    foreach ($line in $pushOutput) { $writer.WriteLine("  $line") }
    if ($LASTEXITCODE -ne 0) {
        $writer.WriteLine("")
        $writer.WriteLine("  push exit code = $LASTEXITCODE")
        $ok = $false
    }
} catch {
    $writer.WriteLine("  ERROR: $_")
    $ok = $false
}
Pop-Location

# ----- Step 3: Result -----
$writer.WriteLine("")
$writer.WriteLine("========================================")
if ($ok) {
    $writer.WriteLine("RESULT: SUCCESS")
    $writer.WriteLine("Repo URL: https://github.com/LyuReiyoung/c-drive-cleanup")
} else {
    $writer.WriteLine("RESULT: FAILED")
    $writer.WriteLine("Common causes:")
    $writer.WriteLine("  1. Not logged into GitHub yet (a browser window should have popped up)")
    $writer.WriteLine("  2. Network problem pushing to github.com")
    $writer.WriteLine("  3. Repo does not exist or you are not the owner")
    $writer.WriteLine("Try running this script again after fixing the cause above.")
}
$writer.WriteLine("========================================"
)
$writer.Close()
$stream.Close()

# Open the log in Notepad so the user sees a clean UTF-8 rendering (no cmd mojibake).
Start-Process notepad.exe $logFile
