--[[
	XpBarController - binds the XP bar (XpBarView) to the player attributes in XpBarConfig.Attributes (Animal,
	EvoXp, EvoNeed: GrowService and EvolveService write them). The top tier has no bar to fill ("MAX"). It only updates the view when a value changes. The evolve screen hides the bar through
	the ClientState event XpBarConfig.Events.Hidden.
]]
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalConfig = require(ReplicatedStorage.Shared.Config.AnimalConfig)
local InterfaceConfig = require(ReplicatedStorage.Shared.Config.InterfaceConfig)
local Config = require(ReplicatedStorage.Shared.Config.XpBarConfig)
local XpBarView = require(ReplicatedStorage.Shared.Modules.PackViews.XpBarView)
local ClientState = require(script.Parent.Parent.State.ClientState)
local SoundController = require(script.Parent.SoundController)

local XpBarController = {}

local A = Config.Attributes

local player = Players.LocalPlayer
local view
local shownAnimal: string? = nil
local shownXp = 0

local function refreshXp()
	local xp, goal = player:GetAttribute(A.Xp), player:GetAttribute(A.Goal)
	if xp == nil or goal == nil or shownAnimal == nil then
		return
	end
	if AnimalConfig.Animals[shownAnimal].tier >= AnimalConfig.MaxTier() then
		goal = 0
	end
	view:SetXp(xp, goal, xp - shownXp)
	shownXp = xp
end

local function refreshAnimal()
	local id = player:GetAttribute(A.Animal)
	if id == nil or id == shownAnimal then
		return
	end
	local first = shownAnimal == nil
	shownAnimal = id
	shownXp = player:GetAttribute(A.Xp) or 0 -- a new animal starts its own bar: no "+XP" float for the reset
	view:SetAnimal(AnimalConfig.Animals[id], first)
	refreshXp()
end

function XpBarController.Start()
	if InterfaceConfig.NewUI then -- the game's own interface (InterfaceController) draws this instead
		return
	end
	view = XpBarView.new({ Sound = SoundController.Play })
	ClientState.On(Config.Events.Hidden, function(hidden: boolean)
		view:SetHidden(hidden)
	end)
	player:GetAttributeChangedSignal(A.Animal):Connect(refreshAnimal)
	player:GetAttributeChangedSignal(A.Xp):Connect(refreshXp)
	player:GetAttributeChangedSignal(A.Goal):Connect(refreshXp)
	refreshAnimal()

	-- every animal picture is downloaded before its card or bar first shows it
	local art = {}
	for _, animal in AnimalConfig.Animals do
		if animal.art ~= "" then
			table.insert(art, animal.art)
		end
	end
	ContentProvider:PreloadAsync(art)
end

return XpBarController
