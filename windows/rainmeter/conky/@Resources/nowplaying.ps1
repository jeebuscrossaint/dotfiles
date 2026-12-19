# nowplaying.ps1 -- keeps "artist<TAB>title" of the current media session in
# the file given as $args[0], every 5 s; conky's playerctl call, for Windows.
#
# One long-lived process rather than one per read: a PowerShell start is ~0.9 s.
# RunCommand kills it when the skin unloads or refreshes; it also exits on its
# own once Rainmeter is gone, so a crash cannot orphan it.
param([string]$Out)
$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$asTask = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
    $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and
    $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' } | Select-Object -First 1
function Await($op, $t) { $task = $asTask.MakeGenericMethod($t).Invoke($null, @($op)); $task.Wait(-1) | Out-Null; $task.Result }
$mgrT  = [Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager, Windows.Media.Control, ContentType = WindowsRuntime]
$propT = [Windows.Media.Control.GlobalSystemMediaTransportControlsSessionMediaProperties, Windows.Media.Control, ContentType = WindowsRuntime]
$mgr = Await ($mgrT::RequestAsync()) $mgrT
$utf8 = New-Object System.Text.UTF8Encoding $false
$last = $null
while (Get-Process Rainmeter -ErrorAction SilentlyContinue) {
    $line = ''
    $s = $mgr.GetCurrentSession()
    if ($s) {
        $p = Await ($s.TryGetMediaPropertiesAsync()) $propT
        if ($p.Title) { $line = "$($p.Artist)`t$($p.Title)" -replace '[\r\n]', ' ' }
    }
    if ($line -ne $last) { [IO.File]::WriteAllText($Out, $line, $utf8); $last = $line }
    Start-Sleep -Seconds 5
}
