--[[
    PlayerSpawn.lua
    Place this Script inside ServerScriptService.

    Teleports every player to the hub island (origin, Y=300) when they spawn.
    Adjust HUB_Y to match your CONFIG.StartY + a small offset above the surface.
--]]

local Players = game:GetService("Players")

-- Match this to CONFIG.StartY in world generation + ~80 studs above surface
local HUB_SPAWN_POS = Vector3.new(0, 385, 0)

local function onCharacterAdded(character)
    local hrp = character:WaitForChild("HumanoidRootPart", 10)
    if hrp then
        -- Small delay so the character physics fully loads before teleporting
        task.wait(0.6)
        hrp.CFrame = CFrame.new(HUB_SPAWN_POS)
    end
end

Players.PlayerAdded:Connect(function(player)
    -- Handle current character if already spawned
    if player.Character then
        onCharacterAdded(player.Character)
    end
    player.CharacterAdded:Connect(onCharacterAdded)
end)

-- Handle players already in-game when script loads
for _, player in ipairs(Players:GetPlayers()) do
    if player.Character then
        onCharacterAdded(player.Character)
    end
    player.CharacterAdded:Connect(onCharacterAdded)
end
