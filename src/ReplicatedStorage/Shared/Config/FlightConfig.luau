-- Flight (Codex's flight-spec.md): studs, seconds, degrees, stamina points. Rates are per second.
-- The stamina pill and the touch Up / Down pad are drawn by the game's interface (InterfaceConfig.Flight).
return {
	Birds = {
		Sparrow = { Speed = 24, Climb = 12, Turn = 210, Drain = 12.5, Refill = 25 },
		Crow = { Speed = 30, Climb = 14, Turn = 165, Drain = 10, Refill = 20 },
	},
	Default = "Crow", -- flyers without their own row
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
