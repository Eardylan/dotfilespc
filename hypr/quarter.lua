-- quarter.lua: a four-slot layout for Hyprland (0.55+, Lua config)
--
--   1 window      2 windows     3 windows     4 windows
--   +-------+     +---+---+     +---+---+     +---+---+
--   |   1   |     | 1 | 2 |     |   | 2 |     | 1 | 2 |
--   |       |     |   |   |     | 1 +---+     +---+---+
--   |       |     |   |   |     |   | 3 |     | 4 | 3 |
--   +-------+     +---+---+     +---+---+     +---+---+
--
-- A 5th window (and any after it) is popped out as a floating window.

-- Size of a popped-out window, as a fraction of the screen
local POPUP_WIDTH  = 0.6
local POPUP_HEIGHT = 0.6

local pending = {} -- windows already waiting to be floated

local function pop_out(window, area)
    local id = window.address
    if pending[id] then return end
    pending[id] = true

    -- Wait a moment so we don't change windows while the layout is running
    hl.timer(function()
        pending[id] = nil
        if window.floating ~= false then return end -- closed or already floating

        hl.dispatch(hl.dsp.window.float({ action = "set", window = window }))
        hl.dispatch(hl.dsp.window.resize({
            x = math.floor(area.w * POPUP_WIDTH),
            y = math.floor(area.h * POPUP_HEIGHT),
            window = window,
        }))
        hl.dispatch(hl.dsp.window.center({ window = window }))
    end, { timeout = 10, type = "oneshot" })
end

hl.layout.register("quarter", {
    recalculate = function(ctx)
        local n = #ctx.targets
        if n == 0 then return end

        local a = ctx.area
        local half_w, half_h = a.w / 2, a.h / 2

        local function box(x, y, w, h)
            return { x = a.x + x, y = a.y + y, w = w, h = h }
        end

        local slots
        if n == 1 then
            slots = { box(0, 0, a.w, a.h) }
        elseif n == 2 then
            slots = { box(0, 0, half_w, a.h), box(half_w, 0, half_w, a.h) }
        elseif n == 3 then
            slots = {
                box(0, 0, half_w, a.h),
                box(half_w, 0, half_w, half_h),
                box(half_w, half_h, half_w, half_h),
            }
        else
            slots = {
                box(0, 0, half_w, half_h),           -- 1: top left
                box(half_w, 0, half_w, half_h),      -- 2: top right
                box(half_w, half_h, half_w, half_h), -- 3: bottom right
                box(0, half_h, half_w, half_h),      -- 4: bottom left
            }
        end

        for i, target in ipairs(ctx.targets) do
            if i <= 4 then
                target:place(slots[i])
            else
                target:place(box(half_w / 2, half_h / 2, half_w, half_h))
                if target.window then pop_out(target.window, a) end
            end
        end
    end,
})
