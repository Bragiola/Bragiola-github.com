--!strict
-- Réglages partagés du jeu « Cristaux Célestes ».
-- Modifie ces valeurs pour ajuster la difficulté sans toucher au reste du code.

local Config = {
	GameTitle = "Cristaux Célestes",

	-- Parcours
	StageCount = 12, -- nombre d'étapes avant l'arrivée
	StageLength = 46, -- distance (studs) entre deux points de contrôle
	StartPosition = Vector3.new(0, 50, 0),

	-- Cristaux
	CrystalValue = 1, -- cristaux gagnés par ramassage
	CrystalRespawnTime = 8, -- secondes avant réapparition
	FinishReward = 50, -- bonus à l'arrivée (une fois par partie)

	-- Chute : en dessous de cette hauteur (le parcours est à 50), retour au point de contrôle
	VoidHeight = 30,

	-- Sauvegarde
	DataStoreName = "CristauxCelestes_v1",
	AutoSaveInterval = 120, -- secondes

	-- Noms des RemoteEvents (créés par le serveur)
	NotifyEventName = "Notify",

	Colors = {
		Platform = Color3.fromRGB(120, 140, 200),
		Checkpoint = Color3.fromRGB(80, 220, 140),
		Lava = Color3.fromRGB(255, 70, 40),
		Crystal = Color3.fromRGB(110, 220, 255),
		Mover = Color3.fromRGB(240, 190, 80),
		Finish = Color3.fromRGB(255, 215, 0),
	},
}

return Config
