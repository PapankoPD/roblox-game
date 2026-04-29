--[[
    FlyScript.lua
    Place this LocalScript inside StarterPlayerScripts.

    Controls:
      F          → Toggle flying on/off
      W/A/S/D    → Move in the direction the camera faces
      Space      → Fly up
      Left Shift → Fly down
--]]

local Players        = game:GetService("Players")
local RunService     = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player    = Players.LocalPlayer
local camera    = workspace.CurrentCamera

-- ── CONFIG ───────────────────────────────────────────────────
local FLY_SPEED      = 80    -- studs per second (horizontal)
local VERTICAL_SPEED = 50    -- studs per second (up/down)
local ACCELERATION   = 8     -- how quickly speed ramps up
local TOGGLE_KEY     = Enum.KeyCode.F

-- ── STATE ────────────────────────────────────────────────────
local flying        = false
local velocity      = Vector3.zero
local bodyVelocity  = nil
local bodyGyro      = nil

-- ── HELPERS ──────────────────────────────────────────────────
local function getCharacter()
    return player.Character
end

local function getHRP()
    local char = getCharacter()
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function getHumanoid()
    local char = getCharacter()
    return char and char:FindFirstChildWhichIsA("Humanoid")
end

-- ── ENABLE FLYING ────────────────────────────────────────────
local function enableFly()
    local hrp = getHRP()
    local hum = getHumanoid()
    if not hrp or not hum then return end

    flying = true
    hum.PlatformStand = true   -- disables default character movement

    -- BodyVelocity keeps the character moving at our desired velocity
    bodyVelocity = Instance.new("BodyVelocity")
    bodyVelocity.Velocity       = Vector3.zero
    bodyVelocity.MaxForce       = Vector3.new(1e5, 1e5, 1e5)
    bodyVelocity.P              = 1e4
    bodyVelocity.Parent         = hrp

    -- BodyGyro keeps the character upright and facing camera direction
    bodyGyro = Instance.new("BodyGyro")
    bodyGyro.MaxTorque  = Vector3.new(1e5, 1e5, 1e5)
    bodyGyro.P          = 1e4
    bodyGyro.D          = 500
    bodyGyro.CFrame     = hrp.CFrame
    bodyGyro.Parent     = hrp

    print("[Fly] Flying ON  — F to toggle off")
end

-- ── DISABLE FLYING ───────────────────────────────────────────
local function disableFly()
    flying  = false
    velocity = Vector3.zero

    local hum = getHumanoid()
    if hum then hum.PlatformStand = false end

    if bodyVelocity then bodyVelocity:Destroy(); bodyVelocity = nil end
    if bodyGyro     then bodyGyro:Destroy();     bodyGyro     = nil end

    print("[Fly] Flying OFF — F to toggle on")
end

-- ── TOGGLE ───────────────────────────────────────────────────
local function toggleFly()
    if flying then disableFly() else enableFly() end
end

-- ── INPUT LISTENER ───────────────────────────────────────────
UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == TOGGLE_KEY then
        toggleFly()
    end
end)

-- ── FLIGHT LOOP ──────────────────────────────────────────────
RunService.RenderStepped:Connect(function(dt)
    if not flying then return end

    local hrp = getHRP()
    if not hrp then return end

    -- Camera-relative horizontal directions
    local camCF    = camera.CFrame
    local forward  = Vector3.new(camCF.LookVector.X, 0, camCF.LookVector.Z).Unit
    local right    = Vector3.new(camCF.RightVector.X, 0, camCF.RightVector.Z).Unit

    -- Desired movement direction from key input
    local moveDir = Vector3.zero

    if UserInputService:IsKeyDown(Enum.KeyCode.W) then moveDir = moveDir + forward  end
    if UserInputService:IsKeyDown(Enum.KeyCode.S) then moveDir = moveDir - forward  end
    if UserInputService:IsKeyDown(Enum.KeyCode.D) then moveDir = moveDir + right    end
    if UserInputService:IsKeyDown(Enum.KeyCode.A) then moveDir = moveDir - right    end

    -- Vertical
    local vertDir = 0
    if UserInputService:IsKeyDown(Enum.KeyCode.Space)      then vertDir =  1 end
    if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)  then vertDir = -1 end

    -- Target velocity
    local targetVel = Vector3.zero
    if moveDir.Magnitude > 0 then
        targetVel = moveDir.Unit * FLY_SPEED
    end
    targetVel = targetVel + Vector3.new(0, vertDir * VERTICAL_SPEED, 0)

    -- Smooth acceleration
    velocity = velocity:Lerp(targetVel, math.clamp(ACCELERATION * dt, 0, 1))

    -- Apply to BodyVelocity
    bodyVelocity.Velocity = velocity

    -- Rotate character to face movement direction (horizontal)
    if moveDir.Magnitude > 0.1 then
        local targetCF = CFrame.new(hrp.Position, hrp.Position + moveDir)
        bodyGyro.CFrame = targetCF
    else
        -- Keep upright when hovering
        bodyGyro.CFrame = CFrame.new(hrp.Position) * CFrame.Angles(0, math.atan2(-camCF.LookVector.X, -camCF.LookVector.Z), 0)
    end
end)

-- ── CLEANUP on character respawn ─────────────────────────────
player.CharacterAdded:Connect(function()
    flying       = false
    velocity     = Vector3.zero
    bodyVelocity = nil
    bodyGyro     = nil
end)
