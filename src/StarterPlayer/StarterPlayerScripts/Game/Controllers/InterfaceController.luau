--[[
	InterfaceController - the HOST of the game's interface (Shared/Interface, knobs: InterfaceConfig). It is the only
	part that reads the player's attributes and talks to the server; the Look only draws what it is fed.
	  stage      one ScreenGui "Interface" with a Stage frame drawn in reference px (InterfaceConfig.Height high; a
	             phone gets Small, so everything is bigger there) and scaled to the screen by one UIScale
	  XP strip   player attributes Animal / EvoXp / EvoNeed (InterfaceConfig.Attributes) -> look:Animal, look:Xp
	  evolve     EvolveOffer -> look:Evolve; a click -> EvolveChoose; EvolveDone (the server chose: time ran out) ->
	             look:Picked. While the choice is open the touch controls and top bar buttons are away (Alone).
	  flight     FlightController.State -> look:Stamina (the pill over the XP strip) and look:ShowPad; the pad lives in
	             its own ScreenGui "FlightPad" on the device safe area, in real px, and FlightController.Pad binds its
	             buttons to the Up / Down actions
	  ability    AbilityController.State -> look:Ability (the round button in the FlightPad gui, bound by
	             AbilityController.Button; a press pops it)
	  shop       the purse shows the coin attribute (InterfaceConfig.Shop.Coin); its button (or the B key) opens the
	             shop; a card press -> ShopBuy { Id }; ShopResult { Id, Ok, Reason } -> look:Bought
	Does nothing while InterfaceConfig.NewUI is false (the old pack screens run instead).
]]
local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local AnimalConfig = require(ReplicatedStorage.Shared.Config.AnimalConfig)
local Config = require(ReplicatedStorage.Shared.Config.InterfaceConfig)
local EvolveConfig = require(ReplicatedStorage.Shared.Config.EvolveConfig)
local Icon = require(ReplicatedStorage.Packages.Icon)
local Art = require(ReplicatedStorage.Shared.Interface.Art)
local Kit = require(ReplicatedStorage.Shared.Interface.Kit)
local Look = require(ReplicatedStorage.Shared.Interface.Look)
local Net = require(ReplicatedStorage.Shared.Modules.Net)
local ShopConfig = require(ReplicatedStorage.Shared.Config.ShopConfig)
local Scheduler = require(ReplicatedStorage.Shared.Modules.Scheduler)
local AbilityController = require(script.Parent.AbilityController)
local FlightController = require(script.Parent.FlightController)
local SoundController = require(script.Parent.SoundController)

local InterfaceController = {}

local A = Config.Attributes
local player = Players.LocalPlayer

InterfaceController.Width, InterfaceController.Height = Config.Narrow, Config.Height -- the stage, reference px
InterfaceController.Sfx = {
	Play = function(name: string, pitch: number?)
		SoundController.Play(Config.Sounds[name], nil, pitch)
	end,
}

-- a screen that owns the whole screen: the touch controls and the top bar buttons leave while it is up
function InterfaceController.Alone(on: boolean)
	GuiService.TouchControlsEnabled = not on
	Icon.setTopbarEnabled(not on)
end

local gui: ScreenGui, stage: Frame, scale: UIScale
local look
local shownAnimal: string? = nil
local shownXp = 0
local offer: { Id: number, Options: { string }, Deadline: number }? = nil -- Id goes back with the pick
local clock -- Scheduler job while an offer is open

local function fit()
	local v = gui.AbsoluteSize
	local small = v.Y < Config.Small
	local height = math.ceil(math.max(if small then Config.Small else Config.Height, Config.Narrow * v.Y / v.X))
	local k = v.Y / height
	scale.Scale, Kit.Scale = k, k
	InterfaceController.Width, InterfaceController.Height = v.X / k, height
	stage.Size = UDim2.fromOffset(v.X / k, height)
end

local function refreshXp()
	local xp, goal = player:GetAttribute(A.Xp), player:GetAttribute(A.Goal)
	if xp == nil or goal == nil or shownAnimal == nil then
		return
	end
	if AnimalConfig.Animals[shownAnimal].tier >= AnimalConfig.MaxTier() then
		goal = 0
	end
	look:Xp(xp, goal, xp - shownXp)
	shownXp = xp
end

local function refreshAnimal()
	local id = player:GetAttribute(A.Animal)
	if id == nil or id == shownAnimal then
		return
	end
	shownAnimal = id
	shownXp = player:GetAttribute(A.Xp) or 0 -- a new animal starts its own bar: no "+N" for the reset
	look:Animal(AnimalConfig.Animals[id])
	refreshXp()
end

local function closed()
	offer = nil
	if clock then
		clock:Stop()
		clock = nil
	end
end

local function showOffer()
	local options = {}
	for _, id in offer.Options do
		table.insert(options, AnimalConfig.Animals[id])
	end
	look:Evolve(options, AnimalConfig.Animals[player:GetAttribute(A.Animal)], offer.Deadline - Workspace:GetServerTimeNow(), EvolveConfig.ChoiceSeconds)
end

local function open(payload)
	closed()
	InterfaceController.CloseShop() -- an evolve offer takes the screen from the shop
	offer = payload
	showOffer()
	clock = Scheduler.Bind("InterfaceEvolveClock", "Gui", function()
		look:Clock(payload.Deadline - Workspace:GetServerTimeNow())
	end)
end

function InterfaceController.Pick(id: string)
	if not offer then
		return
	end
	Net.Get("EvolveChoose"):Fire({ OfferId = offer.Id, Animal = id })
	closed()
	look:Picked(id)
end

-- the shop (Interface/Shop, server: ShopService). Your coins and what you have are player attributes
local shopTick -- Scheduler job while the shop is open

function InterfaceController.Coins(): number
	return player:GetAttribute(Config.Shop.Coin) or 0
end

function InterfaceController.Have(item)
	if item.Kind == "Boost" then
		local ends = player:GetAttribute(item.Attribute)
		return { Left = if typeof(ends) == "number" then math.max(0, ends - Workspace:GetServerTimeNow()) else 0 }
	end
	return { Count = player:GetAttribute(Config.Shop.Charm .. item.Id) or 0 }
end

function InterfaceController.Buy(id: string)
	Net.Get("ShopBuy"):Fire({ Id = id })
end

function InterfaceController.OpenShop()
	if offer or shopTick then -- the evolve choice owns the screen
		return
	end
	look:Shop(ShopConfig.Items)
	shopTick = Scheduler.Bind("InterfaceShop", "Gui", function()
		look:ShopTick()
	end)
end

function InterfaceController.CloseShop()
	if not shopTick then
		return
	end
	shopTick:Stop()
	shopTick = nil
	look:CloseShop()
end

function InterfaceController.Start()
	if not Config.NewUI then
		return
	end
	gui = Instance.new("ScreenGui")
	gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "Interface", true, false, Config.Order
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ClipToDeviceSafeArea = false -- shades run on under a phone's notch
	stage = Instance.new("Frame")
	stage.Name, stage.BackgroundTransparency = "Stage", 1
	scale = Instance.new("UIScale")
	scale.Parent = stage
	stage.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")
	fit()
	look = Look.new(InterfaceController, stage)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		fit()
		if offer then -- an open choice is laid out again for the new shape
			showOffer()
		end
		if shopTick then
			look:Shop(ShopConfig.Items)
		end
	end)

	look:Purse()
	look:Coins(InterfaceController.Coins())
	player:GetAttributeChangedSignal(Config.Shop.Coin):Connect(function()
		look:Coins(InterfaceController.Coins())
	end)
	Net.Get("ShopResult"):Connect(function(payload)
		look:Bought(payload.Id, payload.Ok, payload.Reason)
	end)
	UserInputService.InputBegan:Connect(function(input, used)
		if not used and input.KeyCode == Config.Shop.Purse.Key then
			if shopTick then
				InterfaceController.CloseShop()
			else
				InterfaceController.OpenShop()
			end
		end
	end)

	player:GetAttributeChangedSignal(A.Animal):Connect(refreshAnimal)
	player:GetAttributeChangedSignal(A.Xp):Connect(refreshXp)
	player:GetAttributeChangedSignal(A.Goal):Connect(refreshXp)
	refreshAnimal()

	-- taste-ok: one-client-connect EvolveController returns at the top of Start while InterfaceConfig.NewUI
	Net.Get("EvolveOffer"):Connect(open)
	-- taste-ok: one-client-connect EvolveController returns at the top of Start while InterfaceConfig.NewUI
	Net.Get("EvolveDone"):Connect(function(payload)
		if offer then -- the server chose (time ran out)
			closed()
			look:Picked(payload.To)
		end
	end)
	-- taste-ok: one-client-connect EvolveController returns at the top of Start while InterfaceConfig.NewUI
	Net.Get("EvolveCancel"):Connect(function()
		if offer then -- died while choosing: the cards go without a pick
			closed()
			look:Withdraw()
		end
	end)
	Net.Get("EvolveReady"):Fire({})

	local pad = Instance.new("ScreenGui")
	pad.Name, pad.ResetOnSpawn, pad.DisplayOrder = "FlightPad", false, Config.Order
	pad.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	pad.Parent = player.PlayerGui
	FlightController.Pad(look:BuildPad(pad))
	AbilityController.Button(look:BuildAbility(pad))
	player:GetAttributeChangedSignal("AbilityLocalUse"):Connect(function()
		look:AbilityPop()
	end)
	Scheduler.Bind("InterfaceFlight", "Gui", function()
		local state = FlightController.State
		look:Stamina(state.Bird, state.Flying, state.Stamina)
		look:ShowPad(state.Bird)
		look:Ability(AbilityController.State)
	end)

	-- every picture is downloaded before its first draw
	local pictures = {}
	for _, art in Art do
		table.insert(pictures, art[1])
	end
	for _, animal in AnimalConfig.Animals do
		if animal.art ~= "" then
			table.insert(pictures, animal.art)
		end
	end
	ContentProvider:PreloadAsync(pictures)
end

return InterfaceController
