--[[
====================================================
  Amethyst Sniper Arena  •  Mobile Edition  v3
  Executor : Delta (Android / iOS)
  Controls : All toggle / slider — no keyboard needed.

  Performance notes
  ─────────────────
  • ESP Drawing objects are PRE-CREATED once per player
    and reused every frame (no alloc/GC per frame).
  • ESP updates run at 24 FPS, not 60 FPS.
  • Weapon mods run at 5 FPS.
  • Hitbox is event-driven (only sets size when value
    changes), not every render frame.
  • FPS Boost tab available for low-end devices.
====================================================
]]

-- ============================================================
-- SERVICES
-- ============================================================
local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local Lighting         = game:GetService("Lighting")
local Camera           = workspace.CurrentCamera
local LocalPlayer      = Players.LocalPlayer

-- ============================================================
-- RAYFIELD
-- ============================================================
local Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()

-- ============================================================
-- WINDOW
-- ============================================================
local Window = Rayfield:CreateWindow({
    Name            = "🎯 Amethyst Sniper Arena",
    LoadingTitle    = "Only Best Cheats",
    LoadingSubtitle = "by Amethyst  •  Mobile v3",
    ConfigurationSaving = {
        Enabled    = true,
        FolderName = "AmethystSniperMobile",
        FileName   = "Config_v3"
    }
})

-- ============================================================
-- SETTINGS
-- ============================================================
local S = {
    -- Combat
    Aimbot       = false,
    AimbotSmooth = 3,
    TriggerBot   = false,
    Hitbox       = false,
    HitboxScale  = 2,   -- multiplier on original head size (e.g. 2 = twice as big)

    -- Visuals
    ESP_Box      = false,
    ESP_Skeleton = false,
    ESP_Line     = false,
    ESP_Distance = false,
    VisCheck     = false,

    -- Weapon
    NoRecoil   = false,
    NoSpread   = false,
    FastReload = false,

    -- Movement
    Speed      = false,
    SpeedVal   = 0.05,
    Jump       = false,
    JumpVal    = 50,
    AutoStrafe = false,

    -- FPS / Performance
    FPSBoost       = false,
    DisableShadows = false,
}

-- Forward declaration — populated in ESP Pool section below
ESPPool = {}

-- ============================================================
-- HITBOX SYSTEM
-- Fixed:
--   • Caches ORIGINAL head size once when toggle turns ON.
--   • Applies scale as a MULTIPLIER on original (not absolute).
--     e.g. Scale=2 → head is twice its real size → actually bigger.
--   • applyAllHitboxes() called on toggle + slider change only —
--     NOT run every render frame (saves CPU).
-- ============================================================
local headOriginalSizes = {}  -- [player] = Vector3  (cached once)

-- Cache the original size for a player's head (safe, idempotent)
local function cacheHeadSize(player)
    if headOriginalSizes[player] then return end  -- already cached
    local char = player.Character
    if not char then return end
    local head = char:FindFirstChild("Head")
    if head then
        headOriginalSizes[player] = head.Size
    end
end

-- Apply or restore hitbox for one player
local function applyHitbox(player)
    local char = player.Character
    if not char then return end
    local head = char:FindFirstChild("Head")
    if not head then return end

    if S.Hitbox then
        cacheHeadSize(player)
        local orig = headOriginalSizes[player]
        if orig then
            pcall(function()
                head.Size        = orig * S.HitboxScale
                head.Transparency = 0.85  -- nearly invisible so it's not obvious
                head.CanCollide   = false
            end)
        end
    else
        -- Restore
        if headOriginalSizes[player] then
            pcall(function()
                head.Size         = headOriginalSizes[player]
                head.Transparency = 0
                head.CanCollide   = true
            end)
            headOriginalSizes[player] = nil
        end
    end
end

-- Apply to every enemy (called from toggle/slider callback — NOT render loop)
function applyAllHitboxes()
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            applyHitbox(player)
        end
    end
end

-- Re-cache when a player's character respawns
Players.PlayerAdded:Connect(function(player)
    player.CharacterAdded:Connect(function()
        headOriginalSizes[player] = nil  -- clear stale cache
        task.wait(1)                     -- wait for character to fully load
        if S.Hitbox then applyHitbox(player) end
    end)
end)

-- ============================================================
-- TABS
-- ============================================================
local CombatTab   = Window:CreateTab("🎯 COMBAT",   4483362458)
local VisualsTab  = Window:CreateTab("👁️ VISUALS",  4483362458)
local WeaponTab   = Window:CreateTab("🔫 WEAPON",   4483362458)
local MovementTab = Window:CreateTab("🏃 MOVEMENT", 4483362458)
local PerfTab     = Window:CreateTab("⚡ FPS BOOST", 4483362458)

-- ============================================================
-- COMBAT TAB
-- ============================================================
CombatTab:CreateSection("🎯 Aimbot")
CombatTab:CreateLabel("📱 Toggle ON — auto-aims camera. No tap needed.")

CombatTab:CreateToggle({
    Name = "Aimbot (Auto-Aim)",
    CurrentValue = false,
    Callback = function(v)
        S.Aimbot = v
        Rayfield:Notify({
            Title    = v and "✅ Aimbot ON" or "❌ Aimbot OFF",
            Content  = v and "Locking onto nearest enemy." or "Aimbot disabled.",
            Duration = 3,
        })
    end,
})

CombatTab:CreateSlider({
    Name         = "Aimbot Smoothness  (1=snap · 10=slow)",
    Range        = {1, 10},
    Increment    = 1,
    CurrentValue = 3,
    Callback     = function(v) S.AimbotSmooth = v end,
})

CombatTab:CreateSection("🔫 Trigger & Hitbox")
CombatTab:CreateLabel("📱 TriggerBot fires when crosshair raycast hits enemy.")

CombatTab:CreateToggle({
    Name = "Trigger Assist (Auto Fire)",
    CurrentValue = false,
    Callback = function(v)
        S.TriggerBot = v
        Rayfield:Notify({
            Title    = v and "✅ TriggerBot ON" or "❌ TriggerBot OFF",
            Content  = v and "Auto-fires on enemy hit." or "Disabled.",
            Duration = 3,
        })
    end,
})

CombatTab:CreateToggle({
    Name = "Hitbox Expand (Big Head)",
    CurrentValue = false,
    Callback = function(v)
        S.Hitbox = v
        -- Apply / restore immediately on toggle change (not in render loop)
        applyAllHitboxes()
        Rayfield:Notify({
            Title    = v and "✅ Hitbox ON" or "❌ Hitbox OFF",
            Content  = v and ("Head scaled ×" .. S.HitboxScale) or "Original size restored.",
            Duration = 3,
        })
    end,
})

CombatTab:CreateSlider({
    Name         = "Hitbox Scale  (×original size)",
    Range        = {1, 8},
    Increment    = 1,
    CurrentValue = 2,
    Callback     = function(v)
        S.HitboxScale = v
        -- Re-apply immediately so the change is felt without toggling off/on
        if S.Hitbox then applyAllHitboxes() end
    end,
})

-- ============================================================
-- VISUALS TAB
-- ============================================================
VisualsTab:CreateSection("📦 ESP Options")
VisualsTab:CreateLabel("📱 ESP updates at 24 FPS to save performance.")

VisualsTab:CreateToggle({
    Name = "Enemy Box ESP",
    CurrentValue = false,
    Callback = function(v)
        S.ESP_Box = v
        -- If toggled off, hide all box drawings immediately
        if not v then
            for _, esp in pairs(ESPPool) do
                if esp.box then esp.box.Visible = false end
            end
        end
    end,
})

VisualsTab:CreateToggle({
    Name = "Skeleton ESP",
    CurrentValue = false,
    Callback = function(v)
        S.ESP_Skeleton = v
        if not v then
            for _, esp in pairs(ESPPool) do
                for _, bone in ipairs(esp.bones) do
                    bone.Visible = false
                end
            end
        end
    end,
})

VisualsTab:CreateToggle({
    Name = "Tracer ESP (Line to enemy)",
    CurrentValue = false,
    Callback = function(v)
        S.ESP_Line = v
        if not v then
            for _, esp in pairs(ESPPool) do
                if esp.tracer then esp.tracer.Visible = false end
            end
        end
    end,
})

VisualsTab:CreateToggle({
    Name = "Distance ESP",
    CurrentValue = false,
    Callback = function(v)
        S.ESP_Distance = v
        if not v then
            for _, esp in pairs(ESPPool) do
                if esp.distLabel then esp.distLabel.Visible = false end
            end
        end
    end,
})

VisualsTab:CreateToggle({
    Name = "Visible Check (Wall Check)",
    CurrentValue = false,
    Callback = function(v) S.VisCheck = v end,
})

-- ============================================================
-- WEAPON TAB
-- ============================================================
WeaponTab:CreateSection("🔧 Weapon Modifiers")
WeaponTab:CreateLabel("Searches value names inside active Tool.")

WeaponTab:CreateToggle({
    Name = "No Recoil",
    CurrentValue = false,
    Callback = function(v) S.NoRecoil = v end,
})

WeaponTab:CreateToggle({
    Name = "No Spread",
    CurrentValue = false,
    Callback = function(v) S.NoSpread = v end,
})

WeaponTab:CreateToggle({
    Name = "Fast Reload",
    CurrentValue = false,
    Callback = function(v) S.FastReload = v end,
})

-- ============================================================
-- MOVEMENT TAB
-- ============================================================
MovementTab:CreateSection("🏃 Movement")
MovementTab:CreateLabel("⚠️ Max safe Speed Value: 0.10")

MovementTab:CreateToggle({
    Name = "CFrame Speed Boost",
    CurrentValue = false,
    Callback = function(v) S.Speed = v end,
})

MovementTab:CreateSlider({
    Name         = "Speed Value  (÷100 = studs/frame)",
    Range        = {1, 10},
    Increment    = 1,
    CurrentValue = 5,
    Callback     = function(v) S.SpeedVal = v / 100 end,
})

MovementTab:CreateToggle({
    Name = "Jump Boost",
    CurrentValue = false,
    Callback = function(v) S.Jump = v end,
})

MovementTab:CreateSlider({
    Name         = "Jump Power",
    Range        = {50, 80},
    Increment    = 1,
    CurrentValue = 50,
    Callback     = function(v) S.JumpVal = v end,
})

MovementTab:CreateToggle({
    Name = "Auto Strafe",
    CurrentValue = false,
    Callback = function(v) S.AutoStrafe = v end,
})

-- ============================================================
-- FPS / PERFORMANCE TAB
-- ============================================================
PerfTab:CreateSection("⚡ Performance Boost")
PerfTab:CreateLabel("Recommended for low-end / mid-range phones.")
PerfTab:CreateLabel("Apply BEFORE enabling ESP for best results.")

PerfTab:CreateToggle({
    Name = "FPS Boost (Low Graphics)",
    CurrentValue = false,
    Callback = function(v)
        S.FPSBoost = v
        pcall(function()
            if v then
                settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
            else
                settings().Rendering.QualityLevel = Enum.QualityLevel.Automatic
            end
        end)
        Rayfield:Notify({
            Title    = v and "⚡ FPS Boost ON" or "🎨 Quality Restored",
            Content  = v and "Graphics set to minimum." or "Graphics set to Auto.",
            Duration = 3,
        })
    end,
})

PerfTab:CreateToggle({
    Name = "Disable Shadows",
    CurrentValue = false,
    Callback = function(v)
        S.DisableShadows = v
        pcall(function()
            workspace.GlobalShadows   = not v
            Lighting.GlobalShadows    = not v
        end)
        Rayfield:Notify({
            Title    = v and "🌑 Shadows OFF" or "☀️ Shadows ON",
            Content  = v and "Shadows disabled for FPS." or "Shadows restored.",
            Duration = 3,
        })
    end,
})

PerfTab:CreateToggle({
    Name = "Remove Decorations (SurfaceAppearance)",
    CurrentValue = false,
    Callback = function(v)
        if v then
            for _, obj in ipairs(workspace:GetDescendants()) do
                if obj:IsA("SurfaceAppearance") or obj:IsA("SpecialMesh") then
                    pcall(function() obj.Parent = nil end)
                end
            end
            Rayfield:Notify({Title="🧹 Decorations Removed", Content="Surface textures cleared.", Duration=3})
        end
    end,
})

PerfTab:CreateButton({
    Name = "Clear Decals & Textures",
    Callback = function()
        local removed = 0
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("Decal") or obj:IsA("Texture") then
                pcall(function() obj:Destroy() removed = removed + 1 end)
            end
        end
        Rayfield:Notify({
            Title   = "🧹 Done",
            Content = removed .. " decal(s) removed.",
            Duration = 3,
        })
    end,
})

-- ============================================================
-- ESP POOL SYSTEM
-- Pre-allocates one set of Drawing objects per player.
-- The render loop ONLY updates .Position / .Visible / .Color —
-- it NEVER calls Drawing.new() or :Remove() per frame.
-- This eliminates the per-frame GC pressure that caused lag.
-- ============================================================

-- Bone pairs for R6 and R15 rigs
local BONES_R6 = {
    {"Head","Torso"},
    {"Torso","Left Arm"}, {"Torso","Right Arm"},
    {"Torso","Left Leg"}, {"Torso","Right Leg"},
}
local BONES_R15 = {
    {"Head","UpperTorso"},
    {"UpperTorso","LowerTorso"},
    {"UpperTorso","LeftUpperArm"},  {"LeftUpperArm","LeftLowerArm"},
    {"UpperTorso","RightUpperArm"}, {"RightUpperArm","RightLowerArm"},
    {"LowerTorso","LeftUpperLeg"},  {"LeftUpperLeg","LeftLowerLeg"},
    {"LowerTorso","RightUpperLeg"}, {"RightUpperLeg","RightLowerLeg"},
}
local MAX_BONES = #BONES_R15  -- pre-create enough lines for the larger rig

-- (ESPPool declared above Settings for forward-reference safety)

local function createESPForPlayer(player)
    if ESPPool[player] then return end  -- already exists

    -- Box (Square)
    local box       = Drawing.new("Square")
    box.Visible     = false
    box.Color       = Color3.fromRGB(255, 50, 50)
    box.Thickness   = 1.5
    box.Filled      = false

    -- Tracer line (bottom of screen → enemy root)
    local tracer    = Drawing.new("Line")
    tracer.Visible  = false
    tracer.Color    = Color3.fromRGB(255, 80, 80)
    tracer.Thickness = 1

    -- Distance label
    local dist      = Drawing.new("Text")
    dist.Visible    = false
    dist.Color      = Color3.fromRGB(255, 230, 80)
    dist.Size       = 13
    dist.Outline    = true
    dist.Center     = true

    -- Pre-create MAX_BONES bone lines
    local bones = {}
    for i = 1, MAX_BONES do
        local bone     = Drawing.new("Line")
        bone.Visible   = false
        bone.Color     = Color3.fromRGB(0, 220, 180)
        bone.Thickness = 1.2
        bones[i] = bone
    end

    ESPPool[player] = {
        box      = box,
        tracer   = tracer,
        distLabel = dist,
        bones    = bones,
    }
end

local function removeESPForPlayer(player)
    local esp = ESPPool[player]
    if not esp then return end
    pcall(function() esp.box:Remove() end)
    pcall(function() esp.tracer:Remove() end)
    pcall(function() esp.distLabel:Remove() end)
    for _, bone in ipairs(esp.bones) do
        pcall(function() bone:Remove() end)
    end
    ESPPool[player] = nil
end

-- Create for all current players on load
for _, player in ipairs(Players:GetPlayers()) do
    if player ~= LocalPlayer then
        createESPForPlayer(player)
    end
end

Players.PlayerAdded:Connect(function(player)
    if player ~= LocalPlayer then
        task.wait(0.5)
        createESPForPlayer(player)
    end
end)

Players.PlayerRemoving:Connect(function(player)
    removeESPForPlayer(player)
    headOriginalSizes[player] = nil
end)

-- ============================================================
-- UTILITY HELPERS
-- ============================================================
local function getScreenCenter()
    return Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
end

local function isVisible(targetChar)
    if not S.VisCheck then return true end
    local head = targetChar:FindFirstChild("Head")
    if not head then return true end
    local parts = Camera:GetPartsObscuringTarget({head.Position}, {LocalPlayer.Character, targetChar})
    return #parts == 0
end

-- Aimbot: cached target (refresh every 0.15 s to avoid iterating every frame)
local cachedTarget      = nil
local lastTargetRefresh = 0

local function getClosestEnemy(now)
    if now - lastTargetRefresh < 0.15 then return cachedTarget end
    lastTargetRefresh = now

    local best     = nil
    local bestDist = math.huge
    local center   = getScreenCenter()

    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end
        local char = player.Character
        if not char then continue end
        local head = char:FindFirstChild("Head")
        if not head then continue end
        if not isVisible(char) then continue end

        local sp, onScreen = Camera:WorldToViewportPoint(head.Position)
        if not onScreen then continue end

        local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
        if d < bestDist then
            bestDist = d
            best     = player
        end
    end

    cachedTarget = best
    return best
end

-- ============================================================
-- WEAPON MODIFIER  (throttled — runs at ~5 FPS)
-- ============================================================
local weaponThrottle = 0

local function applyWeaponMods(now)
    if now - weaponThrottle < 0.2 then return end  -- 5 FPS
    weaponThrottle = now

    pcall(function()
        local char = LocalPlayer.Character
        if not char then return end
        local tool = char:FindFirstChildOfClass("Tool")
        if not tool then return end

        for _, desc in ipairs(tool:GetDescendants()) do
            if desc:IsA("NumberValue") or desc:IsA("DoubleConstrainedValue") or desc:IsA("IntValue") then
                local name = desc.Name:lower()
                if S.NoRecoil   and (name:find("recoil")   or name:find("kick"))     then pcall(function() desc.Value = 0    end) end
                if S.NoSpread   and (name:find("spread")   or name:find("accuracy")) then pcall(function() desc.Value = 0    end) end
                if S.FastReload and (name:find("reload")   or name:find("time"))     then pcall(function() desc.Value = 0.05 end) end
            end
        end
    end)
end

-- ============================================================
-- ESP UPDATE  (throttled — runs at ~24 FPS)
-- ============================================================
local espThrottle = 0

local function updateESP(now)
    if now - espThrottle < 0.042 then return end  -- ~24 FPS
    espThrottle = now

    local anyESP = S.ESP_Box or S.ESP_Skeleton or S.ESP_Line or S.ESP_Distance
    if not anyESP then
        -- Hide everything and return early — don't iterate
        for _, esp in pairs(ESPPool) do
            esp.box.Visible      = false
            esp.tracer.Visible   = false
            esp.distLabel.Visible = false
            for _, bone in ipairs(esp.bones) do bone.Visible = false end
        end
        return
    end

    local vp       = Camera.ViewportSize
    local camPos   = Camera.CFrame.Position
    local bottomCenter = Vector2.new(vp.X / 2, vp.Y)

    for player, esp in pairs(ESPPool) do
        local char = player.Character
        if not char then
            -- Hide all
            esp.box.Visible      = false
            esp.tracer.Visible   = false
            esp.distLabel.Visible = false
            for _, bone in ipairs(esp.bones) do bone.Visible = false end
            continue
        end

        local head = char:FindFirstChild("Head")
        local root = char:FindFirstChild("HumanoidRootPart")

        if not head or not root then
            esp.box.Visible      = false
            esp.tracer.Visible   = false
            esp.distLabel.Visible = false
            for _, bone in ipairs(esp.bones) do bone.Visible = false end
            continue
        end

        -- Single WorldToViewportPoint call per key part, cached locally
        local rootSP, rootOnScreen = Camera:WorldToViewportPoint(root.Position)
        local headSP, headOnScreen = Camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.6, 0))

        if not rootOnScreen then
            esp.box.Visible      = false
            esp.tracer.Visible   = false
            esp.distLabel.Visible = false
            for _, bone in ipairs(esp.bones) do bone.Visible = false end
            continue
        end

        -- ── Box ESP ─────────────────────────────────────────────
        if S.ESP_Box then
            local boxH   = math.abs(rootSP.Y - headSP.Y)
            local boxW   = boxH * 0.55
            esp.box.Visible   = true
            esp.box.Size      = Vector2.new(boxW, boxH)
            esp.box.Position  = Vector2.new(rootSP.X - boxW * 0.5, headSP.Y)
        else
            esp.box.Visible = false
        end

        -- ── Tracer ──────────────────────────────────────────────
        if S.ESP_Line then
            esp.tracer.Visible = true
            esp.tracer.From    = bottomCenter
            esp.tracer.To      = Vector2.new(rootSP.X, rootSP.Y)
        else
            esp.tracer.Visible = false
        end

        -- ── Distance Label ──────────────────────────────────────
        if S.ESP_Distance then
            local d = math.floor((camPos - root.Position).Magnitude)
            esp.distLabel.Visible  = true
            esp.distLabel.Position = Vector2.new(headSP.X, headSP.Y - 16)
            esp.distLabel.Text     = d .. " m"
        else
            esp.distLabel.Visible = false
        end

        -- ── Skeleton ────────────────────────────────────────────
        if S.ESP_Skeleton then
            -- Detect rig type once (R6 vs R15) per frame cheaply
            local isR15  = char:FindFirstChild("UpperTorso") ~= nil
            local BONES  = isR15 and BONES_R15 or BONES_R6
            local boneIdx = 0

            for _, pair in ipairs(BONES) do
                boneIdx = boneIdx + 1
                local bone = esp.bones[boneIdx]
                if not bone then break end

                local partA = char:FindFirstChild(pair[1])
                local partB = char:FindFirstChild(pair[2])
                if partA and partB then
                    local spA, onA = Camera:WorldToViewportPoint(partA.Position)
                    local spB, onB = Camera:WorldToViewportPoint(partB.Position)
                    if onA and onB then
                        bone.Visible = true
                        bone.From    = Vector2.new(spA.X, spA.Y)
                        bone.To      = Vector2.new(spB.X, spB.Y)
                    else
                        bone.Visible = false
                    end
                else
                    bone.Visible = false
                end
            end

            -- Hide unused bone slots
            for i = boneIdx + 1, #esp.bones do
                esp.bones[i].Visible = false
            end
        else
            for _, bone in ipairs(esp.bones) do bone.Visible = false end
        end
    end
end

-- ============================================================
-- MAIN RENDER LOOP  (RenderStepped — 60 FPS budget)
-- Heavy work is throttled inside helpers above.
-- ============================================================
RunService.RenderStepped:Connect(function()
    local now = tick()

    -- ── CFrame Speed Boost ────────────────────────────────────
    if S.Speed then
        pcall(function()
            local char = LocalPlayer.Character
            if not char then return end
            local hum  = char:FindFirstChildOfClass("Humanoid")
            local root = char:FindFirstChild("HumanoidRootPart")
            if hum and root and hum.MoveDirection.Magnitude > 0 then
                root.CFrame = root.CFrame + (hum.MoveDirection * S.SpeedVal)
            end
        end)
    end

    -- ── Jump Boost ────────────────────────────────────────────
    if S.Jump then
        pcall(function()
            local char = LocalPlayer.Character
            if not char then return end
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum then
                hum.UseJumpPower = true
                hum.JumpPower    = S.JumpVal
            end
        end)
    end

    -- ── Auto Strafe ───────────────────────────────────────────
    if S.AutoStrafe then
        pcall(function()
            local char = LocalPlayer.Character
            if not char then return end
            local hum  = char:FindFirstChildOfClass("Humanoid")
            local root = char:FindFirstChild("HumanoidRootPart")
            if hum and root and hum.MoveDirection.Magnitude > 0 then
                local v = root.AssemblyLinearVelocity
                root.AssemblyLinearVelocity = Vector3.new(v.X * 1.01, v.Y, v.Z * 1.01)
            end
        end)
    end

    -- ── ESP (throttled to ~24 FPS inside) ─────────────────────
    updateESP(now)

    -- ── Aimbot ────────────────────────────────────────────────
    if S.Aimbot then
        local target = getClosestEnemy(now)
        if target and target.Character then
            local head = target.Character:FindFirstChild("Head")
            if head then
                local targetCF = CFrame.new(Camera.CFrame.Position, head.Position)
                local alpha    = 1 / S.AimbotSmooth
                Camera.CFrame  = Camera.CFrame:Lerp(targetCF, alpha)
            end
        end
    end

    -- ── TriggerBot ────────────────────────────────────────────
    if S.TriggerBot then
        pcall(function()
            local center  = getScreenCenter()
            local ray     = Camera:ScreenPointToRay(center.X, center.Y)
            local params  = RaycastParams.new()
            params.FilterDescendantsInstances = {LocalPlayer.Character}
            params.FilterType = Enum.RaycastFilterType.Exclude

            local result = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
            if result and result.Instance then
                local hitChar   = result.Instance:FindFirstAncestorOfClass("Model")
                local hitPlayer = hitChar and Players:GetPlayerFromCharacter(hitChar)
                if hitPlayer and hitPlayer ~= LocalPlayer then
                    local char = LocalPlayer.Character
                    if char then
                        local tool = char:FindFirstChildOfClass("Tool")
                        if tool then pcall(function() tool:Activate() end) end
                    end
                end
            end
        end)
    end

    -- ── Weapon Mods (throttled to ~5 FPS inside) ──────────────
    if S.NoRecoil or S.NoSpread or S.FastReload then
        applyWeaponMods(now)
    end
end)

-- ============================================================
-- CLEANUP ON UNLOAD
-- ============================================================
-- (Optional: call this to clean up if you re-execute)
local function cleanup()
    for _, player in ipairs(Players:GetPlayers()) do
        removeESPForPlayer(player)
        headOriginalSizes[player] = nil
    end
end

-- ============================================================
-- LOAD NOTIFICATION
-- ============================================================
Rayfield:Notify({
    Title    = "🎯 Amethyst Sniper Arena",
    Content  = "Mobile v3 loaded! FPS optimised — minimal lag.",
    Duration = 5,
    Image    = 4483362458,
})
