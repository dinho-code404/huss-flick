-- GameServer.server.luau
-- Botlar (dushmanlar), sniper quroli, otish (server raycast bilan tekshiradi),
-- kill/huss mukofoti: tana $5, bosh $10, streak. Otish cooldown - reload yo'q.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("FlickConfig"))

-- Remote'lar
local oldFolder = ReplicatedStorage:FindFirstChild("Remotes")
if oldFolder then
	oldFolder:Destroy()
end
local Remotes = Instance.new("Folder")
Remotes.Name = "Remotes"
Remotes.Parent = ReplicatedStorage

local FireRemote = Instance.new("RemoteEvent")
FireRemote.Name = "Fire"
FireRemote.Parent = Remotes

local KillConfirmed = Instance.new("RemoteEvent")
KillConfirmed.Name = "KillConfirmed"
KillConfirmed.Parent = Remotes

local TracerRemote = Instance.new("RemoteEvent")
TracerRemote.Name = "Tracer"
TracerRemote.Parent = Remotes

----------------------------------------------------------------
-- Qurol (Tool shabloni)
----------------------------------------------------------------
local function weldTo(part, handle)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = handle
	weld.Part1 = part
	weld.Parent = part
end

local function makeToolTemplate()
	local tool = Instance.new("Tool")
	tool.Name = "HussSniper"
	tool.CanBeDropped = false
	tool.ManualActivation = true

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.45, 0.9, 0.45)
	handle.Color = Color3.fromRGB(35, 35, 45)
	handle.Material = Enum.Material.Metal
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool

	local function toolPart(name, size, cf, color, shape)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = Enum.Material.Metal
		p.CanCollide = false
		p.Massless = true
		if shape then
			p.Shape = shape
		end
		p.Parent = tool
		weldTo(p, handle)
		return p
	end

	-- tanа va miltiq (oldinga -Z)
	toolPart("Body", Vector3.new(0.4, 0.55, 3.2), CFrame.new(0, 0.28, -1.4), Color3.fromRGB(45, 45, 58))
	toolPart("Barrel", Vector3.new(4.2, 0.28, 0.28), CFrame.new(0, 0.42, -3.4) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(25, 25, 32), Enum.PartType.Cylinder)
	toolPart("Scope", Vector3.new(1.3, 0.34, 0.34), CFrame.new(0, 0.75, -0.9) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(15, 15, 20), Enum.PartType.Cylinder)
	toolPart("Stock", Vector3.new(0.38, 0.8, 1.1), CFrame.new(0, -0.05, 0.9), Color3.fromRGB(90, 60, 40))

	tool.Parent = ReplicatedStorage
	return tool
end

local ToolTemplate = makeToolTemplate()

----------------------------------------------------------------
-- Botlar
----------------------------------------------------------------
local WAYPOINTS = {
	Vector3.new(-40, 0, -30), Vector3.new(35, 0, -35), Vector3.new(0, 0, 0),
	Vector3.new(-35, 0, 35), Vector3.new(45, 0, 30), Vector3.new(0, 0, -50),
	Vector3.new(-50, 0, 0), Vector3.new(50, 0, -5), Vector3.new(-10, 0, 50),
	Vector3.new(20, 0, 50),
}
local SPAWN_PADS = {
	Vector3.new(-55, 0, -55), Vector3.new(55, 0, -55),
	Vector3.new(-55, 0, 55), Vector3.new(55, 0, 55), Vector3.new(0, 0, 0),
}

local bots = {} -- {Model, Target, Speed, Dead}

local function botPart(parent, name, size, pos, color)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = CFrame.new(pos)
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.Parent = parent
	return p
end

local function spawnBot()
	local model = Instance.new("Model")
	model.Name = "Bot"
	model:SetAttribute("IsBot", true)

	local skin = Color3.fromRGB(245, 205, 160)
	botPart(model, "LegL", Vector3.new(0.9, 2, 0.9), Vector3.new(-0.5, 1, 0), Color3.fromRGB(40, 40, 50))
	botPart(model, "LegR", Vector3.new(0.9, 2, 0.9), Vector3.new(0.5, 1, 0), Color3.fromRGB(40, 40, 50))
	botPart(model, "Torso", Vector3.new(2, 2.2, 1), Vector3.new(0, 3.1, 0), Color3.fromRGB(215, 60, 50))
	botPart(model, "ArmL", Vector3.new(0.7, 2, 0.7), Vector3.new(-1.45, 3.2, 0), Color3.fromRGB(215, 60, 50))
	botPart(model, "ArmR", Vector3.new(0.7, 2, 0.7), Vector3.new(1.45, 3.2, 0), Color3.fromRGB(215, 60, 50))
	local head = botPart(model, "Head", Vector3.new(1.4, 1.4, 1.4), Vector3.new(0, 4.9, 0), skin)
	botPart(model, "Cap", Vector3.new(1.55, 0.45, 1.55), Vector3.new(0, 5.8, 0), Color3.fromRGB(30, 30, 40))
	-- ko'zlar (-Z)
	local black = Color3.fromRGB(20, 20, 20)
	botPart(model, "EyeL", Vector3.new(0.22, 0.3, 0.1), Vector3.new(-0.32, 5.0, -0.72), black).CanCollide = false
	botPart(model, "EyeR", Vector3.new(0.22, 0.3, 0.1), Vector3.new(0.32, 5.0, -0.72), black).CanCollide = false

	local pad = SPAWN_PADS[math.random(1, #SPAWN_PADS)]
	model:PivotTo(CFrame.new(pad + Vector3.new(math.random(-4, 4), 0, math.random(-4, 4))))
	model.Parent = Workspace

	table.insert(bots, {
		Model = model,
		Target = WAYPOINTS[math.random(1, #WAYPOINTS)],
		Speed = Config.BotSpeed + math.random(-2, 3),
		Dead = false,
	})
end

for _ = 1, Config.BotCount do
	spawnBot()
end

RunService.Heartbeat:Connect(function(dt)
	for _, bot in ipairs(bots) do
		if not bot.Dead and bot.Model.Parent then
			local pos = bot.Model:GetPivot().Position
			local flat = Vector3.new(bot.Target.X - pos.X, 0, bot.Target.Z - pos.Z)
			if flat.Magnitude < 3 then
				bot.Target = WAYPOINTS[math.random(1, #WAYPOINTS)]
			else
				local newPos = pos + flat.Unit * math.min(bot.Speed * dt, flat.Magnitude)
				bot.Model:PivotTo(CFrame.lookAt(newPos, newPos + flat.Unit))
			end
		end
	end
end)

----------------------------------------------------------------
-- Kill mukofoti
----------------------------------------------------------------
local function creditKill(killer, isHeadshot)
	local stats = killer:FindFirstChild("leaderstats")
	if not stats then
		return 0, 0
	end
	local cash = isHeadshot and Config.CashHead or Config.CashBody
	stats.Kills.Value += 1
	stats.Cash.Value += cash
	stats.Streak.Value += 1
	KillConfirmed:FireClient(killer, isHeadshot, cash, stats.Streak.Value)
	return cash, stats.Streak.Value
end

local function killBot(bot, hitDirection, killer, isHeadshot)
	bot.Dead = true
	local model = bot.Model
	model:SetAttribute("IsBot", false)
	creditKill(killer, isHeadshot)

	-- o'lim effekti: bo'laklar uchib ketadi
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = false
			descendant.CanCollide = true
			descendant.Massless = false
			descendant.AssemblyLinearVelocity = Vector3.new(math.random(-14, 14), math.random(14, 26), math.random(-14, 14)) + hitDirection * 12
			descendant.AssemblyAngularVelocity = Vector3.new(math.random(-10, 10), math.random(-10, 10), math.random(-10, 10))
		end
	end

	task.delay(1.4, function()
		if model.Parent then
			model:Destroy()
		end
	end)
	task.delay(2, function()
		spawnBot()
	end)
end

----------------------------------------------------------------
-- Otish: klient yo'nalish yuboradi, server raycast bilan tekshiradi
----------------------------------------------------------------
local lastFire = {}

FireRemote.OnServerEvent:Connect(function(player, direction)
	if typeof(direction) ~= "Vector3" or direction.Magnitude < 0.5 then
		return
	end
	direction = direction.Unit

	local now = os.clock()
	if lastFire[player] and now - lastFire[player] < Config.FireCooldown then
		return
	end
	lastFire[player] = now

	local character = player.Character
	if not character then
		return
	end
	local head = character:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return
	end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.IgnoreWater = true

	local origin = head.Position
	local result = Workspace:Raycast(origin, direction * 600, params)
	local endPos = result and result.Position or (origin + direction * 600)
	TracerRemote:FireAllClients(origin, endPos)

	if not result then
		return
	end

	local hitPart = result.Instance
	local model = hitPart:FindFirstAncestorOfClass("Model")
	if not model then
		return
	end
	local isHeadshot = hitPart.Name == "Head"

	if model:GetAttribute("IsBot") then
		for _, bot in ipairs(bots) do
			if bot.Model == model and not bot.Dead then
				killBot(bot, direction, player, isHeadshot)
				break
			end
		end
	else
		local victim = Players:GetPlayerFromCharacter(model)
		if victim and victim ~= player then
			local victimHumanoid = model:FindFirstChildOfClass("Humanoid")
			if victimHumanoid and victimHumanoid.Health > 0 then
				victimHumanoid.Health = 0
				creditKill(player, isHeadshot)
			end
		end
	end
end)

----------------------------------------------------------------
-- O'yinchilar: statistika + qurol
----------------------------------------------------------------
Players.PlayerAdded:Connect(function(player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, name in ipairs({ "Kills", "Cash", "Streak" }) do
		local value = Instance.new("IntValue")
		value.Name = name
		value.Value = 0
		value.Parent = stats
	end
	stats.Parent = player

	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid")
		humanoid.Died:Connect(function()
			stats.Streak.Value = 0
		end)

		task.wait(0.2)
		if character.Parent then
			local tool = ToolTemplate:Clone()
			tool.Parent = player:WaitForChild("Backpack")
			character:EquipTool(tool)
		end
	end)
end)

print("[HussFlick] Server tayyor, botlar: " .. Config.BotCount)
