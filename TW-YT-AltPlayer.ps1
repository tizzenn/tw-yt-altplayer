<#
═══════════════════════════════════════════════════════════════════════
  TW-YT-AltPlayer.ps1  (v6)
  ---------------------------------------------------------------------
  Sirve tu HTML en http://localhost con Python (que ya tienes) y abre
  Firefox cuando el servidor YA responde. Si Python fallara, cae al
  servidor propio de PowerShell. Si algo va mal, la ventana no se
  cierra: muestra el error.

  v6: el script DETECTA SU PROPIA CARPETA. Mete todos los ficheros
  (.html .ps1 .bat .ico) dentro de una carpeta "TW-YT-AltPlayer" y
  ponla donde quieras (p.ej. el Escritorio). Ya no hay rutas fijas.
  La primera vez crea un acceso directo "TW-YT-AltPlayer.lnk" con icono
  en el Escritorio, que apunta al .bat dentro de la carpeta.
═══════════════════════════════════════════════════════════════════════
#>

$ErrorActionPreference = "Stop"

# El HTML se busca en la MISMA carpeta que este script (autodetectada), no
# en una ruta fija. Asi la carpeta TW-YT-AltPlayer puede estar donde quieras
# (Escritorio, Documentos, otra unidad...) y todo sigue funcionando.
$ScriptDir = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Path }
$HtmlPath  = Join-Path $ScriptDir "TW-YT-AltPlayer.html"
$Port      = 8777

try {
    $HtmlFile  = Split-Path -Leaf   $HtmlPath
    Set-Location $ScriptDir

    Write-Host ""
    Write-Host "  === TW-YT-AltPlayer - lanzador (v6) ===" -ForegroundColor Magenta
    Write-Host ""

    # --- Crear acceso directo .lnk con icono propio (solo la primera vez) ---
    try {
        $desktop  = [Environment]::GetFolderPath("Desktop")
        $lnkPath  = Join-Path $desktop "TW-YT-AltPlayer.lnk"
        $batPath  = Join-Path $ScriptDir "TW-YT-AltPlayer.bat"
        $icoPath  = Join-Path $ScriptDir "TW-YT-AltPlayer.ico"
        if ((Test-Path $batPath) -and -not (Test-Path $lnkPath)) {
            $ws = New-Object -ComObject WScript.Shell
            $sc = $ws.CreateShortcut($lnkPath)
            $sc.TargetPath       = $batPath
            $sc.WorkingDirectory = $ScriptDir
            $sc.WindowStyle      = 7   # minimizado
            $sc.Description       = "TW-YT-AltPlayer - reproductor Twitch + YouTube"
            if (Test-Path $icoPath) { $sc.IconLocation = "$icoPath,0" }
            $sc.Save()
            Write-Host "  [ok] Acceso directo creado en el Escritorio con icono." -ForegroundColor Green
        }
    } catch { Write-Host "  (No se pudo crear el acceso directo, no es critico.)" -ForegroundColor DarkYellow }


    if (-not (Test-Path $HtmlPath)) {
        Write-Host ""
        Write-Host "  [ERROR] No encuentro TW-YT-AltPlayer.html en esta carpeta:" -ForegroundColor Red
        Write-Host "     $ScriptDir" -ForegroundColor Yellow
        Write-Host ""
        Write-Host "  Contenido actual de la carpeta:" -ForegroundColor Yellow
        Get-ChildItem -Force $ScriptDir | ForEach-Object { Write-Host "     - $($_.Name)" -ForegroundColor Gray }
        Write-Host ""
        Write-Host "  Causa habitual: al descomprimir quedo una carpeta dentro de" -ForegroundColor Yellow
        Write-Host "  otra (TW-YT-AltPlayer\TW-YT-AltPlayer). Asegurate de que los 4" -ForegroundColor Yellow
        Write-Host "  ficheros (.html .ps1 .bat .ico) esten JUNTOS en la misma carpeta." -ForegroundColor Yellow
        throw "No encuentro el archivo: $HtmlPath"
    }
    Write-Host "  [ok] Archivo encontrado." -ForegroundColor Green

    # --- Firefox ---------------------------------------------------------
    $firefox = $null
    foreach ($p in @("$env:ProgramFiles\Mozilla Firefox\firefox.exe","${env:ProgramFiles(x86)}\Mozilla Firefox\firefox.exe")) {
        if (Test-Path $p) { $firefox = $p; break }
    }
    function Abrir-Navegador($u) { if ($firefox) { Start-Process $firefox $u } else { Start-Process $u } }

    # --- Puerto libre ----------------------------------------------------
    # Doble comprobacion: (1) que podamos ESCUCHAR en el puerto, y (2) que
    # NO haya ya alguien respondiendo ahi (un servidor viejo de un intento
    # anterior).
    # IMPORTANTE: si lo que responde en el puerto ES nuestro propio servidor
    # (sirve nuestro HTML), lo REUTILIZAMOS en vez de saltar de puerto.
    # Saltar de puerto cambia el origen (localhost:8777 vs :8778) y el
    # navegador guarda el localStorage POR ORIGEN, asi que el salto hacia
    # perder ajustes entre sesiones (modo teatro/navegador, token, caches).
    # Solo saltamos si el puerto lo ocupa OTRA cosa (causa del 404 antiguo).
    function Test-PuedoEscuchar($p) {
        try { $l=[System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Any,$p); $l.Start(); $l.Stop(); return $true } catch { return $false }
    }
    function Hay-ServidorVivo($p) {
        try {
            $c = [System.Net.Sockets.TcpClient]::new()
            $iar = $c.BeginConnect("127.0.0.1", $p, $null, $null)
            $vivo = $false
            if ($iar.AsyncWaitHandle.WaitOne(300)) { $c.EndConnect($iar); $vivo = $c.Connected }
            $c.Close(); return $vivo
        } catch { return $false }
    }
    function Es-NuestroServidor($p) {
        try {
            $resp = Invoke-WebRequest -Uri "http://127.0.0.1:$p/$HtmlFile" -UseBasicParsing -TimeoutSec 3
            return ($resp.StatusCode -eq 200 -and $resp.Content -match "TW-YT-AltPlayer")
        } catch { return $false }
    }
    while ((-not (Test-PuedoEscuchar $Port)) -or (Hay-ServidorVivo $Port)) {
        if ((Hay-ServidorVivo $Port) -and (Es-NuestroServidor $Port)) {
            $Url = "http://localhost:$Port/$HtmlFile"
            Write-Host "  [ok] Ya hay un servidor nuestro en el puerto $Port (de una sesion" -ForegroundColor Green
            Write-Host "       anterior). Lo reutilizo para no cambiar de puerto y conservar" -ForegroundColor Green
            Write-Host "       tus ajustes guardados. Abriendo Firefox:" -ForegroundColor Green
            Write-Host "     $Url" -ForegroundColor Cyan
            Abrir-Navegador $Url
            Write-Host ""
            Write-Host "  Esta ventana puede cerrarse: el servidor ya estaba en marcha." -ForegroundColor Yellow
            Start-Sleep -Seconds 4
            exit 0
        }
        Write-Host "  Puerto $Port ocupado por otro proceso, probando $($Port+1)..." -ForegroundColor DarkYellow
        $Port++
        if ($Port -gt 8827) { throw "No hay puerto libre entre 8777 y 8827. Cierra ventanas/servidores anteriores y reintenta." }
    }
    $Url = "http://localhost:$Port/$HtmlFile"
    Write-Host "  [ok] Puerto $Port libre. Sirviendo desde: $ScriptDir" -ForegroundColor Green

    # --- Buscar el Python REAL (descartando el senuelo de la Store) ------
    # Get-Command puede devolver varios; recorremos todos y nos quedamos
    # con el primero que NO este en WindowsApps y que responda --version.
    $python = $null
    $candidatos = @()
    foreach ($c in @("python","py","python3")) {
        $candidatos += (Get-Command $c -All -ErrorAction SilentlyContinue)
    }
    foreach ($cand in $candidatos) {
        if (-not $cand) { continue }
        if ($cand.Source -like "*WindowsApps*") { continue }   # senuelo Store, saltar
        try {
            $v = & $cand.Source "--version" 2>&1
            if ($LASTEXITCODE -eq 0 -and "$v" -match "Python") { $python = $cand.Source; break }
        } catch { }
    }

    # ═════════════════════════════════════════════════════════════════════
    #  OPCION A: Python (preferida)
    # ═════════════════════════════════════════════════════════════════════
    # La persistencia de ajustes (modo teatro/navegador y YouTube on/off) se
    # guarda en un archivo en disco a traves de ESTE servidor, para que
    # sobreviva aunque Firefox borre cookies y localStorage al cerrar (o vaya
    # en modo privado). El servidor de Python (http.server) no acepta POST,
    # asi que forzamos el servidor propio de PowerShell, que si sabe escribir
    # el archivo twyt-settings.json.
    $ForzarPowerShell = $true
    $usarPowerShell = $false
    if ($python -and -not $ForzarPowerShell) {
        Write-Host "  [ok] Python: $python" -ForegroundColor Green
        Write-Host "  Arrancando servidor..." -ForegroundColor Green

        # Servimos con Python escuchando en TODAS las interfaces locales.
        # No forzamos --bind 127.0.0.1 porque entonces abrir con "localhost"
        # (que el login de Twitch necesita como Redirect URL) podria resolver
        # a IPv6 ::1 y no conectar. Sin --bind, http.server escucha en 0.0.0.0
        # (todas IPv4), y sondeamos por 127.0.0.1 que siempre casa con eso.
        $proc = Start-Process $python `
                    -ArgumentList "-m","http.server","$Port" `
                    -WorkingDirectory $ScriptDir -PassThru -WindowStyle Hidden

        # Sondeo por TCP a 127.0.0.1 (fiable: coincide con 0.0.0.0 IPv4, sin
        # proxy, sin depender de la version de PowerShell ni de resolucion DNS).
        $ok = $false
        $murio = $false
        for ($i=0; $i -lt 75; $i++) {   # hasta ~15s
            Start-Sleep -Milliseconds 200

            if ($proc.HasExited) {
                Write-Host "  El servidor de Python se cerro (codigo $($proc.ExitCode))." -ForegroundColor DarkYellow
                $murio = $true; break
            }

            try {
                $client = [System.Net.Sockets.TcpClient]::new()
                $iar = $client.BeginConnect("127.0.0.1", $Port, $null, $null)
                if ($iar.AsyncWaitHandle.WaitOne(400)) {
                    $client.EndConnect($iar)
                    if ($client.Connected) { $ok = $true }
                }
                $client.Close()
            } catch { }
            if ($ok) { break }
        }

        if ($ok) {
            # Abrimos con localhost (coherente con la Redirect URL de Twitch).
            $Url = "http://localhost:$Port/$HtmlFile"
            Write-Host "  [ok] Servidor respondiendo. Abriendo Firefox:" -ForegroundColor Green
            Write-Host "     $Url" -ForegroundColor Cyan
            Abrir-Navegador $Url

            Write-Host ""
            Write-Host "  >> DEJA ESTA VENTANA ABIERTA mientras veas streams." -ForegroundColor Yellow
            Write-Host "  >> Cierrala para apagar el servidor." -ForegroundColor Yellow
            Write-Host ""

            try { Wait-Process -Id $proc.Id }
            finally { if (-not $proc.HasExited) { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue } }
            exit 0
        } else {
            # Python no levanto el servidor a tiempo o murio: limpiamos y
            # probamos con el servidor propio de PowerShell (Opcion B).
            if (-not $proc.HasExited) { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue }
            Write-Host "  Python no sirvio la pagina; paso al servidor interno de PowerShell." -ForegroundColor DarkYellow
            $usarPowerShell = $true
        }
    }

    # ═════════════════════════════════════════════════════════════════════
    #  OPCION B: servidor propio de PowerShell
    #  (reserva: si no hay Python, o si Python no logro servir la pagina)
    # ═════════════════════════════════════════════════════════════════════
    if (-not $python) {
        Write-Host "  Python real no encontrado. Uso el servidor de PowerShell." -ForegroundColor DarkYellow
    } elseif ($ForzarPowerShell) {
        Write-Host "  Uso el servidor de PowerShell (guarda tus ajustes en disco)." -ForegroundColor Green
    }

    # HttpListener maneja localhost en IPv4 e IPv6 a la vez, asi que aqui
    # "localhost" es seguro (y coincide con la Redirect URL de Twitch).
    $Url = "http://localhost:$Port/$HtmlFile"

    $listener = [System.Net.HttpListener]::new()
    $listener.Prefixes.Add("http://localhost:$Port/")
    $listener.Start()
    Write-Host "  [ok] Servidor iniciado en $Url" -ForegroundColor Green

    Start-Sleep -Milliseconds 300
    Abrir-Navegador $Url

    Write-Host ""
    Write-Host "  >> DEJA ESTA VENTANA ABIERTA mientras veas streams." -ForegroundColor Yellow
    Write-Host "  >> Cierrala para apagar el servidor." -ForegroundColor Yellow
    Write-Host ""

    $mime = @{
        ".html"="text/html; charset=utf-8"; ".htm"="text/html; charset=utf-8"
        ".js"="application/javascript"; ".css"="text/css"
        ".png"="image/png"; ".jpg"="image/jpeg"; ".jpeg"="image/jpeg"
        ".gif"="image/gif"; ".svg"="image/svg+xml"; ".ico"="image/x-icon"; ".json"="application/json"
    }
    while ($listener.IsListening) {
        $ctx = $listener.GetContext(); $req = $ctx.Request; $res = $ctx.Response
        try {
            $rel = [System.Uri]::UnescapeDataString($req.Url.AbsolutePath.TrimStart('/'))
            if ([string]::IsNullOrWhiteSpace($rel)) { $rel = $HtmlFile }
            $full = Join-Path $ScriptDir $rel

            # Guardado de ajustes en disco (POST). Es lo que hace que el modo
            # teatro/navegador y el on/off de YouTube sobrevivan entre sesiones
            # aunque el navegador borre cookies y localStorage al cerrarse.
            if ($req.HttpMethod -eq 'POST' -and $rel -eq 'twyt-settings.json') {
                $reader = New-Object System.IO.StreamReader($req.InputStream, $req.ContentEncoding)
                $cuerpo = $reader.ReadToEnd(); $reader.Close()
                [System.IO.File]::WriteAllText($full, $cuerpo, (New-Object System.Text.UTF8Encoding($false)))
                $res.StatusCode = 200
                $res.ContentType = "application/json"
                $res.Headers.Add("Cache-Control","no-cache")
                $m = [System.Text.Encoding]::UTF8.GetBytes('{"ok":true}')
                $res.ContentLength64 = $m.Length
                $res.OutputStream.Write($m, 0, $m.Length)
            }
            elseif (Test-Path $full -PathType Leaf) {
                $bytes = [System.IO.File]::ReadAllBytes($full)
                $ext = [System.IO.Path]::GetExtension($full).ToLower()
                if ($mime.ContainsKey($ext)) { $res.ContentType = $mime[$ext] }
                $res.Headers.Add("Cache-Control","no-cache")
                $res.ContentLength64 = $bytes.Length
                $res.OutputStream.Write($bytes, 0, $bytes.Length)
            } else {
                $res.StatusCode = 404
                $m = [System.Text.Encoding]::UTF8.GetBytes("404: $rel")
                $res.OutputStream.Write($m, 0, $m.Length)
            }
        } catch { try { $res.StatusCode = 500 } catch {} }
        finally { try { $res.OutputStream.Close() } catch {} }
    }
}
catch {
    Write-Host ""
    Write-Host "  [ERROR] $($_.Exception.Message)" -ForegroundColor Red
    Write-Host ""
    Read-Host "  Pulsa ENTER para cerrar esta ventana"
}