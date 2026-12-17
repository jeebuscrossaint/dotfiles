-- The palette both conky panels draw from: coat's colours, plus the two things
-- that have to happen to them before they are usable.
--
-- Shared rather than copied into each config because they are the same theme
-- seen twice -- the readout on the right and the process tree on the left -- and
-- a ramp that drifted out of sync between them would be a bug you could only see
-- by looking at the wallpaper. Each config dofile()s this INSTEAD of
-- coat-colors.lua; the fallback for a missing or half-written coat file lives
-- here now, so the configs do not each carry one.
--
-- Not guarded at the call site the way coat-colors.lua was: coat rewrites that
-- file live and a config reload can catch it mid-write, but nothing writes this
-- one, so there is no window to lose to.

local ok, c = pcall(dofile, os.getenv("HOME") .. "/.config/conky/coat-colors.lua")
if not ok or type(c) ~= "table" then
    c = { font = "monospace", size_desktop = 8, size_popups = 10, size_terminal = 9,
          base00 = "1C1C1C", base03 = "505050", base05 = "D0D0D0",
          base08 = "F28B82", base09 = "F8C98A", base0A = "F7E08A",
          base0B = "A3D9A5", base0C = "8AD8D8", base0D = "8AB4F8",
          base0E = "C58AF8" }
end
c.font_size = c.font_size or c.size_desktop

local function chan(hex, i) return tonumber(hex:sub(i * 2 - 1, i * 2), 16) end

-- WCAG relative luminance, so "readable" means the same number here as it does
-- anywhere else and can be checked against a contrast table.
local function lum(hex)
    local l = 0
    for i, w in ipairs({ 0.2126, 0.7152, 0.0722 }) do
        local v = chan(hex, i) / 255
        l = l + w * (v <= 0.04045 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4)
    end
    return l
end

local function contrast(a, b)
    local x, y = lum(a) + 0.05, lum(b) + 0.05
    return x > y and x / y or y / x
end

function c.mix(a, b, t)
    local hex = ""
    for i = 1, 3 do
        local x, y = chan(a, i), chan(b, i)
        hex = hex .. string.format("%02X", math.floor(x + (y - x) * t + 0.5))
    end
    return hex
end

-- Drag a colour toward the foreground until it clears `floor` against base00.
--
-- Necessary because an accent slot is picked to look right in a text editor,
-- where it sits on a solid background at whatever contrast the author liked --
-- and both panels draw straight onto the WALLPAPER. Dimmed Monokai's base0D is
-- 2.3:1 and its base0E is 1.3:1; used raw, half the process tree and every meter
-- on the readout would be a smudge. Toward base05 rather than toward white
-- because base05 is the scheme's own idea of readable and works in both variants
-- -- a light scheme darkens here, and nothing about this needs to know which it
-- got. The hue survives as far as the floor allows, which is the most of it that
-- can be kept.
function c.lift(hex, floor)
    for i = 0, 20 do
        local try = c.mix(hex, c.base05, i / 20)
        if contrast(try, c.base00) >= floor then return try end
    end
    return c.base05
end

-- n colours from `hex` down to `floor`, evenly spaced in CONTRAST against the
-- background rather than in mix fraction. Those are not the same thing: half the
-- way to the background is nowhere near half the way down the contrast, so an
-- even mix bunches the visible difference into the first step or two and then
-- flattens, and on a scheme with a narrow foreground the tail lands on the floor
-- and comes out as one colour repeated. Spacing by contrast spends the range the
-- scheme actually has, whatever that is.
function c.fade(hex, floor, n)
    local top, out = contrast(hex, c.base00), {}
    if floor > top then floor = top end
    for i = 0, n - 1 do
        local want = top + (floor - top) * (n > 1 and i / (n - 1) or 0)
        local step = hex
        for k = 0, 100 do
            step = c.mix(hex, c.base00, k / 100)
            if contrast(step, c.base00) <= want then break end
        end
        out[i + 1] = step
    end
    return out
end

-- The panel both configs draw behind their text: base00 at coat's opacity.desktop,
-- bg_pad px of it around the text, then a bg_border px frame in
-- c.border: base03, the same slot mango gives an unfocused window.
c.bg_pad    = 16
c.bg_border = 5
c.border    = c.base03
c.bg_alpha  = c.argb or 255

-- The screen, and the two constants that turn a font size into pixels.
--
-- Both panels were written for this machine's 2560x1600 and neither fit a 14"
-- 1920x1080: the readout ran off the bottom and so did the tree. Sizes are
-- derived from the screen now rather than written in, which is why this lives
-- here -- it is the one thing both configs already share.
--
-- /sys/class/graphics/fb0/virtual_size is a single known path giving "W,H" for
-- the active mode, so neither panel has to glob /sys/class/drm or shell out.
--
-- 0.825 px per point is the font's advance WIDTH, measured off the rendered
-- panel (9.9px at size 12, 7.4px at size 9). 1.75 px per point is the LINE
-- height, and it comes from conky reporting a window it could not allocate:
-- "502x1175 window" at size 11, 61 lines, 55 columns. That is 1175/61/11 =
-- 1.751 and 502/55/11 = 0.830 -- two numbers from one measurement, and the width
-- one lands on the 0.825 that was measured separately, which is what makes the
-- height one trustworthy.
c.px_per_col  = 0.825
c.px_per_line = 1.75

c.screen_w, c.screen_h = 1920, 1080
do
    local f = io.open("/sys/class/graphics/fb0/virtual_size", "r")
    if f then
        local v = f:read("*l") or ""
        f:close()
        local w, h = v:match("^(%d+),(%d+)")
        if w then c.screen_w, c.screen_h = tonumber(w), tonumber(h) end
    end
end

-- The largest font size at which `lines` rows of `cols` columns still fit, never
-- above `want` (coat's size, so a big screen is unaffected) and never below
-- `floor` (below which it is not a readout, it is a texture).
--
-- `frac` is how much of the screen WIDTH this panel may take. The two panels are
-- anchored to opposite corners and must not meet in the middle.
--
-- margin is counted twice: the gap the panel is anchored with, and the same again
-- at the bottom so the block does not end flush against the edge. The background
-- padding sits inside both, so it rides along.
function c.fit_size(lines, cols, want, frac, floor, margin)
    frac  = frac or 0.5
    floor = floor or 7
    margin = (margin or 24) + c.bg_pad + c.bg_border
    local by_h = (c.screen_h - margin * 2) / (lines * c.px_per_line)
    local by_w = (c.screen_w * frac - (c.bg_pad + c.bg_border) * 2) / (cols * c.px_per_col)
    return math.max(floor, math.floor(math.min(by_h, by_w, want)))
end

return c
