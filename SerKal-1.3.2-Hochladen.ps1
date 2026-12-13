param([switch]$NurWebseiten)

$ErrorActionPreference = 'Stop'
$repository = $PSScriptRoot
$stage = Join-Path ([IO.Path]::GetTempPath()) ('serkal-release-' + [guid]::NewGuid())
$windows = 'SerKal-Desktop-1.3.2-Windows-x64-Setup.exe'
$ubuntu = 'SerKal-Desktop-1.3.2-Ubuntu-amd64.deb'
$packages = @(
    @{ Source = $windows; Target = 'serkal-desktop.exe'; Sum = 'serkal-desktop.sha256'; Hash = '374b3af62340def48492987de6cc910d5cf96f2c2c6555299afe615c8d0b3d07' }
    @{ Source = $ubuntu; Target = $ubuntu; Sum = "$ubuntu.sha256"; Hash = 'e1a7cbfb5d478273611f3cf6b816b8f99082efa6d008bbf28d86a2605dfc86d1' }
)
if ($NurWebseiten) { $packages = @() }
$pages = @('installation.html','installation-en.html','neu-in-1.2.html','whats-new-1.2.html','serkal-benutzerhandbuch.html','serkal-installieren.html','install-serkal.html')
try {
    New-Item -ItemType Directory -Path $stage | Out-Null
    foreach ($package in $packages) {
        $source = @('C:\aus_check', $repository) |
            ForEach-Object { Join-Path $_ $package.Source } |
            Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } |
            Select-Object -First 1
        if (!$source) { throw "Datei fehlt in C:\aus_check: $($package.Source)" }
        $target = Join-Path $stage $package.Target
        Copy-Item -LiteralPath $source -Destination $target
        if ((Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash -ne $package.Hash) {
            throw "Pruefsumme falsch: $($package.Source)"
        }
        Set-Content -LiteralPath (Join-Path $stage $package.Sum) -Value "$($package.Hash)  $($package.Target)" -Encoding Ascii
    }
    $pin = '46ed44fd5e5bd9b87ab03e2f994478474f1097f1'
    & git -C $repository archive --format=zip "--output=$stage\pages.zip" $pin -- @($pages | ForEach-Object { "up/$_" })
    if ($LASTEXITCODE -ne 0) { throw 'Die Website-Dateien fehlen im lokalen Git-Stand.' }
    Expand-Archive -LiteralPath "$stage\pages.zip" -DestinationPath $stage
    $winScp = @("${env:ProgramFiles(x86)}\WinSCP\WinSCP.com", "$env:ProgramFiles\WinSCP\WinSCP.com") |
        Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    if (!$winScp) { throw 'WinSCP.com fehlt.' }
    $session = Get-ChildItem 'HKCU:\Software\Martin Prikryl\WinSCP 2\Sessions' |
        Where-Object { $p = Get-ItemProperty $_.PSPath; $p.HostName -eq 'w0223f39.kasserver.com' -and $p.UserName -eq 'w0223f39' } |
        Select-Object -First 1
    if (!$session) { throw 'Die gespeicherte WinSCP-Sitzung fehlt.' }
    $name = [uri]::UnescapeDataString($session.PSChildName)
    $script = @('option batch abort', 'option confirm off', ('open "{0}"' -f $name), 'cd "/serkal.de/"')
    foreach ($package in $packages) {
        foreach ($file in @($package.Target, $package.Sum)) { $script += 'put -transfer=binary "{0}\{1}" "dl/{1}"' -f $stage, $file }
    }
    foreach ($page in $pages) { $script += 'put -transfer=binary "{0}\up\{1}" "{1}"' -f $stage, $page }
    $script += 'exit'
    $script | Set-Content -LiteralPath "$stage\upload.txt" -Encoding UTF8
    & $winScp "/script=$stage\upload.txt"
    if ($LASTEXITCODE -ne 0) { throw 'Der Upload wurde unterbrochen. WinSCP-Ausgabe pruefen.' }
    Write-Host 'Upload fertig. Pruefe jetzt die oeffentlichen Dateien.'
    function Get-ResponseText($response) {
        if ($response.Content -is [byte[]]) {
            return [Text.Encoding]::UTF8.GetString($response.Content).Trim()
        }
        return ([string]$response.Content).Trim()
    }
    foreach ($package in $packages) {
        $download = Join-Path $stage 'live-package'
        $sum = Invoke-WebRequest -UseBasicParsing -Uri "https://serkal.de/dl/$($package.Sum)?release=132"
        if ((Get-ResponseText $sum) -ne "$($package.Hash)  $($package.Target)") { throw "Live-Pruefsummendatei abweichend: $($package.Sum)" }
        Invoke-WebRequest -UseBasicParsing -Uri "https://serkal.de/dl/$($package.Target)?release=132" -OutFile $download
        if ((Get-FileHash -LiteralPath $download -Algorithm SHA256).Hash -ne $package.Hash) { throw "Live-Pruefsumme abweichend: $($package.Target)" }
    }
    $verificationId = [guid]::NewGuid().ToString('N')
    foreach ($page in $pages) {
        $live = Invoke-WebRequest -UseBasicParsing -Uri "https://serkal.de/${page}?verify=$verificationId"
        if (((Get-ResponseText $live) -replace "`r`n", "`n") -cne ((Get-Content -LiteralPath "$stage\up\$page" -Raw -Encoding UTF8).Trim() -replace "`r`n", "`n")) { throw "Live-Seite abweichend: $page" }
    }
    if ($NurWebseiten) { Write-Host 'FERTIG: Website ist live geprueft.' }
    else { Write-Host 'FERTIG: Windows, Ubuntu und die Website sind live geprueft.' }
} catch {
    Write-Host $_.Exception.Message
    exit 1
} finally {
    if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
}
