local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local GetPlayerData = game.ReplicatedStorage:FindFirstChild("GetPlayerData", true)
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer
local GameplayEvents = ReplicatedStorage.Remotes.Gameplay
local AutoNotifyEnabled = false
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local SupportedGameID = 142823291
if game.PlaceId ~= SupportedGameID then
 LocalPlayer:Kick("Game Not Supported\n\nSupported Games:\nMurder Mystery 2")
end
local state = {
 roles = {},
 murder = nil,
 sheriff = nil,
 hero = false,
 gunDrop = nil,
 autoGetGunDropEnabled = false,
 murdererNearDistance = 15,
 roleCallbacks = {}
}
local predictionState = {
 pingEnabled = false,
 pingValue = 50
}
local ESP = {
    Text      = {},
    Box       = {},
    Tracer    = {},
    Highlight = {},
}
local espActivePlayers = {}
local espTextOn, espBoxOn, espTracerOn, espHighlightOn = false, false, false, false
local gunDropESP = { tracer = nil, label = nil, pulse = 0 }
local gunDropESPEnabled = false
local function espRoleColor(player)
    if player.Name == state.murder then
        return "Murderer", Color3.fromRGB(255, 0, 0)
    elseif player.Name == state.sheriff then
        if state.hero then
            return "Hero",    Color3.fromRGB(255, 215, 0)
        else
            return "Sheriff", Color3.fromRGB(0, 100, 255)
        end
    else
        return "Innocent", Color3.fromRGB(0, 200, 0)
    end
end
local function highlightRoleColors(player)
    if player.Name == state.murder then
        return Color3.fromRGB(255, 40, 40), Color3.fromRGB(255, 0, 0)
    elseif player.Name == state.sheriff then
        if state.hero then
            return Color3.fromRGB(255, 200, 0),  Color3.fromRGB(255, 215, 0)
        else
            return Color3.fromRGB( 20, 110, 255), Color3.fromRGB(  0,  90, 255)
        end
    else
        return Color3.fromRGB(0, 190, 0), Color3.fromRGB(60, 255, 60)
    end
end
local function espRoot(player)
    return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
end
local function addTextESP(player)
    if ESP.Text[player.Name] then return end
    local d = Drawing.new("Text")
    d.Outline = true
    d.OutlineColor = Color3.fromRGB(255, 255, 255)
    d.Size = 16; d.Font = 3; d.Center = true; d.Visible = false
    ESP.Text[player.Name] = d
    espActivePlayers[player.Name] = player
end
local function removeTextESP(player)
    local d = ESP.Text[player.Name]; if not d then return end
    d:Remove(); ESP.Text[player.Name] = nil
    if not ESP.Box[player.Name] and not ESP.Tracer[player.Name] and not ESP.Highlight[player.Name] then
        espActivePlayers[player.Name] = nil
    end
end
local function addBoxESP(player)
    if ESP.Box[player.Name] then return end
    local lines = {}
    for i = 1, 8 do
        local l = Drawing.new("Line")
        l.Thickness = 2; l.Transparency = 1; l.Visible = false
        lines[i] = l
    end
    ESP.Box[player.Name] = { lines = lines }
    espActivePlayers[player.Name] = player
end
local function removeBoxESP(player)
    local e = ESP.Box[player.Name]; if not e then return end
    for _, l in ipairs(e.lines) do l:Remove() end
    ESP.Box[player.Name] = nil
    if not ESP.Text[player.Name] and not ESP.Tracer[player.Name] and not ESP.Highlight[player.Name] then
        espActivePlayers[player.Name] = nil
    end
end
local function addTracerESP(player)
    if ESP.Tracer[player.Name] then return end
    local d = Drawing.new("Line")
    d.Thickness = 2; d.Transparency = 1; d.Visible = false
    ESP.Tracer[player.Name] = d
    espActivePlayers[player.Name] = player
end
local function removeTracerESP(player)
    local d = ESP.Tracer[player.Name]; if not d then return end
    d:Remove(); ESP.Tracer[player.Name] = nil
    if not ESP.Text[player.Name] and not ESP.Box[player.Name] and not ESP.Highlight[player.Name] then
        espActivePlayers[player.Name] = nil
    end
end
local function addHighlightESP(player)
    if ESP.Highlight[player.Name] then return end
    local folder = Instance.new("Folder")
    folder.Name  = "HL_" .. player.Name
    folder.Parent = CoreGui
    local hl = Instance.new("Highlight")
    hl.DepthMode         = Enum.HighlightDepthMode.AlwaysOnTop
    hl.FillTransparency  = 0.42
    hl.OutlineTransparency = 0.00
    hl.Parent            = folder
    if player.Character then hl.Adornee = player.Character end
    local respawnConn = player.CharacterAdded:Connect(function(char)
        task.wait(0.1); hl.Adornee = char
    end)
    ESP.Highlight[player.Name] = { folder = folder, hl = hl, respawnConn = respawnConn }
    espActivePlayers[player.Name] = player
end
local function removeHighlightESP(player)
    local e = ESP.Highlight[player.Name]; if not e then return end
    e.respawnConn:Disconnect()
    e.folder:Destroy()
    ESP.Highlight[player.Name] = nil
    if not ESP.Text[player.Name] and not ESP.Box[player.Name] and not ESP.Tracer[player.Name] then
        espActivePlayers[player.Name] = nil
    end
end
local function removeAllESP(player)
    removeTextESP(player); removeBoxESP(player)
    removeTracerESP(player); removeHighlightESP(player)
    espActivePlayers[player.Name] = nil
end
local function startGunDropESP()
    if gunDropESP.tracer then return end
    local t = Drawing.new("Line")
    t.Thickness = 2; t.Transparency = 1
    t.Color = Color3.fromRGB(255, 215, 0); t.Visible = false
    local l = Drawing.new("Text")
    l.Size = 14; l.Font = 3; l.Center = true; l.Outline = true
    l.OutlineColor = Color3.fromRGB(0, 0, 0)
    l.Color = Color3.fromRGB(255, 215, 0); l.Visible = false
    gunDropESP.tracer = t; gunDropESP.label = l
end
local function stopGunDropESP()
    if gunDropESP.tracer then gunDropESP.tracer:Remove(); gunDropESP.tracer = nil end
    if gunDropESP.label  then gunDropESP.label:Remove();  gunDropESP.label  = nil end
end
-- Only write a Drawing/Highlight property when the value actually changed.
-- Every write is a call into the executor, so skipping unchanged ones is what removes the lag.
local espLast = setmetatable({}, { __mode = "k" })
local function put(obj, key, value)
    local c = espLast[obj]
    if not c then c = {}; espLast[obj] = c end
    if c[key] ~= value then
        c[key] = value
        obj[key] = value
    end
end

-- whole pixels: sub-pixel jitter is invisible but forced a redraw every frame
local function px(v)
    return math.floor(v + 0.5)
end

local BOX_TOP     = Vector3.new(0,  2.8, 0)
local BOX_BOTTOM  = Vector3.new(0, -3.0, 0)
local LABEL_RISE  = Vector3.new(0,  6.5, 0)

local function setBoxVisible(box, on)
    for i = 1, 8 do put(box.lines[i], "Visible", on) end
end

local function seg(line, a, b, color)
    put(line, "From", a)
    put(line, "To", b)
    put(line, "Color", color)
    put(line, "Visible", true)
end

local function updateBox(box, cam, rp, color)
    local top = cam:WorldToViewportPoint(rp + BOX_TOP)
    local bot = cam:WorldToViewportPoint(rp + BOX_BOTTOM)
    if top.Z <= 0 or bot.Z <= 0 then
        setBoxVisible(box, false)
        return
    end
    local h  = px(bot.Y - top.Y)
    local w  = px(h * 0.6)
    local cx = px((top.X + bot.X) * 0.5)
    local x1, x2 = cx - px(w * 0.5), cx + px(w * 0.5)
    local y1, y2 = px(top.Y), px(bot.Y)
    local cw, ch = px(w * 0.25), px(h * 0.25)
    local tl, tr = Vector2.new(x1, y1), Vector2.new(x2, y1)
    local bl, br = Vector2.new(x1, y2), Vector2.new(x2, y2)
    local ln = box.lines
    seg(ln[1], tl, tl + Vector2.new( cw,  0), color)
    seg(ln[2], tl, tl + Vector2.new(  0, ch), color)
    seg(ln[3], tr, tr + Vector2.new(-cw,  0), color)
    seg(ln[4], tr, tr + Vector2.new(  0, ch), color)
    seg(ln[5], br, br + Vector2.new(-cw,  0), color)
    seg(ln[6], br, br + Vector2.new(  0,-ch), color)
    seg(ln[7], bl, bl + Vector2.new( cw,  0), color)
    seg(ln[8], bl, bl + Vector2.new(  0,-ch), color)
end

-- Where the tracer should end so it always points at the player.
-- On screen: the player's body. Off screen or behind you: the screen edge in their direction.
local function tracerEnd(cam, vp, fx, fy, worldPos)
    local sp = cam:WorldToViewportPoint(worldPos)
    local x, y = sp.X, sp.Y
    local behind = sp.Z <= 0
    if behind then
        -- projection is mirrored for points behind the camera
        x, y = vp.X - x, vp.Y - y
    end
    if not behind and x >= 0 and x <= vp.X and y >= 0 and y <= vp.Y then
        return px(x), px(y)
    end
    local dx, dy = x - fx, y - fy
    if dx == 0 and dy == 0 then dy = -1 end
    local t = math.huge
    if dx > 0 then t = math.min(t, (vp.X - fx) / dx) elseif dx < 0 then t = math.min(t, -fx / dx) end
    if dy > 0 then t = math.min(t, (vp.Y - fy) / dy) elseif dy < 0 then t = math.min(t, -fy / dy) end
    return px(fx + dx * t), px(fy + dy * t)
end

-- Runs right after the camera moves each frame, so the drawings never trail behind your view.
local ESP_BIND = "MM2_ESP_Update"
pcall(function() RunService:UnbindFromRenderStep(ESP_BIND) end)
RunService:BindToRenderStep(ESP_BIND, Enum.RenderPriority.Camera.Value + 1, function()
    local cam    = workspace.CurrentCamera
    local camPos = cam.CFrame.Position
    local vp     = cam.ViewportSize
    local fx, fy = px(vp.X * 0.5), px(vp.Y)
    local bottomCenter = Vector2.new(fx, fy)

    for name, player in pairs(espActivePlayers) do
        local td, tb = ESP.Text[name], ESP.Box[name]
        local tt, th = ESP.Tracer[name], ESP.Highlight[name]
        local root = espRoot(player)

        if not root then
            if td then put(td, "Visible", false) end
            if tb then setBoxVisible(tb, false) end
            if tt then put(tt, "Visible", false) end
            if th then put(th.hl, "Enabled", false) end
        else
            local rp = root.Position
            local role, color = espRoleColor(player)

            if td then
                local d = math.floor((rp - camPos).Magnitude)
                local sp, onScr = cam:WorldToViewportPoint(rp + LABEL_RISE)
                local scaled = d / 20
                put(td, "Size", scaled >= 17 and 3 or math.floor(math.clamp(20 - scaled, 8, 20)))
                put(td, "Color", color)
                put(td, "Position", Vector2.new(px(sp.X), px(sp.Y)))
                -- rebuild the string only when the distance or role changed
                local c = espLast[td]
                if not c or c.dist ~= d or c.role ~= role then
                    put(td, "Text", string.format("%s [%s] %d", player.Name, role, d))
                    c = espLast[td]
                    c.dist, c.role = d, role
                end
                put(td, "Visible", onScr)
            end

            if tt then
                local ex, ey = tracerEnd(cam, vp, fx, fy, rp)
                put(tt, "Color", color)
                put(tt, "From", bottomCenter)
                put(tt, "To", Vector2.new(ex, ey))
                put(tt, "Visible", true)
            end

            if tb then
                updateBox(tb, cam, rp, color)
            end

            if th then
                -- colors only change when the role changes
                if th.role ~= role then
                    th.role = role
                    local fillCol, outlineCol = highlightRoleColors(player)
                    put(th.hl, "FillColor", fillCol)
                    put(th.hl, "OutlineColor", outlineCol)
                end
                put(th.hl, "Enabled", true)
            end
        end
    end

    if gunDropESPEnabled and gunDropESP.tracer then
        local gd = state.gunDrop
        local gdPos
        if gd and gd.Parent then
            if gd:IsA("BasePart") then
                gdPos = gd.Position
            elseif gd:IsA("Model") then
                local p = gd:FindFirstChildWhichIsA("BasePart")
                if p then gdPos = p.Position end
            end
        end
        local gdt, gdl = gunDropESP.tracer, gunDropESP.label
        if gdPos then
            local lp, onScr = cam:WorldToViewportPoint(gdPos + Vector3.new(0, 3, 0))
            local ex, ey = tracerEnd(cam, vp, fx, fy, gdPos)
            gunDropESP.pulse = (gunDropESP.pulse + 0.05) % (math.pi * 2)
            local t = (math.sin(gunDropESP.pulse) + 1) * 0.5
            local pc = Color3.fromRGB(255, math.floor(215 + t * 40), math.floor(t * 180))
            put(gdt, "Color", pc)
            put(gdt, "From", bottomCenter)
            put(gdt, "To", Vector2.new(ex, ey))
            put(gdt, "Visible", true)
            put(gdl, "Color", pc)
            put(gdl, "Position", Vector2.new(px(lp.X), px(lp.Y)))
            put(gdl, "Text", string.format("GUN DROP [%d studs]", math.floor((gdPos - camPos).Magnitude)))
            put(gdl, "Visible", onScr)
        else
            put(gdt, "Visible", false)
            put(gdl, "Visible", false)
        end
    end
end)
Players.PlayerRemoving:Connect(function(p) removeAllESP(p) end)
local R = {}
local localRole = "Innocent"
local gunPickupDebounce = {}
local pendingHeroUntil  = {}
local PerkDefs = {}
pcall(function()
    local m = require(ReplicatedStorage.Database.Sync.Perks)
    if type(m) == "table" then PerkDefs = m end
end)
local function resolvePerkName(perkKey)
    if not perkKey or perkKey == "" then return nil end
    if PerkDefs[perkKey] and PerkDefs[perkKey].Name then
        return PerkDefs[perkKey].Name
    end
    for _, def in pairs(PerkDefs) do
        if def.Name == perkKey then return def.Name end
    end
    return perkKey
end
local GetPlayerDataRemote = ReplicatedStorage:FindFirstChild("GetPlayerData", true)
local function zK()
 if GetPlayerDataRemote then
 local ok, freshR = pcall(function()
 return GetPlayerDataRemote:InvokeServer()
 end)
 if ok and type(freshR) == "table" then
 local now = tick()
 if type(pendingHeroUntil) == "table" then
 for name, expiry in pairs(pendingHeroUntil) do
 if now < expiry then
 if freshR[name] then freshR[name].Role = "Hero" end
 else
 pendingHeroUntil[name] = nil
 end
 end
 end
 R = freshR
 end
 end
 if type(R) ~= "table" then R = {} end
 localRole = (R[LocalPlayer.Name] and R[LocalPlayer.Name].Role) or "Innocent"
 state.murder = nil
 state.sheriff = nil
 state.hero = false
 for playerName, playerData in pairs(R) do
 if not playerData.Died and not playerData.Killed then
 local plr = Players:FindFirstChild(playerName)
 if plr and plr.Character then
 if playerData.Role == "Murderer" then
 state.murder = playerName
 elseif playerData.Role == "Sheriff" then
 state.sheriff = playerName
 state.hero = false
 elseif playerData.Role == "Hero" then
 state.sheriff = playerName
 state.hero = true
 else
 local foundGun = false
 for _, item in pairs(plr.Character:GetChildren()) do
 if item.Name == "Gun" and item:IsA("Tool") then
 state.sheriff = playerName
 state.hero = true
 foundGun = true
 if playerName == LocalPlayer.Name then localRole = "Hero" end
 break
 end
 end
 if not foundGun then
 local bp = plr:FindFirstChild("Backpack")
 if bp then
 for _, item in pairs(bp:GetChildren()) do
 if item.Name == "Gun" and item:IsA("Tool") then
 state.sheriff = playerName
 state.hero = true
 if playerName == LocalPlayer.Name then localRole = "Hero" end
 break
 end
 end
 end
 end
 end
 end
 end
 end
end
GameplayEvents.Fade.OnClientEvent:Connect(function(fadeData)
 if type(fadeData) ~= "table" then return end
 R = fadeData
 if type(R) ~= "table" then R = {} end
 localRole = (R[LocalPlayer.Name] and R[LocalPlayer.Name].Role) or "Innocent"
 state.murder = nil
 state.sheriff = nil
 state.hero = false
 for playerName, playerData in pairs(R) do
 if not playerData.Died and not playerData.Killed then
 if playerData.Role == "Murderer" then
 local plr = Players:FindFirstChild(playerName)
 if plr and plr.Character then state.murder = playerName end
 elseif playerData.Role == "Sheriff" then
 local plr = Players:FindFirstChild(playerName)
 if plr and plr.Character then
 state.sheriff = playerName
 state.hero = false
 end
 elseif playerData.Role == "Hero" then
 local plr = Players:FindFirstChild(playerName)
 if plr and plr.Character then
 state.sheriff = playerName
 state.hero = true
 end
 end
 end
 end
 for _, cb in pairs(state.roleCallbacks or {}) do
 task.spawn(cb)
 end
end)
local UpdatePlayerData = ReplicatedStorage:FindFirstChild("UpdatePlayerData") or
 ReplicatedStorage:FindFirstChild("UpdatePlayerData", true)
if UpdatePlayerData then
 UpdatePlayerData.OnClientEvent:Connect(zK)
end
task.spawn(function()
 task.wait(0.5)
 zK()
 if state.murder or state.sheriff then
 for _, cb in pairs(state.roleCallbacks or {}) do
 task.spawn(cb)
 end
 end
end)
workspace.ChildRemoved:Connect(function(child)
 if child.Name == "GunDrop" then
 task.spawn(function()
 task.wait()
 zK()
 end)
 end
end)
GameplayEvents.RoundEndFade.OnClientEvent:Connect(function()
 if type(R) == "table" then
 for _, playerData in pairs(R) do
 playerData.Died = true
 playerData.Killed = true
 end
 end
 state.murder = nil
 state.sheriff = nil
 state.hero = false
 gunPickupDebounce = {}
 pendingHeroUntil  = {}
end)
workspace.DescendantAdded:Connect(function(descendant)
 if descendant.Name == "GunDrop" then
 state.gunDrop = descendant
 end
end)
workspace.DescendantRemoving:Connect(function(descendant)
    if descendant.Name == "GunDrop" then
        state.gunDrop = nil
    end
end)
local function promoteToHero(player)
    local now = tick()
    if gunPickupDebounce[player.Name] and (now - gunPickupDebounce[player.Name]) < 3 then
        return
    end
    gunPickupDebounce[player.Name] = now
    state.sheriff = player.Name
    state.hero    = true
    if player.Name == LocalPlayer.Name then
        localRole = "Hero"
    end
    if not R[player.Name] then
        R[player.Name] = { Role = "Hero", Died = false, Killed = false }
    else
        R[player.Name].Role = "Hero"
    end
    pendingHeroUntil[player.Name] = now + 2
    pcall(function()
        Fluent:Notify({
            Title = "🔫 Gun Grabbed!",
            Content = player.Name .. " picked up the gun → now Hero!",
            Duration = 5
        })
    end)
end
local function watchPlayerForGunPickup(player)
    local watchedContainers = {}
    local function onGunAdded(child)
        if child.Name == "Gun" and child:IsA("Tool") then
            local pd   = R[player.Name]
            local role = pd and pd.Role or "Innocent"
            if role ~= "Murderer" and role ~= "Sheriff" and role ~= "Hero" then
                promoteToHero(player)
            end
        end
    end
    local function onGunRemoved(child)
        if child.Name ~= "Gun" or not child:IsA("Tool") then return end
        if player.Name ~= state.sheriff then return end
        task.spawn(function()
            task.wait(0.14)
            local bp = player:FindFirstChild("Backpack")
            local stillHasGun = false
            local char2 = player.Character
            if char2 then
                for _, item in ipairs(char2:GetChildren()) do
                    if item.Name == "Gun" and item:IsA("Tool") then stillHasGun = true; break end
                end
            end
            if not stillHasGun and bp then
                for _, item in ipairs(bp:GetChildren()) do
                    if item.Name == "Gun" and item:IsA("Tool") then stillHasGun = true; break end
                end
            end
            if not stillHasGun then
                local sheriffRole = state.hero and "Hero" or "Sheriff"
                local who = state.sheriff or player.Name
                pcall(function()
                    Fluent:Notify({
                        Title = "⚠️ Gun Dropped!",
                        Content = who .. " (" .. sheriffRole .. ") dropped the gun!",
                        Duration = 6,
                    })
                end)
                if state.sheriff == player.Name then
                    state.sheriff = nil
                    state.hero    = false
                    if R[player.Name] then R[player.Name].Role = "Innocent" end
                end
            end
        end)
    end
    local function watchContainer(container)
        if not container then return end
        if watchedContainers[container] then return end
        watchedContainers[container] = true
        container.ChildAdded:Connect(onGunAdded)
        container.ChildRemoved:Connect(onGunRemoved)
    end
    local bp = player:FindFirstChild("Backpack")
    if bp then
        watchContainer(bp)
    else
        task.spawn(function()
            bp = player:WaitForChild("Backpack", 10)
            watchContainer(bp)
        end)
    end
    local function hookCharacter(char)
        if not char then return end
        watchContainer(char)
        task.spawn(function()
            task.wait(0.15)
            local newBp = player:FindFirstChild("Backpack")
            if newBp then watchContainer(newBp) end
        end)
    end
    if player.Character then hookCharacter(player.Character) end
    player.CharacterAdded:Connect(hookCharacter)
end
for _, player in ipairs(Players:GetPlayers()) do
 if player ~= LocalPlayer then
 watchPlayerForGunPickup(player)
 end
end
Players.PlayerAdded:Connect(function(player)
 if espTextOn then addTextESP(player) end
 if espBoxOn then addBoxESP(player) end
 if espTracerOn then addTracerESP(player) end
 if espHighlightOn then addHighlightESP(player) end
 watchPlayerForGunPickup(player)
end)
workspace.DescendantRemoving:Connect(function(descendant)
    if descendant.Name ~= "GunDrop" then return end
    task.spawn(function()
        task.wait(0.07)
        for _, scanPlayer in ipairs(Players:GetPlayers()) do
            if scanPlayer ~= LocalPlayer then
                local pd   = R[scanPlayer.Name]
                local role = pd and pd.Role or "Innocent"
                if role ~= "Murderer" and role ~= "Sheriff" and role ~= "Hero" then
                    local char2  = scanPlayer.Character
                    local bp2    = scanPlayer:FindFirstChild("Backpack")
                    local hasGun = false
                    if char2 then
                        for _, item in ipairs(char2:GetChildren()) do
                            if item.Name == "Gun" and item:IsA("Tool") then hasGun = true; break end
                        end
                    end
                    if not hasGun and bp2 then
                        for _, item in ipairs(bp2:GetChildren()) do
                            if item.Name == "Gun" and item:IsA("Tool") then hasGun = true; break end
                        end
                    end
                    if hasGun then promoteToHero(scanPlayer) end
                end
            end
        end
    end)
end)
local function GetMurderer()
 for _, player in ipairs(Players:GetPlayers()) do
 if player.Name == state.murder then
 return player
 end
 end
 return nil
end
local deathWatchers = {}
local function hookPlayerDeath(player)
    local function attachDiedHook(char)
        if not char then return end
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not hum then
            task.spawn(function()
                hum = char:WaitForChild("Humanoid", 5)
                if not hum then return end
                hum.Died:Connect(function()
                    local roleName
                    if player.Name == state.murder then
                        roleName = "Murderer"
                    elseif player.Name == state.sheriff then
                        roleName = state.hero and "Hero" or "Sheriff"
                    end
                    if roleName then
                        if R[player.Name] then R[player.Name].Died = true end
                        if player.Name == state.murder then
                            state.murder = nil
                        elseif player.Name == state.sheriff then
                            state.sheriff = nil
                            state.hero    = false
                        end
                        pcall(function()
                            local icon = roleName == "Murderer" and "🔪" or roleName == "Hero" and "🦸" or "🔫"
                            Fluent:Notify({
                                Title   = icon .. " " .. roleName .. " Eliminated!",
                                Content = player.Name .. " (" .. roleName .. ") has been killed.",
                                Duration = 7,
                            })
                        end)
                    end
                end)
            end)
            return
        end
        hum.Died:Connect(function()
            local roleName
            if player.Name == state.murder then
                roleName = "Murderer"
            elseif player.Name == state.sheriff then
                roleName = state.hero and "Hero" or "Sheriff"
            end
            if roleName then
                if R[player.Name] then R[player.Name].Died = true end
                if player.Name == state.murder then
                    state.murder = nil
                elseif player.Name == state.sheriff then
                    state.sheriff = nil
                    state.hero    = false
                end
                pcall(function()
                    local icon = roleName == "Murderer" and "🔪" or roleName == "Hero" and "🦸" or "🔫"
                    Fluent:Notify({
                        Title   = icon .. " " .. roleName .. " Eliminated!",
                        Content = player.Name .. " (" .. roleName .. ") has been killed.",
                        Duration = 7,
                    })
                end)
            end
        end)
    end
    if player.Character then attachDiedHook(player.Character) end
    local conn = player.CharacterAdded:Connect(function(char)
        task.wait(0.05)
        attachDiedHook(char)
    end)
    deathWatchers[player.Name] = conn
end
for _, p in ipairs(Players:GetPlayers()) do
    if p ~= LocalPlayer then hookPlayerDeath(p) end
end
Players.PlayerAdded:Connect(function(p)
    if p ~= LocalPlayer then hookPlayerDeath(p) end
end)
Players.PlayerRemoving:Connect(function(p)
    local c = deathWatchers[p.Name]
    if c then c:Disconnect(); deathWatchers[p.Name] = nil end
end)
GameplayEvents.RoundEndFade.OnClientEvent:Connect(function()
end)
local CurrentTarget     = nil
local AutoCoin          = false
local AutoCoinOperator  = false
local CoinFound         = false
local TweenSpeed        = 0.08
local autoCoinPart = Instance.new("Part")
autoCoinPart.Name         = "AutoCoinPart"
autoCoinPart.Color        = Color3.new(0, 0, 0)
autoCoinPart.Material     = Enum.Material.Plastic
autoCoinPart.Transparency = 1
autoCoinPart.Position     = Vector3.new(0, 10000, 0)
autoCoinPart.Size         = Vector3.new(1, 0.5, 1)
autoCoinPart.CastShadow   = false
autoCoinPart.Anchored     = true
autoCoinPart.CanCollide   = false
autoCoinPart.Parent       = workspace
local liveCoinCache = {}
local function isCoinPart(inst)
    return inst:IsA("BasePart") and
           (inst.Name == "Coin_Server" or inst.Name == "SnowToken")
end
for _, v in ipairs(workspace:GetDescendants()) do
    if isCoinPart(v) then liveCoinCache[v] = true end
end
workspace.DescendantAdded:Connect(function(v)
    if isCoinPart(v) then liveCoinCache[v] = true end
end)
workspace.DescendantRemoving:Connect(function(v)
    liveCoinCache[v] = nil
end)
local function findNearestCoin(rootPos)
    local best, bestDist = nil, math.huge
    for coin in pairs(liveCoinCache) do
        if coin and coin.Parent then
            local d = (rootPos - coin.Position).Magnitude
            if d < bestDist then best = coin; bestDist = d end
        else
            liveCoinCache[coin] = nil
        end
    end
    return best
end
task.spawn(function()
    while true do
        task.wait(0.05)
        if not AutoCoin then
            local character = LocalPlayer.Character
            if character then
                local humanoid = character:FindFirstChildOfClass("Humanoid")
                for _, part in ipairs(character:GetChildren()) do
                    if part:IsA("BasePart") and (part.Name == "Head" or part.Name:match("Torso")) then
                        for _, child in ipairs(part:GetChildren()) do
                            if child.Name == "Auto Farm Gyro" or child.Name == "Auto Farm Velocity" then
                                child:Destroy()
                            end
                        end
                    end
                end
                if humanoid then humanoid.PlatformStand = false end
            end
            CoinFound = false
            AutoCoinOperator = false
        elseif not AutoCoinOperator then
        local character = LocalPlayer.Character
        local root     = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if character and root and humanoid then
        AutoCoinOperator = true
        autoCoinPart.CFrame = root.CFrame
        local coin = findNearestCoin(root.Position)
        if coin then
            CoinFound = true
            local gyroCF = root.CFrame * CFrame.Angles(math.rad(90), 0, math.rad(90))
            for _, part in ipairs(character:GetChildren()) do
                if part:IsA("BasePart") and (part.Name == "Head" or part.Name:match("Torso")) then
                    if not part:FindFirstChild("Auto Farm Gyro") then
                        local bg = Instance.new("BodyGyro")
                        bg.Name = "Auto Farm Gyro"; bg.P = 90000
                        bg.MaxTorque = Vector3.new(9e9,9e9,9e9); bg.CFrame = gyroCF; bg.Parent = part
                    end
                    if not part:FindFirstChild("Auto Farm Velocity") then
                        local bv = Instance.new("BodyVelocity")
                        bv.Name = "Auto Farm Velocity"
                        bv.Velocity  = (coin.Position - root.Position).Unit * 50
                        bv.MaxForce  = Vector3.new(9e9,9e9,9e9); bv.Parent = part
                    end
                end
            end
            humanoid.PlatformStand = true
            local dist = (root.Position - coin.Position).Magnitude
            TweenSpeed = dist >= 80 and 4 or math.max(dist / 23, 0.05)
            local tweenInfo = TweenInfo.new(TweenSpeed, Enum.EasingStyle.Linear)
            local tween = game:GetService("TweenService"):Create(
                autoCoinPart, tweenInfo, { CFrame = coin.CFrame }
            )
            tween:Play()
            local elapsed = 0
            while elapsed < TweenSpeed do
                task.wait(0.05)
                elapsed = elapsed + 0.05
                if root and root.Parent then
                    root.CFrame = autoCoinPart.CFrame
                    humanoid.PlatformStand = true
                end
            end
            liveCoinCache[coin] = nil
            TweenSpeed = 0.08
            CurrentTarget = nil
            CoinFound = false
        end
        AutoCoinOperator = false
        end
    end
    end
end)
local SilentAimGuiV2 = Instance.new("ScreenGui")
local SilentAimButtonV2 = Instance.new("ImageButton")
SilentAimGuiV2.Parent = game.CoreGui
SilentAimButtonV2.Parent = SilentAimGuiV2
SilentAimButtonV2.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
SilentAimButtonV2.BackgroundTransparency = 0.3
SilentAimButtonV2.BorderColor3 = Color3.fromRGB(255, 100, 0)
SilentAimButtonV2.BorderSizePixel = 2
SilentAimButtonV2.Position = UDim2.new(0.897, 0, 0.3)
SilentAimButtonV2.Size = UDim2.new(0.1, 0, 0.2)
SilentAimButtonV2.Image = "rbxassetid://11162755592"
SilentAimButtonV2.Draggable = true
SilentAimButtonV2.Visible = false
local UIStroke = Instance.new("UIStroke", SilentAimButtonV2)
UIStroke.Color = Color3.fromRGB(255, 100, 0)
UIStroke.Thickness = 2
UIStroke.Transparency = 0.5
local _ping    = 0.060
local _pingRaw = 0.060
task.spawn(function()
    while true do
        task.wait(0.25)
        pcall(function()
            local stats = game:GetService("Stats")
            local raw   = stats.Network.ServerStatsItem["Data Ping"]:GetValue()
            _pingRaw = math.clamp(raw, 5, 600) / 1000
            _ping = _ping * 0.65 + _pingRaw * 0.35
        end)
    end
end)
local function getPing()
    if predictionState.pingEnabled then
        return math.clamp(predictionState.pingValue, 5, 500) / 1000
    end
    return _ping
end
local KQ_P, KQ_V = 0.02, 2.00
local KR_P, KR_V = 0.10, 0.60
local function kNew(p, v)
    return { p=p, v=v, pp=1, pv=0, vv=1 }
end
local function kStep(k, mp, mv, dt)
    if dt <= 0 then return end
    local pp  = k.p + k.v*dt
    local vp  = k.v
    local PPp = k.pp + dt*(2*k.pv + dt*k.vv) + KQ_P
    local PVp = k.pv + dt*k.vv
    local VVp = k.vv + KQ_V
    local yp = mp - pp;  local yv = mv - vp
    local Spp = PPp + KR_P;  local Spv = PVp;  local Svv = VVp + KR_V
    local det = Spp*Svv - Spv*Spv
    if math.abs(det) < 1e-10 then
        k.p, k.v = pp, vp
        k.pp, k.pv, k.vv = PPp, PVp, VVp
        return
    end
    local K11 = (PPp*Svv - PVp*Spv)/det;  local K12 = (-PPp*Spv + PVp*Spp)/det
    local K21 = (PVp*Svv - VVp*Spv)/det;  local K22 = (-PVp*Spv + VVp*Spp)/det
    k.p = pp + K11*yp + K12*yv
    k.v = vp + K21*yp + K22*yv
    local n1 = (1-K11)*PVp + (-K12)*VVp
    local n2 = (-K21)*PPp + (1-K22)*PVp
    k.pp = (1-K11)*PPp + (-K12)*PVp
    k.pv = (n1+n2)*0.5
    k.vv = (-K21)*PVp + (1-K22)*VVp
end
local pTrackers = {}
local function getTracker(player)
    if pTrackers[player] then return pTrackers[player] end
    local char = player.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local pos  = root and root.Position or Vector3.new()
    local vel  = root and root.AssemblyLinearVelocity or Vector3.new()
    pTrackers[player] = {
        kx = kNew(pos.X, vel.X),
        ky = kNew(pos.Y, vel.Y),
        kz = kNew(pos.Z, vel.Z),
        lastT       = tick(),
        accel       = Vector3.new(),
        lastVel     = vel,
        velHistory  = {},
        posHistory  = {},
        jumpState   = "none",
        jumpStartVelY = 0,
        jumpStartT    = 0,
        jumpStartY    = 0,
        surfaceY      = pos.Y,
        surfaceT      = tick(),
        stableYFrames = 0,
    }
    return pTrackers[player]
end
local function phantomUpdate(player)
    local char = player.Character; if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart"); if not root then return end
    local t    = getTracker(player)
    local now  = tick()
    local dt   = now - t.lastT
    if dt <= 0 or dt > 0.5 then t.lastT = now; return end
    local pos    = root.Position
    local vel    = root.AssemblyLinearVelocity
    local rawVelY = vel.Y
    kStep(t.kx, pos.X, vel.X, dt)
    kStep(t.ky, pos.Y, vel.Y, dt)
    kStep(t.kz, pos.Z, vel.Z, dt)
    local rawAccel = (vel - t.lastVel) / dt
    if rawAccel.Magnitude > 250 then rawAccel = rawAccel.Unit * 250 end
    local alpha = math.clamp(dt * 10, 0, 0.45)
    t.accel   = t.accel:Lerp(rawAccel, alpha)
    local prevVelY = t.lastVel.Y
    if t.jumpState == "none" then
        if rawVelY > 15 and prevVelY < 8 then
            t.jumpState    = "ascending"
            t.jumpStartVelY = rawVelY
            t.jumpStartT   = now
            t.jumpStartY   = pos.Y
        end
    elseif t.jumpState == "ascending" then
        if rawVelY > t.jumpStartVelY * 0.6 then
            t.jumpStartVelY = math.max(t.jumpStartVelY, rawVelY)
        end
        if rawVelY < 2.0 then
            t.jumpState = "peak"
        end
        if now - t.jumpStartT > 1.5 then t.jumpState = "none" end
    elseif t.jumpState == "peak" then
        if rawVelY < -2.0 then
            t.jumpState = "descending"
        end
    elseif t.jumpState == "descending" then
        if math.abs(rawVelY) < 2.0 and math.abs(pos.Y - t.surfaceY) < 1.5 then
            t.jumpState = "none"
        end
        if now - t.jumpStartT > 4.0 then t.jumpState = "none" end
    end
    local prevPos = #t.posHistory > 0 and t.posHistory[#t.posHistory].p or pos
    if math.abs(pos.Y - prevPos.Y) < 0.2 and math.abs(rawVelY) < 3.0 then
        t.stableYFrames = math.min(t.stableYFrames + 1, 30)
        if t.stableYFrames >= 3 then
            t.surfaceY = pos.Y
            t.surfaceT = now
        end
    else
        t.stableYFrames = 0
    end
    local h  = t.velHistory
    local ph = t.posHistory
    if #h >= 24 then table.remove(h, 1); table.remove(ph, 1) end
    table.insert(h,  { t=now, v=vel })
    table.insert(ph, { t=now, p=pos })
    t.lastVel = vel
    t.lastT   = now
end
local function getSmoothedVel(player)
    local t = pTrackers[player]
    if not t then
        local char = player.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        return root and root.AssemblyLinearVelocity or Vector3.new()
    end
    return Vector3.new(t.kx.v, t.ky.v, t.kz.v)
end
local function getSmoothedAccel(player)
    local t = pTrackers[player]
    if not t then return Vector3.new() end
    return t.accel
end
local ROBLOX_GRAVITY = workspace.Gravity
local function getVelAtTime(tr, dt_ahead)
    if not tr then return Vector3.new() end
    local G = ROBLOX_GRAVITY or 196.2
    local kxv = tr.kx and tr.kx.v or 0
    local kyv = tr.ky and tr.ky.v or 0
    local kzv = tr.kz and tr.kz.v or 0
    local baseVel = Vector3.new(kxv, kyv, kzv)
    local acc = tr.accel or Vector3.new()
    local h = tr.velHistory
    local n = h and #h or 0
    if n < 4 then
        return baseVel + acc * dt_ahead
    end
    local now = tick()
    local t0 = h[n].t
    local sumW,sumWt,sumWt2 = 0,0,0
    local sumWv  = Vector3.new()
    local sumWvt = Vector3.new()
    for i = math.max(1, n-15), n do
        local age   = now - h[i].t
        local w     = math.exp(-age * 6)
        local t_rel = h[i].t - t0
        sumW   = sumW   + w
        sumWt  = sumWt  + w * t_rel
        sumWt2 = sumWt2 + w * t_rel * t_rel
        sumWv  = sumWv  + h[i].v * w
        sumWvt = sumWvt + h[i].v * (w * t_rel)
    end
    local denom = sumW * sumWt2 - sumWt * sumWt
    local trend
    if math.abs(denom) > 1e-6 then
        trend = (sumWvt * sumW - sumWv * sumWt) / denom
        if trend.Magnitude > 220 then trend = trend.Unit * 220 end
    else
        trend = acc
    end
    local finalTrend = trend
    local js = tr.jumpState or "none"
    if js == "ascending" or js == "peak" then
        local elapsed  = math.max(tick() - (tr.jumpStartT or 0), 0)
        local jvy      = tr.jumpStartVelY or 0
        local projVelY = jvy - G * (elapsed + dt_ahead)
        local fy = (projVelY - baseVel.Y) / math.max(dt_ahead, 0.001)
        finalTrend = Vector3.new(trend.X, fy, trend.Z)
    elseif js == "descending" then
        finalTrend = Vector3.new(trend.X, -G, trend.Z)
    end
    return baseVel + finalTrend * dt_ahead
end
-- ── NOVA-7: Multi-predictor ensemble ────────────────────────
-- Predictor A: Kalman + accel (short-horizon)
local function novaA_Kalman(tr, rootPos, dt)
    if not tr then return rootPos end
    local G = ROBLOX_GRAVITY or 196.2
    local vx = tr.kx and tr.kx.v or 0
    local vy = tr.ky and tr.ky.v or 0
    local vz = tr.kz and tr.kz.v or 0
    local acc = tr.accel or Vector3.new()
    local ax,ay,az = acc.X,acc.Y,acc.Z
    return rootPos + Vector3.new(
        vx*dt + 0.5*ax*dt*dt,
        vy*dt + 0.5*ay*dt*dt,
        vz*dt + 0.5*az*dt*dt
    )
end
-- Predictor B: Velocity-history linear regression (captures changing trend)
local function novaB_VelReg(tr, rootPos, dt)
    if not tr then return nil end
    local h = tr.velHistory
    local n = h and #n or 0
    if type(h) ~= "table" then return nil end
    n = #h
    if n < 4 then return nil end
    local now = tick()
    local sw,st,st2 = 0,0,0
    local svx,svy,svz = 0,0,0
    local stvx,stvy,stvz = 0,0,0
    for i = math.max(1,n-18), n do
        local age = now - h[i].t
        local w   = math.exp(-age * 5)
        local tau = h[i].t - now
        local v = h[i].v
        sw=sw+w; st=st+w*tau; st2=st2+w*tau*tau
        svx=svx+w*v.X; svy=svy+w*v.Y; svz=svz+w*v.Z
        stvx=stvx+w*tau*v.X; stvy=stvy+w*tau*v.Y; stvz=stvz+w*tau*v.Z
    end
    local d = sw*st2 - st*st
    if math.abs(d) < 1e-9 then return nil end
    local vx0 = (svx*st2 - st*stvx)/d
    local vy0 = (svy*st2 - st*stvy)/d
    local vz0 = (svz*st2 - st*stvz)/d
    local ax  = (sw*stvx - st*svx)/d
    local ay  = (sw*stvy - st*svy)/d
    local az  = (sw*stvz - st*svz)/d
    return rootPos + Vector3.new(
        vx0*dt + 0.5*ax*dt*dt,
        vy0*dt + 0.5*ay*dt*dt,
        vz0*dt + 0.5*az*dt*dt
    )
end
-- Predictor C: Quadratic position regression
local function novaC_QuadPos(tr, rootPos, dt)
    if not tr then return nil end
    local ph = tr.posHistory
    if type(ph) ~= "table" or #ph < 6 then return nil end
    local n = #ph
    local now = tick()
    local sw,st,st2,st3,st4 = 0,0,0,0,0
    local spx,spy,spz = 0,0,0
    local stpx,stpy,stpz = 0,0,0
    local st2px,st2py,st2pz = 0,0,0
    for i = math.max(1,n-16), n do
        local age = now - ph[i].t
        local w   = math.exp(-age * 4)
        local tau = ph[i].t - now
        local p   = ph[i].p
        local t2  = tau*tau
        sw=sw+w; st=st+w*tau; st2=st2+w*t2
        st3=st3+w*tau*t2; st4=st4+w*t2*t2
        spx=spx+w*p.X; spy=spy+w*p.Y; spz=spz+w*p.Z
        stpx=stpx+w*tau*p.X; stpy=stpy+w*tau*p.Y; stpz=stpz+w*tau*p.Z
        st2px=st2px+w*t2*p.X; st2py=st2py+w*t2*p.Y; st2pz=st2pz+w*t2*p.Z
    end
    local function det3(a1,a2,a3,b1,b2,b3,c1,c2,c3)
        return a1*(b2*c3-b3*c2)-a2*(b1*c3-b3*c1)+a3*(b1*c2-b2*c1)
    end
    local D = det3(sw,st,st2, st,st2,st3, st2,st3,st4)
    if math.abs(D) < 1e-9 then return nil end
    local function solveB(r1,r2,r3)
        return det3(sw,r1,st2, st,r2,st3, st2,r3,st4)/D
    end
    local function solveC(r1,r2,r3)
        return det3(sw,st,r1, st,st2,r2, st2,st3,r3)/D
    end
    local bx=solveB(spx,stpx,st2px); local cx=solveC(spx,stpx,st2px)
    local by=solveB(spy,stpy,st2py); local cy=solveC(spy,stpy,st2py)
    local bz=solveB(spz,stpz,st2pz); local cz=solveC(spz,stpz,st2pz)
    if not bx or not by or not bz then return nil end
    return rootPos + Vector3.new(
        bx*dt + cx*dt*dt,
        by*dt + cy*dt*dt,
        bz*dt + cz*dt*dt
    )
end
-- Predictor D: Strafe-aware physics (XZ strafe pattern + jump ballistics)
local function novaD_Physics(tr, rootPos, dt, isAirborne, kalmanVelY)
    if not tr then return nil end
    local G = ROBLOX_GRAVITY or 196.2
    local vx = tr.kx and tr.kx.v or 0
    local vz = tr.kz and tr.kz.v or 0
    local h = tr.velHistory
    local n = h and #h or 0
    local sx,sz = 0,0
    if n >= 3 then
        local now = tick()
        -- Detect strafe: check XZ velocity dot products to catch reversals
        local dotSum,dotCount = 0,0
        for i = math.max(1,n-10)+1, n do
            local v1 = h[i-1].v; local v2 = h[i].v
            local xz1 = Vector2.new(v1.X,v1.Z)
            local xz2 = Vector2.new(v2.X,v2.Z)
            if xz1.Magnitude > 2 and xz2.Magnitude > 2 then
                dotSum = dotSum + xz1.Unit:Dot(xz2.Unit)
                dotCount = dotCount + 1
            end
        end
        local stability = dotCount > 0 and (dotSum/dotCount) or 0
        if stability > 0.7 then
            sx = vx; sz = vz
        else
            local acc = tr.accel or Vector3.new()
            sx = vx + acc.X * dt * 0.4
            sz = vz + acc.Z * dt * 0.4
        end
    else
        sx = vx; sz = vz
    end
    local vy,predY
    if isAirborne then
        vy = kalmanVelY or (tr.ky and tr.ky.v or 0)
        predY = rootPos.Y + vy*dt - 0.5*G*dt*dt
    else
        predY = rootPos.Y + (tr.ky and tr.ky.v or 0) * dt * 0.12
    end
    return Vector3.new(rootPos.X + sx*dt, predY, rootPos.Z + sz*dt)
end
-- Ensemble: combine A/B/C/D with confidence weights
local function novaEnsemble(tr, rootPos, dt, isAirborne, kalmanVelY, rangeDist)
    local pA = novaA_Kalman(tr, rootPos, dt)
    local pB = novaB_VelReg(tr, rootPos, dt)
    local pC = novaC_QuadPos(tr, rootPos, dt)
    local pD = novaD_Physics(tr, rootPos, dt, isAirborne, kalmanVelY)
    local n = tr.posHistory and #tr.posHistory or 0
    -- Weights based on data richness and range
    -- A: always reliable baseline
    -- B: good when velocity is trending (medium-long range)
    -- C: good when we have position history (accurate acceleration)
    -- D: good for airborne / strafing detection
    local wA = 1.0
    local wB = (n >= 6)  and math.clamp(0.5 + rangeDist/120, 0.3, 1.2) or 0
    local wC = (n >= 8)  and math.clamp(0.4 + rangeDist/200, 0.2, 1.0) or 0
    local wD = (isAirborne) and 1.4 or 0.6
    if rangeDist < 20 then
        wA = 1.2; wB = wB * 0.5; wC = wC * 0.5; wD = wD * 0.8
    elseif rangeDist > 80 then
        wA = 0.8; wB = wB * 1.3; wC = wC * 1.2
    end
    if not pB then wB = 0 end
    if not pC then wC = 0 end
    if not pD then pD = pA; wD = 0 end
    local total = wA + wB + wC + wD
    if total < 0.001 then return pA end
    local rx = (pA.X*wA + (pB and pB.X*wB or 0) + (pC and pC.X*wC or 0) + pD.X*wD) / total
    local ry = (pA.Y*wA + (pB and pB.Y*wB or 0) + (pC and pC.Y*wC or 0) + pD.Y*wD) / total
    local rz = (pA.Z*wA + (pB and pB.Z*wB or 0) + (pC and pC.Z*wC or 0) + pD.Z*wD) / total
    return Vector3.new(rx, ry, rz)
end
local function hasLOS(fromPos, toPos, targetChar)
    local myChar = LocalPlayer.Character
    local dir    = toPos - fromPos
    local dist   = dir.Magnitude
    if dist < 0.5 then return true end
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Blacklist
    local blacklist = {targetChar}
    if myChar then table.insert(blacklist, myChar) end
    rp.FilterDescendantsInstances = blacklist
    local hit = workspace:Raycast(fromPos, dir.Unit * dist, rp)
    return hit == nil
end
local function measureCharBounds(char)
    local minY, maxY = math.huge, -math.huge
    local cxz = Vector3.new(); local n = 0
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then
            local half = p.Size.Y * 0.5
            local by   = p.Position.Y - half
            local ty   = p.Position.Y + half
            if by < minY then minY = by end
            if ty > maxY then maxY = ty end
            cxz = cxz + Vector3.new(p.Position.X, 0, p.Position.Z)
            n = n + 1
        end
    end
    if n == 0 then return nil, nil, nil end
    return minY, maxY, cxz / n
end
local function bestClearPoint(fromPos, predictedPos, targetChar)
    local root = targetChar:FindFirstChild("HumanoidRootPart")
    local head = targetChar:FindFirstChild("Head")
    local rootY  = root and root.Position.Y or 0
    local headY  = head and head.Position.Y or (rootY + 2.9)
    local chestY = rootY + (headY - rootY) * 0.58
    local candidates = {
        predictedPos,
        head and head.Position,
        root and Vector3.new(root.Position.X, chestY,      root.Position.Z),
        root and Vector3.new(root.Position.X, rootY + 1.5, root.Position.Z),
        root and root.Position,
    }
    for _, pos in ipairs(candidates) do
        if pos and hasLOS(fromPos, pos, targetChar) then
            return pos, true
        end
    end
    return predictedPos, false
end
-- ── Core tables — must be declared before any function that uses them ──
local premiumSilentAim = {
    enabled             = false,
    lastShot            = 0,
    cooldown            = 0.25,
    _clickLatencyOffset = nil,
}
local piercingBullet = { enabled=false, cooldown=0.6, lastShot=0 }

local LEAD_MIN   = 0.018
local LEAD_MAX   = 0.700
local LEAD_SCALE = 1.0
local AIM_HEIGHT = 0.60

-- {x, height fraction of body, z}
local LOS_OFFSETS = {
    {1.0, 0.55, 0}, {-1.0, 0.55, 0}, {0, 0.55, 1.0}, {0, 0.55, -1.0},
    {0.7, 0.90, 0}, {-0.7, 0.90, 0}, {1.6, 0.55, 0}, {-1.6, 0.55, 0},
    {0.8, 0.75, 0.8}, {-0.8, 0.75, -0.8}, {0.8, 0.75, -0.8}, {-0.8, 0.75, 0.8},
    {0, 0.35, 1.2}, {0, 0.35, -1.2},
}

local function isGrounded(hum, root, tr, params)
    if hum and hum.FloorMaterial ~= Enum.Material.Air then
        return true
    end
    if workspace:Raycast(root.Position, Vector3.new(0, -5.2, 0), params) then
        return true
    end
    return tr ~= nil and (tr.stableYFrames or 0) >= 4
end

local function getLeadTime(rangeDist)
    local lead = getPing() + 0.0167 + (premiumSilentAim._clickLatencyOffset or 0)
    lead = lead + math.min(rangeDist * 0.00008, 0.025)
    return math.clamp(lead * LEAD_SCALE, LEAD_MIN, LEAD_MAX)
end

local function predictXZ(tr, root, hum, smoothVel, leadTime, airborne, rangeDist)
    local pos = root.Position
    local ens = novaEnsemble(tr, pos, leadTime, airborne, smoothVel.Y, rangeDist)

    local walkSpeed = hum and hum.WalkSpeed or 16
    local inputVel = (hum and hum.MoveDirection or Vector3.new()) * walkSpeed
    local trendVel = tr and getVelAtTime(tr, leadTime) or smoothVel

    -- trust player input only when it agrees with measured velocity
    local blend = 0
    if not airborne and trendVel.Magnitude > 0.5 and inputVel.Magnitude > 0.5 then
        local agree = trendVel.Unit:Dot(inputVel.Unit)
        blend = math.clamp((agree - 0.45) / 0.40, 0, 1) * 0.45
        blend = blend * math.clamp(1 - (rangeDist - 40) / 130, 0.30, 1)
    end

    local dx = (ens.X - pos.X) * (1 - blend) + inputVel.X * leadTime * blend
    local dz = (ens.Z - pos.Z) * (1 - blend) + inputVel.Z * leadTime * blend

    -- sanity cap so a bad velocity spike can't throw the aim away
    local maxSpeed = math.max(walkSpeed, Vector3.new(smoothVel.X, 0, smoothVel.Z).Magnitude) * 1.5
    local maxLen = maxSpeed * leadTime
    local len = math.sqrt(dx * dx + dz * dz)
    if len > maxLen and len > 0 then
        local s = maxLen / len
        dx, dz = dx * s, dz * s
    end

    return pos.X + dx, pos.Z + dz
end

local function predictY(tr, root, hum, bodyH, leadTime, airborne, params)
    local rootY = root.Position.Y

    if not airborne then
        local base = (tr and (tr.stableYFrames or 0) >= 3 and tr.surfaceY) or rootY
        return math.clamp(base + bodyH * AIM_HEIGHT, rootY + 0.2, rootY + bodyH + 0.3)
    end

    local g = ROBLOX_GRAVITY or workspace.Gravity
    local velY = root.AssemblyLinearVelocity.Y
    local predRootY = rootY + velY * leadTime - 0.5 * g * leadTime * leadTime

    -- don't predict through the floor
    local hit = workspace:Raycast(root.Position, Vector3.new(0, -300, 0), params)
    if hit then
        local standHeight = 0
        if hum then
            standHeight = hum.HipHeight + root.Size.Y / 2
            if hum.RigType == Enum.HumanoidRigType.R6 then
                standHeight = standHeight + 2
            end
        end
        predRootY = math.max(predRootY, hit.Position.Y + standHeight)
    end

    return predRootY + bodyH * AIM_HEIGHT
end

local function resolveLOS(fromPos, predicted, char, bodyH)
    local clearPos, hasClear = bestClearPoint(fromPos, predicted, char)
    if hasClear then
        return clearPos
    end

    -- try other body points around the PREDICTED position
    for _, o in ipairs(LOS_OFFSETS) do
        local cand = predicted + Vector3.new(o[1], (o[2] - AIM_HEIGHT) * bodyH, o[3])
        if hasLOS(fromPos, cand, char) then
            return cand
        end
    end

    return clearPos or predicted
end

local function solvePremiumIntercept(targetPlayer, fromPos)
    local ok, result = pcall(function()
        local char = targetPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not root then return nil end

        local hum = char:FindFirstChildOfClass("Humanoid")
        local head = char:FindFirstChild("Head")

        phantomUpdate(targetPlayer)
        local tr = pTrackers[targetPlayer]
        local smoothVel = getSmoothedVel(targetPlayer)

        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = {char}

        local rangeDist = fromPos and (root.Position - fromPos).Magnitude or 0
        local velY = root.AssemblyLinearVelocity.Y
        local grounded = isGrounded(hum, root, tr, params)

        local airborne = not grounded and math.abs(velY) > 4
        local js = tr and tr.jumpState
        if js and js ~= "none" then
            airborne = true
        end

        local leadTime = getLeadTime(rangeDist)
        local headY = head and head.Position.Y or (root.Position.Y + 2.9)
        local bodyH = math.max(headY - root.Position.Y, 1)

        local x, z = predictXZ(tr, root, hum, smoothVel, leadTime, airborne, rangeDist)
        local y = predictY(tr, root, hum, bodyH, leadTime, airborne, params)
        local predicted = Vector3.new(x, y, z)

        if fromPos then
            predicted = resolveLOS(fromPos, predicted, char, bodyH)
        end

        return predicted
    end)

    if ok then
        return result
    end
    return nil
end

-- ── TweenService alias (needed by CreateTracerBeam) ─────────────────────────
local _TS_aim = game:GetService("TweenService")

-- ── physicsSimPredict: uses the same NOVA ensemble as solvePremiumIntercept ──
-- Only used for piercing mode (no LOS check needed — origin is behind target)
local function physicsSimPredict(char, mRoot, hum, targetPlayer, _, leadTime)
    -- Reuse solvePremiumIntercept but skip the LOS check by passing nil fromPos
    return solvePremiumIntercept(targetPlayer, nil)
end

-- ── Beam tracer helpers ───────────────────────────────────────────────────────
local laserBeamEnabled = false   -- beam only draws when this is true
local laserBeamColor   = Color3.fromRGB(255, 200, 60)  -- default golden
local laserRainbow     = false
local laserHue         = 0

local function MakeTempPart(pos)
    local p = Instance.new("Part")
    p.Anchored = true; p.CanCollide = false; p.CanQuery = false
    p.Transparency = 1; p.Size = Vector3.new(0.05,0.05,0.05)
    p.CFrame = CFrame.new(pos); p.Parent = workspace
    local att = Instance.new("Attachment", p)
    game:GetService("Debris"):AddItem(p, 0.6)
    return { Part = p, Attachment = att }
end

local function CreateTracerBeam(fromPos, toPos)
    if not laserBeamEnabled then return end
    if not fromPos or not toPos then return end
    local ok, err = pcall(function()
        local p1 = MakeTempPart(fromPos)
        local p2 = MakeTempPart(toPos)
        local beam = Instance.new("Beam")
        beam.Width0 = 0.25; beam.Width1 = 0.25
        beam.LightEmission = 1; beam.LightInfluence = 0
        beam.FaceCamera = true
        beam.Attachment0 = p1.Attachment
        beam.Attachment1 = p2.Attachment
        local col
        if laserRainbow then
            laserHue = (laserHue + 0.15) % 1
            col = Color3.fromHSV(laserHue, 1, 1)
        else
            col = laserBeamColor  -- always set, never nil
        end
        beam.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0,    Color3.fromRGB(255,255,255)),
            ColorSequenceKeypoint.new(0.12, col),
            ColorSequenceKeypoint.new(1,    col),
        })
        beam.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0,    1  ),
            NumberSequenceKeypoint.new(0.12, 0  ),
            NumberSequenceKeypoint.new(1,    0.5),
        })
        beam.Parent = p1.Part
        _TS_aim:Create(beam, TweenInfo.new(0.08), {Width0=0}):Play()
        _TS_aim:Create(beam, TweenInfo.new(0.45), {Width1=0}):Play()
    end)
    if not ok then
        -- silent fail — tracer is cosmetic only
    end
end

-- Picks a start point for the piercing shot that has a clear line to the target.
-- The old code always used a fixed world-Z offset, which could sit inside or behind a wall.
local function getPierceOrigin(predicted, barrelPos, char, myChar)
    local PIERCE_DIST = 2.5
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {char, myChar}

    local toShooter = barrelPos - predicted
    local back = toShooter.Magnitude > 0.1 and toShooter.Unit or Vector3.new(0, 0, -1)
    local side = back:Cross(Vector3.new(0, 1, 0))
    side = side.Magnitude > 0.1 and side.Unit or Vector3.new(1, 0, 0)

    local dirs = { back, Vector3.new(0, 1, 0), side, -side, -back }
    for _, d in ipairs(dirs) do
        local o = predicted + d * PIERCE_DIST
        if not workspace:Raycast(o, predicted - o, params) then
            return o
        end
    end
    return predicted + back
end

local function doFreemiumShot(targetPlayer)
    if tick() - premiumSilentAim.lastShot < premiumSilentAim.cooldown then return end
    local char  = targetPlayer.Character; if not char then return end
    local mRoot = char:FindFirstChild("HumanoidRootPart"); if not mRoot then return end
    local mHead = char:FindFirstChild("Head")
    local myChar   = LocalPlayer.Character; if not myChar then return end
    local humanoid = myChar:FindFirstChildOfClass("Humanoid"); if not humanoid then return end
    for _ = 1, 8 do phantomUpdate(targetPlayer) end
    local gun = myChar:FindFirstChild("Gun") or myChar:FindFirstChild("Revolver")
             or LocalPlayer.Backpack:FindFirstChild("Gun")
             or LocalPlayer.Backpack:FindFirstChild("Revolver")
    if not gun then
        Fluent:Notify({Title="Freemium Aim",Content="No gun found.",Duration=3}); return
    end
    if LocalPlayer.Backpack:FindFirstChild(gun.Name) then
        humanoid:EquipTool(gun); task.wait(0.05)
        gun = myChar:FindFirstChild("Gun") or myChar:FindFirstChild("Revolver")
        if not gun then return end
    end
    local shootRemote = gun:FindFirstChild("Shoot"); if not shootRemote then return end
    local gunServer   = gun:FindFirstChild("GunServer")
    local rayAtt      = gunServer and gunServer:FindFirstChild("GunRaycastAttachment1")
    local myRoot      = myChar:FindFirstChild("HumanoidRootPart")
    local function getArg1()
        return (rayAtt and rayAtt.WorldCFrame) or (myRoot and CFrame.new(myRoot.Position)) or CFrame.new()
    end
    local function getBarrelPos()
        if rayAtt  then return rayAtt.WorldPosition end
        if myRoot  then return myRoot.Position + Vector3.new(0,1.5,0) end
        return Vector3.new()
    end
    local barrelPos = getBarrelPos()
    if piercingBullet.enabled then
        local predicted = physicsSimPredict(char, mRoot, nil, targetPlayer)
        if not predicted then
            predicted = (mHead and mHead.Position) or (mRoot.Position + Vector3.new(0, 1.5, 0))
        end
        local origin = getPierceOrigin(predicted, barrelPos, char, myChar)
        pcall(function()
            shootRemote:FireServer(CFrame.lookAt(origin, predicted), CFrame.new(predicted))
        end)
        CreateTracerBeam(barrelPos, predicted)

    else
        premiumSilentAim._clickLatencyOffset = 0.033
        local predicted = solvePremiumIntercept(targetPlayer, barrelPos)
        premiumSilentAim._clickLatencyOffset = nil
        if not predicted then
            predicted = (mHead and mHead.Position) or mRoot.Position+Vector3.new(0,1.5,0)
        end
        pcall(function() shootRemote:FireServer(getArg1(), CFrame.new(predicted)) end)
        CreateTracerBeam(barrelPos, predicted)
    end
    premiumSilentAim.lastShot = tick()
end
local PremiumAimGui    = Instance.new("ScreenGui")
local PremiumAimButton = Instance.new("ImageButton")
PremiumAimGui.Name            = "PremiumAimGui"
PremiumAimGui.ResetOnSpawn    = false
PremiumAimGui.DisplayOrder    = 10
PremiumAimGui.Parent          = game.CoreGui
PremiumAimButton.Name                = "PremiumAimBtn"
PremiumAimButton.Parent              = PremiumAimGui
PremiumAimButton.BackgroundColor3    = Color3.fromRGB(30, 30, 50)
PremiumAimButton.BackgroundTransparency = 0.2
PremiumAimButton.BorderSizePixel     = 0
PremiumAimButton.Position            = UDim2.new(0.897, 0, 0.52, 0)
PremiumAimButton.Size                = UDim2.new(0.09, 0, 0.18, 0)
PremiumAimButton.Image               = "rbxassetid://11162755592"
PremiumAimButton.Draggable           = true
PremiumAimButton.Visible             = false
local PremAimStroke       = Instance.new("UIStroke", PremiumAimButton)
PremAimStroke.Color       = Color3.fromRGB(255, 215, 0)
PremAimStroke.Thickness   = 2.5
PremAimStroke.Transparency = 0.2
local PremAimCorner            = Instance.new("UICorner", PremiumAimButton)
PremAimCorner.CornerRadius     = UDim.new(0, 8)
local PremAimLabel             = Instance.new("TextLabel", PremiumAimButton)
PremAimLabel.Size              = UDim2.new(1, 0, 0.35, 0)
PremAimLabel.Position          = UDim2.new(0, 0, 0.63, 0)
PremAimLabel.BackgroundTransparency = 1
PremAimLabel.Text              = "AIM"
PremAimLabel.TextColor3        = Color3.fromRGB(255, 215, 0)
PremAimLabel.TextScaled        = true
PremAimLabel.Font              = Enum.Font.GothamBold
PremiumAimButton.MouseButton1Click:Connect(function()
    if not premiumSilentAim.enabled then return end
    local murderer = GetMurderer()
    if not murderer then return end
    doFreemiumShot(murderer)
end)
local RoleFlashGui = Instance.new("ScreenGui")
local RoleFlashLabel = Instance.new("TextLabel")
RoleFlashGui.Name = "RoleFlashGui"
RoleFlashGui.ResetOnSpawn = false
RoleFlashGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
RoleFlashGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
RoleFlashLabel.Name = "RoleLabel"
RoleFlashLabel.Parent = RoleFlashGui
RoleFlashLabel.BackgroundTransparency = 1
RoleFlashLabel.AnchorPoint = Vector2.new(0.5, 0.5)
RoleFlashLabel.Position = UDim2.new(0.5, 0, 0.325, 0)
RoleFlashLabel.Size = UDim2.new(0, 0, 0, 0)
RoleFlashLabel.Font = Enum.Font.GothamBold
RoleFlashLabel.TextSize = 52
RoleFlashLabel.TextStrokeTransparency = 0.5
RoleFlashLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
RoleFlashLabel.Visible = false
RoleFlashLabel.ZIndex = 10
RoleFlashLabel.RichText = true
local function roleFlashColor(role)
 if role == "Murderer" then return Color3.fromRGB(255, 60, 60) end
 if role == "Sheriff" then return Color3.fromRGB(60, 130, 255) end
 if role == "Hero" then return Color3.fromRGB(255, 215, 0) end
 return Color3.fromRGB(80, 220, 80)
end
local function flashRoleLabel(role)
 RoleFlashLabel.Text = role
 RoleFlashLabel.TextColor3 = roleFlashColor(role)
 RoleFlashLabel.Visible = true
 local conn
 pcall(function()
 local selector = LocalPlayer.PlayerGui.MainGUI.Game.RoleSelector.Title
 conn = selector:GetPropertyChangedSignal("Text"):Connect(function()
 if selector.Text ~= "You Are" then
 RoleFlashLabel.Visible = false
 if conn then conn:Disconnect() end
 end
 end)
 end)
 task.delay(6, function()
 RoleFlashLabel.Visible = false
 if conn then conn:Disconnect() end
 end)
end
local function NotifyMurdererPerk()
 if not next(R) then
 local ok, freshR = pcall(function()
 return GetPlayerDataRemote and GetPlayerDataRemote:InvokeServer()
 end)
 if ok and type(freshR) == "table" then R = freshR end
 zK()
 end
 local murdererName = state.murder
 if not murdererName then
 Fluent:Notify({
 Title = "No Murderer Detected",
 Content = "No murderer found yet — try again once the round starts, or roles may still be loading.",
 Duration = 4
 })
 return
 end
    local murdererData = R[murdererName]
    local perkKey = nil
    if murdererData then
        if murdererData.Perk and murdererData.Perk ~= "" then
            perkKey = murdererData.Perk
        elseif murdererData.Effect and murdererData.Effect ~= "" then
            perkKey = murdererData.Effect
        end
    end
    local perk = resolvePerkName(perkKey)
 local sheriffName = state.sheriff
 local sheriffRole = state.hero and "Hero" or "Sheriff"
 if perk then
 Fluent:Notify({
 Title = "Murderer Perk Detected",
 Content = string.format("%s is using the '%s' Perk!", murdererName, perk),
 Duration = 7
 })
 else
 Fluent:Notify({
 Title = "Murderer Found",
 Content = string.format("%s — no perk equipped.", murdererName),
 Duration = 5
 })
 end
 if sheriffName then
 Fluent:Notify({
 Title = (sheriffRole == "Hero" and "Hero" or "Sheriff") .. " Found",
 Content = sheriffName .. " is the " .. sheriffRole .. " this round.",
 Duration = 5
 })
 end
end
local autoNotifyEnabled = true
local function onRoundStart()
 flashRoleLabel(localRole)
 if autoNotifyEnabled then
 task.spawn(function()
 task.wait(0.8)
 NotifyMurdererPerk()
 end)
 end
end
state.roleCallbacks["RoleAutoNotifier"] = onRoundStart
local _TS = game:GetService("TweenService")
local function ease(obj, props, dur, style, dir)
    style = style or Enum.EasingStyle.Sine
    dir   = dir   or Enum.EasingDirection.Out
    local t = _TS:Create(obj, TweenInfo.new(dur, style, dir), props)
    t:Play(); return t
end
local function fadeIn(label, dur)
    ease(label, { TextTransparency = 0 }, dur or 0.6)
end
local function safeLoad(url, label)
    local body = nil
    local httpFn = http_request or request
                or (syn  and syn.request)
                or (http and http.request)
                or (type(fluxus) == "table" and fluxus.request)
    if type(httpFn) == "function" then
        local ok, res = pcall(httpFn, { Url = url, Method = "GET" })
        if ok and res and type(res.Body) == "string" and #res.Body > 10 then
            body = res.Body
        end
    end
    if not body then
        local ok2, raw = pcall(function() return game:HttpGet(url, true) end)
        if ok2 and type(raw) == "string" and #raw > 10 then
            body = raw
        end
    end
    if not body then
        error("[Script] Could not download " .. (label or url), 2)
    end
    local chunk, err = loadstring(body)
    if not chunk then
        error("[Script] Parse error in " .. (label or url) .. ": " .. tostring(err), 2)
    end
    local ok, result = pcall(chunk)
    if not ok then
        error("[Script] Runtime error in " .. (label or url) .. ": " .. tostring(result), 2)
    end
    return result
end
local Fluent           = safeLoad("https://github.com/dawid-scripts/Fluent/releases/latest/download/main.lua", "Fluent")
local SaveManager      = safeLoad("https://raw.githubusercontent.com/dawid-scripts/Fluent/master/Addons/SaveManager.lua", "SaveManager")
local InterfaceManager = safeLoad("https://raw.githubusercontent.com/dawid-scripts/Fluent/master/Addons/InterfaceManager.lua", "InterfaceManager")
local Window = Fluent:CreateWindow({
 Title = "OmniHub Script By Azzakirms",
 SubTitle = "V1.1.0",
 TabWidth = 100,
 Size = UDim2.fromOffset(380, 300),
 Acrylic = true,
 Theme = "Dark",
 MinimizeKey = Enum.KeyCode.LeftControl
})
local Tabs = {
 Main = Window:AddTab({ Title = "Main", Icon = "eye" }),
 Visuals = Window:AddTab({ Title = "Visuals", Icon = "camera" }),
 Combat = Window:AddTab({ Title = "Combat", Icon = "crosshair" }),
 World = Window:AddTab({ Title = "World", Icon = "globe" }),
 Farming = Window:AddTab({ Title = "Farming", Icon = "dollar-sign" }),
 Premium = Window:AddTab({ Title = "Freemium", Icon = "star" }),
 Discord = Window:AddTab({ Title = "Join Discord",Icon = "message-square"}),
 Settings = Window:AddTab({ Title = "Settings", Icon = "settings" })
}
Tabs.Main:AddParagraph({
 Title = "Development Notice",
 Content = "OmniHub is still in early development. You may experience bugs during usage. If you have suggestions for improving our MM2 script, please join our Discord server Thank you ."
})
local MainSection = Tabs.Main:AddSection("User Information")
local UserInfo = Tabs.Main:AddParagraph({
 Title = "User Details",
 Content = string.format(
 "Username: %s\nUser ID: %s\nServer ID: %s",
 game.Players.LocalPlayer.Name,
 game.Players.LocalPlayer.UserId,
 game.JobId
 )
})
local setfpscap = setfpscap or function(fps)
 local fps = math.clamp(fps, 0, 360)
 if fps == 0 then fps = 9999 end
 game:GetService("RunService"):Set3dRenderingEnabled(true)
 game:GetService("RunService"):SetFPSCap(fps)
end
local FPSCapSlider = Tabs.Main:AddSlider("FPSCapSlider", {
 Title = "FPS Cap",
 Description = "Set maximum FPS (0 = Unlimited)",
 Default = 60,
 Min = 0,
 Max = 360,
 Rounding = 0,
 Callback = function(Value)
 setfpscap(Value)
 end
})
local AntiKickToggle = Tabs.Main:AddToggle("AntiKickToggle", {
 Title = "Anti-Kick",
 Default = false,
 Callback = function(toggle)
 if toggle then
 local mt = getrawmetatable(game)
 local oldNamecall = mt.__namecall
 setreadonly(mt, false)
 mt.__namecall = newcclosure(function(self, ...)
 local method = getnamecallmethod()
 if method == "Kick" then return nil end
 return oldNamecall(self, ...)
 end)
 setreadonly(mt, true)
 end
 end
})
-- ── FLING ─────────────────────────────────────────────────────────────────────
-- Real FE Fling mechanism (confirmed by Roblox DevForum):
--   1. Delete your own RootJoint (Motor6D) — frees HRP from Humanoid control
--   2. Apply BodyVelocity to YOUR OWN HRP with massive velocity
--   3. Teleport YOUR HRP onto target every Heartbeat
--   4. Physics collision (you control your own physics via network ownership)
--      launches target on their client
--   5. Restore RootJoint + cleanup

local _flingActive = false

local function getRootJoint(char)
    -- R15: Root motor is in LowerTorso
    local lt = char:FindFirstChild("LowerTorso")
    if lt then
        local m = lt:FindFirstChild("Root")
        if m and m:IsA("Motor6D") then return m, lt end
    end
    -- R6: RootJoint is in HumanoidRootPart
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if hrp then
        local m = hrp:FindFirstChild("RootJoint")
        if m and m:IsA("Motor6D") then return m, hrp end
    end
    -- Also check Torso for R6
    local torso = char:FindFirstChild("Torso")
    if torso then
        local m = torso:FindFirstChild("Root")
        if m and m:IsA("Motor6D") then return m, torso end
    end
    return nil, nil
end

local function GetSheriff()
    -- Primary: use state.sheriff (same role tracking system)
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Name == state.sheriff then return p end
    end
    -- Fallback: scan character tools — Sheriff/Hero has a Gun or Revolver
    -- Murderer has a Knife — exclude those
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            for _, tool in ipairs(p.Character:GetChildren()) do
                if tool:IsA("Tool") then
                    local n = tool.Name:lower()
                    if n == "gun" or n == "revolver" or n:find("sheriff") then
                        return p
                    end
                end
            end
        end
    end
    return nil
end

local function doFling(target)
    if not target then return end
    if _flingActive then return end

    local myChar = LocalPlayer.Character
    if not myChar then return end
    local myHRP = myChar:FindFirstChild("HumanoidRootPart")
    if not myHRP then return end
    local myHum = myChar:FindFirstChildOfClass("Humanoid")

    local tChar = target.Character
    if not tChar then return end
    local tHRP  = tChar:FindFirstChild("HumanoidRootPart")
    if not tHRP then return end

    _flingActive = true
    local savedCF = myHRP.CFrame

    -- Step 1: Find and remove RootJoint so HRP moves freely
    local rootMotor, motorParent = getRootJoint(myChar)
    if rootMotor then
        rootMotor.Parent = nil  -- detach from character (client-side only)
    end

    -- Step 2: Force sit so Humanoid stops fighting physics
    pcall(function() if myHum then myHum.Sit = true end end)

    -- Step 3: BodyVelocity on OUR OWN HRP — insane upward force
    local bv = Instance.new("BodyVelocity")
    bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
    bv.P        = math.huge
    bv.Velocity = Vector3.new(0, 999999, 0)
    bv.Parent   = myHRP

    -- Step 4: Teleport ourselves onto target every Heartbeat for ~1.5s
    -- Physics collision between our flying HRP and their HRP launches them
    local startT = tick()
    task.spawn(function()
        while _flingActive and (tick() - startT) < 1.5 do
            local tCharNow = target.Character
            local tHRPNow  = tCharNow and tCharNow:FindFirstChild("HumanoidRootPart")
            if not tHRPNow then break end
            myHRP.CFrame = tHRPNow.CFrame
            RunService.Heartbeat:Wait()
        end

        -- Cleanup
        _flingActive = false
        pcall(function() bv:Destroy() end)

        -- Restore RootJoint
        if rootMotor then
            pcall(function() rootMotor.Parent = motorParent end)
        end

        -- Unsit and teleport back
        pcall(function() if myHum then myHum.Sit = false end end)
        task.wait(0.1)
        pcall(function() myHRP.CFrame = savedCF end)
    end)
end

Tabs.Main:AddSection("Fling")
Tabs.Main:AddButton({
    Title       = "Fling Sheriff",
    Description = "Flings the Sheriff or Hero.",
    Callback    = function()
        local target = GetSheriff()
        if target then
            doFling(target)
            Fluent:Notify({Title="💨 Fling", Content="Flinging "..target.Name, Duration=2})
        else
            Fluent:Notify({Title="💨 Fling", Content="No Sheriff found.", Duration=2})
        end
    end
})
Tabs.Main:AddButton({
    Title       = "Fling Murderer",
    Description = "Flings the Murderer.",
    Callback    = function()
        local target = GetMurderer()
        if target then
            doFling(target)
            Fluent:Notify({Title="💨 Fling", Content="Flinging "..target.Name, Duration=2})
        else
            Fluent:Notify({Title="💨 Fling", Content="No Murderer found.", Duration=2})
        end
    end
})
Tabs.Main:AddButton({
    Title       = "Fling All",
    Description = "Flings every other player.",
    Callback    = function()
        local targets = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character then
                table.insert(targets, p)
            end
        end
        if #targets == 0 then
            Fluent:Notify({Title="💨 Fling All", Content="No players.", Duration=2})
            return
        end
        task.spawn(function()
            for _, p in ipairs(targets) do
                doFling(p)
                task.wait(1.8) -- wait for current fling to finish before next
            end
        end)
        Fluent:Notify({Title="💨 Fling All", Content="Flinging "..#targets.." players!", Duration=2})
    end
})

-- ── FREEZE PLAYER ────────────────────────────────────────────────────────────
-- DEFINITIVE APPROACH — Prediction-based directional blocking.
--
-- WHY ALL PREVIOUS VERSIONS FAILED:
--   • Being AT their position → depenetration pushes them in random/upward
--     direction. They just walk sideways. Not a real block.
--   • BodyAngularVelocity spin → velocity transfers on collision = flings them.
--   • Heartbeat (after physics) → full frame gap where they move freely.
--
-- HOW THIS WORKS:
--   1. Read target's Humanoid.MoveDirection every Stepped (before physics).
--   2. Position OUR body 1.5 studs IN FRONT of where they're trying to walk.
--      Our UpperTorso/Torso (CanCollide=true) acts as a wall in their exact path.
--   3. BodyVelocity Velocity=zero, MaxForce=75000 keeps us planted.
--      Humanoid locomotion force is ~7000-10000 Rowtons. 75000 is 7-10x stronger.
--      We cannot be pushed away. They physically cannot pass.
--   4. When idle (MoveDirection~0) we sit AT their position — any direction
--      they try to start moving in, we're already there.
--   5. PlatformStand=true every Stepped — kills our Humanoid's locomotion force
--      completely so it never fights our positioning.
--
-- NET RESULT: They can walk into our body all they want. 75k force holds us
-- exactly in their path. Their ~10k Humanoid force cannot move us. Frozen.

local _freezeThreads = {}
local _freezeConns   = {}

local function freezePlayer(target)
    if not target then return end

    if _freezeThreads[target.Name] then
        _freezeThreads[target.Name] = false
        if _freezeConns[target.Name] then
            pcall(function() _freezeConns[target.Name]:Disconnect() end)
            _freezeConns[target.Name] = nil
        end
        task.wait(0.1)
    end

    local tChar = target.Character
    local tHRP  = tChar and tChar:FindFirstChild("HumanoidRootPart")
    if not tHRP then
        Fluent:Notify({Title="🧊 Freeze", Content="Target has no character.", Duration=2})
        return
    end

    _freezeThreads[target.Name] = true

    task.spawn(function()
        local myChar = LocalPlayer.Character
        local myHRP  = myChar and myChar:FindFirstChild("HumanoidRootPart")
        local myHum  = myChar and myChar:FindFirstChildOfClass("Humanoid")
        if not myHRP then return end

        local savedCF = myHRP.CFrame
        local savedWS = myHum and myHum.WalkSpeed or 16
        local savedJP = myHum and myHum.JumpPower or 50

        if myHum then
            myHum.WalkSpeed     = 0
            myHum.JumpPower     = 0
            myHum.PlatformStand = true
        end

        -- BodyVelocity holds us planted against their collision force.
        -- 75000 MaxForce >> ~10000 Humanoid locomotion force.
        -- Velocity=zero means "I want to be stationary; resist any force trying to move me."
        local bv = Instance.new("BodyVelocity")
        bv.Name     = "_FreezeHold"
        bv.Velocity = Vector3.zero
        bv.MaxForce = Vector3.new(75000, 75000, 75000)
        bv.P        = 1e4
        bv.Parent   = myHRP

        -- Stepped = before physics. Our position is locked BEFORE collision is resolved.
        _freezeConns[target.Name] = RunService.Stepped:Connect(function()
            if not _freezeThreads[target.Name] then return end

            local tC   = target.Character
            local tR   = tC and tC:FindFirstChild("HumanoidRootPart")
            local tHum = tC and tC:FindFirstChildOfClass("Humanoid")
            if not tR then return end

            myChar = LocalPlayer.Character
            myHRP  = myChar and myChar:FindFirstChild("HumanoidRootPart")
            myHum  = myChar and myChar:FindFirstChildOfClass("Humanoid")
            if not myHRP then return end

            -- Re-kill locomotion every frame — Humanoid resets these internally
            if myHum then
                myHum.WalkSpeed     = 0
                myHum.JumpPower     = 0
                myHum.PlatformStand = true
            end

            -- Read exactly where they're trying to walk this frame
            local moveDir = tHum and tHum.MoveDirection or Vector3.zero
            local blockPos

            if moveDir.Magnitude > 0.05 then
                -- Predict: put our body directly in their path, 1.5 studs ahead.
                -- Our UpperTorso is ~1 stud wide. At 1.5 studs ahead our back face
                -- is flush against their front face — solid wall, no penetration fling.
                blockPos = Vector3.new(
                    tR.Position.X + moveDir.X * 1.5,
                    tR.Position.Y,          -- same Y — don't go into floor or sky
                    tR.Position.Z + moveDir.Z * 1.5
                )
            else
                -- Standing still — sit exactly at their position.
                -- Any direction they start to walk, our body is already there.
                blockPos = tR.Position
            end

            myHRP.CFrame              = CFrame.new(blockPos)
            myHRP.AssemblyLinearVelocity  = Vector3.zero
            myHRP.AssemblyAngularVelocity = Vector3.zero
            bv.Velocity               = Vector3.zero
        end)

        while _freezeThreads[target.Name] do
            RunService.Heartbeat:Wait()
        end

        -- ── Cleanup ──────────────────────────────────────────────────────────
        pcall(function() bv:Destroy() end)
        if _freezeConns[target.Name] then
            pcall(function() _freezeConns[target.Name]:Disconnect() end)
            _freezeConns[target.Name] = nil
        end

        myChar = LocalPlayer.Character
        myHRP  = myChar and myChar:FindFirstChild("HumanoidRootPart")
        myHum  = myChar and myChar:FindFirstChildOfClass("Humanoid")
        if myHum then
            myHum.PlatformStand = false
            myHum.WalkSpeed     = savedWS
            myHum.JumpPower     = savedJP
        end
        task.wait(0.05)
        if myHRP then pcall(function() myHRP.CFrame = savedCF end) end

        _freezeThreads[target.Name] = nil
    end)
end

local function unfreezePlayer(name)
    _freezeThreads[name] = false
end

-- Build the player list for the dropdown (refreshable)
local function getOtherPlayerNames()
    local names = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            table.insert(names, p.Name)
        end
    end
    if #names == 0 then names = {"(No players)"} end
    return names
end

local _freezeSelectedPlayer = nil
local _freezeDropdown       = nil

Tabs.Main:AddSection("Freeze Player")

_freezeDropdown = Tabs.Main:AddDropdown("FreezePlayerDropdown", {
    Title       = "Select Player",
    Description = "Choose who to freeze.",
    Values      = getOtherPlayerNames(),
    Default     = 1,
    Callback    = function(v)
        _freezeSelectedPlayer = v
    end
})

Tabs.Main:AddButton({
    Title    = "🔄 Refresh Player List",
    Callback = function()
        local names = getOtherPlayerNames()
        _freezeDropdown:SetValues(names)
        _freezeSelectedPlayer = names[1]
        Fluent:Notify({Title="🧊 Freeze", Content="Player list refreshed.", Duration=2})
    end
})

Tabs.Main:AddButton({
    Title       = "🧊 Freeze Selected",
    Description = "Freeze the player chosen in the dropdown.",
    Callback    = function()
        local name = _freezeSelectedPlayer
        if not name or name == "(No players)" then
            Fluent:Notify({Title="🧊 Freeze", Content="Select a player first.", Duration=2})
            return
        end
        local target = Players:FindFirstChild(name)
        if not target then
            Fluent:Notify({Title="🧊 Freeze", Content=name.." not found.", Duration=2})
            return
        end
        freezePlayer(target)
        Fluent:Notify({Title="🧊 Freeze", Content="Freezing "..name.."!", Duration=2})
    end
})

Tabs.Main:AddButton({
    Title       = "🧊 Freeze Sheriff",
    Description = "Instantly freeze the Sheriff / Hero.",
    Callback    = function()
        local t = GetSheriff()
        if t then
            freezePlayer(t)
            Fluent:Notify({Title="🧊 Freeze", Content="Freezing "..t.Name, Duration=2})
        else
            Fluent:Notify({Title="🧊 Freeze", Content="No Sheriff found.", Duration=2})
        end
    end
})

Tabs.Main:AddButton({
    Title       = "🧊 Freeze Murderer",
    Description = "Instantly freeze the Murderer.",
    Callback    = function()
        local t = GetMurderer()
        if t then
            freezePlayer(t)
            Fluent:Notify({Title="🧊 Freeze", Content="Freezing "..t.Name, Duration=2})
        else
            Fluent:Notify({Title="🧊 Freeze", Content="No Murderer found.", Duration=2})
        end
    end
})

Tabs.Main:AddButton({
    Title       = "❌ Unfreeze Selected",
    Callback    = function()
        local name = _freezeSelectedPlayer
        if name and name ~= "(No players)" then
            unfreezePlayer(name)
            Fluent:Notify({Title="🧊 Freeze", Content="Unfroze "..name, Duration=2})
        end
    end
})

Tabs.Main:AddButton({
    Title       = "❌ Unfreeze All",
    Description = "Releases all frozen players.",
    Callback    = function()
        for name in pairs(_freezeThreads) do
            _freezeThreads[name] = false
        end
        Fluent:Notify({Title="🧊 Freeze", Content="All unfrozen.", Duration=2})
    end
})

local function forAllOtherPlayers(fn)
 for _, p in ipairs(Players:GetPlayers()) do
 if p ~= LocalPlayer then fn(p) end
 end
end
Tabs.Visuals:AddToggle("ESPTextToggle", {
 Title = "ESP Names + Role + Distance",
 Default = false,
 Callback = function(on)
 espTextOn = on
 if on then
 forAllOtherPlayers(addTextESP)
 else
 forAllOtherPlayers(removeTextESP)
 end
 end
})
Tabs.Visuals:AddToggle("ESPBoxToggle", {
 Title = "ESP Corner Box",
 Default = false,
 Callback = function(on)
 espBoxOn = on
 if on then
 forAllOtherPlayers(addBoxESP)
 else
 forAllOtherPlayers(removeBoxESP)
 end
 end
})
Tabs.Visuals:AddToggle("ESPTracerToggle", {
 Title = "ESP Tracer",
 Default = false,
 Callback = function(on)
 espTracerOn = on
 if on then
 forAllOtherPlayers(addTracerESP)
 else
 forAllOtherPlayers(removeTracerESP)
 end
 end
})
Tabs.Visuals:AddToggle("ESPHighlightToggle", {
 Title = "Character Highlight + Outline",
 Description = "Highlights The Players.",
 Default = false,
 Callback = function(on)
 espHighlightOn = on
 if on then
 forAllOtherPlayers(addHighlightESP)
 Fluent:Notify({
 Title = "Character Highlight",
 Content = "ON",
 Duration = 3
 })
 else
 forAllOtherPlayers(removeHighlightESP)
 Fluent:Notify({ Title = "Character Highlight", Content = " OFF.", Duration = 3 })
 end
 end
})
Tabs.Visuals:AddToggle("GunDropESPToggle", {
 Title = "GunDrop Highlight",
 Default = false,
 Callback = function(on)
 gunDropESPEnabled = on
 if on then
 startGunDropESP()
 Fluent:Notify({ Title = "GunDrop ESP", Content = "ON", Duration = 3 })
 else
 stopGunDropESP()
 Fluent:Notify({ Title = "GunDrop ESP", Content = "OFF.", Duration = 3 })
 end
 end
})
local TimerGui = Instance.new("ScreenGui")
local TimerFrame = Instance.new("Frame")
local TimerLabel = Instance.new("TextLabel")
TimerGui.Name = "RoundTimerGui"
TimerGui.ResetOnSpawn = false
TimerGui.Parent = game.Players.LocalPlayer:WaitForChild("PlayerGui")
TimerFrame.Name = "TimerFrame"
TimerFrame.Size = UDim2.new(0, 150, 0, 40)
TimerFrame.Position = UDim2.new(0.5, -75, 0, 10)
TimerFrame.BackgroundTransparency = 0.3
TimerFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
TimerFrame.Parent = TimerGui
local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(0, 8)
UICorner.Parent = TimerFrame
TimerLabel.Name = "TimerText"
TimerLabel.Size = UDim2.new(1, 0, 1, 0)
TimerLabel.BackgroundTransparency = 1
TimerLabel.Font = Enum.Font.GothamBold
TimerLabel.TextSize = 24
TimerLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
TimerLabel.Parent = TimerFrame
local TextShadow = Instance.new("TextLabel")
TextShadow.Size = UDim2.new(1, 0, 1, 0)
TextShadow.Position = UDim2.new(0, 2, 0, 2)
TextShadow.BackgroundTransparency = 1
TextShadow.TextColor3 = Color3.fromRGB(0, 0, 0)
TextShadow.TextTransparency = 0.6
TextShadow.Font = Enum.Font.GothamBold
TextShadow.TextSize = 24
TextShadow.ZIndex = 1
TextShadow.Parent = TimerFrame
local function formatTime(seconds)
 local minutes = math.floor(seconds / 60)
 local remainingSeconds = seconds % 60
 if minutes > 0 then
 return string.format("%d:%02d", minutes, remainingSeconds)
 else
 return string.format("%ds", remainingSeconds)
 end
end
local timerRemote = game:GetService("ReplicatedStorage").Remotes.Extras.GetTimer
local TimerToggle = Tabs.Visuals:AddToggle("ShowTimer", {
 Title = "Show Round Timer",
 Description = "This Is temporary not working",
 Default = true,
 Callback = function(Value)
 TimerGui.Enabled = Value
 end
})
task.spawn(function()
    while true do
        task.wait(1)
        if TimerGui.Enabled then
            local success, timeLeft = pcall(function()
                return timerRemote:InvokeServer()
            end)
            if success and timeLeft then
                local formattedTime = formatTime(timeLeft)
                TimerLabel.Text = formattedTime
                TextShadow.Text = formattedTime
                if timeLeft <= 10 then
                    TimerLabel.TextColor3 = Color3.fromRGB(255, 0, 0)
                elseif timeLeft <= 30 then
                    TimerLabel.TextColor3 = Color3.fromRGB(255, 165, 0)
                else
                    TimerLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
                end
            end
        end
    end
end)
local SilentAimEnabled = false
local SilentAimToggle = Tabs.Combat:AddToggle("SilentAimToggle", {
 Title = "Silent Aim",
 Default = false,
 Callback = function(toggle)
 SilentAimEnabled = toggle
 SilentAimButtonV2.Visible = toggle
 end
})
Tabs.Combat:AddDropdown("FreeSilentAimModeDropdown", {
    Title       = "Free Silent Aim Mode",
    Description = "Normal: raw shot (no calc)  |  Dynamic: simple velocity-based lead",
    Values      = { "Normal", "Dynamic" },
    Default     = "Normal",
    Callback    = function(value)
        freeSilentAimMode = value
        Fluent:Notify({
            Title   = "Free Silent Aim Mode",
            Content = "Mode set to: " .. value,
            Duration = 3,
        })
    end,
})
local AutoNotifyToggle = Tabs.Combat:AddToggle("AutoNotifyToggle", {
 Title = "Auto Notify Murderer Perk + Roles",
 Default = true,
 Callback = function(toggle)
 autoNotifyEnabled = toggle
 Fluent:Notify({
 Title = "Role Auto Notifier",
 Content = toggle
 and "AUTO NOTIFY ON"
 or "Auto notify disabled.",
 Duration = 3
 })
 end
})
Tabs.Combat:AddButton({
 Title = "Notify Murderer Perk Now",
 Name = "ManualPerkButton",
 Callback = function()
 NotifyMurdererPerk()
 end
})
Tabs.Combat:AddSection("God Mode")
Tabs.Combat:AddToggle("GodModeToggle", {
    Title = "God Mode",
    Description = "Locks your health to max every frame. Knives, traps, and fall damage cannot kill you.",
    Default = false,
    Callback = function(v)
        godMode.enabled = v
        Fluent:Notify({
            Title = "God Mode",
            Content = v and "GOD MODE ON." or "God Mode OFF.",
            Duration = 3
        })
    end
})
Tabs.Combat:AddSection("Anti-Aim")

local AA = {
    wanted = false,
    conn = nil,
    hadKnife = false,
    ignoreEnabled = true,
    slots = {},
    dropdowns = {},
}

function AA.playerList()
    local list = {"None"}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            table.insert(list, p.Name)
        end
    end
    return list
end

function AA.hasKnife()
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    local character = LocalPlayer.Character
    if backpack and backpack:FindFirstChild("Knife") then return true end
    if character and character:FindFirstChild("Knife") then return true end
    return false
end

function AA.playerNearby(hrp)
    for _, player in ipairs(Players:GetPlayers()) do
        local other = player ~= LocalPlayer and player.Character
            and player.Character:FindFirstChild("HumanoidRootPart")
        if other and (other.Position - hrp.Position).Magnitude <= 6 then
            return true
        end
    end
    return false
end

function AA.inWater(humanoid)
    return humanoid:GetState() == Enum.HumanoidStateType.Swimming
        or humanoid.FloorMaterial == Enum.Material.Water
end

-- true when one of the ignored players is holding a tool
function AA.ignoredPlayerArmed()
    if not AA.ignoreEnabled then return false end
    for i = 1, 3 do
        local player = AA.slots[i]
        if player and player.Parent then
            local backpack = player:FindFirstChild("Backpack")
            local character = player.Character
            for _, holder in ipairs({backpack, character}) do
                if holder then
                    for _, item in ipairs(holder:GetChildren()) do
                        if item:IsA("Tool") then return true end
                    end
                end
            end
        end
    end
    return false
end

function AA.roleStep(humanoid)
    task.spawn(function()
        local dir = Vector3.new(math.random() > 0.5 and 1 or -1, 0, math.random() > 0.5 and 1 or -1).Unit
        local startTime = tick()
        while tick() - startTime < 0.15 do
            if humanoid and humanoid.Parent then
                humanoid:Move(dir, false)
            end
            RunService.RenderStepped:Wait()
        end
    end)
end

function AA.step()
    if AA.ignoredPlayerArmed() then return end

    local character = LocalPlayer.Character
    local hrp = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not hrp or not humanoid then
        AA.hadKnife = false
        return
    end
    if humanoid.Health <= 0 then return end

    -- anti-aim only runs while a Knife is in the inventory
    local knife = AA.hasKnife()
    if knife and not AA.hadKnife then
        AA.roleStep(humanoid)
    end
    AA.hadKnife = knife

    if not knife or AA.playerNearby(hrp) or AA.inWater(humanoid) then return end

    local oldVelocity = hrp.AssemblyLinearVelocity
    local state = humanoid:GetState()
    local airborne = state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall
    local stopped = humanoid.MoveDirection.Magnitude == 0
    local m = math.random(1, 2) == 1 and 320 or -320

    if airborne then
        local y = math.random(1, 2) == 1 and 250 or -250
        hrp.AssemblyLinearVelocity = Vector3.new(m, y, m)
    elseif stopped then
        local s = math.random(1, 2) == 1 and 400 or -400
        hrp.AssemblyLinearVelocity = Vector3.new(s, 0, s)
    else
        hrp.AssemblyLinearVelocity = Vector3.new(m, 0, m)
    end

    RunService.RenderStepped:Wait()
    hrp.AssemblyLinearVelocity = oldVelocity
end

function AA.start()
    if AA.conn then return end
    AA.conn = RunService.Heartbeat:Connect(AA.step)
end

function AA.stop()
    if AA.conn then
        AA.conn:Disconnect()
        AA.conn = nil
    end
    AA.hadKnife = false
end

Tabs.Combat:AddToggle("AntiAimToggle", {
    Title = "Anti-Aim (Knife)",
    Description = "Turns on by itself when you have a Knife, off when you don't.",
    Default = false,
    Callback = function(v)
        AA.wanted = v
        if v then AA.start() else AA.stop() end
        Fluent:Notify({Title = "Anti-Aim", Content = v and "ON — active while you hold the Knife." or "OFF.", Duration = 3})
    end
})

Tabs.Combat:AddToggle("AntiAimIgnoreToggle", {
    Title = "Anti-Aim Ignore List",
    Description = "Pause anti-aim while a chosen player is holding a tool.",
    Default = true,
    Callback = function(v)
        AA.ignoreEnabled = v
    end
})

for i = 1, 3 do
    AA.dropdowns[i] = Tabs.Combat:AddDropdown("AntiAimIgnore" .. i, {
        Title = "Ignore Player " .. i,
        Values = AA.playerList(),
        Default = 1,
        Callback = function(v)
            AA.slots[i] = v ~= "None" and Players:FindFirstChild(v) or nil
        end
    })
end

local function refreshAADropdowns()
    local list = AA.playerList()
    for i = 1, 3 do
        AA.dropdowns[i]:SetValues(list)
    end
end

Players.PlayerAdded:Connect(refreshAADropdowns)
Players.PlayerRemoving:Connect(function(player)
    for i = 1, 3 do
        if AA.slots[i] == player then AA.slots[i] = nil end
    end
    task.defer(refreshAADropdowns)
end)

Tabs.Combat:AddSection("Hitbox Expander")
Tabs.Combat:AddToggle("HitboxExpanderToggle", {
    Title = "Hitbox Expander",
    Description = "Expander.",
    Default = false,
    Callback = function(v)
        hitboxExpander.enabled = v
        if not v then restoreHitboxes() end
        Fluent:Notify({
            Title = "Hitbox Expander",
            Content = v and ("ON hitbox size: " .. hitboxExpander.size) or "OFF.",
            Duration = 3
        })
    end
})
Tabs.Combat:AddSlider("HitboxSizeSlider", {
    Title = "Hitbox Size",
    Description = "Sizes.",
    Default = 8,
    Min = 2,
    Max = 30,
    Rounding = 0,
    Callback = function(v)
        hitboxExpander.size = v
    end
})
local AutoCoinToggle = Tabs.Farming:AddToggle("AutoCoinToggle", {
 Title = "Auto Farm Coin",
 Default = false,
 Callback = function(toggle)
 AutoCoin = toggle
 if not toggle then
 local character = game.Players.LocalPlayer.Character
 if character then
 for _, part in pairs(character:GetChildren()) do
 if part:IsA("BasePart") and (part.Name == "Head" or part.Name:match("Torso")) then
 for _, child in pairs(part:GetChildren()) do
 if child.Name == "Auto Farm Gyro" or child.Name == "Auto Farm Velocity" then
 child:Destroy()
 end
 end
 end
 end
 local humanoid = character:FindFirstChildOfClass("Humanoid")
 if humanoid then
 humanoid.PlatformStand = false
 end
 end
 end
 end
})
local coinSortedList    = {}
local coinOptimizeCount = 0
local function optimizeCoinCache()
    local before = 0
    for _ in pairs(liveCoinCache) do before = before + 1 end
    local stale = 0
    for coin in pairs(liveCoinCache) do
        if not coin or not coin.Parent then
            liveCoinCache[coin] = nil
            stale = stale + 1
        end
    end
    local rescanned = 0
    for _, v in ipairs(workspace:GetDescendants()) do
        if v:IsA("BasePart") and (v.Name == "Coin_Server" or v.Name == "SnowToken") then
            if v.Parent and not liveCoinCache[v] then
                liveCoinCache[v] = true
                rescanned = rescanned + 1
            end
        end
    end
    local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    local myPos  = myRoot and myRoot.Position or Vector3.new(0, 0, 0)
    coinSortedList = {}
    for coin in pairs(liveCoinCache) do
        if coin and coin.Parent then
            table.insert(coinSortedList, {
                coin = coin,
                dist = (coin.Position - myPos).Magnitude
            })
        end
    end
    table.sort(coinSortedList, function(a, b) return a.dist < b.dist end)
    AutoCoinOperator = false
    CoinFound        = false
    CurrentTarget    = nil
    coinOptimizeCount = coinOptimizeCount + 1
    local after = 0
    for _ in pairs(liveCoinCache) do after = after + 1 end
    return before, after, stale, rescanned
end
state.roleCallbacks["CoinCacheOptimizer"] = function()
    task.spawn(function()
        task.wait(1.0)
        optimizeCoinCache()
    end)
end
Tabs.Farming:AddSection("Coin Optimizer")
Tabs.Farming:AddParagraph({
    Title = "ℹ️ Coin Optimizer",
    Content = "Optimize Coins!",
})
Tabs.Farming:AddButton({
    Title = "⚡ Optimize Coins",
    Description = "Optimizr",
    Callback = function()
        local before, after, stale, rescanned = optimizeCoinCache()
        Fluent:Notify({
            Title = "⚡ Coin Optimizer",
            Content = string.format(
                "Cache: %d → %d coins | Pruned: %d stale | Found: +%d new | Coin Optimizer | Run #%d",
                before, after, stale, rescanned, coinOptimizeCount
            ),
            Duration = 3
        })
    end
})
local function isMurdererNear(position)
 for _, player in ipairs(Players:GetPlayers()) do
 if player.Name == state.murder then
 local murdererCharacter = player.Character
 if murdererCharacter and murdererCharacter:FindFirstChild("HumanoidRootPart") then
 local distance = (position - murdererCharacter.HumanoidRootPart.Position).magnitude
 if distance <= state.murdererNearDistance then
 return true
 end
 end
 end
 end
 return false
end
local function collectGunDrop()
 if not state.autoGetGunDropEnabled or not state.gunDrop then return end
 local gunDrop = state.gunDrop
 local character = LocalPlayer.Character
 if not character then return end
 local myRoot = character:FindFirstChild("HumanoidRootPart")
 if not myRoot then return end
 local gunPart
 if gunDrop:IsA("BasePart") then
 gunPart = gunDrop
 elseif gunDrop:IsA("Model") then
 gunPart = gunDrop.PrimaryPart or gunDrop:FindFirstChildWhichIsA("BasePart")
 end
 if not gunPart then return end
 if isMurdererNear(gunPart.Position) then return end
 local pickupCFrame = myRoot.CFrame * CFrame.new(0, -2, 0)
 if gunDrop:IsA("Model") and gunDrop.PrimaryPart then
 gunDrop:SetPrimaryPartCFrame(pickupCFrame)
 else
 gunPart.CFrame = pickupCFrame
 end
 firetouchinterest(myRoot, gunPart, 0)
 task.wait(0.05)
 firetouchinterest(myRoot, gunPart, 1)
end
RunService.Heartbeat:Connect(function()
 if state.autoGetGunDropEnabled then
 collectGunDrop()
 end
end)
local DiscordSection = Tabs.Discord:AddSection("Discord Community")
Tabs.Discord:AddParagraph({
 Title = "Join Our Community",
 Content = "Join our Discord server and help us improve by suggesting new features for our script!"
})
local DiscordButton = Tabs.Discord:AddButton({
 Title = "Click to Copy Discord Invite",
 Name = "JoinDiscordButton",
 Callback = function()
 local discordLink = "https://discord.gg/3DR8b2pA2z"
 local success, err = pcall(function()
 setclipboard(discordLink)
 end)
 if success then
 Fluent:Notify({
 Title = "Success!",
 Content = "Discord invite link copied to clipboard.",
 Duration = 3
 })
 else
 Fluent:Notify({
 Title = "Error",
 Content = "Failed to copy invite link. Please try again.",
 Duration = 3
 })
 end
 end
})
local function manualGrabGun()
    local gunDrop = state.gunDrop
    if not gunDrop or not gunDrop.Parent then
        Fluent:Notify({ Title = "Grab Gun", Content = "No gun drop on the map right now.", Duration = 3 })
        return
    end
    local character = LocalPlayer.Character
    if not character then return end
    local myRoot = character:FindFirstChild("HumanoidRootPart")
    if not myRoot then return end
    local gunPart
    if gunDrop:IsA("BasePart") then
        gunPart = gunDrop
    elseif gunDrop:IsA("Model") then
        gunPart = gunDrop.PrimaryPart or gunDrop:FindFirstChildWhichIsA("BasePart")
    end
    if not gunPart then
        Fluent:Notify({ Title = "Grab Gun", Content = "Could not locate gun part.", Duration = 3 })
        return
    end
    local pickupCFrame = myRoot.CFrame * CFrame.new(0, -2, 0)
    pcall(function()
        if gunDrop:IsA("Model") and gunDrop.PrimaryPart then
            gunDrop:SetPrimaryPartCFrame(pickupCFrame)
        else
            gunPart.CFrame = pickupCFrame
        end
        firetouchinterest(myRoot, gunPart, 0)
        task.wait(0.05)
        firetouchinterest(myRoot, gunPart, 1)
    end)
    Fluent:Notify({ Title = "Grab Gun", Content = "Gun grabbed!", Duration = 2 })
end
local GrabGunGui    = Instance.new("ScreenGui")
local GrabGunFrame  = Instance.new("TextButton")
local GrabGunCorner = Instance.new("UICorner")
local GrabGunStroke = Instance.new("UIStroke")
GrabGunGui.Name            = "GrabGunGui"
GrabGunGui.ResetOnSpawn    = false
GrabGunGui.DisplayOrder    = 12
GrabGunGui.Parent          = game.CoreGui
GrabGunFrame.Name                    = "GrabGunFrame"
GrabGunFrame.Size                    = UDim2.new(0, 60, 0, 60)
GrabGunFrame.Position                = UDim2.new(0.01, 0, 0.45, 0)
GrabGunFrame.BackgroundColor3        = Color3.fromRGB(0, 120, 200)
GrabGunFrame.BackgroundTransparency  = 0.55
GrabGunFrame.BorderSizePixel         = 0
GrabGunFrame.Active                  = true
GrabGunFrame.Draggable               = true
GrabGunFrame.Visible                 = false
GrabGunFrame.Font                    = Enum.Font.GothamBold
GrabGunFrame.TextSize                = 11
GrabGunFrame.TextColor3              = Color3.fromRGB(255, 255, 255)
GrabGunFrame.Text                    = "Grab Gun"
GrabGunFrame.TextWrapped             = true
GrabGunFrame.Parent                  = GrabGunGui
GrabGunCorner.CornerRadius = UDim.new(1, 0)
GrabGunCorner.Parent       = GrabGunFrame
GrabGunStroke.Color        = Color3.fromRGB(0, 200, 255)
GrabGunStroke.Thickness    = 1.5
GrabGunStroke.Transparency = 0.40
GrabGunStroke.Parent       = GrabGunFrame
local GrabGunAspect = Instance.new("UIAspectRatioConstraint")
GrabGunAspect.AspectRatio = 1
GrabGunAspect.Parent = GrabGunFrame
GrabGunFrame.MouseButton1Click:Connect(function()
    manualGrabGun()
    GrabGunFrame.BackgroundColor3 = Color3.fromRGB(0, 220, 100)
    task.wait(0.18)
    GrabGunFrame.BackgroundColor3 = Color3.fromRGB(0, 120, 200)
end)
local gunDropIndicator = Instance.new("Frame")
gunDropIndicator.Size             = UDim2.new(0, 8, 0, 8)
gunDropIndicator.Position         = UDim2.new(1, -10, 0, 2)
gunDropIndicator.BackgroundColor3 = Color3.fromRGB(255, 60, 60)
gunDropIndicator.BorderSizePixel  = 0
gunDropIndicator.Parent           = GrabGunFrame
local GunDotCorner = Instance.new("UICorner")
GunDotCorner.CornerRadius = UDim.new(1, 0)
GunDotCorner.Parent = gunDropIndicator
task.spawn(function()
    while true do
        task.wait(0.25)
        if GrabGunFrame.Visible then
            gunDropIndicator.BackgroundColor3 = (state.gunDrop and state.gunDrop.Parent)
                and Color3.fromRGB(0, 255, 120)
                or  Color3.fromRGB(255, 60, 60)
        end
    end
end)
Tabs.World:AddSection("Gun Drop")
Tabs.World:AddParagraph({
    Title = "Gun Drop Tools",
    Content = "Grabs Gun."
})
Tabs.World:AddToggle("AutoGetGunDropToggle", {
    Title = "Auto Grab Gun Drop",
    Description = "Automatically grabs the dropped gun the moment it appears on the map. Skips if the murderer is standing next to it.",
    Default = false,
    Callback = function(toggle)
        state.autoGetGunDropEnabled = toggle
        Fluent:Notify({
            Title = "Auto Grab Gun Drop",
            Content = toggle
                and "ON — will auto-grab any gun drop."
                or  "OFF.",
            Duration = 3
        })
    end
})
Tabs.World:AddToggle("BindGrabGunToggle", {
    Title = "Show Grab Gun Button (Draggable)",
    Description = "Show",
    Default = false,
    Callback = function(v)
        GrabGunFrame.Visible = v
        Fluent:Notify({
            Title = "Grab Gun Button",
            Content = v
                and "Button visible — drag it anywhere on screen."
                or  "Button hidden.",
            Duration = 3
        })
    end
})
Tabs.World:AddButton({
    Title = "Grab Gun Now",
    Name = "ManualGrabGunBtn",
    Callback = function()
        manualGrabGun()
    end
})
Tabs.World:AddSection("Movement")
Tabs.World:AddToggle("NoclipToggle", {
    Title = "Noclip",
    Description = "Walk through walls. Turns off automatically if you die.",
    Default = false,
    Callback = function(v)
        if v then
            RunService.RenderStepped:Connect(function()
                if not v then return end
                local char = LocalPlayer.Character
                if not char then return end
                pcall(function()
                    for _, part in pairs(char:GetChildren()) do
                        if part:IsA("BasePart") and part.CanCollide then
                            part.CanCollide = false
                        end
                    end
                end)
            end)
            Fluent:Notify({ Title = "Noclip", Content = "Noclip ON.", Duration = 3 })
        else
            Fluent:Notify({ Title = "Noclip", Content = "Noclip OFF.", Duration = 3 })
        end
    end
})
local worldWalkSpeed = 16
Tabs.World:AddSlider("WalkSpeedSlider", {
    Title = "Walk Speed",
    Description = "Adjust your character's movement speed.",
    Default = 16,
    Min = 4,
    Max = 100,
    Rounding = 0,
    Callback = function(v)
        worldWalkSpeed = v
        local char = LocalPlayer.Character
        local hum  = char and char:FindFirstChild("Humanoid")
        if hum then hum.WalkSpeed = v end
    end
})
LocalPlayer.CharacterAdded:Connect(function(char)
    local hum = char:WaitForChild("Humanoid", 5)
    if hum then hum.WalkSpeed = worldWalkSpeed end
end)
Tabs.World:AddSlider("JumpPowerSlider", {
    Title = "Jump Power",
    Description = "Adjust your character's jump height.",
    Default = 50,
    Min = 10,
    Max = 250,
    Rounding = 0,
    Callback = function(v)
        local char = LocalPlayer.Character
        local hum  = char and char:FindFirstChild("Humanoid")
        if hum then hum.JumpPower = v end
    end
})
Tabs.World:AddSection("Murderer Dodge")
Tabs.World:AddToggle("AutoDodgeMurdererToggle", {
    Title = "Auto Dodge Murderer",
    Description = "When the murderer get near, instantly teleports you away.",
    Default = false,
    Callback = function(v)
        if v then
            RunService.Heartbeat:Connect(function()
                if not v then return end
                local murderer = GetMurderer()
                if not murderer or not murderer.Character then return end
                local mRoot = murderer.Character:FindFirstChild("HumanoidRootPart")
                local myChar = LocalPlayer.Character
                local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
                if not mRoot or not myRoot then return end
                local dist = (mRoot.Position - myRoot.Position).Magnitude
                if dist <= 15 then
                    local dir = (myRoot.Position - mRoot.Position).Unit
                    myRoot.CFrame = CFrame.new(myRoot.Position + dir * 25)
                end
            end)
            Fluent:Notify({ Title = "Auto Dodge", Content = "Auto Dodge ON — you will dodge when murderer gets close.", Duration = 3 })
        else
            Fluent:Notify({ Title = "Auto Dodge", Content = "Auto Dodge OFF.", Duration = 3 })
        end
    end
})
Tabs.World:AddToggle("AutoDodgeKnivesToggle", {
    Title = "Auto Dodge Knives",
    Description = "Dodge.",
    Default = false,
    Callback = function(v)
        if v then
            workspace.ChildAdded:Connect(function(child)
                if not v then return end
                if child.Name ~= "Knife" and not child.Name:lower():find("knife") then return end
                local myChar = LocalPlayer.Character
                local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
                if not myRoot then return end
                task.wait(0.05)
                myRoot.CFrame = myRoot.CFrame * CFrame.new(0, 0, 20)
            end)
            Fluent:Notify({ Title = "Auto Dodge Knives", Content = "ON — will teleport away from incoming knives.", Duration = 3 })
        else
            Fluent:Notify({ Title = "Auto Dodge Knives", Content = "OFF.", Duration = 3 })
        end
    end
})
Tabs.World:AddSection("World Utilities")
Tabs.World:AddToggle("XRayToggle", {
    Title = "X-Ray",
    Description = "X ray",
    Default = false,
    Callback = function(v)
        for _, obj in pairs(workspace:GetDescendants()) do
            if obj:IsA("BasePart") then
                local isChar = obj.Parent:FindFirstChild("Humanoid") or obj.Parent.Parent:FindFirstChild("Humanoid")
                if not isChar then
                    obj.LocalTransparencyModifier = v and 0.75 or 0
                end
            end
        end
        Fluent:Notify({ Title = "X-Ray", Content = v and "X-Ray ON." or "X-Ray OFF.", Duration = 2 })
    end
})
local hitboxExpander = { enabled = false, size = 8 }
local hitboxOriginals = {}
local function applyHitboxes()
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local char = player.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if root then
                if not hitboxOriginals[player.Name] then
                    hitboxOriginals[player.Name] = root.Size
                end
                root.Size = Vector3.new(hitboxExpander.size, hitboxExpander.size, hitboxExpander.size)
            end
        end
    end
end
local function restoreHitboxes()
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local char = player.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if root and hitboxOriginals[player.Name] then
                root.Size = hitboxOriginals[player.Name]
            end
        end
    end
    hitboxOriginals = {}
end
local antiFling = { enabled = false }
local FLING_THRESHOLD = 80
local antiVoid = {
    enabled     = false,
    safePos     = nil,
    VOID_Y      = -100,
    SAFE_Y      = -50
}
local godMode = { enabled = false }
RunService.Heartbeat:Connect(function()
    local char   = LocalPlayer.Character
    local myRoot = char and char:FindFirstChild("HumanoidRootPart")
    if godMode.enabled and char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health > 0 then hum.Health = hum.MaxHealth end
    end
    if hitboxExpander.enabled then applyHitboxes() end
    if antiFling.enabled and myRoot then
        pcall(function()
            local vel = myRoot.AssemblyLinearVelocity
            if vel.Magnitude > FLING_THRESHOLD then
                myRoot.AssemblyLinearVelocity = Vector3.zero
            end
        end)
    end
    if antiVoid.enabled and myRoot then
        local pos = myRoot.Position
        if pos.Y > antiVoid.SAFE_Y then
            antiVoid.safePos = myRoot.CFrame
        elseif pos.Y < antiVoid.VOID_Y then
            myRoot.CFrame = antiVoid.safePos or CFrame.new(0, 10, 0)
        end
    end
end)
Tabs.World:AddSection("Anti-Fling")
Tabs.World:AddToggle("AntiFlingToggle", {
    Title = "Anti-Fling",
    Description = "antifling " .. FLING_THRESHOLD .. "anti .",
    Default = false,
    Callback = function(v)
        antiFling.enabled = v
        Fluent:Notify({
            Title = "Anti-Fling",
            Content = v and "ON " or "OFF.",
            Duration = 3
        })
    end
})
Tabs.World:AddSection("Anti-Void")
Tabs.World:AddToggle("AntiVoidToggle", {
    Title = "Anti-Void",
    Description = "If you fall below Y = " .. antiVoid.VOID_Y .. " studs, you're instantly teleported back to your last safe position.",
    Default = false,
    Callback = function(v)
        antiVoid.enabled = v
        if v then antiVoid.safePos = nil end
        Fluent:Notify({
            Title = "Anti-Void",
            Content = v and "ON — void detection active." or "OFF.",
            Duration = 3
        })
    end
})
Tabs.Premium:AddSection("Freemium Silent Aim")
Tabs.Premium:AddParagraph({
    Title   = "✅ All Features Here Are Free!",
    Content = "Every feature on this tab is completely FREE — Silent Aim, Piercing Bullet, Laser Beam, Speed Glitch and more. No paywall, ever. Join the Discord for updates!"
})
Tabs.Premium:AddParagraph({
    Title = "What Is Premium Silent Aim?",
    Content = "This Premium Is Free for Beta Testing!"
})
Tabs.Premium:AddParagraph({
    Title = "How To Use",
    Content = "Aim button Appears"
})
Tabs.Premium:AddToggle("PremiumSilentAimToggle", {
    Title = "Freemium Silent Aim",
    Description = ".",
    Default = false,
    Callback = function(v)
        premiumSilentAim.enabled = v
        PremiumAimButton.Visible = v
        Fluent:Notify({
            Title = "Freemium Silent Aim",
            Content = v
                and "ENABLED — tap the AIM button on screen to shoot."
                or  "Premium Silent Aim DISABLED.",
            Duration = 3
        })
    end
})
Tabs.Premium:AddToggle("PiercingBulletToggle", {
    Title       = "🔫 Piercing Bullet",
    Description = "ON: AIM button fires through walls. OFF: normal physics shot.",
    Default     = false,
    Callback    = function(v)
        piercingBullet.enabled = v
        Fluent:Notify({Title="🔫 Piercing Bullet",
            Content=v and "ON — fires through walls." or "OFF — normal shot.",Duration=3})
    end
})
Tabs.Premium:AddButton({
    Title = "Shoot Murderer",
    Name = "PremiumShootButton",
    Callback = function()
        if not premiumSilentAim.enabled then
            Fluent:Notify({
                Title = " Premium Aim",
                Content = "Enable 'Premium Silent Aim' toggle first!",
                Duration = 3
            })
            return
        end
        local murderer = GetMurderer()
        if murderer then
            doFreemiumShot(murderer)
        else
            Fluent:Notify({
                Title = " Premium Aim",
                Content = "No murderer detected yet.",
                Duration = 3
            })
        end
    end
})
local speedGlitch, sgDestroy
Tabs.Premium:AddSection("Speed Glitch")
Tabs.Premium:AddParagraph({
    Title = "DO NOTT USE THIS",
    Content = "DONT USE THIS"
})
Tabs.Premium:AddToggle("SpeedGlitchToggle", {
    Title = "Enable Speed Glitch",
    Description = "Activates when you jump + strafe sideways. Speed fades smoothly on landing.",
    Default = false,
    Callback = function(v)
        speedGlitch.enabled = v
        if not v then sgDestroy() end
        Fluent:Notify({
            Title = "Speed Glitch",
            Content = v and ("ON — boost: " .. speedGlitch.speed .. " studs/s") or "OFF.",
            Duration = 3
        })
    end
})
Tabs.Premium:AddSlider("SpeedGlitchSpeedSlider", {
    Title = "Glitch Speed",
    Description = "How fast you move during the glitch.",
    Default = 60,
    Min = 20,
    Max = 200,
    Rounding = 0,
    Callback = function(v)
        speedGlitch.speed = v
    end
})
Tabs.Premium:AddSlider("SpeedGlitchDecaySlider", {
    Title = "Brake Smoothness",
    Description = "Ho",
    Default = 350,
    Min = 50,
    Max = 1000,
    Rounding = 0,
    Callback = function(v)
        speedGlitch.decayTime = v / 1000
    end
})
speedGlitch = {
    enabled   = false,
    speed     = 60,
    decayTime = 0.35,
}
local sgLinVel  = nil
local sgAttach  = nil
local sgCurrent = Vector3.zero
local function sgBuild(root)
    if sgAttach and sgAttach.Parent then return true end
    if sgAttach then pcall(function() sgAttach:Destroy() end) end
    if sgLinVel then pcall(function() sgLinVel:Destroy() end) end
    sgAttach = nil; sgLinVel = nil
    local ok = pcall(function()
        sgAttach = Instance.new("Attachment")
        sgAttach.Name   = "SGAttach"
        sgAttach.Parent = root
        sgLinVel = Instance.new("LinearVelocity")
        sgLinVel.Name                   = "SGVelocity"
        sgLinVel.Attachment0            = sgAttach
        sgLinVel.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
        sgLinVel.MaxForce               = 8e4
        sgLinVel.RelativeTo             = Enum.ActuatorRelativeTo.World
        sgLinVel.VectorVelocity         = Vector3.zero
        sgLinVel.Parent                 = root
    end)
    return ok and sgAttach ~= nil
end
sgDestroy = function()
    pcall(function() if sgLinVel then sgLinVel:Destroy() end end)
    pcall(function() if sgAttach then sgAttach:Destroy() end end)
    sgLinVel  = nil
    sgAttach  = nil
    sgCurrent = Vector3.zero
end
RunService.Heartbeat:Connect(function(dt)
    if not speedGlitch.enabled then
        if sgAttach then sgDestroy() end
        return
    end
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local hum  = char and char:FindFirstChildOfClass("Humanoid")
    if not root or not hum then
        if sgAttach then sgDestroy() end
        return
    end
    if not sgBuild(root) then return end
    local moveDir = hum.MoveDirection
    local camRight = workspace.CurrentCamera.CFrame.RightVector
    local lateral  = (moveDir.Magnitude > 0.05)
                     and math.abs(moveDir:Dot(camRight))
                     or 0
    local isSideStrafing = lateral > 0.25 and moveDir.Magnitude > 0.1
    if isSideStrafing then
        local target = Vector3.new(
            moveDir.X * speedGlitch.speed,
            0,
            moveDir.Z * speedGlitch.speed
        )
        sgCurrent = sgCurrent:Lerp(target, math.min(dt * 12, 1))
    else
        local alpha = 1 - math.exp(-dt / math.max(speedGlitch.decayTime, 0.01))
        sgCurrent = sgCurrent:Lerp(Vector3.zero, math.min(alpha * 3.5, 1))
    end
    pcall(function()
        sgLinVel.VectorVelocity = sgCurrent
    end)
end)

Tabs.Premium:AddSection("Laser Beam")
Tabs.Premium:AddToggle("LaserBeamToggle", {
    Title="Enable Laser Beam", Description="Colors tracer beam on every shot.",
    Default=false,
    Callback=function(v)
        laserBeamEnabled = v
        if not v then laserRainbow = false end
    end
})
Tabs.Premium:AddDropdown("LaserBeamColorDropdown", {
    Title="Beam Color",
    Values={"Golden (Default)","Red","Green","Blue","Cyan","Purple","White","Rainbow"},
    Default="Red",
    Callback=function(v)
        laserRainbow=false
        if v=="Golden (Default)" then laserBeamColor=Color3.fromRGB(255,200,60)
        elseif v=="Red"     then laserBeamColor=Color3.fromRGB(255,30,30)
        elseif v=="Green"   then laserBeamColor=Color3.fromRGB(0,255,80)
        elseif v=="Blue"    then laserBeamColor=Color3.fromRGB(30,100,255)
        elseif v=="Cyan"    then laserBeamColor=Color3.fromRGB(0,255,255)
        elseif v=="Purple"  then laserBeamColor=Color3.fromRGB(180,0,255)
        elseif v=="White"   then laserBeamColor=Color3.fromRGB(255,255,255)
        elseif v=="Rainbow" then laserRainbow=true end
    end
})

SaveManager:SetLibrary(Fluent)
InterfaceManager:SetLibrary(Fluent)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({})
InterfaceManager:SetFolder("Mm2")
SaveManager:SetFolder("notasingleshitcomingfromyourmouth")
InterfaceManager:BuildInterfaceSection(Tabs.Settings)
SaveManager:BuildConfigSection(Tabs.Settings)
Window:SelectTab(1)
Fluent:Notify({
 Title = "Murder Mystery By Azzakirms",
 Content = "Script Initialized",
 Duration = 5
})
SaveManager:LoadAutoloadConfig()
