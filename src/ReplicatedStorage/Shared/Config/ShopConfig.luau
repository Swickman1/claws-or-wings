--[[
	ShopConfig - the coin shop (ShopService; the screen is the game's interface). Coins are DataConfig.Currency
	("Cash"), earned from food (GrowConfig.Food Kinds Coins) and from kills (KillCoins x the victim's tier).

	Items, in shop order:
	  Kind "Boost"  timed: sets player attribute <Attribute> = server time it ends (workspace:GetServerTimeNow()).
	                Buying again while it runs adds Seconds to what's left (up to MaxStack x Seconds).
	  Kind "Charm"  consumable saved in data.Charms[Id]; mirrored to player attribute "Charm<Id>" (count).

	"ShopBuy"    client -> server  { Id }
	"ShopResult" server -> client  { Id, Ok, Reason? }   Reason: "Coins" | "Max" | "Unknown" | "Busy"
]]
return {
	Bridges = { "ShopBuy", "ShopResult" },

	KillCoins = 5, -- per tier of the animal you ate

	Items = {
		{
			Id = "XpBoost", Kind = "Boost", Name = "Double XP", Price = 150, Seconds = 300, MaxStack = 3,
			Attribute = "XpBoostUntil", Multiplier = 2,
			Blurb = "Every bite gives twice the XP for 5 minutes.",
		},
		{
			Id = "ReachBoost", Kind = "Boost", Name = "Long Snout", Price = 100, Seconds = 300, MaxStack = 3,
			Attribute = "ReachBoostUntil", Multiplier = 1.4,
			Blurb = "Grab food from 40% farther away for 5 minutes.",
		},
		{
			Id = "Survivor", Kind = "Charm", Name = "Survivor Charm", Price = 400, Max = 3,
			Blurb = "The next time you die you keep your animal (used up).",
		},
	},
}
