--[[
    Floating Islands — World Generation
    ════════════════════════════════════
    HOW TO USE IN ROBLOX STUDIO:
      1. Open Explorer panel
      2. Right-click ServerScriptService → Insert Object → Script
      3. Name it "WorldGeneration"
      4. Paste ALL of this code into that script
      5. Press Play (or Run) — check the Output tab for progress
--]]

local Workspace  = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local Terrain    = Workspace.Terrain
local MAT        = Enum.Material

-- ════════════════════════════════════════════════════
-- SETTINGS  (tweak these to customise your world)
-- ════════════════════════════════════════════════════
local CFG = {
    IslandCount     = 22,
    StartY          = 300,   -- altitude of the hub island
    MinDist         = 350,   -- closest an outer island can be to hub centre
    MaxDist         = 1500,  -- furthest an outer island can be
    HeightVariation = 100,   -- ± Y variation for outer islands
    HubHR           = 180,   -- hub horizontal radius
    HubVR           = 80,    -- hub vertical  radius
    OuterHMin       = 30,    -- smallest outer island horizontal radius
    OuterHMax       = 90,    -- largest  outer island horizontal radius
    OuterVMin       = 14,
    OuterVMax       = 40,
    TreeDensity     = 0.09,
    TreeSpacing     = 20,
    -- Debris rocks between islands
    DebrisPerPair   = 5,
    DebrisMinR      = 4,
    DebrisMaxR      = 16,
    -- Orbit rocks floating above/around each island
    OrbitRocksPerIsland = 12,  -- how many rocks orbit each island
    OrbitMinR           = 3,   -- smallest orbit rock radius
    OrbitMaxR           = 12,  -- largest  orbit rock radius
    OrbitShellMin       = 1.2, -- how far out rocks spawn (× island hRadius)
    OrbitShellMax       = 1.9, -- how far out at most
    OrbitYBias          = 0.6, -- 0=all sides, 1=mostly above
    Seed            = 77,
}

local VRES = 4
local rng  = Random.new(CFG.Seed)
local function rN(a, b)    return rng:NextNumber(a, b) end
local function lerp(a,b,t) return a + (b-a) * math.clamp(t,0,1) end

-- ════════════════════════════════════════════════════
-- FILL ONE ISLAND WITH TERRAIN
-- ════════════════════════════════════════════════════
local function fillIsland(cx, cy, cz, hR, vR, isSnowy, seed)
    local vTop = vR * 0.60
    local vBot = vR * 1.10
    local n    = math.ceil((vTop + vBot) / VRES)

    for i = 0, n do
        local yOff = -vBot + i * VRES

        -- Ellipsoid radius at this height
        local normY = yOff >= 0 and (yOff / vTop) or (-yOff / vBot)
        normY       = math.clamp(normY, 0, 1)
        local baseR = hR * math.sqrt(math.max(0, 1 - normY^2))

        -- Extra taper on the bottom half (pointy stalactite look)
        if yOff < 0 then
            baseR = baseR * (1 - (-yOff / vBot) * 0.5)
        end

        -- Small Perlin wobble on radius for organic edges
        local wobble = math.noise(yOff * 0.04 + seed, seed * 1.3) * 0.12 * hR
        local r      = math.max(1, baseR + wobble)

        -- Material layers from bottom to top
        local t = (yOff + vBot) / (vTop + vBot)  -- 0=bottom, 1=top
        local mat
        if     t > 0.80 then mat = isSnowy and MAT.Snow or MAT.Grass
        elseif t > 0.55 then mat = isSnowy and MAT.Snow or MAT.Ground
        elseif t > 0.27 then mat = MAT.SandStone
        else                 mat = MAT.Rock
        end

        Terrain:FillCylinder(CFrame.new(cx, cy + yOff, cz), VRES + 1, r, mat)
    end

    -- Perlin hill bumps on the top surface
    local hillRes = math.max(3, math.floor(hR / 20))
    local step    = hR / hillRes
    for hxi = -hillRes, hillRes do
        for hzi = -hillRes, hillRes do
            local lx = hxi * step
            local lz = hzi * step
            if lx^2 + lz^2 < (hR * 0.68)^2 then
                local nv    = math.noise(lx * 0.018 + seed, lz * 0.018 + seed) + 0.5
                local hillH = nv * vTop * 0.5
                if hillH > 2 then
                    local sf   = math.sqrt(math.max(0, 1 - (lx^2+lz^2)/hR^2))
                    local topY = cy + vTop * sf
                    Terrain:FillBall(
                        CFrame.new(cx+lx, topY + hillH*0.3, cz+lz),
                        hillH * 0.8,
                        isSnowy and MAT.Snow or MAT.Grass)
                end
            end
        end
    end
end

-- ════════════════════════════════════════════════════
-- TREES
-- ════════════════════════════════════════════════════
local function addTrees(model, cx, cy, cz, hR, isSnowy)
    if isSnowy then return end
    local sp    = CFG.TreeSpacing
    local steps = math.floor(hR * 1.8 / sp)
    for gx = -steps, steps do
        for gz = -steps, steps do
            local wx = cx + gx * sp
            local wz = cz + gz * sp
            if (wx-cx)^2 + (wz-cz)^2 < (hR*0.65)^2 then
                if rng:NextNumber() < CFG.TreeDensity then
                    local res = Workspace:Raycast(
                        Vector3.new(wx, cy + 200, wz),
                        Vector3.new(0, -400, 0))
                    if res then
                        local wy = res.Position.Y
                        local th = rN(7, 16)
                        local ls = rN(8, 14)

                        local trunk = Instance.new("Part")
                        trunk.Anchored  = true
                        trunk.Size      = Vector3.new(2, th, 2)
                        trunk.CFrame    = CFrame.new(wx, wy + th/2, wz)
                        trunk.Color     = Color3.fromRGB(101, 73, 38)
                        trunk.Material  = MAT.Wood
                        trunk.Parent    = model

                        local leaf = Instance.new("Part")
                        leaf.Anchored   = true
                        leaf.CanCollide = false
                        leaf.Shape      = Enum.PartType.Ball
                        leaf.Size       = Vector3.new(ls, ls, ls)
                        leaf.CFrame     = CFrame.new(wx, wy + th + ls*0.4, wz)
                        leaf.Color      = Color3.fromRGB(55, 140, 35)
                        leaf.Material   = MAT.LeafyGrass
                        leaf.Parent     = model
                    end
                end
            end
        end
    end
end

-- ════════════════════════════════════════════════════
-- GLOW PARTICLES
-- ════════════════════════════════════════════════════
local function addGlow(model, cx, cy, cz, vR)
    local a = Instance.new("Part")
    a.Anchored    = true
    a.CanCollide  = false
    a.Transparency = 1
    a.Size        = Vector3.new(1, 1, 1)
    a.CFrame      = CFrame.new(cx, cy - vR * 1.1, cz)
    a.Parent      = model

    local att = Instance.new("Attachment", a)
    local ps  = Instance.new("ParticleEmitter", att)
    ps.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(160, 225, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(70,  130, 255)),
    })
    ps.LightEmission = 0.7
    ps.Size       = NumberSequence.new({NumberSequenceKeypoint.new(0,3), NumberSequenceKeypoint.new(1,0)})
    ps.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0,0.1), NumberSequenceKeypoint.new(1,1)})
    ps.Speed      = NumberRange.new(2, 6)
    ps.Rate       = 18
    ps.Lifetime   = NumberRange.new(3, 7)
    ps.SpreadAngle = Vector2.new(55, 55)
    ps.EmissionDirection = Enum.NormalId.Bottom
end

-- ════════════════════════════════════════════════════
-- BUILD ONE ISLAND
-- ════════════════════════════════════════════════════
local function buildIsland(desc)
    local model = Instance.new("Model")
    model.Name  = "FloatingIsland_" .. desc.idx

    local snowy = desc.cy > (CFG.StartY + CFG.HeightVariation * 0.72)
    local seed  = rN(0, 100)

    -- Wrap in pcall so one bad island doesn't stop the rest
    local ok, err = pcall(fillIsland, desc.cx, desc.cy, desc.cz, desc.hR, desc.vR, snowy, seed)
    if not ok then
        warn("[Islands] fillIsland failed for island "..desc.idx..": "..tostring(err))
    end

    addTrees(model, desc.cx, desc.cy, desc.cz, desc.hR, snowy)
    addGlow(model, desc.cx, desc.cy, desc.cz, desc.vR)
    model.Parent = Workspace

    return model
end

-- ════════════════════════════════════════════════════
-- ORBIT ROCKS  (float above and around each island)
-- ════════════════════════════════════════════════════
local function spawnOrbitRocks(desc)
    local cx, cy, cz = desc.cx, desc.cy, desc.cz
    local hR = desc.hR

    for i = 1, CFG.OrbitRocksPerIsland do
        -- Random spherical direction, biased upward
        local theta = rN(0, math.pi * 2)           -- horizontal angle
        local phi   = rN(                           -- vertical angle
            math.pi * (0.5 - CFG.OrbitYBias),      -- lower limit (side/below)
            math.pi * 0.5                           -- upper limit (straight up)
        )

        -- Convert spherical to XYZ offset
        local shellR = rN(CFG.OrbitShellMin, CFG.OrbitShellMax) * hR
        local ox = math.cos(theta) * math.cos(phi) * shellR
        local oy = math.sin(phi)                   * shellR
        local oz = math.sin(theta) * math.cos(phi) * shellR

        -- Small extra random jitter so rocks don't form a perfect shell
        ox = ox + rN(-hR * 0.15, hR * 0.15)
        oy = oy + rN(0, hR * 0.25)   -- extra upward bias
        oz = oz + rN(-hR * 0.15, hR * 0.15)

        local rx = cx + ox
        local ry = cy + oy
        local rz = cz + oz
        local r  = rN(CFG.OrbitMinR, CFG.OrbitMaxR)

        -- Randomise material: rock, sandstone, or cobblestone
        local mats = {MAT.Rock, MAT.Rock, MAT.SandStone, MAT.Cobblestone}
        local mat  = mats[rng:NextInteger(1, #mats)]

        local ok, err = pcall(function()
            Terrain:FillBall(CFrame.new(rx, ry, rz), r, mat)
        end)
        if not ok then
            warn("[OrbitRocks] "..tostring(err))
        end
    end
end

-- ════════════════════════════════════════════════════
-- GENERATE ISLAND POSITIONS  (fully random)
-- ════════════════════════════════════════════════════
local function makeLayout()
    local list = {}

    -- Hub island always at origin
    table.insert(list, {idx=1, cx=0, cy=CFG.StartY, cz=0, hR=CFG.HubHR, vR=CFG.HubVR})

    local n = CFG.IslandCount - 1
    for i = 1, n do
        -- Fully random angle and distance
        local ang  = rN(0, math.pi * 2)
        local dist = rN(CFG.MinDist, CFG.MaxDist)

        -- Fully random size
        local hR = math.floor(rN(CFG.OuterHMin, CFG.OuterHMax))
        local vR = math.floor(rN(CFG.OuterVMin, CFG.OuterVMax))

        table.insert(list, {
            idx = i + 1,
            cx  = math.cos(ang) * dist,
            cy  = CFG.StartY + rN(-CFG.HeightVariation, CFG.HeightVariation),
            cz  = math.sin(ang) * dist,
            hR  = hR,
            vR  = vR,
        })
    end
    return list
end

-- ════════════════════════════════════════════════════
-- DEBRIS ROCKS BETWEEN ISLANDS
-- ════════════════════════════════════════════════════
local function spawnDebris(layout)
    local debrisModel = Instance.new("Model")
    debrisModel.Name  = "FloatingDebris"
    debrisModel.Parent = Workspace

    local n = #layout
    -- Between every island and its nearest neighbour, scatter small rocks
    for i = 1, n do
        local a = layout[i]
        -- Pick next island in list (wraps around for variety)
        local b = layout[(i % n) + 1]

        for _ = 1, CFG.DebrisPerPair do
            -- Random point along the line between the two islands
            local t  = rN(0.15, 0.85)   -- avoid spawning inside the islands
            local rx = lerp(a.cx, b.cx, t) + rN(-80, 80)
            local ry = lerp(a.cy, b.cy, t) + rN(-60, 60)
            local rz = lerp(a.cz, b.cz, t) + rN(-80, 80)
            local r  = rN(CFG.DebrisMinR, CFG.DebrisMaxR)

            -- Alternate between pure rock and rock+moss look
            local mat = rng:NextNumber() > 0.4 and MAT.Rock or MAT.SandStone

            local ok, err = pcall(function()
                Terrain:FillBall(CFrame.new(rx, ry, rz), r, mat)
            end)
            if not ok then
                warn("[Debris] "..tostring(err))
            end

            -- Small anchor part so debris shows in Explorer (optional)
            local anchor = Instance.new("Part")
            anchor.Anchored     = true
            anchor.CanCollide   = false
            anchor.Transparency = 1
            anchor.Size         = Vector3.new(1,1,1)
            anchor.CFrame       = CFrame.new(rx, ry, rz)
            anchor.Parent       = debrisModel
        end
    end
    print("[Islands] Debris rocks placed.")
end

-- ════════════════════════════════════════════════════
-- LIGHTING
-- ════════════════════════════════════════════════════
local function setupLighting()
    local L = game:GetService("Lighting")
    L.ClockTime      = 14
    L.Brightness     = 2
    L.Ambient        = Color3.fromRGB(100, 120, 160)
    L.OutdoorAmbient = Color3.fromRGB(120, 150, 200)
    L.FogColor       = Color3.fromRGB(190, 215, 255)
    L.FogStart       = 1500
    L.FogEnd         = 22000
    for _, o in ipairs(L:GetChildren()) do
        if o:IsA("Sky") then o:Destroy() end
    end
    local sky = Instance.new("Sky", L)
    sky.SkyboxBk = "rbxasset://textures/sky/sky512_bk.tex"
    sky.SkyboxDn = "rbxasset://textures/sky/sky512_dn.tex"
    sky.SkyboxFt = "rbxasset://textures/sky/sky512_ft.tex"
    sky.SkyboxLf = "rbxasset://textures/sky/sky512_lf.tex"
    sky.SkyboxRt = "rbxasset://textures/sky/sky512_rt.tex"
    sky.SkyboxUp = "rbxasset://textures/sky/sky512_up.tex"
    sky.CelestialBodiesShown = true
end

-- ════════════════════════════════════════════════════
-- MAIN
-- ════════════════════════════════════════════════════
print("════════════════════════════════")
print("[Islands] Starting generation…")
print("════════════════════════════════")

-- Remove old generated islands
for _, obj in ipairs(Workspace:GetChildren()) do
    if obj:IsA("Model") and obj.Name:match("^FloatingIsland_") then
        obj:Destroy()
    end
end

-- Clear previous terrain
Terrain:Clear()

setupLighting()

local layout = makeLayout()
print("[Islands] "..#layout.." islands planned.")

for i, desc in ipairs(layout) do
    print(string.format("[Islands] Building %d/%d  (hR=%d vR=%d)  at (%.0f, %.0f, %.0f)",
        i, #layout, desc.hR, desc.vR, desc.cx, desc.cy, desc.cz))
    buildIsland(desc)
    RunService.Heartbeat:Wait()
end

print("[Islands] Spawning debris rocks…")
spawnDebris(layout)

print("[Islands] ✔ All done!")
