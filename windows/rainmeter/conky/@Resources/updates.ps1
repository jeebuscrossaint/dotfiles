# updates.ps1 -- prints how many scoop apps are outdated; conky's checkupdates
# count, for Windows. scoop status fetches the buckets (~20 s), so Readout.ini
# runs this hourly in the background. Prints nothing on failure, which the
# panel shows as "?" rather than a false 0.
$ErrorActionPreference = 'Stop'
try {
    $scoop = Join-Path $env:USERPROFILE 'scoop\shims\scoop.ps1'
    @(& $scoop status 6>$null 3>$null | Where-Object { $_.Name }).Count
} catch {}
