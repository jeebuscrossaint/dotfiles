# Windows Dotfiles Installer
#   -Minecraft  set up the 1.8.9 PvP instance without asking

param([switch]$Minecraft)

$repo = Split-Path -Parent $MyInvocation.MyCommand.Path

# Opt-in extras, asked up front like install.fish does. Default no.
if (-not $Minecraft) {
    $Minecraft = (Read-Host "  set up Minecraft (Prism Launcher, the 1.8.9 PvP mods and config)? [y/N]") -match '^\s*y'
}

$profileSrc = Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) "windows\Microsoft.PowerShell_profile.ps1"
$profileDst = Join-Path $env:USERPROFILE "Documents\PowerShell\Microsoft.PowerShell_profile.ps1"

New-Item -ItemType Directory -Path (Split-Path -Parent $profileDst) -Force | Out-Null
Copy-Item -Path $profileSrc -Destination $profileDst -Force
Write-Host "[OK] $profileDst" -ForegroundColor Green

# Rainmeter: the conky panels (windows\rainmeter) and their layout.
# Skins and layout are JUNCTIONED, not copied, so edits in the repo are live.
# Rainmeter.ini itself is not linked: Rainmeter rewrites it on every move, so
# the tracked layout is loaded over it instead.
$rmSrc = Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) "windows\rainmeter"
if (-not (Get-Command rainmeter -ErrorAction SilentlyContinue)) {
    scoop bucket add extras 2>$null
    scoop install extras/rainmeter
}
$rmHome = Join-Path $env:USERPROFILE "scoop\persist\rainmeter"
$rmExe  = Join-Path $env:USERPROFILE "scoop\apps\rainmeter\current\Rainmeter.exe"
foreach ($link in @(
    @{ Path = "$rmHome\Skins\conky";   Target = "$rmSrc\conky" },
    @{ Path = "$rmHome\Layouts\conky"; Target = "$rmSrc\Layouts\conky" }
)) {
    New-Item -ItemType Directory -Path (Split-Path -Parent $link.Path) -Force | Out-Null
    if (Test-Path $link.Path) { (Get-Item $link.Path).Delete() }
    New-Item -ItemType Junction -Path $link.Path -Target $link.Target | Out-Null
    Write-Host "[OK] $($link.Path)" -ForegroundColor Green
}
# Colours: coat writes ~/.config/rainmeter/coat.inc when `rainmeter` is in coat.yaml's enabled list.
if (Get-Command coat -ErrorAction SilentlyContinue) { coat apply rainmeter | Out-Null }
if (-not (Get-Process Rainmeter -ErrorAction SilentlyContinue)) { Start-Process $rmExe; Start-Sleep 3 }
& $rmExe !LoadLayout conky
Write-Host "[OK] Rainmeter layout: conky" -ForegroundColor Green
# Start at login. Points at scoop's `current` junction, so updates keep working.
Set-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run" -Name Rainmeter -Value "`"$rmExe`""
Write-Host "[OK] Rainmeter starts at login" -ForegroundColor Green

# --- minecraft ----------------------------------------------------------------

# Same deal as install.fish: ~40M of jars off the network, so only when asked.
# Mods come from minecraft\mods.txt, the OneConfig/options snapshot from
# minecraft\instance. Java is left to Prism (AutomaticJava), which pulls
# Mojang's jre-legacy the first time the instance launches.
if ($Minecraft) {
    $ProgressPreference = 'SilentlyContinue'  # IWR crawls with the progress bar on
    if (-not (Get-Command prismlauncher -ErrorAction SilentlyContinue)) {
        scoop bucket add games 2>$null
        scoop install games/prismlauncher
    }
    # scoop ships the portable build, so data lives in persist, not %APPDATA%.
    $prism = Join-Path $env:USERPROFILE "scoop\persist\prismlauncher"
    if (-not (Test-Path $prism)) { $prism = Join-Path $env:APPDATA "PrismLauncher" }
    $inst = Join-Path $prism "instances\1.8.9"
    $mc   = Join-Path $inst "minecraft"
    $mods = Join-Path $mc "mods"
    New-Item -ItemType Directory -Path $mods -Force | Out-Null

    # These two make the folder an instance -- Prism scans for instance.cfg.
    # Only written when absent, so an instance made in Prism keeps its settings.
    if (-not (Test-Path "$inst\mmc-pack.json")) {
        Set-Content "$inst\mmc-pack.json" '{"components":[{"cachedName":"LWJGL 2","dependencyOnly":true,"uid":"org.lwjgl","version":"2.9.4-nightly-20150209"},{"cachedName":"Minecraft","important":true,"uid":"net.minecraft","version":"1.8.9"},{"cachedName":"Forge","uid":"net.minecraftforge","version":"11.15.1.2318"}],"formatVersion":1}'
    }
    if (-not (Test-Path "$inst\instance.cfg")) {
        # Borderless: F11 is exclusive fullscreen and black-screens on alt-tab,
        # and Patcher's windowedFullscreen did not take with OptiFine in the
        # mix. An undecorated LWJGL window the size of the screen does the same
        # job with no mod involved -- just never press F11.
        $vc = Get-CimInstance Win32_VideoController | Where-Object CurrentHorizontalResolution | Select-Object -First 1
        $w = if ($vc) { $vc.CurrentHorizontalResolution } else { 1920 }
        $h = if ($vc) { $vc.CurrentVerticalResolution } else { 1080 }
        Set-Content "$inst\instance.cfg" @(
            '[General]', 'ConfigVersion=1.3', 'InstanceType=OneSix', 'name=1.8.9',
            'AutomaticJava=true',
            'OverrideMemory=true', 'MinMemAlloc=3072', 'MaxMemAlloc=3072',
            'OverrideWindow=true', "MinecraftWinWidth=$w", "MinecraftWinHeight=$h",
            'OverrideJavaArgs=true',
            'JvmArgs="-XX:+UseG1GC -XX:+UnlockExperimentalVMOptions -XX:G1NewSizePercent=20 -XX:G1ReservePercent=20 -XX:MaxGCPauseMillis=50 -XX:G1HeapRegionSize=32M -XX:+AlwaysPreTouch -XX:+DisableExplicitGC -Dsun.rmi.dgc.server.gcInterval=2147483646 -Dorg.lwjgl.opengl.Window.undecorated=true"'
        )
        Write-Host "[OK] created the instance - Forge 11.15.1.2318, 3G heap, borderless ${w}x$h" -ForegroundColor Green
    }

    # Optimus: without this Windows runs the game on the Intel iGPU (~50fps
    # here, against 300+ on the 4070). Same as Settings > Display > Graphics >
    # High performance, for every java Prism ships. Keeps whatever else the
    # value held (AutoHDREnable and friends). Both spellings of the path,
    # because `current` is a junction and Windows matches the literal string.
    $gpuKey = "HKCU:\Software\Microsoft\DirectX\UserGpuPreferences"
    New-Item $gpuKey -Force -ErrorAction SilentlyContinue | Out-Null
    foreach ($root in "$env:USERPROFILE\scoop\apps\prismlauncher\current\java", "$prism\java") {
        foreach ($rt in 'jre-legacy', 'java-runtime-delta', 'java-runtime-epsilon') {
            foreach ($exe in 'javaw.exe', 'java.exe') {
                $p = "$root\$rt\bin\$exe"
                $old = (Get-ItemProperty $gpuKey -Name $p -ErrorAction SilentlyContinue).$p
                $rest = @(($old -split ';') | Where-Object { $_ -and $_ -notmatch '^GpuPreference=' })
                Set-ItemProperty $gpuKey -Name $p -Value (((@('GpuPreference=2') + $rest) -join ';') + ';')
            }
        }
    }
    Write-Host "[OK] Prism's java pinned to the high-performance GPU" -ForegroundColor Green

    if (Get-ChildItem $mods -Filter *.jar -ErrorAction SilentlyContinue) {
        Write-Host "     mods already installed, skipping" -ForegroundColor DarkGray
    } else {
        # One URL at a time, so a dead link costs one mod, not the rest.
        $failed = @()
        foreach ($url in (Get-Content "$repo\minecraft\mods.txt" | ForEach-Object Trim | Where-Object { $_ -and $_ -notmatch '^#' })) {
            $name = [Uri]::UnescapeDataString(($url -split '/')[-1])
            try { Invoke-WebRequest $url -OutFile (Join-Path $mods $name) -UseBasicParsing -ErrorAction Stop }
            catch { $failed += $name }
        }
        if ($failed) { Write-Host "[!!] $($failed.Count) mod(s) failed: $($failed -join ', ')" -ForegroundColor Yellow }
        New-Item -ItemType Directory -Path "$mods\.index" -Force | Out-Null
        Copy-Item "$repo\minecraft\.index\*" "$mods\.index" -Force

        # OptiFine is not in mods.txt: its downloadx token rotates, and a stale
        # one answers 200 with a "Request not found." body. Scrape a fresh
        # token, then check for the zip magic. A bare request gets refused.
        $of = Join-Path $mods "OptiFine_1.8.9_HD_U_L5.jar"
        $ua = "Mozilla/5.0"
        try {
            $page = (Invoke-WebRequest "https://optifine.net/adloadx?f=OptiFine_1.8.9_HD_U_L5.jar" -UserAgent $ua -UseBasicParsing).Content
            $href = [regex]::Match($page, "downloadx\?f=OptiFine_1\.8\.9_HD_U_L5[^'`"]*").Value.Replace('&amp;', '&')
            if ($href) { Invoke-WebRequest "https://optifine.net/$href" -UserAgent $ua -OutFile $of -UseBasicParsing }
        } catch {}
        if ((Test-Path $of) -and ([IO.File]::ReadAllBytes($of)[0..1] -join ',') -eq '80,75') {
            Write-Host "     OptiFine L5 fetched" -ForegroundColor DarkGray
        } else {
            Remove-Item $of -ErrorAction Ignore
            Write-Host "[!!] OptiFine failed - grab it from optifine.net and drop it in $mods" -ForegroundColor Yellow
        }
        Write-Host "[OK] $((Get-ChildItem $mods -Filter *.jar).Count) mods installed" -ForegroundColor Green
    }

    # HUD layout, keybinds, Patcher (borderless F11) and friends. Never
    # overwrites: an existing file is the instance's own newer state.
    $cfgSrc = "$repo\minecraft\instance"
    $copied = 0
    Get-ChildItem $cfgSrc -Recurse -File | ForEach-Object {
        $dst = Join-Path $mc $_.FullName.Substring($cfgSrc.Length + 1)
        if (-not (Test-Path -LiteralPath $dst)) {
            New-Item -ItemType Directory -Path (Split-Path -Parent $dst) -Force | Out-Null
            Copy-Item -LiteralPath $_.FullName -Destination $dst
            $copied++
        }
    }
    Write-Host "[OK] Minecraft config: $copied file(s) placed" -ForegroundColor Green
}
