-- Trail dot spacing, World Map projection, Minimap rotation and clipping.
-- Run from the repo root: lua5.1 tests/trail_math_test.lua

local failed, passed = 0, 0
local function eq(actual, expected, label)
    if actual ~= expected then
        failed = failed + 1
        io.stderr:write(string.format("FAIL %s\n  expected: %s\n  actual:   %s\n", label, tostring(expected), tostring(actual)))
    else
        passed = passed + 1
    end
end
local function ok(cond, label) eq(cond and true or false, true, label) end
local function near(actual, expected, tol, label)
    tol = tol or 0.05
    if type(actual) ~= "number" or math.abs(actual - expected) > tol then
        failed = failed + 1
        io.stderr:write(string.format("FAIL %s\n  expected: %s\n  actual:   %s\n", label, tostring(expected), tostring(actual)))
    else
        passed = passed + 1
    end
end

local ZC = {}
assert(loadfile("ZoneClearer/Trail.lua"))("ZoneClearer", ZC)
local Trail = ZC.Trail

eq(Trail.WORLD_DOT_SPACING, 11, "world map trail dots are spaced 11 pixels apart")
eq(Trail.MINI_DOT_SPACING, 10, "minimap trail dots are spaced 10 pixels apart")
eq(Trail.FILL_R, 1.0, "trail fill is bright red")
eq(Trail.FILL_G, 0.18, "trail fill green channel is 0.18")
eq(Trail.FILL_B, 0.18, "trail fill blue channel is 0.18")

local x, y = Trail:WorldMapProject(50, 25, 200, 100)
near(x, 100, 0.01, "world map X projects to half of a 200px canvas")
near(y, -25, 0.01, "world map Y projects downward from the top-left origin")

local dots = Trail:SampleDots({ { x = 0, y = 0 }, { x = 90, y = 0 } }, 9)
ok(#dots >= 10, "90px segment produces about one dot every 9px")
near(dots[2].x - dots[1].x, 9, 0.2, "second dot sits about 9px along the segment")

-- Player at map center, target 10% east. 1000x1000 map => 100 yards east.
-- View radius 100 yards, minimap 200px => 1 px per yard, so +100 px X.
local mx, my = Trail:MinimapProject(50, 50, 60, 50, 1000, 1000, 100, 0, false, 200)
near(mx, 100, 0.2, "minimap projects east as +X when not rotated")
near(my, 0, 0.2, "minimap east target has no Y offset")

-- Facing west (pi): rotateMinimap should put the eastern target behind the player (down).
local rx, ry = Trail:MinimapProject(50, 50, 60, 50, 1000, 1000, 100, math.pi, true, 200)
near(rx, -100, 1.0, "rotated minimap puts an eastern target behind a west-facing player")
near(ry, 0, 1.0, "rotated minimap keeps the eastern target on the facing axis")

local cx, cy, inside = Trail:ClipToCircle(80, 0, 50)
eq(inside, false, "point outside the minimap circle is clipped")
near(cx, 50, 0.01, "clipped X lands on the circle edge")
near(cy, 0, 0.01, "clipped Y stays on the axis")
eq(Trail:InsideCircle(10, 10, 50), true, "point inside the minimap circle stays visible")
eq(Trail:InsideCircle(80, 0, 50), false, "point outside the minimap circle is rejected")

print(string.format("trail_math_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
