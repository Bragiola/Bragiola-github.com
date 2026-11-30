--!strict
-- Logique serveur : statistiques, sauvegarde, points de contrôle, cristaux, pièges et arrivée.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local MapBuilder = require((script.Parent :: Instance):WaitForChild("MapBuilder"))

Players.RespawnTime = 2

-- RemoteEvent utilisé pour afficher des messages chez un joueur
local notifyEvent = Instance.new("RemoteEvent")
notifyEvent.Name = Config.NotifyEventName
notifyEvent.Parent = ReplicatedStorage

local map = MapBuilder.Build()

---------------------------------------------------------------------------
-- Sauvegarde
---------------------------------------------------------------------------

type SaveData = {
	Crystals: number,
	Stage: number,
	Wins: number,
}

local dataStore: DataStore? = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.DataStoreName)
	end)
	if ok then
		dataStore = result
	else
		warn("[Cristaux] Sauvegarde indisponible (publie le jeu et active l'accès API dans Studio) :", result)
	end
end

-- Joueurs dont les données ont bien été chargées : on ne sauvegarde qu'eux,
-- pour ne jamais écraser une vraie sauvegarde par des zéros après un échec de chargement.
local loaded: { [Player]: boolean } = {}

local function keyFor(player: Player): string
	return "joueur_" .. player.UserId
end

local function loadData(player: Player): (boolean, SaveData?)
	local store = dataStore
	if not store then
		return false, nil
	end
	-- Dans Studio, un seul essai : inutile de faire patienter si l'accès API est désactivé
	local attempts = if RunService:IsStudio() then 1 else 3
	for attempt = 1, attempts do
		local ok, result = pcall(function()
			return store:GetAsync(keyFor(player))
		end)
		if ok then
			if type(result) == "table" then
				return true, {
					Crystals = tonumber(result.Crystals) or 0,
					Stage = tonumber(result.Stage) or 0,
					Wins = tonumber(result.Wins) or 0,
				}
			end
			return true, nil -- nouveau joueur
		end
		warn(("[Cristaux] Échec du chargement (essai %d) : %s"):format(attempt, tostring(result)))
		if attempt < attempts then
			task.wait(attempt)
		end
	end
	return false, nil
end

local function getStat(player: Player, name: string): IntValue?
	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats then
		return nil
	end
	local value = leaderstats:FindFirstChild(name)
	if value and value:IsA("IntValue") then
		return value
	end
	return nil
end

local function saveData(player: Player)
	local store = dataStore
	if not store or not loaded[player] then
		return
	end
	local crystals = getStat(player, "Cristaux")
	local stage = getStat(player, "Etape")
	local wins = getStat(player, "Victoires")
	if not (crystals and stage and wins) then
		return
	end
	local data: SaveData = { Crystals = crystals.Value, Stage = stage.Value, Wins = wins.Value }
	local ok, err = pcall(function()
		store:SetAsync(keyFor(player), data)
	end)
	if not ok then
		warn("[Cristaux] Échec de la sauvegarde :", err)
	end
end

---------------------------------------------------------------------------
-- Joueurs
---------------------------------------------------------------------------

local function notify(player: Player, message: string)
	notifyEvent:FireClient(player, message)
end

local function checkpointCFrame(player: Player): CFrame
	local stage = getStat(player, "Etape")
	local index = if stage then math.clamp(stage.Value, 0, Config.StageCount) else 0
	local part = map.Checkpoints[index] or map.Spawn
	-- Regarde vers la suite du parcours (+X)
	local position = part.Position + Vector3.new(0, 4, 0)
	return CFrame.lookAt(position, position + Vector3.new(1, 0, 0))
end

local function teleportToCheckpoint(player: Player)
	local character = player.Character
	if character and character.Parent then
		character:PivotTo(checkpointCFrame(player))
		local root = character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			root.AssemblyLinearVelocity = Vector3.zero
		end
	end
end

local function onCharacterAdded(player: Player, character: Model)
	character:WaitForChild("HumanoidRootPart")
	task.wait() -- laisse le moteur placer le personnage avant de le déplacer
	if player.Character == character then
		teleportToCheckpoint(player)
	end
end

local function onPlayerAdded(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"

	local crystals = Instance.new("IntValue")
	crystals.Name = "Cristaux"
	crystals.Parent = leaderstats

	local stage = Instance.new("IntValue")
	stage.Name = "Etape"
	stage.Parent = leaderstats

	local wins = Instance.new("IntValue")
	wins.Name = "Victoires"
	wins.Parent = leaderstats

	local ok, data = loadData(player)
	if not player.Parent then
		return -- le joueur est parti pendant le chargement
	end
	loaded[player] = ok
	if data then
		crystals.Value = data.Crystals
		stage.Value = math.clamp(data.Stage, 0, Config.StageCount)
		wins.Value = data.Wins
	end
	leaderstats.Parent = player

	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	local currentCharacter = player.Character
	if currentCharacter then
		task.spawn(onCharacterAdded, player, currentCharacter)
	end

	if stage.Value > 0 then
		notify(player, ("Bon retour ! Reprise à l'étape %d."):format(stage.Value))
	else
		notify(player, "Bienvenue ! Ramasse les cristaux et atteins l'arrivée dorée.")
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	saveData(player)
	loaded[player] = nil
end)

game:BindToClose(function()
	if RunService:IsStudio() and not dataStore then
		return
	end
	local threads = {}
	for _, player in ipairs(Players:GetPlayers()) do
		table.insert(threads, task.spawn(saveData, player))
	end
	-- Attend un peu que les sauvegardes se terminent (max ~25 s autorisées par Roblox)
	local deadline = os.clock() + 20
	while os.clock() < deadline do
		local running = false
		for _, thread in ipairs(threads) do
			if coroutine.status(thread) ~= "dead" then
				running = true
				break
			end
		end
		if not running then
			break
		end
		task.wait(0.2)
	end
end)

task.spawn(function()
	while true do
		task.wait(Config.AutoSaveInterval)
		for _, player in ipairs(Players:GetPlayers()) do
			task.spawn(saveData, player)
		end
	end
end)

---------------------------------------------------------------------------
-- Outils de contact
---------------------------------------------------------------------------

local function playerFromPart(part: BasePart): (Player?, Humanoid?)
	local model = part:FindFirstAncestorOfClass("Model")
	if not model then
		return nil, nil
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil, nil
	end
	return Players:GetPlayerFromCharacter(model), humanoid
end

local function kill(humanoid: Humanoid)
	if humanoid.Health > 0 then
		humanoid.Health = 0
	end
end

---------------------------------------------------------------------------
-- Points de contrôle
---------------------------------------------------------------------------

for index, checkpoint in pairs(map.Checkpoints) do
	if index > 0 then
		checkpoint.Touched:Connect(function(hit)
			local player = playerFromPart(hit)
			if not player then
				return
			end
			local stage = getStat(player, "Etape")
			if stage and index > stage.Value then
				stage.Value = index
				notify(player, ("Point de contrôle %d / %d !"):format(index, Config.StageCount))
			end
		end)
	end
end

---------------------------------------------------------------------------
-- Cristaux
---------------------------------------------------------------------------

for _, crystal in ipairs(map.Crystals) do
	crystal.Touched:Connect(function(hit)
		if crystal:GetAttribute("Active") ~= true then
			return
		end
		local player = playerFromPart(hit)
		if not player then
			return
		end
		local crystals = getStat(player, "Cristaux")
		if not crystals then
			return
		end

		crystal:SetAttribute("Active", false)
		crystal.Transparency = 1
		local light = crystal:FindFirstChildOfClass("PointLight")
		if light then
			light.Enabled = false
		end
		crystals.Value += Config.CrystalValue

		task.delay(Config.CrystalRespawnTime, function()
			crystal.Transparency = 0
			if light then
				light.Enabled = true
			end
			crystal:SetAttribute("Active", true)
		end)
	end)
end

---------------------------------------------------------------------------
-- Lave
---------------------------------------------------------------------------

for _, lava in ipairs(map.Lavas) do
	lava.Touched:Connect(function(hit)
		local _, humanoid = playerFromPart(hit)
		if humanoid then
			kill(humanoid)
		end
	end)
end

---------------------------------------------------------------------------
-- Arrivée
---------------------------------------------------------------------------

local finishing: { [Player]: boolean } = {}

map.Finish.Touched:Connect(function(hit)
	local player = playerFromPart(hit)
	if not player or finishing[player] then
		return
	end
	local stage = getStat(player, "Etape")
	local crystals = getStat(player, "Cristaux")
	local wins = getStat(player, "Victoires")
	if not stage or not crystals or not wins then
		return
	end
	-- Il faut être passé par le dernier point de contrôle pour valider la course
	if stage.Value < Config.StageCount then
		return
	end
	local stageValue: IntValue = stage

	finishing[player] = true
	crystals.Value += Config.FinishReward
	wins.Value += 1
	notify(player, ("BRAVO ! +%d cristaux. Nouvelle course dans 4 secondes..."):format(Config.FinishReward))

	task.delay(4, function()
		finishing[player] = nil
		if player.Parent then
			stageValue.Value = 0
			teleportToCheckpoint(player)
		end
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	finishing[player] = nil
end)

---------------------------------------------------------------------------
-- Boucle : tourniquets et chute dans le vide
---------------------------------------------------------------------------

local overlapParams = OverlapParams.new()
overlapParams.FilterType = Enum.RaycastFilterType.Exclude
overlapParams.FilterDescendantsInstances = { map.Folder }

local spinnerAngle = 0
local voidTimer = 0

RunService.Heartbeat:Connect(function(dt)
	spinnerAngle += dt
	for _, spinner in ipairs(map.Spinners) do
		spinner.Bar.CFrame = CFrame.new(spinner.Center) * CFrame.Angles(0, spinnerAngle * spinner.Speed, 0)
		for _, part in ipairs(Workspace:GetPartsInPart(spinner.Bar, overlapParams)) do
			local _, humanoid = playerFromPart(part)
			if humanoid then
				kill(humanoid)
			end
		end
	end

	voidTimer += dt
	if voidTimer >= 0.25 then
		voidTimer = 0
		for _, player in ipairs(Players:GetPlayers()) do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") and root.Position.Y < Config.VoidHeight then
				teleportToCheckpoint(player)
			end
		end
	end
end)

print(("[Cristaux] %s prêt : %d étapes, %d cristaux."):format(Config.GameTitle, Config.StageCount, #map.Crystals))
