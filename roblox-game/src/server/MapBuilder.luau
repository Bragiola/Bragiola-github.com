--!strict
-- Génère tout le parcours par script : aucune construction manuelle dans Studio n'est nécessaire.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

export type Spinner = {
	Bar: BasePart,
	Center: Vector3,
	Speed: number, -- radians par seconde
}

export type MapInfo = {
	Folder: Folder,
	Spawn: SpawnLocation,
	Checkpoints: { [number]: BasePart }, -- index = numéro d'étape (0 = départ)
	Finish: BasePart,
	Crystals: { BasePart },
	Lavas: { BasePart },
	Spinners: { Spinner },
}

local MapBuilder = {}

local function makePart(parent: Instance, name: string, size: Vector3, position: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.Position = position
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function addCrystal(info: MapInfo, parent: Instance, position: Vector3)
	local crystal = makePart(parent, "Crystal", Vector3.new(1.5, 2.5, 1.5), position, Config.Colors.Crystal)
	crystal.Material = Enum.Material.Neon
	crystal.CanCollide = false
	crystal.CastShadow = false
	crystal.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(45))
	crystal:SetAttribute("Active", true)

	local light = Instance.new("PointLight")
	light.Color = Config.Colors.Crystal
	light.Range = 8
	light.Brightness = 1.5
	light.Parent = crystal

	CollectionService:AddTag(crystal, "Crystal")
	table.insert(info.Crystals, crystal)
end

local function addLava(info: MapInfo, parent: Instance, size: Vector3, position: Vector3)
	local lava = makePart(parent, "Lava", size, position, Config.Colors.Lava)
	lava.Material = Enum.Material.Neon
	table.insert(info.Lavas, lava)
end

-- Étape « sauts » : petites plateformes à hauteur variable.
local function buildJumps(info: MapInfo, parent: Instance, x0: number, y: number)
	local offsets = { 11, 18, 25, 32 }
	local heights = { 1, 2, 1, 0 }
	for index, offset in ipairs(offsets) do
		makePart(parent, "Jump", Vector3.new(5, 1, 5), Vector3.new(x0 + offset, y + heights[index], 0), Config.Colors.Platform)
	end
	addCrystal(info, parent, Vector3.new(x0 + 25, y + 1 + 3, 0))
end

-- Étape « lave » : un long sol traversé par des bandes de lave à sauter.
local function buildLava(info: MapInfo, parent: Instance, x0: number, y: number)
	makePart(parent, "LavaFloor", Vector3.new(34, 1, 10), Vector3.new(x0 + 23, y, 0), Config.Colors.Platform)
	for _, offset in ipairs({ 12, 19, 26, 33 }) do
		addLava(info, parent, Vector3.new(3, 0.4, 10), Vector3.new(x0 + offset, y + 0.7, 0))
	end
	addCrystal(info, parent, Vector3.new(x0 + 15.5, y + 3, 0))
	addCrystal(info, parent, Vector3.new(x0 + 29.5, y + 3, 0))
end

-- Étape « ascenseurs » : plateformes qui montent et descendent.
local function buildMovers(info: MapInfo, parent: Instance, x0: number, y: number)
	for index, offset in ipairs({ 12, 23, 34 }) do
		local position = Vector3.new(x0 + offset, y, 0)
		local mover = makePart(parent, "Mover", Vector3.new(7, 1, 7), position, Config.Colors.Mover)
		mover.Material = Enum.Material.Metal

		local amplitude = 5
		local direction = if index % 2 == 0 then -1 else 1
		mover.Position = position - Vector3.new(0, amplitude * direction, 0)
		local tweenInfo = TweenInfo.new(2.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		local tween = TweenService:Create(mover, tweenInfo, { Position = position + Vector3.new(0, amplitude * direction, 0) })
		tween:Play()
	end
	addCrystal(info, parent, Vector3.new(x0 + 23, y + 9, 0))
end

-- Étape « tourniquet » : une barre de lave tourne au ras du sol, il faut sauter par-dessus.
local function buildSpinner(info: MapInfo, parent: Instance, x0: number, y: number)
	makePart(parent, "SpinnerFloor", Vector3.new(34, 1, 14), Vector3.new(x0 + 23, y, 0), Config.Colors.Platform)

	local center = Vector3.new(x0 + 23, y + 1.5, 0)
	local pillar = makePart(parent, "Pillar", Vector3.new(3, 2, 2), Vector3.new(center.X, y + 2, 0), Config.Colors.Mover)
	pillar.Shape = Enum.PartType.Cylinder
	pillar.CFrame = CFrame.new(pillar.Position) * CFrame.Angles(0, 0, math.rad(90))

	local bar = makePart(parent, "SpinnerBar", Vector3.new(13, 1, 1), center, Config.Colors.Lava)
	bar.Material = Enum.Material.Neon
	bar.CanCollide = false

	local speed = 1.6 + (x0 / Config.StageLength) * 0.08 -- un peu plus rapide à chaque fois
	table.insert(info.Spinners, { Bar = bar, Center = center, Speed = speed })
	addCrystal(info, parent, Vector3.new(x0 + 23, y + 6.5, 0))
end

local builders = { buildJumps, buildLava, buildMovers, buildSpinner }

local function makeCheckpoint(parent: Instance, stage: number, position: Vector3): Part
	local checkpoint = makePart(parent, "Checkpoint" .. stage, Vector3.new(12, 1, 12), position, Config.Colors.Checkpoint)
	checkpoint:SetAttribute("Stage", stage)

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.CanvasSize = Vector2.new(240, 240)
	gui.Parent = checkpoint

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = tostring(stage)
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextTransparency = 0.3
	label.Parent = gui

	return checkpoint
end

function MapBuilder.Build(): MapInfo
	local old = Workspace:FindFirstChild("Parcours")
	if old then
		old:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = "Parcours"

	local start = Config.StartPosition
	local y = start.Y

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Depart"
	spawn.Anchored = true
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.Position = start
	spawn.Neutral = true
	spawn.Duration = 0 -- pas de bouclier de protection
	spawn.Color = Config.Colors.Checkpoint
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Parent = folder

	local info: MapInfo = {
		Folder = folder,
		Spawn = spawn,
		Checkpoints = { [0] = spawn },
		Finish = spawn, -- remplacé plus bas
		Crystals = {},
		Lavas = {},
		Spinners = {},
	}

	for stage = 1, Config.StageCount do
		local x0 = start.X + (stage - 1) * Config.StageLength
		local builder = builders[((stage - 1) % #builders) + 1]
		builder(info, folder, x0, y)
		info.Checkpoints[stage] = makeCheckpoint(folder, stage, Vector3.new(start.X + stage * Config.StageLength, y, 0))
	end

	local finishX = start.X + (Config.StageCount + 1) * Config.StageLength
	-- Pont vers l'arrivée
	makePart(folder, "Bridge", Vector3.new(Config.StageLength - 12, 1, 6), Vector3.new(finishX - Config.StageLength / 2, y, 0), Config.Colors.Platform)

	local finish = makePart(folder, "Arrivee", Vector3.new(16, 1, 16), Vector3.new(finishX + 2, y, 0), Config.Colors.Finish)
	finish.Material = Enum.Material.Neon
	info.Finish = finish

	local sparkles = Instance.new("Sparkles")
	sparkles.SparkleColor = Config.Colors.Finish
	sparkles.Parent = finish

	folder.Parent = Workspace
	return info
end

return MapBuilder
