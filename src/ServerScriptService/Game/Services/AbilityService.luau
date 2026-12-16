--[[
	AbilityService - the server's side of the animal abilities (AbilityConfig). "AbilityUse" {} from a client: if its
	animal has an ability and the cooldown is over (Slack forgiven), the server starts the cooldown (player attribute
	AbilityReadyAt, server time) and applies what others feel:
	  Pounce  PounceUntil = now + Window (PreyService: bites skip the wind-up, ignore facing, reach x Reach)
	  Burst   FlightService.Refund (so the server's stamina check never caps the climb)
	The movement itself is the client's (AbilityController). A request during the cooldown is ignored.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalConfig = require(ReplicatedStorage.Shared.Config.AnimalConfig)
local Config = require(ReplicatedStorage.Shared.Config.AbilityConfig)
local Net = require(ReplicatedStorage.Shared.Modules.Net)
local FlightService = require(script.Parent.FlightService)

local AbilityService = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

function AbilityService.Of(player: Player)
	local animal = AnimalConfig.Animals[player:GetAttribute("Animal") or AnimalConfig.START]
	return animal and Config.Animals[animal.id]
end

local function onUse(player: Player)
	local ability = AbilityService.Of(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (ability and humanoid and humanoid.Health > 0) or player:GetAttribute("ReadyToEvolve") then
		return
	end
	local t = now()
	if (player:GetAttribute("AbilityReadyAt") or 0) - Config.Slack > t then
		return
	end
	player:SetAttribute("AbilityReadyAt", t + ability.Cooldown)
	player:SetAttribute("AbilityUsedAt", t)
	if ability.Kind == "Pounce" then
		player:SetAttribute("PounceUntil", t + ability.Window)
	elseif ability.Kind == "Burst" then
		FlightService.Refund(player, ability.Refund)
	end
end

function AbilityService.Start()
	Net.Get("AbilityUse"):Connect(onUse)
	local function onPlayer(player: Player)
		-- a new animal starts with its ability ready
		player:GetAttributeChangedSignal("Animal"):Connect(function()
			player:SetAttribute("AbilityReadyAt", nil)
			player:SetAttribute("PounceUntil", nil)
		end)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
end

return AbilityService
