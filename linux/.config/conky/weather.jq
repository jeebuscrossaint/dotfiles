# Formats ~/.cache/conky-wx.json into conky's weather block.
#
# In a file, not inline in conky.conf, because conky silently truncates an exec
# command past roughly 200 characters -- no error, no partial output, just an
# empty block. That is the whole reason this file exists.
#
# Source is Open-Meteo, merged by weather-fetch with air quality and NWS alerts.
# It replaced wttr.in on 2026-09-19: wttr's observations measured 1-2 HOURS
# stale, which no polling interval can fix. Open-Meteo reports `interval: 900`.
#
# Scope is TODAY. Every reading Open-Meteo publishes for right now is drawn, and
# the hours ahead run to midnight and stop -- no multi-day forecast. Depth on the
# present instead of reach into a future that is mostly guesswork was the call;
# the panel's height cannot buy both. Days are one `forecast_days` away in
# weather-fetch if that ever changes.
#
# Descriptions are at most 19 characters, written out rather than sliced.
def desc: {
  "0":"Clear",              "1":"Mainly clear",       "2":"Partly cloudy",
  "3":"Overcast",           "45":"Fog",               "48":"Rime fog",
  "51":"Light drizzle",     "53":"Drizzle",           "55":"Dense drizzle",
  "56":"Light icy drizzle", "57":"Dense icy drizzle",
  "61":"Light rain",        "63":"Rain",              "65":"Heavy rain",
  "66":"Light icy rain",    "67":"Heavy icy rain",
  "71":"Light snow",        "73":"Snow",              "75":"Heavy snow",
  "77":"Snow grains",
  "80":"Light rain shower", "81":"Rain showers",      "82":"Violent rain shower",
  "85":"Light snow shower", "86":"Heavy snow shower",
  "95":"Thunderstorm",      "96":"Thunderstorm, hail","99":"Severe thunderstorm"
}[tostring] // "wmo \(.)" | .[0:19];
def n: tonumber? // 0;

# Weight, not hue: an ordinary reading is text, a quiet one drops to the dim
# tier, and only an extreme reaches the alert -- so one thing stands out rather
# than everything shouting. conky.conf holds the palette; this decides which
# values earn it.
def tcol: if n >= 90 then "${color3}" else "${color1}" end;
def pcol: if n >= 60 then "${color1}" else "${color2}" end;
def uvcol: if n >= 8 then "${color3}" else "${color1}" end;
def aqicol: if n >= 100 then "${color3}" elif n >= 50 then "${color1}" else "${color2}" end;
# 2500 J/kg is where forecasters stop calling instability moderate; below 1000
# there is nothing to build a storm out of. A lifted index under -4 is the number
# read as strongly unstable, above 0 the air will not lift on its own at all.
def capecol: if n >= 2500 then "${color3}" elif n >= 1000 then "${color1}" else "${color2}" end;
def licol: if n <= -4 then "${color3}" elif n <= 0 then "${color1}" else "${color2}" end;
def C: "${color1}";
def S: " ${color2}·${color1} ";
def L(name): "${color2}\(name)\(" " * (6 - (name | length)))${color1}";

def f2c: ((n - 32) * 5 / 9) | round;
# Fixed decimals as a string, trailing zeros kept, so a value holds its width
# from one fetch to the next and the column after it does not shift.
def fx(p): n as $x | pow(10; p) as $m | (($x | fabs) * $m | round) as $v
  | ($v % $m | tostring) as $f
  | "\(if $x < 0 and $v > 0 then "-" else "" end)\($v / $m | floor).\("0" * (p - ($f | length)))\($f)";
def d1: fx(1);
def d2: fx(2);
# Open-Meteo switches ALL lengths to imperial when precipitation_unit=inch, so
# visibility, freezing_level_height and boundary_layer_height all arrive in FEET.
# Check current_units in the response, not the docs. (elevation stays metres --
# it is response metadata, not a unit-switched reading.)
def mi: n / 5280 | d1;
def hm: .[11:16] as $t | ($t[0:2] | tonumber) as $H
  | (if $H == 0 then 12 elif $H > 12 then $H - 12 else $H end)
  | "\(.):\($t[3:5])\(if $H < 12 then "A" else "P" end)";
def h12: (.[11:13] | tonumber) as $H
  | (if $H == 0 then 12 elif $H > 12 then $H - 12 else $H end)
  | "\(.)\(if $H < 12 then "A" else "P" end)";
def dur: (n / 3600 | floor) as $h | ((n % 3600) / 60 | floor) | "\($h)h\(.)m";
def dir16: ["N","NNE","NE","ENE","E","ESE","SE","SSE",
            "S","SSW","SW","WSW","W","WNW","NW","NNW"][(n / 22.5 + 0.5 | floor) % 16];

# Moon, from the date alone -- Open-Meteo has no astronomy beyond sun times, and
# the phase is a clock, not a forecast. JD 2451550.1 is the new moon of
# 2000-01-06; 29.530588853 days is the synodic month. Mean synodic, so it can sit
# up to about half a day off a real ephemeris near the quarters.
def moonp: ((now / 86400 + 2440587.5) - 2451550.1) / 29.530588853 | . - floor;
def moonname: moonp
  | if   . < 0.0338 or . >= 0.9662 then "new"
    elif . < 0.2162 then "waxing crescent"
    elif . < 0.2838 then "first quarter"
    elif . < 0.4662 then "waxing gibbous"
    elif . < 0.5338 then "full"
    elif . < 0.7162 then "waning gibbous"
    elif . < 0.7838 then "last quarter"
    else "waning crescent" end;
def moonillum: ((1 - (6.283185307179586 * moonp | cos)) / 2 * 100) | round;

# A grid, not a sentence: each row is cells padded to fixed column widths, so a
# value sits in the same column on every row and the eye can run down it. Widths
# count visible characters only; .s carries the ${color1} markup, .t the text.
# The first column fits the longest moon phase ("waxing crescent").
def W: [16, 13, 12];
def cell(k; v; col):
  { t: ((if k == "" then "" else "\(k) " end) + v),
    s: ((if k == "" then "" else "${color2}\(k)${color1} " end) + col + v + "${color1}") };
def cell(k; v): cell(k; v; "");
def r3: (" " * (3 - length)) + .;
def row(name; $cells):
  L(name) + ($cells | length as $n | to_entries
    | map(.key as $k | .value
          | if $k == $n - 1 then .s else .s + (" " * ([W[$k] - (.t | length), 2] | max)) end)
    | join(""));

.wx as $w
| $w.current as $c
| $w.daily as $d
| $w.hourly as $h
| (.aq.current // {}) as $q
| (.alerts.features // []) as $al
| (if (.loc.label // "") != "" then .loc.label
   elif (.loc.city // "") == "" then "\($w.latitude), \($w.longitude)"
   else "\(.loc.city), \(.loc.region_code // "")" end) as $place
| (($h.time | map(.[0:13]) | index($c.time[0:13])) // 0) as $i0
| "${color1}\($place)\(C)\(S)${color2}as of${color1} \($c.time|hm)",
  "",
  # Only while something is active; capped at two because the panel height
  # is pinned to the worst case. NWS often repeats one event across several
  # features, so one line per event name.
  ($al | map(.properties.event // "alert") | unique[0:2][] | "\(L("alrt"))${color3}\(.)\(C)"),
  # Today at a glance.
  row("now";  [cell(""; "\($c.temperature_2m|round)°F / \($c.temperature_2m|f2c)°C"; $c.temperature_2m|tcol),
               cell("feels"; "\($c.apparent_temperature|round)°F"; $c.apparent_temperature|tcol),
               cell(""; $c.weather_code|desc)]),
  row("day";  [cell("hi"; "\($d.temperature_2m_max[0]|round)°F"; $d.temperature_2m_max[0]|tcol),
               cell("lo"; "\($d.temperature_2m_min[0]|round)°F"),
               cell("pop"; "\($d.precipitation_probability_max[0] // "–")%"; $d.precipitation_probability_max[0]|pcol)]),
  row("rain"; [cell("now"; "\($c.precipitation|d2)\""),
               cell("today"; "\($d.precipitation_sum[0]|d2)\""),
               cell("over"; "\($d.precipitation_hours[0]|round)h")]),
  row("sun";  [cell("rise"; $d.sunrise[0]|hm), cell("set"; $d.sunset[0]|hm),
               cell("len"; $d.daylight_duration[0]|dur)]),
  row("moon"; [cell(""; moonname), cell("lit"; "\(moonillum)%")]),
  "",
  # The detailed readings.
  row("hum";  [cell(""; "\($c.relative_humidity_2m)%"), cell("dew"; "\($c.dew_point_2m|round)°F"),
               cell("spread"; "\($c.temperature_2m - $c.dew_point_2m|round)°"),
               cell("vpd"; "\($c.vapour_pressure_deficit|d2)")]),
  row("wind"; [cell(""; "\($c.wind_direction_10m|dir16) \($c.wind_speed_10m|round) mph"),
               cell("gust"; "\($c.wind_gusts_10m|round)"),
               cell("80m"; "\($c.wind_speed_80m|round)"), cell("180m"; "\($c.wind_speed_180m|round)")]),
  row("pres"; [cell("msl"; "\($c.pressure_msl|round) mb"), cell("sfc"; "\($c.surface_pressure|round)"),
               cell("vis"; "\($c.visibility|mi) mi")]),
  row("sky";  [cell("cloud"; "\($c.cloud_cover)%"), cell("lo"; "\($c.cloud_cover_low)"),
               cell("mid"; "\($c.cloud_cover_mid)"), cell("hi"; "\($c.cloud_cover_high)")]),
  row("uv";   [cell(""; "\($c.uv_index|round)"; $c.uv_index|uvcol), cell("rad"; "\($c.shortwave_radiation|round)"),
               cell("beam"; "\($c.direct_radiation|round)"), cell("dif"; "\($c.diffuse_radiation|round)")]),
  (if ($q.us_aqi // null) == null then empty
   else row("aqi"; [cell(""; "\($q.us_aqi)"; $q.us_aqi|aqicol), cell("pm2.5"; "\($q.pm2_5|d1)"),
                    cell("pm10"; "\($q.pm10|d1)"), cell("o3"; "\($q.ozone|round)")]) end),
  row("stab"; [cell("cape"; "\($c.cape|round)"; $c.cape|capecol), cell("li"; "\($c.lifted_index|d1)"; $c.lifted_index|licol),
               cell("cin"; "\($c.convective_inhibition|round) J/kg")]),
  row("alt";  [cell("frz"; "\($c.freezing_level_height|round) ft"), cell("pbl"; "\($c.boundary_layer_height|round) ft")]),
  row("soil"; [cell("0cm"; "\($c.soil_temperature_0cm|round)°F"), cell("6cm"; "\($c.soil_temperature_6cm|round)°F"),
               cell("wet"; "\($c.soil_moisture_0_to_1cm|d2)"), cell("et0"; "\($c.et0_fao_evapotranspiration|d2)\"")]),
  "",
  # Every hour to midnight (24 at most: forecast_days=1, from 12A) as two
  # lists side by side, earlier hours on the left. The left list is padded to
  # its own longest condition, so the right one starts on one column.
  ([range(0; 24) | ($i0 + .) as $i | select($h.time[$i] != null) | $i]
   | [ .[] as $i
       | ($h.time[$i] | h12 | r3) as $hr
       | ($h.temperature_2m[$i]) as $t
       | ($h.precipitation_probability[$i]) as $p
       | (($t // "–") | if type == "number" then round else . end | tostring | r3) as $ts
       | (($p // "–") | tostring | r3) as $ps
       | ($h.weather_code[$i] | desc) as $sky
       | { t: "\($hr) \($ts)° \($ps)% \($sky)",
           s: "\($hr) \($t|tcol)\($ts)°\(C) \($p|pcol)\($ps)%\(C) \($sky)" } ]
   | ((length + 1) / 2 | floor) as $n
   | .[:$n] as $l | .[$n:] as $r
   | ($l | map(.t | length) | max) as $w
   | range(0; $n) as $k
   | L(if $k == 0 then "hour" else "" end) + $l[$k].s
     + (if $r[$k] == null then "" else " " * ($w - ($l[$k].t | length) + 3) + $r[$k].s end))
