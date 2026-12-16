--[[
	EvolveService - owns the evolve choice (rules: plan/game-plan.md, numbers: EvolveConfig). The eat / grow loop
	(GrowService) owns XP and tells this service the bar is full by setting the player attribute ReadyToEvolve.

	  ReadyToEvolve = true (set by GrowService)   -> the choice is offered (bridge EvolveOffer), the player is shielded
	  the pick ({ OfferId, Animal } - a stale OfferId is dropped), or the timer running out -> Animal = the new id, ReadyToEvolve = false, then
	  EvolveService.Evolved:Fire(player, fromId, toId)   (the same BindableEvent is ServerScriptService.EvolveEvents.Evolved)
	  death while choosing                        -> that offer is void (bridge EvolveCancel closes the cards);
	                                                 ReadyToEvolve stays true, so the next body gets a fresh offer
	  EvolveService.SetAnimal(player, id)         puts the player in an animal and adds it to their Index

	Player attributes it writes: Animal, ReadyToEvolve (back to false), EvolveShield (true while choosing and
	EvolveConfig.ShieldAfter seconds after; damage code skips shielded players), AnimalIndex (comma list of every
	animal the player has been; not saved yet).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local AnimalConfig = require(ReplicatedStorage.Shared.Config.AnimalConfig)
local Config = require(ReplicatedStorage.Shared.Config.EvolveConfig)
local Net = require(ReplicatedStorage.Shared.Modules.Net)

local EvolveService = {}

local events = Instance.new("Folder")
events.Name = "EvolveEvents"
EvolveService.Evolved = Instance.new("BindableEvent")
EvolveService.Evolved.Name = "Evolved"
EvolveService.Evolved.Parent = events
events.Parent = ServerScriptService

-- every offer gets a new Id; the client sends it back with the pick, so a pick for a voided offer
-- (sent before death, arriving after respawn) never matches the fresh offer, even with the same animals
type Offer = { Id: number, Options: { string }, Deadline: number }
local pending: { [Player]: Offer } = {}
local lastOfferId = 0
local shieldToken: { [Player]: number } = {}

local function setShield(player: Player, on: boolean)
	player:SetAttribute("EvolveShield", on)
	local character = player.Character
	if not character then
		return
	end
	local field = character:FindFirstChild("EvolveShield")
	if on and not field then
		field = Instance.new("ForceField")
		field.Name, field.Visible = "EvolveShield", false
		field.Parent = character
	elseif not on and field then
		field:Destroy()
	end
end

function EvolveService.SetAnimal(player: Player, id: string)
	player:SetAttribute("Animal", id)
	local raw = player:GetAttribute("AnimalIndex") or ""
	local ids = if raw ~= "" then string.split(raw, ",") else {}
	if not table.find(ids, id) then
		table.insert(ids, id)
		player:SetAttribute("AnimalIndex", table.concat(ids, ","))
	end
end

local function finish(player: Player, choice: string)
	pending[player] = nil
	local from = player:GetAttribute("Animal")
	EvolveService.SetAnimal(player, choice)
	player:SetAttribute("ReadyToEvolve", false)
	Net.Get("EvolveDone"):Fire(player, { From = from, To = choice })
	EvolveService.Evolved:Fire(player, from, choice)

	-- the shield stays a little longer, unless a newer evolve has taken over
	local token = (shieldToken[player] or 0) + 1
	shieldToken[player] = token
	task.delay(Config.ShieldAfter, function()
		if shieldToken[player] == token and not pending[player] and player.Parent then
			setShield(player, false)
		end
	end)
end

local function open(player: Player)
	if player:GetAttribute("ReadyToEvolve") ~= true or pending[player] then
		return
	end
	local options = AnimalConfig.GetOptions(player:GetAttribute("Animal"))
	if #options == 0 then -- top tier: nothing to offer
		player:SetAttribute("ReadyToEvolve", false)
		return
	end
	lastOfferId += 1
	local offer: Offer = { Id = lastOfferId, Options = options, Deadline = Workspace:GetServerTimeNow() + Config.ChoiceSeconds }
	pending[player] = offer
	setShield(player, true)
	Net.Get("EvolveOffer"):Fire(player, offer)
	task.delay(Config.ChoiceSeconds, function()
		if pending[player] == offer then -- out of time: the left card
			finish(player, options[1])
		end
	end)
end

local function cancel(player: Player)
	if pending[player] then
		pending[player] = nil
		Net.Get("EvolveCancel"):Fire(player, {})
	end
end

function EvolveService.Start()
	for _, problem in AnimalConfig.Validate() do
		warn("[AnimalConfig] " .. problem)
	end

	Net.Get("EvolveChoose"):Connect(function(player: Player, payload)
		local offer = pending[player]
		if
			offer
			and typeof(payload) == "table"
			and payload.OfferId == offer.Id
			and table.find(offer.Options, payload.Animal)
		then
			finish(player, payload.Animal)
		end
	end)
	Net.Get("EvolveReady"):Connect(function(player: Player)
		local offer = pending[player]
		if offer then
			Net.Get("EvolveOffer"):Fire(player, offer)
		end
	end)

	local function joined(player: Player)
		EvolveService.SetAnimal(player, AnimalConfig.START)
		player:GetAttributeChangedSignal("ReadyToEvolve"):Connect(function()
			open(player)
		end)
		local function spawned(character: Model)
			-- dying while choosing voids that offer; the bar is still full, so the new body gets a fresh one
			local humanoid = character:WaitForChild("Humanoid") :: Humanoid
			humanoid.Died:Once(function()
				cancel(player)
			end)
			if player:GetAttribute("ReadyToEvolve") == true then
				open(player)
			elseif player:GetAttribute("EvolveShield") then
				setShield(player, true)
			end
		end
		player.CharacterAdded:Connect(spawned)
		if player.Character then
			task.spawn(spawned, player.Character)
		end
		open(player)
	end
	Players.PlayerAdded:Connect(joined)
	for _, player in Players:GetPlayers() do
		joined(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		pending[player] = nil
		shieldToken[player] = nil
	end)
end

return EvolveService
