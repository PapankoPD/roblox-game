--[[
    AntiVoid.lua
    Place this Script inside ServerScriptService.

    Kills any player who falls below DEATH_HEIGHT so they respawn
    on the hub island (via PlayerSpawn.lua) instead of falling forever.
--]]

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")

-- Kill players below this Y level (well below the lowest possible island)
local DEATH_HEIGHT = 50

RunService.Heartbeat:Connect(function()
    for _, player in ipairs(Players:GetPlayers()) do
        local char = player.Character
        if char then
            local hrp = char:FindFirstChild("HumanoidRootPart")
            local hum = char:FindFirstChildWhichIsA("Humanoid")
            if hrp and hum and hum.Health > 0 then
                if hrp.Position.Y < DEATH_HEIGHT then
                    hum.Health = 0
                end
            end
        end
    end
end)
