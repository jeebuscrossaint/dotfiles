# locate.ps1 -- wifi location for Day.ini. Port of weather-fetch's wifi_locate.
#
# The access points in range (netsh), looked up in Apple's location service
# (gs-loc.apple.com/clls/wloc, what iPhones and Macs use), named by Nominatim
# reverse geocoding. Prints one line of JSON shaped like ipapi.co's answer --
# {latitude, longitude, city, region_code, source, aps} -- or nothing, in which
# case day.lua falls back to ipapi.co. Undocumented on Apple's side: it can
# change or close, which is why IP stays behind it.
#
# Run by a RunCommand measure once an hour; nothing here blocks the skin.
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
try {
    # netsh, not the WinRT WiFiAdapter: it needs no package identity. BSSIDs are
    # written with leading zeros dropped from each octet, because Apple answers
    # that way and the two have to match.
    $aps = @{}
    $bssid = $null
    foreach ($l in (netsh wlan show networks mode=bssid)) {
        if ($l -match '^\s*BSSID \d+\s*:\s*([0-9a-fA-F:]{17})') {
            $bssid = (($Matches[1] -split ':') | ForEach-Object { '{0:x}' -f [Convert]::ToInt32($_, 16) }) -join ':'
        } elseif ($bssid -and $l -match '^\s*Signal\s*:\s*(\d+)%') {
            $aps[$bssid] = [int]$Matches[1]; $bssid = $null
        }
    }
    if ($aps.Count -eq 0) { exit 1 }

    function VarInt([long]$n) {
        $o = New-Object System.Collections.Generic.List[byte]
        do { $b = $n -band 0x7F; $n = $n -shr 7; if ($n) { $b = $b -bor 0x80 }; $o.Add([byte]$b) } while ($n)
        $o.ToArray()
    }
    function ReadVarInt([byte[]]$buf, [ref]$i) {
        [long]$n = 0; $shift = 0
        while ($true) {
            $c = $buf[$i.Value]; $i.Value++
            $n = $n -bor ([long]($c -band 0x7F) -shl $shift); $shift += 7
            if ($c -lt 0x80) { return $n }
        }
    }
    # (field, value) pairs of one protobuf message; value is bytes or a number.
    function Fields([byte[]]$buf) {
        $i = 0; $out = @()
        while ($i -lt $buf.Length) {
            $key = ReadVarInt $buf ([ref]$i)
            $f = $key -shr 3; $wt = $key -band 7
            switch ($wt) {
                0 { $v = ReadVarInt $buf ([ref]$i) }
                2 { $len = ReadVarInt $buf ([ref]$i); $v = [byte[]]$buf[$i..($i + $len - 1)]; if ($len -eq 0) { $v = [byte[]]@() }; $i += $len }
                1 { $v = $buf[$i..($i + 7)]; $i += 8 }
                5 { $v = $buf[$i..($i + 3)]; $i += 4 }
                default { return $out }
            }
            $out += , @($f, $v)
        }
        $out
    }
    function Signed([long]$v) { $v }   # a 64-bit varint already wraps negative in [long]

    # Field 2 per AP holding its BSSID; trailing 0x20 0x01 asks for only the APs
    # sent, not Apple's neighbours of them.
    $body = New-Object System.Collections.Generic.List[byte]
    foreach ($b in ($aps.Keys | Sort-Object { $aps[$_] } -Descending | Select-Object -First 16)) {
        $bb = [Text.Encoding]::ASCII.GetBytes($b)
        $entry = [byte[]](@(0x0a) + (VarInt $bb.Length) + $bb)
        $body.AddRange([byte[]](@(0x12) + (VarInt $entry.Length) + $entry))
    }
    $body.AddRange([byte[]](0x18, 0x00, 0x20, 0x01))
    $head = [byte[]](0x00, 0x01, 0x00, 0x05) + [Text.Encoding]::ASCII.GetBytes('en_US') +
            [byte[]](0x00, 0x13) + [Text.Encoding]::ASCII.GetBytes('com.apple.locationd') +
            [byte[]](0x00, 0x0a) + [Text.Encoding]::ASCII.GetBytes('8.1.12B411') +
            [byte[]](0x00, 0x00, 0x00, 0x01, 0x00, 0x00)
    $len = [byte[]]@((($body.Count -shr 8) -band 0xFF), ($body.Count -band 0xFF))
    $req = [byte[]]($head + $len + $body.ToArray())

    $r = Invoke-WebRequest -UseBasicParsing -Method Post -Uri 'https://gs-loc.apple.com/clls/wloc' -Body $req -TimeoutSec 15 `
        -ContentType 'application/x-www-form-urlencoded' -UserAgent 'locationd/1753.17 CFNetwork/889.9 Darwin/17.2.0' `
        -Headers @{ 'Accept' = '*/*'; 'Accept-Language' = 'en-us' }
    # The raw stream: .Content would decode the protobuf as text.
    $raw = $r.RawContentStream.ToArray()
    $resp = [byte[]]$raw[10..($raw.Length - 1)]

    $pts = @()
    foreach ($fv in (Fields $resp)) {
        if ($fv[0] -ne 2) { continue }
        $id = $null; $loc = $null
        foreach ($gw in (Fields $fv[1])) {
            if ($gw[0] -eq 1) { $id = [Text.Encoding]::ASCII.GetString($gw[1]) }
            elseif ($gw[0] -eq 2) { $loc = @{}; foreach ($x in (Fields $gw[1])) { $loc[[int]$x[0]] = $x[1] } }
        }
        if (-not $loc -or -not $aps.ContainsKey($id)) { continue }
        $lat = (Signed $loc[1]) * 1e-8; $lon = (Signed $loc[2]) * 1e-8
        if ($lat -ge -90) { $pts += , @($lat, $lon, [Math]::Max($aps[$id], 1)) }   # -180 is "unknown AP"
    }
    if ($pts.Count -eq 0) { exit 1 }

    # A hotspot or a router that moved house reports somewhere else entirely: drop
    # anything ~2 km from the median, then weight what is left by signal.
    function Median($xs) { $s = @($xs | Sort-Object); $m = [int][Math]::Floor($s.Count / 2); if ($s.Count % 2) { $s[$m] } else { ($s[$m - 1] + $s[$m]) / 2 } }
    $mlat = Median ($pts | ForEach-Object { $_[0] }); $mlon = Median ($pts | ForEach-Object { $_[1] })
    $pts = @($pts | Where-Object { [Math]::Abs($_[0] - $mlat) -lt 0.02 -and [Math]::Abs($_[1] - $mlon) -lt 0.02 })
    $w = ($pts | ForEach-Object { $_[2] } | Measure-Object -Sum).Sum
    $lat = [Math]::Round((($pts | ForEach-Object { $_[0] * $_[2] } | Measure-Object -Sum).Sum) / $w, 5)
    $lon = [Math]::Round((($pts | ForEach-Object { $_[1] * $_[2] } | Measure-Object -Sum).Sum) / $w, 5)

    $out = [ordered]@{ latitude = $lat; longitude = $lon; source = 'wifi'; aps = $pts.Count; city = ''; region_code = '' }
    try {
        $inv = [Globalization.CultureInfo]::InvariantCulture
        $a = (Invoke-RestMethod -UseBasicParsing -TimeoutSec 15 -UserAgent 'conky-weather' -Uri (
            'https://nominatim.openstreetmap.org/reverse?format=jsonv2&zoom=10&lat={0}&lon={1}' -f $lat.ToString($inv), $lon.ToString($inv))).address
        foreach ($k in 'city', 'town', 'village', 'hamlet', 'municipality', 'county') {
            if ($a.$k) { $out.city = $a.$k; break }
        }
        $iso = $a.'ISO3166-2-lvl4'; if (-not $iso) { $iso = '-' }
        $out.region_code = ($iso -split '-')[-1]
    } catch {}
    $out | ConvertTo-Json -Compress
} catch { if ($env:LOCATE_DEBUG) { [Console]::Error.WriteLine(($_ | Out-String) + $_.ScriptStackTrace) }; exit 1 }
