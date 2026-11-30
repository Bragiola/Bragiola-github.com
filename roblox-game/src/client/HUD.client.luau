--!strict
-- Interface du joueur : compteur de cristaux, étape en cours, messages, et rotation des cristaux.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

---------------------------------------------------------------------------
-- Construction de l'interface
---------------------------------------------------------------------------

local screen = Instance.new("ScreenGui")
screen.Name = "CristauxHUD"
screen.ResetOnSpawn = false
screen.IgnoreGuiInset = false
screen.Parent = playerGui

local panel = Instance.new("Frame")
panel.Name = "Panneau"
panel.AnchorPoint = Vector2.new(0, 1)
panel.Position = UDim2.new(0, 16, 1, -16)
panel.Size = UDim2.fromOffset(220, 92)
panel.BackgroundColor3 = Color3.fromRGB(20, 24, 40)
panel.BackgroundTransparency = 0.25
panel.Parent = screen

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = panel

local stroke = Instance.new("UIStroke")
stroke.Color = Config.Colors.Crystal
stroke.Thickness = 2
stroke.Parent = panel

local function makeLabel(name: string, y: number, size: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(14, y)
	label.Size = UDim2.new(1, -28, 0, size)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextColor3 = color
	label.Text = ""
	label.Parent = panel
	return label
end

local crystalLabel = makeLabel("Cristaux", 10, 40, Config.Colors.Crystal)
local stageLabel = makeLabel("Etape", 56, 24, Color3.fromRGB(220, 225, 240))

local toast = Instance.new("TextLabel")
toast.Name = "Message"
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Position = UDim2.new(0.5, 0, 0, 20)
toast.Size = UDim2.new(0.6, 0, 0, 48)
toast.BackgroundColor3 = Color3.fromRGB(20, 24, 40)
toast.BackgroundTransparency = 1
toast.TextTransparency = 1
toast.TextColor3 = Color3.new(1, 1, 1)
toast.Font = Enum.Font.FredokaOne
toast.TextScaled = true
toast.Text = ""
toast.Parent = screen

local toastCorner = Instance.new("UICorner")
toastCorner.CornerRadius = UDim.new(0, 12)
toastCorner.Parent = toast

local toastPadding = Instance.new("UIPadding")
toastPadding.PaddingLeft = UDim.new(0, 12)
toastPadding.PaddingRight = UDim.new(0, 12)
toastPadding.PaddingTop = UDim.new(0, 6)
toastPadding.PaddingBottom = UDim.new(0, 6)
toastPadding.Parent = toast

---------------------------------------------------------------------------
-- Messages du serveur
---------------------------------------------------------------------------

local toastVersion = 0

local function showMessage(message: string)
	toastVersion += 1
	local myVersion = toastVersion
	toast.Text = message

	local fadeIn = TweenInfo.new(0.25)
	TweenService:Create(toast, fadeIn, { TextTransparency = 0, BackgroundTransparency = 0.25 }):Play()

	task.delay(3, function()
		if toastVersion == myVersion then
			TweenService:Create(toast, TweenInfo.new(0.6), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
		end
	end)
end

local notifyEvent = ReplicatedStorage:WaitForChild(Config.NotifyEventName)
if notifyEvent:IsA("RemoteEvent") then
	notifyEvent.OnClientEvent:Connect(function(message: unknown)
		if type(message) == "string" then
			showMessage(message)
		end
	end)
end

---------------------------------------------------------------------------
-- Statistiques
---------------------------------------------------------------------------

local leaderstats = player:WaitForChild("leaderstats")
local crystalsValue = leaderstats:WaitForChild("Cristaux") :: IntValue
local stageValue = leaderstats:WaitForChild("Etape") :: IntValue

local function refreshCrystals()
	crystalLabel.Text = "◆ " .. tostring(crystalsValue.Value)
end

local function refreshStage()
	if stageValue.Value >= Config.StageCount then
		stageLabel.Text = "Cap sur l'arrivée !"
	else
		stageLabel.Text = ("Étape %d / %d"):format(stageValue.Value, Config.StageCount)
	end
end

local lastCrystals = crystalsValue.Value
crystalsValue.Changed:Connect(function()
	refreshCrystals()
	if crystalsValue.Value > lastCrystals then
		-- Petit « pop » quand on gagne des cristaux
		crystalLabel.Size = UDim2.new(1, -28, 0, 48)
		TweenService:Create(crystalLabel, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Size = UDim2.new(1, -28, 0, 40) }):Play()
	end
	lastCrystals = crystalsValue.Value
end)
stageValue.Changed:Connect(refreshStage)
refreshCrystals()
refreshStage()

---------------------------------------------------------------------------
-- Rotation des cristaux (côté client uniquement, purement visuelle)
---------------------------------------------------------------------------

local baseCFrames: { [BasePart]: CFrame } = {}

local function track(instance: Instance)
	if instance:IsA("BasePart") then
		baseCFrames[instance] = instance.CFrame
	end
end

local function untrack(instance: Instance)
	if instance:IsA("BasePart") then
		baseCFrames[instance] = nil
	end
end

CollectionService:GetInstanceAddedSignal("Crystal"):Connect(track)
CollectionService:GetInstanceRemovedSignal("Crystal"):Connect(untrack)
for _, instance in ipairs(CollectionService:GetTagged("Crystal")) do
	track(instance)
end

local elapsed = 0
RunService.RenderStepped:Connect(function(dt)
	elapsed += dt
	local spin = CFrame.Angles(0, elapsed * 2, 0)
	local bob = Vector3.new(0, math.sin(elapsed * 3) * 0.3, 0)
	for part, base in pairs(baseCFrames) do
		part.CFrame = (CFrame.new(bob) * CFrame.new(base.Position)) * spin * base.Rotation
	end
end)
