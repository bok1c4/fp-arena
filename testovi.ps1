# Pokrece test.html u headless Chrome-u iz terminala.
# Upotreba: powershell -NoProfile -ExecutionPolicy Bypass -File testovi.ps1
# Izlaz se ispisuje i cuva u snimci\test-log.txt; snimak stranice je snimci\testovi.png.
# Kod izlaza: 0 ako prvi red rezultata pocinje sa "SVE PROLAZI", inace 1.
param([int]$Port = 8766)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
$OutputEncoding = [Console]::OutputEncoding

$projekat = $PSScriptRoot
$snimci = Join-Path $projekat "snimci"
$tmp = Join-Path ([IO.Path]::GetTempPath()) ("arena-testovi-" + [Guid]::NewGuid().ToString("N"))
$server = $null
$kod = 1

function Nadji-Chrome {
    $putanje = @(
        "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
        "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
        "$env:LocalAppData\Google\Chrome\Application\chrome.exe"
    )
    foreach ($p in $putanje) { if ($p -and (Test-Path $p)) { return $p } }
    return $null
}

function Port-Slobodan([int]$p) {
    $slusac = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, $p)
    try { $slusac.Start(); $slusac.Stop(); return $true } catch { return $false }
}

try {
    $chrome = Nadji-Chrome
    if (-not $chrome) { throw "Google Chrome nije pronadjen (ocekivan u Program Files\Google\Chrome\Application)." }
    $python = Get-Command python -ErrorAction SilentlyContinue
    if (-not $python) { throw "Python nije pronadjen u PATH-u (potreban za python -m http.server)." }
    if (-not (Test-Path (Join-Path $projekat "test.html"))) { throw "Nema test.html u $projekat." }

    New-Item -ItemType Directory -Force $snimci | Out-Null
    New-Item -ItemType Directory -Force $tmp | Out-Null

    while (-not (Port-Slobodan $Port)) { $Port = $Port + 1 }
    $adresa = "http://127.0.0.1:$Port/test.html"

    $server = Start-Process -FilePath $python.Source -PassThru -WindowStyle Hidden `
        -ArgumentList @("-m", "http.server", "$Port", "--bind", "127.0.0.1", "--directory", "`"$projekat`"")

    $radi = $false
    for ($i = 0; $i -lt 50 -and -not $radi; $i++) {
        try { Invoke-WebRequest -Uri $adresa -UseBasicParsing -TimeoutSec 2 | Out-Null; $radi = $true }
        catch { Start-Sleep -Milliseconds 200 }
    }
    if (-not $radi) { throw "Server na portu $Port nije odgovorio." }

    $zajednicko = @("--headless", "--disable-gpu", "--no-first-run", "--user-data-dir=`"$tmp`"", "--virtual-time-budget=8000")

    # Tekst rezultata: DOM stranice posle izvrsavanja skripte
    $domFajl = Join-Path $tmp "dom.html"
    Start-Process -FilePath $chrome -Wait -NoNewWindow -RedirectStandardOutput $domFajl `
        -RedirectStandardError (Join-Path $tmp "dom-err.txt") `
        -ArgumentList ($zajednicko + @("--dump-dom", $adresa))
    $dom = [IO.File]::ReadAllText($domFajl, [Text.Encoding]::UTF8)
    $m = [regex]::Match($dom, '(?s)<pre id="izlaz">(.*?)</pre>')
    if (-not $m.Success) { throw "Stranica nije dala izlaz (nema elementa #izlaz u DOM-u)." }
    $tekst = [System.Net.WebUtility]::HtmlDecode($m.Groups[1].Value).Trim() -replace "`r`n", "`n"
    if ($tekst -eq "" -or $tekst -eq [string][char]0x2026) { throw "Stranica nije dala izlaz (skripta se nije izvrsila)." }
    $redovi = $tekst -split "`n"

    # Snimak stranice
    $png = Join-Path $snimci "testovi.png"
    Start-Process -FilePath $chrome -Wait -NoNewWindow -RedirectStandardError (Join-Path $tmp "png-err.txt") `
        -ArgumentList ($zajednicko + @("--screenshot=`"$png`"", "--window-size=900,1500", $adresa))

    $verzija = (Get-Item $chrome).VersionInfo.ProductVersion
    $izlaz = @(
        "Arena - testovi",
        ("Vreme:   " + (Get-Date -Format "yyyy-MM-dd HH:mm:ss")),
        "Chrome:  $verzija",
        "Fajl:    test.html (testira Arena.html)",
        ""
    ) + $redovi + @("", ("Rezultat: " + $redovi[0]))

    $izlaz | ForEach-Object { Write-Host $_ }
    [IO.File]::WriteAllLines((Join-Path $snimci "test-log.txt"), [string[]]$izlaz, (New-Object System.Text.UTF8Encoding($false)))

    if ($redovi[0].StartsWith("SVE PROLAZI")) { $kod = 0 } else { $kod = 1 }
}
catch {
    Write-Host ("GRESKA: " + $_.Exception.Message)
    $kod = 1
}
finally {
    if ($server -and -not $server.HasExited) { Stop-Process -Id $server.Id -Force -ErrorAction SilentlyContinue }
    if (Test-Path $tmp) { Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue }
}
exit $kod
