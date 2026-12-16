-- Flight (Codex's flight-spec.md): studs, seconds, degrees, stamina points. Rates are per second.
-- The stamina pill and the touch Up / Down pad are drawn by the game's interface (InterfaceConfig.Flight).
-- Birds: each flyer's own feel. Sink / GlideSpeed = how it drifts with nothing pressed (falls back to the shared ones).
--   Sparrow: quick and twitchy, short breath. Crow: the all-rounder. Owl: slow, floaty, long silent glides.
--   Eagle: fast, wide turns, rides thermals for ages. Dragon: heavy and strong, climbs hard.
-- Glide   while not climbing (no Up, no launch) stamina drains at this share of Drain.
-- Perch   standing on a part tagged PerchTag refills this many times faster.
-- Updraft parts tagged UpdraftTag (tools/map/updrafts.luau): a flyer inside rises Lift studs/s more and spends no
--         stamina; the server's empty-stamina climb cap is off inside one.
return {
	Birds = {
		Sparrow = { Speed = 24, Climb = 13, Turn = 240, Drain = 12.5, Refill = 25 },
		Crow = { Speed = 30, Climb = 14, Turn = 165, Drain = 10, Refill = 20 },
		Owl = { Speed = 27, Climb = 11, Turn = 185, Drain = 7, Refill = 18, Sink = 1.6, GlideSpeed = 15 },
		Eagle = { Speed = 38, Climb = 12, Turn = 125, Drain = 6, Refill = 16, Sink = 2.2, GlideSpeed = 20 },
		Dragon = { Speed = 40, Climb = 17, Turn = 115, Drain = 5.5, Refill = 14, Sink = 3.5, GlideSpeed = 18 },
	},
	Default = "Crow", -- flyers without their own row
	Glide = 0.5,
	Perch = 2,
	PerchTag = "FlightPerch",
	UpdraftTag = "Updraft",
	Lift = 16,
	Max = 100,
	LaunchMin = 30,
	LaunchTime = 0.35,
	Accel = 60,
	GlideSpeed = 10,
	Sink = 3,
	Dive = 18,
	Low = 25,
	EmptySpeed = 8,
	EmptySink = 8,
	FootGap = 0.6,
	MinNormalY = 0.8,
	ContactTime = 0.1,
	RefillDelay = 0.4,
	-- server checks (FlightService, GrowService, PreyService): extra ground gap for lag, and how far a bird out of
	-- stamina may climb (Rubber studs, after ServerGrace seconds empty) before the server puts it back down
	ServerGap = 0.35,
	Rubber = 3,
	ServerGrace = 0.5,
	Camera = { Near = 10, Far = 14, HalfLife = 0.12 }, -- chase distance by flying speed
	-- keys and pad buttons for Up / Down (the touch buttons are bound by the interface through FlightController.Pad)
	Input = {
		Context = "Flight", Priority = 2000,
		Up = { Enum.KeyCode.Space, Enum.KeyCode.ButtonA },
		Down = { Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonB },
	},
}
