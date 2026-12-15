-- ~/.config/conky/conky.lua — ${lua ...} helpers for conky.conf.

local tick = 0

-- Alternates between two colours per update, for a value that wants attention.
--
-- Returns the whole ${color ...} directive, not a bare hex, and the caller must
-- use ${lua_parse} rather than ${lua}. Wrapping it the other way round --
-- ${color ${lua pulse A B}} -- does NOT work: conky does not evaluate a nested
-- variable inside ${color}'s argument, so the colour parser is handed the
-- literal text and logs "can't parse color '${lua pulse ...}'" every tick.
function conky_pulse(a, b)
    tick = tick + 1
    return "${color " .. ((tick % 2 == 0) and a or b) .. "}"
end

-- conky_gw() -> "10.42.88.1", the gateway actually in use.
--
-- ${gw_ip} and ${gw_iface} both answer the literal string "multiple" whenever
-- more than one default route exists, which is the normal state on this laptop:
-- plugging in a cable does not drop wifi, it leaves it associated at a worse
-- metric, so there are two. Conky reports neither rather than the winner. The
-- kernel picks the LOWEST metric, so that is what is read here.
--
-- /proc/net/route is hex and little-endian: 0100A8C0 is 192.168.0.1, low byte
-- first. Destination 00000000 is the default route, and metric is field 7.
function conky_gw()
    local f = io.open("/proc/net/route", "r"); if not f then return "" end
    local best, best_metric
    for l in f:lines() do
        local iface, dest, gw, _, _, _, metric = l:match(
            "^(%S+)%s+(%S+)%s+(%S+)%s+(%S+)%s+(%S+)%s+(%S+)%s+(%S+)")
        if dest == "00000000" and gw and gw ~= "00000000" then
            local m = tonumber(metric) or 0
            if not best_metric or m < best_metric then
                best_metric, best = m, gw
            end
        end
    end
    f:close()
    if not best then return "" end
    local b = {}
    for i = 0, 3 do
        b[#b + 1] = tonumber(best:sub(i * 2 + 1, i * 2 + 2), 16)
    end
    return ("%d.%d.%d.%d"):format(b[4], b[3], b[2], b[1])
end

-- Command readouts, in Lua instead of ${execi ... | jq}: a jq per call was a
-- ~20ms process start twice every two seconds. Cached on wall-clock seconds,
-- because update_interval is 0.5 and these only need to be ~2 s fresh.
local cache = {}

local function cached(key, seconds, fn)
    local c = cache[key]
    local now = os.time()
    if c and (now - c.at) < seconds then return c.val end
    local ok, val = pcall(fn)
    if not ok then val = (c and c.val) or "" end
    cache[key] = { at = now, val = val }
    return val
end

local function slurp(cmd)
    local p = io.popen(cmd .. " 2>/dev/null", "r")
    if not p then return nil end
    local s = p:read("*a")
    p:close()
    return s
end

-- conky_vol() -> the default sink's volume as an integer percent.
--
-- NOT ${pa_sink_volume}, which conky does have (this build lists PulseAudio),
-- because conky opens that connection ONCE at parse time and there is no retry:
-- the panel is started by the session's autostart loop, which wins the race
-- against pipewire-pulse on a cold boot, and a conky that loses it renders the
-- variable as the literal text "${pa_sink_volume}" for the rest of the session
-- -- then libpulse takes the process down from under it:
--   pulseaudio.cc:251 cannot connect to pulseaudio server
--   Assertion 'pd' failed at pulsecore/pdispatch.c:306 ... Aborting.
-- which is a crash inside the client library, so no amount of config avoids it.
-- Asking wpctl per read has no connection to lose and recovers on its own the
-- moment the server is up. It is also the same tool ~/.local/bin/osd uses to SET
-- the volume, so the two agree by construction.
--
-- Muted reads as 0 rather than as the level behind the mute, because the bar
-- beside it is a picture of how loud this machine is and a muted machine is not.
function conky_vol()
    return cached("vol", 2, function()
        local s = slurp("wpctl get-volume @DEFAULT_AUDIO_SINK@")
        if not s then return "0" end
        if s:find("MUTED", 1, true) then return "0" end
        local v = tonumber(s:match("Volume:%s*([%d.]+)"))
        if not v then return "0" end
        -- 1.5 is osd's VOL_MAX, the level both readouts call 100%.
        return tostring(math.min(100, math.floor(v / 1.5 * 100 + 0.5)))
    end)
end

-- Battery, mains and governor, read straight from sysfs.
--
-- These were ${execi} shell-outs, and every one of them only opened a file: two
-- awks over current_now/voltage_now, a cat|sed over ACAD/online, an awk over
-- charge_full, a cat over cycle_count, a cat over scaling_governor. At their
-- intervals that is a shell plus a child roughly every second and a half,
-- forever, to read numbers Lua reads with no process at all. Same move that took
-- the panel from 11.2% of a core to 2.9% when the compositor pipelines went -- see
-- conky_tags -- and the same cache, so the read rate matches the old interval
-- rather than the tick rate.
--
-- The paths are passed in rather than found here: conky.conf resolves BAT0/BAT1
-- and AC/ACAD at load, and this file is loaded once for both panels. The cache
-- key carries the path for the same reason -- a fixed key would serve one
-- battery's reading for another's, which is exactly what a second battery is.

local function read_num(path)
    local f = io.open(path, "r")
    if not f then return nil end
    local v = tonumber(f:read("*l") or "")
    f:close()
    return v
end

-- conky_watts(dir) -> "12.4 W". power_now where the firmware reports energy,
-- current_now x voltage_now where it reports charge; both are µ-units, hence 1e6
-- and 1e12. Empty when neither is present rather than "0.0 W", which would be a
-- reading.
function conky_watts(dir)
    return cached("watts:" .. dir, 5, function()
        local p = read_num(dir .. "/power_now")
        if p then return string.format("%.1f W", p / 1e6) end
        local c, v = read_num(dir .. "/current_now"), read_num(dir .. "/voltage_now")
        if c and v then return string.format("%.1f W", c * v / 1e12) end
        return ""
    end)
end

function conky_volts(dir)
    return cached("volts:" .. dir, 10, function()
        local v = read_num(dir .. "/voltage_now")
        return v and string.format("%.2f V", v / 1e6) or ""
    end)
end

-- conky_health(dir) -> "94%". charge_* on a battery that reports charge,
-- energy_* on one that reports energy.
function conky_health(dir)
    return cached("health:" .. dir, 600, function()
        for _, unit in ipairs({ "charge", "energy" }) do
            local full = read_num(dir .. "/" .. unit .. "_full")
            local design = read_num(dir .. "/" .. unit .. "_full_design")
            if full and design and design > 0 then
                return string.format("%.0f%%", 100 * full / design)
            end
        end
        return ""
    end)
end

-- Through ${lua_parse}, with its dim word. Nothing at 0: firmware that does not
-- count cycles (common on ASUS) reports 0, which is not a reading.
function conky_cycles(dir)
    return cached("cycles:" .. dir, 600, function()
        local n = read_num(dir .. "/cycle_count")
        if not n or n == 0 then return "" end
        return tostring(math.floor(n)) .. " ${color2}cycles${color}"
    end)
end

-- conky_mains(path) -> "AC" or "batt", from power_supply/*/online.
function conky_mains(path)
    return cached("mains:" .. path, 5, function()
        local n = read_num(path)
        if n == nil then return "" end
        return n == 1 and "AC" or "batt"
    end)
end

function conky_governor()
    return cached("governor", 60, function()
        local f = io.open("/sys/devices/system/cpu/cpu0/cpufreq/scaling_governor", "r")
        if not f then return "" end
        local v = f:read("*l") or ""
        f:close()
        return v
    end)
end

-- One grid cell for conky.conf: an optional dim key, the value, then spaces out
-- to `w` visible characters (at least two), so columns line up row to row.
-- ${goto} would do this in pixels but ends the render on Wayland.
--
--   ${lua_parse cell 15 - ${cpu cpu0}%}    key "-" means none
--   ${lua_parse cell 15 - @watts /sys/...} "@fn args" calls conky_fn directly;
--                                           conky_parse cannot reach ${lua}
--
-- No colour reset after a keyless value, so a colour set before the cell (the
-- hot-temperature red) carries through it.
function conky_cell(w, key, ...)
    local spec = table.concat({ ... }, " ")
    local v
    local fn = spec:match("^@(%S+)")
    if fn then
        local args = {}
        for a in spec:gmatch("%S+") do args[#args + 1] = a end
        table.remove(args, 1)
        local f = _G["conky_" .. fn]
        v = f and tostring(f(table.unpack(args)) or "") or ""
    else
        v = conky_parse(spec)
    end
    local shown = (key == "-" and "" or key .. " ") .. v
    local out = (key == "-" and "" or "${color2}" .. key .. "${color} ") .. v:gsub("%$", "$$")
    return out .. string.rep(" ", math.max((tonumber(w) or 0) - (utf8.len(shown) or #shown), 2))
end

-- Installed count from pacman; the update count from checkupdates, which checks a
-- fresh copy of the sync db instead of whatever the last `pacman -Sy` left. It
-- downloads, so it runs in the background every 3 hours and the panel reads the
-- file it leaves: run inline, it would freeze the draw for seconds.
local upd_file = os.getenv("HOME") .. "/.cache/conky-updates"
function conky_pkgs(which)
    if which ~= "upd" then
        return cached("pkgs:all", 3600, function()
            return ((slurp("pacman -Qq | wc -l") or ""):gsub("%s", ""))
        end)
    end
    cached("pkgs:kick", 10800, function()
        os.execute("sh -c 'checkupdates 2>/dev/null | wc -l > " .. upd_file .. ".tmp && mv "
            .. upd_file .. ".tmp " .. upd_file .. "' >/dev/null 2>&1 &")
        return ""
    end)
    return cached("pkgs:upd", 60, function()
        local f = io.open(upd_file, "r"); if not f then return "?" end
        local v = (f:read("*l") or ""):gsub("%s", ""); f:close()
        return v ~= "" and v or "?"
    end)
end

function conky_volpct() return conky_vol() .. "%" end

-- ${battery_time} without the seconds, which only tick.
function conky_battime(bat)
    local t = conky_parse("${battery_time " .. bat .. "}")
    local m = t:gsub("%s*%d+s$", "")
    return m ~= "" and m or t
end

-- The kernel's own word for it: Charging, Discharging, Full, Not charging.
function conky_batstatus(dir)
    return cached("batstatus:" .. dir, 5, function()
        local f = io.open(dir .. "/status", "r"); if not f then return "" end
        local s = f:read("*l") or ""; f:close()
        return s:lower()
    end)
end

-- Now playing, or nothing: the artist and its dash only when there is an artist.
function conky_track()
    return cached("track", 5, function()
        local s = slurp("playerctl metadata --format '{{artist}}\t{{title}}'") or ""
        local artist, title = s:match("^([^\t\n]*)\t([^\n]*)")
        if not title or title == "" then return "" end
        return (artist ~= "" and artist .. " - " or "") .. title
    end)
end
