-- Lab scene: the real InterfaceController on a fake server (no bridge is used): shows the XP strip, then an evolve choice.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AnimalConfig = require(ReplicatedStorage.Shared.Config.AnimalConfig)
local Config = require(ReplicatedStorage.Shared.Config.InterfaceConfig)
local Kit = require(ReplicatedStorage.Shared.Interface.Kit)
local Look = require(ReplicatedStorage.Shared.Interface.Look)
local SoundController = require(Players.LocalPlayer.PlayerScripts.Game.Controllers.SoundController)

local pg = Players.LocalPlayer.PlayerGui
local old = pg:FindFirstChild("InterfaceLab")
if old then old:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "InterfaceLab", true, false, 50
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.ClipToDeviceSafeArea = false
local stage = Instance.new("Frame")
stage.Name, stage.BackgroundTransparency = "Stage", 1
local scale = Instance.new("UIScale")
scale.Parent = stage
stage.Parent = gui
gui.Parent = pg
local host = { Sfx = { Play = function(name, pitch) SoundController.Play(Config.Sounds[name], nil, pitch) end } }
local v = gui.AbsoluteSize
local small = v.Y < Config.Small
local height = math.ceil(math.max(if small then Config.Small else Config.Height, Config.Narrow * v.Y / v.X))
local k = v.Y / height
scale.Scale, Kit.Scale = k, k
host.Width, host.Height = v.X / k, height
stage.Size = UDim2.fromOffset(v.X / k, height)
local look = Look.new(host, stage)
host.Pick = function(id) look:Picked(id) end
host.Alone = function(on) require(ReplicatedStorage.Packages.Icon).setTopbarEnabled(not on) game:GetService("GuiService").TouchControlsEnabled = not on end
shared.InterfaceLab = { look = look, host = host, A = AnimalConfig.Animals }
return string.format("stage %d x %d, k %.3f", host.Width, host.Height, k)
