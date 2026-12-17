-- ArenaBuilder.server.luau: HUSS FLICK arenasi (Play'da quriladi)

local Workspace = game:GetService("Workspace")

for _, name in ipairs({ "Arena", "Baseplate", "SpawnLocation" }) do
	local old = Workspace:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end

local Arena = Instance.new("Folder")
Arena.Name = "Arena"
Arena.Parent = Workspace

local function box(parent, name, size, pos, color, material, yawDeg)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = CFrame.new(pos) * CFrame.Angles(0, math.rad(yawDeg or 0), 0)
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.Parent = parent
	return p
end

local wallColor = Color3.fromRGB(150, 155, 170)
local darkColor = Color3.fromRGB(70, 75, 90)
local accentColor = Color3.fromRGB(200, 60, 60)

-- Yer va devorlar
box(Arena, "Ground", Vector3.new(140, 1, 140), Vector3.new(0, -0.45, 0), Color3.fromRGB(125, 130, 140), Enum.Material.Concrete)
box(Arena, "WallN", Vector3.new(140, 14, 2), Vector3.new(0, 7, -70), wallColor)
box(Arena, "WallS", Vector3.new(140, 14, 2), Vector3.new(0, 7, 70), wallColor)
box(Arena, "WallW", Vector3.new(2, 14, 140), Vector3.new(-70, 7, 0), wallColor)
box(Arena, "WallE", Vector3.new(2, 14, 140), Vector3.new(70, 7, 0), wallColor)
-- yuqori belbog'lar (rang)
box(Arena, "TrimN", Vector3.new(140, 1.5, 2.4), Vector3.new(0, 13, -70), accentColor)
box(Arena, "TrimS", Vector3.new(140, 1.5, 2.4), Vector3.new(0, 13, 70), accentColor)

-- Markaziy maydon belgisi
local center = box(Arena, "CenterPlate", Vector3.new(20, 0.3, 20), Vector3.new(0, 0.15, 0), Color3.fromRGB(200, 200, 210), Enum.Material.Concrete)
center.CanCollide = false

-- Yashiklar (cover)
local crateSpots = {
	{ -30, -20 }, { -26, -20 }, { -28, -20, 3 },
	{ 25, 15 }, { 29, 15 },
	{ -15, 30 }, { 15, -35 }, { 40, -25 },
	{ -40, 10 }, { 5, 45 },
}
for i, spot in ipairs(crateSpots) do
	local y = spot[3] or 1.5
	box(Arena, "Crate" .. i, Vector3.new(3, 3, 3), Vector3.new(spot[1], y, spot[2]), Color3.fromRGB(170, 125, 80), Enum.Material.Wood, (i * 15) % 40)
end

-- Devor segmentlar (cover)
box(Arena, "CoverWall1", Vector3.new(18, 6, 2), Vector3.new(-20, 3, 5), darkColor, Enum.Material.Concrete, 20)
box(Arena, "CoverWall2", Vector3.new(18, 6, 2), Vector3.new(20, 3, -10), darkColor, Enum.Material.Concrete, -15)
box(Arena, "CoverWall3", Vector3.new(2, 6, 18), Vector3.new(5, 3, 25), darkColor, Enum.Material.Concrete, 10)
box(Arena, "CoverWall4", Vector3.new(14, 6, 2), Vector3.new(-35, 3, -40), darkColor, Enum.Material.Concrete, 45)

-- Ustunlar
for i, pos in ipairs({ Vector3.new(-45, 5, -45), Vector3.new(45, 5, -45), Vector3.new(-45, 5, 45), Vector3.new(45, 5, 45), Vector3.new(0, 5, -45), Vector3.new(0, 5, 45) }) do
	box(Arena, "Pillar" .. i, Vector3.new(4, 10, 4), pos, wallColor, Enum.Material.Concrete)
end

-- Sniper minoralari: ustun + platforma + zinapoya pog'onalari
local function makeTower(cx, cz, stairDirX)
	box(Arena, "TowerBase", Vector3.new(8, 10, 8), Vector3.new(cx, 5, cz), wallColor, Enum.Material.Concrete)
	box(Arena, "TowerTop", Vector3.new(14, 1, 14), Vector3.new(cx, 10.5, cz), accentColor, Enum.Material.SmoothPlastic)
	-- zinapoyalar: platformaga qarab ko'tariladigan pog'onalar
	for step = 1, 6 do
		local sx = cx - stairDirX * (12 - step * 2)
		box(Arena, "TowerStep", Vector3.new(3.5, 1.8 * step, 4), Vector3.new(sx, 0.9 * step, cz), darkColor, Enum.Material.Concrete)
	end
end
makeTower(-52, -52, 1)
makeTower(52, 52, -1)

-- Spawn padlar (burchaklar)
local padColors = { Color3.fromRGB(255, 90, 90), Color3.fromRGB(90, 160, 255), Color3.fromRGB(120, 230, 120), Color3.fromRGB(255, 210, 80) }
for i, pos in ipairs({ Vector3.new(-55, 0.2, -55), Vector3.new(55, 0.2, -55), Vector3.new(-55, 0.2, 55), Vector3.new(55, 0.2, 55) }) do
	local pad = box(Arena, "SpawnPad" .. i, Vector3.new(10, 0.4, 10), pos, padColors[i])
	pad.CanCollide = false
end

-- Katta yozuv (spawn tomonda, o'ynovchiga qaraydi)
local signBoard = box(Arena, "MainSign", Vector3.new(30, 6, 1), Vector3.new(0, 9, 68), Color3.fromRGB(20, 20, 30))
signBoard.CanCollide = false
local gui = Instance.new("SurfaceGui")
gui.Face = Enum.NormalId.Front
gui.Parent = signBoard
local label = Instance.new("TextLabel")
label.Size = UDim2.fromScale(1, 1)
label.BackgroundTransparency = 1
label.Font = Enum.Font.GothamBlack
label.TextScaled = true
label.TextColor3 = Color3.fromRGB(255, 220, 80)
label.Text = "HUSS FLICK"
label.Parent = gui

-- O'yinchi spawn'i
local spawn = Instance.new("SpawnLocation")
spawn.Name = "SpawnLocation"
spawn.Size = Vector3.new(10, 1, 10)
spawn.CFrame = CFrame.new(0, 0.5, 58)
spawn.Color = Color3.fromRGB(170, 170, 170)
spawn.Material = Enum.Material.Concrete
spawn.Neutral = true
spawn.Parent = Workspace

print("[HussFlick] Arena qurildi")
