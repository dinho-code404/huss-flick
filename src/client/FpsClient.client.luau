-- FpsClient.client.luau
-- Birinchi shaxs (FP), scope (RMB), otish (LMB), dash (Shift),
-- crosshair/HUD, kill popup va HUSS ovozi (har bir kill'da).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera
local playerGui = player:WaitForChild("PlayerGui")

print("[HussFlick] Client boshlandi")

-- FP kamerani DARHOL yoqamiz (keyingi WaitForChild'lar qotib qolsa ham kamera ishlasin)
local function applyFirstPerson(character)
	player.CameraMaxZoomDistance = 0.5
	player.CameraMinZoomDistance = 0.5
	local head = character:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		head.LocalTransparencyModifier = 1
	end
	print("[HussFlick] FP kamera yoqildi")
end
if player.Character then
	applyFirstPerson(player.Character)
end
player.CharacterAdded:Connect(applyFirstPerson)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local FireRemote = Remotes:WaitForChild("Fire")
local KillConfirmed = Remotes:WaitForChild("KillConfirmed")
local TracerRemote = Remotes:WaitForChild("Tracer")

local Config = require(ReplicatedStorage:WaitForChild("FlickConfig"))
print("[HussFlick] Remotes va Config keldi")

----------------------------------------------------------------
-- Huss ovozi (AudioPlayer + Wire -> AudioDeviceOutput)
----------------------------------------------------------------
local hussPlayer = nil
local rawId = Config.HussSoundAssetId
if rawId ~= "" then
	local asset = rawId
	if not string.find(rawId, "^rbxassetid://") then
		asset = "rbxassetid://" .. rawId
	end
	hussPlayer = Instance.new("AudioPlayer")
	hussPlayer.Asset = asset
	hussPlayer.Volume = 1
	hussPlayer.AutoLoad = true
	hussPlayer.Parent = Workspace

	local deviceOutput = Instance.new("AudioDeviceOutput")
	deviceOutput.Parent = Workspace

	local wire = Instance.new("Wire")
	wire.SourceInstance = hussPlayer
	wire.TargetInstance = deviceOutput
	wire.Parent = Workspace
else
	warn("[HussFlick] Huss asset ID yo'q: FlickConfig.HussSoundAssetId ga upload qilingan ID ni yozing")
end

----------------------------------------------------------------
-- HUD: crosshair, scope pardalari, kill popup, statistika
----------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "HussHUD"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local function makeLabel(name, pos, size, text, fontSize)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = pos
	label.Size = size
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.Text = text
	if fontSize then
		label.TextScaled = false
		label.TextSize = fontSize
	end
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.fromRGB(0, 0, 0)
	stroke.Parent = label
	label.Parent = gui
	return label
end

-- markaz nuqta (crosshair)
local dot = Instance.new("Frame")
dot.Name = "CrosshairDot"
dot.AnchorPoint = Vector2.new(0.5, 0.5)
dot.Position = UDim2.fromScale(0.5, 0.5)
dot.Size = UDim2.fromOffset(6, 6)
dot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
dot.BorderSizePixel = 0
dot.Parent = gui
local dotCorner = Instance.new("UICorner")
dotCorner.CornerRadius = UDim2.fromScale(1, 1)
dotCorner.Parent = dot

-- scope pardalari (4 ta qora to'rtburchak)
local function makeScopeBar(name, anchor, pos)
	local bar = Instance.new("Frame")
	bar.Name = name
	bar.AnchorPoint = anchor
	bar.Position = pos
	bar.Size = UDim2.fromScale(0, 0)
	bar.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	bar.BorderSizePixel = 0
	bar.Parent = gui
	return bar
end
local scopeTop = makeScopeBar("ScopeTop", Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0))
local scopeBottom = makeScopeBar("ScopeBottom", Vector2.new(0.5, 1), UDim2.fromScale(0.5, 1))
local scopeLeft = makeScopeBar("ScopeLeft", Vector2.new(0, 0.5), UDim2.fromScale(0, 0.5))
local scopeRight = makeScopeBar("ScopeRight", Vector2.new(1, 0.5), UDim2.fromScale(1, 0.5))

local scopeBars = {
	{ Bar = scopeTop, ScopedSize = UDim2.fromScale(1, 0.34) },
	{ Bar = scopeBottom, ScopedSize = UDim2.fromScale(1, 0.34) },
	{ Bar = scopeLeft, ScopedSize = UDim2.fromScale(0.34, 1) },
	{ Bar = scopeRight, ScopedSize = UDim2.fromScale(0.34, 1) },
}

local activeScopeTween = nil
local function setScope(scoped)
	if activeScopeTween then
		activeScopeTween:Cancel()
	end
	for _, entry in ipairs(scopeBars) do
		local target = scoped and entry.ScopedSize or UDim2.fromScale(0, 0)
		local tween = TweenService:Create(entry.Bar, TweenInfo.new(0.08), { Size = target })
		tween:Play()
		activeScopeTween = tween
	end
	local fovTween = TweenService:Create(camera, TweenInfo.new(0.08), {
		FieldOfView = scoped and Config.ScopeFov or Config.DefaultFov,
	})
	fovTween:Play()
	activeScopeTween = fovTween
end

-- kill popup
local popup = makeLabel("KillPopup", UDim2.fromScale(0.5, 0.62), UDim2.fromScale(0.45, 0.09), "")
popup.TextTransparency = 1
popup.TextColor3 = Color3.fromRGB(255, 220, 80)
local popupTween = nil
local function showPopup(text)
	popup.Text = text
	popup.TextTransparency = 0
	if popupTween then
		popupTween:Cancel()
	end
	popupTween = TweenService:Create(popup, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 1, false, 0.6), {
		TextTransparency = 1,
	})
	popupTween:Play()
end

-- statistika va maslahat
local statsLabel = makeLabel("Stats", UDim2.fromScale(0.5, 0.06), UDim2.fromScale(0.5, 0.05), "Kill: 0   $: 0   Streak: 0")
local hintLabel = makeLabel("Hint", UDim2.fromScale(0.5, 0.96), UDim2.fromScale(0.6, 0.04), "LMB otish · RMB scope · Shift dash", 16)
hintLabel.TextColor3 = Color3.fromRGB(220, 220, 220)

local leaderstats = player:WaitForChild("leaderstats")
local killsValue = leaderstats:WaitForChild("Kills")
local cashValue = leaderstats:WaitForChild("Cash")
local streakValue = leaderstats:WaitForChild("Streak")
local function refreshStats()
	statsLabel.Text = string.format("Kill: %d    $: %d    Streak: %d", killsValue.Value, cashValue.Value, streakValue.Value)
end
killsValue.Changed:Connect(refreshStats)
cashValue.Changed:Connect(refreshStats)
streakValue.Changed:Connect(refreshStats)
refreshStats()

----------------------------------------------------------------
-- Personaj: FP kamera, boshini yashirish
----------------------------------------------------------------
local function onCharacter(character)
	player.CameraMaxZoomDistance = 0.5
	player.CameraMinZoomDistance = 0.5
	camera.FieldOfView = Config.DefaultFov
	setScope(false)

	local head = character:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		head.LocalTransparencyModifier = 1
	end
end

if player.Character then
	onCharacter(player.Character)
end
player.CharacterAdded:Connect(onCharacter)

----------------------------------------------------------------
-- Otish, scope, dash
----------------------------------------------------------------
local function hasSniperEquipped()
	local character = player.Character
	return character and character:FindFirstChild("HussSniper") ~= nil
end

local lastShotAt = 0
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end

	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		if not hasSniperEquipped() then
			return
		end
		local now = os.clock()
		if now - lastShotAt < Config.FireCooldown then
			return
		end
		lastShotAt = now
		FireRemote:FireServer(camera.CFrame.LookVector)
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
		if hasSniperEquipped() then
			setScope(true)
		end
	elseif input.KeyCode == Enum.KeyCode.LeftShift then
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 then
			task.spawn(function()
				humanoid.WalkSpeed = 32
				task.wait(0.22)
				if humanoid.Health > 0 then
					humanoid.WalkSpeed = 16
				end
			end)
		end
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		setScope(false)
	end
end)

----------------------------------------------------------------
-- Tracer va kill tasdiqi (huss!)
----------------------------------------------------------------
TracerRemote.OnClientEvent:Connect(function(origin, endPos)
	local length = (endPos - origin).Magnitude
	if length < 0.1 then
		return
	end
	local part = Instance.new("Part")
	part.Name = "Tracer"
	part.Size = Vector3.new(0.12, 0.12, length)
	part.CFrame = CFrame.lookAt((origin + endPos) / 2, endPos)
	part.Color = Color3.fromRGB(255, 230, 120)
	part.Material = Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = false
	part.Parent = Workspace
	Debris:AddItem(part, 0.07)
end)

KillConfirmed.OnClientEvent:Connect(function(isHeadshot, cash, streak)
	local text = (isHeadshot and "HEADSHOT " or "") .. "+$" .. tostring(cash) .. "  HUSS!"
	if streak and streak >= 2 then
		text = text .. "  x" .. tostring(streak)
	end
	showPopup(text)

	if hussPlayer then
		if hussPlayer.IsPlaying then
			hussPlayer:Stop()
		end
		hussPlayer.TimePosition = 0
		hussPlayer:Play()
	end
end)

print("[HussFlick] Client tayyor")
