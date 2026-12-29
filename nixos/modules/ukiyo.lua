-- Ukiyo-e Moonlit Torii & Drifting Sakura
-- Custom LuaJIT animation for Ly 1.5.0
-- Colors match console.colors 1:1 so Linux VT renders cleanly with zero banding.

local FPS_COUNT = 18
local FRAME_US = math.floor((1 / FPS_COUNT) * 1000000)

-- Exact 16-color Sumi-e / Moonlit Torii palette (mirrors console.colors)
local INK       = 0x000B0E14 -- 0:  base midnight sky
local VERMILION = 0x00C94F4D -- 1:  torii pillars & nuki beam
local GOLD      = 0x00D9B26F -- 3:  moon rim & torii tablet
local INDIGO    = 0x002C3E5E -- 4:  far mountains & deep water
local SAKURA    = 0x00D88CA0 -- 5:  midground sakura petals
local MIST      = 0x006D8BA6 -- 6:  horizon mist & water glint
local PAPER     = 0x00D8D2C7 -- 7:  snow cap & crisp highlights
local CHARCOAL  = 0x00252B3B -- 8:  mountain shadow & dim stars
local CRIMSON   = 0x01E06558 -- 9:  bright vermilion kasagi (bold)
local IVORY     = 0x00EDD6A6 -- 11: moon body & water moon-path
local SLATE     = 0x004A648A -- 12: mountain ridge & calm wave
local BLUSH     = 0x01F2B8C6 -- 13: bright foreground sakura (bold)
local FROST     = 0x009CB8D4 -- 14: bright mist & cool stars
local MOON      = 0x01F4EFE6 -- 15: moon core & twinkle stars (bold)

-- Guaranteed glyphs in ter-i16n.psf.gz (20/20 verified)
local G_FULL  = 0x2588 -- █
local G_DARK  = 0x2593 -- ▓
local G_MED   = 0x2592 -- ▒
local G_LIGHT = 0x2591 -- ░
local G_UPPER = 0x2580 -- ▀
local G_LOWER = 0x2584 -- ▄
local G_MID   = 0x00B7 -- ·
local G_BUL   = 0x2022 -- •
local G_WAVE  = 0x2248 -- ≈
local G_HLINE = 0x2500 -- ─
local G_DLINE = 0x2550 -- ═
local G_DOT   = string.byte(".")
local G_STAR  = string.byte("*")
local G_PLUS  = string.byte("+")
local G_TILDE = string.byte("~")
local G_SPC   = string.byte(" ")

-- Safe bounded integer cell plotter (Ly throws if any arg is negative/float)
local function put(ch, fg, bg, x, y)
    local w, h = ly.width, ly.height
    if x >= 0 and x < w and y >= 0 and y < h then
        ly.putCell(ch, fg, bg, x, y)
    end
end

-- Deterministic hash for stable stars and mountain micro-detail
local function hash(n)
    local x = math.sin(n * 127.1 + 311.7) * 43758.5453123
    return x - math.floor(x)
end

-- Dynamic scene state (rebuilds cleanly if terminal size changes)
local last_w, last_h = 0, 0
local stars = {}
local petals = {}
local clouds = {}

local function rebuild(w, h)
    last_w, last_h = w, h
    stars = {}
    local star_count = math.max(30, math.floor((w * h) / 210))
    for i = 1, star_count do
        stars[i] = {
            x = math.floor(hash(i * 1.3) * w),
            y = math.floor(hash(i * 2.7) * math.floor(h * 0.62)),
            phase = hash(i * 5.1) * math.pi * 2,
            speed = 0.6 + hash(i * 7.9) * 1.8,
            kind = hash(i * 11.3),
        }
    end

    petals = {}
    local petal_count = math.max(22, math.floor(w / 5.5))
    for i = 1, petal_count do
        local depth = (i % 3) -- 0 far, 1 mid, 2 near
        petals[i] = {
            x = hash(i * 3.1 + 91) * w,
            y = hash(i * 4.7 + 17) * h,
            vx = -(1.4 + depth * 1.1 + hash(i * 6.3) * 0.8),
            vy = 1.6 + depth * 1.2 + hash(i * 8.1) * 0.9,
            sway = hash(i * 9.7) * math.pi * 2,
            depth = depth,
        }
    end

    clouds = {}
    local cloud_count = 7
    for i = 1, cloud_count do
        clouds[i] = {
            x = hash(i * 13.7 + 5) * w,
            y = math.floor(h * (0.18 + (i % 5) * 0.085)),
            len = math.floor(14 + hash(i * 17.3) * 24),
            speed = 0.55 + hash(i * 19.1) * 0.9,
            thin = (i % 2 == 0),
        }
    end
end

-- Mount Fuji height profile returning top row y for column x (or nil if flat)
local function fuji_y(x, w, h, horizon)
    local cx = w * 0.72
    local half_base = w * 0.28
    local dx = math.abs(x - cx)
    if dx > half_base then return nil, false end
    local peak_h = h * 0.34
    local t = dx / half_base
    -- Smooth concave volcanic sweep with flat summit crater
    local y_off
    if t < 0.085 then
        y_off = peak_h * (1.0 - 0.015 * math.cos(t / 0.085 * math.pi))
    else
        local s = (t - 0.085) / 0.915
        y_off = peak_h * ((1 - s) ^ 1.85)
    end
    local top_y = horizon - y_off
    local snow_line = horizon - peak_h * (0.71 + 0.045 * math.sin(x * 0.55))
    return top_y, (top_y <= snow_line)
end

-- Distant rolling ridge behind the lake
local function ridge_y(x, w, h, horizon)
    local n = x / math.max(1, w)
    local y = 0.095 * h * (0.55 + 0.45 * math.sin(n * math.pi * 2.6 + 0.7))
            + 0.045 * h * (0.5 + 0.5 * math.cos(n * math.pi * 7.2 - 0.4))
    return horizon - y
end

-- Classic vermilion Torii gate silhouette standing in the lake (left side)
local function draw_torii(w, h, horizon, t)
    local cx = math.floor(w * 0.17)
    local gate_h = math.max(9, math.floor(h * 0.25))
    local half_w = math.max(7, math.floor(w * 0.055))
    local pillar_off = math.max(4, math.floor(half_w * 0.60))
    local base_y = math.min(h - 3, horizon + math.max(2, math.floor(h * 0.06)))
    local top_y = math.max(3, base_y - gate_h)
    local nuki_y = top_y + math.max(2, math.floor(gate_h * 0.26))

    -- Top curved kasagi beam (smoothly upswept Myojin silhouette)
    for dx = -half_w - 3, half_w + 3 do
        local ad = math.abs(dx) / (half_w + 3)
        local x = cx + dx
        if ad > 0.80 then
            put(G_LOWER, CHARCOAL, INK, x, top_y - 2)
            put(G_FULL, CRIMSON, INK, x, top_y - 1)
            put(G_UPPER, VERMILION, INK, x, top_y)
        elseif ad > 0.55 then
            put(G_LOWER, CHARCOAL, INK, x, top_y - 1)
            put(G_FULL, CRIMSON, INK, x, top_y)
        else
            put(G_LOWER, CHARCOAL, INK, x, top_y - 1)
            put(G_FULL, CRIMSON, INK, x, top_y)
        end
    end
    -- Secondary shimaki lip directly under kasagi
    for dx = -half_w, half_w do
        put(G_UPPER, VERMILION, INK, cx + dx, top_y + 1)
    end

    -- Lower nuki tie-beam extending slightly past both pillars
    for dx = -half_w + 1, half_w - 1 do
        put(G_DLINE, VERMILION, INK, cx + dx, nuki_y)
    end

    -- Central antique-gold gakuzuka plaque between kasagi and nuki
    for y = top_y + 1, nuki_y - 1 do
        put(G_FULL, GOLD, INK, cx, y)
        put(G_DARK, GOLD, INK, cx - 1, y)
        put(G_DARK, GOLD, INK, cx + 1, y)
    end

    -- Twin pillars (hashira)
    local lp = cx - pillar_off
    local rp = cx + pillar_off
    for y = top_y + 1, base_y do
        local col = (y <= nuki_y + 1) and CRIMSON or VERMILION
        put(G_FULL, col, INK, lp, y)
        put(G_FULL, col, INK, lp + 1, y)
        put(G_FULL, col, INK, rp, y)
        put(G_FULL, col, INK, rp - 1, y)
    end
    -- Dark stone pillar bases touching the water
    for _, px in ipairs({ lp, lp + 1, rp, rp - 1 }) do
        put(G_LOWER, CHARCOAL, INDIGO, px, base_y)
    end

    -- Shimmering vermilion reflection rippling in the lake below the pillars
    for dy = 1, math.min(h - base_y - 1, 9) do
        local wy = base_y + dy
        local shift = math.floor(math.sin(t * 2.1 + dy * 1.05) * (0.4 + dy * 0.25))
        local glyph = (dy <= 2) and G_DARK or ((dy <= 5) and G_MED or G_LIGHT)
        local col = (dy <= 4) and VERMILION or INDIGO
        put(glyph, col, INK, lp + shift, wy)
        put(glyph, col, INK, lp + 1 + shift, wy)
        put(glyph, col, INK, rp - shift, wy)
        put(glyph, col, INK, rp - 1 - shift, wy)
    end
end

local last_tick = ly.clock()
local elapsed = 0.0

function draw()
    local w, h = ly.width, ly.height
    if w < 20 or h < 10 then return end
    if w ~= last_w or h ~= last_h then
        rebuild(w, h)
    end

    -- Advance animation state only on frame timer (zero flicker)
    local now = ly.clock()
    local dt = (now - last_tick) / 1000000.0
    if now - last_tick >= FRAME_US then
        if dt > 0.25 then dt = 0.05 end
        elapsed = elapsed + dt
        for _, p in ipairs(petals) do
            p.x = p.x + (p.vx + math.sin(elapsed * 1.6 + p.sway) * 1.3) * dt
            p.y = p.y + p.vy * dt
            if p.y >= h then
                p.y = 0
                p.x = math.random() * w
            end
            if p.x < 0 then p.x = p.x + w end
            if p.x >= w then p.x = p.x - w end
        end
        for _, c in ipairs(clouds) do
            c.x = c.x + c.speed * dt
            if c.x > w + 4 then c.x = -c.len - 2 end
        end
        last_tick = now
    end

    local horizon = math.floor(h * 0.72)
    local moon_x = math.floor(w * 0.80)
    local moon_y = math.floor(h * 0.22)
    local moon_r = math.max(3.2, math.min(w * 0.044, h * 0.11))

    -- 1. Full Sumi-e sky clear
    ly.putRect(G_SPC, PAPER, INK, 0, 0, w, horizon)

    -- 2. Twinkling stars in upper sky
    for _, s in ipairs(stars) do
        local tw = 0.5 + 0.5 * math.sin(elapsed * s.speed + s.phase)
        if tw > 0.22 then
            local ch, col
            if s.kind > 0.90 and tw > 0.72 then
                ch, col = G_PLUS, MOON
            elseif s.kind > 0.70 and tw > 0.58 then
                ch, col = G_MID, FROST
            elseif tw > 0.45 then
                ch, col = G_DOT, PAPER
            else
                ch, col = G_DOT, CHARCOAL
            end
            put(ch, col, INK, s.x, s.y)
        end
    end

    -- 3. Rising Full Harvest Moon with atmospheric halo (aspect-corrected 2:1)
    local mr_x = math.ceil(moon_r * 2.15 + 7)
    local mr_y = math.ceil(moon_r + 3.5)
    for dy = -mr_y, mr_y do
        for dx = -mr_x, mr_x do
            local dist = math.sqrt((dx / 2.1) ^ 2 + dy ^ 2)
            local x = moon_x + dx
            local y = moon_y + dy
            if dist <= moon_r then
                -- Subtle lunar shading: brighter upper-left, warm gold lower-right
                local rim = dist / moon_r
                local crater = math.sin(dx * 0.65 + dy * 1.1) * math.cos(dx * 0.35 - dy * 0.8)
                if rim > 0.88 then
                    put(G_DARK, GOLD, INK, x, y)
                elseif rim > 0.68 or crater > 0.55 then
                    put(G_FULL, IVORY, INK, x, y)
                else
                    put(G_FULL, MOON, INK, x, y)
                end
            elseif dist <= moon_r + 1.4 then
                put(G_MED, GOLD, INK, x, y)
            elseif dist <= moon_r + 3.1 then
                local ring = math.sin((dx + dy) * 0.9 + elapsed * 0.4)
                if ring > -0.25 then
                    put(G_LIGHT, MIST, INK, x, y)
                end
            elseif dist <= moon_r + 4.8 then
                if ((dx + dy) % 2 == 0) then
                    put(G_LIGHT, CHARCOAL, INK, x, y)
                end
            end
        end
    end

    -- 4. Drifting atmospheric cloud bands
    for _, c in ipairs(clouds) do
        local cx0 = math.floor(c.x)
        for i = 0, c.len - 1 do
            local x = cx0 + i
            local edge = math.min(i, c.len - 1 - i)
            if x >= 0 and x < w then
                local glyph = c.thin and G_LIGHT or ((edge >= 3) and G_MED or G_LIGHT)
                local col = (edge >= 4 and not c.thin) and MIST or CHARCOAL
                put(glyph, col, INK, x, c.y)
            end
        end
    end

    -- 5. Layered mountains: distant indigo ridge + Mount Fuji with snow cap
    local peak_snow_depth = math.max(3, math.floor(h * 0.10))
    for x = 0, w - 1 do
        local ry = math.floor(ridge_y(x, w, h, horizon))
        if ry < horizon then
            for y = ry, horizon - 1 do
                if y == ry then
                    put(G_LIGHT, SLATE, INK, x, y)
                elseif y == ry + 1 then
                    put(G_MED, INDIGO, INK, x, y)
                else
                    put(G_FULL, CHARCOAL, INK, x, y)
                end
            end
        end

        local fy, _ = fuji_y(x, w, h, horizon)
        if fy ~= nil then
            local fyi = math.floor(fy)
            local peak_top = horizon - h * 0.34
            local snow_bottom = math.floor(peak_top + peak_snow_depth + 1.4 * math.sin(x * 0.55))
            for y = fyi, horizon - 1 do
                if y <= snow_bottom then
                    if y == fyi then
                        put(G_DARK, MOON, INK, x, y)
                    elseif y < snow_bottom then
                        put(G_FULL, PAPER, INK, x, y)
                    else
                        put(G_MED, FROST, INK, x, y)
                    end
                elseif y == fyi then
                    put(G_DARK, SLATE, INK, x, y)
                elseif y <= fyi + 2 then
                    put(G_MED, INDIGO, INK, x, y)
                else
                    put(G_FULL, CHARCOAL, INK, x, y)
                end
            end
        end
    end

    -- 6. Low drifting mist band hugging the horizon shoreline
    for x = 0, w - 1 do
        local wave = math.sin(x * 0.14 - elapsed * 0.55)
        if wave > 0.15 then
            put(G_LIGHT, MIST, INK, x, horizon - 1)
        elseif wave > -0.35 then
            put(G_LIGHT, CHARCOAL, INK, x, horizon - 1)
        end
    end

    -- 7. Tranquil lake with horizon line & animated moonlight reflection path
    ly.putRect(G_SPC, SLATE, INK, 0, horizon, w, h - horizon)
    for x = 0, w - 1 do
        put(G_HLINE, SLATE, INK, x, horizon)
    end
    for y = horizon + 1, h - 1 do
        local dy = y - horizon
        local spread = 2.5 + dy * 1.15
        for x = 0, w - 1 do
            local dx_moon = math.abs(x - moon_x)
            local ripple = math.sin(x * 0.22 + elapsed * 1.8 + dy * 1.7)
                         + 0.5 * math.cos(x * 0.41 - elapsed * 1.3 + dy * 2.3)
            if dx_moon < spread and ripple > (dx_moon / spread) * 0.7 - 0.15 then
                local ch = (dx_moon < spread * 0.35) and G_BUL or ((ripple > 0.85) and G_WAVE or G_TILDE)
                local col = (dx_moon < spread * 0.30 and dy < 8) and MOON
                         or ((dx_moon < spread * 0.65) and IVORY or GOLD)
                put(ch, col, INK, x, y)
            elseif ripple > 0.95 then
                put(G_TILDE, MIST, INK, x, y)
            elseif ripple > 0.35 and ((x + dy) % 3 == 0) then
                put(G_HLINE, INDIGO, INK, x, y)
            elseif ((x + dy * 2) % 5 == 0) then
                put(G_DOT, CHARCOAL, INK, x, y)
            end
        end
    end

    -- 8. Vermilion Torii gate silhouette + lake reflection
    draw_torii(w, h, horizon, elapsed)

    -- 9. Drifting sakura petals (3 parallax layers)
    for _, p in ipairs(petals) do
        local px = math.floor(p.x)
        local py = math.floor(p.y)
        local ch, col
        if p.depth == 2 then
            ch, col = G_STAR, BLUSH
        elseif p.depth == 1 then
            ch, col = G_BUL, SAKURA
        else
            ch, col = G_MID, PAPER
        end
        put(ch, col, INK, px, py)
    end
end
