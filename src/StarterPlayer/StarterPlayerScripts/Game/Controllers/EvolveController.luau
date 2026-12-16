--[[
	EvolveController - the evolve choice on the client. The server offers (bridge EvolveOffer), this shows the cards
	(EvolveView), runs the timer off the server clock, and sends the pick (EvolveChoose). EvolveDone closes the
	screen when the server picked for us (time ran out). While the cards are up the XP bar and the touch controls
	are hidden.
]]
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local AnimalConfig = require(ReplicatedStorage.Shared.Config.AnimalConfig)
local InterfaceConfig = require(ReplicatedStorage.Shared.Config.InterfaceConfig)
local Config = require(ReplicatedStorage.Shared.Config.EvolveConfig)
local XpBarConfig = require(ReplicatedStorage.Shared.Config.XpBarConfig)
local Net = require(ReplicatedStorage.Shared.Modules.Net)
local EvolveView = require(ReplicatedStorage.Shared.Modules.PackViews.EvolveView)
local Scheduler = require(ReplicatedStorage.Shared.Modules.Scheduler)
local ClientState = require(script.Parent.Parent.State.ClientState)
local SoundController = require(script.Parent.SoundController)

local EvolveController = {}

local player = Players.LocalPlayer
local view
local timer -- Scheduler job while an offer is open
local offer: { Id: number, Options: { string }, Deadline: number }? = nil -- Id goes back with the pick

local function closed()
	offer = nil
	if timer then
		timer:Stop()
		timer = nil
	end
	GuiService.TouchControlsEnabled = true
	ClientState.Emit(XpBarConfig.Events.Hidden, false)
end

local function pick(id: string)
	if not offer then
		return
	end
	Net.Get("EvolveChoose"):Fire({ OfferId = offer.Id, Animal = id })
	view:Pick(id)
	closed()
end

local function open(payload)
	offer = payload
	local options = {}
	for _, id in payload.Options do
		table.insert(options, AnimalConfig.Animals[id])
	end
	GuiService.TouchControlsEnabled = false
	ClientState.Emit(XpBarConfig.Events.Hidden, true)
	view:Show(options, AnimalConfig.Animals[player:GetAttribute("Animal")])
	if timer then
		timer:Stop()
	end
	timer = Scheduler.Bind("EvolveTimer", "Gui", function()
		local left = payload.Deadline - Workspace:GetServerTimeNow()
		view:SetTime(left, math.clamp(left / Config.ChoiceSeconds, 0, 1))
	end)
end

function EvolveController.Start()
	if InterfaceConfig.NewUI then -- the game's own interface (InterfaceController) draws this instead
		return
	end
	view = EvolveView.new({ Pick = pick, Sound = SoundController.Play })
	-- taste-ok: one-client-connect never runs with InterfaceController: Start returns above while InterfaceConfig.NewUI
	Net.Get("EvolveOffer"):Connect(open)
	-- taste-ok: one-client-connect never runs with InterfaceController: Start returns above while InterfaceConfig.NewUI
	Net.Get("EvolveDone"):Connect(function(payload)
		if offer then -- the server chose (time ran out): show that card as the pick
			view:Pick(payload.To)
			closed()
		end
	end)
	-- taste-ok: one-client-connect never runs with InterfaceController: Start returns above while InterfaceConfig.NewUI
	Net.Get("EvolveCancel"):Connect(function()
		if offer then -- died while choosing: the cards go without a pick
			view:Close()
			closed()
		end
	end)
	Net.Get("EvolveReady"):Fire({})
end

return EvolveController
