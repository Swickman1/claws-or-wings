--[[
	MusicConfig — background music by mood (MusicController). The mood is picked every Check seconds:
	MusicController.SetOverride(mood) wins; else the first Rule whose player attribute is truthy; else
	Default. Moods crossfade over Fade seconds; a mood with several tracks rotates its playlist (starting
	at a random track), a single track loops. The SettingKey setting (true = off) silences the Music
	SoundGroup. APM Music and DistroKid tracks are licensed for every experience.
	Studio-edited playlists (Steal A Halloween Egg): Sounds in SoundService.<Folder>.<Mood> REPLACE that mood's
	Tracks, so the designer previews them in Studio and deletes the ones they don't like. Tracks is the fallback.
]]
return {
	Volume = 0.35, -- the Music SoundGroup volume
	Fade = 1.6, -- crossfade seconds
	Check = 0.5, -- seconds between mood checks
	SettingKey = "MusicOff", -- ClientState.Settings key that mutes music (Settings system)
	Default = "Main",
	Folder = "MusicTracks", -- SoundService.MusicTracks.<Mood>: optional Studio-edited playlists
	-- In priority order: while the player attribute is truthy (or equals Equals when set), that mood plays.
	-- e.g. { Attribute = "World", Equals = 2, Mood = "Halloween" } (+1 Log Rolling's per-world music).
	Rules = {
		-- Event music (Events system): an event with Music = "EclipseMusic" in EventsUiConfig sets that LOCAL player
		-- attribute while it runs. Give it a mood here (and a Moods entry), above the rules it should beat:
		-- { Attribute = "EclipseMusic", Mood = "Eclipse" },
		{ Attribute = "Chased", Mood = "Chase" },
	},

	Moods = {
		-- PLACEHOLDERS ONLY: replace with the game's own themed set (Preston 2026-11-30, Slime Army: "im getting tired of it").
		-- Search the Creator Store (APMOfficial / DistrokidOfficial) for the theme, one mood per situation, and drop them in
		-- SoundService.MusicTracks.<Mood> so he previews / deletes. taste lint `kit-default-music` fails a game still on these.
		Main = {
			Volume = 1,
			Tracks = {
				"rbxassetid://9040172578", -- APM "Trickle" (playful)
				"rbxassetid://1839782598", -- APM "Gentle Day"
				"rbxassetid://9042169165", -- APM "Glass Half Full"
				"rbxassetid://1840383905", -- APM "Happy Shoppers" (the kit author's pick)
			},
		},
		Calm = {
			Volume = 0.9,
			Tracks = {
				"rbxassetid://77590414162150", -- DistroKid "Echoes of Serenity"
				"rbxassetid://116882606930335", -- DistroKid "Stillness Beneath Skies"
			},
		},
		Chase = {
			Volume = 1.2,
			Tracks = { "rbxassetid://1847683499" }, -- the kit author's pick for chases
		},
	},
}
