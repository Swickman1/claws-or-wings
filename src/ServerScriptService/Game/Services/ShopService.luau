--[[
	ShopService - the coin shop (ShopConfig). Coins are DataService's currency; boosts are timed player attributes,
	charms are counts saved in data.Charms. Other services ask:
	  ShopService.Multiplier(player, id)  the running boost's Multiplier, or 1
	  ShopService.UseCharm(player, id)    true (and one is used up) if the player had one
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.ShopConfig)
local Net = require(ReplicatedStorage.Shared.Modules.Net)
local DataService = require(script.Parent.DataService)

local ShopService = {}

local items = {}
for _, item in Config.Items do
	items[item.Id] = item
end

local function now(): number
	return workspace:GetServerTimeNow()
end

-- data.Charms, made on first use (a save loaded before this service started has none yet)
local function charms(data): { [string]: number }
	data.Charms = data.Charms or {}
	return data.Charms
end

local function mirrorCharms(player: Player, data)
	for id, item in items do
		if item.Kind == "Charm" then
			player:SetAttribute("Charm" .. id, charms(data)[id] or 0)
		end
	end
end

function ShopService.Multiplier(player: Player, id: string): number
	local item = items[id]
	local untilTime = item and player:GetAttribute(item.Attribute)
	if typeof(untilTime) == "number" and untilTime > now() then
		return item.Multiplier
	end
	return 1
end

function ShopService.UseCharm(player: Player, id: string): boolean
	local data = DataService.Get(player)
	local count = data and charms(data)[id] or 0
	if count <= 0 then
		return false
	end
	charms(data)[id] = count - 1
	mirrorCharms(player, data)
	DataService.Changed(player)
	return true
end

local function buy(player: Player, payload)
	local id = type(payload) == "table" and payload.Id
	local item = type(id) == "string" and items[id]
	local function reply(ok: boolean, reason: string?)
		Net.Get("ShopResult"):Fire(player, { Id = id, Ok = ok, Reason = reason })
	end
	if not item then
		return reply(false, "Unknown")
	end
	local data = DataService.Get(player)
	if not data then
		return reply(false, "Busy")
	end
	if item.Kind == "Boost" then
		local left = math.max(0, (player:GetAttribute(item.Attribute) or 0) - now())
		if left + item.Seconds > item.Seconds * item.MaxStack then
			return reply(false, "Max")
		end
		if not DataService.Spend(player, item.Price) then
			return reply(false, "Coins")
		end
		player:SetAttribute(item.Attribute, now() + left + item.Seconds)
	elseif item.Kind == "Charm" then
		if (charms(data)[id] or 0) >= item.Max then
			return reply(false, "Max")
		end
		if not DataService.Spend(player, item.Price) then
			return reply(false, "Coins")
		end
		charms(data)[id] = (charms(data)[id] or 0) + 1
		mirrorCharms(player, data)
	end
	DataService.Changed(player)
	reply(true)
end

function ShopService.Start()
	DataService.OnPrepare(function(_player, data)
		charms(data)
	end)
	DataService.OnLoaded(mirrorCharms)
	Net.Get("ShopBuy"):Connect(buy)
end

return ShopService
