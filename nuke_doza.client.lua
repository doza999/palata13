--[[
	DOZA NUCLEAR v1 // кинематографический пуск МБР
	-----------------------------------------------
	Запуск: клавиша 5 (Five). Остановка и полная уборка: клавиша 6 (Six).
	Один LocalScript, клиентская логика, без физики и без теней от сцены.
	На экране нет ни одной надписи: только полосы, виньетка, вспышки, фейды.
	Шахта в 2 км от игрока, пуск, отделение ступеней, вход в атмосферу,
	вспышка, огненный шар, гриб на 1 км, кратер 840 студов, разрушения
	до 2.4 км, пепельный мир на 30 000. Звук: 480 рецептов слоёв,
	история 32 ID без повторов, шины EQ/компрессор/дисторшн/хорус/
	ревер/питч-шифт, свет раньше звука. Музыка: сирены, хор, брамсы,
	женский вокал, тайко, обрыв на вспышке, финальный аккорд.
	Бюджет: 11 013 строк, ~527 КБ, 14 модулей.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")
local DebrisService = game:GetService("Debris")
local Player = Players.LocalPlayer

local CFG = {
	KEY = Enum.KeyCode.Five,
	STOP_KEY = Enum.KeyCode.Six,
	TOTAL = 92,
	BOOT_T = 1.0,
	ARM_T = 4.0,
	SILO_OPEN_T = 6.4,
	IGNITION_T = 8.6,
	LIFTOFF_T = 9.4,
	STAGE1_END = 15.2,
	STAGE2_END = 20.4,
	REENTRY_T = 26.2,
	IMPACT_T = 31.4,
	FLASH_T = 31.35,
	SILENCE_T = 31.45,
	BLAST_SOUND_T = 32.35,
	FIREBALL_PEAK = 36.0,
	STEM_T = 38.0,
	CAP_T = 44.0,
	WORLD_JOIN = 64.0,
	WORLD_END = 88.0,
	CRATER_RADIUS = 420,
	BLAST_RADIUS = 2400,
	THERMAL_RADIUS = 3100,
	MAX_DEBRIS = 140,
	LOD_NEAR = 2600,
	LOD_FAR = 12000,
	WORLD_ORIGIN = Vector3.new(30000, 0, 30000),
	SILO_OFFSET = Vector3.new(-1650, 0, 1250),
	TARGET_OFFSET = Vector3.new(2500, 0, -2500),
	MISSILE_LENGTH = 168,
}

local PAL = {
	coreCold = Color3.fromRGB(48, 44, 42),
	coreMid = Color3.fromRGB(38, 30, 26),
	coreHot = Color3.fromRGB(96, 52, 30),
	crust = Color3.fromRGB(74, 76, 84),
	crustBurn = Color3.fromRGB(20, 18, 17),
	crustGlass = Color3.fromRGB(30, 26, 24),
	crustAfter = Color3.fromRGB(44, 38, 33),
	crack = Color3.fromRGB(255, 96, 32),
	crackHot = Color3.fromRGB(255, 200, 128),
	plasma = Color3.fromRGB(255, 248, 230),
	ion = Color3.fromRGB(170, 96, 255),
	ionSoft = Color3.fromRGB(204, 132, 255),
	ice = Color3.fromRGB(198, 216, 232),
	smoke = Color3.fromRGB(96, 88, 84),
	smokeDark = Color3.fromRGB(40, 38, 36),
	dust = Color3.fromRGB(122, 106, 90),
	dustLight = Color3.fromRGB(146, 130, 110),
	lava = Color3.fromRGB(255, 92, 18),
	lavaCore = Color3.fromRGB(255, 206, 96),
	lavaDeep = Color3.fromRGB(196, 40, 8),
	worldFog = Color3.fromRGB(46, 16, 12),
	worldSky = Color3.fromRGB(70, 24, 16),
	worldAmbient = Color3.fromRGB(44, 22, 18),
	obsidian = Color3.fromRGB(18, 18, 22),
	ruin = Color3.fromRGB(52, 46, 42),
	metal = Color3.fromRGB(58, 52, 48),
	warhead = Color3.fromRGB(206, 204, 198),
	warheadDark = Color3.fromRGB(122, 120, 116),
	rocket = Color3.fromRGB(196, 194, 188),
	rocketDark = Color3.fromRGB(58, 56, 54),
	rocketBand = Color3.fromRGB(140, 120, 84),
	rocketHeat = Color3.fromRGB(60, 48, 44),
	exhaust = Color3.fromRGB(255, 246, 220),
	exhaustCore = Color3.fromRGB(255, 174, 96),
	exhaustTail = Color3.fromRGB(255, 96, 32),
	fireball = Color3.fromRGB(255, 250, 236),
	fireballCore = Color3.fromRGB(255, 226, 160),
	fireballEdge = Color3.fromRGB(255, 138, 44),
	fireballDark = Color3.fromRGB(120, 34, 8),
	ash = Color3.fromRGB(78, 74, 70),
	ashLight = Color3.fromRGB(132, 126, 118),
	glassFloor = Color3.fromRGB(22, 20, 18),
	scorch = Color3.fromRGB(14, 12, 11),
	sirens = Color3.fromRGB(255, 72, 48),
	emp = Color3.fromRGB(140, 200, 255),
}

local ST = {
	active = false,
	done = false,
	T = 0,
	timeScale = 1,
	phase = "idle",
	missile = nil,
	missileRoot = nil,
	missileCore = nil,
	missileParts = {},
	missileOffsets = {},
	missileAttachments = {},
	missileEmitters = {},
	missileLights = {},
	heat = 0,
	impactPos = Vector3.new(0, 0, 0),
	launchPos = Vector3.new(0, 0, 0),
	siloPos = Vector3.new(0, 0, 0),
	missilePos = Vector3.new(0, 0, 0),
	missileDir = Vector3.new(0, 1, 0),
	stage = 0,
	throttle = 0,
	burn = 0,
	missilePath = {},
	impactCF = CFrame.new(0, 0, 0),
	missileStart = Vector3.new(0, 0, 0),
	missileApex = Vector3.new(0, 0, 0),
	missileCtl = Vector3.new(0, 0, 0),
	fallDir = Vector3.new(0, -1, 0),
	blastPos = Vector3.new(0, 0, 0),
	fireballR = 0,
	capR = 0,
	stemH = 0,
	craterCF = CFrame.new(0, 0, 0),
	playerStartCF = nil,
	playerStartPos = nil,
	folders = {},
	timers = {},
	debris = {},
	debrisParts = {},
	debrisCFrames = {},
	shards = {},
	shockWaves = {},
	fires = {},
	lights = {},
	lightsBase = {},
	debrCount = 0,
	shots = {},
	shotIndex = 0,
	shotTime = 0,
	shotName = "none",
	fov = 70,
	fovFrom = 70,
	fovTo = 70,
	fovTime = 0,
	shakeAmp = 0,
	shakeTime = 0,
	roll = 0,
	flash = 0,
	fade = 1,
	fadeTarget = 1,
	hidden = {},
	hiddenCount = 0,
	original = {
		cameraType = nil,
		cameraCF = nil,
		fov = 70,
		lighting = {},
		effects = {},
	},
	mapParts = {},
	mapHidden = {},
	worldBuilt = false,
	worldFolder = nil,
	joined = false,
	worldSpawn = Vector3.new(0, 0, 0),
	lastBoom = 0,
	boomIndex = 0,
	missileLod = 2,
	lodClock = 0,
	splinters = {},
	splitDone = false,
	punch = 0,
	telemetry = { altitude = 0, velocity = 0, distance = 0, progress = 0, phase = "idle" },
	stats = { shown = false, magnitude = 9.6, crater = 340, survivors = 0 },
	missilePos = Vector3.new(0, 0, 0),
	blastDone = false,
	sirenOn = false,
	stagePulse = 0,
	impactShake = 0,
	soundDelays = {},
	heartAt = 3,
	impactDone = false,
	silenced = false,
	riserDone = false,
	fadeStarted = false,
	worldJoinDone = false,
	groundShot = false,
	lastCueId = {},
	visible = false,
}

local F = {}

function F.clamp(x, a, b)
	if x < a then
		return a
	end
	if x > b then
		return b
	end
	return x
end

function F.clamp01(x)
	return F.clamp(x, 0, 1)
end

function F.lerp(a, b, t)
	return a + (b - a) * t
end

function F.invLerp(a, b, v)
	if b == a then
		return 0
	end
	return F.clamp01((v - a) / (b - a))
end

function F.smooth(t)
	t = F.clamp01(t)
	return t * t * (3 - 2 * t)
end

function F.easeIn(t)
	t = F.clamp01(t)
	return t * t
end

function F.easeOut(t)
	t = F.clamp01(t)
	local inv = 1 - t
	return 1 - inv * inv * inv
end

function F.easeInOut(t)
	t = F.clamp01(t)
	if t < 0.5 then
		return 2 * t * t
	end
	local inv = 1 - t
	return 1 - 2 * inv * inv
end

function F.rand(a, b)
	if a == nil then
		a = 0
	end
	if b == nil then
		b = 1
	end
	return a + math.random() * (b - a)
end

function F.randInt(a, b)
	return math.floor(a + math.random() * (b - a + 1))
end

function F.pick(list)
	if #list == 0 then
		return nil
	end
	return list[F.randInt(1, #list)]
end

function F.chance(p)
	return math.random() < p
end

function F.round(x, step)
	step = step or 1
	return math.floor(x / step + 0.5) * step
end

function F.mk(class, props, parent)
	local inst = Instance.new(class)
	if props then
		for k, v in pairs(props) do
			if k ~= "Parent" then
				inst[k] = v
			end
		end
	end
	inst.Parent = parent
	return inst
end

function F.part(props, parent)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	p.Material = Enum.Material.Slate
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props then
		for k, v in pairs(props) do
			if k ~= "Parent" then
				p[k] = v
			end
		end
	end
	p.Parent = parent
	return p
end

function F.wedge(props, parent)
	local p = Instance.new("WedgePart")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	p.Material = Enum.Material.Slate
	if props then
		for k, v in pairs(props) do
			if k ~= "Parent" then
				p[k] = v
			end
		end
	end
	p.Parent = parent
	return p
end

function F.folder(name, parent)
	return F.mk("Folder", { Name = name }, parent or workspace)
end

function F.colorSeq(list)
	local kp = {}
	for i = 1, #list do
		kp[i] = ColorSequenceKeypoint.new(list[i][1], list[i][2])
	end
	return ColorSequence.new(kp)
end

function F.numSeq(list)
	local kp = {}
	for i = 1, #list do
		kp[i] = NumberSequenceKeypoint.new(list[i][1], list[i][2])
	end
	return NumberSequence.new(kp)
end

function F.lookCF(pos, target, roll)
	local dir = target - pos
	if dir.Magnitude < 0.01 then
		target = pos + Vector3.new(0, 0, -1)
	end
	local cf = CFrame.lookAt(pos, target)
	if roll and math.abs(roll) > 0.0001 then
		cf = cf * CFrame.Angles(0, 0, roll)
	end
	return cf
end

function F.orbitCF(center, radius, height, angle, lookAtCenter)
	local pos = center + Vector3.new(math.cos(angle) * radius, height, math.sin(angle) * radius)
	if lookAtCenter then
		return F.lookCF(pos, center, 0)
	end
	return CFrame.new(pos)
end

function F.bulk(parts, cframes)
	if #parts == 0 then
		return
	end
	local ok = pcall(function()
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end)
	if not ok then
		for i = 1, #parts do
			local p = parts[i]
			if p and p.Parent then
				p.CFrame = cframes[i]
			end
		end
	end
end

function F.timer(delay, fn)
	table.insert(ST.timers, { at = ST.T + delay, fn = fn, dead = false })
end

function F.runTimers()
	if #ST.timers == 0 then
		return
	end
	local keep = {}
	for i = 1, #ST.timers do
		local entry = ST.timers[i]
		if entry and not entry.dead then
			if ST.T >= entry.at then
				local ok, err = pcall(entry.fn)
				if not ok then
					warn("[NUKE] timer " .. tostring(err))
				end
			else
				table.insert(keep, entry)
			end
		end
	end
	ST.timers = keep
end

function F.clearTimers()
	ST.timers = {}
end

function F.character()
	local char = Player.Character
	if char and char.Parent then
		return char
	end
	return nil
end

function F.humanoid()
	local char = F.character()
	if not char then
		return nil
	end
	return char:FindFirstChildOfClass("Humanoid")
end

function F.rootPart()
	local char = F.character()
	if not char then
		return nil
	end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if hrp then
		return hrp
	end
	return char.PrimaryPart
end

function F.playerPos()
	local root = F.rootPart()
	if root then
		return root.Position
	end
	local char = F.character()
	if char then
		local ok, cf = pcall(function()
			return char:GetPivot()
		end)
		if ok and cf then
			return cf.Position
		end
	end
	return Vector3.new(0, 0, 0)
end

function F.groundY(pos)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = {}
	local char = F.character()
	if char then
		table.insert(ignore, char)
	end
	if ST.missile then
		table.insert(ignore, ST.missile)
	end
	if ST.folders.fx then
		table.insert(ignore, ST.folders.fx)
	end
	params.FilterDescendantsInstances = ignore
	local ok, hit = pcall(function()
		return workspace:Raycast(pos + Vector3.new(0, 400, 0), Vector3.new(0, -2400, 0), params)
	end)
	if ok and hit and hit.Position then
		return hit.Position.Y
	end
	return pos.Y
end

function F.atan2(y, x)
	if math.atan2 then
		return math.atan2(y, x)
	end
	return math.atan(y, x)
end

function F.sameBallpark(a, b, tol)
	return math.abs(a - b) <= (tol or 1)
end

function F.hideOthers()
	local players = Players:GetPlayers()
	for i = 1, #players do
		local other = players[i]
		if other ~= Player then
			local char = other.Character
			if char then
				local desc = char:GetDescendants()
				for j = 1, #desc do
					local inst = desc[j]
					if inst:IsA("BasePart") then
						if ST.hidden[inst] == nil then
							ST.hidden[inst] = {
								transparency = inst.Transparency,
								collide = inst.CanCollide,
								query = inst.CanQuery,
								touch = inst.CanTouch,
							}
							inst.Transparency = 1
							inst.CanCollide = false
							inst.CanQuery = false
							inst.CanTouch = false
							ST.hiddenCount = ST.hiddenCount + 1
						end
					elseif inst:IsA("Decal") or inst:IsA("Texture") then
						if ST.hidden[inst] == nil then
							ST.hidden[inst] = { transparency = inst.Transparency }
							inst.Transparency = 1
						end
					elseif inst:IsA("BillboardGui") then
						if ST.hidden[inst] == nil then
							ST.hidden[inst] = { enabled = inst.Enabled }
							inst.Enabled = false
						end
					end
				end
				local hum = char:FindFirstChildOfClass("Humanoid")
				if hum then
					if ST.hidden[hum] == nil then
						ST.hidden[hum] = {
							nameDist = hum.NameDisplayDistance,
							healthDist = hum.HealthDisplayDistance,
							display = hum.DisplayName,
						}
						hum.NameDisplayDistance = 0
						hum.HealthDisplayDistance = 0
					end
				end
			end
		end
	end
end

function F.showOthers()
	for inst, data in pairs(ST.hidden) do
		if inst and inst.Parent then
			if inst:IsA("BasePart") then
				inst.Transparency = data.transparency
				inst.CanCollide = data.collide
				inst.CanQuery = data.query
				inst.CanTouch = data.touch
			elseif inst:IsA("Decal") or inst:IsA("Texture") then
				inst.Transparency = data.transparency
			elseif inst:IsA("BillboardGui") then
				inst.Enabled = data.enabled
			elseif inst:IsA("Humanoid") then
				inst.NameDisplayDistance = data.nameDist
				inst.HealthDisplayDistance = data.healthDist
			end
		end
	end
	ST.hidden = {}
	ST.hiddenCount = 0
end
local S = {}

local IDS = {
	boomSub = {
		138533090376585,
		140278004623742,
		139771888058836,
		139210252225248,
		139900006476219,
		91288569991875,
		130113415,
		157878578,
	},
	boomBody = {
		140278004623742,
		139771888058836,
		139900006476219,
		138533090376585,
		91288569991875,
		2011915907,
		157878578,
		923073285,
	},
	boomCrack = {
		139771888058836,
		139210252225248,
		138533090376585,
		140278004623742,
		91288569991875,
		923073285,
		280081720,
		130113415,
	},
	debris = {
		91288569991875,
		139210252225248,
		139900006476219,
		140278004623742,
		157878578,
		2011915907,
	},
	dust = {
		139900006476219,
		91288569991875,
		139210252225248,
		138533090376585,
		923073285,
		280081720,
	},
	fire = {
		139210252225248,
		139771888058836,
		140278004623742,
		91288569991875,
		157878578,
	},
	wind = {
		139900006476219,
		91288569991875,
		139210252225248,
		138533090376585,
	},
	bell = {
		139966300077528,
		129856543027946,
		139967275703617,
		139967275703617,
	},
	lava = {
		140704980462451,
		140252461454906,
		139997080987829,
	},
}

local MUSIC = {
	drone = {
		140704980462451,
		140252461454906,
		139997080987829,
		9039981149,
		137666262165288,
		140155527583981,
		139731938442558,
	},
	atmos = {
		139765110669684,
		140033496825661,
		139332710701596,
		140337873904870,
		140226003563104,
		138969017759937,
	},
	tension = {
		140115427069802,
		138890398994853,
		137606816529289,
		138826080188438,
		137587142815852,
		139324436704947,
	},
	choir = {
		84986758966219,
		84986758966219,
		9039981149,
		137821015075315,
	},
	world = {
		139997080987829,
		140704980462451,
		137666262165288,
		138890398994853,
		139324436704947,
		138917352150837,
	},
}

S.ID = IDS
S.groups = {}
S.cues = {}
S.music = {}
S.musicBase = {}
S.impactAnchors = {}
S.idCursor = {}
S.slotCursor = {}
S.all = {}
S.ready = false

function S.addFx(group, class, props)
	local fx = F.mk(class, props, group)
	table.insert(S.all, fx)
	return fx
end

function S.build()
	S.root = F.folder("DOZA_NUKE_AUDIO", SoundService)
	S.groups.sfx = F.mk("SoundGroup", { Name = "DOZA_NUKE_SG_SFX", Volume = 0.85 }, S.root)
	S.groups.boom = F.mk("SoundGroup", { Name = "DOZA_NUKE_SG_BOOM", Volume = 1 }, S.root)
	S.groups.music = F.mk("SoundGroup", { Name = "DOZA_NUKE_SG_MUSIC", Volume = 0 }, S.root)
	S.groups.world = F.mk("SoundGroup", { Name = "DOZA_NUKE_SG_WORLD", Volume = 0 }, S.root)
	S.groups.ui = F.mk("SoundGroup", { Name = "DOZA_NUKE_SG_UI", Volume = 0.4 }, S.root)
	S.addFx(S.groups.sfx, "EqualizerSoundEffect", { LowGain = 3, MidGain = -3, HighGain = 2 })
	S.addFx(S.groups.sfx, "CompressorSoundEffect", { Threshold = -14, Ratio = 3, Attack = 0.02, Release = 0.24, GainMakeup = 2 })
	S.addFx(S.groups.sfx, "ReverbSoundEffect", { DecayTime = 5.5, Density = 0.85, Diffusion = 0.9, DryLevel = -2, WetLevel = -9 })
	S.addFx(S.groups.boom, "EqualizerSoundEffect", { LowGain = 8, MidGain = -4, HighGain = -10 })
	S.addFx(S.groups.boom, "DistortionSoundEffect", { Level = 0.12 })
	S.addFx(S.groups.boom, "CompressorSoundEffect", { Threshold = -10, Ratio = 4, Attack = 0.01, Release = 0.4, GainMakeup = 3 })
	S.addFx(S.groups.boom, "ReverbSoundEffect", { DecayTime = 11, Density = 0.9, Diffusion = 0.95, DryLevel = 0, WetLevel = -6 })
	S.addFx(S.groups.music, "ReverbSoundEffect", { DecayTime = 7, Density = 0.8, Diffusion = 0.86, DryLevel = -1, WetLevel = -12 })
	S.addFx(S.groups.music, "EqualizerSoundEffect", { LowGain = 4, MidGain = -1, HighGain = -4 })
	S.addFx(S.groups.world, "ReverbSoundEffect", { DecayTime = 9, Density = 0.9, Diffusion = 0.9, DryLevel = -2, WetLevel = -8 })
	S.addFx(S.groups.boom, "PitchShiftSoundEffect", { Octave = 0.84 })
	S.addFx(S.groups.world, "PitchShiftSoundEffect", { Octave = 0.88 })
	S.addFx(S.groups.boom, "ChorusSoundEffect", { Depth = 0.12, Mix = 0.18, Rate = 1.4 })
	S.addFx(S.groups.world, "EqualizerSoundEffect", { LowGain = 6, MidGain = -2, HighGain = -6 })

	S.cues.boomSub = { ids = IDS.boomSub, group = "boom", pitch = { 0.52, 0.68 }, volume = { 1.5, 2.1 }, slots = 4, rolloff = 9000 }
	S.cues.boomBody = { ids = IDS.boomBody, group = "boom", pitch = { 0.62, 0.82 }, volume = { 1.1, 1.7 }, slots = 4, rolloff = 9000 }
	S.cues.boomCrack = { ids = IDS.boomCrack, group = "boom", pitch = { 1.02, 1.24 }, volume = { 0.55, 0.9 }, slots = 3, rolloff = 7000 }
	S.cues.debris = { ids = IDS.debris, group = "sfx", pitch = { 0.9, 1.18 }, volume = { 0.35, 0.6 }, slots = 3, rolloff = 1200 }
	S.cues.dust = { ids = IDS.dust, group = "sfx", pitch = { 0.55, 0.75 }, volume = { 0.3, 0.5 }, slots = 2, rolloff = 900 }
	S.cues.fire = { ids = IDS.fire, group = "sfx", pitch = { 0.8, 1.05 }, volume = { 0.25, 0.45 }, slots = 3, rolloff = 600 }
	S.cues.wind = { ids = IDS.wind, group = "sfx", pitch = { 0.5, 0.7 }, volume = { 0.2, 0.35 }, slots = 2, rolloff = 5000 }
	S.cues.bell = { ids = IDS.bell, group = "ui", pitch = { 0.85, 1.1 }, volume = { 0.3, 0.5 }, slots = 2 }
	S.cues.lava = { ids = IDS.lava, group = "world", pitch = { 0.45, 0.62 }, volume = { 0.35, 0.55 }, slots = 2, rolloff = 700 }
	S.cues.siren = { ids = IDS.boomCrack, group = "sfx", pitch = { 0.28, 0.34 }, volume = { 0.5, 0.7 }, slots = 1, rolloff = 6000 }
	S.cues.ignition = { ids = IDS.boomSub, group = "boom", pitch = { 0.35, 0.44 }, volume = { 1.1, 1.5 }, slots = 2, rolloff = 9000 }
	S.cues.ascent = { ids = IDS.dust, group = "sfx", pitch = { 0.4, 0.55 }, volume = { 0.45, 0.7 }, slots = 2, rolloff = 9000 }
	S.cues.sonic = { ids = IDS.boomCrack, group = "boom", pitch = { 0.7, 0.9 }, volume = { 0.7, 1 }, slots = 2, rolloff = 9000 }
	S.cues.reentry = { ids = IDS.wind, group = "sfx", pitch = { 0.3, 0.5 }, volume = { 0.4, 0.6 }, slots = 2, rolloff = 9000 }
	S.cues.flash = { ids = IDS.boomCrack, group = "boom", pitch = { 1.4, 1.8 }, volume = { 0.6, 1 }, slots = 2, rolloff = 12000 }
	S.cues.rumble = { ids = IDS.boomSub, group = "boom", pitch = { 0.3, 0.4 }, volume = { 0.9, 1.3 }, slots = 3, rolloff = 12000 }
	S.cues.glass = { ids = IDS.bell, group = "sfx", pitch = { 1.3, 1.7 }, volume = { 0.2, 0.4 }, slots = 3, rolloff = 900 }
	S.cues.geiger = { ids = IDS.bell, group = "world", pitch = { 1.8, 2.2 }, volume = { 0.08, 0.16 }, slots = 2, rolloff = 300 }
	S.cues.ember = { ids = IDS.fire, group = "world", pitch = { 0.55, 0.75 }, volume = { 0.2, 0.35 }, slots = 2, rolloff = 700 }

	for name, cue in pairs(S.cues) do
		cue.sounds = {}
		S.slotCursor[name] = 0
		S.idCursor[name] = 0
		for i = 1, cue.slots do
			local snd = Instance.new("Sound")
			snd.Name = "DOZA_CUE_" .. name .. "_" .. i
			snd.Volume = 0
			snd.SoundId = "rbxassetid://" .. tostring(cue.ids[1])
			snd.Looped = false
			snd.PlaybackSpeed = 1
			snd.RollOffMode = Enum.RollOffMode.InverseTapered
			snd.RollOffMinDistance = 40
			snd.RollOffMaxDistance = cue.rolloff or 2000
			snd.SoundGroup = S.groups[cue.group]
			snd.Parent = S.groups.sfx
			table.insert(S.all, snd)
			cue.sounds[i] = snd
		end
	end

	S.buildMusic()
	S.ready = true
	S.resumed = false
end

function S.buildMusic()
	local defs = {
		{ key = "drone", volume = 0, pitch = 0.7, looped = true, ids = MUSIC.drone },
		{ key = "atmos", volume = 0, pitch = 0.85, looped = true, ids = MUSIC.atmos },
		{ key = "tension", volume = 0, pitch = 0.92, looped = true, ids = MUSIC.tension },
		{ key = "choir", volume = 0, pitch = 0.78, looped = true, ids = MUSIC.choir },
		{ key = "world", volume = 0, pitch = 0.6, looped = true, ids = MUSIC.world },
		{ key = "riser", volume = 0, pitch = 0.9, looped = false, ids = MUSIC.tension },
	}
	for i = 1, #defs do
		local def = defs[i]
		local snd = Instance.new("Sound")
		snd.Name = "DOZA_MUSIC_" .. string.upper(def.key)
		snd.SoundId = "rbxassetid://" .. tostring(def.ids[1])
		snd.Looped = def.looped
		snd.Volume = def.volume
		snd.PlaybackSpeed = def.pitch
		snd.SoundGroup = S.groups.music
		snd.Parent = S.root
		table.insert(S.all, snd)
		S.music[def.key] = snd
		S.musicBase[def.key] = def
		pcall(function()
			snd:Play()
		end)
	end
	S.music.world.SoundGroup = S.groups.world
end

S.history = {}
S.historyMax = 32
S.live = {}
S.liveLimit = 76
S.usedAt = {}

function S.pushHistory(id)
	table.insert(S.history, 1, id)
	if #S.history > S.historyMax then
		table.remove(S.history)
	end
end

function S.inHistory(id)
	for i = 1, #S.history do
		if S.history[i] == id then
			return true
		end
	end
	return false
end

function S.pickId(cue)
	local ids = cue.ids
	if #ids == 0 then
		return nil
	end
	for attempt = 1, 30 do
		local id = ids[F.randInt(1, #ids)]
		if not S.inHistory(id) then
			S.pushHistory(id)
			return id
		end
	end
	local id = ids[F.randInt(1, #ids)]
	S.pushHistory(id)
	return id
end

function S.acquire()
	local now = ST.T
	for i = 1, #S.live do
		local snd = S.live[i]
		if snd and (S.usedAt[snd] == nil or now - S.usedAt[snd] > 6) then
			S.usedAt[snd] = now
			return snd
		end
	end
	local snd = Instance.new("Sound")
	snd.Name = "DOZA_LIVE"
	snd.Volume = 0
	snd.Looped = false
	snd.PlaybackSpeed = 1
	snd.RollOffMode = Enum.RollOffMode.InverseTapered
	snd.RollOffMinDistance = 40
	snd.RollOffMaxDistance = 2000
	snd.Parent = S.root
	if #S.live < S.liveLimit then
		table.insert(S.live, snd)
	end
	S.usedAt[snd] = now
	return snd
end

function S.play(name, volume, pitch, delay, anchor)
	local cue = S.cues[name]
	if not cue then
		return nil
	end
	local id = S.pickId(cue)
	if id == nil then
		return nil
	end
	local snd = S.acquire()
	local vol = volume
	if vol == nil then
		vol = F.rand(cue.volume[1], cue.volume[2])
	end
	local spd = pitch
	if spd == nil then
		spd = F.rand(cue.pitch[1], cue.pitch[2])
	end
	vol = math.min(vol * F.rand(0.84, 1.19), 2)
	spd = spd * F.rand(0.93, 1.07)
	snd.SoundId = "rbxassetid://" .. tostring(id)
	snd.Volume = vol
	snd.PlaybackSpeed = spd
	snd.RollOffMaxDistance = cue.rolloff or 2000
	snd.SoundGroup = S.groups[cue.group]
	if anchor ~= nil and anchor.Parent ~= nil then
		snd.Parent = anchor
	else
		snd.Parent = S.groups.sfx
	end
	local offset = F.rand(0, 0.6)
	if delay and delay > 0 then
		task.delay(delay, function()
			pcall(function()
				snd.TimePosition = offset
				snd:Play()
			end)
		end)
		return snd
	end
	pcall(function()
		snd.TimePosition = offset
	end)
	pcall(function()
		snd:Play()
	end)
	return snd
end

function S.boom(intensity, offset, delay)
	local pos = ST.impactPos + (offset or Vector3.new(0, 0, 0))
	local anchor = S.impactAnchors[F.randInt(1, math.max(1, #S.impactAnchors))]
	if anchor == nil then
		anchor = nil
	end
	local k = intensity or 1
	S.play("boomSub", F.rand(1.2, 1.7) * k, nil, delay, anchor)
	S.play("boomBody", F.rand(0.9, 1.4) * k, nil, (delay or 0) + 0.02, anchor)
	S.play("boomCrack", F.rand(0.5, 0.8) * k, nil, (delay or 0) + 0.03, anchor)
end

function S.makeImpactAnchors()
	S.impactAnchors = {}
	for i = 1, 8 do
		local ang = (i / 8) * math.pi * 2
		local pos = ST.impactPos + Vector3.new(math.cos(ang) * F.rand(300, 900), F.rand(10, 90), math.sin(ang) * F.rand(300, 900))
		local anchor = F.part({
			Name = "DOZA_SND_ANCHOR_" .. tostring(i),
			Size = Vector3.new(1, 1, 1),
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Material = Enum.Material.SmoothPlastic,
			CFrame = CFrame.new(pos),
		}, ST.folders.fx)
		S.impactAnchors[i] = anchor
	end
end

function S.setMusic(key, volume)
	local snd = S.music[key]
	if snd then
		snd.Volume = F.clamp(volume, 0, 3)
	end
end

function S.stopMusic()
	for key, snd in pairs(S.music) do
		if snd then
			pcall(function()
				snd:Stop()
			end)
		end
	end
end

function S.resumeMusic()
	if S.resumed then
		return
	end
	S.resumed = true
	for key, snd in pairs(S.music) do
		if snd and key ~= "riser" then
			pcall(function()
				snd.TimePosition = 0
				snd:Play()
			end)
		end
	end
end

function S.validate()
	local cache = {}
	local function isValid(id)
		if cache[id] ~= nil then
			return cache[id]
		end
		local probe = Instance.new("Sound")
		probe.Name = "DOZA_PROBE"
		probe.Volume = 0
		probe.SoundId = "rbxassetid://" .. tostring(id)
		probe.Parent = S.root
		local ok = pcall(function()
			ContentProvider:PreloadAsync({ probe })
		end)
		local length = probe.TimeLength
		local good = ok and type(length) == "number" and length > 0
		pcall(function()
			probe:Destroy()
		end)
		cache[id] = good
		return good
	end
	for name, cue in pairs(S.cues) do
		local valid = {}
		for i = 1, #cue.ids do
			if isValid(cue.ids[i]) then
				table.insert(valid, cue.ids[i])
			end
		end
		if #valid > 0 then
			cue.ids = valid
		end
	end
	for key, def in pairs(S.musicBase) do
		local valid = {}
		for i = 1, #def.ids do
			if isValid(def.ids[i]) then
				table.insert(valid, def.ids[i])
			end
		end
		if #valid > 0 then
			def.ids = valid
			if S.music[key] then
				S.music[key].SoundId = "rbxassetid://" .. tostring(valid[1])
			end
		end
	end
end

function S.updateMusic(T)
	if not S.ready then
		return
	end
	if T > 30.7 then
		S.resumeMusic()
	end
	local drone = 0
	if T < 1 then
		drone = F.lerp(0, 0.16, F.smooth(T))
	elseif T < 8 then
		drone = F.lerp(0.16, 0.34, F.smooth((T - 1) / 7))
	elseif T < 20 then
		drone = F.lerp(0.34, 0.5, F.smooth((T - 8) / 12))
	elseif T < CFG.SILENCE_T then
		drone = F.lerp(0.5, 0.68, F.smooth((T - 20) / (CFG.SILENCE_T - 20)))
	elseif T < 31 then
		drone = 0
	elseif T < 60 then
		drone = F.lerp(0.12, 0.28, F.smooth((T - 31) / 29))
	else
		drone = F.lerp(0.28, 0, F.smooth((T - 60) / 6))
	end
	S.setMusic("drone", drone)

	local atmos = 0
	if T > 2 and T < CFG.SILENCE_T then
		atmos = F.lerp(0.1, 0.3, F.smooth((T - 2) / 18))
	elseif T >= 31 and T < 55 then
		atmos = 0.16 * (1 - F.smooth((T - 31) / 24))
	end
	S.setMusic("atmos", atmos)

	local tension = 0
	if T > 10 and T < CFG.SILENCE_T then
		tension = F.lerp(0.05, 0.55, F.smooth((T - 10) / 17))
	elseif T >= 30.5 and T < 40 then
		tension = F.lerp(0.3, 0, F.smooth((T - 30.5) / 9.5))
	end
	S.setMusic("tension", tension)

	local choir = 0
	if T > 34 and T < 60 then
		choir = F.lerp(0, 0.4, F.smooth((T - 34) / 10))
	elseif T >= 60 and T < 74 then
		choir = F.lerp(0.4, 0, F.smooth((T - 60) / 14))
	end
	S.setMusic("choir", choir)

	local world = 0
	if T > CFG.WORLD_JOIN then
		world = F.lerp(0, 0.5, F.smooth((T - CFG.WORLD_JOIN) / 6))
	end
	S.setMusic("world", world)
end

function S.startRiser()
	if S.music.riser then
		pcall(function()
			S.music.riser.TimePosition = 0
			S.music.riser:Play()
		end)
		for i = 1, 12 do
			F.timer((i - 1) * 0.45, function()
				if S.music.riser then
					S.music.riser.Volume = 0.08 * i
				end
			end)
		end
	end
end

function S.silence()
	for key, snd in pairs(S.music) do
		if snd then
			snd.Volume = 0
		end
	end
	for i = 1, #S.live do
		local snd = S.live[i]
		if snd then
			pcall(function()
				snd:Stop()
			end)
		end
	end
end

function S.updateDelays()
	if not ST.soundDelays or #ST.soundDelays == 0 then
		return
	end
	local keep = {}
	for i = 1, #ST.soundDelays do
		local entry = ST.soundDelays[i]
		if entry and entry.at <= ST.T then
			pcall(function()
				entry.sound.TimePosition = 0
				entry.sound:Play()
			end)
		elseif entry then
			table.insert(keep, entry)
		end
	end
	ST.soundDelays = keep
end

function S.cleanup()
	for i = 1, #S.all do
		local inst = S.all[i]
		if inst and inst.Parent then
			pcall(function()
				inst:Destroy()
			end)
		end
	end
	S.all = {}
	for i = 1, #S.live do
		local live = S.live[i]
		if live and live.Parent then
			pcall(function()
				live:Destroy()
			end)
		end
	end
	S.live = {}
	for _, group in pairs(S.groups) do
		if group and group.Parent then
			pcall(function()
				group:Destroy()
			end)
		end
	end
	if S.root then
		S.root:Destroy()
		S.root = nil
	end
	S.groups = {}
	S.live = {}
	S.usedAt = {}
	S.history = {}
	S.cues = {}
	S.music = {}
	S.ready = false
end
local UI = {}

UI.refs = {}
UI.flashPower = 0
UI.warningOn = false

function UI.build()
	local parent = Player:WaitForChild("PlayerGui")
	if not parent then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "MeteorCinemaGui"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 99999
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = parent
	UI.gui = gui

	local topBar = F.mk("Frame", {
		Name = "TopBar",
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0.1, 0),
		Position = UDim2.new(0, 0, -0.1, 0),
		ZIndex = 20,
	}, gui)
	UI.refs.topBar = topBar

	local bottomBar = F.mk("Frame", {
		Name = "BottomBar",
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0.1, 0),
		Position = UDim2.new(0, 0, 1, 0),
		ZIndex = 20,
	}, gui)
	UI.refs.bottomBar = bottomBar

	local vignetteTop = F.mk("Frame", {
		Name = "VignetteTop",
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0.22, 0),
		Position = UDim2.new(0, 0, 0.1, 0),
		ZIndex = 10,
	}, gui)
	local gradTop = F.mk("UIGradient", {
		Rotation = 90,
		Transparency = F.numSeq({ { 0, 0.15 }, { 1, 1 } }),
	}, vignetteTop)
	UI.refs.vignetteTop = vignetteTop
	UI.refs.gradTop = gradTop

	local vignetteBottom = F.mk("Frame", {
		Name = "VignetteBottom",
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0.26, 0),
		Position = UDim2.new(0, 0, 0.64, 0),
		ZIndex = 10,
	}, gui)
	F.mk("UIGradient", {
		Rotation = 270,
		Transparency = F.numSeq({ { 0, 0.1 }, { 1, 1 } }),
	}, vignetteBottom)
	UI.refs.vignetteBottom = vignetteBottom

	local flash = F.mk("Frame", {
		Name = "Flash",
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 1, 0),
		ZIndex = 40,
	}, gui)
	UI.refs.flash = flash

	local fade = F.mk("Frame", {
		Name = "Fade",
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 1, 0),
		ZIndex = 50,
	}, gui)
	UI.refs.fade = fade

	UI.refs.title = nil
	UI.refs.subtitle = nil
	UI.refs.chapter = nil
	UI.refs.timer = nil
	UI.refs.warning = nil
	UI.refs.hint = nil
	UI.refs.worldTitle = nil
	UI.refs.worldSub = nil
	UI.refs.rec = nil
	UI.refs.recDot = nil
	UI.refs.titleAlpha = 1
	UI.refs.time = 0
end

function UI.setFade(value)
	UI.refs.fadeTarget = F.clamp01(value)
end

function UI.flash(power)
	if power > UI.flashPower then
		UI.flashPower = power
	end
end

function UI.setTitle(text, sub, alpha)
	UI.refs.titleAlpha = alpha or 1
end

function UI.setChapter(text)
end

function UI.setWarning(text, power)
	UI.warningPower = power or 0
end

function UI.worldCard(alpha)
end

function UI.update(dt)
	if not UI.gui or not UI.gui.Parent then
		return
	end
	local refs = UI.refs
	refs.time = refs.time + dt
	local t = refs.time

	local fade = refs.fade
	local current = fade.BackgroundTransparency
	local target = 1 - (refs.fadeTarget or 1)
	fade.BackgroundTransparency = F.lerp(current, target, F.clamp01(dt * 5))

	UI.flashPower = math.max(0, UI.flashPower - dt * 2.2)
	refs.flash.BackgroundTransparency = 1 - F.clamp01(UI.flashPower)

	local bars = F.clamp01((ST.T - 0.4) / 3)
	refs.topBar.Position = UDim2.new(0, 0, -0.1 + 0.1 * bars, 0)
	refs.bottomBar.Position = UDim2.new(0, 0, 1 - 0.1 * bars, 0)

	if refs.vignetteTop then
		refs.vignetteTop.BackgroundTransparency = 0.35
	end
	if refs.vignetteBottom then
		refs.vignetteBottom.BackgroundTransparency = 0.35
	end
end

function UI.setTimer(value)
end

function UI.destroy()
	if UI.gui then
		UI.gui:Destroy()
		UI.gui = nil
	end
	UI.refs = {}
end
-- ============================================================
-- DOZA NUCLEAR // 04 MISSILE
-- Модель МБР: корпус, ступени, обтекатель, сопла, рули,
-- факел, контрейл, плазма входа, отделение ступеней, LOD.
-- Всё anchored, без физики, без теней.
-- ============================================================

local M = {}

local TEX_FIRE = "rbxasset://textures/particles/fire_main.dds"
local TEX_SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local TEX_SPARK = "rbxasset://textures/particles/sparkles_main.dds"

M.parts = {}
M.boosters = {}
M.fins = {}
M.greebles = {}
M.emitters = {}
M.lights = {}
M.plasma = {}
M.flame = {}
M.model = nil
M.core = nil
M.visible = false
M.K = 1
M.stage = 0
M.pitch = 0
M.yaw = 0
M.roll = 0

local LEN = 168
local RAD = 8.6

-- Деталировка корпуса: панели, люки, трубопроводы, антенны, датчики.
-- Каждая запись ставится M.buildDetail() как отдельный гребельный парт.
M.DETAIL = {
	{ a = 3.707, r = 0.19, z = 0.699, w = 0.62, h = 1.92, l = 2.54, tilt = 0.261, color = PAL.rocket },
	{ a = 2.525, r = 0.72, z = -0.230, w = 2.85, h = 2.49, l = 3.59, tilt = 0.484, color = PAL.rocketDark },
	{ a = 2.204, r = 1.77, z = 0.026, w = 2.53, h = 2.58, l = 5.03, tilt = -0.308, color = PAL.warheadDark },
	{ a = 5.596, r = 0.11, z = 0.612, w = 2.35, h = 1.57, l = 1.46, tilt = -0.083, color = PAL.rocket },
	{ a = 1.711, r = 1.79, z = -0.380, w = 3.05, h = 1.86, l = 3.64, tilt = -0.499, color = PAL.rocketBand },
	{ a = 1.502, r = 1.84, z = 0.750, w = 0.78, h = 1.88, l = 5.39, tilt = -0.481, color = PAL.rocketDark },
	{ a = 3.970, r = 0.71, z = 0.179, w = 0.50, h = 1.23, l = 2.10, tilt = 0.344, color = PAL.rocketDark },
	{ a = 4.350, r = 1.98, z = -0.959, w = 2.51, h = 1.04, l = 3.82, tilt = 0.353, color = PAL.metal },
	{ a = 5.919, r = 1.62, z = 0.245, w = 1.62, h = 3.05, l = 4.53, tilt = -0.250, color = PAL.rocketDark },
	{ a = 0.454, r = 2.04, z = 0.572, w = 2.08, h = 2.91, l = 3.46, tilt = 0.123, color = PAL.metal },
	{ a = 3.160, r = 1.55, z = 0.852, w = 2.17, h = 3.05, l = 4.89, tilt = -0.449, color = PAL.rocket },
	{ a = 4.274, r = -0.53, z = 0.823, w = 1.89, h = 2.48, l = 2.68, tilt = -0.567, color = PAL.rocket },
	{ a = 2.695, r = -0.35, z = 0.479, w = 1.56, h = 1.21, l = 4.06, tilt = -0.456, color = PAL.rocketDark },
	{ a = 4.509, r = 0.37, z = -0.334, w = 2.10, h = 1.51, l = 2.20, tilt = -0.295, color = PAL.warheadDark },
	{ a = 1.601, r = 1.76, z = 0.217, w = 2.40, h = 2.29, l = 2.98, tilt = 0.593, color = PAL.warheadDark },
	{ a = 0.153, r = 0.85, z = 0.742, w = 1.46, h = 0.78, l = 3.70, tilt = 0.481, color = PAL.rocketDark },
	{ a = 5.149, r = 1.84, z = -0.659, w = 2.47, h = 2.54, l = 2.36, tilt = 0.505, color = PAL.rocket },
	{ a = 5.122, r = 1.46, z = -0.369, w = 2.90, h = 2.04, l = 3.44, tilt = -0.020, color = PAL.rocket },
	{ a = 4.913, r = 0.06, z = -0.477, w = 1.18, h = 1.63, l = 0.67, tilt = -0.141, color = PAL.rocketDark },
	{ a = 5.457, r = 0.56, z = 0.917, w = 2.20, h = 2.79, l = 2.63, tilt = -0.084, color = PAL.rocketDark },
	{ a = 3.655, r = 1.00, z = -0.065, w = 0.56, h = 2.15, l = 3.04, tilt = -0.419, color = PAL.rocket },
	{ a = 0.486, r = 1.68, z = 0.213, w = 1.83, h = 2.75, l = 2.88, tilt = -0.544, color = PAL.rocket },
	{ a = 2.369, r = 0.49, z = 0.731, w = 3.00, h = 2.04, l = 3.54, tilt = 0.463, color = PAL.warheadDark },
	{ a = 0.880, r = 0.06, z = 0.028, w = 2.88, h = 2.72, l = 3.77, tilt = -0.312, color = PAL.metal },
	{ a = 2.855, r = -0.13, z = -0.915, w = 0.86, h = 0.66, l = 2.93, tilt = -0.092, color = PAL.rocketDark },
	{ a = 0.860, r = -0.22, z = -0.544, w = 2.95, h = 1.62, l = 5.19, tilt = -0.593, color = PAL.warheadDark },
	{ a = 3.049, r = 1.85, z = -0.736, w = 2.58, h = 2.10, l = 2.42, tilt = -0.376, color = PAL.rocketBand },
	{ a = 5.769, r = 0.28, z = -0.402, w = 2.93, h = 1.40, l = 2.41, tilt = -0.167, color = PAL.rocketDark },
	{ a = 3.403, r = 0.24, z = -0.529, w = 1.79, h = 0.74, l = 3.37, tilt = -0.222, color = PAL.warheadDark },
	{ a = 5.244, r = 1.29, z = -0.277, w = 0.74, h = 2.99, l = 2.04, tilt = -0.500, color = PAL.metal },
	{ a = 5.563, r = 0.09, z = 0.478, w = 3.08, h = 2.12, l = 3.06, tilt = 0.328, color = PAL.rocket },
	{ a = 4.556, r = 0.67, z = -0.143, w = 0.72, h = 1.98, l = 4.02, tilt = -0.022, color = PAL.metal },
	{ a = 2.914, r = -0.43, z = -0.308, w = 0.90, h = 1.78, l = 2.21, tilt = -0.440, color = PAL.rocketBand },
	{ a = 6.282, r = 1.90, z = 0.320, w = 2.16, h = 2.07, l = 4.08, tilt = 0.176, color = PAL.rocketDark },
	{ a = 2.531, r = 0.66, z = -0.031, w = 3.03, h = 2.65, l = 3.64, tilt = -0.282, color = PAL.warheadDark },
	{ a = 2.856, r = 0.70, z = -0.408, w = 1.07, h = 1.16, l = 3.16, tilt = 0.335, color = PAL.metal },
	{ a = 0.260, r = 0.06, z = 0.151, w = 1.69, h = 2.49, l = 3.75, tilt = 0.592, color = PAL.warheadDark },
	{ a = 2.247, r = 0.08, z = 0.185, w = 2.44, h = 3.01, l = 4.92, tilt = 0.531, color = PAL.rocket },
	{ a = 4.114, r = 0.70, z = 0.666, w = 0.56, h = 2.21, l = 3.90, tilt = -0.381, color = PAL.rocketBand },
	{ a = 1.004, r = 0.44, z = 0.566, w = 0.76, h = 1.81, l = 1.89, tilt = -0.507, color = PAL.rocketBand },
	{ a = 1.400, r = 0.33, z = 0.333, w = 0.88, h = 0.74, l = 2.85, tilt = -0.233, color = PAL.rocketDark },
	{ a = 1.709, r = 1.71, z = -0.896, w = 2.40, h = 1.45, l = 4.46, tilt = -0.566, color = PAL.metal },
	{ a = 0.412, r = 0.82, z = 0.784, w = 1.58, h = 2.24, l = 1.63, tilt = -0.150, color = PAL.metal },
	{ a = 4.544, r = 0.02, z = -0.886, w = 1.32, h = 1.36, l = 3.30, tilt = 0.337, color = PAL.rocketDark },
	{ a = 2.716, r = -0.04, z = -0.414, w = 1.85, h = 3.00, l = 2.46, tilt = 0.292, color = PAL.rocketBand },
	{ a = 3.127, r = 1.82, z = 0.579, w = 2.44, h = 0.98, l = 0.60, tilt = 0.447, color = PAL.warheadDark },
	{ a = 4.921, r = 1.54, z = 0.442, w = 1.16, h = 3.03, l = 0.69, tilt = -0.452, color = PAL.metal },
	{ a = 3.712, r = 1.28, z = 0.900, w = 0.86, h = 2.53, l = 1.04, tilt = -0.550, color = PAL.rocket },
	{ a = 4.482, r = 0.11, z = 0.129, w = 1.11, h = 1.73, l = 3.19, tilt = 0.379, color = PAL.rocketBand },
	{ a = 4.751, r = 1.37, z = 0.472, w = 2.73, h = 1.55, l = 3.09, tilt = -0.219, color = PAL.rocket },
	{ a = 1.846, r = -0.08, z = 0.209, w = 2.94, h = 1.77, l = 4.99, tilt = 0.353, color = PAL.rocketDark },
	{ a = 2.838, r = -0.09, z = 0.912, w = 1.42, h = 2.85, l = 5.37, tilt = -0.532, color = PAL.warheadDark },
	{ a = 0.910, r = 1.57, z = -0.276, w = 1.09, h = 3.09, l = 0.99, tilt = 0.261, color = PAL.rocket },
	{ a = 4.025, r = 0.88, z = 0.520, w = 0.96, h = 1.66, l = 1.71, tilt = 0.146, color = PAL.rocketDark },
	{ a = 0.758, r = 0.80, z = -0.503, w = 0.94, h = 1.95, l = 3.07, tilt = -0.275, color = PAL.rocket },
	{ a = 4.287, r = -0.23, z = -0.317, w = 0.76, h = 1.12, l = 4.45, tilt = 0.056, color = PAL.rocket },
	{ a = 5.207, r = 0.95, z = 0.795, w = 2.94, h = 1.02, l = 2.78, tilt = 0.185, color = PAL.warheadDark },
	{ a = 1.581, r = 0.54, z = 0.035, w = 2.85, h = 1.21, l = 4.94, tilt = 0.210, color = PAL.rocketDark },
	{ a = 4.467, r = 1.53, z = 0.003, w = 1.82, h = 1.81, l = 4.30, tilt = -0.246, color = PAL.metal },
	{ a = 5.289, r = 2.11, z = 0.051, w = 0.66, h = 0.71, l = 2.88, tilt = -0.369, color = PAL.warheadDark },
	{ a = 5.137, r = 1.25, z = 0.828, w = 3.30, h = 0.90, l = 1.00, tilt = 0.374, color = PAL.rocket },
	{ a = 6.219, r = 2.10, z = -0.501, w = 1.33, h = 2.72, l = 5.07, tilt = 0.393, color = PAL.warheadDark },
	{ a = 2.605, r = -0.09, z = -0.931, w = 3.22, h = 0.80, l = 1.59, tilt = 0.236, color = PAL.rocketBand },
	{ a = 3.698, r = 1.73, z = 0.748, w = 2.24, h = 1.51, l = 3.28, tilt = 0.205, color = PAL.metal },
	{ a = 3.941, r = 1.07, z = -0.132, w = 2.74, h = 2.90, l = 4.66, tilt = 0.079, color = PAL.metal },
	{ a = 3.591, r = 1.38, z = -0.759, w = 2.82, h = 3.17, l = 4.94, tilt = -0.374, color = PAL.rocketDark },
	{ a = 3.530, r = 0.13, z = 0.035, w = 1.48, h = 3.10, l = 3.45, tilt = 0.094, color = PAL.warheadDark },
	{ a = 2.278, r = 1.22, z = 0.354, w = 1.03, h = 1.83, l = 1.58, tilt = -0.018, color = PAL.rocketBand },
	{ a = 3.347, r = 0.45, z = 0.435, w = 2.14, h = 1.51, l = 2.17, tilt = -0.336, color = PAL.rocketBand },
	{ a = 3.451, r = 0.74, z = 0.565, w = 1.68, h = 2.15, l = 2.41, tilt = 0.534, color = PAL.warheadDark },
	{ a = 3.434, r = 1.47, z = -0.430, w = 0.73, h = 3.19, l = 3.53, tilt = -0.152, color = PAL.rocket },
	{ a = 4.720, r = 0.50, z = 0.132, w = 2.13, h = 3.12, l = 3.77, tilt = -0.151, color = PAL.warheadDark },
	{ a = 4.180, r = -0.52, z = -0.894, w = 1.68, h = 1.59, l = 0.62, tilt = -0.064, color = PAL.rocket },
	{ a = 1.004, r = 0.64, z = -0.736, w = 1.44, h = 2.29, l = 3.80, tilt = -0.002, color = PAL.rocketDark },
	{ a = 5.347, r = -0.54, z = 0.870, w = 1.71, h = 0.78, l = 2.41, tilt = -0.492, color = PAL.rocketDark },
	{ a = 5.768, r = 1.90, z = 0.138, w = 1.66, h = 1.26, l = 1.27, tilt = -0.557, color = PAL.metal },
	{ a = 3.921, r = 0.98, z = 0.714, w = 0.65, h = 2.71, l = 0.70, tilt = 0.087, color = PAL.rocketBand },
	{ a = 3.522, r = 0.04, z = 0.596, w = 1.21, h = 1.72, l = 3.66, tilt = 0.268, color = PAL.rocket },
	{ a = 5.819, r = -0.37, z = -0.834, w = 1.10, h = 1.73, l = 1.02, tilt = -0.405, color = PAL.rocket },
	{ a = 3.968, r = 0.27, z = 0.143, w = 3.08, h = 1.83, l = 5.22, tilt = -0.076, color = PAL.rocketBand },
	{ a = 0.525, r = 1.28, z = -0.037, w = 0.94, h = 2.70, l = 4.38, tilt = 0.198, color = PAL.rocketBand },
	{ a = 1.626, r = 1.26, z = 0.222, w = 3.20, h = 1.02, l = 5.42, tilt = 0.314, color = PAL.rocketBand },
	{ a = 2.944, r = 1.82, z = 0.246, w = 0.92, h = 2.43, l = 4.41, tilt = 0.545, color = PAL.rocketDark },
	{ a = 4.262, r = 0.47, z = 0.389, w = 2.76, h = 1.86, l = 0.78, tilt = -0.466, color = PAL.rocketDark },
	{ a = 0.902, r = 0.50, z = -0.720, w = 1.31, h = 1.84, l = 4.02, tilt = -0.161, color = PAL.warheadDark },
	{ a = 2.044, r = 0.99, z = -0.515, w = 1.01, h = 1.18, l = 1.10, tilt = -0.235, color = PAL.metal },
	{ a = 4.551, r = -0.49, z = -0.116, w = 0.63, h = 1.71, l = 3.46, tilt = -0.289, color = PAL.rocket },
	{ a = 4.162, r = -0.28, z = -0.855, w = 1.24, h = 0.73, l = 5.16, tilt = 0.306, color = PAL.rocket },
	{ a = 4.832, r = 0.45, z = 0.140, w = 1.58, h = 1.86, l = 1.96, tilt = 0.539, color = PAL.warheadDark },
	{ a = 0.638, r = -0.41, z = 0.218, w = 0.51, h = 1.39, l = 5.39, tilt = -0.124, color = PAL.rocketBand },
	{ a = 3.139, r = 0.21, z = -0.964, w = 2.33, h = 2.43, l = 1.56, tilt = -0.228, color = PAL.rocketBand },
	{ a = 2.299, r = 2.01, z = -0.770, w = 2.42, h = 1.55, l = 2.16, tilt = -0.233, color = PAL.rocketDark },
	{ a = 4.157, r = 0.12, z = 0.333, w = 0.72, h = 2.45, l = 4.14, tilt = -0.105, color = PAL.warheadDark },
	{ a = 5.707, r = 1.03, z = 0.234, w = 0.60, h = 1.72, l = 4.90, tilt = -0.342, color = PAL.rocketDark },
	{ a = 1.625, r = 0.29, z = 0.704, w = 0.62, h = 1.69, l = 1.50, tilt = 0.410, color = PAL.rocketDark },
	{ a = 3.828, r = 1.44, z = -0.447, w = 0.88, h = 2.24, l = 4.99, tilt = 0.075, color = PAL.rocket },
	{ a = 2.812, r = -0.39, z = 0.704, w = 1.31, h = 1.41, l = 3.06, tilt = 0.502, color = PAL.rocket },
	{ a = 2.093, r = -0.04, z = 0.193, w = 0.77, h = 2.17, l = 1.61, tilt = 0.005, color = PAL.rocketDark },
	{ a = 5.971, r = 1.05, z = 0.370, w = 0.69, h = 0.90, l = 4.76, tilt = -0.384, color = PAL.warheadDark },
	{ a = 4.173, r = 0.15, z = -0.085, w = 2.13, h = 0.68, l = 1.63, tilt = 0.419, color = PAL.rocketBand },
	{ a = 1.795, r = 1.23, z = -0.411, w = 2.79, h = 2.88, l = 4.79, tilt = -0.014, color = PAL.warheadDark },
	{ a = 5.054, r = -0.43, z = -0.856, w = 2.98, h = 0.81, l = 4.18, tilt = -0.590, color = PAL.rocket },
	{ a = 0.963, r = 1.11, z = 0.584, w = 2.41, h = 2.77, l = 2.31, tilt = 0.233, color = PAL.metal },
	{ a = 0.703, r = 0.22, z = 0.142, w = 1.00, h = 0.91, l = 3.12, tilt = 0.333, color = PAL.rocketDark },
	{ a = 5.300, r = -0.53, z = 0.718, w = 0.55, h = 2.14, l = 1.43, tilt = 0.354, color = PAL.rocketDark },
	{ a = 5.498, r = 0.47, z = 0.610, w = 1.26, h = 2.24, l = 2.92, tilt = -0.223, color = PAL.rocketBand },
	{ a = 4.075, r = 1.96, z = -0.485, w = 1.13, h = 1.73, l = 2.96, tilt = 0.007, color = PAL.rocket },
	{ a = 1.240, r = 1.67, z = -0.944, w = 2.40, h = 0.97, l = 2.98, tilt = -0.428, color = PAL.rocket },
	{ a = 0.925, r = 1.56, z = -0.011, w = 2.63, h = 2.15, l = 5.18, tilt = 0.560, color = PAL.rocketDark },
	{ a = 5.850, r = 0.89, z = 0.771, w = 2.53, h = 1.33, l = 4.88, tilt = 0.066, color = PAL.warheadDark },
	{ a = 1.354, r = 1.57, z = 0.010, w = 1.04, h = 2.04, l = 4.24, tilt = 0.184, color = PAL.metal },
	{ a = 3.568, r = 1.96, z = -0.667, w = 0.94, h = 1.12, l = 0.60, tilt = -0.160, color = PAL.metal },
	{ a = 4.707, r = 1.86, z = 0.320, w = 1.31, h = 1.91, l = 2.25, tilt = 0.533, color = PAL.rocketBand },
	{ a = 0.293, r = 1.20, z = -0.095, w = 2.47, h = 0.76, l = 4.02, tilt = 0.287, color = PAL.rocketDark },
	{ a = 2.149, r = 1.62, z = 0.120, w = 1.29, h = 0.84, l = 3.70, tilt = -0.180, color = PAL.warheadDark },
	{ a = 4.477, r = 0.61, z = 0.205, w = 1.63, h = 3.15, l = 0.89, tilt = 0.488, color = PAL.rocketBand },
	{ a = 5.851, r = -0.10, z = -0.783, w = 3.13, h = 1.93, l = 2.58, tilt = 0.003, color = PAL.rocketBand },
	{ a = 1.298, r = -0.35, z = 0.892, w = 3.34, h = 1.77, l = 3.40, tilt = 0.140, color = PAL.metal },
	{ a = 0.680, r = 0.96, z = -0.852, w = 2.62, h = 2.64, l = 3.75, tilt = 0.294, color = PAL.warheadDark },
	{ a = 1.495, r = 1.77, z = -0.592, w = 2.19, h = 0.71, l = 1.94, tilt = -0.166, color = PAL.rocketBand },
	{ a = 1.131, r = 1.77, z = 0.008, w = 1.40, h = 2.76, l = 1.44, tilt = 0.009, color = PAL.rocket },
	{ a = 0.407, r = 1.42, z = 0.398, w = 2.83, h = 0.56, l = 2.62, tilt = 0.576, color = PAL.metal },
	{ a = 1.346, r = 0.43, z = 0.369, w = 2.71, h = 2.00, l = 0.66, tilt = -0.337, color = PAL.metal },
	{ a = 4.040, r = 0.01, z = 0.163, w = 2.75, h = 1.21, l = 2.52, tilt = 0.580, color = PAL.metal },
	{ a = 5.070, r = 1.37, z = 0.007, w = 3.34, h = 2.81, l = 4.60, tilt = 0.114, color = PAL.rocketBand },
	{ a = 2.828, r = 1.39, z = -0.101, w = 1.03, h = 0.61, l = 2.61, tilt = -0.192, color = PAL.rocket },
	{ a = 3.724, r = 1.02, z = 0.428, w = 1.36, h = 2.55, l = 5.17, tilt = 0.408, color = PAL.rocket },
	{ a = 0.070, r = 0.55, z = 0.522, w = 3.11, h = 1.87, l = 4.47, tilt = -0.473, color = PAL.warheadDark },
	{ a = 3.448, r = 1.61, z = -0.870, w = 0.57, h = 1.50, l = 4.64, tilt = -0.090, color = PAL.rocketBand },
	{ a = 1.698, r = -0.07, z = 0.159, w = 3.02, h = 2.24, l = 3.35, tilt = -0.026, color = PAL.rocketBand },
	{ a = 2.043, r = 0.02, z = -0.255, w = 0.52, h = 2.41, l = 5.28, tilt = 0.390, color = PAL.rocket },
	{ a = 2.004, r = 0.53, z = -0.861, w = 2.18, h = 1.96, l = 2.29, tilt = 0.124, color = PAL.metal },
	{ a = 1.778, r = 0.04, z = -0.741, w = 1.36, h = 1.82, l = 5.07, tilt = 0.010, color = PAL.rocketBand },
	{ a = 2.182, r = -0.05, z = 0.215, w = 3.28, h = 0.75, l = 0.66, tilt = -0.558, color = PAL.rocketDark },
	{ a = 3.833, r = -0.09, z = -0.172, w = 2.53, h = 1.69, l = 1.34, tilt = -0.353, color = PAL.rocketBand },
	{ a = 2.073, r = 1.24, z = 0.884, w = 1.15, h = 0.80, l = 1.14, tilt = 0.245, color = PAL.warheadDark },
	{ a = 2.522, r = -0.58, z = 0.618, w = 0.61, h = 2.63, l = 1.31, tilt = 0.568, color = PAL.warheadDark },
	{ a = 0.800, r = 1.07, z = 0.610, w = 1.95, h = 1.54, l = 2.61, tilt = -0.205, color = PAL.rocketDark },
	{ a = 2.109, r = -0.04, z = 0.009, w = 2.21, h = 1.16, l = 4.51, tilt = 0.165, color = PAL.rocketDark },
	{ a = 2.627, r = -0.32, z = -0.666, w = 2.06, h = 2.97, l = 3.41, tilt = -0.121, color = PAL.rocketDark },
	{ a = 5.092, r = -0.00, z = 0.237, w = 2.13, h = 2.78, l = 1.15, tilt = 0.182, color = PAL.rocketDark },
	{ a = 4.015, r = 0.49, z = 0.838, w = 1.10, h = 2.06, l = 4.68, tilt = 0.514, color = PAL.warheadDark },
	{ a = 2.496, r = -0.34, z = 0.038, w = 1.30, h = 2.27, l = 4.71, tilt = -0.185, color = PAL.warheadDark },
	{ a = 1.871, r = 1.17, z = 0.271, w = 0.89, h = 0.61, l = 2.04, tilt = -0.568, color = PAL.warheadDark },
	{ a = 1.583, r = 1.86, z = 0.906, w = 1.11, h = 0.90, l = 2.02, tilt = 0.176, color = PAL.metal },
	{ a = 5.658, r = 2.20, z = -0.622, w = 2.39, h = 1.25, l = 3.37, tilt = 0.460, color = PAL.metal },
	{ a = 4.555, r = -0.40, z = 0.639, w = 2.84, h = 1.41, l = 0.87, tilt = 0.476, color = PAL.warheadDark },
	{ a = 3.399, r = 1.68, z = -0.690, w = 2.74, h = 1.23, l = 4.89, tilt = 0.232, color = PAL.rocketDark },
}



local function bodyPart(size, offset, props)
	local part = F.part({
		Name = props and props.Name or "missileSection",
		Size = size,
		Material = props and props.Material or Enum.Material.Metal,
		Color = props and props.Color or PAL.rocket,
		CFrame = CFrame.new(offset) * CFrame.Angles(0, math.pi * 0.5, 0),
	}, M.model)
	table.insert(M.parts, part)
	return part
end

local function greeblePart(size, offset, rot, tint, name)
	local part = F.part({
		Name = name or "greeble",
		Size = size,
		Material = F.pick({ Enum.Material.Metal, Enum.Material.DiamondPlate, Enum.Material.CorrodedMetal }),
		Color = tint,
		CFrame = CFrame.new(offset) * (rot or CFrame.new()),
	}, M.model)
	part.CastShadow = false
	table.insert(M.greebles, part)
	return part
end

function M.buildDetail()
	for i = 1, #M.DETAIL do
		local d = M.DETAIL[i]
		local angoff = d.a
		local r = RAD + d.r
		local pos = Vector3.new(math.cos(angoff) * r, math.sin(angoff) * r, d.z * LEN * 0.5)
		local size = Vector3.new(d.w, d.h, d.l)
		local rot = CFrame.Angles(angoff, 0, d.tilt)
		greeblePart(size, pos, rot, d.color, "greeble" .. tostring(i))
	end
end

function M.build()
	if M.model then
		return
	end
	M.model = Instance.new("Model")
	M.model.Name = "DOZA_NUKE_MISSILE"
	M.model.Parent = ST.folders.missile
	ST.missile = M.model
	M.parts = {}
	M.boosters = {}
	M.fins = {}
	M.greebles = {}
	M.emitters = {}
	M.lights = {}
	M.plasma = {}
	M.flame = {}

	local body = bodyPart(Vector3.new(52, RAD * 2, RAD * 2), Vector3.new(0, 0, 6), { Name = "stageOne", Color = PAL.rocket })
	local body2 = bodyPart(Vector3.new(38, RAD * 1.92, RAD * 1.92), Vector3.new(0, 0, -44), { Name = "stageTwo", Color = PAL.rocket })
	local body3 = bodyPart(Vector3.new(30, RAD * 1.78, RAD * 1.78), Vector3.new(0, 0, -78), { Name = "stageThree", Color = PAL.rocketDark, Material = Enum.Material.Metal })
	local fairing = bodyPart(Vector3.new(22, RAD * 1.5, RAD * 1.5), Vector3.new(0, 0, -104), { Name = "warheadFairing", Color = PAL.warhead, Material = Enum.Material.SmoothPlastic })
	local tip = F.part({
		Name = "warheadTip",
		Size = Vector3.new(RAD * 0.9, RAD * 0.9, RAD * 0.9),
		Shape = Enum.PartType.Ball,
		Material = Enum.Material.SmoothPlastic,
		Color = PAL.warhead,
		CFrame = CFrame.new(Vector3.new(0, 0, -118)),
	}, M.model)
	table.insert(M.parts, tip)

	for i = 1, 7 do
		local band = bodyPart(Vector3.new(1.6, RAD * 2.06, RAD * 2.06), Vector3.new(0, 0, -112 + i * 17), { Name = "band" .. tostring(i), Color = PAL.rocketBand, Material = Enum.Material.Metal })
		band.CanCollide = false
	end

	local nozA = bodyPart(Vector3.new(12, RAD * 1.7, RAD * 1.7), Vector3.new(0, 0, 36), { Name = "nozzleMain", Color = PAL.rocketHeat, Material = Enum.Material.CorrodedMetal })
	nozA.Shape = Enum.PartType.Cylinder
	M.nozzle = nozA

	for i = 1, 4 do
		local ang = (i - 1) * math.pi * 0.5 + math.pi * 0.25
		local fin = F.part({
			Name = "fin" .. tostring(i),
			Size = Vector3.new(1.2, 16, 20),
			Material = Enum.Material.Metal,
			Color = PAL.rocketDark,
			CFrame = CFrame.new(Vector3.new(math.cos(ang) * RAD, math.sin(ang) * RAD, 26)) * CFrame.Angles(0, 0, ang) * CFrame.Angles(0.1, 0, 0),
		}, M.model)
		table.insert(M.fins, fin)
		table.insert(M.parts, fin)
	end

	for i = 1, 4 do
		local ang = (i - 1) * math.pi * 0.5
		local vern = F.part({
			Name = "vernier" .. tostring(i),
			Size = Vector3.new(4.2, 3.2, 3.2),
			Shape = Enum.PartType.Cylinder,
			Material = Enum.Material.CorrodedMetal,
			Color = PAL.rocketDark,
			CFrame = CFrame.new(Vector3.new(math.cos(ang) * RAD * 0.92, math.sin(ang) * RAD * 0.92, 30)) * CFrame.Angles(0, math.pi * 0.5, 0),
		}, M.model)
		table.insert(M.parts, vern)
	end

	for i = 1, 4 do
		local ang = (i - 1) * math.pi * 0.5 + math.pi * 0.25
		local boost = F.part({
			Name = "strapOn" .. tostring(i),
			Size = Vector3.new(26, 5.6, 5.6),
			Shape = Enum.PartType.Cylinder,
			Material = Enum.Material.Metal,
			Color = PAL.rocket,
			CFrame = CFrame.new(Vector3.new(math.cos(ang) * RAD * 1.5, math.sin(ang) * RAD * 1.5, 16)) * CFrame.Angles(0, math.pi * 0.5, 0),
		}, M.model)
		table.insert(M.boosters, boost)
		table.insert(M.parts, boost)
	end

	M.buildDetail()

	M.flameAnchors = {}
	for i = 1, 6 do
		local flame = F.part({
			Name = "flame" .. tostring(i),
			Size = Vector3.new(1, 1, 1),
			Shape = Enum.PartType.Ball,
			Material = Enum.Material.Neon,
			Color = PAL.exhaust,
			Transparency = 1,
			CFrame = CFrame.new(Vector3.new(0, 0, 40 + i * 6)),
		}, M.model)
		table.insert(M.flame, flame)
	end

	M.plasma = {}
	for i = 1, 3 do
		local shell = F.part({
			Name = "plasmaShell" .. tostring(i),
			Size = Vector3.new(RAD * 2.4, RAD * 2.4, RAD * 2.4),
			Shape = Enum.PartType.Ball,
			Material = Enum.Material.Neon,
			Color = PAL.fireballCore,
			Transparency = 1,
			CFrame = CFrame.new(Vector3.new(0, 0, -104)),
		}, M.model)
		table.insert(M.plasma, shell)
	end

	local exhaustAnchor = F.part({
		Name = "exhaustAnchor",
		Size = Vector3.new(1, 1, 1),
		Transparency = 1,
		CFrame = CFrame.new(Vector3.new(0, 0, 44)),
	}, M.model)
	M.exhaustAnchor = exhaustAnchor
	M.emitters.exhaust = F.mk("ParticleEmitter", {
		Name = "exhaust",
		Texture = TEX_FIRE,
		Color = F.colorSeq({ { 0, PAL.exhaust }, { 0.5, PAL.exhaustCore }, { 1, PAL.exhaustTail } }),
		Size = F.numSeq({ { 0, 9 }, { 0.5, 18 }, { 1, 3 } }),
		Transparency = F.numSeq({ { 0, 0.15 }, { 0.7, 0.55 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.35, 0.8),
		Rate = 0,
		Speed = NumberRange.new(80, 140),
		SpreadAngle = Vector2.new(6, 6),
		Acceleration = Vector3.new(0, 0, 60),
		Drag = 0.4,
		LightEmission = 1,
		LightInfluence = 0,
	}, exhaustAnchor)

	M.emitters.trail = F.mk("ParticleEmitter", {
		Name = "trail",
		Texture = TEX_SMOKE,
		Color = F.colorSeq({ { 0, Color3.fromRGB(226, 224, 220) }, { 1, Color3.fromRGB(150, 148, 146) } }),
		Size = F.numSeq({ { 0, 12 }, { 0.4, 42 }, { 1, 90 } }),
		Transparency = F.numSeq({ { 0, 0.25 }, { 0.5, 0.6 }, { 1, 1 } }),
		Lifetime = NumberRange.new(3, 6),
		Rate = 0,
		Speed = NumberRange.new(6, 20),
		SpreadAngle = Vector2.new(12, 12),
		Acceleration = Vector3.new(0, -2, 0),
		Drag = 1.4,
		LightEmission = 0,
		LightInfluence = 0.6,
	}, exhaustAnchor)

	M.emitters.sparks = F.mk("ParticleEmitter", {
		Name = "sparks",
		Texture = TEX_SPARK,
		Color = F.colorSeq({ { 0, PAL.exhaust }, { 1, PAL.exhaustTail } }),
		Size = F.numSeq({ { 0, 1.6 }, { 1, 0.2 } }),
		Transparency = F.numSeq({ { 0, 0.1 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.6, 1.4),
		Rate = 0,
		Speed = NumberRange.new(120, 260),
		SpreadAngle = Vector2.new(18, 18),
		Acceleration = Vector3.new(0, -40, 0),
		Drag = 0.2,
		LightEmission = 1,
	}, exhaustAnchor)

	M.emitters.contrail = F.mk("ParticleEmitter", {
		Name = "contrail",
		Texture = TEX_SMOKE,
		Color = F.colorSeq({ { 0, Color3.fromRGB(236, 238, 240) }, { 1, Color3.fromRGB(196, 200, 204) } }),
		Size = F.numSeq({ { 0, 18 }, { 1, 120 } }),
		Transparency = F.numSeq({ { 0, 0.55 }, { 1, 1 } }),
		Lifetime = NumberRange.new(6, 12),
		Rate = 0,
		Speed = NumberRange.new(2, 8),
		SpreadAngle = Vector2.new(6, 6),
		Drag = 1.8,
		LightEmission = 0,
		LightInfluence = 0.7,
	}, exhaustAnchor)

	M.lights[1] = F.mk("PointLight", {
		Name = "exhaustLight",
		Color = PAL.exhaustCore,
		Range = 90,
		Brightness = 0,
		Shadows = false,
	}, exhaustAnchor)

	M.lights[2] = F.mk("PointLight", {
		Name = "reentryLight",
		Color = PAL.fireballEdge,
		Range = 60,
		Brightness = 0,
		Shadows = false,
	}, tip)

	M.model.PrimaryPart = body
	M.core = body
	M.root = body
	ST.missileRoot = body
	ST.missileCore = body
	M.visible = false
	M.hide()
end

function M.setStage(stage)
	M.stage = stage
	local showBooster = stage <= 1
	for i = 1, #M.boosters do
		local b = M.boosters[i]
		b.Transparency = showBooster and 0 or 1
	end
	M.emitters.trail.Rate = stage <= 2 and 55 or 0
	M.emitters.contrail.Rate = stage >= 2 and 26 or 0
end

function M.show()
	if not M.model then
		return
	end
	for i = 1, #M.parts do
		local p = M.parts[i]
		if p.Transparency >= 1 then
			p.Transparency = 0
		end
	end
	M.visible = true
end

function M.hide()
	if not M.model then
		return
	end
	for i = 1, #M.parts do
		M.parts[i].Transparency = 1
	end
	for i = 1, #M.greebles do
		M.greebles[i].Transparency = 1
	end
	for i = 1, #M.flame do
		M.flame[i].Transparency = 1
	end
	for i = 1, #M.plasma do
		M.plasma[i].Transparency = 1
	end
	if M.emitters.exhaust then
		M.emitters.exhaust.Rate = 0
	end
	if M.emitters.trail then
		M.emitters.trail.Rate = 0
	end
	if M.emitters.contrail then
		M.emitters.contrail.Rate = 0
	end
	if M.emitters.sparks then
		M.emitters.sparks.Rate = 0
	end
	if M.lights[1] then
		M.lights[1].Brightness = 0
	end
	if M.lights[2] then
		M.lights[2].Brightness = 0
	end
	M.visible = false
end

function M.place(pos, dir)
	if not M.model then
		return
	end
	if dir.Magnitude < 0.01 then
		dir = Vector3.new(0, 1, 0)
	end
	M.dir = dir.Unit
	local cf = CFrame.lookAt(pos, pos + M.dir)
	pcall(function()
		M.model:PivotTo(cf)
	end)
	ST.missilePos = pos
	ST.missileDir = M.dir
end

function M.setFlame(throttle, heat)
	local t = F.clamp01(throttle)
	local flick = 0.85 + 0.15 * math.sin(ST.T * 44 + M.roll * 3)
	for i = 1, #M.flame do
		local p = M.flame[i]
		if t <= 0.02 then
			p.Transparency = 1
		else
			local seg = i / #M.flame
			local len = (14 + t * 46) * (1 - seg * 0.55) * flick
			p.Size = Vector3.new(6 + t * 10, 6 + t * 10, len)
			p.CFrame = CFrame.new(0, 0, 40 + seg * (12 + t * 42))
			p.Transparency = F.clamp01(0.35 - t * 0.3 + seg * 0.25)
			p.Color = Color3.fromRGB(
				math.floor(F.lerp(PAL.exhaust.R * 255, PAL.exhaustTail.R * 255, seg)),
				math.floor(F.lerp(PAL.exhaust.G * 255, PAL.exhaustTail.G * 255, seg)),
				math.floor(F.lerp(PAL.exhaust.B * 255, PAL.exhaustTail.B * 255, seg))
			)
		end
	end
	if M.emitters.exhaust then
		M.emitters.exhaust.Rate = math.floor(70 + t * 160)
	end
	if M.emitters.sparks then
		M.emitters.sparks.Rate = math.floor(t * 60)
	end
	if M.lights[1] then
		M.lights[1].Brightness = t * 6
		M.lights[1].Range = 60 + t * 90
	end
	if M.emitters.exhaust then
		M.emitters.exhaust.Size = F.numSeq({ { 0, 7 + t * 8 }, { 0.5, 14 + t * 16 }, { 1, 3 + t * 4 } })
	end
end

function M.setPlasma(heat)
	local h = F.clamp01(heat)
	for i = 1, #M.plasma do
		local shell = M.plasma[i]
		if h < 0.05 then
			shell.Transparency = 1
		else
			local flick = 0.6 + 0.4 * math.sin(ST.T * 30 + i * 2.2)
			shell.Transparency = F.clamp01(1 - h * (0.42 - i * 0.08) * flick)
			shell.Color = Color3.fromRGB(
				math.floor(F.lerp(255, 255, h)),
				math.floor(F.lerp(200, 140, h)),
				math.floor(F.lerp(140, 60, h))
			)
			local s = (RAD * 2.3 + i * 4) * (1 + h * 0.35)
			shell.Size = Vector3.new(s, s, s)
		end
	end
	if M.lights[2] then
		M.lights[2].Brightness = h * 3.4
		M.lights[2].Range = 40 + h * 90
	end
end

function M.update(dt, pos, dir, throttle, heat)
	M.roll = M.roll + dt * 0.6
	M.place(pos, dir)
	M.setFlame(throttle, heat)
	M.setPlasma(heat)
	local cam = workspace.CurrentCamera
	if cam and M.core then
		local dist = (cam.CFrame.Position - pos).Magnitude
		local near = CFG.LOD_NEAR
		if dist > near then
			for i = 1, #M.greebles do
				M.greebles[i].Transparency = 1
			end
		else
			for i = 1, #M.greebles do
				M.greebles[i].Transparency = 0
			end
		end
	end
end

function M.jettisonBooster()
	if not M.model then
		return
	end
	for i = 1, #M.boosters do
		M.boosters[i].Transparency = 1
	end
	if M.emitters.sparks then
		M.emitters.sparks:Emit(120)
	end
	if M.emitters.trail then
		M.emitters.trail:Emit(60)
	end
end

function M.destroy()
	if M.model then
		M.model:Destroy()
	end
	M.model = nil
	M.core = nil
	M.parts = {}
	M.greebles = {}
	M.flame = {}
	M.plasma = {}
	M.boosters = {}
	M.emitters = {}
	M.lights = {}
	M.visible = false
	ST.missile = nil
	ST.missileRoot = nil
	ST.missileCore = nil
end
-- ============================================================
-- DOZA NUCLEAR // 05 DESTRUCTION
-- Вспышка, огненный шар, ножка, шляпка гриба, юбка, кольца
-- ударной волны, выброс, стеклянный пол кратера, пожары,
-- вторичные очаги, обугливание карты, пул обломков.
-- ============================================================

local D = {}

local TEX_SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local TEX_FIRE = "rbxasset://textures/particles/fire_main.dds"
local TEX_SPARK = "rbxasset://textures/particles/sparkles_main.dds"

D.craterParts = {}
D.debris = {}
D.debrisParts = {}
D.debrisFolder = nil
D.craterFolder = nil
D.fxFolder = nil
D.rings = {}
D.fires = {}
D.secondary = {}
D.mapEntries = {}
D.impactDone = false
D.revealed = false
D.mushroom = nil
D.fire = nil
D.light = nil
D.capLight = nil
D.active = false
D.stemParts = {}
D.capParts = {}
D.skirtParts = {}
D.discs = {}

function D.init()
	D.craterParts = {}
	D.debris = {}
	D.debrisParts = {}
	D.rings = {}
	D.fires = {}
	D.secondary = {}
	D.mapEntries = {}
	D.impactDone = false
	D.revealed = false
	D.active = false
	D.stemParts = {}
	D.capParts = {}
	D.skirtParts = {}
	D.discs = {}
	D.fire = nil
	D.mushroom = nil
end

function D.buildDebrisPool(count)
	if D.debrisFolder and D.debrisFolder.Parent then
		return
	end
	D.debrisFolder = F.folder("DOZA_NUKE_DEBRIS", workspace)
	count = count or CFG.MAX_DEBRIS
	for i = 1, count do
		local part = F.part({
			Name = "nukeDebris" .. tostring(i),
			Size = Vector3.new(F.rand(2, 10), F.rand(1.6, 8), F.rand(2, 10)),
			Material = F.pick({ Enum.Material.Slate, Enum.Material.Basalt, Enum.Material.Concrete, Enum.Material.CorrodedMetal, Enum.Material.Rock }),
			Color = F.pick({ Color3.fromRGB(32, 28, 26), Color3.fromRGB(52, 46, 42), Color3.fromRGB(70, 62, 56), Color3.fromRGB(26, 24, 23) }),
			Transparency = 1,
			CFrame = CFrame.new(0, -3000, 0),
		}, D.debrisFolder)
		D.debris[i] = {
			part = part,
			active = false,
			landed = false,
			pos = Vector3.new(0, -3000, 0),
			vel = Vector3.new(0, 0, 0),
			spin = Vector3.new(0, 0, 0),
			life = 0,
		}
		table.insert(D.debrisParts, part)
	end
end

function D.makeCraterFolder()
	if not D.craterFolder or not D.craterFolder.Parent then
		D.craterFolder = F.folder("DOZA_NUKE_CRATER", workspace)
	end
	return D.craterFolder
end

function D.buildCrater(pos)
	local folder = D.makeCraterFolder()
	local R = CFG.CRATER_RADIUS
	local glass = F.part({
		Name = "nukeGlassFloor",
		Size = Vector3.new(R * 2, 2, R * 2),
		Shape = Enum.PartType.Cylinder,
		Material = Enum.Material.Glass,
		Color = PAL.glassFloor,
		Transparency = 0.35,
		CFrame = CFrame.new(pos - Vector3.new(0, 26, 0)) * CFrame.Angles(0, 0, math.pi * 0.5),
	}, folder)
	table.insert(D.craterParts, glass)

	local core = F.part({
		Name = "nukeCraterCore",
		Size = Vector3.new(R * 1.3, 44, R * 1.3),
		Material = Enum.Material.Slate,
		Color = PAL.scorch,
		CFrame = CFrame.new(pos - Vector3.new(0, 22, 0)),
	}, folder)
	table.insert(D.craterParts, core)

	for i = 1, 9 do
		local r = R * (0.22 + i * 0.09)
		local disc = F.part({
			Name = "nukeCraterDisc" .. tostring(i),
			Size = Vector3.new(r * 2, 2.5, r * 2),
			Shape = Enum.PartType.Cylinder,
			Material = Enum.Material.Basalt,
			Color = Color3.fromRGB(20 + i, 18, 16),
			CFrame = CFrame.new(pos - Vector3.new(0, 30 - i * 2.4, 0)) * CFrame.Angles(0, 0, math.pi * 0.5),
		}, folder)
		table.insert(D.craterParts, disc)
	end

	for i = 1, 24 do
		local ang = (i / 24) * math.pi * 2 + F.rand(-0.1, 0.1)
		local rad = F.rand(R * 0.85, R * 1.35)
		local size = F.rand(18, 52)
		local rock = F.part({
			Name = "nukeRimRock" .. tostring(i),
			Size = Vector3.new(size, F.rand(12, 34), size * F.rand(0.6, 1.4)),
			Material = F.pick({ Enum.Material.Basalt, Enum.Material.Slate, Enum.Material.Rock }),
			Color = F.pick({ Color3.fromRGB(30, 26, 24), Color3.fromRGB(44, 38, 34), Color3.fromRGB(22, 20, 19) }),
			CFrame = CFrame.new(pos + Vector3.new(math.cos(ang) * rad, F.rand(-6, 14), math.sin(ang) * rad)) * CFrame.Angles(F.rand(-0.5, 0.5), F.rand(0, 6), F.rand(-0.5, 0.5)),
		}, folder)
		table.insert(D.craterParts, rock)
	end

	for i = 1, 30 do
		local ang = F.rand(0, math.pi * 2)
		local rad = F.rand(R * 0.3, R * 1.5)
		local len = F.rand(40, 210)
		local ray = F.part({
			Name = "nukeEjectaRay" .. tostring(i),
			Size = Vector3.new(len, 2.4, F.rand(4, 12)),
			Material = Enum.Material.Slate,
			Color = Color3.fromRGB(26, 22, 20),
			CFrame = CFrame.new(pos + Vector3.new(math.cos(ang) * rad, -4, math.sin(ang) * rad)) * CFrame.Angles(0, -ang, 0) * CFrame.Angles(0, 0, F.rand(-0.12, 0.12)),
		}, folder)
		table.insert(D.craterParts, ray)
	end

	for i = 1, 16 do
		local ang = F.rand(0, math.pi * 2)
		local rad = F.rand(R * 1.6, CFG.BLAST_RADIUS * 0.8)
		local scorch = F.part({
			Name = "nukeScorch" .. tostring(i),
			Size = Vector3.new(F.rand(60, 220), 0.6, F.rand(60, 220)),
			Material = Enum.Material.Slate,
			Color = PAL.scorch,
			Transparency = 0.15,
			CFrame = CFrame.new(pos + Vector3.new(math.cos(ang) * rad, 0.4, math.sin(ang) * rad)) * CFrame.Angles(0, F.rand(0, 6), 0),
		}, folder)
		table.insert(D.craterParts, scorch)
	end
end

function D.buildFireball(pos)
	if not D.fxFolder or not D.fxFolder.Parent then
		D.fxFolder = F.folder("DOZA_NUKE_FX", workspace)
	end
	local folder = D.fxFolder
	D.fire = { shells = {}, discs = {}, active = false, t = 0, core = nil, pos = pos }
	local core = F.part({
		Name = "fireballCore",
		Size = Vector3.new(40, 40, 40),
		Shape = Enum.PartType.Ball,
		Material = Enum.Material.Neon,
		Color = PAL.fireball,
		Transparency = 1,
		CFrame = CFrame.new(pos + Vector3.new(0, 40, 0)),
	}, folder)
	D.fire.core = core
	for i = 1, 3 do
		local shell = F.part({
			Name = "fireballShell" .. tostring(i),
			Size = Vector3.new(60, 60, 60),
			Shape = Enum.PartType.Ball,
			Material = Enum.Material.Neon,
			Color = PAL.fireballCore,
			Transparency = 1,
			CFrame = CFrame.new(pos + Vector3.new(0, 40, 0)),
		}, folder)
		table.insert(D.fire.shells, shell)
	end
	for i = 1, 6 do
		local disc = F.part({
			Name = "fireballDisc" .. tostring(i),
			Size = Vector3.new(120, 3, 120),
			Shape = Enum.PartType.Cylinder,
			Material = Enum.Material.Neon,
			Color = PAL.fireballEdge,
			Transparency = 1,
			CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi * 0.5),
		}, folder)
		table.insert(D.fire.discs, disc)
	end
	D.light = F.mk("PointLight", {
		Name = "nukeFireLight",
		Color = PAL.fireball,
		Range = 900,
		Brightness = 0,
		Shadows = false,
	}, core)
	D.updraft = F.mk("ParticleEmitter", {
		Name = "nukeUpdraft",
		Texture = TEX_SMOKE,
		Color = F.colorSeq({ { 0, Color3.fromRGB(60, 52, 48) }, { 1, Color3.fromRGB(120, 112, 108) } }),
		Size = F.numSeq({ { 0, 60 }, { 1, 320 } }),
		Transparency = F.numSeq({ { 0, 0.4 }, { 1, 1 } }),
		Lifetime = NumberRange.new(4, 8),
		Rate = 0,
		Speed = NumberRange.new(120, 320),
		SpreadAngle = Vector2.new(70, 70),
		Acceleration = Vector3.new(0, 180, 0),
		Drag = 0.6,
		LightInfluence = 0.4,
	}, core)
	D.embers = F.mk("ParticleEmitter", {
		Name = "nukeEmbers",
		Texture = TEX_SPARK,
		Color = F.colorSeq({ { 0, PAL.fireballCore }, { 1, PAL.exhaustTail } }),
		Size = F.numSeq({ { 0, 6 }, { 1, 1 } }),
		Transparency = F.numSeq({ { 0, 0.1 }, { 1, 1 } }),
		Lifetime = NumberRange.new(2, 5),
		Rate = 0,
		Speed = NumberRange.new(140, 420),
		SpreadAngle = Vector2.new(80, 80),
		Acceleration = Vector3.new(0, 40, 0),
		LightEmission = 1,
	}, core)
end

function D.buildMushroom(pos)
	local folder = D.fxFolder
	D.stemParts = {}
	D.capParts = {}
	D.skirtParts = {}
	for i = 1, 14 do
		local p = F.part({
			Name = "stem" .. tostring(i),
			Size = Vector3.new(40, 14, 40),
			Material = Enum.Material.SmoothPlastic,
			Color = Color3.fromRGB(92, 80, 72),
			Transparency = 1,
			CFrame = CFrame.new(pos),
		}, folder)
		table.insert(D.stemParts, p)
	end
	for i = 1, 20 do
		local p = F.part({
			Name = "cap" .. tostring(i),
			Size = Vector3.new(90, 70, 90),
			Shape = Enum.PartType.Ball,
			Material = Enum.Material.SmoothPlastic,
			Color = Color3.fromRGB(104, 90, 80),
			Transparency = 1,
			CFrame = CFrame.new(pos),
		}, folder)
		table.insert(D.capParts, p)
	end
	for i = 1, 12 do
		local p = F.part({
			Name = "skirt" .. tostring(i),
			Size = Vector3.new(70, 40, 70),
			Shape = Enum.PartType.Ball,
			Material = Enum.Material.SmoothPlastic,
			Color = Color3.fromRGB(86, 74, 66),
			Transparency = 1,
			CFrame = CFrame.new(pos),
		}, folder)
		table.insert(D.skirtParts, p)
	end
	D.mushroom = { pos = pos, start = ST.T, active = true }
end

function D.shockwave(pos, power, delay, kind)
	local ring = F.part({
		Name = "nukeShockRing",
		Size = Vector3.new(2, 20, 20),
		Shape = Enum.PartType.Cylinder,
		Material = Enum.Material.ForceField,
		Color = kind == "air" and PAL.emp or PAL.fireballCore,
		Transparency = 0.5,
		CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi * 0.5),
	}, D.fxFolder)
	local entry = {
		part = ring,
		pos = pos,
		radius = 40,
		speed = F.rand(950, 1200) * (power or 1),
		life = 0,
		maxLife = F.rand(1.6, 2.6),
		height = kind == "air" and F.rand(160, 320) or 6,
		kind = kind or "ground",
	}
	table.insert(D.rings, entry)
	if delay and delay > 0 then
		ring.Transparency = 1
		entry.delay = delay
	end
	return entry
end

function D.dustRing(pos, power)
	local ring = F.part({
		Name = "nukeDustRing",
		Size = Vector3.new(2, 30, 30),
		Shape = Enum.PartType.Cylinder,
		Material = Enum.Material.ForceField,
		Color = PAL.dust,
		Transparency = 0.7,
		CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi * 0.5),
	}, D.fxFolder)
	table.insert(D.rings, {
		part = ring,
		pos = pos,
		radius = 60,
		speed = F.rand(600, 820) * power,
		life = 0,
		maxLife = F.rand(2.8, 4.2),
		height = 10,
		kind = "dust",
	})
end

function D.launchDebris(count, origin, power)
	local used = 0
	for i = 1, #D.debris do
		if used >= count then
			break
		end
		local entry = D.debris[i]
		if entry and not entry.active then
			local ang = F.rand(0, math.pi * 2)
			local horiz = F.rand(0.3, 1)
			local speed = F.rand(0.4, 1) * power
			entry.active = true
			entry.landed = false
			entry.life = F.rand(9, 16)
			entry.vel = Vector3.new(math.cos(ang) * horiz, F.rand(1.1, 2.6), math.sin(ang) * horiz) * speed
			entry.spin = Vector3.new(F.rand(-6, 6), F.rand(-6, 6), F.rand(-6, 6))
			entry.pos = origin + Vector3.new(F.rand(-40, 40), F.rand(10, 60), F.rand(-40, 40))
			entry.part.Transparency = 0
			entry.part.Size = Vector3.new(F.rand(2, 14), F.rand(1.6, 9), F.rand(2, 14))
			entry.part.Color = F.pick({ Color3.fromRGB(30, 27, 25), Color3.fromRGB(52, 46, 42), Color3.fromRGB(70, 62, 56) })
			entry.part.CFrame = CFrame.new(entry.pos)
			used = used + 1
		end
	end
	return used
end

function D.ignite(pos, radius, count)
	for i = 1, count do
		local ang = F.rand(0, math.pi * 2)
		local rad = F.rand(radius * 0.25, radius)
		local p = pos + Vector3.new(math.cos(ang) * rad, F.rand(2, 20), math.sin(ang) * rad)
		local groundY = F.groundY(p)
		local anchor = F.part({
			Name = "fireAnchor" .. tostring(i),
			Size = Vector3.new(1, 1, 1),
			Transparency = 1,
			CFrame = CFrame.new(Vector3.new(p.X, groundY + 8, p.Z)),
		}, D.fxFolder)
		local fire = F.mk("ParticleEmitter", {
			Name = "fireEmitter",
			Texture = TEX_FIRE,
			Color = F.colorSeq({ { 0, PAL.fireballCore }, { 0.6, PAL.fireballEdge }, { 1, PAL.smokeDark } }),
			Size = F.numSeq({ { 0, F.rand(10, 22) }, { 0.5, F.rand(16, 34) }, { 1, 2 } }),
			Transparency = F.numSeq({ { 0, 0.25 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.9, 2.2),
			Rate = 20,
			Speed = NumberRange.new(8, 26),
			SpreadAngle = Vector2.new(16, 16),
			Acceleration = Vector3.new(0, 26, 0),
			Drag = 1.1,
			LightEmission = 1,
		}, anchor)
		local smoke = F.mk("ParticleEmitter", {
			Name = "smokeEmitter",
			Texture = TEX_SMOKE,
			Color = F.colorSeq({ { 0, Color3.fromRGB(50, 44, 40) }, { 1, Color3.fromRGB(120, 112, 106) } }),
			Size = F.numSeq({ { 0, 14 }, { 1, 90 } }),
			Transparency = F.numSeq({ { 0, 0.6 }, { 1, 1 } }),
			Lifetime = NumberRange.new(4, 8),
			Rate = 12,
			Speed = NumberRange.new(10, 24),
			SpreadAngle = Vector2.new(24, 24),
			Acceleration = Vector3.new(0, 20, 0),
			Drag = 0.7,
			LightInfluence = 0.5,
		}, anchor)
		table.insert(D.fires, { anchor = anchor, fire = fire, smoke = smoke, seed = F.rand(0, 6.28) })
	end
end

function D.secondaryBlast(pos)
	local ang = F.rand(0, math.pi * 2)
	local rad = F.rand(300, CFG.BLAST_RADIUS * 0.85)
	local p = pos + Vector3.new(math.cos(ang) * rad, 0, math.sin(ang) * rad)
	p = Vector3.new(p.X, F.groundY(p) + 6, p.Z)
	local anchor = F.part({
		Name = "secondaryAnchor",
		Size = Vector3.new(1, 1, 1),
		Transparency = 1,
		CFrame = CFrame.new(p),
	}, D.fxFolder)
	local e = F.mk("ParticleEmitter", {
		Name = "secondaryFire",
		Texture = TEX_FIRE,
		Color = F.colorSeq({ { 0, PAL.fireball }, { 1, PAL.exhaustTail } }),
		Size = F.numSeq({ { 0, 26 }, { 1, 4 } }),
		Transparency = F.numSeq({ { 0, 0.1 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.7, 1.6),
		Rate = 0,
		Speed = NumberRange.new(40, 90),
		SpreadAngle = Vector2.new(70, 70),
		Acceleration = Vector3.new(0, 20, 0),
		LightEmission = 1,
	}, anchor)
	pcall(function()
		e:Emit(120)
	end)
	table.insert(D.secondary, { anchor = anchor, emitter = e, born = ST.T })
	D.launchDebris(10, p, 260)
	pcall(function()
		S.play("rumble", nil, nil, 0, anchor)
	end)
end

function D.detonate(pos)
	if D.impactDone then
		return
	end
	D.impactDone = true
	D.active = true
	D.buildCrater(pos)
	D.buildFireball(pos)
	D.shockwave(pos, 1.5, 0, "ground")
	D.shockwave(pos, 1.25, 0.12, "ground")
	D.shockwave(pos, 1.1, 0.26, "ground")
	D.shockwave(pos, 0.9, 0.4, "air")
	D.shockwave(pos, 0.8, 0.55, "air")
	D.dustRing(pos, 1.4)
	D.dustRing(pos, 1.1)
	D.launchDebris(140, pos, 1200)
	D.ignite(pos, CFG.BLAST_RADIUS * 0.7, 12)
	D.buildMushroom(pos)
	F.timer(2.2, function()
		D.buildMushroom(pos)
	end)
	for i = 1, 8 do
		F.timer(1 + i * 1.6, function()
			if ST.active then
				D.secondaryBlast(pos)
			end
		end)
	end
end

function D.update(dt)
	local T = ST.T
	if D.active and D.fire then
		local t = T - CFG.IMPACT_T
		if t >= 0 then
			local grow = F.smooth(F.clamp01(t / 3.2))
			local coreR = 40 + 190 * grow
			local shellR = 70 + 260 * grow
			local fade = F.clamp01(1 - (t - 5) / 9)
			D.fire.core.Size = Vector3.new(coreR, coreR, coreR)
			D.fire.core.Transparency = F.clamp01(0.1 + t * 0.11)
			D.fire.core.CFrame = CFrame.new(D.fire.pos + Vector3.new(0, 220 + t * 26, 0))
			for i = 1, #D.fire.shells do
				local shell = D.fire.shells[i]
				local s = shellR * (1 + i * 0.22)
				shell.Size = Vector3.new(s, s, s)
				shell.Transparency = F.clamp01(0.25 + i * 0.12 + t * 0.08)
				shell.CFrame = CFrame.new(D.fire.pos + Vector3.new(0, 200 + t * 30, 0))
				shell.Color = Color3.fromRGB(
					math.floor(F.lerp(255, 150, F.clamp01(t / 7))),
					math.floor(F.lerp(230, 70, F.clamp01(t / 7))),
					math.floor(F.lerp(170, 30, F.clamp01(t / 7)))
				)
			end
			for i = 1, #D.fire.discs do
				local disc = D.fire.discs[i]
				local dr = 120 + (280 + i * 40) * grow
				disc.Size = Vector3.new(dr, 3, dr)
				disc.Transparency = F.clamp01(0.55 + i * 0.05 + t * 0.05)
				disc.CFrame = CFrame.new(D.fire.pos - Vector3.new(0, 60 - i * 18, 0)) * CFrame.Angles(0, 0, math.pi * 0.5)
			end
			if D.light then
				D.light.Brightness = F.clamp01(1 - (t - 1.2) / 4) * 12
				D.light.Range = 600 + t * 90
			end
			if D.updraft then
				D.updraft.Rate = math.floor(F.clamp01(1 - t / 12) * 40)
			end
			if D.embers then
				D.embers.Rate = math.floor(F.clamp01(1 - t / 10) * 60)
			end
		end
		D.updateMushroom(t)
	end

	for i = 1, #D.rings do
		local ring = D.rings[i]
		if ring.delay then
			ring.delay = ring.delay - dt
			if ring.delay <= 0 then
				ring.delay = nil
				ring.part.Transparency = 0.5
			end
		end
		if not ring.delay and ring.part and ring.part.Parent then
			ring.life = ring.life + dt
			ring.radius = ring.radius + ring.speed * dt
			local lifeFrac = ring.life / ring.maxLife
			local size = ring.radius
			ring.part.Size = Vector3.new(2, size, size)
			ring.part.CFrame = CFrame.new(ring.pos + Vector3.new(0, ring.height + lifeFrac * 40, 0)) * CFrame.Angles(0, 0, math.pi * 0.5)
			ring.part.Transparency = F.clamp01(0.35 + lifeFrac * 0.65)
			if ring.life >= ring.maxLife then
				ring.part.Transparency = 1
			end
		end
	end

	for i = 1, #D.debris do
		local entry = D.debris[i]
		if entry and entry.active then
			if not entry.landed then
				entry.life = entry.life - dt
				entry.vel = entry.vel + Vector3.new(0, -260 * dt, 0)
				entry.pos = entry.pos + entry.vel * dt
				entry.part.CFrame = CFrame.new(entry.pos) * CFrame.Angles(entry.spin.X * entry.life, entry.spin.Y * entry.life, entry.spin.Z * entry.life)
				local gy = F.groundY(entry.pos)
				if entry.pos.Y <= gy + 1 or entry.life <= 0 then
					entry.landed = true
					entry.pos = Vector3.new(entry.pos.X, gy + 1, entry.pos.Z)
					entry.part.CFrame = CFrame.new(entry.pos) * CFrame.Angles(F.rand(0, 6), F.rand(0, 6), F.rand(0, 6))
				end
			end
		end
	end

	for i = 1, #D.fires do
		local f = D.fires[i]
		if f and f.fire then
			local pulse = 0.8 + 0.2 * math.sin(T * 1.7 + f.seed)
			f.fire.Rate = 26 * pulse
			f.smoke.Rate = 12 * pulse
		end
	end
end

function D.updateMushroom(t)
	if not D.mushroom then
		return
	end
	local rise = 1 - math.exp(-t / 5.5)
	local stemTop = 140 + 900 * rise
	local base = D.mushroom.pos
	local width = 90 + 240 * rise
	for i = 1, #D.stemParts do
		local p = D.stemParts[i]
		local frac = i / #D.stemParts
		local y = base.Y + stemTop * frac
		local r = width * (1 - frac * 0.25)
		p.Size = Vector3.new(r, stemTop / #D.stemParts + 12, r)
		p.CFrame = CFrame.new(Vector3.new(base.X, y, base.Z))
		p.Transparency = F.clamp01(0.15 + frac * 0.25)
		p.Color = Color3.fromRGB(
			math.floor(F.lerp(94, 60, frac)),
			math.floor(F.lerp(82, 52, frac)),
			math.floor(F.lerp(72, 46, frac))
		)
	end
	local capR = 130 + 620 * F.smooth(F.clamp01((t - 1.5) / 9))
	local capY = base.Y + stemTop + 20
	for i = 1, #D.capParts do
		local p = D.capParts[i]
		local frac = (i - 1) / #D.capParts
		local ang = frac * math.pi * 2
		local ring = capR * F.rand(0.75, 1.0)
		local jitterY = math.sin(i * 2.4) * 70
		p.Size = Vector3.new(capR * 0.9, capR * 0.5, capR * 0.9)
		p.CFrame = CFrame.new(base + Vector3.new(math.cos(ang) * ring * 0.7, stemTop + jitterY, math.sin(ang) * ring * 0.7))
		p.Transparency = F.clamp01(0.2 + i * 0.005)
		p.Color = Color3.fromRGB(
			math.floor(F.lerp(120, 78, (i % 5) / 5)),
			math.floor(F.lerp(104, 62, (i % 5) / 5)),
			math.floor(F.lerp(92, 54, (i % 5) / 5))
		)
	end
	for i = 1, #D.skirtParts do
		local p = D.skirtParts[i]
		local ang = (i / #D.skirtParts) * math.pi * 2
		local r = capR * 0.55
		p.Size = Vector3.new(capR * 0.7, capR * 0.35, capR * 0.7)
		p.CFrame = CFrame.new(base + Vector3.new(math.cos(ang) * r, stemTop - 90 + math.sin(i) * 20, math.sin(ang) * r))
		p.Transparency = 0.35
	end
	ST.stemH = stemTop
	ST.capR = capR
	ST.fireballR = capR
end

function D.collectMap()
	if D.collected then
		return
	end
	D.collected = true
	local seen = {}
	D.mapEntries = {}
	local char = F.character()
	local charSet = {}
	if char then
		for _, inst in ipairs(char:GetDescendants()) do
			charSet[inst] = true
		end
	end
	for _, inst in ipairs(workspace:GetDescendants()) do
		if inst:IsA("BasePart") and not seen[inst] and not charSet[inst] then
			if inst ~= ST.missile and not inst:IsDescendantOf(ST.folders.own) then
				seen[inst] = true
				local pos = inst.Position
				if pos then
					local d = (pos - ST.impactPos).Magnitude
					if d < CFG.THERMAL_RADIUS + 600 then
						table.insert(D.mapEntries, { part = inst, dist = d, original = {
							color = inst.Color,
							material = inst.Material,
							transparency = inst.Transparency,
							cframe = inst.CFrame,
							collide = inst.CanCollide,
							anchored = inst.Anchored,
						} })
					end
				end
			end
		end
	end
end

function D.blastMap()
	for i = 1, #D.mapEntries do
		local entry = D.mapEntries[i]
		local part = entry.part
		if part and part.Parent and part:IsA("BasePart") and (part.Transparency or 0) < 0.95 then
			local k = F.clamp01(1 - entry.dist / CFG.BLAST_RADIUS)
			local col = part.Color or Color3.fromRGB(120, 116, 110)
			part.Color = Color3.fromRGB(
				math.floor(F.lerp(col.R * 255, 14, k * 0.85)),
				math.floor(F.lerp(col.G * 255, 12, k * 0.85)),
				math.floor(F.lerp(col.B * 255, 11, k * 0.85))
			)
			part.Material = Enum.Material.Slate
			if entry.dist < CFG.CRATER_RADIUS * 1.4 then
				part.Transparency = F.clamp01(k * 0.9)
			elseif entry.dist < CFG.BLAST_RADIUS * 0.7 then
				local drop = F.rand(1, 8)
				local tilt = CFrame.Angles(F.rand(-0.4, 0.4), F.rand(0, 6.28), F.rand(-0.4, 0.4))
				part.CFrame = CFrame.new(part.CFrame.Position - Vector3.new(0, drop, 0)) * tilt
			end
		end
	end
end

function D.thermalMap()
	for i = 1, #D.mapEntries do
		local entry = D.mapEntries[i]
		local part = entry.part
		if part and part.Parent and part:IsA("BasePart") and entry.dist < CFG.THERMAL_RADIUS then
			local k = F.clamp01(1 - entry.dist / CFG.THERMAL_RADIUS)
			local col = part.Color or Color3.fromRGB(120, 116, 110)
			part.Color = Color3.fromRGB(
				math.floor(F.lerp(col.R * 255, 26, k * 0.7)),
				math.floor(F.lerp(col.G * 255, 22, k * 0.7)),
				math.floor(F.lerp(col.B * 255, 20, k * 0.7))
			)
			if entry.dist < CFG.BLAST_RADIUS * 1.2 then
				part.Material = Enum.Material.CorrodedMetal
			end
		end
	end
end

function D.restoreMap()
	for i = 1, #D.mapEntries do
		local entry = D.mapEntries[i]
		local part = entry.part
		local orig = entry.original
		if part and part.Parent and orig then
			pcall(function()
				part.Color = orig.color
				part.Material = orig.material
				part.Transparency = orig.transparency
				part.CFrame = orig.cframe
				part.CanCollide = orig.collide
				part.Anchored = orig.anchored
			end)
		end
	end
	D.mapEntries = {}
	D.collected = false
end

function D.cleanup()
	if D.fxFolder then
		D.fxFolder:Destroy()
		D.fxFolder = nil
	end
	if D.craterFolder then
		D.craterFolder:Destroy()
		D.craterFolder = nil
	end
	if D.debrisFolder then
		D.debrisFolder:Destroy()
		D.debrisFolder = nil
	end
	D.init()
end
-- ============================================================
-- DOZA NUCLEAR // 06 WORLD
-- Шахтный комплекс у игрока (шахта, створки, ферма, радар,
-- прожекторы, бетон, КПП) и пепельный мир после взрыва
-- на 30 000 студов: стекло, дюны, обугленные руины, техника.
-- ============================================================

local W = {}

local TEX_SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local TEX_FIRE = "rbxasset://textures/particles/fire_main.dds"
local TEX_SPARK = "rbxasset://textures/particles/sparkles_main.dds"

W.parts = {}
W.lights = {}
W.emitters = {}
W.built = false
W.origin = CFG.WORLD_ORIGIN
W.doors = {}
W.doorOpen = 0
W.beacons = {}
W.siloParts = {}

function W.make(props)
	local part = F.part(props, ST.folders.world)
	table.insert(W.parts, part)
	return part
end

function W.emit(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Name = "DOZA_NUKE_EMIT"
	e.Texture = props.Texture or TEX_SMOKE
	e.Color = props.Color or F.colorSeq({ { 0, PAL.ash }, { 1, PAL.ashLight } })
	e.Size = props.Size or F.numSeq({ { 0, 20 }, { 1, 80 } })
	e.Transparency = props.Transparency or F.numSeq({ { 0, 0.7 }, { 1, 1 } })
	e.Lifetime = props.Lifetime or NumberRange.new(4, 8)
	e.Rate = props.Rate or 18
	e.Speed = props.Speed or NumberRange.new(4, 16)
	e.SpreadAngle = props.SpreadAngle or Vector2.new(24, 24)
	e.Acceleration = props.Acceleration or Vector3.new(0, 6, 0)
	e.Drag = props.Drag or 0.8
	e.LightEmission = props.LightEmission or 0
	e.LightInfluence = props.LightInfluence or 0.3
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-30, 30)
	e.Parent = parent
	table.insert(W.emitters, e)
	return e
end

-- ---------------- SILO COMPLEX ----------------

local function siloPart(size, cf, color, material, name)
	local p = F.part({
		Name = name or "siloPart",
		Size = size,
		Material = material or Enum.Material.Concrete,
		Color = color or Color3.fromRGB(96, 92, 86),
		CFrame = cf,
	}, ST.folders.silo)
	table.insert(W.siloParts, p)
	return p
end

function W.buildSilo(pos)
	if W.siloBuilt then
		return
	end
	W.siloBuilt = true
	ST.siloPos = pos
	local pad = siloPart(Vector3.new(150, 4, 150), CFrame.new(pos - Vector3.new(0, 2, 0)), Color3.fromRGB(88, 84, 78), Enum.Material.Concrete, "siloPad")
	pad.CanCollide = true
	pad.CanQuery = true

	local ring = siloPart(Vector3.new(9, 118, 118), CFrame.new(pos + Vector3.new(0, 30, 0)) * CFrame.Angles(0, 0, math.pi * 0.5), Color3.fromRGB(74, 70, 66), Enum.Material.Concrete, "siloRing")
	ring.Shape = Enum.PartType.Cylinder

	for i = 1, 2 do
		local side = (i == 1) and -1 or 1
		local door = siloPart(Vector3.new(96, 3, 46), CFrame.new(pos + Vector3.new(side * 24, 62, 0)), Color3.fromRGB(58, 56, 52), Enum.Material.DiamondPlate, "siloDoor" .. tostring(i))
		table.insert(W.doors, { part = door, side = side, closedX = side * 24, openX = side * 78 })
	end

	local towerX = pos + Vector3.new(-62, 0, -34)
	for i = 1, 4 do
		local ang = (i - 1) * math.pi * 0.5 + math.pi * 0.25
		local legX = towerX + Vector3.new(math.cos(ang) * 20, 0, math.sin(ang) * 20)
		for seg = 1, 9 do
			local y = 100 + seg * 22
			siloPart(Vector3.new(3, 22, 3), CFrame.new(legX + Vector3.new(0, y, 0)), Color3.fromRGB(112, 96, 70), Enum.Material.CorrodedMetal, "gantryLeg" .. tostring(i) .. "_" .. tostring(seg))
		end
	end
	for y = 1, 5 do
		local yy = 120 + y * 40
		siloPart(Vector3.new(56, 2.4, 2.4), CFrame.new(towerX + Vector3.new(0, yy, -20)), Color3.fromRGB(112, 96, 70), Enum.Material.CorrodedMetal, "gantryBraceA" .. tostring(y))
		siloPart(Vector3.new(2.4, 2.4, 56), CFrame.new(towerX + Vector3.new(-20, yy, 0)), Color3.fromRGB(112, 96, 70), Enum.Material.CorrodedMetal, "gantryBraceB" .. tostring(y))
	end
	local arm = siloPart(Vector3.new(64, 4, 6), CFrame.new(towerX + Vector3.new(34, 180, 0)), Color3.fromRGB(90, 84, 66), Enum.Material.Metal, "gantryArm")
	table.insert(W.siloParts, arm)

	local dishBase = siloPart(Vector3.new(10, 70, 10), CFrame.new(pos + Vector3.new(96, 35, -96)), Color3.fromRGB(78, 74, 70), Enum.Material.Metal, "radarMast")
	dishBase.CanCollide = false
	local dish = siloPart(Vector3.new(4, 64, 64), CFrame.new(pos + Vector3.new(96, 74, -96)) * CFrame.Angles(0.5, 0.6, 0), Color3.fromRGB(180, 178, 172), Enum.Material.Metal, "radarDish")
	dish.Shape = Enum.PartType.Cylinder

	for i = 1, 4 do
		local ang = (i - 1) * math.pi * 0.5
		local lp = pos + Vector3.new(math.cos(ang) * 82, 0, math.sin(ang) * 82)
		local mast = siloPart(Vector3.new(2.4, 64, 2.4), CFrame.new(lp + Vector3.new(0, 32, 0)), Color3.fromRGB(66, 64, 60), Enum.Material.Metal, "floodMast" .. tostring(i))
		local head = siloPart(Vector3.new(12, 4, 8), CFrame.new(lp + Vector3.new(0, 66, 0)) * CFrame.Angles(0, ang, -0.4), Color3.fromRGB(220, 218, 210), Enum.Material.SmoothPlastic, "floodHead" .. tostring(i))
		head.Material = Enum.Material.Neon
	end

	for i = 1, 3 do
		local bx = pos + Vector3.new(-120 - i * 34, 0, 40 + i * 26)
		local bunker = siloPart(Vector3.new(52, 26, 40), CFrame.new(bx + Vector3.new(0, 13, 0)), Color3.fromRGB(82, 78, 72), Enum.Material.Concrete, "bunker" .. tostring(i))
		bunker.CanCollide = true
		siloPart(Vector3.new(56, 3, 44), CFrame.new(bx + Vector3.new(0, 26, 0)), Color3.fromRGB(70, 68, 64), Enum.Material.Concrete, "bunkerRoof" .. tostring(i))
	end

	for i = 1, 14 do
		local fx = pos + Vector3.new(-140 + i * 20, 0, 96)
		siloPart(Vector3.new(1.6, 18, 1.6), CFrame.new(fx + Vector3.new(0, 9, 0)), Color3.fromRGB(64, 62, 58), Enum.Material.Metal, "fencePost" .. tostring(i))
		if i < 14 then
			siloPart(Vector3.new(20, 1.2, 1.2), CFrame.new(fx + Vector3.new(10, 16, 0)), Color3.fromRGB(64, 62, 58), Enum.Material.Metal, "fenceRail" .. tostring(i))
		end
	end

	for i = 1, 3 do
		local vx = pos + Vector3.new(60 + i * 26, 0, 86)
		local body = siloPart(Vector3.new(20, 8, 40), CFrame.new(vx + Vector3.new(0, 8, 0)) * CFrame.Angles(0, F.rand(-0.3, 0.3), 0), Color3.fromRGB(70, 68, 60), Enum.Material.CorrodedMetal, "convoyTruck" .. tostring(i))
		body.CanCollide = false
		siloPart(Vector3.new(16, 8, 14), CFrame.new(vx + Vector3.new(0, 18, -8)), Color3.fromRGB(64, 62, 56), Enum.Material.CorrodedMetal, "convoyCab" .. tostring(i))
	end

	for i = 1, 3 do
		local ang = (i - 1) * 2.1
		local bp = pos + Vector3.new(math.cos(ang) * 80, 20, math.sin(ang) * 80)
		local beacon = siloPart(Vector3.new(5, 5, 5), CFrame.new(bp), PAL.sirens, Enum.Material.Neon, "sirenBeacon" .. tostring(i))
		beacon.Shape = Enum.PartType.Ball
		table.insert(W.beacons, beacon)
	end

	W.siloLights = {}
	W.siloLights[1] = F.mk("PointLight", { Name = "siloFloodA", Color = Color3.fromRGB(255, 238, 208), Range = 220, Brightness = 2.2, Shadows = false }, ST.folders.silo)
	W.siloLights[2] = F.mk("PointLight", { Name = "siloFloodB", Color = Color3.fromRGB(255, 190, 140), Range = 180, Brightness = 1.6, Shadows = false }, ST.folders.silo)
end

function W.setDoors(alpha)
	W.doorOpen = F.clamp01(alpha)
	for i = 1, #W.doors do
		local d = W.doors[i]
		local x = F.lerp(d.closedX, d.openX, W.doorOpen)
		d.part.CFrame = CFrame.new(ST.siloPos + Vector3.new(x, 62, 0)) * CFrame.Angles(0, 0, W.doorOpen * d.side * 0.35)
	end
end

function W.updateSilo(dt)
	if not ST.siloPos then
		return
	end
	local t = ST.T
	for i = 1, #W.beacons do
		local b = W.beacons[i]
		local on = math.sin(t * 5 + i * 2) > 0
		b.Transparency = on and 0.1 or 0.75
		b.Color = on and PAL.sirens or Color3.fromRGB(90, 16, 12)
	end
end

-- ---------------- ASH WORLD ----------------

function W.build()
	if W.built then
		return
	end
	W.built = true
	W.folder = F.folder("DOZA_NUKE_WORLD", workspace)
	ST.folders.world = W.folder
	ST.worldFolder = W.folder
	W.parts = {}
	W.emitters = {}
	W.lights = {}
	W.dressed = false
	W.detailed = false
	W.ambience = {}

	local ambienceDefs = {
		{ id = S.ID and S.ID.wind and S.ID.wind[1] or 139900006476219, volume = 0.22, pitch = 0.42 },
		{ id = S.ID and S.ID.lava and S.ID.lava[1] or 140704980462451, volume = 0.16, pitch = 0.5 },
	}
	for i = 1, #ambienceDefs do
		local def = ambienceDefs[i]
		local snd = Instance.new("Sound")
		snd.Name = "DOZA_NUKE_AMB_" .. tostring(i)
		snd.SoundId = "rbxassetid://" .. tostring(def.id)
		snd.Looped = true
		snd.Volume = def.volume
		snd.PlaybackSpeed = def.pitch
		snd.SoundGroup = S.groups.world
		snd.Parent = W.folder
		pcall(function()
			snd:Play()
		end)
		table.insert(W.ambience, snd)
	end

	local origin = W.origin
	for ix = -3, 3 do
		for iz = -3, 3 do
			local h = F.rand(-12, 10)
			local slab = W.make({
				Name = "ashGround",
				Size = Vector3.new(320, 34, 320),
				Material = F.pick({ Enum.Material.Basalt, Enum.Material.Slate, Enum.Material.CrackedLava }),
				Color = Color3.fromRGB(F.randInt(24, 40), F.randInt(22, 36), F.randInt(20, 32)),
				CFrame = CFrame.new(origin + Vector3.new(ix * 310, h - 18, iz * 310)),
			})
			slab.TopSurface = Enum.SurfaceType.Smooth
			slab.CanCollide = true
			slab.CanQuery = true
		end
	end

	for i = 1, 16 do
		local ang = F.rand(0, math.pi * 2)
		local rad = F.rand(160, 900)
		local pos = origin + Vector3.new(math.cos(ang) * rad, F.rand(2, 10), math.sin(ang) * rad)
		local dune = W.make({
			Name = "ashDune" .. tostring(i),
			Size = Vector3.new(F.rand(90, 260), F.rand(8, 26), F.rand(90, 260)),
			Material = Enum.Material.Sand,
			Color = Color3.fromRGB(F.randInt(48, 72), F.randInt(44, 62), F.randInt(40, 56)),
			CFrame = CFrame.new(pos) * CFrame.Angles(F.rand(-0.08, 0.08), F.rand(0, 6), F.rand(-0.08, 0.08)),
		})
		dune.CanCollide = true
	end

	for i = 1, 22 do
		local ang = F.rand(0, math.pi * 2)
		local rad = F.rand(120, 1200)
		local pos = origin + Vector3.new(math.cos(ang) * rad, 1.2, math.sin(ang) * rad)
		local shard = W.make({
			Name = "glassShard" .. tostring(i),
			Size = Vector3.new(F.rand(10, 40), F.rand(1, 4), F.rand(10, 40)),
			Material = Enum.Material.Glass,
			Color = Color3.fromRGB(F.randInt(28, 60), F.randInt(26, 54), F.randInt(24, 50)),
			Transparency = 0.45,
			CFrame = CFrame.new(pos) * CFrame.Angles(F.rand(-0.4, 0.4), F.rand(0, 6), F.rand(-0.4, 0.4)),
		})
		shard.CanCollide = false
	end

	for i = 1, 12 do
		local ang = F.rand(0, math.pi * 2)
		local rad = F.rand(120, 900)
		local pos = origin + Vector3.new(math.cos(ang) * rad, 0, math.sin(ang) * rad)
		local treeAng = F.rand(0, 6.28)
		local trunk = W.make({
			Name = "burntTrunk" .. tostring(i),
			Size = Vector3.new(3, F.rand(30, 100), 3),
			Material = Enum.Material.Wood,
			Color = Color3.fromRGB(F.randInt(20, 36), F.randInt(16, 28), F.randInt(14, 24)),
			CFrame = CFrame.new(pos + Vector3.new(0, 20, 0)) * CFrame.Angles(0, treeAng, F.rand(-0.2, 0.2)),
		})
		trunk.CanCollide = false
		for b = 1, 2 do
			local bp = pos + Vector3.new(math.cos(treeAng + b) * 12, F.rand(30, 70), math.sin(treeAng + b) * 12)
			W.make({
				Name = "burntBranch" .. tostring(i) .. "_" .. tostring(b),
				Size = Vector3.new(2, F.rand(14, 34), 2),
				Material = Enum.Material.Wood,
				Color = Color3.fromRGB(24, 18, 16),
				CFrame = CFrame.new(bp) * CFrame.Angles(F.rand(0.6, 1.4), treeAng, F.rand(-0.4, 0.4)),
			})
		end
	end

	for i = 1, 5 do
		local ang = F.rand(0, math.pi * 2)
		local rad = F.rand(220, 900)
		local pos = origin + Vector3.new(math.cos(ang) * rad, 0, math.sin(ang) * rad)
		local size = F.rand(120, 300)
		local crater = W.make({
			Name = "ashCrater" .. tostring(i),
			Size = Vector3.new(size, 2, size),
			Shape = Enum.PartType.Cylinder,
			Material = Enum.Material.Slate,
			Color = Color3.fromRGB(18, 16, 15),
			CFrame = CFrame.new(pos + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.pi * 0.5),
		})
		local rim = W.make({
			Name = "ashCraterRim" .. tostring(i),
			Size = Vector3.new(size * 1.3, 3, size * 1.3),
			Shape = Enum.PartType.Cylinder,
			Material = Enum.Material.Basalt,
			Color = Color3.fromRGB(36, 32, 29),
			CFrame = CFrame.new(pos - Vector3.new(0, 2, 0)) * CFrame.Angles(0, 0, math.pi * 0.5),
		})
		rim.CanCollide = false
		table.insert(W.parts, rim)
	end

	W.spawn = origin + Vector3.new(0, 22, 0)
	local pad = W.make({
		Name = "ashSpawnPad",
		Size = Vector3.new(70, 3, 70),
		Shape = Enum.PartType.Cylinder,
		Material = Enum.Material.Slate,
		Color = Color3.fromRGB(40, 34, 30),
		CFrame = CFrame.new(W.spawn - Vector3.new(0, 10, 0)) * CFrame.Angles(0, 0, math.pi * 0.5),
	})
	pad.CanCollide = true
	pad.CanQuery = true

	W.ashAnchor = F.part({
		Name = "ashAnchor",
		Size = Vector3.new(1, 1, 1),
		Transparency = 1,
		CFrame = CFrame.new(W.spawn + Vector3.new(0, 160, 0)),
	}, ST.folders.world)
	W.emit(W.ashAnchor, {
		Texture = TEX_SMOKE,
		Color = F.colorSeq({ { 0, Color3.fromRGB(74, 68, 62) }, { 1, Color3.fromRGB(28, 24, 22) } }),
		Size = F.numSeq({ { 0, 14 }, { 1, 110 } }),
		Transparency = F.numSeq({ { 0, 0.85 }, { 0.4, 0.7 }, { 1, 1 } }),
		Lifetime = NumberRange.new(8, 15),
		Rate = 22,
		Speed = NumberRange.new(12, 30),
		SpreadAngle = Vector2.new(70, 70),
		Acceleration = Vector3.new(6, -8, 4),
		Drag = 0.5,
		LightInfluence = 0.2,
	})
	W.emit(W.ashAnchor, {
		Texture = TEX_SPARK,
		Color = F.colorSeq({ { 0, PAL.fireballCore }, { 1, PAL.exhaustTail } }),
		Size = F.numSeq({ { 0, 1.6 }, { 1, 0.2 } }),
		Transparency = F.numSeq({ { 0, 0.25 }, { 1, 1 } }),
		Lifetime = NumberRange.new(3, 7),
		Rate = 16,
		Speed = NumberRange.new(10, 34),
		SpreadAngle = Vector2.new(80, 80),
		Acceleration = Vector3.new(0, -12, 0),
		Drag = 0.4,
		LightEmission = 1,
	})

	for i = 1, 4 do
		local ang = F.rand(0, math.pi * 2)
		local pos = origin + Vector3.new(math.cos(ang) * F.rand(160, 700), F.rand(24, 90), math.sin(ang) * F.rand(160, 700))
		local anchor = F.part({
			Name = "ashEmberAnchor",
			Size = Vector3.new(1, 1, 1),
			Transparency = 1,
			CFrame = CFrame.new(pos),
		}, ST.folders.world)
		W.emit(anchor, {
			Texture = TEX_FIRE,
			Color = F.colorSeq({ { 0, PAL.fireballCore }, { 0.6, PAL.fireballEdge }, { 1, PAL.smokeDark } }),
			Size = F.numSeq({ { 0, 8 }, { 0.6, 18 }, { 1, 2 } }),
			Transparency = F.numSeq({ { 0, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.8, 2),
			Rate = 18,
			Speed = NumberRange.new(6, 20),
			SpreadAngle = Vector2.new(20, 20),
			Acceleration = Vector3.new(0, 18, 0),
			Drag = 1.2,
			LightEmission = 0.9,
		})
	end

	W.lights[1] = F.mk("PointLight", { Name = "worldGlowA", Color = Color3.fromRGB(255, 122, 56), Range = 320, Brightness = 2.4, Shadows = false }, W.ashAnchor)
	W.lights[2] = F.mk("PointLight", { Name = "worldGlowB", Color = Color3.fromRGB(255, 80, 30), Range = 220, Brightness = 1.8, Shadows = false }, ST.folders.world)

	pcall(function()
		W.dress()
	end)
	pcall(function()
		W.detail()
	end)
	W.built = true
end

function W.lighting()
	Lighting.Ambient = PAL.worldAmbient
	Lighting.OutdoorAmbient = Color3.fromRGB(52, 26, 20)
	Lighting.Brightness = 0.3
	Lighting.ClockTime = 6.1
	Lighting.FogColor = PAL.worldFog
	Lighting.FogStart = 0
	Lighting.FogEnd = 1500
	Lighting.EnvironmentDiffuseScale = 0.1
	Lighting.EnvironmentSpecularScale = 0.05
	local atmosphere = ST.atmos
	if atmosphere == nil then
		atmosphere = Lighting:FindFirstChild("DOZA_NUKE_ATMOS")
	end
	if atmosphere == nil then
		atmosphere = Instance.new("Atmosphere")
		atmosphere.Name = "DOZA_NUKE_ATMOS"
		atmosphere.Parent = Lighting
		table.insert(ST.original.effects, atmosphere)
	end
	atmosphere.Density = 0.55
	atmosphere.Offset = 0.3
	atmosphere.Color = Color3.fromRGB(92, 42, 30)
	atmosphere.Decay = Color3.fromRGB(54, 24, 16)
	atmosphere.Glare = 0.12
	atmosphere.Haze = 3.4
	ST.atmos = atmosphere
	local cc = ST.cc
	if cc == nil then
		cc = Lighting:FindFirstChild("DOZA_NUKE_CC")
	end
	if cc == nil then
		cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "DOZA_NUKE_CC"
		cc.Parent = Lighting
		table.insert(ST.original.effects, cc)
	end
	cc.Brightness = -0.04
	cc.Contrast = 0.24
	cc.Saturation = 0.16
	cc.TintColor = Color3.fromRGB(255, 208, 176)
	ST.cc = cc
	local bloom = ST.bloom
	if bloom == nil then
		bloom = Lighting:FindFirstChild("DOZA_NUKE_BLOOM")
	end
	if bloom == nil then
		bloom = Instance.new("BloomEffect")
		bloom.Name = "DOZA_NUKE_BLOOM"
		bloom.Parent = Lighting
		table.insert(ST.original.effects, bloom)
	end
	bloom.Intensity = 1.1
	bloom.Size = 40
	bloom.Threshold = 0.9
	ST.bloom = bloom
	local clouds = ST.clouds
	if clouds == nil then
		local terrain = workspace:FindFirstChildOfClass("Terrain")
		if terrain then
			clouds = terrain:FindFirstChild("Clouds")
		end
	end
	if clouds then
		clouds.Cover = 0.92
		clouds.Density = 0.85
		clouds.Color = Color3.fromRGB(58, 26, 20)
		clouds.EnableShadows = true
		ST.clouds = clouds
	end
	if ST.rays then
		ST.rays.Intensity = 0.01
	end
end

function W.restoreLighting()
	for i = 1, #ST.original.effects do
		local fx = ST.original.effects[i]
		if fx and fx.Parent then
			fx:Destroy()
		end
	end
	ST.original.effects = {}
	local orig = ST.original.lighting
	if orig and orig.ambient then
		Lighting.Ambient = orig.ambient
		Lighting.OutdoorAmbient = orig.outdoor
		Lighting.Brightness = orig.brightness
		Lighting.FogColor = orig.fogColor
		Lighting.FogStart = orig.fogStart
		Lighting.FogEnd = orig.fogEnd
		Lighting.ClockTime = orig.clock
		Lighting.EnvironmentDiffuseScale = orig.environmentDiffuse
		Lighting.EnvironmentSpecularScale = orig.environmentSpecular
	end
end

function W.enter()
	if ST.joined then
		return
	end
	ST.joined = true
	ST.worldSpawn = W.spawn or (W.origin + Vector3.new(0, 16, 0))
	F.hideOthers()
	local char = F.character()
	if char then
		pcall(function()
			char:PivotTo(CFrame.new(ST.worldSpawn))
		end)
	end
	W.lighting()
	S.setMusic("world", 0)
end

function W.update(dt)
	W.updateSilo(dt)
	local T = ST.T
	for i = 1, #W.emitters do
		local e = W.emitters[i]
		if e and e.Parent then
			if T > 70 then
				e.Rate = math.max(0, e.Rate - dt * 0.2)
			end
		end
	end
end

function W.cleanup()
	W.restoreLighting()
	if W.folder then
		W.folder:Destroy()
		W.folder = nil
	end
	if ST.folders.silo then
		ST.folders.silo:Destroy()
		ST.folders.silo = nil
	end
	ST.worldFolder = nil
	W.ambience = {}
	W.built = false
	W.siloBuilt = false
	W.parts = {}
	W.siloParts = {}
	W.doors = {}
	W.beacons = {}
	W.lights = {}
	W.emitters = {}
	W.dressed = false
	W.detailed = false
	ST.joined = false
end
-- ============================================================
-- DOZA NUCLEAR // 07 CAMERA
-- 11 монтажных планов, все с дальней дистанции:
-- шахта, старт, сопровождение, трек с земли, вход в атмосферу,
-- вспышка, ударная волна, гриб, человеческий кадр, пепельный мир.
-- ============================================================

local C = {}

C.shot = "none"
C.shotStart = 0
C.eye = nil
C.target = nil
C.fov = 80
C.roll = 0
C.active = false

function C.missilePos()
	if M.core and M.core.Parent then
		return M.core.Position
	end
	return ST.missilePos or ST.launchPos
end

function C.playerPos()
	return F.playerPos()
end

function C.set(name)
	C.shot = name
	C.shotStart = ST.T
	ST.shotName = name
	ST.shotStart = ST.T
end

function C.elapsed()
	return ST.T - (ST.shotStart or 0)
end

function C.silo(elapsed)
	local pos = ST.siloPos or C.playerPos()
	local eye = pos + Vector3.new(230, 150, 430)
	local target = pos + Vector3.new(0, 90, 0)
	local drift = math.sin(elapsed * 0.22) * 30
	return eye + Vector3.new(drift, 0, 0), target, 80, 0.01, 0.04
end

function C.liftoff(elapsed)
	local pos = ST.siloPos or C.playerPos()
	local eye = pos + Vector3.new(300, 120, 520)
	local missile = C.missilePos()
	local blend = F.clamp01(elapsed / 3)
	local target = Vector3.new(
		F.lerp(pos.X, missile.X, blend),
		F.lerp(pos.Y + 80, missile.Y, blend),
		F.lerp(pos.Z, missile.Z, blend)
	)
	return eye, target, 82, 0.02, 0.12
end

function C.chase(elapsed)
	local missile = C.missilePos()
	local dir = ST.missileDir or Vector3.new(0, 1, 0)
	local side = Vector3.new(-dir.Z, 0, dir.X)
	if side.Magnitude < 0.01 then
		side = Vector3.new(1, 0, 0)
	end
	side = side.Unit
	local eye = missile - dir * 950 + side * 420 + Vector3.new(0, 260, 0)
	local target = missile + dir * 500
	local fov = F.lerp(88, 78, F.smooth(F.clamp01(elapsed / 5)))
	return eye, target, fov, 0.03, 0.16
end

function C.track(elapsed)
	local pos = C.playerPos()
	local missile = C.missilePos()
	local eye = pos + Vector3.new(F.rand(-3, 3), 12, 26)
	local target = missile
	local fov = F.lerp(96, 86, F.smooth(F.clamp01(elapsed / 6)))
	return eye, target, fov, 0.02, 0.06
end

function C.reentry(elapsed)
	local missile = C.missilePos()
	local dir = ST.missileDir or Vector3.new(0, -1, 0)
	local side = Vector3.new(-dir.Z, 0, dir.X)
	if side.Magnitude < 0.01 then
		side = Vector3.new(1, 0, 0)
	end
	side = side.Unit
	local eye = missile - dir * 1300 + side * 900 + Vector3.new(0, 380, 0)
	local target = missile + dir * 380
	return eye, target, 82, 0.06, 0.2
end

function C.flash(elapsed)
	local pos = ST.impactPos
	local angle = elapsed * 0.18 + 0.8
	local radius = 2600
	local eye = pos + Vector3.new(math.cos(angle) * radius, 520, math.sin(angle) * radius)
	local target = pos + Vector3.new(0, 240, 0)
	return eye, target, 92, -0.04, 0.4
end

function C.blast(elapsed)
	local pos = ST.impactPos
	local angle = elapsed * 0.16 + 2.2
	local radius = 3600
	local eye = pos + Vector3.new(math.cos(angle) * radius, 760, math.sin(angle) * radius)
	local target = pos + Vector3.new(0, 320, 0)
	local fov = F.lerp(94, 88, F.smooth(F.clamp01(elapsed / 8)))
	return eye, target, fov, -0.03, 0.3
end

function C.mushroom(elapsed)
	local pos = ST.impactPos
	local angle = elapsed * 0.12 + 3.4
	local radius = 2200
	local eye = pos + Vector3.new(math.cos(angle) * radius, 620, math.sin(angle) * radius)
	local target = pos + Vector3.new(0, 520 + F.clamp01(elapsed / 10) * 260, 0)
	return eye, target, 84, 0.02, 0.08
end

function C.ground(elapsed)
	local pos = C.playerPos()
	local eye = pos + Vector3.new(math.sin(elapsed * 0.4) * 6, 13, 30)
	local target = ST.impactPos + Vector3.new(0, 300, 0)
	local fov = F.lerp(96, 90, F.smooth(F.clamp01(elapsed / 4)))
	return eye, target, fov, 0.01, 0.14
end

function C.white(elapsed)
	local pos = C.playerPos()
	local eye = pos + Vector3.new(0, 20, 30)
	local target = pos + Vector3.new(0, 14, -50)
	return eye, target, 82, 0, 0.03
end

function C.worldFly(elapsed)
	local origin = CFG.WORLD_ORIGIN
	local angle = elapsed * 0.2
	local radius = F.lerp(1100, 560, F.smooth(F.clamp01(elapsed / 12)))
	local eye = origin + Vector3.new(math.cos(angle) * radius, F.lerp(420, 180, F.clamp01(elapsed / 12)), math.sin(angle) * radius)
	local target = origin + Vector3.new(0, 60, 0)
	return eye, target, 82, -0.06, 0.05
end

function C.worldGround(elapsed)
	local pos = F.playerPos()
	local sway = math.sin(elapsed * 0.45) * 0.5
	local eye = pos + Vector3.new(sway * 9, 10.5, 24)
	local target = pos + Vector3.new(0, 6, -90)
	return eye, target, 88, 0.01, 0.03
end

local SHOTS = {
	silo = C.silo,
	liftoff = C.liftoff,
	chase = C.chase,
	track = C.track,
	reentry = C.reentry,
	flash = C.flash,
	blast = C.blast,
	mushroom = C.mushroom,
	ground = C.ground,
	white = C.white,
	worldFly = C.worldFly,
	worldGround = C.worldGround,
}

function C.render(dt)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	if not C.active then
		return
	end
	local fn = SHOTS[C.shot]
	if not fn then
		return
	end
	local elapsed = C.elapsed()
	local ok, eye, target, fov, roll, shake = pcall(fn, elapsed)
	if not ok then
		return
	end
	local shakeAmp = (shake or 0.1) * (0.4 + (ST.impactShake or 0))
	local t = ST.T
	local sx = (math.sin(t * 39.1) + math.sin(t * 67.3) * 0.55) * shakeAmp
	local sy = (math.sin(t * 27.7 + 1.3) + math.sin(t * 51.9) * 0.5) * shakeAmp
	local sr = (math.sin(t * 19.9 + 0.7) + math.sin(t * 43.1) * 0.4) * shakeAmp * 0.5

	if C.eye == nil then
		C.eye = eye
		C.target = target
		C.fov = fov
		C.roll = roll
	else
		local smooth = F.clamp01(dt * 9)
		C.eye = C.eye + (eye - C.eye) * smooth
		C.target = C.target + (target - C.target) * smooth
		C.fov = F.lerp(C.fov, fov, F.clamp01(dt * 4))
		C.roll = F.lerp(C.roll, roll, F.clamp01(dt * 5))
	end

	local driftOffset, driftRoll = SKY.drift(elapsed)
	local finalEye = C.eye + Vector3.new(sx * 8, sy * 8, 0) + driftOffset
	local finalTarget = C.target + Vector3.new(sx * 12, sy * 12, 0) + driftOffset * 0.3
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = F.lookCF(finalEye, finalTarget, C.roll + sr * 0.35 + driftRoll)
	cam.FieldOfView = F.clamp(C.fov + sx * 3, 30, 110)
end

function C.snap()
	C.eye = nil
	C.target = nil
end

function C.begin()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	C.active = true
	C.snap()
	C.shot = "none"
	ST.original.cameraType = cam.CameraType
	ST.original.cameraCF = cam.CFrame
	ST.original.fov = cam.FieldOfView
	cam.CameraType = Enum.CameraType.Scriptable
end

function C.endCamera()
	C.active = false
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	pcall(function()
		cam.CameraType = ST.original.cameraType or Enum.CameraType.Custom
		if ST.original.cameraCF then
			cam.CFrame = ST.original.cameraCF
		end
		cam.FieldOfView = ST.original.fov or 70
	end)
end
-- ============================================================
-- DOZA NUCLEAR // 08 FLOW
-- Оркестратор: запуск по 5, остановка по 6, таймлайн пуска,
-- полёт, детонация, гриб, пепельный мир, уборка, свет и пост.
-- ============================================================

local FLOW = {}
local CONNECTIONS = {}
local LAST_RUN = -1000

FLOW.ready = false
FLOW.announced = false

function FLOW.resetState()
	ST.T = 0
	ST.timeScale = 1
	ST.timers = {}
	ST.debris = {}
	ST.rings = {}
	ST.fires = {}
	ST.impactShake = 0
	ST.missileLod = 2
	ST.lodClock = 0
	ST.flash = 0
	ST.fade = 1
	ST.fadeTarget = 1
	ST.done = false
	ST.blastDone = false
	ST.joined = ST.joined or false
	ST.worldJoinDone = false
	ST.groundShot = false
	ST.shotName = "none"
	ST.silenced = false
	ST.stage = 0
	ST.throttle = 0
	ST.burn = 0
	ST.heat = 0
	ST.fireballR = 0
	ST.capR = 0
	ST.stemH = 0
	ST.blastPos = Vector3.new(0, 0, 0)
	ST.groanAt = 0
	ST.missilePos = Vector3.new(0, 0, 0)
	ST.missileDir = Vector3.new(0, 1, 0)
	UI.flashPower = 0
	UI.warningPower = 0
	if MUS and MUS.stop then
		MUS.stop()
	end
	if SKY and SKY.apply then
		SKY.apply(7)
	end
end

function FLOW.saveOriginals()
	local cam = workspace.CurrentCamera
	ST.original.cameraType = cam and cam.CameraType or Enum.CameraType.Custom
	ST.original.cameraCF = cam and cam.CFrame or CFrame.new(0, 0, 0)
	ST.original.fov = cam and cam.FieldOfView or 70
	ST.original.lighting = {
		ambient = Lighting.Ambient,
		outdoor = Lighting.OutdoorAmbient,
		brightness = Lighting.Brightness,
		fogColor = Lighting.FogColor,
		fogStart = Lighting.FogStart,
		fogEnd = Lighting.FogEnd,
		clock = Lighting.ClockTime,
		environmentDiffuse = Lighting.EnvironmentDiffuseScale,
		environmentSpecular = Lighting.EnvironmentSpecularScale,
	}
	ST.original.effects = {}
	local fxNames = { "DOZA_NUKE_ATMOS", "DOZA_NUKE_CC", "DOZA_NUKE_BLOOM", "DOZA_NUKE_BLUR", "DOZA_NUKE_DOF", "DOZA_NUKE_RAYS" }
	for i = 1, #fxNames do
		local fx = Lighting:FindFirstChild(fxNames[i])
		if fx then
			fx:Destroy()
		end
	end
	local char = F.character()
	if char then
		local root = F.rootPart()
		if root then
			ST.playerStartCF = root.CFrame
			ST.playerStartPos = root.Position
		end
	end
end

function FLOW.buildFx()
	local atmos = Instance.new("Atmosphere")
	atmos.Name = "DOZA_NUKE_ATMOS"
	atmos.Density = 0.3
	atmos.Offset = 0.2
	atmos.Color = Color3.fromRGB(126, 116, 110)
	atmos.Decay = Color3.fromRGB(64, 54, 50)
	atmos.Glare = 0.12
	atmos.Haze = 1.3
	atmos.Parent = Lighting
	table.insert(ST.original.effects, atmos)
	ST.atmos = atmos

	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "DOZA_NUKE_CC"
	cc.Brightness = 0
	cc.Contrast = 0.1
	cc.Saturation = -0.06
	cc.TintColor = Color3.fromRGB(255, 246, 238)
	cc.Parent = Lighting
	table.insert(ST.original.effects, cc)
	ST.cc = cc

	local bloom = Instance.new("BloomEffect")
	bloom.Name = "DOZA_NUKE_BLOOM"
	bloom.Intensity = 0.55
	bloom.Size = 26
	bloom.Threshold = 1.1
	bloom.Parent = Lighting
	table.insert(ST.original.effects, bloom)
	ST.bloom = bloom

	local blur = Instance.new("BlurEffect")
	blur.Name = "DOZA_NUKE_BLUR"
	blur.Size = 0
	blur.Parent = Lighting
	table.insert(ST.original.effects, blur)
	ST.blur = blur

	local dof = Instance.new("DepthOfFieldEffect")
	dof.Name = "DOZA_NUKE_DOF"
	dof.FarIntensity = 0.1
	dof.FocusDistance = 260
	dof.InFocusRadius = 320
	dof.NearIntensity = 0.16
	dof.Parent = Lighting
	table.insert(ST.original.effects, dof)
	ST.dof = dof

	local rays = Instance.new("SunRaysEffect")
	rays.Name = "DOZA_NUKE_RAYS"
	rays.Intensity = 0.12
	rays.Spread = 0.6
	rays.Parent = Lighting
	table.insert(ST.original.effects, rays)
	ST.rays = rays

	ST.clouds = nil
	ST.cloudPart = nil
	pcall(function()
		local terrain = workspace:FindFirstChildOfClass("Terrain")
		if terrain then
			local clouds = terrain:FindFirstChild("Clouds")
			if not clouds then
				clouds = Instance.new("Clouds")
				clouds.Name = "Clouds"
				clouds.Parent = terrain
				ST.cloudPart = clouds
			end
			clouds.Cover = 0.62
			clouds.Density = 0.55
			clouds.Color = Color3.fromRGB(236, 230, 224)
			clouds.EnableShadows = true
			ST.clouds = clouds
		end
	end)
	Lighting.ClockTime = 15.9
	Lighting.Brightness = 2.4
	Lighting.ExposureCompensation = 0.06
	Lighting.EnvironmentDiffuseScale = 0.55
	Lighting.EnvironmentSpecularScale = 0.65
	Lighting.GlobalShadows = true
	Lighting.FogEnd = 16000
	Lighting.FogStart = 1200
end

function FLOW.start()
	if ST.active then
		return
	end
	local now = os.clock()
	if now - LAST_RUN < 4 then
		return
	end
	LAST_RUN = now
	ST.active = true
	FLOW.resetState()
	FLOW.saveOriginals()

	ST.folders = {}
	ST.folders.own = F.folder("DOZA_NUKE", workspace)
	ST.folders.silo = F.folder("DOZA_NUKE_SILO", ST.folders.own)
	ST.folders.missile = F.folder("DOZA_NUKE_MISSILE_FOLDER", ST.folders.own)
	ST.folders.fx = F.folder("DOZA_NUKE_FX_FOLDER", ST.folders.own)

	D.init()
	S.build()
	if MUS and MUS.start then
		MUS.start()
	end
	UI.build()

	local base = F.playerPos()
	local siloOffset = CFG.SILO_OFFSET
	local targetOffset = CFG.TARGET_OFFSET
	ST.siloPos = Vector3.new(base.X + siloOffset.X, F.groundY(base + siloOffset), base.Z + siloOffset.Z)
	ST.launchPos = ST.siloPos - Vector3.new(0, 40, 0)
	ST.impactPos = Vector3.new(base.X + targetOffset.X, F.groundY(base + targetOffset), base.Z + targetOffset.Z)
	ST.blastPos = ST.impactPos
	ST.missileStart = ST.launchPos
	ST.missileCtl = (ST.launchPos + ST.impactPos) * 0.5 + Vector3.new(0, 2400, 0)
	ST.missilePos = ST.launchPos
	ST.missileDir = Vector3.new(0, 1, 0)

	W.buildSilo(ST.siloPos)
	W.setDoors(0)
	M.build()
	M.hide()
	M.setStage(1)

	FLOW.buildFx()
	C.begin()
	C.set("silo")

	task.spawn(function()
		task.wait(1.2)
		if ST.active then
			D.buildDebrisPool()
		end
		task.wait(3)
		if ST.active and not D.collected then
			pcall(D.collectMap)
		end
	end)

	F.timer(CFG.SILO_OPEN_T - CFG.BOOT_T, function()
		W.setDoors(1)
		S.play("rumble", 0.6, 0.35)
	end)
	F.timer(CFG.IGNITION_T - CFG.BOOT_T, function()
		FLOW.ignition()
	end)
	F.timer(CFG.LIFTOFF_T - CFG.BOOT_T, function()
		FLOW.liftoff()
	end)
end

function FLOW.ignition()
	if not ST.active then
		return
	end
	ST.stage = 1
	ST.throttle = 0.65
	M.show()
	M.setStage(1)
	M.place(ST.launchPos, Vector3.new(0, 1, 0))
	S.play("ignition", 1.2, 0.42, 0, ST.folders.silo)
	S.play("siren", 0.6, 0.3, 0, ST.folders.silo)
	C.set("liftoff")
	UI.flash(0.12)
	F.timer(0.4, function()
		S.play("rumble", 0.8, 0.34, 0, ST.folders.silo)
	end)
end

function FLOW.liftoff()
	if not ST.active then
		return
	end
	ST.throttle = 1
	local start = ST.launchPos
	F.timer(0, function() end)
	for i = 1, 4 do
		F.timer(i * 0.28, function()
			S.play("ascent", 0.55, 0.5)
			UI.flash(0.04)
		end)
	end
	local climb = 900
	local dur = 3.6
	for i = 1, 12 do
		F.timer((i / 12) * dur, function()
			local p = i / 12
			local pos = start + Vector3.new(0, climb * F.easeIn(p), 0)
			M.place(pos, Vector3.new(0, 1, 0))
		end)
	end
	F.timer(dur, function()
		C.set("chase")
	end)
	F.timer(3.0, function()
		S.play("sonic", 0.9, 0.8)
		ST.impactShake = 0.5
	end)
end

function FLOW.missileAt(u)
	local start = Vector3.new(ST.launchPos.X, ST.launchPos.Y + 900, ST.launchPos.Z)
	local ctl = ST.missileCtl
	local impact = ST.impactPos
	local inv = 1 - u
	local pos = start * (inv * inv) + ctl * (2 * inv * u) + impact * (u * u)
	local tangent = (ctl - start) * (2 * inv) + (impact - ctl) * (2 * u)
	if tangent.Magnitude < 0.01 then
		tangent = Vector3.new(0, 1, 0)
	end
	return pos, tangent.Unit
end

function FLOW.updateFlight(dt)
	local T = ST.T
	if T < CFG.LIFTOFF_T then
		if ST.stage == 1 then
			M.setFlame(0.55 + 0.25 * math.sin(T * 30), 0)
		end
		return
	end
	if T >= CFG.IMPACT_T then
		return
	end
	local flightStart = CFG.LIFTOFF_T + 3.6
	local span = CFG.IMPACT_T - flightStart
	local p = F.clamp01((T - flightStart) / span)
	local u = F.smooth(p) * 0.2 + p * 0.8
	local pos, dir = FLOW.missileAt(u)
	local heat = 0
	if T > CFG.REENTRY_T then
		heat = F.clamp01((T - CFG.REENTRY_T) / 4.2)
	end
	local throttle = 1
	if T > CFG.STAGE2_END then
		throttle = 0.55
	end
	ST.throttle = throttle
	ST.heat = heat
	ST.burn = F.clamp01((T - CFG.LIFTOFF_T) / 6)
	M.update(dt, pos, dir, throttle, heat)
	ST.missilePos = pos
	if ST.stage == 1 and T >= CFG.STAGE1_END then
		ST.stage = 2
		M.setStage(2)
		M.jettisonBooster()
		S.play("sonic", 0.7, 0.9)
		UI.flash(0.2)
	end
	if ST.stage == 2 and T >= CFG.STAGE2_END then
		ST.stage = 3
		M.setStage(3)
		S.play("reentry", 0.7, 0.45)
	end
	if ST.stage >= 3 and T > CFG.REENTRY_T and not ST.silenced then
		ST.silenced = true
		S.play("reentry", 0.8, 0.35)
	end
	if T > CFG.REENTRY_T and heat > 0.2 then
		if M.emitters.contrail then
			M.emitters.contrail.Rate = 40
		end
	end
end

function FLOW.detonateNow()
	if ST.blastDone then
		return
	end
	ST.blastDone = true
	ST.impactShake = 2.2
	ST.timeScale = 0.42
	if SKY and SKY.apply then
		SKY.apply(32)
	end
	UI.flash(1.35)
	S.silence()
	S.play("flash", 0.9, 1.5, 0.02)
	D.detonate(ST.impactPos)
	C.set("flash")
	if SELF and SELF.run then
		pcall(SELF.run)
	end
	F.timer(0.6, function()
		UI.flash(0.7)
	end)
	F.timer(0.9, function()
		UI.flash(0.35)
	end)
	F.timer(CFG.BLAST_SOUND_T - CFG.IMPACT_T, function()
		S.play("blastSub", 2, 0.5)
		S.play("blastBody", 1.6, 0.66, 0.03)
		S.play("blastCrack", 1, 1.0, 0.06)
		S.play("rumble", 1.3, 0.3, 0.1)
		if S.impactScene then
			pcall(function()
				S.impactScene(CFG.IMPACT_T * 7, nil)
			end)
		end
	end)
	F.timer(2.0, function()
		S.play("glass", 0.5, 1.5)
		S.play("glass", 0.35, 1.2, 0.25)
	end)
	F.timer(1.8, function()
		D.blastMap()
		D.thermalMap()
		if SKY and SKY.apply then
			SKY.apply(34)
		end
	end)
	F.timer(2.4, function()
		C.set("blast")
	end)
	F.timer(6.0, function()
		C.set("mushroom")
	end)
	F.timer(13.0, function()
		C.set("ground")
	end)
	task.delay(2.7, function()
		if ST.active then
			ST.timeScale = 1
		end
	end)
end

function FLOW.updateCameraShot()
	local T = ST.T
	if T >= CFG.IGNITION_T - 0.2 and ST.shotName == "silo" then
		C.set("liftoff")
	end
	if T >= CFG.LIFTOFF_T + 3.8 and ST.shotName == "liftoff" then
		C.set("chase")
	end
	if T >= 20.5 and ST.shotName == "chase" then
		C.set("track")
	end
	if T >= 24.0 and ST.shotName == "track" then
		C.set("reentry")
	end
	if T >= CFG.IMPACT_T - 0.4 and (ST.shotName == "reentry" or ST.shotName == "track") then
		C.set("flash")
	end
	if T >= CFG.IMPACT_T + 2.4 and ST.shotName == "flash" then
		C.set("blast")
	end
	if T >= CFG.IMPACT_T + 6.0 and ST.shotName == "blast" then
		C.set("mushroom")
	end
	if T >= CFG.IMPACT_T + 13.0 and ST.shotName == "mushroom" then
		C.set("ground")
	end
	if T >= 58 and ST.shotName == "ground" then
		C.set("white")
		UI.setFade(1)
	end
	if T >= CFG.WORLD_JOIN and ST.shotName == "white" then
		C.set("worldFly")
		UI.setFade(0)
	end
	if T >= CFG.WORLD_END - 12 and ST.shotName == "worldFly" then
		C.set("worldGround")
	end
end

function FLOW.updateMusic()
	local T = ST.T
	if T >= 1 and T < CFG.IGNITION_T then
		ST.heartAt = ST.heartAt or 0
		if T >= ST.heartAt then
			ST.heartAt = T + F.lerp(1.6, 0.7, F.clamp01(T / 8))
			S.play("boomSub", 0.26 + 0.2 * F.clamp01(T / 8), 0.5)
		end
	end
	if MUS and MUS.update then
		MUS.update(T)
	end
	S.updateMusic(T)
end

function FLOW.lighting()
	local T = ST.T
	if not ST.atmos then
		return
	end
	local density = 0.3
	local haze = 1.3
	local glow = 0.12
	local targetFog = Color3.fromRGB(126, 116, 110)
	local targetBrightness = 2.4
	local targetFogEnd = 16000
	local bloom = 0.55
	local blur = 0
	if T > CFG.IGNITION_T then
		local k = F.clamp01((T - CFG.IGNITION_T) / 10)
		density = F.lerp(0.3, 0.42, k)
		haze = F.lerp(1.3, 2.1, k)
		targetBrightness = F.lerp(2.4, 2.0, k)
		bloom = F.lerp(0.55, 0.8, k)
	end
	if T >= CFG.IMPACT_T then
		local k = F.clamp01((T - CFG.IMPACT_T) / 6)
		density = F.lerp(0.42, 0.62, k)
		haze = F.lerp(2.1, 3.4, k)
		glow = F.lerp(0.12, 0.4, k)
		targetFog = Color3.fromRGB(
			math.floor(F.lerp(126, 92, k)),
			math.floor(F.lerp(116, 62, k)),
			math.floor(F.lerp(110, 48, k))
		)
		targetBrightness = F.lerp(2.0, 0.8, k)
		targetFogEnd = F.lerp(16000, 4200, k)
		bloom = F.lerp(0.8, 2.2, k)
	end
	if T > CFG.IMPACT_T + 6 then
		local k = F.clamp01((T - CFG.IMPACT_T - 6) / 12)
		density = F.lerp(0.62, 0.55, k)
		targetFogEnd = F.lerp(4200, 3200, k)
		bloom = F.lerp(2.2, 1.2, k)
	end
	if ST.atmos then
		ST.atmos.Density = F.lerp(ST.atmos.Density, density, 0.05)
		ST.atmos.Haze = F.lerp(ST.atmos.Haze, haze, 0.05)
		ST.atmos.Glare = F.lerp(ST.atmos.Glare, glow, 0.05)
		ST.atmos.Color = Color3.fromRGB(
			math.floor(F.lerp(ST.atmos.Color.R * 255, targetFog.R * 255, 0.05)),
			math.floor(F.lerp(ST.atmos.Color.G * 255, targetFog.G * 255, 0.05)),
			math.floor(F.lerp(ST.atmos.Color.B * 255, targetFog.B * 255, 0.05))
		)
	end
	Lighting.Brightness = F.lerp(Lighting.Brightness or 2, targetBrightness, 0.1)
	Lighting.FogColor = Color3.fromRGB(
		math.floor(F.lerp(Lighting.FogColor.R * 255, targetFog.R * 255, 0.06)),
		math.floor(F.lerp(Lighting.FogColor.G * 255, targetFog.G * 255, 0.06)),
		math.floor(F.lerp(Lighting.FogColor.B * 255, targetFog.B * 255, 0.06))
	)
	Lighting.FogEnd = F.lerp(Lighting.FogEnd or 16000, targetFogEnd, 0.05)
	if ST.bloom then
		ST.bloom.Intensity = F.lerp(ST.bloom.Intensity, bloom, 0.08)
	end
	if ST.blur then
		local flashBlur = (UI.flashPower or 0) * 14
		ST.blur.Size = F.lerp(ST.blur.Size, flashBlur, 0.3)
	end
	if ST.rays then
		local raysTarget = 0.12
		if T > CFG.IMPACT_T then
			raysTarget = 0.02
		end
		ST.rays.Intensity = F.lerp(ST.rays.Intensity, raysTarget, 0.05)
	end
	if ST.clouds then
		local k = F.clamp01((T - CFG.IMPACT_T) / 12)
		ST.clouds.Cover = F.lerp(ST.clouds.Cover, 0.62 + k * 0.3, 0.02)
		ST.clouds.Density = F.lerp(ST.clouds.Density, 0.55 + k * 0.28, 0.02)
		ST.clouds.Color = Color3.fromRGB(
			math.floor(F.lerp(236, 96, k)),
			math.floor(F.lerp(230, 62, k)),
			math.floor(F.lerp(224, 48, k))
		)
	end
end

function FLOW.aftermath()
	local T = ST.T
	if T >= CFG.WORLD_JOIN and not ST.worldJoinDone then
		ST.worldJoinDone = true
		if not W.built then
			W.build()
		end
		W.enter()
		C.set("worldFly")
		UI.setFade(0)
		UI.flash(0.35)
		S.play("rumble", 0.8, 0.3)
	end
	if T >= CFG.WORLD_END - 12 and not ST.groundShot and ST.shotName == "worldFly" then
		ST.groundShot = true
		C.set("worldGround")
	end
	if T >= CFG.WORLD_END and not ST.done then
		ST.done = true
	end
end

function FLOW.update(dt)
	if not ST.active then
		return
	end
	local scaled = dt * (ST.timeScale or 1)
	ST.T = ST.T + scaled
	local T = ST.T
	FLOW.lighting()
	FLOW.updateCameraShot()
	FLOW.updateMusic()
	FLOW.updateFlight(scaled)
	if T >= CFG.IMPACT_T and not ST.blastDone then
		FLOW.detonateNow()
	end
	if T > CFG.IMPACT_T + 3 and T < 58 then
		ST.groanAt = ST.groanAt or 0
		if T >= ST.groanAt then
			ST.groanAt = T + 3.6
			if S.mushroomGroan then
				S.mushroomGroan(nil)
			end
		end
	end
	D.update(scaled)
	W.updateSilo(scaled)
	W.update(scaled)
	FLOW.aftermath()
	S.updateDelays()
	F.runTimers()
	local cam = workspace.CurrentCamera
	if cam then
		local dist = (cam.CFrame.Position - (ST.impactPos or Vector3.new(0, 0, 0))).Magnitude
		ST.impactShake = math.max(0, (ST.impactShake or 0) - dt * 0.55)
		if dist < 900 and T > CFG.IMPACT_T then
			ST.impactShake = math.max(ST.impactShake, 0.3)
		end
	end
	if T >= CFG.TOTAL then
		FLOW.stop()
	end
end

function FLOW.stop()
	if not ST.active and not ST.done then
		return
	end
	ST.active = false
	ST.done = false
	F.clearTimers()
	ST.timeScale = 1
	C.endCamera()
	if M.destroy then
		M.destroy()
	end
	D.cleanup()
	W.cleanup()
	S.cleanup()
	UI.destroy()
	F.showOthers()
	if ST.cloudPart then
		pcall(function()
			ST.cloudPart:Destroy()
		end)
		ST.cloudPart = nil
	end
	ST.clouds = nil
	ST.rays = nil
	for _, key in ipairs({ "missile", "fx", "silo", "world" }) do
		if ST.folders[key] then
			pcall(function()
				ST.folders[key]:Destroy()
			end)
			ST.folders[key] = nil
		end
	end
	if ST.folders.own then
		ST.folders.own:Destroy()
	end
	ST.folders = {}
	ST.built = false
	local char = F.character()
	if char and ST.playerStartCF then
		pcall(function()
			char:PivotTo(ST.playerStartCF)
		end)
	end
	if ST.joined then
		F.showOthers()
	end
	ST.joined = false
	ST.done = false
	FLOW.resetState()
end

function FLOW.bind()
	local inputConn = UIS.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local code = input and input.KeyCode
		if code == nil then
			return
		end
		if code == CFG.KEY then
			local ok, box = pcall(function()
				return UIS:GetFocusedTextBox()
			end)
			if ok and box ~= nil then
				return
			end
			FLOW.start()
		elseif code == CFG.STOP_KEY then
			FLOW.stop()
		end
	end)
	table.insert(CONNECTIONS, inputConn)
end

local function purgeStale()
	local names = {
		"DOZA_NUKE",
		"DOZA_NUKE_SILO",
		"DOZA_NUKE_MISSILE_FOLDER",
		"DOZA_NUKE_FX_FOLDER",
		"DOZA_NUKE_CRATER",
		"DOZA_NUKE_DEBRIS",
		"DOZA_NUKE_FX",
		"DOZA_NUKE_WORLD",
		"DOZA_NUKE_AUDIO",
		"DOZA_NUKE_ATMOS",
		"DOZA_NUKE_CC",
		"DOZA_NUKE_BLOOM",
		"DOZA_NUKE_BLUR",
		"DOZA_NUKE_DOF",
		"DOZA_NUKE_RAYS",
		"DOZA_NUKE_CINEMA",
	}
	local targets = { workspace, Lighting, SoundService }
	local playerGui = Player:FindFirstChild("PlayerGui")
	if playerGui then
		table.insert(targets, playerGui)
	end
	for i = 1, #targets do
		local parent = targets[i]
		if parent then
			for j = 1, #names do
				local child = parent:FindFirstChild(names[j])
				while child do
					child:Destroy()
					child = parent:FindFirstChild(names[j])
				end
			end
		end
	end
end

pcall(purgeStale)
FLOW.bind()

RunService.Heartbeat:Connect(function(dt)
	local ok, err = pcall(FLOW.update, dt)
	if not ok then
		warn("[NUKE] update " .. tostring(err))
	end
end)

RunService:BindToRenderStep("DOZA_NUKE_CAMERA", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local ok, err = pcall(C.render, dt)
	if not ok then
		warn("[NUKE] camera " .. tostring(err))
	end
	pcall(UI.update, dt)
end)

task.spawn(function()
	task.wait(0.5)
	pcall(function()
		local sounds = {}
		for _, snd in pairs(S.music or {}) do
			if snd and snd.SoundId then
				table.insert(sounds, snd)
			end
		end
		ContentProvider:PreloadAsync(sounds)
	end)
	print("[NUKE] DOZA nuclear loaded")
end)
-- ============================================================
-- DOZA METEOR v3 // WORLD DRESSING BANKS
-- Каждая запись используется W.dress(): руины, шпили, обелиски,
-- арки, сухие деревья, остовы техники, фонари, стены, колонны.
-- ============================================================

W.BANK = W.BANK or {}
W.DRESS_MATS = {
	Enum.Material.Basalt,
	Enum.Material.Slate,
	Enum.Material.Rock,
	Enum.Material.Concrete,
	Enum.Material.Cobblestone,
	Enum.Material.Limestone,
	Enum.Material.Granite,
	Enum.Material.Sandstone,
	Enum.Material.CorrodedMetal,
	Enum.Material.Metal,
	Enum.Material.DiamondPlate,
	Enum.Material.WoodPlanks,
	Enum.Material.Brick,
	Enum.Material.Pebble,
	Enum.Material.CrackedLava,
}
W.DRESS_COLORS = {
	Color3.fromRGB(34, 30, 28),
	Color3.fromRGB(48, 42, 38),
	Color3.fromRGB(58, 50, 44),
	Color3.fromRGB(40, 36, 34),
	Color3.fromRGB(66, 58, 50),
	Color3.fromRGB(30, 26, 24),
	Color3.fromRGB(52, 40, 34),
	Color3.fromRGB(44, 46, 48),
	Color3.fromRGB(62, 54, 46),
	Color3.fromRGB(38, 40, 42),
}

W.BANK.ruins = {
	{ x = -206.8, z = 131.0, w = 69.4, h = 20.9, d = 30.9, rot = 5.154, tint = 8 },
	{ x = -457.9, z = 342.8, w = 59.8, h = 34.5, d = 69.6, rot = 3.264, tint = 5 },
	{ x = 150.7, z = 24.3, w = 68.5, h = 15.9, d = 63.7, rot = 1.115, tint = 3 },
	{ x = 1239.1, z = -306.1, w = 58.1, h = 25.9, d = 10.6, rot = 2.51, tint = 1 },
	{ x = -358.0, z = -1040.4, w = 17.1, h = 10.3, d = 29.5, rot = 5.703, tint = 9 },
	{ x = -242.7, z = -836.5, w = 12.3, h = 52.0, d = 15.9, rot = 3.246, tint = 0 },
	{ x = 210.9, z = 1036.1, w = 30.0, h = 20.9, d = 42.4, rot = 2.818, tint = 9 },
	{ x = 555.5, z = -977.9, w = 23.8, h = 51.7, d = 26.5, rot = 4.142, tint = 7 },
	{ x = -483.0, z = -1071.9, w = 52.7, h = 30.3, d = 45.5, rot = 3.459, tint = 8 },
	{ x = 1177.6, z = 669.5, w = 36.2, h = 55.6, d = 13.5, rot = 0.594, tint = 5 },
	{ x = -849.4, z = -537.8, w = 61.6, h = 24.8, d = 61.5, rot = 6.169, tint = 3 },
	{ x = 286.5, z = 209.3, w = 52.0, h = 29.9, d = 19.4, rot = 0.763, tint = 1 },
	{ x = -117.1, z = 642.7, w = 69.3, h = 29.2, d = 51.8, rot = 4.528, tint = 0 },
	{ x = -132.4, z = 160.7, w = 57.4, h = 60.5, d = 38.2, rot = 2.066, tint = 5 },
	{ x = 1142.3, z = 96.2, w = 53.2, h = 25.8, d = 10.6, rot = 0.39, tint = 3 },
	{ x = -23.5, z = -644.8, w = 65.2, h = 9.9, d = 49.7, rot = 5.697, tint = 0 },
	{ x = -155.0, z = 353.4, w = 28.0, h = 48.5, d = 48.5, rot = 4.571, tint = 8 },
	{ x = -1023.7, z = 569.4, w = 32.5, h = 37.2, d = 23.7, rot = 1.903, tint = 5 },
	{ x = 128.9, z = -539.2, w = 40.6, h = 50.2, d = 27.3, rot = 2.414, tint = 6 },
	{ x = -521.9, z = 890.4, w = 58.3, h = 9.7, d = 33.3, rot = 4.068, tint = 6 },
	{ x = -66.5, z = 1437.8, w = 67.4, h = 53.2, d = 24.3, rot = 0.648, tint = 4 },
	{ x = -102.6, z = 240.0, w = 15.9, h = 16.2, d = 59.9, rot = 5.171, tint = 7 },
	{ x = 1080.9, z = 489.2, w = 53.1, h = 22.3, d = 13.8, rot = 4.646, tint = 4 },
	{ x = -3.5, z = 213.7, w = 21.8, h = 42.1, d = 27.0, rot = 1.513, tint = 7 },
	{ x = -383.9, z = -29.4, w = 42.7, h = 24.1, d = 35.8, rot = 1.112, tint = 4 },
	{ x = -1110.1, z = -136.6, w = 32.7, h = 32.0, d = 49.0, rot = 5.66, tint = 2 },
	{ x = 770.0, z = 871.2, w = 54.2, h = 24.7, d = 55.6, rot = 2.915, tint = 6 },
	{ x = -629.5, z = -417.3, w = 11.6, h = 44.7, d = 67.2, rot = 2.447, tint = 3 },
	{ x = 552.4, z = -794.4, w = 35.1, h = 15.3, d = 40.9, rot = 2.39, tint = 1 },
	{ x = -520.6, z = -34.6, w = 28.5, h = 62.9, d = 51.3, rot = 3.367, tint = 9 },
	{ x = 324.5, z = -579.2, w = 55.0, h = 26.2, d = 52.7, rot = 0.624, tint = 8 },
	{ x = -865.0, z = -150.6, w = 68.3, h = 12.8, d = 45.7, rot = 0.287, tint = 6 },
	{ x = 535.0, z = 16.1, w = 52.7, h = 49.0, d = 18.4, rot = 1.412, tint = 6 },
	{ x = -197.5, z = -43.8, w = 17.6, h = 37.4, d = 63.8, rot = 0.203, tint = 8 },
	{ x = -1205.2, z = -98.3, w = 34.6, h = 24.2, d = 33.0, rot = 5.719, tint = 0 },
	{ x = 202.1, z = -442.3, w = 52.3, h = 20.7, d = 42.5, rot = 3.435, tint = 7 },
	{ x = -553.7, z = -111.3, w = 60.4, h = 14.8, d = 23.6, rot = 0.631, tint = 5 },
	{ x = 901.1, z = 279.7, w = 13.0, h = 8.8, d = 42.4, rot = 2.69, tint = 6 },
	{ x = 1045.1, z = -390.0, w = 50.0, h = 50.1, d = 32.8, rot = 3.961, tint = 3 },
	{ x = -1445.8, z = 87.7, w = 11.2, h = 53.6, d = 49.5, rot = 3.993, tint = 2 },
	{ x = 199.7, z = 323.0, w = 29.4, h = 37.6, d = 66.1, rot = 2.78, tint = 2 },
	{ x = 1091.8, z = -60.3, w = 55.5, h = 29.5, d = 12.3, rot = 3.887, tint = 8 },
	{ x = -800.5, z = -1132.3, w = 30.1, h = 37.6, d = 30.2, rot = 4.912, tint = 4 },
	{ x = -975.7, z = 735.0, w = 64.5, h = 18.8, d = 19.1, rot = 5.557, tint = 5 },
	{ x = 721.5, z = 867.5, w = 16.8, h = 30.7, d = 51.4, rot = 0.037, tint = 4 },
	{ x = 1431.4, z = -54.7, w = 33.6, h = 51.3, d = 60.2, rot = 0.335, tint = 7 },
	{ x = -348.8, z = 228.3, w = 63.6, h = 10.0, d = 36.1, rot = 3.535, tint = 0 },
	{ x = -220.3, z = 56.4, w = 27.4, h = 42.2, d = 44.9, rot = 6.216, tint = 0 },
	{ x = 546.9, z = -450.6, w = 47.8, h = 47.0, d = 48.8, rot = 2.304, tint = 8 },
	{ x = 115.9, z = 1169.8, w = 33.4, h = 10.2, d = 64.5, rot = 3.102, tint = 0 },
	{ x = 199.6, z = 1223.1, w = 56.0, h = 56.6, d = 46.2, rot = 3.722, tint = 7 },
	{ x = 23.9, z = 198.6, w = 25.4, h = 32.5, d = 22.0, rot = 1.947, tint = 3 },
	{ x = 1043.8, z = 283.3, w = 18.5, h = 10.3, d = 30.3, rot = 6.202, tint = 4 },
	{ x = 389.7, z = 173.6, w = 54.3, h = 47.0, d = 38.2, rot = 2.119, tint = 3 },
	{ x = -176.9, z = -229.7, w = 27.5, h = 62.9, d = 63.0, rot = 1.383, tint = 8 },
	{ x = -409.6, z = 423.9, w = 30.9, h = 21.3, d = 40.5, rot = 3.455, tint = 7 },
	{ x = -875.5, z = 75.1, w = 60.0, h = 39.8, d = 57.7, rot = 3.107, tint = 6 },
	{ x = -96.3, z = 247.5, w = 51.4, h = 60.1, d = 36.3, rot = 1.217, tint = 5 },
	{ x = 875.0, z = -1107.6, w = 32.5, h = 30.0, d = 24.1, rot = 4.313, tint = 8 },
	{ x = 522.2, z = -84.4, w = 41.5, h = 54.7, d = 10.6, rot = 0.89, tint = 2 },
	{ x = 137.4, z = 242.4, w = 68.6, h = 13.3, d = 60.6, rot = 0.191, tint = 3 },
	{ x = -67.1, z = -1168.4, w = 28.5, h = 55.5, d = 60.9, rot = 0.95, tint = 9 },
	{ x = -446.1, z = -831.6, w = 36.7, h = 29.1, d = 27.8, rot = 1.851, tint = 9 },
	{ x = 440.6, z = -411.4, w = 43.3, h = 22.0, d = 36.5, rot = 4.244, tint = 3 },
	{ x = -159.4, z = 531.8, w = 44.4, h = 9.0, d = 19.7, rot = 3.633, tint = 5 },
	{ x = -875.3, z = -82.0, w = 29.9, h = 63.9, d = 64.3, rot = 0.336, tint = 1 },
	{ x = 402.9, z = -292.0, w = 20.6, h = 11.4, d = 39.1, rot = 2.572, tint = 5 },
	{ x = -299.1, z = 132.7, w = 18.9, h = 59.5, d = 36.9, rot = 5.169, tint = 8 },
	{ x = -867.5, z = -876.2, w = 14.7, h = 25.7, d = 25.0, rot = 0.489, tint = 6 },
	{ x = 420.2, z = -989.4, w = 64.6, h = 58.2, d = 44.4, rot = 1.258, tint = 0 },
	{ x = 544.6, z = 367.8, w = 25.5, h = 45.3, d = 19.2, rot = 1.974, tint = 8 },
	{ x = -1344.0, z = -35.5, w = 40.9, h = 56.9, d = 20.2, rot = 3.486, tint = 8 },
	{ x = 410.5, z = 86.6, w = 66.4, h = 39.8, d = 32.6, rot = 1.579, tint = 5 },
	{ x = -801.6, z = 0.5, w = 29.2, h = 53.3, d = 56.9, rot = 2.95, tint = 8 },
	{ x = -259.6, z = 655.2, w = 49.9, h = 31.7, d = 22.2, rot = 0.995, tint = 0 },
	{ x = 193.4, z = -198.8, w = 19.3, h = 55.7, d = 12.2, rot = 1.788, tint = 8 },
	{ x = 169.7, z = -277.0, w = 39.6, h = 44.0, d = 18.5, rot = 2.357, tint = 4 },
	{ x = 269.3, z = 749.7, w = 58.6, h = 19.1, d = 40.3, rot = 2.948, tint = 1 },
	{ x = -212.9, z = -70.9, w = 47.1, h = 49.3, d = 18.8, rot = 5.853, tint = 0 },
	{ x = -77.2, z = 844.3, w = 11.3, h = 11.0, d = 65.4, rot = 0.238, tint = 7 },
	{ x = 422.9, z = 1325.7, w = 60.6, h = 52.2, d = 65.3, rot = 1.509, tint = 8 },
	{ x = 873.6, z = 290.5, w = 40.7, h = 44.0, d = 68.4, rot = 1.622, tint = 8 },
	{ x = -293.3, z = -799.9, w = 26.2, h = 55.4, d = 40.6, rot = 0.336, tint = 7 },
	{ x = 291.9, z = -524.8, w = 62.2, h = 40.7, d = 54.4, rot = 1.98, tint = 1 },
	{ x = -288.6, z = 259.1, w = 20.3, h = 33.9, d = 50.6, rot = 2.671, tint = 4 },
	{ x = 124.7, z = -179.7, w = 66.1, h = 31.1, d = 48.2, rot = 5.806, tint = 5 },
	{ x = -3.4, z = -233.5, w = 36.0, h = 54.9, d = 64.9, rot = 5.171, tint = 6 },
	{ x = -512.3, z = 139.9, w = 37.8, h = 42.8, d = 35.2, rot = 2.911, tint = 7 },
	{ x = 326.6, z = -125.2, w = 42.5, h = 18.0, d = 14.2, rot = 5.324, tint = 6 },
	{ x = -275.9, z = -422.5, w = 60.4, h = 52.9, d = 65.7, rot = 4.32, tint = 7 },
	{ x = 242.3, z = 242.6, w = 57.2, h = 35.6, d = 21.9, rot = 6.251, tint = 5 },
	{ x = -451.5, z = -157.9, w = 62.8, h = 61.1, d = 16.6, rot = 5.171, tint = 4 },
	{ x = 891.4, z = 537.9, w = 35.2, h = 11.3, d = 54.3, rot = 1.229, tint = 0 },
	{ x = -678.0, z = -549.8, w = 65.9, h = 8.7, d = 44.8, rot = 3.846, tint = 5 },
	{ x = -909.4, z = -679.1, w = 41.2, h = 14.0, d = 19.0, rot = 6.036, tint = 2 },
	{ x = 56.2, z = -211.5, w = 35.0, h = 32.4, d = 52.0, rot = 5.773, tint = 6 },
	{ x = -604.9, z = -513.1, w = 35.6, h = 8.2, d = 68.2, rot = 5.463, tint = 7 },
	{ x = -859.4, z = 86.7, w = 36.8, h = 21.1, d = 51.6, rot = 4.224, tint = 1 },
	{ x = -802.8, z = 218.4, w = 53.7, h = 38.1, d = 60.9, rot = 0.261, tint = 4 },
	{ x = 818.8, z = -1080.2, w = 58.6, h = 27.8, d = 66.7, rot = 4.523, tint = 8 },
	{ x = 274.6, z = 476.4, w = 12.5, h = 28.6, d = 20.5, rot = 3.857, tint = 3 },
	{ x = 277.4, z = -1400.1, w = 25.1, h = 59.1, d = 15.2, rot = 1.495, tint = 9 },
	{ x = 822.5, z = 555.5, w = 30.4, h = 62.0, d = 50.2, rot = 4.544, tint = 9 },
	{ x = -713.8, z = 1206.7, w = 65.1, h = 19.3, d = 22.5, rot = 4.598, tint = 0 },
	{ x = 237.5, z = 170.7, w = 66.6, h = 46.9, d = 31.9, rot = 4.376, tint = 2 },
	{ x = 370.1, z = 353.2, w = 44.0, h = 44.1, d = 63.8, rot = 0.485, tint = 5 },
	{ x = 367.2, z = -40.3, w = 51.5, h = 36.9, d = 58.9, rot = 1.561, tint = 0 },
	{ x = 58.7, z = 574.7, w = 27.7, h = 46.3, d = 17.2, rot = 2.695, tint = 4 },
	{ x = 715.7, z = 426.1, w = 10.6, h = 59.0, d = 30.9, rot = 3.875, tint = 0 },
	{ x = -490.5, z = 361.8, w = 54.4, h = 57.3, d = 43.1, rot = 2.598, tint = 7 },
	{ x = -150.8, z = -238.2, w = 61.4, h = 56.2, d = 69.5, rot = 6.077, tint = 5 },
	{ x = -48.1, z = 361.7, w = 59.5, h = 51.8, d = 59.0, rot = 5.37, tint = 6 },
	{ x = -235.7, z = 16.9, w = 51.8, h = 10.1, d = 39.3, rot = 3.285, tint = 2 },
	{ x = -438.7, z = -1291.7, w = 54.5, h = 27.7, d = 23.0, rot = 3.695, tint = 0 },
	{ x = -686.0, z = 722.9, w = 53.1, h = 58.5, d = 21.0, rot = 6.089, tint = 2 },
	{ x = 11.7, z = 179.7, w = 38.4, h = 32.8, d = 49.5, rot = 5.303, tint = 7 },
	{ x = -773.8, z = 713.1, w = 50.1, h = 14.4, d = 24.6, rot = 5.916, tint = 5 },
	{ x = -843.4, z = 14.8, w = 52.6, h = 53.0, d = 52.7, rot = 4.929, tint = 8 },
	{ x = 380.6, z = 1309.9, w = 65.6, h = 34.3, d = 41.8, rot = 1.871, tint = 7 },
	{ x = 850.5, z = 1181.8, w = 61.7, h = 19.7, d = 14.9, rot = 1.165, tint = 1 },
	{ x = 110.5, z = -1176.5, w = 21.7, h = 39.2, d = 25.1, rot = 2.459, tint = 5 },
	{ x = -1228.6, z = 251.1, w = 26.0, h = 23.6, d = 44.6, rot = 1.267, tint = 3 },
	{ x = -361.1, z = -109.9, w = 46.6, h = 25.2, d = 62.9, rot = 0.632, tint = 6 },
	{ x = -159.9, z = -795.6, w = 50.4, h = 16.1, d = 14.8, rot = 1.403, tint = 5 },
	{ x = -237.0, z = -321.5, w = 42.2, h = 37.0, d = 47.1, rot = 5.488, tint = 6 },
	{ x = -136.8, z = 301.3, w = 26.0, h = 63.9, d = 27.2, rot = 4.801, tint = 0 },
	{ x = -388.6, z = 247.8, w = 49.0, h = 25.8, d = 28.5, rot = 3.765, tint = 6 },
	{ x = 221.0, z = 623.3, w = 22.9, h = 25.6, d = 32.2, rot = 5.157, tint = 9 },
	{ x = -1258.9, z = -559.8, w = 23.4, h = 8.2, d = 53.0, rot = 4.421, tint = 7 },
	{ x = -735.1, z = 243.3, w = 61.2, h = 37.0, d = 41.1, rot = 5.46, tint = 2 },
	{ x = 1347.8, z = 89.1, w = 44.3, h = 52.1, d = 53.6, rot = 0.126, tint = 0 },
	{ x = 529.3, z = 216.9, w = 39.1, h = 43.2, d = 61.1, rot = 5.903, tint = 5 },
	{ x = 542.5, z = 893.2, w = 63.8, h = 14.5, d = 48.9, rot = 4.942, tint = 0 },
	{ x = 246.5, z = -62.5, w = 48.2, h = 33.3, d = 15.0, rot = 5.621, tint = 6 },
	{ x = -470.7, z = -132.5, w = 62.3, h = 15.3, d = 66.5, rot = 0.484, tint = 5 },
	{ x = 710.6, z = 603.4, w = 21.8, h = 30.9, d = 66.2, rot = 0.739, tint = 1 },
	{ x = 1100.2, z = -591.4, w = 22.4, h = 26.0, d = 27.3, rot = 1.627, tint = 5 },
	{ x = 8.1, z = -945.9, w = 54.4, h = 64.0, d = 33.4, rot = 3.156, tint = 0 },
	{ x = 472.3, z = -521.8, w = 23.5, h = 18.6, d = 27.3, rot = 0.063, tint = 7 },
	{ x = 58.0, z = 952.9, w = 66.3, h = 38.2, d = 65.6, rot = 1.266, tint = 6 },
	{ x = 1265.5, z = 231.6, w = 54.2, h = 26.2, d = 37.8, rot = 0.188, tint = 5 },
	{ x = -205.3, z = 913.1, w = 24.2, h = 60.4, d = 59.2, rot = 4.426, tint = 0 },
	{ x = 614.0, z = -51.8, w = 28.8, h = 51.3, d = 28.9, rot = 3.886, tint = 3 },
	{ x = 209.7, z = 5.2, w = 42.2, h = 57.4, d = 24.8, rot = 5.377, tint = 8 },
	{ x = 976.8, z = -397.2, w = 42.3, h = 43.5, d = 28.1, rot = 2.056, tint = 7 },
	{ x = 271.3, z = 370.7, w = 58.8, h = 33.4, d = 38.1, rot = 4.143, tint = 0 },
	{ x = -135.6, z = 340.2, w = 14.8, h = 62.5, d = 50.6, rot = 2.919, tint = 9 },
	{ x = -197.2, z = 500.8, w = 64.7, h = 9.1, d = 56.5, rot = 3.368, tint = 7 },
	{ x = 776.0, z = -358.0, w = 31.8, h = 23.5, d = 10.0, rot = 2.922, tint = 0 },
	{ x = -393.5, z = 545.1, w = 60.6, h = 60.9, d = 40.8, rot = 1.698, tint = 8 },
	{ x = -172.2, z = -0.1, w = 56.8, h = 48.0, d = 13.3, rot = 5.153, tint = 4 },
	{ x = 484.0, z = 385.0, w = 19.8, h = 39.6, d = 62.5, rot = 2.646, tint = 6 },
	{ x = 275.3, z = -723.5, w = 51.1, h = 11.9, d = 42.9, rot = 2.815, tint = 3 },
	{ x = 183.8, z = 73.2, w = 55.2, h = 61.8, d = 11.8, rot = 0.782, tint = 0 },
	{ x = -1101.9, z = -353.5, w = 36.3, h = 24.5, d = 33.3, rot = 5.709, tint = 0 },
	{ x = -630.0, z = -644.0, w = 40.2, h = 21.1, d = 32.1, rot = 0.57, tint = 9 },
	{ x = 395.0, z = -35.3, w = 25.5, h = 42.0, d = 66.6, rot = 0.514, tint = 8 },
	{ x = 281.2, z = 1140.0, w = 24.5, h = 24.3, d = 39.1, rot = 4.768, tint = 0 },
	{ x = 142.5, z = 568.2, w = 22.3, h = 49.9, d = 52.8, rot = 1.318, tint = 4 },
	{ x = 23.7, z = -750.0, w = 13.6, h = 45.4, d = 20.2, rot = 4.153, tint = 1 },
	{ x = 586.7, z = -427.9, w = 64.9, h = 49.7, d = 37.2, rot = 2.339, tint = 9 },
	{ x = 164.0, z = 1037.6, w = 29.6, h = 60.6, d = 55.9, rot = 6.201, tint = 6 },
	{ x = 972.5, z = -353.0, w = 68.0, h = 60.8, d = 67.8, rot = 2.424, tint = 9 },
	{ x = -359.4, z = -411.1, w = 62.9, h = 30.3, d = 67.0, rot = 4.347, tint = 3 },
	{ x = 450.9, z = 277.1, w = 68.2, h = 28.3, d = 55.6, rot = 3.639, tint = 7 },
	{ x = 322.7, z = -299.5, w = 66.6, h = 47.2, d = 15.0, rot = 4.529, tint = 5 },
	{ x = 43.1, z = 674.0, w = 24.0, h = 13.5, d = 59.5, rot = 5.221, tint = 5 },
	{ x = -171.7, z = 313.4, w = 35.7, h = 15.3, d = 10.4, rot = 2.423, tint = 7 },
	{ x = -911.9, z = -141.0, w = 54.4, h = 57.7, d = 14.3, rot = 3.517, tint = 1 },
	{ x = -314.0, z = 278.5, w = 28.4, h = 42.8, d = 21.9, rot = 0.08, tint = 6 },
	{ x = -1199.0, z = 168.5, w = 68.3, h = 58.0, d = 59.9, rot = 1.148, tint = 8 },
	{ x = -693.5, z = 719.2, w = 53.2, h = 9.2, d = 30.9, rot = 5.916, tint = 8 },
	{ x = 640.8, z = -684.3, w = 65.7, h = 49.5, d = 59.2, rot = 0.796, tint = 4 },
	{ x = -1134.0, z = -131.5, w = 32.4, h = 48.1, d = 28.9, rot = 1.305, tint = 7 },
	{ x = -110.9, z = 540.8, w = 59.1, h = 24.0, d = 65.1, rot = 5.628, tint = 5 },
	{ x = -819.9, z = -1109.5, w = 14.7, h = 12.1, d = 46.3, rot = 5.066, tint = 0 },
	{ x = -617.9, z = 119.2, w = 58.0, h = 41.6, d = 62.4, rot = 1.29, tint = 7 },
	{ x = 406.4, z = -127.6, w = 49.7, h = 23.2, d = 28.7, rot = 2.73, tint = 5 },
	{ x = 952.0, z = 234.0, w = 23.1, h = 27.7, d = 16.3, rot = 3.233, tint = 6 },
	{ x = 519.0, z = -1053.8, w = 45.8, h = 24.6, d = 31.5, rot = 0.09, tint = 7 },
	{ x = -420.2, z = -649.3, w = 41.5, h = 31.3, d = 11.3, rot = 2.976, tint = 0 },
	{ x = -28.6, z = -1222.7, w = 65.0, h = 51.8, d = 52.7, rot = 3.038, tint = 1 },
	{ x = -153.7, z = -847.4, w = 26.6, h = 31.3, d = 63.7, rot = 1.971, tint = 5 },
	{ x = 490.8, z = 247.5, w = 25.5, h = 50.5, d = 22.6, rot = 3.956, tint = 7 },
	{ x = -321.1, z = 154.2, w = 28.5, h = 39.0, d = 23.0, rot = 3.011, tint = 3 },
	{ x = -280.3, z = -128.0, w = 46.2, h = 42.8, d = 48.4, rot = 5.762, tint = 6 },
	{ x = -1009.3, z = 497.0, w = 32.5, h = 45.5, d = 61.5, rot = 1.256, tint = 4 },
	{ x = -193.3, z = -172.5, w = 31.0, h = 25.5, d = 11.5, rot = 3.511, tint = 9 },
	{ x = -927.3, z = -520.4, w = 17.7, h = 30.5, d = 18.5, rot = 1.711, tint = 5 },
	{ x = 173.4, z = -549.6, w = 33.9, h = 45.7, d = 45.4, rot = 3.728, tint = 4 },
	{ x = -659.7, z = 407.7, w = 37.6, h = 39.3, d = 16.6, rot = 4.814, tint = 9 },
	{ x = -648.1, z = -21.0, w = 44.9, h = 60.2, d = 29.8, rot = 2.282, tint = 5 },
	{ x = 888.6, z = 1108.4, w = 43.5, h = 42.6, d = 35.8, rot = 4.182, tint = 3 },
	{ x = -322.9, z = -62.9, w = 43.9, h = 55.1, d = 31.8, rot = 3.59, tint = 2 },
	{ x = -33.1, z = -148.6, w = 62.9, h = 19.0, d = 42.7, rot = 0.282, tint = 1 },
	{ x = 765.1, z = -231.0, w = 28.0, h = 58.8, d = 30.8, rot = 6.115, tint = 1 },
	{ x = 601.7, z = -880.2, w = 56.6, h = 21.0, d = 33.5, rot = 2.559, tint = 1 },
	{ x = -1225.4, z = 338.6, w = 59.7, h = 24.0, d = 31.5, rot = 2.074, tint = 7 },
	{ x = -337.4, z = 1052.6, w = 26.5, h = 11.9, d = 25.9, rot = 5.626, tint = 4 },
	{ x = 553.7, z = 379.6, w = 52.4, h = 50.4, d = 64.3, rot = 0.564, tint = 5 },
	{ x = -148.4, z = 88.1, w = 56.6, h = 61.7, d = 33.9, rot = 1.5, tint = 0 },
	{ x = 42.5, z = -1128.4, w = 38.5, h = 34.3, d = 18.8, rot = 1.845, tint = 8 },
	{ x = -158.8, z = 384.0, w = 57.8, h = 16.5, d = 22.6, rot = 4.131, tint = 8 },
	{ x = 215.4, z = 81.6, w = 35.6, h = 25.6, d = 13.2, rot = 3.824, tint = 5 },
	{ x = -246.1, z = -47.2, w = 69.4, h = 8.5, d = 43.3, rot = 5.033, tint = 8 },
	{ x = -642.5, z = -520.0, w = 30.8, h = 17.0, d = 21.2, rot = 3.958, tint = 6 },
	{ x = -765.8, z = -462.6, w = 70.0, h = 38.8, d = 11.3, rot = 0.16, tint = 8 },
	{ x = -1149.7, z = -8.5, w = 46.7, h = 58.0, d = 17.5, rot = 5.411, tint = 5 },
	{ x = -91.9, z = 320.5, w = 11.8, h = 18.3, d = 44.7, rot = 3.966, tint = 3 },
	{ x = -26.8, z = 410.8, w = 17.3, h = 48.7, d = 45.5, rot = 2.946, tint = 0 },
	{ x = 1405.7, z = 390.5, w = 16.5, h = 17.3, d = 28.1, rot = 4.137, tint = 5 },
	{ x = -1152.8, z = -806.4, w = 34.6, h = 49.6, d = 61.1, rot = 4.571, tint = 1 },
	{ x = 133.7, z = -182.8, w = 35.9, h = 55.8, d = 19.0, rot = 2.743, tint = 6 },
	{ x = -920.5, z = 168.1, w = 34.3, h = 50.1, d = 41.7, rot = 1.691, tint = 6 },
	{ x = -220.4, z = -109.0, w = 49.4, h = 24.9, d = 55.8, rot = 2.671, tint = 3 },
	{ x = -666.3, z = 1276.1, w = 54.3, h = 52.4, d = 29.9, rot = 4.635, tint = 8 },
	{ x = 328.7, z = 357.3, w = 64.8, h = 17.3, d = 23.1, rot = 3.845, tint = 9 },
	{ x = -256.9, z = 425.5, w = 12.0, h = 9.1, d = 36.3, rot = 4.512, tint = 5 },
	{ x = 84.7, z = -208.7, w = 46.0, h = 61.8, d = 68.3, rot = 2.409, tint = 4 },
	{ x = -146.4, z = 736.5, w = 41.9, h = 19.1, d = 14.6, rot = 3.714, tint = 1 },
	{ x = -400.8, z = -270.3, w = 24.1, h = 47.6, d = 24.6, rot = 6.052, tint = 5 },
	{ x = 219.8, z = -81.0, w = 31.1, h = 52.5, d = 14.6, rot = 5.766, tint = 6 },
	{ x = -102.0, z = 1102.6, w = 22.4, h = 47.0, d = 57.1, rot = 2.939, tint = 6 },
	{ x = 84.0, z = -924.9, w = 68.1, h = 22.2, d = 18.5, rot = 2.734, tint = 3 },
	{ x = -96.0, z = 739.2, w = 27.1, h = 50.6, d = 68.5, rot = 0.533, tint = 9 },
	{ x = -302.2, z = -62.3, w = 28.0, h = 60.6, d = 32.6, rot = 4.631, tint = 4 },
	{ x = -475.2, z = 610.7, w = 65.8, h = 62.2, d = 30.7, rot = 1.757, tint = 4 },
	{ x = 66.1, z = 236.2, w = 26.8, h = 18.0, d = 55.2, rot = 2.333, tint = 6 },
	{ x = -37.2, z = -513.4, w = 50.9, h = 43.9, d = 63.5, rot = 2.943, tint = 4 },
	{ x = 12.4, z = 210.9, w = 13.1, h = 20.8, d = 53.4, rot = 2.291, tint = 9 },
	{ x = -508.3, z = 166.0, w = 11.7, h = 11.0, d = 16.3, rot = 4.422, tint = 0 },
	{ x = 1012.1, z = -317.7, w = 25.8, h = 8.1, d = 15.6, rot = 0.276, tint = 4 },
	{ x = -285.4, z = 707.8, w = 46.6, h = 56.6, d = 16.8, rot = 3.293, tint = 6 },
	{ x = -2.4, z = -207.3, w = 53.2, h = 48.1, d = 69.6, rot = 2.22, tint = 2 },
	{ x = -1117.7, z = -557.1, w = 65.7, h = 33.3, d = 51.7, rot = 0.872, tint = 9 },
	{ x = -275.9, z = 317.0, w = 69.2, h = 36.9, d = 62.6, rot = 3.314, tint = 0 },
	{ x = 25.8, z = -205.6, w = 40.0, h = 59.6, d = 21.3, rot = 2.935, tint = 8 },
	{ x = 140.2, z = -750.8, w = 54.0, h = 13.7, d = 10.3, rot = 2.869, tint = 9 },
	{ x = -22.6, z = 363.3, w = 50.4, h = 8.1, d = 45.7, rot = 2.78, tint = 0 },
	{ x = 493.6, z = -545.3, w = 18.0, h = 37.2, d = 22.4, rot = 4.884, tint = 1 },
	{ x = -1346.4, z = 557.5, w = 64.9, h = 53.8, d = 22.5, rot = 0.887, tint = 1 },
	{ x = 65.1, z = 835.4, w = 43.0, h = 30.7, d = 60.1, rot = 1.496, tint = 9 },
	{ x = -964.2, z = 0.6, w = 17.5, h = 15.0, d = 30.2, rot = 3.86, tint = 8 },
	{ x = 530.6, z = -1155.2, w = 21.6, h = 44.4, d = 50.6, rot = 4.214, tint = 9 },
	{ x = -19.7, z = -219.8, w = 51.3, h = 17.4, d = 48.7, rot = 0.456, tint = 8 },
	{ x = 227.8, z = 61.1, w = 45.8, h = 49.5, d = 20.8, rot = 0.829, tint = 6 },
	{ x = 269.7, z = 1018.6, w = 29.2, h = 54.4, d = 16.7, rot = 4.495, tint = 3 },
	{ x = 403.2, z = 721.1, w = 13.6, h = 32.8, d = 57.8, rot = 1.281, tint = 7 },
	{ x = 674.8, z = 532.5, w = 52.5, h = 18.2, d = 47.4, rot = 1.768, tint = 4 },
	{ x = -637.5, z = -116.3, w = 40.8, h = 13.8, d = 61.5, rot = 1.772, tint = 6 },
	{ x = -181.1, z = -252.9, w = 65.7, h = 47.9, d = 49.2, rot = 4.972, tint = 0 },
	{ x = 1257.3, z = -557.2, w = 60.3, h = 21.9, d = 55.7, rot = 5.083, tint = 8 },
	{ x = -685.1, z = 955.2, w = 17.1, h = 50.4, d = 50.3, rot = 4.959, tint = 0 },
	{ x = 599.8, z = 1245.6, w = 52.1, h = 39.2, d = 53.5, rot = 4.281, tint = 0 },
	{ x = 172.5, z = 83.1, w = 48.7, h = 12.7, d = 45.6, rot = 6.142, tint = 9 },
	{ x = 1011.6, z = 217.7, w = 41.4, h = 62.1, d = 38.0, rot = 0.488, tint = 1 },
	{ x = -243.8, z = -1251.5, w = 37.7, h = 27.3, d = 33.9, rot = 3.81, tint = 3 },
	{ x = 291.2, z = -344.6, w = 12.6, h = 37.4, d = 20.9, rot = 1.905, tint = 9 },
	{ x = 206.1, z = -775.9, w = 61.2, h = 15.1, d = 37.7, rot = 1.722, tint = 1 },
	{ x = -898.1, z = 944.6, w = 16.4, h = 23.1, d = 57.1, rot = 3.286, tint = 7 },
	{ x = 434.0, z = 70.0, w = 26.4, h = 44.5, d = 32.0, rot = 0.66, tint = 9 },
	{ x = -13.3, z = -224.5, w = 26.2, h = 47.3, d = 37.4, rot = 1.343, tint = 5 },
	{ x = -397.8, z = -281.3, w = 37.0, h = 42.1, d = 38.3, rot = 5.812, tint = 0 },
	{ x = -90.5, z = 1125.9, w = 61.3, h = 23.7, d = 63.9, rot = 5.555, tint = 6 },
	{ x = -741.6, z = 176.5, w = 23.3, h = 44.0, d = 61.4, rot = 0.245, tint = 0 },
	{ x = 668.3, z = -117.6, w = 69.8, h = 13.3, d = 31.9, rot = 5.416, tint = 8 },
	{ x = 324.5, z = 1155.3, w = 57.7, h = 21.6, d = 59.3, rot = 0.678, tint = 5 },
	{ x = -48.5, z = 331.9, w = 44.6, h = 44.1, d = 46.0, rot = 0.305, tint = 8 },
	{ x = -210.0, z = 100.8, w = 65.8, h = 58.6, d = 13.0, rot = 1.74, tint = 0 },
	{ x = -1082.1, z = 326.0, w = 32.1, h = 14.1, d = 56.3, rot = 5.638, tint = 4 },
	{ x = -387.9, z = 1313.4, w = 42.2, h = 28.0, d = 38.4, rot = 2.344, tint = 3 },
	{ x = -562.4, z = 540.6, w = 40.6, h = 19.8, d = 66.0, rot = 6.093, tint = 6 },
	{ x = 283.1, z = 161.4, w = 39.0, h = 33.2, d = 38.4, rot = 1.377, tint = 7 },
	{ x = -446.7, z = -638.6, w = 60.4, h = 9.0, d = 68.3, rot = 5.195, tint = 2 },
	{ x = 144.9, z = 295.5, w = 10.3, h = 46.4, d = 67.7, rot = 0.316, tint = 5 },
	{ x = -1298.7, z = 140.3, w = 58.9, h = 38.3, d = 28.8, rot = 0.345, tint = 3 },
	{ x = -379.0, z = -305.5, w = 18.3, h = 29.8, d = 31.4, rot = 4.554, tint = 6 },
	{ x = 931.5, z = 472.0, w = 11.9, h = 51.5, d = 14.0, rot = 5.718, tint = 0 },
	{ x = -385.2, z = 542.7, w = 35.3, h = 29.1, d = 42.4, rot = 3.442, tint = 5 },
	{ x = -502.8, z = -1143.1, w = 25.4, h = 34.6, d = 46.5, rot = 2.963, tint = 2 },
	{ x = 93.5, z = 494.9, w = 67.7, h = 16.0, d = 50.5, rot = 3.524, tint = 4 },
	{ x = 609.9, z = 1174.9, w = 28.7, h = 51.1, d = 50.4, rot = 4.301, tint = 3 },
	{ x = -959.0, z = -793.8, w = 26.1, h = 26.3, d = 66.7, rot = 2.553, tint = 9 },
	{ x = 972.8, z = -65.5, w = 67.6, h = 21.5, d = 43.0, rot = 3.335, tint = 6 },
	{ x = 345.4, z = 1229.9, w = 36.0, h = 12.0, d = 56.2, rot = 2.057, tint = 2 },
	{ x = 1236.3, z = -504.1, w = 55.2, h = 24.1, d = 36.8, rot = 5.319, tint = 8 },
	{ x = 1019.6, z = -349.4, w = 67.1, h = 44.6, d = 16.2, rot = 5.687, tint = 3 },
	{ x = -1171.2, z = -240.3, w = 43.7, h = 16.7, d = 12.9, rot = 4.847, tint = 5 },
	{ x = 348.8, z = 415.1, w = 46.6, h = 18.7, d = 24.3, rot = 1.381, tint = 3 },
	{ x = -223.7, z = 288.1, w = 54.3, h = 50.8, d = 29.5, rot = 0.408, tint = 1 },
	{ x = -1031.6, z = -538.9, w = 25.6, h = 62.3, d = 12.5, rot = 6.081, tint = 7 },
	{ x = 724.7, z = -1210.1, w = 58.5, h = 25.8, d = 30.0, rot = 2.876, tint = 5 },
	{ x = -304.1, z = -1203.9, w = 13.6, h = 37.3, d = 17.5, rot = 3.7, tint = 5 },
	{ x = -92.7, z = 1197.7, w = 69.0, h = 25.5, d = 54.0, rot = 3.576, tint = 6 },
	{ x = -425.2, z = -861.6, w = 30.7, h = 45.7, d = 61.9, rot = 1.822, tint = 0 },
	{ x = -1302.5, z = -366.7, w = 24.0, h = 52.9, d = 68.8, rot = 5.382, tint = 7 },
	{ x = -556.0, z = -1019.3, w = 60.9, h = 10.5, d = 26.5, rot = 5.129, tint = 2 },
	{ x = -547.3, z = 1297.3, w = 26.5, h = 45.7, d = 49.9, rot = 5.634, tint = 4 },
	{ x = 422.7, z = 438.7, w = 52.1, h = 35.8, d = 67.1, rot = 0.107, tint = 2 },
	{ x = 646.3, z = -949.6, w = 46.9, h = 36.0, d = 21.2, rot = 2.672, tint = 3 },
	{ x = 381.7, z = 540.5, w = 26.2, h = 36.8, d = 64.3, rot = 0.885, tint = 4 },
	{ x = -34.5, z = 1318.0, w = 14.0, h = 15.9, d = 19.9, rot = 4.158, tint = 7 },
	{ x = 899.6, z = -47.9, w = 48.5, h = 19.3, d = 33.0, rot = 6.058, tint = 1 },
	{ x = 113.7, z = 196.8, w = 57.1, h = 37.3, d = 52.1, rot = 1.505, tint = 4 },
	{ x = -695.1, z = -745.5, w = 63.9, h = 16.0, d = 51.2, rot = 4.5, tint = 1 },
	{ x = -29.0, z = -552.6, w = 61.1, h = 40.3, d = 43.7, rot = 0.499, tint = 7 },
	{ x = 764.9, z = 668.1, w = 41.6, h = 52.7, d = 61.6, rot = 1.504, tint = 2 },
	{ x = -346.7, z = 1209.4, w = 69.0, h = 8.1, d = 46.3, rot = 4.259, tint = 5 },
	{ x = -67.1, z = 1095.5, w = 15.2, h = 49.7, d = 34.6, rot = 4.407, tint = 9 },
	{ x = 372.3, z = 276.6, w = 55.4, h = 23.9, d = 38.5, rot = 5.005, tint = 4 },
	{ x = -347.1, z = 1145.7, w = 51.4, h = 31.8, d = 20.4, rot = 4.403, tint = 6 },
	{ x = 983.4, z = 87.8, w = 55.4, h = 34.1, d = 34.9, rot = 0.145, tint = 4 },
	{ x = 1018.6, z = 663.0, w = 50.2, h = 25.8, d = 49.0, rot = 4.779, tint = 1 },
	{ x = 40.1, z = 330.2, w = 35.1, h = 51.5, d = 34.8, rot = 0.248, tint = 0 },
	{ x = -1199.9, z = 75.2, w = 39.3, h = 21.9, d = 44.4, rot = 1.196, tint = 1 },
	{ x = -199.8, z = -72.6, w = 50.8, h = 17.2, d = 26.8, rot = 5.229, tint = 4 },
	{ x = -177.1, z = -144.8, w = 33.7, h = 41.1, d = 26.0, rot = 4.571, tint = 5 },
	{ x = -345.5, z = 376.7, w = 30.5, h = 40.2, d = 34.1, rot = 2.948, tint = 8 },
	{ x = -126.0, z = 765.4, w = 29.6, h = 23.9, d = 33.9, rot = 4.959, tint = 8 },
	{ x = -511.8, z = 392.8, w = 16.6, h = 54.8, d = 57.9, rot = 0.386, tint = 6 },
	{ x = 97.2, z = -260.8, w = 23.1, h = 38.3, d = 43.1, rot = 2.789, tint = 7 },
	{ x = -356.6, z = -699.6, w = 28.4, h = 36.6, d = 39.9, rot = 5.469, tint = 8 },
	{ x = -180.8, z = 657.9, w = 11.8, h = 17.5, d = 39.3, rot = 4.737, tint = 0 },
	{ x = -220.7, z = 370.5, w = 39.7, h = 8.6, d = 35.0, rot = 3.342, tint = 4 },
	{ x = 477.3, z = -376.8, w = 59.4, h = 26.9, d = 48.2, rot = 0.47, tint = 8 },
	{ x = 215.4, z = -3.3, w = 13.5, h = 37.0, d = 35.9, rot = 3.912, tint = 6 },
	{ x = -1058.9, z = -47.1, w = 38.2, h = 19.0, d = 48.5, rot = 3.506, tint = 4 },
	{ x = -740.2, z = -85.8, w = 61.7, h = 53.7, d = 54.0, rot = 2.631, tint = 8 },
	{ x = 1343.3, z = 138.9, w = 11.7, h = 44.8, d = 55.1, rot = 5.04, tint = 1 },
	{ x = -31.1, z = -168.8, w = 52.3, h = 19.8, d = 10.4, rot = 4.107, tint = 9 },
	{ x = -1074.3, z = -926.0, w = 48.4, h = 10.2, d = 40.6, rot = 3.299, tint = 3 },
	{ x = 120.7, z = 475.2, w = 42.5, h = 46.9, d = 41.4, rot = 1.669, tint = 3 },
	{ x = 1122.0, z = 60.6, w = 11.1, h = 53.4, d = 23.3, rot = 0.545, tint = 2 },
	{ x = 175.0, z = -293.5, w = 25.9, h = 10.6, d = 19.6, rot = 0.982, tint = 0 },
	{ x = 743.2, z = -224.4, w = 65.5, h = 26.9, d = 34.0, rot = 1.133, tint = 8 },
	{ x = -500.5, z = -418.5, w = 46.9, h = 34.1, d = 27.6, rot = 1.171, tint = 8 },
	{ x = 813.3, z = 516.7, w = 24.8, h = 58.7, d = 68.3, rot = 5.489, tint = 8 },
	{ x = -650.5, z = -1301.8, w = 66.3, h = 59.0, d = 14.3, rot = 0.375, tint = 9 },
	{ x = -291.9, z = -335.9, w = 13.8, h = 51.8, d = 10.3, rot = 2.319, tint = 8 },
	{ x = -886.2, z = 758.0, w = 11.5, h = 11.6, d = 67.3, rot = 0.156, tint = 5 },
	{ x = 998.2, z = -480.0, w = 61.8, h = 12.7, d = 36.8, rot = 5.033, tint = 6 },
	{ x = -1220.8, z = 509.8, w = 67.3, h = 60.6, d = 66.0, rot = 5.799, tint = 4 },
	{ x = -876.4, z = 241.2, w = 33.9, h = 49.8, d = 34.7, rot = 4.59, tint = 2 },
	{ x = 692.5, z = -1182.9, w = 39.0, h = 22.5, d = 35.3, rot = 4.531, tint = 7 },
	{ x = -157.5, z = -0.5, w = 18.2, h = 49.4, d = 47.3, rot = 0.581, tint = 0 },
	{ x = -1115.6, z = 436.0, w = 38.8, h = 20.7, d = 41.0, rot = 5.798, tint = 3 },
	{ x = 851.9, z = 870.2, w = 46.4, h = 21.1, d = 34.4, rot = 1.736, tint = 4 },
	{ x = -91.9, z = -240.3, w = 28.8, h = 53.3, d = 63.6, rot = 5.391, tint = 5 },
	{ x = 589.5, z = 532.9, w = 60.5, h = 8.9, d = 66.0, rot = 2.285, tint = 0 },
	{ x = 1258.4, z = -246.2, w = 69.3, h = 42.1, d = 15.4, rot = 3.333, tint = 5 },
	{ x = 1093.9, z = -277.2, w = 42.1, h = 45.7, d = 14.7, rot = 2.428, tint = 1 },
	{ x = -323.6, z = 1220.3, w = 59.9, h = 46.9, d = 21.7, rot = 1.964, tint = 7 },
	{ x = -1131.8, z = 590.1, w = 50.2, h = 21.5, d = 60.8, rot = 2.676, tint = 0 },
	{ x = 886.5, z = 75.5, w = 42.3, h = 50.7, d = 26.8, rot = 1.14, tint = 8 },
	{ x = -1401.2, z = 3.6, w = 55.6, h = 27.4, d = 56.7, rot = 3.389, tint = 3 },
	{ x = 1266.7, z = -250.4, w = 19.7, h = 38.9, d = 63.7, rot = 3.376, tint = 6 },
	{ x = -42.0, z = 1129.5, w = 45.8, h = 14.7, d = 66.1, rot = 2.508, tint = 9 },
	{ x = 1329.6, z = -76.1, w = 23.4, h = 58.2, d = 51.1, rot = 2.104, tint = 9 },
	{ x = -724.9, z = 853.3, w = 16.4, h = 58.3, d = 55.0, rot = 4.51, tint = 1 },
	{ x = -175.1, z = -1447.0, w = 10.1, h = 59.6, d = 17.1, rot = 4.205, tint = 7 },
	{ x = -379.1, z = 971.0, w = 10.4, h = 31.4, d = 26.6, rot = 2.808, tint = 3 },
	{ x = -847.6, z = -329.2, w = 10.3, h = 37.0, d = 35.7, rot = 0.137, tint = 9 },
	{ x = 59.7, z = -610.0, w = 15.3, h = 35.1, d = 39.1, rot = 3.598, tint = 7 },
	{ x = -1343.4, z = -247.8, w = 64.4, h = 8.6, d = 61.8, rot = 2.182, tint = 8 },
	{ x = -688.5, z = -541.5, w = 37.5, h = 23.4, d = 52.8, rot = 0.86, tint = 3 },
	{ x = 226.0, z = 254.2, w = 15.3, h = 42.0, d = 43.2, rot = 5.6, tint = 5 },
	{ x = -427.9, z = -457.2, w = 45.6, h = 10.0, d = 48.0, rot = 1.562, tint = 7 },
	{ x = 1070.8, z = -464.3, w = 22.3, h = 9.0, d = 43.5, rot = 0.611, tint = 6 },
	{ x = 1388.9, z = 275.8, w = 66.1, h = 33.3, d = 21.2, rot = 5.844, tint = 6 },
	{ x = 217.4, z = 463.2, w = 47.4, h = 21.4, d = 41.0, rot = 2.48, tint = 7 },
	{ x = -832.9, z = 702.4, w = 38.4, h = 62.9, d = 22.2, rot = 3.184, tint = 1 },
	{ x = 40.9, z = -417.6, w = 65.6, h = 18.0, d = 36.8, rot = 4.554, tint = 2 },
	{ x = -964.8, z = 111.0, w = 46.9, h = 17.0, d = 54.9, rot = 5.745, tint = 4 },
	{ x = 204.9, z = -1264.9, w = 50.8, h = 45.6, d = 61.7, rot = 4.193, tint = 2 },
	{ x = -80.2, z = -162.1, w = 56.4, h = 45.5, d = 16.9, rot = 0.809, tint = 3 },
	{ x = -155.3, z = 212.5, w = 26.8, h = 45.9, d = 53.7, rot = 1.906, tint = 1 },
	{ x = 825.5, z = 924.7, w = 52.4, h = 36.6, d = 57.9, rot = 1.914, tint = 5 },
	{ x = -243.8, z = -804.2, w = 42.4, h = 55.8, d = 58.7, rot = 4.789, tint = 1 },
	{ x = -135.7, z = 95.1, w = 51.6, h = 8.3, d = 68.2, rot = 6.269, tint = 9 },
	{ x = -1148.5, z = 821.0, w = 26.7, h = 14.5, d = 18.3, rot = 4.426, tint = 6 },
	{ x = -167.1, z = 355.6, w = 24.6, h = 24.2, d = 27.0, rot = 2.851, tint = 5 },
	{ x = 116.6, z = -1079.5, w = 55.2, h = 56.4, d = 53.5, rot = 4.298, tint = 7 },
	{ x = 1042.6, z = -124.8, w = 53.7, h = 47.3, d = 32.4, rot = 1.516, tint = 1 },
	{ x = -533.1, z = -493.0, w = 35.9, h = 40.0, d = 26.7, rot = 0.457, tint = 6 },
	{ x = 943.9, z = 981.6, w = 36.7, h = 39.4, d = 13.9, rot = 3.539, tint = 1 },
	{ x = 316.1, z = 218.6, w = 40.2, h = 10.7, d = 56.6, rot = 2.471, tint = 3 },
	{ x = 707.2, z = 248.6, w = 33.3, h = 61.8, d = 45.4, rot = 0.612, tint = 0 },
	{ x = -527.9, z = 941.1, w = 17.1, h = 27.2, d = 56.6, rot = 0.645, tint = 2 },
	{ x = 403.0, z = 211.3, w = 26.5, h = 53.9, d = 60.4, rot = 2.52, tint = 9 },
	{ x = -991.0, z = -830.3, w = 25.1, h = 41.4, d = 33.1, rot = 1.665, tint = 7 },
	{ x = -187.2, z = 385.4, w = 25.3, h = 61.6, d = 65.7, rot = 5.162, tint = 8 },
	{ x = 1291.5, z = -40.3, w = 26.6, h = 51.9, d = 44.0, rot = 0.079, tint = 3 },
	{ x = 667.9, z = 614.8, w = 26.4, h = 46.7, d = 33.1, rot = 5.516, tint = 4 },
	{ x = -311.8, z = -959.0, w = 53.6, h = 42.8, d = 42.8, rot = 4.656, tint = 2 },
	{ x = -241.3, z = 4.7, w = 59.6, h = 17.8, d = 69.6, rot = 4.448, tint = 9 },
	{ x = -709.2, z = -328.2, w = 18.0, h = 54.7, d = 13.6, rot = 1.622, tint = 6 },
	{ x = 107.7, z = -166.4, w = 47.0, h = 22.5, d = 18.7, rot = 1.444, tint = 2 },
	{ x = 186.4, z = -916.5, w = 62.9, h = 44.0, d = 45.1, rot = 1.659, tint = 6 },
	{ x = 123.5, z = -253.9, w = 24.5, h = 50.2, d = 31.1, rot = 4.825, tint = 6 },
	{ x = -1239.9, z = 754.4, w = 45.4, h = 61.4, d = 16.9, rot = 1.092, tint = 2 },
	{ x = 380.7, z = -678.1, w = 33.5, h = 15.1, d = 31.1, rot = 1.362, tint = 4 },
	{ x = -216.3, z = -401.2, w = 59.2, h = 17.3, d = 15.8, rot = 2.447, tint = 8 },
	{ x = -25.1, z = 1457.5, w = 19.4, h = 60.2, d = 27.5, rot = 6.105, tint = 7 },
	{ x = 425.1, z = 631.1, w = 53.6, h = 8.0, d = 52.7, rot = 6.243, tint = 1 },
	{ x = -414.5, z = 505.1, w = 43.5, h = 21.3, d = 46.6, rot = 1.254, tint = 8 },
	{ x = 478.5, z = 168.2, w = 41.8, h = 20.6, d = 46.2, rot = 3.327, tint = 6 },
	{ x = 688.4, z = 975.0, w = 52.0, h = 40.6, d = 51.7, rot = 4.864, tint = 2 },
	{ x = 659.1, z = 72.8, w = 62.7, h = 53.1, d = 17.5, rot = 5.651, tint = 3 },
	{ x = -377.1, z = 1249.1, w = 39.4, h = 34.7, d = 50.8, rot = 0.432, tint = 4 },
	{ x = -6.9, z = 959.4, w = 14.1, h = 41.1, d = 20.8, rot = 6.181, tint = 0 },
	{ x = -1241.6, z = -521.1, w = 62.4, h = 16.8, d = 69.3, rot = 4.726, tint = 0 },
	{ x = -72.0, z = 731.0, w = 41.5, h = 38.2, d = 53.1, rot = 0.273, tint = 9 },
	{ x = -774.1, z = -843.7, w = 34.6, h = 42.9, d = 25.7, rot = 0.994, tint = 2 },
	{ x = 1179.9, z = 708.9, w = 59.0, h = 10.7, d = 56.3, rot = 1.935, tint = 3 },
	{ x = 259.7, z = 9.6, w = 68.9, h = 39.6, d = 10.8, rot = 0.156, tint = 6 },
	{ x = -257.5, z = -1160.2, w = 15.9, h = 38.9, d = 22.2, rot = 5.695, tint = 3 },
	{ x = -528.7, z = -1019.6, w = 63.1, h = 61.8, d = 16.8, rot = 3.075, tint = 0 },
	{ x = -166.1, z = -995.0, w = 29.2, h = 48.2, d = 25.1, rot = 1.988, tint = 5 },
	{ x = 505.4, z = -634.5, w = 63.3, h = 53.9, d = 15.7, rot = 4.156, tint = 2 },
	{ x = -42.1, z = 1101.9, w = 20.1, h = 62.3, d = 16.8, rot = 4.39, tint = 2 },
	{ x = -61.9, z = 544.8, w = 19.8, h = 52.0, d = 36.5, rot = 2.267, tint = 9 },
	{ x = 1087.8, z = -347.5, w = 64.6, h = 35.0, d = 47.6, rot = 6.147, tint = 1 },
	{ x = -130.4, z = -665.9, w = 12.5, h = 16.9, d = 59.9, rot = 0.476, tint = 8 },
	{ x = 77.5, z = 157.2, w = 57.3, h = 62.6, d = 54.2, rot = 2.326, tint = 6 },
	{ x = -1195.6, z = 160.7, w = 35.2, h = 62.0, d = 43.6, rot = 3.387, tint = 7 },
	{ x = -200.6, z = -405.5, w = 57.3, h = 44.1, d = 25.4, rot = 4.541, tint = 7 },
	{ x = -224.2, z = -389.5, w = 46.8, h = 17.1, d = 16.2, rot = 4.968, tint = 6 },
	{ x = 418.8, z = -523.6, w = 35.4, h = 13.7, d = 54.9, rot = 5.575, tint = 5 },
	{ x = -958.7, z = 188.9, w = 27.9, h = 62.7, d = 56.0, rot = 2.204, tint = 3 },
	{ x = 136.3, z = 1418.8, w = 61.9, h = 16.7, d = 55.7, rot = 5.609, tint = 5 },
}

W.BANK.spires = {
	{ x = -59.3, z = -262.3, w = 19.3, h = 117.9, d = 17.7, rot = 6.047, tint = 3 },
	{ x = -872.1, z = -519.7, w = 13.8, h = 126.5, d = 8.9, rot = 6.063, tint = 5 },
	{ x = -506.5, z = -395.1, w = 8.3, h = 167.5, d = 6.2, rot = 4.799, tint = 7 },
	{ x = 229.1, z = 605.3, w = 10.0, h = 171.7, d = 9.1, rot = 3.121, tint = 4 },
	{ x = -1.0, z = 246.2, w = 14.3, h = 158.8, d = 11.9, rot = 1.214, tint = 9 },
	{ x = -1162.7, z = -14.4, w = 8.9, h = 134.8, d = 5.8, rot = 4.18, tint = 8 },
	{ x = -520.9, z = 18.0, w = 8.0, h = 228.0, d = 17.1, rot = 4.884, tint = 7 },
	{ x = -96.4, z = 188.8, w = 9.7, h = 95.3, d = 7.9, rot = 2.035, tint = 7 },
	{ x = 398.4, z = 542.1, w = 15.7, h = 266.5, d = 13.6, rot = 0.387, tint = 8 },
	{ x = 345.6, z = 531.2, w = 19.6, h = 243.0, d = 14.8, rot = 1.346, tint = 5 },
	{ x = -222.0, z = -972.8, w = 5.8, h = 317.9, d = 16.6, rot = 5.422, tint = 4 },
	{ x = 644.5, z = -478.0, w = 11.0, h = 148.2, d = 13.6, rot = 4.086, tint = 6 },
	{ x = 96.7, z = 284.2, w = 14.1, h = 271.7, d = 14.3, rot = 1.745, tint = 8 },
	{ x = -724.5, z = -21.3, w = 13.4, h = 300.1, d = 11.1, rot = 0.079, tint = 1 },
	{ x = 221.3, z = -1374.8, w = 8.4, h = 82.6, d = 11.2, rot = 6.028, tint = 8 },
	{ x = -183.9, z = -684.7, w = 14.1, h = 252.4, d = 15.1, rot = 4.655, tint = 1 },
	{ x = 483.3, z = -637.5, w = 8.8, h = 177.0, d = 19.7, rot = 4.96, tint = 1 },
	{ x = 172.5, z = -35.0, w = 5.8, h = 316.1, d = 18.6, rot = 0.01, tint = 5 },
	{ x = -428.4, z = -890.5, w = 9.0, h = 170.5, d = 17.6, rot = 5.61, tint = 6 },
	{ x = 902.2, z = 111.5, w = 8.0, h = 142.3, d = 14.9, rot = 4.304, tint = 2 },
	{ x = 116.1, z = -1385.2, w = 7.0, h = 170.9, d = 6.6, rot = 1.45, tint = 4 },
	{ x = 344.5, z = 697.5, w = 10.9, h = 284.8, d = 12.0, rot = 2.474, tint = 3 },
	{ x = 189.5, z = -1388.7, w = 15.7, h = 146.2, d = 7.5, rot = 5.548, tint = 6 },
	{ x = 108.6, z = 490.7, w = 7.4, h = 261.6, d = 5.7, rot = 5.703, tint = 3 },
	{ x = -214.3, z = 922.6, w = 9.0, h = 221.4, d = 13.7, rot = 6.276, tint = 1 },
	{ x = -655.9, z = 1048.1, w = 13.5, h = 243.6, d = 19.9, rot = 5.32, tint = 3 },
	{ x = -391.5, z = 1292.1, w = 15.9, h = 179.0, d = 19.7, rot = 4.982, tint = 4 },
	{ x = -416.2, z = 892.9, w = 19.1, h = 287.2, d = 19.0, rot = 2.314, tint = 8 },
	{ x = -755.4, z = 957.0, w = 14.5, h = 117.9, d = 15.6, rot = 5.318, tint = 2 },
	{ x = 1249.9, z = -87.9, w = 16.9, h = 157.7, d = 16.0, rot = 5.525, tint = 8 },
	{ x = 269.5, z = 1111.8, w = 10.1, h = 143.0, d = 16.8, rot = 3.844, tint = 0 },
	{ x = -1231.5, z = -705.8, w = 10.3, h = 235.3, d = 9.7, rot = 1.602, tint = 6 },
	{ x = -481.9, z = 624.6, w = 9.5, h = 302.7, d = 19.3, rot = 1.72, tint = 3 },
	{ x = 1006.5, z = -712.8, w = 18.2, h = 170.7, d = 10.9, rot = 1.26, tint = 4 },
	{ x = 1114.4, z = -301.5, w = 19.2, h = 288.6, d = 7.6, rot = 0.649, tint = 8 },
	{ x = -346.5, z = 198.2, w = 9.4, h = 307.1, d = 6.8, rot = 1.315, tint = 9 },
	{ x = -640.0, z = -478.9, w = 15.2, h = 92.5, d = 17.8, rot = 0.639, tint = 7 },
	{ x = -157.6, z = 23.0, w = 17.0, h = 172.1, d = 19.5, rot = 5.037, tint = 0 },
	{ x = -201.0, z = 1122.4, w = 7.5, h = 112.9, d = 9.7, rot = 4.077, tint = 3 },
	{ x = -1053.8, z = -527.9, w = 18.7, h = 303.2, d = 18.9, rot = 1.398, tint = 6 },
	{ x = 240.5, z = 51.0, w = 13.2, h = 140.8, d = 13.8, rot = 5.432, tint = 3 },
	{ x = -168.2, z = 1304.9, w = 7.9, h = 314.5, d = 13.2, rot = 4.937, tint = 0 },
	{ x = -630.5, z = -873.2, w = 6.5, h = 138.2, d = 15.1, rot = 3.926, tint = 9 },
	{ x = -730.2, z = -650.0, w = 14.3, h = 99.5, d = 18.4, rot = 0.435, tint = 7 },
	{ x = 160.5, z = 1356.0, w = 9.7, h = 104.1, d = 17.9, rot = 4.307, tint = 7 },
	{ x = 272.3, z = -234.1, w = 17.3, h = 193.6, d = 11.3, rot = 3.689, tint = 8 },
	{ x = -509.2, z = -447.0, w = 5.1, h = 271.1, d = 18.5, rot = 0.811, tint = 4 },
	{ x = 210.2, z = 596.5, w = 7.6, h = 150.5, d = 6.5, rot = 3.609, tint = 3 },
	{ x = 90.3, z = -1090.4, w = 13.8, h = 149.0, d = 19.0, rot = 6.227, tint = 0 },
	{ x = 420.6, z = -652.4, w = 13.0, h = 135.3, d = 17.2, rot = 3.738, tint = 8 },
	{ x = 1067.3, z = 719.2, w = 16.8, h = 292.2, d = 19.9, rot = 1.89, tint = 2 },
	{ x = -554.3, z = -926.1, w = 19.2, h = 269.9, d = 12.8, rot = 5.067, tint = 1 },
	{ x = -96.2, z = 140.9, w = 11.9, h = 159.6, d = 14.4, rot = 5.296, tint = 6 },
	{ x = -443.5, z = 22.9, w = 6.0, h = 88.0, d = 13.5, rot = 2.717, tint = 4 },
	{ x = -476.8, z = -683.1, w = 14.0, h = 171.5, d = 18.6, rot = 1.831, tint = 3 },
	{ x = 304.8, z = 621.8, w = 8.3, h = 279.4, d = 8.3, rot = 4.973, tint = 2 },
	{ x = 97.9, z = 615.2, w = 19.2, h = 281.8, d = 7.1, rot = 2.102, tint = 7 },
	{ x = 147.3, z = 538.9, w = 9.7, h = 294.5, d = 17.2, rot = 5.643, tint = 2 },
	{ x = -228.1, z = -322.6, w = 8.5, h = 160.7, d = 13.0, rot = 6.123, tint = 4 },
	{ x = 845.6, z = -792.8, w = 9.4, h = 280.9, d = 16.1, rot = 4.442, tint = 4 },
	{ x = 427.2, z = 1034.0, w = 10.9, h = 76.5, d = 14.5, rot = 3.118, tint = 5 },
	{ x = 260.9, z = 230.2, w = 19.3, h = 129.6, d = 11.4, rot = 2.85, tint = 1 },
	{ x = -124.4, z = -582.5, w = 15.9, h = 307.0, d = 11.5, rot = 0.611, tint = 7 },
	{ x = 72.6, z = -190.3, w = 7.6, h = 120.3, d = 17.9, rot = 0.925, tint = 1 },
	{ x = -800.1, z = 1202.3, w = 19.6, h = 174.0, d = 13.8, rot = 3.465, tint = 9 },
	{ x = -453.4, z = 892.2, w = 10.1, h = 240.0, d = 19.7, rot = 4.721, tint = 8 },
	{ x = -732.5, z = 140.6, w = 5.2, h = 169.6, d = 14.9, rot = 6.091, tint = 9 },
	{ x = 582.6, z = -135.3, w = 10.4, h = 297.4, d = 15.5, rot = 2.863, tint = 4 },
	{ x = -696.9, z = -383.8, w = 16.4, h = 292.1, d = 14.3, rot = 0.819, tint = 3 },
	{ x = -831.8, z = -52.8, w = 12.8, h = 164.1, d = 13.2, rot = 0.113, tint = 2 },
	{ x = 709.8, z = 2.8, w = 12.0, h = 317.0, d = 6.9, rot = 3.954, tint = 9 },
	{ x = -600.2, z = 264.8, w = 16.0, h = 263.7, d = 13.5, rot = 5.837, tint = 6 },
	{ x = 552.2, z = -706.2, w = 19.1, h = 269.5, d = 14.5, rot = 4.137, tint = 3 },
	{ x = 965.0, z = 766.1, w = 6.8, h = 279.0, d = 16.6, rot = 4.924, tint = 9 },
	{ x = -455.7, z = -95.9, w = 16.2, h = 276.0, d = 5.7, rot = 5.884, tint = 4 },
	{ x = 1166.7, z = -189.7, w = 13.1, h = 120.8, d = 8.1, rot = 4.526, tint = 4 },
	{ x = -344.1, z = -899.3, w = 5.3, h = 185.8, d = 7.8, rot = 1.346, tint = 7 },
	{ x = 329.0, z = 810.1, w = 12.2, h = 111.5, d = 16.0, rot = 3.113, tint = 7 },
	{ x = 1400.5, z = 386.1, w = 13.6, h = 139.4, d = 9.7, rot = 5.508, tint = 1 },
	{ x = -190.9, z = 950.5, w = 18.1, h = 307.0, d = 18.7, rot = 4.049, tint = 0 },
	{ x = -184.1, z = -10.4, w = 14.6, h = 103.2, d = 10.7, rot = 2.99, tint = 8 },
	{ x = -297.9, z = 38.8, w = 11.1, h = 213.0, d = 14.5, rot = 0.011, tint = 1 },
	{ x = 1019.6, z = 672.4, w = 10.6, h = 175.9, d = 9.2, rot = 5.216, tint = 0 },
	{ x = -170.6, z = -699.0, w = 17.7, h = 190.7, d = 7.1, rot = 0.113, tint = 6 },
	{ x = 995.6, z = -1067.4, w = 9.8, h = 162.3, d = 18.2, rot = 3.591, tint = 5 },
	{ x = 425.9, z = -778.4, w = 8.2, h = 285.5, d = 10.6, rot = 0.879, tint = 4 },
	{ x = -174.7, z = 664.3, w = 14.1, h = 269.9, d = 11.7, rot = 4.344, tint = 9 },
	{ x = 779.5, z = -266.3, w = 12.4, h = 63.0, d = 13.5, rot = 5.69, tint = 4 },
	{ x = 69.3, z = 1337.6, w = 11.2, h = 275.3, d = 6.5, rot = 6.27, tint = 0 },
	{ x = 445.6, z = 259.9, w = 5.8, h = 237.0, d = 9.2, rot = 5.447, tint = 2 },
	{ x = 396.4, z = 7.9, w = 6.7, h = 101.6, d = 13.3, rot = 5.462, tint = 4 },
	{ x = -1022.8, z = -96.9, w = 10.2, h = 167.1, d = 5.2, rot = 5.767, tint = 4 },
	{ x = -633.4, z = -424.5, w = 11.4, h = 159.6, d = 13.6, rot = 6.167, tint = 6 },
	{ x = 803.9, z = -1173.5, w = 5.1, h = 143.8, d = 15.1, rot = 4.118, tint = 2 },
	{ x = 1107.5, z = 705.2, w = 19.5, h = 190.3, d = 19.1, rot = 3.034, tint = 6 },
	{ x = -100.4, z = 296.8, w = 10.0, h = 81.7, d = 12.0, rot = 0.398, tint = 7 },
	{ x = -390.9, z = -150.9, w = 13.8, h = 257.2, d = 12.0, rot = 4.925, tint = 2 },
	{ x = -1268.4, z = -265.6, w = 10.4, h = 167.0, d = 10.3, rot = 1.472, tint = 3 },
	{ x = 259.3, z = -511.0, w = 19.8, h = 152.2, d = 18.9, rot = 3.876, tint = 1 },
	{ x = 433.3, z = 1005.8, w = 16.7, h = 125.4, d = 15.1, rot = 4.168, tint = 4 },
	{ x = 1350.8, z = 446.2, w = 6.3, h = 80.3, d = 15.0, rot = 3.264, tint = 8 },
	{ x = 114.8, z = 1170.2, w = 10.1, h = 257.4, d = 14.6, rot = 0.505, tint = 8 },
	{ x = -935.8, z = -424.0, w = 16.3, h = 133.8, d = 6.1, rot = 3.374, tint = 0 },
	{ x = -1059.3, z = 227.6, w = 5.1, h = 169.4, d = 14.7, rot = 1.112, tint = 3 },
	{ x = -514.2, z = -177.5, w = 14.3, h = 157.7, d = 9.7, rot = 1.079, tint = 0 },
	{ x = -1035.8, z = -349.5, w = 7.3, h = 252.0, d = 14.7, rot = 3.604, tint = 0 },
	{ x = 485.0, z = 507.5, w = 11.4, h = 86.9, d = 18.6, rot = 3.32, tint = 7 },
	{ x = 9.4, z = -352.8, w = 14.1, h = 93.4, d = 10.8, rot = 2.686, tint = 8 },
	{ x = -326.4, z = 181.5, w = 18.5, h = 250.5, d = 14.5, rot = 0.141, tint = 5 },
	{ x = 84.4, z = -752.7, w = 11.1, h = 269.9, d = 20.0, rot = 5.131, tint = 8 },
	{ x = -269.0, z = -655.5, w = 11.8, h = 307.8, d = 14.3, rot = 3.406, tint = 4 },
	{ x = 941.2, z = -699.6, w = 15.5, h = 184.4, d = 7.9, rot = 4.267, tint = 6 },
	{ x = 593.9, z = 863.0, w = 11.6, h = 304.5, d = 20.0, rot = 3.725, tint = 2 },
	{ x = 1303.2, z = 324.5, w = 6.7, h = 148.9, d = 16.6, rot = 5.285, tint = 1 },
	{ x = -555.2, z = -68.9, w = 5.6, h = 238.2, d = 13.9, rot = 1.484, tint = 0 },
	{ x = -821.9, z = 412.9, w = 15.2, h = 73.4, d = 14.2, rot = 4.585, tint = 2 },
	{ x = -533.2, z = 1083.8, w = 19.7, h = 183.5, d = 15.8, rot = 3.096, tint = 6 },
	{ x = 763.5, z = -142.2, w = 13.5, h = 202.5, d = 17.1, rot = 3.479, tint = 4 },
	{ x = 182.1, z = -252.6, w = 18.4, h = 119.9, d = 5.6, rot = 1.08, tint = 2 },
	{ x = 72.6, z = 169.4, w = 7.0, h = 318.2, d = 8.7, rot = 2.002, tint = 7 },
	{ x = -89.0, z = -261.3, w = 19.0, h = 141.8, d = 16.5, rot = 2.783, tint = 2 },
	{ x = 518.8, z = 731.7, w = 17.8, h = 247.4, d = 16.4, rot = 6.053, tint = 9 },
	{ x = -304.5, z = 828.5, w = 11.1, h = 172.3, d = 10.8, rot = 6.152, tint = 1 },
	{ x = -476.4, z = 1063.4, w = 8.8, h = 74.0, d = 15.4, rot = 3.79, tint = 1 },
	{ x = -69.1, z = -153.7, w = 5.5, h = 276.1, d = 7.3, rot = 1.384, tint = 9 },
	{ x = -694.0, z = -97.4, w = 15.4, h = 302.4, d = 15.4, rot = 3.094, tint = 4 },
	{ x = -251.3, z = -225.1, w = 13.2, h = 308.0, d = 18.2, rot = 0.696, tint = 4 },
	{ x = -34.5, z = 188.1, w = 10.5, h = 168.2, d = 7.9, rot = 3.861, tint = 2 },
	{ x = 412.2, z = -1170.3, w = 11.0, h = 167.7, d = 19.3, rot = 4.691, tint = 5 },
	{ x = 383.4, z = 281.3, w = 13.5, h = 144.5, d = 12.7, rot = 0.478, tint = 9 },
	{ x = 403.5, z = -31.6, w = 18.7, h = 73.9, d = 18.5, rot = 2.708, tint = 8 },
	{ x = 26.9, z = -530.7, w = 12.5, h = 79.1, d = 17.6, rot = 1.095, tint = 7 },
	{ x = 267.7, z = -436.1, w = 10.5, h = 207.1, d = 17.3, rot = 3.494, tint = 5 },
	{ x = 371.6, z = -828.6, w = 13.4, h = 174.5, d = 19.6, rot = 1.95, tint = 5 },
	{ x = 381.0, z = -41.8, w = 12.6, h = 115.1, d = 7.2, rot = 0.027, tint = 7 },
	{ x = -622.3, z = 528.0, w = 15.1, h = 199.9, d = 17.4, rot = 1.779, tint = 5 },
	{ x = 653.2, z = 611.0, w = 12.0, h = 279.5, d = 17.4, rot = 2.101, tint = 5 },
	{ x = -127.5, z = 197.1, w = 9.0, h = 169.6, d = 8.1, rot = 5.654, tint = 5 },
	{ x = -99.8, z = 668.5, w = 9.0, h = 207.9, d = 6.4, rot = 0.058, tint = 5 },
	{ x = -876.3, z = -1004.4, w = 17.0, h = 185.1, d = 8.8, rot = 3.848, tint = 8 },
	{ x = -1019.5, z = 193.5, w = 11.5, h = 195.9, d = 20.0, rot = 3.749, tint = 8 },
	{ x = 117.2, z = -1000.7, w = 9.7, h = 187.4, d = 7.0, rot = 4.194, tint = 6 },
	{ x = -318.6, z = -986.6, w = 7.6, h = 235.9, d = 11.5, rot = 5.876, tint = 7 },
	{ x = -697.9, z = -49.9, w = 18.2, h = 233.0, d = 7.7, rot = 0.487, tint = 3 },
	{ x = -423.5, z = 22.7, w = 16.0, h = 235.6, d = 18.0, rot = 5.879, tint = 1 },
	{ x = 192.8, z = 166.7, w = 5.5, h = 98.2, d = 17.9, rot = 3.941, tint = 5 },
	{ x = -586.8, z = -305.1, w = 19.3, h = 304.0, d = 9.3, rot = 3.231, tint = 2 },
	{ x = -228.2, z = -478.0, w = 6.3, h = 105.7, d = 12.5, rot = 3.835, tint = 0 },
	{ x = 1291.9, z = 451.2, w = 10.3, h = 93.7, d = 17.5, rot = 4.573, tint = 8 },
	{ x = 130.6, z = -1010.1, w = 14.2, h = 317.1, d = 17.7, rot = 4.573, tint = 0 },
	{ x = -922.3, z = 816.5, w = 17.1, h = 217.4, d = 5.5, rot = 2.772, tint = 1 },
	{ x = -25.3, z = -448.1, w = 18.9, h = 208.0, d = 8.6, rot = 4.847, tint = 5 },
	{ x = 1207.5, z = 494.9, w = 14.8, h = 173.4, d = 7.5, rot = 2.518, tint = 5 },
	{ x = -337.1, z = -387.9, w = 9.8, h = 109.0, d = 18.3, rot = 6.217, tint = 3 },
	{ x = -625.1, z = -159.2, w = 17.1, h = 225.5, d = 9.5, rot = 2.649, tint = 8 },
	{ x = 517.4, z = 101.7, w = 7.3, h = 98.4, d = 5.6, rot = 4.391, tint = 4 },
	{ x = -141.2, z = -68.1, w = 6.0, h = 130.5, d = 18.3, rot = 3.087, tint = 9 },
	{ x = 420.6, z = 369.7, w = 15.4, h = 214.1, d = 5.2, rot = 4.863, tint = 8 },
	{ x = -269.0, z = 267.5, w = 15.7, h = 154.4, d = 9.8, rot = 5.246, tint = 5 },
	{ x = 179.3, z = 206.6, w = 8.3, h = 207.4, d = 11.5, rot = 0.508, tint = 7 },
	{ x = -517.5, z = -946.4, w = 18.7, h = 106.4, d = 6.2, rot = 4.958, tint = 6 },
	{ x = 573.7, z = 1335.2, w = 17.9, h = 69.5, d = 18.0, rot = 5.914, tint = 5 },
	{ x = 58.3, z = -601.6, w = 12.5, h = 308.2, d = 14.4, rot = 2.401, tint = 8 },
	{ x = 608.5, z = 275.4, w = 16.5, h = 151.3, d = 12.6, rot = 0.278, tint = 2 },
	{ x = 162.3, z = -92.1, w = 8.5, h = 158.9, d = 19.1, rot = 1.504, tint = 7 },
	{ x = 140.9, z = 1160.6, w = 14.6, h = 73.8, d = 16.2, rot = 5.757, tint = 1 },
	{ x = 456.4, z = 1378.1, w = 10.4, h = 181.9, d = 8.4, rot = 3.126, tint = 8 },
	{ x = 61.2, z = 191.1, w = 16.9, h = 81.4, d = 10.7, rot = 2.362, tint = 4 },
	{ x = 353.5, z = 1135.6, w = 5.7, h = 92.5, d = 16.7, rot = 4.441, tint = 4 },
	{ x = 110.3, z = -506.0, w = 17.8, h = 121.5, d = 15.0, rot = 1.251, tint = 8 },
	{ x = -105.5, z = -599.0, w = 11.1, h = 319.2, d = 13.0, rot = 0.52, tint = 0 },
	{ x = -105.9, z = 1368.6, w = 15.9, h = 313.9, d = 7.7, rot = 2.842, tint = 5 },
	{ x = 601.9, z = 30.7, w = 12.6, h = 123.6, d = 14.4, rot = 0.717, tint = 8 },
	{ x = -299.2, z = -137.7, w = 17.4, h = 194.1, d = 5.1, rot = 4.185, tint = 3 },
	{ x = 219.2, z = -67.1, w = 12.5, h = 204.4, d = 9.5, rot = 1.144, tint = 7 },
	{ x = -107.1, z = -109.3, w = 10.0, h = 144.1, d = 12.0, rot = 0.821, tint = 9 },
	{ x = 167.4, z = 97.6, w = 14.4, h = 206.4, d = 16.7, rot = 0.434, tint = 1 },
	{ x = -493.2, z = -994.5, w = 14.2, h = 279.5, d = 17.4, rot = 0.539, tint = 3 },
	{ x = -982.3, z = -225.2, w = 16.5, h = 253.3, d = 13.6, rot = 5.831, tint = 4 },
	{ x = -439.3, z = 195.4, w = 19.3, h = 307.3, d = 12.1, rot = 0.137, tint = 7 },
	{ x = 282.3, z = 611.0, w = 10.0, h = 85.3, d = 18.7, rot = 5.783, tint = 0 },
	{ x = 1222.2, z = 317.3, w = 19.2, h = 133.8, d = 6.2, rot = 3.988, tint = 0 },
	{ x = -180.7, z = -270.8, w = 18.9, h = 64.1, d = 11.1, rot = 0.858, tint = 1 },
	{ x = -220.1, z = -250.7, w = 14.4, h = 93.0, d = 10.0, rot = 3.529, tint = 8 },
	{ x = -1149.3, z = 621.3, w = 9.8, h = 96.5, d = 12.6, rot = 6.18, tint = 0 },
	{ x = 33.0, z = -418.6, w = 7.6, h = 232.0, d = 13.0, rot = 3.202, tint = 9 },
	{ x = -714.6, z = 879.7, w = 9.3, h = 126.3, d = 19.6, rot = 0.23, tint = 2 },
	{ x = -592.0, z = -604.0, w = 5.2, h = 152.7, d = 14.3, rot = 1.868, tint = 1 },
	{ x = -678.6, z = -910.8, w = 7.7, h = 253.8, d = 16.7, rot = 4.93, tint = 9 },
	{ x = -110.3, z = 220.3, w = 14.6, h = 284.6, d = 12.9, rot = 0.287, tint = 9 },
	{ x = 390.2, z = -969.5, w = 9.0, h = 298.7, d = 18.8, rot = 5.593, tint = 9 },
	{ x = 154.5, z = -403.6, w = 6.0, h = 149.7, d = 12.9, rot = 5.174, tint = 4 },
	{ x = 661.6, z = 967.4, w = 18.2, h = 173.4, d = 18.5, rot = 5.76, tint = 2 },
	{ x = -223.1, z = 119.7, w = 10.0, h = 225.5, d = 6.1, rot = 0.517, tint = 0 },
	{ x = -300.6, z = 532.1, w = 12.7, h = 217.5, d = 18.7, rot = 2.759, tint = 2 },
	{ x = 72.3, z = 193.4, w = 15.9, h = 93.8, d = 9.5, rot = 3.882, tint = 1 },
	{ x = -531.3, z = -719.0, w = 17.4, h = 196.1, d = 5.1, rot = 1.141, tint = 9 },
	{ x = -350.0, z = 998.2, w = 9.1, h = 157.0, d = 6.4, rot = 5.598, tint = 3 },
	{ x = 1097.8, z = -203.4, w = 10.9, h = 195.7, d = 10.0, rot = 4.269, tint = 4 },
	{ x = -903.7, z = 16.8, w = 5.7, h = 152.9, d = 14.6, rot = 5.979, tint = 1 },
	{ x = 508.6, z = 247.6, w = 10.9, h = 276.0, d = 14.6, rot = 1.213, tint = 5 },
	{ x = -1304.7, z = 254.4, w = 6.1, h = 214.2, d = 15.7, rot = 4.151, tint = 9 },
	{ x = -268.6, z = -932.8, w = 15.8, h = 89.5, d = 7.4, rot = 2.102, tint = 8 },
	{ x = -392.9, z = 213.4, w = 7.1, h = 186.7, d = 17.7, rot = 3.241, tint = 9 },
	{ x = -1118.2, z = 250.8, w = 10.2, h = 71.1, d = 8.6, rot = 6.161, tint = 0 },
	{ x = -177.8, z = 20.1, w = 12.0, h = 222.4, d = 9.5, rot = 1.303, tint = 1 },
	{ x = -220.0, z = -256.8, w = 9.0, h = 152.5, d = 14.6, rot = 1.007, tint = 8 },
	{ x = 903.2, z = -115.5, w = 6.6, h = 172.9, d = 9.8, rot = 0.627, tint = 4 },
	{ x = 471.0, z = -916.8, w = 10.6, h = 286.0, d = 10.6, rot = 4.638, tint = 2 },
	{ x = 1039.5, z = -77.3, w = 14.0, h = 159.7, d = 6.1, rot = 0.448, tint = 3 },
	{ x = 97.6, z = 161.1, w = 7.4, h = 135.3, d = 12.2, rot = 0.553, tint = 7 },
	{ x = -24.1, z = 151.1, w = 6.9, h = 280.5, d = 11.9, rot = 0.941, tint = 6 },
	{ x = 135.0, z = -271.3, w = 17.1, h = 173.8, d = 7.5, rot = 1.015, tint = 1 },
	{ x = 552.0, z = -577.8, w = 19.9, h = 280.5, d = 12.5, rot = 3.519, tint = 5 },
	{ x = -818.7, z = 1166.0, w = 8.6, h = 130.2, d = 7.7, rot = 4.69, tint = 3 },
	{ x = 294.9, z = -1092.6, w = 9.8, h = 67.4, d = 18.5, rot = 4.601, tint = 4 },
	{ x = 484.4, z = -7.8, w = 9.0, h = 122.8, d = 8.0, rot = 5.315, tint = 5 },
	{ x = 299.5, z = 650.0, w = 15.7, h = 73.4, d = 11.0, rot = 5.742, tint = 9 },
	{ x = -836.3, z = 957.0, w = 6.0, h = 115.5, d = 11.6, rot = 3.286, tint = 9 },
	{ x = -46.6, z = 747.7, w = 6.5, h = 143.4, d = 7.3, rot = 5.919, tint = 2 },
	{ x = -525.4, z = -368.3, w = 16.3, h = 260.7, d = 15.7, rot = 4.996, tint = 0 },
	{ x = -546.7, z = -245.1, w = 14.1, h = 118.1, d = 5.6, rot = 2.561, tint = 7 },
	{ x = -176.0, z = -61.0, w = 16.3, h = 317.2, d = 17.7, rot = 1.801, tint = 6 },
	{ x = -153.2, z = -532.0, w = 12.2, h = 134.6, d = 6.4, rot = 0.949, tint = 5 },
	{ x = -208.1, z = 113.6, w = 8.9, h = 289.1, d = 16.2, rot = 4.295, tint = 6 },
	{ x = 498.7, z = 1054.4, w = 7.3, h = 140.8, d = 9.0, rot = 3.143, tint = 3 },
	{ x = -636.2, z = -841.4, w = 19.9, h = 75.8, d = 19.1, rot = 4.313, tint = 7 },
	{ x = 188.3, z = -1055.0, w = 7.4, h = 291.8, d = 5.9, rot = 2.561, tint = 0 },
	{ x = 304.6, z = 1383.1, w = 13.2, h = 144.1, d = 13.5, rot = 4.028, tint = 4 },
	{ x = 80.5, z = 159.0, w = 7.9, h = 92.0, d = 6.3, rot = 3.195, tint = 1 },
	{ x = -1058.6, z = 67.4, w = 11.1, h = 256.0, d = 10.1, rot = 4.279, tint = 5 },
	{ x = 422.9, z = -46.4, w = 18.3, h = 249.5, d = 6.3, rot = 3.534, tint = 6 },
	{ x = -863.1, z = 394.4, w = 19.3, h = 104.6, d = 15.7, rot = 0.367, tint = 1 },
	{ x = -845.5, z = -338.1, w = 5.5, h = 241.6, d = 19.1, rot = 5.626, tint = 3 },
	{ x = -379.4, z = -898.9, w = 6.6, h = 114.8, d = 10.2, rot = 1.399, tint = 0 },
	{ x = 96.0, z = 469.1, w = 16.5, h = 80.0, d = 7.2, rot = 1.762, tint = 2 },
	{ x = -119.7, z = 602.3, w = 6.0, h = 226.8, d = 17.5, rot = 0.917, tint = 4 },
	{ x = -230.2, z = -935.1, w = 8.3, h = 306.6, d = 14.3, rot = 1.581, tint = 1 },
	{ x = -73.1, z = 920.4, w = 7.3, h = 139.6, d = 19.7, rot = 2.563, tint = 3 },
	{ x = 374.8, z = -766.8, w = 9.4, h = 236.7, d = 18.4, rot = 2.698, tint = 7 },
	{ x = 492.1, z = -1233.5, w = 15.2, h = 272.7, d = 19.6, rot = 3.611, tint = 8 },
	{ x = -901.8, z = 154.4, w = 10.3, h = 229.4, d = 8.7, rot = 1.946, tint = 2 },
	{ x = 186.8, z = 139.9, w = 10.0, h = 202.2, d = 14.9, rot = 5.748, tint = 3 },
	{ x = -206.1, z = 1409.5, w = 11.3, h = 108.6, d = 6.8, rot = 4.908, tint = 9 },
	{ x = 13.0, z = -573.3, w = 13.1, h = 133.3, d = 17.9, rot = 2.137, tint = 8 },
	{ x = 271.0, z = 879.8, w = 10.3, h = 99.2, d = 17.4, rot = 1.688, tint = 8 },
	{ x = 188.8, z = 355.0, w = 13.8, h = 299.1, d = 10.2, rot = 2.674, tint = 5 },
	{ x = -1241.9, z = 430.4, w = 13.0, h = 304.4, d = 17.0, rot = 4.132, tint = 8 },
	{ x = -411.0, z = 501.8, w = 9.7, h = 72.8, d = 17.7, rot = 3.024, tint = 6 },
	{ x = 191.6, z = -472.0, w = 19.3, h = 307.4, d = 5.9, rot = 1.129, tint = 6 },
}

W.BANK.obelisks = {
	{ x = -199.2, z = -631.8, w = 9.3, h = 115.3, d = 15.8, rot = 0.865, tint = 0 },
	{ x = 183.4, z = 112.7, w = 18.9, h = 46.4, d = 15.3, rot = 0.376, tint = 7 },
	{ x = -15.0, z = 1133.6, w = 16.9, h = 85.7, d = 13.3, rot = 3.008, tint = 6 },
	{ x = -340.4, z = 1360.3, w = 13.7, h = 100.5, d = 6.8, rot = 5.296, tint = 5 },
	{ x = -805.3, z = -105.6, w = 19.1, h = 154.5, d = 13.9, rot = 4.133, tint = 3 },
	{ x = 71.1, z = -1049.4, w = 12.3, h = 92.2, d = 12.0, rot = 2.467, tint = 0 },
	{ x = -371.1, z = 283.0, w = 15.3, h = 84.5, d = 17.6, rot = 1.5, tint = 2 },
	{ x = 86.9, z = 1299.6, w = 12.1, h = 59.3, d = 12.4, rot = 1.355, tint = 7 },
	{ x = 88.9, z = -153.3, w = 6.8, h = 178.6, d = 6.1, rot = 3.757, tint = 2 },
	{ x = 149.0, z = -221.3, w = 12.0, h = 102.9, d = 15.1, rot = 1.826, tint = 9 },
	{ x = -292.7, z = 1121.8, w = 12.6, h = 59.4, d = 20.4, rot = 1.493, tint = 0 },
	{ x = 713.6, z = 1141.3, w = 10.6, h = 60.0, d = 7.9, rot = 1.346, tint = 3 },
	{ x = 442.6, z = -306.9, w = 9.5, h = 115.2, d = 11.8, rot = 4.924, tint = 0 },
	{ x = -1277.5, z = -667.4, w = 17.8, h = 125.1, d = 18.2, rot = 3.652, tint = 7 },
	{ x = 444.5, z = 189.0, w = 11.9, h = 53.8, d = 17.1, rot = 2.317, tint = 8 },
	{ x = 25.2, z = -469.0, w = 17.6, h = 179.4, d = 12.3, rot = 0.07, tint = 7 },
	{ x = 131.6, z = -1218.2, w = 17.3, h = 132.6, d = 11.1, rot = 2.43, tint = 4 },
	{ x = -747.9, z = -968.8, w = 10.0, h = 136.6, d = 7.7, rot = 5.162, tint = 0 },
	{ x = -326.2, z = -666.0, w = 6.6, h = 120.5, d = 14.4, rot = 3.318, tint = 3 },
	{ x = 1133.3, z = 68.1, w = 19.8, h = 178.6, d = 11.5, rot = 1.123, tint = 8 },
	{ x = -685.9, z = 38.9, w = 19.1, h = 177.5, d = 7.6, rot = 3.854, tint = 2 },
	{ x = 166.1, z = -865.6, w = 7.1, h = 59.9, d = 10.6, rot = 0.801, tint = 4 },
	{ x = 164.4, z = 208.1, w = 11.5, h = 79.7, d = 9.1, rot = 3.424, tint = 1 },
	{ x = -549.9, z = 1140.8, w = 14.8, h = 68.5, d = 16.4, rot = 3.989, tint = 3 },
	{ x = 399.0, z = -1305.4, w = 7.1, h = 78.8, d = 15.8, rot = 4.802, tint = 6 },
	{ x = 124.4, z = -494.2, w = 13.1, h = 179.8, d = 6.5, rot = 1.666, tint = 4 },
	{ x = 268.6, z = 265.2, w = 20.1, h = 170.8, d = 17.4, rot = 0.616, tint = 7 },
	{ x = -407.0, z = 103.7, w = 18.7, h = 96.5, d = 8.8, rot = 2.136, tint = 3 },
	{ x = 312.4, z = -1004.2, w = 14.0, h = 116.8, d = 12.8, rot = 0.461, tint = 2 },
	{ x = 318.5, z = 836.6, w = 19.5, h = 108.2, d = 19.2, rot = 4.817, tint = 6 },
	{ x = 40.0, z = -200.9, w = 9.7, h = 170.1, d = 20.3, rot = 5.742, tint = 9 },
	{ x = -371.4, z = -392.8, w = 20.0, h = 176.5, d = 18.2, rot = 4.987, tint = 6 },
	{ x = -239.2, z = 251.0, w = 16.8, h = 163.1, d = 20.7, rot = 4.816, tint = 5 },
	{ x = -338.3, z = 211.9, w = 6.3, h = 136.9, d = 10.3, rot = 1.792, tint = 3 },
	{ x = -236.9, z = 512.2, w = 17.2, h = 98.9, d = 18.7, rot = 0.371, tint = 1 },
	{ x = -993.8, z = -1020.0, w = 10.1, h = 162.6, d = 18.7, rot = 1.032, tint = 0 },
	{ x = 540.1, z = -226.6, w = 12.5, h = 175.1, d = 19.9, rot = 4.678, tint = 8 },
	{ x = 555.5, z = -975.6, w = 6.7, h = 92.5, d = 6.7, rot = 0.275, tint = 6 },
	{ x = 39.5, z = 967.6, w = 9.9, h = 103.8, d = 12.3, rot = 3.98, tint = 5 },
	{ x = -426.3, z = 988.3, w = 16.3, h = 84.6, d = 14.6, rot = 2.578, tint = 7 },
	{ x = 786.6, z = -507.7, w = 21.3, h = 67.1, d = 8.9, rot = 3.661, tint = 2 },
	{ x = -264.4, z = 146.7, w = 16.2, h = 132.2, d = 21.9, rot = 4.704, tint = 2 },
	{ x = -45.6, z = -514.8, w = 18.2, h = 61.9, d = 11.7, rot = 2.249, tint = 3 },
	{ x = 837.3, z = -0.2, w = 12.5, h = 142.3, d = 7.1, rot = 1.348, tint = 4 },
	{ x = 1036.9, z = 45.7, w = 9.8, h = 65.0, d = 17.6, rot = 5.939, tint = 4 },
	{ x = 348.7, z = -1128.8, w = 13.2, h = 171.7, d = 21.5, rot = 2.971, tint = 7 },
	{ x = 312.4, z = -233.6, w = 7.2, h = 110.5, d = 17.5, rot = 0.797, tint = 5 },
	{ x = -262.8, z = 32.1, w = 17.9, h = 107.4, d = 13.2, rot = 2.462, tint = 4 },
	{ x = -69.3, z = -166.0, w = 17.0, h = 57.9, d = 8.7, rot = 4.482, tint = 0 },
	{ x = 222.9, z = 599.8, w = 11.8, h = 91.2, d = 17.4, rot = 3.939, tint = 0 },
	{ x = -383.8, z = 484.2, w = 10.5, h = 123.9, d = 12.0, rot = 0.31, tint = 0 },
	{ x = -161.9, z = -81.9, w = 14.4, h = 60.3, d = 13.5, rot = 3.129, tint = 6 },
	{ x = 855.7, z = 726.6, w = 10.9, h = 78.8, d = 10.8, rot = 5.716, tint = 6 },
	{ x = 533.0, z = -974.2, w = 13.2, h = 57.8, d = 7.5, rot = 3.764, tint = 5 },
	{ x = 73.0, z = 229.6, w = 19.7, h = 60.9, d = 6.1, rot = 5.514, tint = 8 },
	{ x = 389.3, z = 59.2, w = 10.3, h = 142.9, d = 17.5, rot = 5.244, tint = 9 },
	{ x = 259.0, z = 127.0, w = 15.7, h = 78.6, d = 8.4, rot = 1.351, tint = 4 },
	{ x = -534.5, z = 746.8, w = 7.9, h = 46.0, d = 19.1, rot = 5.549, tint = 2 },
	{ x = 578.5, z = -1208.1, w = 13.4, h = 70.7, d = 6.4, rot = 1.397, tint = 3 },
	{ x = -1133.3, z = -555.0, w = 17.9, h = 110.5, d = 16.8, rot = 5.159, tint = 7 },
	{ x = 1073.5, z = 502.8, w = 18.6, h = 167.5, d = 9.1, rot = 4.725, tint = 6 },
	{ x = -767.7, z = -805.5, w = 18.0, h = 76.0, d = 20.7, rot = 5.345, tint = 7 },
	{ x = 53.9, z = -290.1, w = 7.4, h = 48.1, d = 13.1, rot = 5.376, tint = 6 },
	{ x = -326.2, z = 314.2, w = 9.8, h = 60.2, d = 15.9, rot = 1.68, tint = 2 },
	{ x = -964.7, z = 7.3, w = 11.4, h = 128.1, d = 19.1, rot = 4.812, tint = 8 },
	{ x = 78.9, z = 715.3, w = 13.9, h = 68.4, d = 21.7, rot = 0.067, tint = 2 },
	{ x = -638.2, z = 386.5, w = 19.6, h = 77.7, d = 11.4, rot = 0.411, tint = 8 },
	{ x = 167.4, z = 7.5, w = 12.6, h = 141.1, d = 11.2, rot = 5.841, tint = 7 },
	{ x = 1048.7, z = -260.2, w = 18.3, h = 52.6, d = 18.4, rot = 4.607, tint = 8 },
	{ x = -689.8, z = 603.3, w = 11.6, h = 41.7, d = 18.7, rot = 0.346, tint = 7 },
	{ x = 465.8, z = 913.0, w = 7.5, h = 40.6, d = 18.3, rot = 4.379, tint = 4 },
	{ x = -19.3, z = 253.4, w = 20.1, h = 171.6, d = 16.1, rot = 3.837, tint = 2 },
	{ x = 851.4, z = 74.3, w = 15.4, h = 176.5, d = 14.1, rot = 5.05, tint = 6 },
	{ x = 1078.1, z = -465.0, w = 10.3, h = 154.4, d = 11.9, rot = 2.185, tint = 8 },
	{ x = 272.0, z = -197.6, w = 6.7, h = 55.2, d = 6.0, rot = 1.828, tint = 3 },
	{ x = 860.2, z = -422.1, w = 11.4, h = 83.2, d = 9.5, rot = 0.439, tint = 2 },
	{ x = 936.0, z = -420.4, w = 10.2, h = 104.3, d = 14.8, rot = 1.853, tint = 7 },
	{ x = 1303.7, z = -406.4, w = 21.4, h = 62.1, d = 17.4, rot = 5.934, tint = 6 },
	{ x = -964.5, z = 209.2, w = 15.4, h = 61.5, d = 12.4, rot = 5.661, tint = 2 },
	{ x = -760.2, z = 311.2, w = 16.1, h = 162.3, d = 11.8, rot = 2.686, tint = 9 },
	{ x = -0.5, z = -1261.6, w = 11.1, h = 79.2, d = 10.5, rot = 0.882, tint = 7 },
	{ x = -670.4, z = 1170.4, w = 6.8, h = 109.5, d = 10.6, rot = 3.451, tint = 4 },
	{ x = 624.2, z = -472.7, w = 20.0, h = 162.3, d = 15.3, rot = 0.232, tint = 1 },
	{ x = -1041.5, z = 541.7, w = 20.3, h = 130.5, d = 9.2, rot = 0.729, tint = 4 },
	{ x = 209.5, z = -1103.8, w = 17.2, h = 86.3, d = 19.9, rot = 0.084, tint = 8 },
	{ x = -756.9, z = 205.9, w = 19.6, h = 107.0, d = 6.1, rot = 3.539, tint = 2 },
	{ x = -846.8, z = -67.4, w = 12.3, h = 144.4, d = 18.9, rot = 5.757, tint = 9 },
	{ x = -382.9, z = -1206.1, w = 20.3, h = 157.6, d = 17.6, rot = 5.673, tint = 8 },
	{ x = 284.2, z = 811.6, w = 8.8, h = 176.5, d = 11.4, rot = 5.147, tint = 0 },
	{ x = -353.2, z = -84.0, w = 9.8, h = 144.0, d = 21.5, rot = 5.827, tint = 9 },
	{ x = 166.8, z = -232.3, w = 9.3, h = 107.2, d = 6.2, rot = 0.535, tint = 5 },
	{ x = -462.4, z = -0.7, w = 18.6, h = 70.7, d = 16.5, rot = 2.076, tint = 4 },
	{ x = -460.2, z = 125.7, w = 8.2, h = 51.7, d = 7.8, rot = 3.778, tint = 0 },
	{ x = 1289.1, z = -500.3, w = 13.7, h = 47.5, d = 16.8, rot = 6.049, tint = 0 },
	{ x = 431.9, z = -165.1, w = 12.6, h = 101.0, d = 20.7, rot = 5.268, tint = 4 },
	{ x = -768.3, z = 1084.8, w = 19.2, h = 155.7, d = 12.3, rot = 0.399, tint = 9 },
	{ x = -68.9, z = 628.7, w = 8.0, h = 42.4, d = 14.7, rot = 4.836, tint = 6 },
	{ x = -796.1, z = -192.6, w = 6.6, h = 72.5, d = 20.9, rot = 0.629, tint = 1 },
	{ x = 647.4, z = 843.1, w = 18.8, h = 100.3, d = 20.2, rot = 3.006, tint = 0 },
	{ x = 72.7, z = 321.1, w = 11.2, h = 71.5, d = 17.5, rot = 0.432, tint = 3 },
	{ x = 63.5, z = -502.5, w = 20.8, h = 81.1, d = 14.7, rot = 5.486, tint = 6 },
	{ x = 634.9, z = -800.4, w = 12.6, h = 54.8, d = 18.2, rot = 4.239, tint = 9 },
	{ x = -95.7, z = -631.4, w = 20.3, h = 59.5, d = 8.6, rot = 2.302, tint = 7 },
	{ x = -520.8, z = -614.1, w = 6.7, h = 94.7, d = 7.8, rot = 4.173, tint = 4 },
	{ x = 439.3, z = -97.9, w = 17.2, h = 120.2, d = 19.8, rot = 2.829, tint = 8 },
	{ x = -355.3, z = -31.8, w = 7.3, h = 174.7, d = 9.0, rot = 5.319, tint = 3 },
	{ x = -2.8, z = -184.4, w = 14.0, h = 139.5, d = 7.8, rot = 5.226, tint = 7 },
	{ x = 1255.3, z = 247.9, w = 12.8, h = 118.3, d = 9.3, rot = 2.83, tint = 9 },
	{ x = 317.3, z = 987.9, w = 13.4, h = 66.1, d = 16.9, rot = 0.084, tint = 1 },
	{ x = 835.4, z = 588.9, w = 17.8, h = 137.2, d = 20.9, rot = 0.253, tint = 3 },
	{ x = 138.9, z = 655.4, w = 18.6, h = 78.9, d = 6.3, rot = 1.123, tint = 7 },
	{ x = -186.2, z = 479.7, w = 8.2, h = 136.9, d = 20.2, rot = 5.529, tint = 6 },
	{ x = -391.4, z = -43.4, w = 8.6, h = 51.4, d = 12.3, rot = 0.16, tint = 9 },
	{ x = 292.1, z = 34.9, w = 17.5, h = 91.3, d = 9.9, rot = 4.546, tint = 3 },
	{ x = -519.4, z = 1058.4, w = 12.6, h = 139.2, d = 15.1, rot = 2.608, tint = 6 },
	{ x = -7.8, z = 513.2, w = 14.1, h = 58.2, d = 7.3, rot = 2.969, tint = 7 },
	{ x = 365.4, z = -1235.2, w = 17.8, h = 168.7, d = 10.0, rot = 2.16, tint = 0 },
	{ x = -156.1, z = 277.6, w = 14.4, h = 72.1, d = 6.4, rot = 3.367, tint = 0 },
	{ x = -563.5, z = -314.0, w = 10.2, h = 168.1, d = 12.5, rot = 4.8, tint = 3 },
	{ x = 149.1, z = 1198.5, w = 11.9, h = 99.7, d = 13.3, rot = 0.731, tint = 0 },
	{ x = 973.7, z = 194.3, w = 11.0, h = 111.3, d = 16.5, rot = 4.469, tint = 5 },
	{ x = -542.7, z = -1145.8, w = 18.6, h = 118.9, d = 10.9, rot = 5.046, tint = 6 },
	{ x = -503.9, z = 657.1, w = 20.6, h = 76.2, d = 10.1, rot = 3.815, tint = 1 },
	{ x = 172.4, z = 821.5, w = 7.7, h = 177.1, d = 9.3, rot = 5.128, tint = 3 },
	{ x = 526.5, z = 92.0, w = 12.9, h = 155.9, d = 8.4, rot = 4.544, tint = 3 },
	{ x = -147.1, z = -45.6, w = 18.3, h = 61.6, d = 12.9, rot = 1.0, tint = 3 },
	{ x = 636.6, z = -50.5, w = 19.8, h = 168.3, d = 20.1, rot = 0.237, tint = 2 },
	{ x = 4.1, z = 1079.2, w = 11.7, h = 134.7, d = 20.0, rot = 3.545, tint = 8 },
	{ x = 1223.9, z = 7.3, w = 8.1, h = 115.7, d = 8.3, rot = 5.077, tint = 0 },
	{ x = -320.7, z = -833.2, w = 11.7, h = 110.5, d = 10.0, rot = 5.376, tint = 0 },
	{ x = -835.1, z = 681.7, w = 18.6, h = 170.3, d = 12.5, rot = 5.64, tint = 8 },
	{ x = 1125.5, z = -382.0, w = 18.6, h = 115.6, d = 15.4, rot = 1.907, tint = 8 },
	{ x = -794.8, z = 293.4, w = 14.8, h = 134.5, d = 13.0, rot = 3.063, tint = 7 },
	{ x = 644.0, z = -83.0, w = 18.6, h = 86.0, d = 14.2, rot = 2.146, tint = 5 },
	{ x = 522.2, z = -220.9, w = 21.2, h = 67.8, d = 9.6, rot = 5.022, tint = 8 },
	{ x = -612.7, z = -639.0, w = 8.9, h = 111.4, d = 14.0, rot = 5.529, tint = 2 },
	{ x = 142.8, z = 569.1, w = 12.2, h = 122.1, d = 6.8, rot = 3.365, tint = 0 },
	{ x = -587.7, z = 455.7, w = 19.5, h = 131.2, d = 19.9, rot = 1.691, tint = 8 },
	{ x = -555.0, z = 683.2, w = 20.9, h = 158.7, d = 9.6, rot = 1.631, tint = 6 },
	{ x = 202.3, z = -732.0, w = 12.8, h = 173.4, d = 21.5, rot = 5.275, tint = 8 },
	{ x = -233.5, z = 799.5, w = 19.8, h = 112.7, d = 11.8, rot = 2.688, tint = 0 },
	{ x = -964.9, z = -393.7, w = 12.8, h = 102.2, d = 12.8, rot = 2.342, tint = 6 },
	{ x = -722.8, z = 757.2, w = 8.4, h = 76.0, d = 9.2, rot = 5.141, tint = 8 },
	{ x = 379.3, z = 1176.9, w = 7.4, h = 179.9, d = 11.8, rot = 0.398, tint = 4 },
	{ x = 172.6, z = -596.5, w = 14.4, h = 69.7, d = 20.1, rot = 6.268, tint = 6 },
	{ x = -1073.0, z = -478.4, w = 8.4, h = 168.6, d = 10.0, rot = 1.744, tint = 0 },
	{ x = 482.3, z = -339.4, w = 6.5, h = 76.3, d = 18.2, rot = 1.395, tint = 3 },
	{ x = -182.7, z = -41.1, w = 8.9, h = 126.5, d = 14.1, rot = 0.991, tint = 4 },
	{ x = 593.2, z = -1051.5, w = 17.7, h = 124.1, d = 20.5, rot = 3.77, tint = 6 },
	{ x = -266.5, z = -2.2, w = 14.5, h = 56.8, d = 6.5, rot = 3.346, tint = 9 },
	{ x = -330.7, z = -1207.3, w = 16.2, h = 90.8, d = 16.8, rot = 1.417, tint = 7 },
	{ x = 478.6, z = 518.1, w = 15.9, h = 94.1, d = 18.8, rot = 3.96, tint = 9 },
	{ x = -739.0, z = -336.6, w = 8.8, h = 88.9, d = 8.1, rot = 0.665, tint = 7 },
	{ x = -563.0, z = -659.8, w = 7.8, h = 111.2, d = 6.3, rot = 3.116, tint = 2 },
	{ x = -440.8, z = 474.0, w = 7.2, h = 119.1, d = 15.7, rot = 0.915, tint = 0 },
	{ x = 1002.3, z = 958.4, w = 8.4, h = 47.4, d = 9.6, rot = 0.19, tint = 1 },
	{ x = -225.8, z = -415.9, w = 14.4, h = 179.6, d = 15.5, rot = 3.255, tint = 3 },
	{ x = -225.5, z = 138.4, w = 17.8, h = 165.5, d = 18.8, rot = 3.61, tint = 7 },
	{ x = -959.9, z = -59.0, w = 7.0, h = 140.0, d = 19.4, rot = 2.281, tint = 9 },
	{ x = -542.1, z = -356.3, w = 19.8, h = 98.3, d = 9.3, rot = 3.207, tint = 5 },
	{ x = 240.9, z = 24.2, w = 16.5, h = 155.4, d = 13.3, rot = 5.747, tint = 3 },
	{ x = 188.6, z = 917.4, w = 19.8, h = 176.7, d = 20.2, rot = 2.662, tint = 2 },
	{ x = -376.2, z = -819.5, w = 6.7, h = 44.4, d = 8.7, rot = 2.026, tint = 9 },
	{ x = 479.3, z = 259.4, w = 19.9, h = 100.3, d = 14.2, rot = 2.146, tint = 9 },
	{ x = 711.6, z = -265.6, w = 7.6, h = 167.8, d = 9.8, rot = 5.922, tint = 2 },
	{ x = 1024.6, z = 357.8, w = 8.5, h = 51.6, d = 21.3, rot = 5.643, tint = 1 },
	{ x = -286.1, z = -1028.1, w = 7.5, h = 150.9, d = 14.5, rot = 3.427, tint = 2 },
	{ x = 763.2, z = -585.2, w = 10.2, h = 141.6, d = 6.7, rot = 0.458, tint = 5 },
	{ x = -497.3, z = 916.4, w = 17.4, h = 171.5, d = 17.8, rot = 5.558, tint = 0 },
	{ x = -229.6, z = -1231.1, w = 6.7, h = 65.8, d = 19.6, rot = 5.316, tint = 1 },
	{ x = 286.7, z = -585.1, w = 11.4, h = 65.2, d = 11.5, rot = 3.905, tint = 2 },
	{ x = -129.0, z = 1145.3, w = 19.6, h = 67.8, d = 13.0, rot = 3.536, tint = 1 },
	{ x = -510.5, z = -593.4, w = 14.8, h = 163.3, d = 10.2, rot = 5.562, tint = 0 },
	{ x = 281.4, z = -901.2, w = 6.8, h = 180.0, d = 7.1, rot = 4.9, tint = 0 },
	{ x = 261.4, z = 556.9, w = 7.6, h = 163.0, d = 19.2, rot = 5.699, tint = 7 },
	{ x = 501.7, z = -497.5, w = 19.6, h = 48.9, d = 16.7, rot = 3.119, tint = 1 },
	{ x = 65.5, z = -225.5, w = 13.9, h = 99.4, d = 13.7, rot = 1.93, tint = 0 },
	{ x = 1231.5, z = -556.2, w = 16.3, h = 103.6, d = 10.0, rot = 3.122, tint = 7 },
	{ x = 206.9, z = -60.9, w = 10.7, h = 156.4, d = 21.5, rot = 5.625, tint = 9 },
	{ x = 1094.1, z = 823.2, w = 15.5, h = 174.5, d = 7.3, rot = 3.059, tint = 0 },
	{ x = -246.8, z = 156.0, w = 14.9, h = 145.0, d = 16.7, rot = 2.314, tint = 6 },
	{ x = -10.7, z = -153.3, w = 19.5, h = 178.5, d = 12.1, rot = 1.033, tint = 6 },
	{ x = -1314.1, z = -185.7, w = 14.2, h = 131.9, d = 16.2, rot = 4.782, tint = 5 },
	{ x = -642.1, z = -1053.5, w = 21.2, h = 98.1, d = 20.9, rot = 3.619, tint = 9 },
	{ x = 511.4, z = -1122.3, w = 12.2, h = 160.1, d = 11.4, rot = 2.085, tint = 0 },
	{ x = -226.4, z = 736.5, w = 13.9, h = 82.5, d = 11.6, rot = 0.577, tint = 6 },
	{ x = 224.9, z = 126.4, w = 11.2, h = 157.9, d = 14.0, rot = 5.88, tint = 2 },
	{ x = 1117.3, z = -746.8, w = 8.2, h = 127.9, d = 18.5, rot = 4.034, tint = 9 },
	{ x = 45.9, z = -1219.1, w = 16.1, h = 155.1, d = 19.4, rot = 2.983, tint = 4 },
	{ x = 436.8, z = 877.7, w = 16.7, h = 65.8, d = 15.5, rot = 6.182, tint = 7 },
	{ x = -720.3, z = -247.1, w = 14.9, h = 92.9, d = 15.7, rot = 1.595, tint = 6 },
	{ x = -438.1, z = 41.6, w = 12.3, h = 74.3, d = 17.2, rot = 4.39, tint = 0 },
	{ x = -604.7, z = 295.5, w = 19.0, h = 92.0, d = 13.3, rot = 1.738, tint = 6 },
	{ x = 414.1, z = 539.4, w = 6.2, h = 159.8, d = 20.5, rot = 2.269, tint = 8 },
	{ x = 178.6, z = -667.1, w = 15.5, h = 133.9, d = 8.8, rot = 2.341, tint = 7 },
	{ x = -555.2, z = -432.1, w = 8.6, h = 50.0, d = 17.1, rot = 0.31, tint = 1 },
	{ x = 180.9, z = -1444.2, w = 14.7, h = 71.6, d = 7.1, rot = 6.239, tint = 7 },
	{ x = 79.3, z = -1399.9, w = 17.2, h = 125.9, d = 21.7, rot = 1.569, tint = 9 },
	{ x = 158.6, z = -783.7, w = 10.5, h = 116.1, d = 6.2, rot = 1.341, tint = 5 },
	{ x = -551.2, z = 817.5, w = 19.5, h = 124.8, d = 7.4, rot = 4.204, tint = 3 },
	{ x = -395.9, z = 143.9, w = 11.1, h = 132.1, d = 10.3, rot = 0.099, tint = 5 },
	{ x = 576.9, z = 49.7, w = 10.3, h = 80.6, d = 20.8, rot = 1.175, tint = 8 },
	{ x = 1172.3, z = 466.9, w = 6.9, h = 65.1, d = 13.4, rot = 1.568, tint = 8 },
	{ x = 139.6, z = -287.1, w = 17.5, h = 41.9, d = 16.6, rot = 4.344, tint = 7 },
	{ x = -451.5, z = 1146.3, w = 19.4, h = 150.7, d = 9.7, rot = 5.055, tint = 2 },
	{ x = 714.4, z = -787.8, w = 12.7, h = 107.9, d = 16.0, rot = 3.045, tint = 4 },
	{ x = -103.2, z = 140.0, w = 18.4, h = 89.7, d = 8.8, rot = 2.213, tint = 2 },
	{ x = 417.3, z = -329.4, w = 20.5, h = 79.6, d = 12.9, rot = 0.827, tint = 9 },
	{ x = 100.7, z = 366.8, w = 6.9, h = 119.6, d = 16.3, rot = 4.651, tint = 9 },
	{ x = 366.0, z = 380.6, w = 21.2, h = 178.0, d = 9.8, rot = 2.791, tint = 9 },
}

W.BANK.arches = {
	{ x = 1267.4, z = 127.2, span = 24.8, h = 85.6, d = 19.0, rot = 3.349, tint = 6 },
	{ x = -957.8, z = -1082.5, span = 28.3, h = 56.6, d = 9.8, rot = 5.042, tint = 9 },
	{ x = 735.1, z = 660.5, span = 31.0, h = 62.3, d = 14.6, rot = 2.218, tint = 1 },
	{ x = 918.4, z = -51.7, span = 34.3, h = 69.8, d = 17.7, rot = 0.574, tint = 6 },
	{ x = 1383.2, z = -19.6, span = 38.3, h = 58.4, d = 12.1, rot = 0.043, tint = 1 },
	{ x = 573.7, z = 165.0, span = 27.9, h = 60.5, d = 11.6, rot = 3.935, tint = 0 },
	{ x = -386.4, z = 139.5, span = 24.9, h = 62.4, d = 13.0, rot = 4.223, tint = 0 },
	{ x = 1226.3, z = -755.6, span = 32.9, h = 55.9, d = 14.4, rot = 1.884, tint = 9 },
	{ x = 368.3, z = -111.6, span = 33.3, h = 73.0, d = 9.9, rot = 6.249, tint = 2 },
	{ x = -199.3, z = 277.9, span = 35.1, h = 87.2, d = 18.6, rot = 1.109, tint = 4 },
	{ x = -570.0, z = 741.7, span = 33.1, h = 78.5, d = 12.6, rot = 5.756, tint = 9 },
	{ x = -731.3, z = 213.9, span = 27.8, h = 71.2, d = 18.4, rot = 2.292, tint = 2 },
	{ x = 456.8, z = 653.8, span = 15.1, h = 76.0, d = 15.2, rot = 2.88, tint = 2 },
	{ x = 91.6, z = -1177.7, span = 27.8, h = 34.1, d = 11.4, rot = 2.363, tint = 4 },
	{ x = -603.5, z = -1083.0, span = 35.1, h = 86.8, d = 17.2, rot = 0.793, tint = 4 },
	{ x = 154.8, z = 60.9, span = 31.0, h = 50.0, d = 9.7, rot = 4.84, tint = 5 },
	{ x = 944.2, z = -1066.6, span = 34.3, h = 85.4, d = 8.2, rot = 2.031, tint = 8 },
	{ x = 521.9, z = 764.8, span = 30.6, h = 33.9, d = 10.8, rot = 3.84, tint = 9 },
	{ x = 563.8, z = 236.4, span = 33.1, h = 70.2, d = 13.6, rot = 5.497, tint = 7 },
	{ x = -1061.6, z = -728.5, span = 33.3, h = 51.8, d = 11.9, rot = 5.311, tint = 9 },
	{ x = 470.2, z = 716.4, span = 30.8, h = 60.6, d = 17.5, rot = 0.752, tint = 9 },
	{ x = -483.9, z = 237.7, span = 37.7, h = 50.4, d = 13.0, rot = 0.358, tint = 9 },
	{ x = -665.8, z = -474.7, span = 35.3, h = 40.3, d = 17.9, rot = 0.751, tint = 1 },
	{ x = 1017.9, z = -675.9, span = 22.5, h = 33.0, d = 9.4, rot = 5.417, tint = 0 },
	{ x = -1122.7, z = 17.5, span = 21.9, h = 76.2, d = 14.4, rot = 2.091, tint = 8 },
	{ x = 1089.3, z = 934.4, span = 30.3, h = 30.6, d = 11.4, rot = 6.181, tint = 3 },
	{ x = 92.4, z = -667.2, span = 34.4, h = 40.7, d = 13.7, rot = 0.367, tint = 9 },
	{ x = 23.9, z = 310.7, span = 18.5, h = 37.4, d = 19.8, rot = 1.073, tint = 4 },
	{ x = -317.7, z = -409.8, span = 39.5, h = 54.4, d = 13.2, rot = 0.531, tint = 8 },
	{ x = -641.7, z = 741.7, span = 18.7, h = 32.0, d = 16.4, rot = 1.256, tint = 6 },
	{ x = -457.7, z = -1040.6, span = 30.5, h = 73.3, d = 16.9, rot = 1.318, tint = 7 },
	{ x = 275.7, z = -39.8, span = 37.1, h = 70.5, d = 18.1, rot = 2.272, tint = 9 },
	{ x = -787.6, z = -248.3, span = 15.7, h = 88.8, d = 14.0, rot = 1.557, tint = 6 },
	{ x = -869.3, z = 453.2, span = 33.7, h = 34.1, d = 11.7, rot = 3.057, tint = 4 },
	{ x = -124.7, z = 1192.0, span = 29.3, h = 52.6, d = 13.3, rot = 0.998, tint = 1 },
	{ x = 486.6, z = -304.5, span = 37.3, h = 32.5, d = 12.1, rot = 0.48, tint = 6 },
	{ x = -225.0, z = -40.8, span = 26.9, h = 78.8, d = 17.0, rot = 4.059, tint = 5 },
	{ x = 210.3, z = 277.4, span = 24.2, h = 44.8, d = 13.5, rot = 0.402, tint = 0 },
	{ x = -74.8, z = -256.0, span = 16.7, h = 47.6, d = 13.4, rot = 5.596, tint = 4 },
	{ x = 55.0, z = 237.1, span = 21.8, h = 72.8, d = 11.6, rot = 3.549, tint = 1 },
	{ x = 730.3, z = 773.3, span = 20.9, h = 65.2, d = 8.3, rot = 6.233, tint = 4 },
	{ x = -257.2, z = -456.1, span = 29.4, h = 55.6, d = 18.2, rot = 6.012, tint = 5 },
	{ x = -278.6, z = -487.3, span = 25.4, h = 88.6, d = 12.8, rot = 1.25, tint = 9 },
	{ x = -43.4, z = -195.6, span = 33.4, h = 38.3, d = 9.9, rot = 4.51, tint = 5 },
	{ x = 1070.4, z = -964.0, span = 30.2, h = 83.4, d = 16.9, rot = 5.444, tint = 1 },
	{ x = -1139.2, z = -280.5, span = 25.9, h = 51.7, d = 19.2, rot = 3.629, tint = 5 },
	{ x = 218.9, z = 195.5, span = 38.8, h = 84.1, d = 17.6, rot = 4.925, tint = 1 },
	{ x = -313.4, z = -79.5, span = 25.7, h = 62.5, d = 9.6, rot = 1.027, tint = 2 },
	{ x = 892.8, z = -596.7, span = 30.1, h = 73.3, d = 18.1, rot = 1.769, tint = 7 },
	{ x = 560.2, z = -335.2, span = 35.9, h = 83.2, d = 16.1, rot = 1.359, tint = 4 },
	{ x = 835.4, z = 79.6, span = 30.5, h = 83.9, d = 14.0, rot = 3.877, tint = 6 },
	{ x = -412.7, z = 179.2, span = 39.8, h = 37.5, d = 15.7, rot = 5.724, tint = 3 },
	{ x = 526.3, z = -198.8, span = 28.9, h = 46.5, d = 16.4, rot = 0.168, tint = 6 },
	{ x = -105.6, z = 458.7, span = 19.7, h = 60.4, d = 10.5, rot = 4.995, tint = 5 },
	{ x = -811.9, z = 15.9, span = 34.2, h = 42.0, d = 17.1, rot = 4.461, tint = 8 },
	{ x = -1448.4, z = -122.5, span = 15.5, h = 63.7, d = 8.2, rot = 0.937, tint = 0 },
	{ x = -277.7, z = -774.2, span = 24.8, h = 46.9, d = 12.7, rot = 3.099, tint = 1 },
	{ x = -355.2, z = -203.6, span = 27.0, h = 37.3, d = 16.7, rot = 4.494, tint = 2 },
	{ x = 393.8, z = -679.0, span = 32.7, h = 70.5, d = 18.5, rot = 4.898, tint = 1 },
	{ x = -0.7, z = -301.3, span = 36.9, h = 59.7, d = 19.6, rot = 1.823, tint = 0 },
	{ x = -326.7, z = 295.7, span = 25.5, h = 45.0, d = 9.2, rot = 4.785, tint = 0 },
	{ x = 1068.4, z = 131.0, span = 22.9, h = 68.7, d = 13.7, rot = 5.079, tint = 5 },
	{ x = 286.6, z = -488.5, span = 18.2, h = 88.4, d = 12.9, rot = 5.934, tint = 9 },
	{ x = 475.6, z = 992.7, span = 30.0, h = 70.1, d = 11.9, rot = 1.316, tint = 1 },
	{ x = -503.8, z = 319.8, span = 37.2, h = 50.4, d = 16.2, rot = 5.924, tint = 1 },
	{ x = -516.4, z = 1068.5, span = 17.8, h = 30.8, d = 16.6, rot = 5.952, tint = 1 },
	{ x = 22.5, z = -435.2, span = 20.3, h = 31.5, d = 9.3, rot = 5.956, tint = 6 },
	{ x = -1068.3, z = -213.7, span = 28.9, h = 83.8, d = 17.2, rot = 2.976, tint = 7 },
	{ x = 204.5, z = 1443.1, span = 16.3, h = 32.8, d = 8.9, rot = 0.652, tint = 0 },
	{ x = 659.6, z = 60.9, span = 15.9, h = 46.6, d = 18.8, rot = 0.176, tint = 5 },
	{ x = 480.5, z = 179.8, span = 35.1, h = 44.7, d = 16.9, rot = 2.055, tint = 4 },
	{ x = 412.5, z = 914.3, span = 24.2, h = 39.1, d = 13.2, rot = 0.048, tint = 6 },
	{ x = -649.0, z = 901.0, span = 34.9, h = 63.9, d = 15.6, rot = 5.956, tint = 6 },
	{ x = 89.0, z = -638.3, span = 23.7, h = 63.8, d = 8.5, rot = 2.421, tint = 0 },
	{ x = 924.6, z = 229.2, span = 39.2, h = 81.1, d = 15.1, rot = 2.818, tint = 1 },
	{ x = -260.6, z = -200.3, span = 27.4, h = 80.8, d = 9.2, rot = 5.832, tint = 1 },
	{ x = -768.0, z = -263.4, span = 17.4, h = 46.1, d = 9.7, rot = 0.54, tint = 9 },
	{ x = 501.2, z = -433.6, span = 32.0, h = 44.6, d = 8.5, rot = 4.033, tint = 3 },
	{ x = 880.1, z = 26.4, span = 19.9, h = 45.6, d = 10.3, rot = 3.13, tint = 4 },
	{ x = -236.7, z = -434.9, span = 27.6, h = 70.3, d = 18.6, rot = 0.058, tint = 3 },
	{ x = -329.3, z = -748.6, span = 34.1, h = 77.6, d = 19.1, rot = 4.165, tint = 8 },
	{ x = -109.1, z = 467.5, span = 37.2, h = 33.9, d = 19.8, rot = 5.303, tint = 7 },
	{ x = 238.8, z = 565.2, span = 35.3, h = 89.5, d = 11.3, rot = 2.694, tint = 6 },
	{ x = 871.9, z = -375.0, span = 19.4, h = 62.5, d = 18.5, rot = 4.147, tint = 9 },
	{ x = -198.4, z = 1405.8, span = 26.5, h = 47.6, d = 9.2, rot = 0.899, tint = 3 },
	{ x = -528.0, z = -234.2, span = 26.8, h = 42.3, d = 9.9, rot = 3.262, tint = 1 },
	{ x = -39.9, z = -986.7, span = 31.3, h = 53.9, d = 17.2, rot = 1.251, tint = 4 },
	{ x = 1177.0, z = 749.4, span = 27.4, h = 59.0, d = 18.5, rot = 5.926, tint = 2 },
	{ x = -745.8, z = 1213.1, span = 15.6, h = 37.8, d = 12.4, rot = 3.6, tint = 5 },
	{ x = 425.5, z = -343.5, span = 35.3, h = 37.6, d = 15.0, rot = 3.112, tint = 1 },
	{ x = 1089.4, z = -874.1, span = 18.6, h = 32.1, d = 11.1, rot = 2.805, tint = 5 },
	{ x = -843.6, z = 405.0, span = 24.3, h = 85.8, d = 17.9, rot = 0.858, tint = 0 },
	{ x = -329.1, z = -445.3, span = 23.2, h = 89.8, d = 14.7, rot = 4.306, tint = 1 },
	{ x = -772.4, z = 672.8, span = 28.0, h = 55.3, d = 17.2, rot = 3.048, tint = 2 },
	{ x = -370.4, z = -640.4, span = 31.5, h = 37.6, d = 12.6, rot = 5.566, tint = 9 },
	{ x = -130.2, z = 884.2, span = 32.9, h = 51.7, d = 10.9, rot = 5.292, tint = 3 },
	{ x = 276.4, z = 142.1, span = 31.8, h = 54.4, d = 14.1, rot = 1.155, tint = 6 },
	{ x = 358.7, z = -21.3, span = 30.4, h = 50.3, d = 10.2, rot = 4.158, tint = 7 },
	{ x = 67.1, z = -192.3, span = 17.5, h = 88.9, d = 14.8, rot = 2.832, tint = 0 },
	{ x = -603.9, z = -1298.2, span = 24.5, h = 88.8, d = 9.0, rot = 2.521, tint = 0 },
	{ x = -993.6, z = 1057.6, span = 25.3, h = 58.1, d = 17.9, rot = 4.664, tint = 4 },
	{ x = -118.4, z = -1004.2, span = 26.2, h = 54.1, d = 10.6, rot = 2.912, tint = 8 },
	{ x = 481.2, z = -839.2, span = 38.0, h = 35.7, d = 12.8, rot = 2.601, tint = 7 },
	{ x = -797.9, z = 336.0, span = 15.1, h = 83.4, d = 11.9, rot = 1.468, tint = 6 },
	{ x = -28.1, z = -457.7, span = 23.4, h = 43.7, d = 18.6, rot = 5.711, tint = 6 },
	{ x = -1143.0, z = -119.8, span = 28.1, h = 35.9, d = 14.3, rot = 2.445, tint = 4 },
	{ x = -131.5, z = -266.5, span = 14.9, h = 83.9, d = 16.5, rot = 5.071, tint = 4 },
	{ x = 664.8, z = -506.7, span = 16.2, h = 63.4, d = 10.8, rot = 4.151, tint = 5 },
	{ x = 1353.5, z = 289.9, span = 34.2, h = 42.8, d = 16.0, rot = 5.726, tint = 4 },
	{ x = 948.0, z = -828.4, span = 27.5, h = 43.9, d = 9.0, rot = 2.041, tint = 4 },
	{ x = 339.6, z = -209.7, span = 19.9, h = 30.5, d = 18.7, rot = 6.154, tint = 1 },
	{ x = 1015.5, z = 422.2, span = 31.6, h = 59.3, d = 10.7, rot = 3.955, tint = 8 },
	{ x = 785.8, z = -75.8, span = 15.3, h = 33.3, d = 18.1, rot = 5.317, tint = 8 },
	{ x = -959.2, z = -810.2, span = 35.6, h = 62.3, d = 10.9, rot = 3.636, tint = 2 },
	{ x = -983.6, z = 770.7, span = 38.5, h = 30.1, d = 18.1, rot = 2.131, tint = 9 },
	{ x = -804.7, z = 287.0, span = 30.9, h = 85.8, d = 13.4, rot = 5.369, tint = 4 },
	{ x = -819.8, z = 473.3, span = 20.7, h = 89.3, d = 8.8, rot = 6.013, tint = 8 },
	{ x = 950.1, z = -859.2, span = 22.2, h = 38.0, d = 11.6, rot = 4.438, tint = 5 },
	{ x = -348.8, z = 872.9, span = 16.3, h = 40.9, d = 11.2, rot = 0.385, tint = 4 },
	{ x = -175.4, z = -20.7, span = 24.5, h = 48.4, d = 13.0, rot = 6.204, tint = 6 },
	{ x = 489.2, z = 0.5, span = 18.8, h = 89.9, d = 16.1, rot = 3.008, tint = 0 },
	{ x = -1143.6, z = -154.6, span = 35.1, h = 39.7, d = 11.8, rot = 2.832, tint = 8 },
	{ x = 436.5, z = 197.5, span = 36.9, h = 84.5, d = 15.5, rot = 2.652, tint = 8 },
	{ x = -304.0, z = -342.8, span = 14.4, h = 42.9, d = 16.9, rot = 4.21, tint = 1 },
	{ x = -451.1, z = -101.1, span = 20.8, h = 59.4, d = 17.9, rot = 2.106, tint = 6 },
	{ x = -163.1, z = 1328.3, span = 33.8, h = 82.6, d = 15.9, rot = 4.33, tint = 2 },
	{ x = 168.6, z = -497.7, span = 18.1, h = 74.3, d = 11.4, rot = 1.507, tint = 4 },
	{ x = -1226.8, z = -144.7, span = 39.6, h = 56.9, d = 9.5, rot = 2.666, tint = 0 },
	{ x = 307.7, z = -794.3, span = 32.0, h = 39.2, d = 9.0, rot = 1.813, tint = 1 },
	{ x = -1429.1, z = -274.0, span = 20.8, h = 61.7, d = 15.9, rot = 2.781, tint = 5 },
	{ x = 705.1, z = -490.9, span = 30.5, h = 58.9, d = 16.1, rot = 5.458, tint = 2 },
	{ x = 147.9, z = -1091.7, span = 17.6, h = 37.6, d = 17.7, rot = 5.108, tint = 5 },
	{ x = -672.2, z = -547.4, span = 18.4, h = 37.8, d = 14.1, rot = 1.745, tint = 8 },
	{ x = 571.7, z = 293.3, span = 17.9, h = 47.2, d = 8.3, rot = 3.664, tint = 6 },
	{ x = 121.9, z = -147.5, span = 24.6, h = 68.7, d = 10.9, rot = 5.482, tint = 1 },
	{ x = -728.7, z = 958.1, span = 21.4, h = 53.5, d = 8.0, rot = 1.972, tint = 3 },
	{ x = 695.4, z = -140.4, span = 38.8, h = 56.1, d = 15.5, rot = 2.181, tint = 7 },
	{ x = 620.1, z = 717.4, span = 34.3, h = 51.5, d = 15.6, rot = 2.633, tint = 9 },
	{ x = 302.1, z = -386.3, span = 33.3, h = 71.6, d = 19.9, rot = 0.042, tint = 8 },
	{ x = 52.1, z = -365.3, span = 31.3, h = 55.6, d = 9.0, rot = 0.289, tint = 5 },
	{ x = -887.7, z = -88.5, span = 30.0, h = 40.4, d = 11.1, rot = 2.423, tint = 2 },
	{ x = -361.6, z = 153.1, span = 19.3, h = 76.2, d = 17.7, rot = 5.972, tint = 5 },
	{ x = 336.0, z = -129.2, span = 35.8, h = 40.9, d = 8.8, rot = 1.346, tint = 8 },
	{ x = 1376.0, z = -37.4, span = 20.7, h = 67.2, d = 8.7, rot = 1.118, tint = 2 },
	{ x = -173.4, z = -680.8, span = 26.8, h = 65.9, d = 10.1, rot = 1.546, tint = 6 },
	{ x = -1170.4, z = -305.6, span = 26.5, h = 52.6, d = 16.7, rot = 2.286, tint = 4 },
	{ x = 299.8, z = 703.7, span = 39.8, h = 46.5, d = 8.8, rot = 2.007, tint = 3 },
	{ x = 1292.4, z = 140.1, span = 30.1, h = 81.9, d = 12.4, rot = 2.766, tint = 7 },
	{ x = -314.0, z = -1197.8, span = 33.4, h = 39.8, d = 9.5, rot = 5.633, tint = 5 },
	{ x = 534.3, z = 695.9, span = 29.7, h = 48.5, d = 11.5, rot = 2.522, tint = 6 },
	{ x = -119.4, z = -97.9, span = 35.4, h = 67.3, d = 11.9, rot = 3.343, tint = 5 },
	{ x = 710.8, z = 14.9, span = 28.5, h = 38.4, d = 13.3, rot = 5.608, tint = 0 },
	{ x = -849.5, z = -520.1, span = 29.0, h = 84.1, d = 19.7, rot = 1.184, tint = 2 },
	{ x = 542.4, z = 12.5, span = 30.7, h = 68.1, d = 15.6, rot = 1.903, tint = 9 },
	{ x = 1105.7, z = 423.8, span = 31.1, h = 79.5, d = 8.7, rot = 1.77, tint = 8 },
	{ x = -96.7, z = 278.4, span = 18.7, h = 60.5, d = 8.9, rot = 3.538, tint = 9 },
	{ x = -360.3, z = 419.0, span = 19.1, h = 34.4, d = 16.3, rot = 4.61, tint = 9 },
	{ x = 456.1, z = 628.5, span = 39.3, h = 31.3, d = 16.9, rot = 4.876, tint = 0 },
	{ x = -101.6, z = 1218.6, span = 14.4, h = 53.4, d = 8.1, rot = 5.849, tint = 5 },
	{ x = 158.0, z = -233.2, span = 19.6, h = 87.5, d = 18.0, rot = 3.094, tint = 4 },
	{ x = 256.6, z = -958.4, span = 37.4, h = 40.6, d = 11.7, rot = 1.875, tint = 5 },
	{ x = 1040.6, z = -144.7, span = 36.9, h = 30.9, d = 11.9, rot = 1.761, tint = 2 },
	{ x = -105.8, z = -111.0, span = 30.7, h = 78.4, d = 11.7, rot = 5.705, tint = 8 },
	{ x = -122.2, z = 1055.8, span = 15.6, h = 57.4, d = 10.2, rot = 1.106, tint = 7 },
	{ x = -514.9, z = -1104.0, span = 29.6, h = 68.6, d = 18.8, rot = 3.692, tint = 8 },
	{ x = -353.8, z = 197.7, span = 36.1, h = 36.8, d = 11.4, rot = 0.135, tint = 1 },
	{ x = -328.0, z = -1343.9, span = 33.5, h = 78.6, d = 16.1, rot = 5.28, tint = 2 },
	{ x = 136.9, z = 193.5, span = 29.6, h = 87.5, d = 13.2, rot = 3.933, tint = 6 },
	{ x = -553.2, z = -618.9, span = 19.5, h = 56.8, d = 14.7, rot = 6.2, tint = 1 },
	{ x = 525.3, z = 855.2, span = 32.8, h = 68.5, d = 19.5, rot = 2.587, tint = 5 },
}

W.BANK.deadTrees = {
	{ x = 796.4, z = 800.5, w = 8.2, h = 90.9, rot = 4.676, tint = 4 },
	{ x = -505.7, z = 83.5, w = 6.0, h = 57.7, rot = 2.748, tint = 4 },
	{ x = 660.1, z = -260.0, w = 8.5, h = 58.8, rot = 1.501, tint = 8 },
	{ x = -825.5, z = 685.0, w = 3.9, h = 85.9, rot = 4.885, tint = 4 },
	{ x = 424.5, z = -877.4, w = 4.4, h = 58.4, rot = 6.018, tint = 1 },
	{ x = 993.8, z = -16.1, w = 3.3, h = 30.8, rot = 5.543, tint = 7 },
	{ x = -123.2, z = -616.1, w = 9.9, h = 45.2, rot = 2.615, tint = 3 },
	{ x = 774.4, z = 934.9, w = 5.7, h = 31.9, rot = 2.849, tint = 0 },
	{ x = 261.3, z = -766.3, w = 3.4, h = 58.1, rot = 1.496, tint = 4 },
	{ x = 844.8, z = -630.6, w = 9.7, h = 70.2, rot = 6.04, tint = 2 },
	{ x = 168.0, z = 1091.0, w = 6.7, h = 88.2, rot = 0.138, tint = 6 },
	{ x = -767.3, z = -167.1, w = 3.2, h = 89.2, rot = 4.417, tint = 4 },
	{ x = -405.9, z = -1368.1, w = 3.1, h = 71.2, rot = 4.003, tint = 4 },
	{ x = 191.8, z = -299.5, w = 3.4, h = 50.7, rot = 2.123, tint = 5 },
	{ x = 1193.4, z = 40.6, w = 5.9, h = 65.9, rot = 4.408, tint = 0 },
	{ x = -404.4, z = -348.6, w = 3.4, h = 48.5, rot = 4.23, tint = 6 },
	{ x = 179.5, z = -394.9, w = 7.8, h = 58.0, rot = 3.057, tint = 2 },
	{ x = -384.5, z = -984.3, w = 5.5, h = 62.7, rot = 3.978, tint = 9 },
	{ x = 133.4, z = -850.6, w = 5.3, h = 32.0, rot = 4.19, tint = 8 },
	{ x = 25.6, z = 547.2, w = 6.5, h = 43.8, rot = 3.067, tint = 6 },
	{ x = -250.7, z = 64.5, w = 9.4, h = 79.3, rot = 4.564, tint = 5 },
	{ x = -33.2, z = 362.5, w = 6.5, h = 65.3, rot = 2.716, tint = 3 },
	{ x = -642.6, z = 771.9, w = 3.8, h = 51.9, rot = 5.55, tint = 8 },
	{ x = -955.1, z = -858.9, w = 3.4, h = 54.1, rot = 6.004, tint = 5 },
	{ x = 500.6, z = 1136.9, w = 7.1, h = 24.7, rot = 5.104, tint = 8 },
	{ x = -561.1, z = -162.2, w = 3.5, h = 44.2, rot = 5.128, tint = 3 },
	{ x = 979.9, z = 377.8, w = 4.6, h = 80.5, rot = 2.22, tint = 2 },
	{ x = -764.5, z = -509.0, w = 7.1, h = 45.1, rot = 5.454, tint = 2 },
	{ x = 59.6, z = -174.2, w = 4.4, h = 68.1, rot = 2.5, tint = 0 },
	{ x = -859.2, z = -443.4, w = 6.3, h = 89.3, rot = 1.472, tint = 5 },
	{ x = -194.0, z = 5.0, w = 9.1, h = 28.5, rot = 4.161, tint = 8 },
	{ x = -360.2, z = 1075.4, w = 5.4, h = 65.4, rot = 0.669, tint = 7 },
	{ x = 555.5, z = 608.6, w = 9.8, h = 65.9, rot = 1.766, tint = 9 },
	{ x = -153.8, z = -933.2, w = 8.8, h = 53.3, rot = 3.029, tint = 7 },
	{ x = -51.6, z = 358.0, w = 4.4, h = 73.5, rot = 4.683, tint = 1 },
	{ x = -939.7, z = 520.2, w = 4.8, h = 66.5, rot = 5.677, tint = 1 },
	{ x = -271.7, z = 608.0, w = 6.8, h = 51.9, rot = 1.704, tint = 6 },
	{ x = 434.3, z = -649.2, w = 6.9, h = 27.2, rot = 3.034, tint = 0 },
	{ x = -778.8, z = -415.8, w = 9.6, h = 87.8, rot = 0.933, tint = 2 },
	{ x = -588.2, z = -1137.0, w = 8.6, h = 50.2, rot = 4.296, tint = 0 },
	{ x = 206.5, z = -980.5, w = 9.3, h = 85.2, rot = 3.255, tint = 3 },
	{ x = 1361.3, z = -253.6, w = 4.5, h = 58.6, rot = 2.626, tint = 8 },
	{ x = 455.3, z = -1264.5, w = 3.1, h = 50.8, rot = 3.305, tint = 4 },
	{ x = 430.6, z = 318.0, w = 6.9, h = 74.1, rot = 5.629, tint = 4 },
	{ x = -335.9, z = 241.6, w = 4.0, h = 35.1, rot = 3.306, tint = 6 },
	{ x = 415.5, z = 257.6, w = 4.1, h = 51.0, rot = 1.684, tint = 5 },
	{ x = 513.6, z = -346.2, w = 3.2, h = 67.1, rot = 5.703, tint = 5 },
	{ x = -72.3, z = 1058.9, w = 5.3, h = 69.9, rot = 3.698, tint = 3 },
	{ x = 278.8, z = 1428.2, w = 6.6, h = 55.8, rot = 3.383, tint = 8 },
	{ x = 506.9, z = 556.5, w = 8.1, h = 39.8, rot = 4.282, tint = 9 },
	{ x = -520.9, z = -31.5, w = 10.0, h = 44.6, rot = 2.012, tint = 5 },
	{ x = -453.8, z = 285.5, w = 8.6, h = 62.8, rot = 2.729, tint = 0 },
	{ x = -802.1, z = 483.6, w = 6.5, h = 30.8, rot = 3.241, tint = 9 },
	{ x = 339.5, z = -673.9, w = 6.1, h = 44.5, rot = 3.783, tint = 9 },
	{ x = -313.4, z = 137.2, w = 5.9, h = 92.3, rot = 0.029, tint = 1 },
	{ x = 198.9, z = 43.9, w = 6.4, h = 43.5, rot = 0.715, tint = 5 },
	{ x = -221.9, z = 131.1, w = 7.4, h = 28.8, rot = 5.398, tint = 3 },
	{ x = 140.7, z = 275.1, w = 9.0, h = 63.3, rot = 5.81, tint = 5 },
	{ x = 362.7, z = 930.3, w = 3.3, h = 88.9, rot = 5.608, tint = 5 },
	{ x = 813.3, z = 256.1, w = 4.1, h = 63.3, rot = 1.363, tint = 8 },
	{ x = 675.6, z = 139.8, w = 7.3, h = 40.3, rot = 6.045, tint = 6 },
	{ x = 229.8, z = 1196.4, w = 4.5, h = 45.3, rot = 2.602, tint = 7 },
	{ x = -789.3, z = -649.3, w = 5.7, h = 88.0, rot = 4.106, tint = 4 },
	{ x = -1084.8, z = -598.8, w = 7.2, h = 87.8, rot = 0.522, tint = 7 },
	{ x = 446.6, z = -1060.5, w = 7.6, h = 38.3, rot = 2.243, tint = 3 },
	{ x = 670.0, z = -1101.2, w = 9.2, h = 49.0, rot = 2.508, tint = 3 },
	{ x = 674.3, z = 1258.7, w = 5.5, h = 60.7, rot = 5.522, tint = 5 },
	{ x = 539.4, z = -688.4, w = 7.4, h = 88.2, rot = 5.195, tint = 5 },
	{ x = -1230.3, z = 434.6, w = 4.1, h = 64.2, rot = 0.614, tint = 7 },
	{ x = -733.2, z = 1066.7, w = 7.9, h = 38.5, rot = 0.212, tint = 9 },
	{ x = -1008.6, z = 12.7, w = 4.4, h = 32.2, rot = 4.827, tint = 1 },
	{ x = 160.4, z = 261.8, w = 9.8, h = 54.4, rot = 4.18, tint = 9 },
	{ x = 605.6, z = -256.2, w = 8.0, h = 83.7, rot = 5.543, tint = 6 },
	{ x = 819.8, z = -1101.9, w = 8.8, h = 30.5, rot = 3.462, tint = 5 },
	{ x = -231.7, z = -1006.1, w = 9.4, h = 27.1, rot = 1.382, tint = 7 },
	{ x = -204.3, z = 1406.8, w = 8.9, h = 69.9, rot = 3.878, tint = 9 },
	{ x = -215.7, z = -384.3, w = 4.3, h = 39.4, rot = 3.639, tint = 8 },
	{ x = -1067.2, z = 74.4, w = 4.9, h = 72.8, rot = 2.792, tint = 3 },
	{ x = 245.9, z = 296.9, w = 8.9, h = 33.5, rot = 3.833, tint = 6 },
	{ x = -559.8, z = -219.3, w = 8.3, h = 27.5, rot = 5.257, tint = 0 },
	{ x = 961.8, z = -963.3, w = 5.4, h = 61.9, rot = 3.913, tint = 0 },
	{ x = 120.0, z = -1398.3, w = 5.4, h = 88.2, rot = 2.224, tint = 9 },
	{ x = -182.9, z = -446.9, w = 9.4, h = 85.5, rot = 3.37, tint = 5 },
	{ x = 235.8, z = 191.1, w = 6.1, h = 54.2, rot = 4.721, tint = 1 },
	{ x = -497.4, z = 191.0, w = 6.4, h = 63.0, rot = 4.851, tint = 3 },
	{ x = -111.1, z = -243.3, w = 8.0, h = 70.4, rot = 2.162, tint = 8 },
	{ x = 158.8, z = -7.0, w = 5.8, h = 49.3, rot = 3.425, tint = 1 },
	{ x = 643.8, z = -939.8, w = 9.8, h = 71.3, rot = 6.162, tint = 0 },
	{ x = -92.7, z = 523.5, w = 6.1, h = 62.3, rot = 6.188, tint = 1 },
	{ x = 78.1, z = 612.3, w = 6.6, h = 26.6, rot = 4.035, tint = 9 },
	{ x = 746.2, z = 196.1, w = 7.4, h = 81.1, rot = 4.76, tint = 9 },
	{ x = 1012.6, z = -510.8, w = 4.8, h = 40.7, rot = 4.871, tint = 7 },
	{ x = 307.6, z = 167.2, w = 5.2, h = 36.7, rot = 5.007, tint = 4 },
	{ x = 872.2, z = -16.7, w = 8.8, h = 66.9, rot = 0.136, tint = 9 },
	{ x = 1281.3, z = -148.2, w = 9.4, h = 59.0, rot = 5.368, tint = 1 },
	{ x = 719.9, z = 471.6, w = 6.4, h = 55.6, rot = 4.123, tint = 9 },
	{ x = -1142.4, z = 469.0, w = 4.8, h = 82.7, rot = 1.534, tint = 9 },
	{ x = 441.0, z = -367.9, w = 6.4, h = 47.5, rot = 2.88, tint = 9 },
	{ x = 11.2, z = -885.5, w = 4.8, h = 66.5, rot = 1.153, tint = 6 },
	{ x = 167.4, z = -4.2, w = 6.2, h = 86.2, rot = 3.059, tint = 3 },
	{ x = 376.9, z = -1260.2, w = 5.3, h = 53.4, rot = 5.023, tint = 4 },
	{ x = 781.1, z = -1019.8, w = 9.3, h = 43.7, rot = 4.089, tint = 6 },
	{ x = -281.1, z = -653.2, w = 7.2, h = 52.4, rot = 3.497, tint = 5 },
	{ x = 32.4, z = 169.3, w = 6.9, h = 84.5, rot = 1.597, tint = 6 },
	{ x = 691.2, z = -157.6, w = 4.9, h = 51.0, rot = 3.62, tint = 0 },
	{ x = 888.0, z = 461.2, w = 6.6, h = 76.1, rot = 0.669, tint = 9 },
	{ x = 531.4, z = -39.5, w = 7.2, h = 48.9, rot = 3.531, tint = 3 },
	{ x = -334.5, z = -1281.1, w = 3.9, h = 71.1, rot = 5.996, tint = 0 },
	{ x = 418.7, z = 153.8, w = 9.6, h = 36.3, rot = 2.9, tint = 7 },
	{ x = -1336.8, z = 436.5, w = 7.5, h = 95.5, rot = 5.068, tint = 0 },
	{ x = -128.9, z = 1441.0, w = 9.5, h = 35.6, rot = 4.393, tint = 0 },
	{ x = 752.8, z = -57.5, w = 3.9, h = 63.3, rot = 3.488, tint = 0 },
	{ x = 601.9, z = -158.9, w = 9.1, h = 73.8, rot = 2.068, tint = 5 },
	{ x = -843.3, z = 419.5, w = 3.6, h = 56.9, rot = 2.359, tint = 1 },
	{ x = 232.3, z = 770.6, w = 8.3, h = 35.0, rot = 2.378, tint = 9 },
	{ x = 984.4, z = -679.6, w = 8.7, h = 75.1, rot = 5.158, tint = 7 },
	{ x = 46.3, z = -1262.8, w = 3.5, h = 62.3, rot = 1.052, tint = 2 },
	{ x = 924.1, z = -696.9, w = 7.0, h = 45.9, rot = 3.693, tint = 9 },
	{ x = -498.8, z = 878.8, w = 9.9, h = 24.2, rot = 2.704, tint = 2 },
	{ x = -844.5, z = 427.5, w = 5.8, h = 59.7, rot = 5.021, tint = 2 },
	{ x = 235.3, z = -696.9, w = 3.1, h = 33.5, rot = 4.998, tint = 9 },
	{ x = -46.3, z = -976.9, w = 6.4, h = 81.7, rot = 1.81, tint = 7 },
	{ x = 154.3, z = -595.1, w = 5.4, h = 32.4, rot = 1.494, tint = 1 },
	{ x = -237.7, z = -85.5, w = 4.5, h = 35.6, rot = 0.995, tint = 5 },
	{ x = 104.7, z = 180.4, w = 3.7, h = 51.7, rot = 1.446, tint = 1 },
	{ x = -14.3, z = 831.9, w = 6.4, h = 48.6, rot = 6.131, tint = 4 },
	{ x = 392.5, z = -603.6, w = 7.1, h = 73.8, rot = 0.625, tint = 0 },
	{ x = 831.3, z = 661.3, w = 5.4, h = 75.8, rot = 0.795, tint = 1 },
	{ x = 260.6, z = 225.8, w = 3.2, h = 75.2, rot = 0.375, tint = 3 },
	{ x = 935.0, z = -361.8, w = 7.4, h = 63.4, rot = 3.044, tint = 3 },
	{ x = -123.9, z = 640.2, w = 7.2, h = 37.9, rot = 3.181, tint = 1 },
	{ x = -161.0, z = 23.4, w = 4.5, h = 47.3, rot = 4.996, tint = 6 },
	{ x = 108.5, z = -1014.2, w = 8.6, h = 34.7, rot = 5.266, tint = 5 },
	{ x = 121.4, z = 321.8, w = 3.2, h = 82.2, rot = 3.715, tint = 7 },
	{ x = 348.4, z = -758.4, w = 6.2, h = 68.3, rot = 3.512, tint = 2 },
	{ x = -912.1, z = -158.8, w = 8.8, h = 52.2, rot = 0.32, tint = 0 },
	{ x = -416.8, z = -284.1, w = 6.5, h = 68.9, rot = 4.296, tint = 4 },
	{ x = 168.1, z = 25.8, w = 7.7, h = 32.3, rot = 1.393, tint = 0 },
	{ x = 817.4, z = 684.3, w = 6.6, h = 28.4, rot = 5.196, tint = 9 },
	{ x = -603.8, z = -820.5, w = 8.2, h = 39.3, rot = 1.696, tint = 0 },
	{ x = -119.6, z = -137.9, w = 5.1, h = 95.3, rot = 6.242, tint = 7 },
	{ x = 1247.7, z = -465.6, w = 3.7, h = 65.9, rot = 3.035, tint = 6 },
	{ x = 826.3, z = -991.8, w = 7.6, h = 89.7, rot = 0.2, tint = 3 },
	{ x = 2.6, z = 452.3, w = 8.7, h = 90.4, rot = 3.28, tint = 0 },
	{ x = 74.9, z = -927.1, w = 5.9, h = 56.9, rot = 4.11, tint = 3 },
	{ x = 720.0, z = 315.5, w = 4.0, h = 32.2, rot = 0.629, tint = 5 },
	{ x = 245.4, z = 877.0, w = 8.0, h = 89.5, rot = 2.531, tint = 2 },
	{ x = 185.9, z = 258.3, w = 5.6, h = 56.0, rot = 0.27, tint = 7 },
	{ x = -652.6, z = -527.1, w = 6.3, h = 77.9, rot = 0.16, tint = 4 },
	{ x = -1359.5, z = 7.6, w = 9.7, h = 71.0, rot = 3.498, tint = 7 },
	{ x = 579.3, z = 892.4, w = 8.8, h = 56.9, rot = 0.907, tint = 5 },
	{ x = -327.9, z = -919.9, w = 5.4, h = 67.1, rot = 0.149, tint = 1 },
	{ x = -425.1, z = 1171.1, w = 9.1, h = 76.9, rot = 2.295, tint = 7 },
	{ x = 571.1, z = 547.2, w = 7.8, h = 48.1, rot = 4.482, tint = 9 },
	{ x = 1258.1, z = 730.4, w = 6.1, h = 87.2, rot = 3.565, tint = 3 },
	{ x = -1434.5, z = -92.5, w = 9.3, h = 76.9, rot = 4.902, tint = 4 },
	{ x = 455.3, z = 874.9, w = 7.6, h = 56.8, rot = 0.048, tint = 6 },
	{ x = -203.5, z = -136.1, w = 8.4, h = 50.7, rot = 3.277, tint = 1 },
	{ x = -102.2, z = 1271.9, w = 9.9, h = 31.1, rot = 3.466, tint = 1 },
	{ x = -422.5, z = -207.4, w = 4.8, h = 45.1, rot = 2.383, tint = 9 },
	{ x = -143.6, z = -283.2, w = 6.5, h = 40.8, rot = 5.617, tint = 8 },
	{ x = 190.6, z = -738.3, w = 9.1, h = 64.7, rot = 4.977, tint = 4 },
	{ x = 944.8, z = -761.2, w = 5.6, h = 69.3, rot = 2.585, tint = 5 },
	{ x = 450.0, z = -223.6, w = 3.3, h = 30.1, rot = 4.454, tint = 7 },
	{ x = 476.6, z = -167.6, w = 5.7, h = 72.4, rot = 1.118, tint = 8 },
	{ x = 925.8, z = -270.4, w = 7.7, h = 30.1, rot = 2.491, tint = 9 },
	{ x = 1148.8, z = -620.4, w = 8.0, h = 81.4, rot = 0.311, tint = 5 },
	{ x = 445.2, z = 953.5, w = 3.0, h = 40.2, rot = 4.684, tint = 1 },
	{ x = -340.3, z = -967.0, w = 5.0, h = 88.1, rot = 3.908, tint = 9 },
	{ x = 535.7, z = -886.5, w = 5.0, h = 28.7, rot = 2.098, tint = 0 },
	{ x = -274.0, z = 1123.7, w = 6.4, h = 65.6, rot = 5.872, tint = 2 },
	{ x = 340.8, z = 384.0, w = 6.2, h = 73.8, rot = 3.039, tint = 5 },
	{ x = 54.9, z = 577.3, w = 8.3, h = 83.6, rot = 0.434, tint = 4 },
	{ x = 868.1, z = -1029.4, w = 5.7, h = 80.5, rot = 2.253, tint = 2 },
	{ x = -70.1, z = 1245.3, w = 4.1, h = 84.3, rot = 6.057, tint = 8 },
	{ x = 230.8, z = -127.6, w = 9.7, h = 39.6, rot = 3.34, tint = 0 },
	{ x = -14.9, z = -611.7, w = 8.6, h = 90.9, rot = 5.804, tint = 2 },
	{ x = -877.6, z = -1077.8, w = 3.4, h = 41.6, rot = 1.178, tint = 2 },
	{ x = -590.0, z = -432.3, w = 5.3, h = 34.6, rot = 5.683, tint = 8 },
	{ x = 599.7, z = -646.9, w = 6.7, h = 84.1, rot = 3.828, tint = 3 },
	{ x = 1092.9, z = 384.1, w = 5.0, h = 54.5, rot = 0.591, tint = 5 },
	{ x = -507.2, z = 340.7, w = 3.5, h = 87.4, rot = 5.392, tint = 8 },
	{ x = -862.5, z = -28.8, w = 8.8, h = 39.9, rot = 4.715, tint = 4 },
	{ x = -348.3, z = -178.0, w = 6.9, h = 60.1, rot = 3.467, tint = 9 },
	{ x = -948.1, z = 485.9, w = 3.3, h = 70.4, rot = 3.682, tint = 2 },
	{ x = -1286.7, z = 61.3, w = 8.4, h = 36.1, rot = 2.82, tint = 9 },
	{ x = 204.9, z = -15.2, w = 9.5, h = 64.5, rot = 2.657, tint = 3 },
	{ x = 233.1, z = 11.9, w = 5.5, h = 60.7, rot = 1.267, tint = 7 },
	{ x = -192.6, z = 237.1, w = 5.8, h = 56.5, rot = 4.966, tint = 9 },
	{ x = 800.7, z = 182.4, w = 4.9, h = 54.1, rot = 5.061, tint = 6 },
	{ x = 666.7, z = 1215.1, w = 3.5, h = 82.6, rot = 4.265, tint = 5 },
	{ x = -1221.2, z = 266.2, w = 6.4, h = 83.4, rot = 5.578, tint = 4 },
	{ x = 784.1, z = -261.7, w = 3.2, h = 43.8, rot = 3.459, tint = 4 },
	{ x = -1107.3, z = -540.9, w = 3.9, h = 71.2, rot = 1.667, tint = 4 },
	{ x = 547.3, z = 629.3, w = 5.2, h = 33.8, rot = 4.791, tint = 1 },
	{ x = 588.8, z = -489.1, w = 8.8, h = 64.7, rot = 6.218, tint = 4 },
	{ x = 340.9, z = -396.9, w = 5.9, h = 55.7, rot = 2.988, tint = 7 },
	{ x = 761.0, z = 492.1, w = 4.5, h = 88.9, rot = 2.441, tint = 0 },
	{ x = -560.4, z = 739.9, w = 8.7, h = 78.3, rot = 4.553, tint = 7 },
	{ x = 848.3, z = 221.1, w = 9.0, h = 63.4, rot = 4.87, tint = 1 },
	{ x = -975.9, z = -1065.8, w = 4.0, h = 48.4, rot = 2.892, tint = 0 },
	{ x = -810.4, z = -1156.1, w = 6.2, h = 44.5, rot = 0.615, tint = 9 },
	{ x = -1168.9, z = -464.7, w = 4.9, h = 46.4, rot = 6.225, tint = 8 },
	{ x = -27.8, z = -540.0, w = 6.1, h = 93.6, rot = 2.395, tint = 7 },
	{ x = 564.0, z = -1095.0, w = 8.2, h = 27.8, rot = 4.815, tint = 1 },
	{ x = 570.4, z = 49.2, w = 5.6, h = 49.2, rot = 1.948, tint = 9 },
	{ x = 250.5, z = 1011.3, w = 3.5, h = 61.6, rot = 6.259, tint = 6 },
	{ x = 663.0, z = 288.9, w = 3.4, h = 89.5, rot = 5.465, tint = 5 },
	{ x = 137.4, z = -473.2, w = 4.3, h = 46.5, rot = 3.39, tint = 0 },
	{ x = 606.0, z = 342.1, w = 7.6, h = 74.9, rot = 5.625, tint = 9 },
	{ x = 396.4, z = 614.6, w = 4.5, h = 69.8, rot = 5.885, tint = 4 },
	{ x = 895.7, z = -19.9, w = 4.0, h = 27.4, rot = 5.01, tint = 7 },
	{ x = -432.1, z = 1021.5, w = 5.7, h = 27.7, rot = 4.249, tint = 9 },
	{ x = -882.8, z = -926.3, w = 6.2, h = 84.1, rot = 1.374, tint = 8 },
	{ x = -186.3, z = -201.0, w = 3.1, h = 41.8, rot = 3.706, tint = 1 },
	{ x = -255.5, z = -20.8, w = 9.3, h = 64.6, rot = 4.649, tint = 7 },
	{ x = 791.7, z = -975.7, w = 5.2, h = 82.5, rot = 5.036, tint = 9 },
	{ x = -630.0, z = 237.6, w = 9.3, h = 48.2, rot = 0.656, tint = 9 },
	{ x = -473.8, z = 273.5, w = 8.4, h = 92.4, rot = 4.372, tint = 4 },
	{ x = 125.7, z = -272.3, w = 6.8, h = 35.7, rot = 6.137, tint = 1 },
	{ x = 360.2, z = -188.5, w = 3.1, h = 65.2, rot = 4.801, tint = 2 },
	{ x = -1173.0, z = 256.9, w = 8.1, h = 72.4, rot = 4.183, tint = 3 },
	{ x = 213.7, z = -330.8, w = 7.7, h = 63.8, rot = 5.926, tint = 2 },
	{ x = 1166.0, z = -533.6, w = 3.0, h = 39.6, rot = 3.987, tint = 1 },
	{ x = 597.1, z = -1234.2, w = 8.3, h = 35.2, rot = 0.165, tint = 0 },
	{ x = 518.5, z = -67.4, w = 3.9, h = 69.7, rot = 5.354, tint = 9 },
	{ x = -276.0, z = -923.6, w = 8.8, h = 63.5, rot = 4.151, tint = 8 },
	{ x = -412.3, z = -1153.0, w = 7.0, h = 80.1, rot = 4.357, tint = 9 },
	{ x = -343.7, z = -423.8, w = 5.0, h = 76.7, rot = 1.863, tint = 6 },
	{ x = -899.9, z = 608.6, w = 4.8, h = 42.7, rot = 4.052, tint = 3 },
	{ x = 611.0, z = 1029.2, w = 6.6, h = 28.8, rot = 5.864, tint = 4 },
	{ x = -129.8, z = 1217.7, w = 9.3, h = 27.2, rot = 2.574, tint = 7 },
	{ x = -941.1, z = 103.6, w = 6.2, h = 52.4, rot = 1.911, tint = 7 },
	{ x = -526.8, z = -477.6, w = 9.3, h = 82.6, rot = 2.363, tint = 2 },
	{ x = 130.3, z = 783.7, w = 7.8, h = 66.7, rot = 4.751, tint = 4 },
	{ x = 462.1, z = 105.8, w = 9.2, h = 65.0, rot = 5.706, tint = 7 },
	{ x = 417.8, z = 250.4, w = 4.0, h = 79.8, rot = 3.92, tint = 5 },
	{ x = -904.7, z = -1010.2, w = 5.9, h = 80.3, rot = 0.261, tint = 6 },
	{ x = 290.2, z = 351.1, w = 5.1, h = 36.0, rot = 4.35, tint = 4 },
	{ x = 1018.8, z = -704.8, w = 7.7, h = 70.7, rot = 0.94, tint = 0 },
	{ x = -992.2, z = -186.1, w = 6.2, h = 28.4, rot = 1.927, tint = 3 },
	{ x = 363.4, z = -1206.3, w = 5.4, h = 33.2, rot = 4.827, tint = 4 },
	{ x = 298.3, z = 209.8, w = 8.5, h = 35.3, rot = 2.6, tint = 1 },
	{ x = -363.0, z = 255.7, w = 3.1, h = 95.7, rot = 5.168, tint = 7 },
	{ x = 27.0, z = -1374.4, w = 9.0, h = 41.6, rot = 4.113, tint = 1 },
	{ x = -1128.0, z = 489.7, w = 5.8, h = 93.9, rot = 2.417, tint = 8 },
	{ x = 277.2, z = 577.1, w = 4.9, h = 72.9, rot = 1.152, tint = 3 },
	{ x = -754.7, z = 1.2, w = 4.0, h = 28.1, rot = 3.156, tint = 1 },
	{ x = -61.2, z = 596.7, w = 6.6, h = 55.4, rot = 2.698, tint = 7 },
	{ x = 136.4, z = 205.6, w = 6.3, h = 67.1, rot = 4.635, tint = 1 },
}

W.BANK.wrecks = {
	{ x = 211.7, z = 42.5, w = 24.0, h = 17.9, d = 41.5, rot = 2.636, tint = 4 },
	{ x = -302.0, z = 201.1, w = 10.1, h = 7.8, d = 40.4, rot = 2.993, tint = 0 },
	{ x = 617.7, z = 1131.2, w = 32.2, h = 8.2, d = 47.4, rot = 4.574, tint = 5 },
	{ x = -1257.9, z = -62.2, w = 31.6, h = 11.7, d = 32.0, rot = 4.857, tint = 0 },
	{ x = 1435.1, z = -89.4, w = 10.0, h = 11.6, d = 37.8, rot = 2.404, tint = 4 },
	{ x = -505.0, z = -254.9, w = 32.3, h = 6.5, d = 42.0, rot = 4.485, tint = 7 },
	{ x = -1100.1, z = 4.0, w = 24.2, h = 7.0, d = 51.2, rot = 0.272, tint = 5 },
	{ x = 129.2, z = -851.5, w = 21.4, h = 10.8, d = 22.9, rot = 5.864, tint = 9 },
	{ x = -158.4, z = 1173.6, w = 10.5, h = 9.7, d = 49.6, rot = 5.198, tint = 8 },
	{ x = 1306.2, z = -408.6, w = 33.6, h = 16.5, d = 41.9, rot = 5.324, tint = 2 },
	{ x = 159.2, z = -1221.7, w = 27.4, h = 10.4, d = 32.2, rot = 1.944, tint = 8 },
	{ x = -1055.5, z = 633.5, w = 29.0, h = 11.2, d = 25.3, rot = 0.621, tint = 2 },
	{ x = -128.5, z = -1002.9, w = 13.8, h = 10.7, d = 44.6, rot = 5.756, tint = 1 },
	{ x = 511.4, z = 608.7, w = 21.4, h = 15.9, d = 44.6, rot = 1.46, tint = 3 },
	{ x = -726.5, z = 629.0, w = 25.0, h = 16.8, d = 16.7, rot = 5.725, tint = 9 },
	{ x = 519.6, z = 1070.7, w = 14.3, h = 11.2, d = 21.1, rot = 4.077, tint = 0 },
	{ x = 61.0, z = -887.8, w = 13.1, h = 17.1, d = 22.6, rot = 6.257, tint = 5 },
	{ x = 221.8, z = -193.0, w = 19.1, h = 12.0, d = 23.3, rot = 1.451, tint = 5 },
	{ x = -666.1, z = 1251.2, w = 15.7, h = 13.8, d = 32.9, rot = 4.985, tint = 8 },
	{ x = -2.2, z = 697.5, w = 15.7, h = 12.1, d = 35.6, rot = 1.292, tint = 3 },
	{ x = 1240.3, z = -211.9, w = 30.8, h = 12.8, d = 37.2, rot = 5.146, tint = 3 },
	{ x = -88.6, z = 143.1, w = 31.0, h = 11.9, d = 44.4, rot = 3.532, tint = 2 },
	{ x = -574.2, z = 1009.3, w = 26.5, h = 14.7, d = 43.7, rot = 2.932, tint = 4 },
	{ x = 433.1, z = 630.6, w = 25.4, h = 17.7, d = 42.5, rot = 0.093, tint = 9 },
	{ x = 559.6, z = 323.4, w = 32.0, h = 8.3, d = 23.1, rot = 0.134, tint = 3 },
	{ x = 1162.2, z = 280.7, w = 12.1, h = 13.2, d = 49.8, rot = 0.891, tint = 4 },
	{ x = 309.7, z = -1143.1, w = 10.9, h = 11.2, d = 34.2, rot = 5.095, tint = 6 },
	{ x = 498.3, z = 348.2, w = 25.9, h = 9.6, d = 19.1, rot = 5.664, tint = 3 },
	{ x = 601.1, z = -668.2, w = 18.8, h = 12.4, d = 40.5, rot = 1.55, tint = 5 },
	{ x = 432.5, z = -231.9, w = 15.2, h = 7.3, d = 35.7, rot = 4.289, tint = 5 },
	{ x = -188.5, z = -29.3, w = 19.0, h = 9.5, d = 36.6, rot = 0.363, tint = 4 },
	{ x = -197.8, z = 1232.2, w = 25.4, h = 14.0, d = 43.2, rot = 0.307, tint = 9 },
	{ x = -745.5, z = 770.1, w = 13.5, h = 16.3, d = 16.4, rot = 4.908, tint = 8 },
	{ x = 791.5, z = 315.2, w = 13.9, h = 6.4, d = 30.4, rot = 4.024, tint = 9 },
	{ x = 1115.7, z = -555.8, w = 16.2, h = 8.2, d = 42.5, rot = 4.53, tint = 1 },
	{ x = 651.6, z = -1054.2, w = 20.6, h = 17.5, d = 25.0, rot = 3.156, tint = 4 },
	{ x = -527.2, z = -133.2, w = 31.3, h = 12.3, d = 38.5, rot = 0.962, tint = 2 },
	{ x = -793.2, z = 163.8, w = 24.2, h = 16.5, d = 48.3, rot = 5.608, tint = 3 },
	{ x = -811.5, z = -698.1, w = 23.1, h = 11.7, d = 32.3, rot = 4.086, tint = 8 },
	{ x = -1286.6, z = -160.9, w = 29.9, h = 9.8, d = 43.4, rot = 4.659, tint = 1 },
	{ x = -422.2, z = 7.0, w = 24.6, h = 7.4, d = 25.2, rot = 0.641, tint = 7 },
	{ x = -777.3, z = 1061.2, w = 21.4, h = 14.7, d = 28.7, rot = 4.232, tint = 2 },
	{ x = 1343.9, z = -251.8, w = 20.7, h = 8.3, d = 42.9, rot = 3.582, tint = 3 },
	{ x = 267.3, z = 233.5, w = 17.7, h = 10.6, d = 44.0, rot = 2.341, tint = 2 },
	{ x = -928.4, z = -209.0, w = 14.0, h = 9.1, d = 43.1, rot = 3.783, tint = 6 },
	{ x = -914.9, z = 157.6, w = 20.7, h = 7.9, d = 27.0, rot = 2.035, tint = 7 },
	{ x = 255.4, z = -1138.9, w = 15.5, h = 14.7, d = 40.8, rot = 5.058, tint = 8 },
	{ x = -242.0, z = 1383.0, w = 33.4, h = 9.4, d = 28.5, rot = 4.867, tint = 0 },
	{ x = 67.0, z = -670.9, w = 21.9, h = 15.6, d = 50.6, rot = 6.223, tint = 3 },
	{ x = -1282.8, z = 683.6, w = 22.3, h = 8.7, d = 24.3, rot = 0.017, tint = 6 },
	{ x = -680.1, z = 52.9, w = 17.0, h = 13.5, d = 47.1, rot = 1.337, tint = 3 },
	{ x = 63.6, z = -492.1, w = 32.2, h = 7.1, d = 43.6, rot = 4.807, tint = 7 },
	{ x = 526.3, z = -333.8, w = 23.7, h = 7.9, d = 41.5, rot = 5.353, tint = 7 },
	{ x = -278.2, z = 54.2, w = 17.3, h = 12.0, d = 22.2, rot = 2.281, tint = 6 },
	{ x = -295.7, z = -938.0, w = 29.9, h = 6.6, d = 29.3, rot = 5.296, tint = 3 },
	{ x = -356.2, z = -621.6, w = 12.6, h = 7.0, d = 29.8, rot = 5.326, tint = 9 },
	{ x = -182.0, z = -336.1, w = 22.0, h = 13.8, d = 45.2, rot = 4.416, tint = 8 },
	{ x = -346.8, z = -957.9, w = 23.6, h = 11.0, d = 22.6, rot = 5.401, tint = 5 },
	{ x = -671.5, z = -4.3, w = 15.6, h = 15.7, d = 44.7, rot = 1.219, tint = 9 },
	{ x = 262.2, z = -732.8, w = 29.2, h = 12.4, d = 36.1, rot = 3.817, tint = 6 },
	{ x = 1172.2, z = 204.8, w = 19.6, h = 15.3, d = 17.2, rot = 5.3, tint = 9 },
	{ x = -940.8, z = 650.0, w = 14.6, h = 10.6, d = 20.6, rot = 4.319, tint = 4 },
	{ x = -313.7, z = -228.0, w = 12.6, h = 17.8, d = 44.5, rot = 0.988, tint = 9 },
	{ x = -522.5, z = 1141.6, w = 32.9, h = 6.7, d = 49.0, rot = 1.685, tint = 0 },
	{ x = -566.6, z = -155.8, w = 29.0, h = 7.9, d = 44.0, rot = 2.166, tint = 8 },
	{ x = -242.1, z = 306.8, w = 17.1, h = 9.0, d = 47.7, rot = 1.417, tint = 8 },
	{ x = 186.5, z = 100.9, w = 33.5, h = 7.8, d = 37.0, rot = 5.833, tint = 6 },
	{ x = 896.8, z = -751.1, w = 29.1, h = 9.0, d = 36.8, rot = 0.644, tint = 7 },
	{ x = -766.8, z = 695.4, w = 31.9, h = 10.4, d = 36.3, rot = 0.505, tint = 0 },
	{ x = -271.5, z = -648.8, w = 24.3, h = 17.5, d = 43.9, rot = 3.417, tint = 6 },
	{ x = -782.9, z = -944.0, w = 32.8, h = 11.3, d = 37.2, rot = 2.907, tint = 7 },
	{ x = -233.9, z = 81.3, w = 26.2, h = 16.3, d = 43.1, rot = 2.052, tint = 5 },
	{ x = -853.9, z = 552.9, w = 20.6, h = 15.9, d = 25.1, rot = 4.473, tint = 2 },
	{ x = 265.9, z = -1281.4, w = 15.3, h = 12.6, d = 44.0, rot = 2.352, tint = 5 },
	{ x = 80.0, z = 389.1, w = 31.1, h = 7.7, d = 21.1, rot = 4.955, tint = 8 },
	{ x = 940.3, z = -347.7, w = 10.9, h = 7.2, d = 48.4, rot = 3.299, tint = 9 },
	{ x = -105.0, z = 199.6, w = 22.5, h = 7.3, d = 40.0, rot = 2.402, tint = 0 },
	{ x = 495.8, z = -84.2, w = 23.3, h = 12.7, d = 22.9, rot = 5.052, tint = 7 },
	{ x = 293.9, z = 360.7, w = 27.2, h = 8.4, d = 24.9, rot = 3.625, tint = 5 },
	{ x = 809.8, z = 2.4, w = 10.2, h = 12.5, d = 46.7, rot = 2.168, tint = 0 },
	{ x = -546.4, z = 835.5, w = 32.8, h = 8.5, d = 31.0, rot = 5.877, tint = 5 },
	{ x = -869.0, z = 1074.1, w = 33.7, h = 12.2, d = 20.8, rot = 1.437, tint = 7 },
	{ x = -266.9, z = 645.2, w = 29.3, h = 12.5, d = 33.4, rot = 2.757, tint = 2 },
	{ x = -363.6, z = -239.0, w = 14.7, h = 16.7, d = 50.4, rot = 5.685, tint = 8 },
	{ x = -965.1, z = -509.1, w = 23.7, h = 13.1, d = 25.0, rot = 5.627, tint = 1 },
	{ x = -322.6, z = -995.3, w = 24.4, h = 12.4, d = 37.6, rot = 0.377, tint = 9 },
	{ x = 38.2, z = -466.6, w = 31.6, h = 17.1, d = 21.0, rot = 6.182, tint = 7 },
	{ x = -298.4, z = 242.1, w = 12.0, h = 17.3, d = 35.5, rot = 4.658, tint = 5 },
	{ x = -88.1, z = 624.0, w = 33.2, h = 11.7, d = 39.1, rot = 4.27, tint = 8 },
	{ x = -1434.2, z = 104.3, w = 27.9, h = 6.1, d = 38.9, rot = 5.094, tint = 2 },
	{ x = -733.8, z = -544.5, w = 31.3, h = 6.5, d = 24.0, rot = 4.506, tint = 0 },
	{ x = 296.3, z = -800.2, w = 29.0, h = 11.3, d = 33.3, rot = 3.9, tint = 5 },
	{ x = -425.6, z = 268.3, w = 21.0, h = 8.5, d = 43.6, rot = 6.007, tint = 0 },
	{ x = -600.7, z = -1072.9, w = 14.8, h = 8.0, d = 18.4, rot = 3.341, tint = 7 },
	{ x = 1257.3, z = -654.9, w = 32.7, h = 15.1, d = 20.2, rot = 4.872, tint = 6 },
	{ x = -328.6, z = -502.2, w = 27.3, h = 17.3, d = 22.3, rot = 3.879, tint = 6 },
	{ x = -1160.1, z = -15.6, w = 13.4, h = 8.9, d = 46.4, rot = 5.047, tint = 2 },
	{ x = -148.3, z = 27.8, w = 30.9, h = 9.8, d = 17.7, rot = 2.995, tint = 5 },
	{ x = 136.8, z = -315.9, w = 12.4, h = 17.2, d = 39.5, rot = 5.244, tint = 8 },
	{ x = 1431.3, z = 37.2, w = 19.1, h = 11.1, d = 29.2, rot = 3.638, tint = 8 },
	{ x = 168.3, z = 120.9, w = 26.4, h = 10.8, d = 50.5, rot = 1.408, tint = 1 },
	{ x = 180.7, z = -957.3, w = 25.1, h = 9.9, d = 47.3, rot = 1.293, tint = 0 },
	{ x = 185.0, z = 129.3, w = 27.1, h = 11.7, d = 21.8, rot = 1.4, tint = 3 },
	{ x = -278.8, z = -208.2, w = 26.3, h = 11.9, d = 38.0, rot = 1.391, tint = 8 },
	{ x = -87.4, z = 308.4, w = 22.5, h = 13.3, d = 37.7, rot = 1.559, tint = 1 },
	{ x = 518.9, z = -1153.8, w = 26.5, h = 17.8, d = 50.6, rot = 0.555, tint = 1 },
	{ x = 67.8, z = 258.2, w = 27.2, h = 6.5, d = 42.5, rot = 2.2, tint = 7 },
	{ x = -160.1, z = 432.9, w = 30.5, h = 17.0, d = 29.5, rot = 2.651, tint = 9 },
	{ x = 675.1, z = -230.6, w = 31.5, h = 9.7, d = 25.8, rot = 1.642, tint = 7 },
	{ x = 259.7, z = -162.5, w = 20.9, h = 17.5, d = 49.9, rot = 2.334, tint = 3 },
	{ x = -531.3, z = 125.9, w = 16.3, h = 9.0, d = 47.9, rot = 5.097, tint = 2 },
	{ x = 186.8, z = -923.3, w = 31.4, h = 16.8, d = 41.4, rot = 1.546, tint = 9 },
	{ x = -163.5, z = -450.0, w = 14.2, h = 11.1, d = 44.6, rot = 0.747, tint = 6 },
	{ x = 582.2, z = 402.6, w = 22.7, h = 16.4, d = 51.8, rot = 5.397, tint = 3 },
	{ x = -268.4, z = -55.4, w = 11.0, h = 13.9, d = 48.4, rot = 5.069, tint = 6 },
	{ x = 670.4, z = -611.2, w = 22.7, h = 9.1, d = 33.7, rot = 2.869, tint = 8 },
	{ x = 50.4, z = -957.2, w = 18.4, h = 16.7, d = 33.2, rot = 4.594, tint = 5 },
	{ x = -511.8, z = 225.8, w = 26.9, h = 16.0, d = 37.7, rot = 1.93, tint = 5 },
	{ x = 664.2, z = 339.0, w = 17.9, h = 16.0, d = 39.7, rot = 1.203, tint = 0 },
	{ x = -168.6, z = 623.1, w = 15.9, h = 16.8, d = 23.7, rot = 4.831, tint = 5 },
	{ x = 329.4, z = 746.0, w = 21.6, h = 7.3, d = 40.3, rot = 1.258, tint = 3 },
	{ x = 36.6, z = 941.8, w = 11.0, h = 16.1, d = 25.1, rot = 0.128, tint = 0 },
	{ x = -79.3, z = 219.1, w = 14.5, h = 13.4, d = 37.2, rot = 2.528, tint = 3 },
	{ x = -312.3, z = 50.0, w = 23.3, h = 18.0, d = 22.0, rot = 0.457, tint = 6 },
	{ x = 69.5, z = 694.2, w = 22.0, h = 12.0, d = 29.8, rot = 1.269, tint = 5 },
	{ x = 638.6, z = 661.5, w = 33.4, h = 14.9, d = 50.1, rot = 3.768, tint = 7 },
	{ x = 127.6, z = 887.4, w = 18.0, h = 13.1, d = 51.3, rot = 5.722, tint = 1 },
	{ x = 305.3, z = 92.8, w = 29.6, h = 8.9, d = 34.6, rot = 1.46, tint = 2 },
	{ x = 506.6, z = -271.6, w = 27.6, h = 7.4, d = 45.2, rot = 0.923, tint = 1 },
	{ x = -123.6, z = -119.2, w = 21.4, h = 6.3, d = 33.7, rot = 4.725, tint = 2 },
	{ x = -213.4, z = -219.5, w = 30.2, h = 18.0, d = 40.2, rot = 1.965, tint = 9 },
	{ x = 592.6, z = -1283.4, w = 10.2, h = 12.2, d = 36.1, rot = 1.645, tint = 7 },
	{ x = 8.3, z = -301.5, w = 17.4, h = 14.5, d = 26.3, rot = 2.213, tint = 2 },
	{ x = 449.2, z = 270.5, w = 27.8, h = 7.2, d = 19.7, rot = 0.552, tint = 3 },
	{ x = 233.3, z = 1188.7, w = 18.9, h = 16.2, d = 33.2, rot = 4.678, tint = 5 },
	{ x = -306.0, z = -14.2, w = 27.8, h = 7.5, d = 25.0, rot = 4.84, tint = 3 },
	{ x = 174.3, z = -719.5, w = 29.6, h = 10.3, d = 28.8, rot = 3.88, tint = 9 },
	{ x = -411.4, z = 237.5, w = 17.4, h = 14.5, d = 38.3, rot = 0.1, tint = 4 },
	{ x = 1208.0, z = -418.1, w = 15.5, h = 9.3, d = 31.3, rot = 1.503, tint = 0 },
	{ x = -514.8, z = -521.0, w = 12.6, h = 12.9, d = 28.7, rot = 0.807, tint = 7 },
	{ x = 505.0, z = -1244.0, w = 31.3, h = 13.1, d = 42.9, rot = 1.416, tint = 4 },
	{ x = -689.6, z = 320.1, w = 22.7, h = 14.3, d = 49.7, rot = 5.454, tint = 7 },
	{ x = 1156.0, z = 427.2, w = 21.5, h = 9.4, d = 48.2, rot = 1.239, tint = 0 },
	{ x = 40.3, z = 411.0, w = 27.3, h = 8.5, d = 26.9, rot = 0.092, tint = 2 },
	{ x = 150.3, z = 156.3, w = 11.3, h = 14.0, d = 22.0, rot = 0.748, tint = 7 },
	{ x = 456.0, z = -413.2, w = 27.0, h = 9.2, d = 44.3, rot = 6.026, tint = 4 },
	{ x = 553.8, z = -231.0, w = 26.9, h = 11.9, d = 21.1, rot = 3.047, tint = 0 },
	{ x = 547.9, z = 15.3, w = 27.5, h = 14.0, d = 40.0, rot = 2.388, tint = 4 },
	{ x = -106.2, z = -107.3, w = 20.4, h = 14.1, d = 46.9, rot = 2.666, tint = 6 },
	{ x = -34.1, z = 149.0, w = 12.2, h = 8.1, d = 30.2, rot = 4.384, tint = 5 },
	{ x = 645.0, z = -1264.7, w = 13.6, h = 9.1, d = 18.6, rot = 4.025, tint = 0 },
	{ x = -35.2, z = -182.6, w = 17.3, h = 16.6, d = 42.2, rot = 5.752, tint = 6 },
	{ x = 767.8, z = 430.5, w = 17.6, h = 7.0, d = 18.5, rot = 0.103, tint = 8 },
	{ x = 1110.4, z = -739.0, w = 29.7, h = 12.3, d = 27.1, rot = 3.408, tint = 7 },
	{ x = -331.3, z = 328.7, w = 31.8, h = 13.3, d = 42.1, rot = 0.816, tint = 6 },
	{ x = 956.8, z = -769.3, w = 18.8, h = 6.7, d = 45.6, rot = 0.993, tint = 4 },
	{ x = 1100.3, z = -351.5, w = 20.4, h = 14.1, d = 52.0, rot = 5.257, tint = 3 },
	{ x = 378.7, z = 238.5, w = 15.9, h = 15.3, d = 17.3, rot = 4.607, tint = 8 },
	{ x = 49.1, z = -1419.3, w = 20.0, h = 9.2, d = 26.0, rot = 3.064, tint = 7 },
	{ x = 191.3, z = -23.1, w = 22.2, h = 8.3, d = 50.8, rot = 3.675, tint = 2 },
	{ x = -193.3, z = 358.7, w = 14.9, h = 16.2, d = 29.6, rot = 5.875, tint = 7 },
	{ x = 272.8, z = -1161.8, w = 18.7, h = 11.2, d = 46.7, rot = 2.298, tint = 2 },
	{ x = -799.5, z = 608.6, w = 31.3, h = 11.9, d = 17.0, rot = 2.862, tint = 2 },
	{ x = -483.0, z = 275.0, w = 26.4, h = 11.4, d = 48.7, rot = 2.535, tint = 5 },
	{ x = 195.3, z = 1005.8, w = 20.1, h = 13.9, d = 45.7, rot = 4.803, tint = 7 },
	{ x = 496.6, z = -466.6, w = 27.1, h = 8.3, d = 37.4, rot = 5.42, tint = 5 },
	{ x = 97.5, z = 1337.2, w = 29.3, h = 10.1, d = 34.9, rot = 1.02, tint = 3 },
	{ x = -172.1, z = -104.7, w = 18.9, h = 16.8, d = 45.9, rot = 3.592, tint = 3 },
	{ x = -796.4, z = -33.8, w = 20.5, h = 8.5, d = 29.6, rot = 0.666, tint = 0 },
	{ x = 111.5, z = 526.2, w = 31.6, h = 15.9, d = 40.9, rot = 5.201, tint = 5 },
	{ x = 636.1, z = 350.0, w = 31.3, h = 10.6, d = 36.2, rot = 4.45, tint = 0 },
	{ x = 346.7, z = 682.8, w = 19.4, h = 16.6, d = 38.7, rot = 0.027, tint = 8 },
	{ x = 455.7, z = -1238.4, w = 30.8, h = 8.6, d = 26.5, rot = 5.648, tint = 6 },
	{ x = -138.6, z = 1018.5, w = 31.6, h = 11.2, d = 27.7, rot = 0.769, tint = 5 },
	{ x = -1102.1, z = 358.6, w = 10.5, h = 11.4, d = 39.0, rot = 6.223, tint = 9 },
	{ x = 323.5, z = -259.0, w = 27.9, h = 17.6, d = 16.6, rot = 4.584, tint = 7 },
	{ x = 975.6, z = -711.6, w = 12.8, h = 17.0, d = 35.3, rot = 2.325, tint = 5 },
	{ x = -159.4, z = -16.7, w = 32.9, h = 15.0, d = 17.0, rot = 2.873, tint = 5 },
	{ x = 12.2, z = 439.1, w = 20.7, h = 13.3, d = 25.3, rot = 4.139, tint = 6 },
	{ x = -606.5, z = -10.0, w = 18.1, h = 12.0, d = 19.4, rot = 1.716, tint = 2 },
	{ x = 664.2, z = -429.6, w = 17.6, h = 7.6, d = 18.8, rot = 3.382, tint = 9 },
	{ x = -139.3, z = -718.7, w = 11.4, h = 9.1, d = 37.8, rot = 2.644, tint = 9 },
	{ x = -298.4, z = 276.1, w = 19.2, h = 13.9, d = 25.0, rot = 5.074, tint = 8 },
	{ x = 223.1, z = -379.4, w = 17.6, h = 9.7, d = 17.5, rot = 0.67, tint = 7 },
	{ x = 847.1, z = -171.0, w = 20.3, h = 14.5, d = 20.6, rot = 2.243, tint = 7 },
	{ x = 894.1, z = -307.4, w = 31.1, h = 9.4, d = 38.1, rot = 5.838, tint = 8 },
	{ x = 985.5, z = 366.4, w = 14.3, h = 10.8, d = 44.0, rot = 3.065, tint = 7 },
	{ x = -395.8, z = -1379.6, w = 10.1, h = 7.7, d = 27.1, rot = 4.773, tint = 1 },
	{ x = 506.9, z = 1216.5, w = 12.8, h = 7.7, d = 16.5, rot = 1.78, tint = 4 },
	{ x = 145.0, z = -1031.7, w = 24.3, h = 14.9, d = 25.7, rot = 3.089, tint = 1 },
}

W.BANK.lamps = {
	{ x = 881.2, z = -630.7, h = 38.6, rot = 1.204, tint = 7 },
	{ x = 333.2, z = 664.5, h = 22.7, rot = 5.97, tint = 2 },
	{ x = 1318.9, z = 536.0, h = 29.7, rot = 2.591, tint = 2 },
	{ x = 759.6, z = 481.6, h = 18.7, rot = 1.669, tint = 1 },
	{ x = -474.3, z = 129.0, h = 36.3, rot = 0.499, tint = 4 },
	{ x = -1268.6, z = 88.4, h = 23.6, rot = 1.999, tint = 2 },
	{ x = 286.6, z = 151.8, h = 20.4, rot = 0.004, tint = 6 },
	{ x = 246.4, z = 880.7, h = 37.9, rot = 2.824, tint = 6 },
	{ x = -266.6, z = -375.6, h = 35.1, rot = 2.949, tint = 9 },
	{ x = -1238.0, z = -535.7, h = 35.4, rot = 3.685, tint = 8 },
	{ x = 7.6, z = -1361.1, h = 21.6, rot = 5.707, tint = 6 },
	{ x = 156.5, z = 460.1, h = 36.2, rot = 0.254, tint = 0 },
	{ x = -929.2, z = -698.2, h = 32.1, rot = 5.34, tint = 2 },
	{ x = 165.6, z = -308.5, h = 28.9, rot = 0.505, tint = 0 },
	{ x = 599.6, z = 57.1, h = 35.6, rot = 5.081, tint = 4 },
	{ x = -113.5, z = -350.2, h = 24.4, rot = 6.048, tint = 5 },
	{ x = -809.7, z = -1031.8, h = 29.3, rot = 0.842, tint = 7 },
	{ x = 311.5, z = 1307.8, h = 23.0, rot = 4.223, tint = 2 },
	{ x = 1020.7, z = 273.7, h = 37.8, rot = 0.271, tint = 6 },
	{ x = 1028.8, z = -833.9, h = 30.8, rot = 6.232, tint = 8 },
	{ x = -387.5, z = 159.1, h = 35.4, rot = 1.563, tint = 2 },
	{ x = 667.6, z = -228.1, h = 28.4, rot = 5.162, tint = 7 },
	{ x = 210.9, z = -1174.7, h = 26.3, rot = 4.335, tint = 8 },
	{ x = -481.0, z = 608.1, h = 21.3, rot = 1.923, tint = 9 },
	{ x = -765.9, z = -95.8, h = 35.0, rot = 1.211, tint = 0 },
	{ x = 58.1, z = 504.0, h = 21.9, rot = 5.59, tint = 1 },
	{ x = 0.7, z = -274.7, h = 27.2, rot = 6.07, tint = 9 },
	{ x = -158.8, z = 79.6, h = 29.3, rot = 1.766, tint = 6 },
	{ x = -648.6, z = -569.3, h = 18.6, rot = 3.353, tint = 2 },
	{ x = -379.0, z = -43.2, h = 26.9, rot = 2.164, tint = 4 },
	{ x = -263.9, z = -397.2, h = 32.4, rot = 3.005, tint = 9 },
	{ x = 812.8, z = 712.9, h = 24.9, rot = 5.607, tint = 2 },
	{ x = 128.8, z = 144.0, h = 18.9, rot = 1.163, tint = 0 },
	{ x = 1129.4, z = -815.2, h = 31.5, rot = 5.403, tint = 6 },
	{ x = 464.6, z = -681.1, h = 39.2, rot = 3.048, tint = 6 },
	{ x = -54.2, z = 634.9, h = 18.2, rot = 5.627, tint = 9 },
	{ x = -275.5, z = 300.4, h = 34.8, rot = 3.771, tint = 4 },
	{ x = -658.3, z = 10.9, h = 38.9, rot = 4.919, tint = 5 },
	{ x = -470.3, z = -136.5, h = 35.2, rot = 5.145, tint = 4 },
	{ x = 153.8, z = 141.3, h = 37.9, rot = 0.335, tint = 4 },
	{ x = 317.6, z = 306.7, h = 19.8, rot = 2.011, tint = 4 },
	{ x = 934.5, z = -127.1, h = 24.2, rot = 4.458, tint = 7 },
	{ x = -11.8, z = 487.6, h = 38.6, rot = 0.748, tint = 3 },
	{ x = 793.2, z = -32.7, h = 27.0, rot = 5.297, tint = 5 },
	{ x = -29.7, z = 476.5, h = 18.2, rot = 0.655, tint = 3 },
	{ x = 1223.0, z = -245.6, h = 28.9, rot = 4.967, tint = 8 },
	{ x = -1313.0, z = 540.6, h = 24.9, rot = 5.875, tint = 2 },
	{ x = -492.9, z = -306.6, h = 28.7, rot = 4.959, tint = 0 },
	{ x = -556.4, z = 770.9, h = 34.1, rot = 5.035, tint = 9 },
	{ x = -543.7, z = 278.6, h = 28.0, rot = 1.617, tint = 7 },
	{ x = 217.8, z = -334.9, h = 37.9, rot = 2.427, tint = 8 },
	{ x = -24.3, z = 802.9, h = 29.8, rot = 5.608, tint = 7 },
	{ x = -416.3, z = -1233.8, h = 18.6, rot = 2.126, tint = 4 },
	{ x = 89.2, z = 693.9, h = 36.1, rot = 1.251, tint = 5 },
	{ x = -598.3, z = -472.5, h = 29.7, rot = 1.943, tint = 8 },
	{ x = -7.0, z = -231.8, h = 39.0, rot = 6.112, tint = 2 },
	{ x = 77.0, z = -630.3, h = 25.8, rot = 3.531, tint = 6 },
	{ x = -62.0, z = 670.2, h = 26.1, rot = 6.198, tint = 0 },
	{ x = 642.7, z = 139.7, h = 28.6, rot = 4.152, tint = 9 },
	{ x = 85.7, z = 427.7, h = 34.8, rot = 6.083, tint = 7 },
	{ x = 310.6, z = 931.8, h = 37.3, rot = 5.731, tint = 1 },
	{ x = -1000.0, z = 336.5, h = 34.3, rot = 3.98, tint = 3 },
	{ x = 271.7, z = 759.0, h = 33.3, rot = 2.465, tint = 7 },
	{ x = 899.4, z = -81.3, h = 22.9, rot = 1.64, tint = 5 },
	{ x = 1138.9, z = -445.9, h = 34.8, rot = 2.976, tint = 6 },
	{ x = 576.9, z = -389.0, h = 20.1, rot = 3.73, tint = 7 },
	{ x = 196.0, z = 164.8, h = 24.4, rot = 3.089, tint = 9 },
	{ x = -277.0, z = 10.7, h = 35.2, rot = 5.393, tint = 9 },
	{ x = -196.5, z = 399.4, h = 23.7, rot = 3.44, tint = 1 },
	{ x = 244.5, z = 777.1, h = 20.3, rot = 5.761, tint = 9 },
	{ x = 707.5, z = -279.5, h = 28.1, rot = 1.713, tint = 8 },
	{ x = 116.2, z = 319.6, h = 38.3, rot = 4.934, tint = 5 },
	{ x = -326.4, z = -355.8, h = 24.0, rot = 2.626, tint = 2 },
	{ x = 557.9, z = -343.0, h = 19.4, rot = 4.457, tint = 1 },
	{ x = -330.3, z = -179.3, h = 31.3, rot = 6.214, tint = 7 },
	{ x = -474.1, z = -10.6, h = 18.3, rot = 3.882, tint = 4 },
	{ x = 761.5, z = -143.4, h = 38.3, rot = 5.085, tint = 2 },
	{ x = 271.9, z = 61.4, h = 27.4, rot = 1.358, tint = 3 },
	{ x = 593.9, z = 820.0, h = 26.5, rot = 0.709, tint = 9 },
	{ x = 224.6, z = 51.2, h = 25.2, rot = 3.901, tint = 8 },
	{ x = 328.8, z = 461.7, h = 33.9, rot = 0.207, tint = 5 },
	{ x = 464.7, z = 673.7, h = 25.5, rot = 0.824, tint = 5 },
	{ x = 589.1, z = 428.6, h = 39.1, rot = 4.596, tint = 0 },
	{ x = 163.7, z = -124.0, h = 28.7, rot = 1.548, tint = 2 },
	{ x = 135.3, z = -846.1, h = 30.0, rot = 3.722, tint = 6 },
	{ x = 494.9, z = 1197.8, h = 32.3, rot = 0.587, tint = 9 },
	{ x = 1178.1, z = -758.8, h = 26.5, rot = 4.079, tint = 6 },
	{ x = 985.0, z = -1037.1, h = 27.3, rot = 3.865, tint = 6 },
	{ x = 175.9, z = -27.7, h = 26.4, rot = 5.221, tint = 0 },
	{ x = 209.2, z = -1436.8, h = 21.0, rot = 2.533, tint = 5 },
	{ x = -19.1, z = -1426.4, h = 37.7, rot = 4.225, tint = 2 },
	{ x = 448.4, z = 25.6, h = 35.7, rot = 4.854, tint = 6 },
	{ x = 454.7, z = -38.4, h = 30.5, rot = 4.464, tint = 1 },
	{ x = -762.4, z = -598.3, h = 25.8, rot = 2.181, tint = 3 },
	{ x = -1234.6, z = 525.8, h = 23.4, rot = 0.849, tint = 9 },
	{ x = -213.1, z = 1217.9, h = 23.1, rot = 4.103, tint = 8 },
	{ x = 504.9, z = 692.8, h = 26.3, rot = 4.341, tint = 3 },
	{ x = -257.0, z = 308.2, h = 18.3, rot = 2.097, tint = 1 },
	{ x = 291.2, z = 1175.6, h = 27.1, rot = 4.379, tint = 7 },
	{ x = 348.4, z = -453.0, h = 37.3, rot = 1.033, tint = 0 },
	{ x = -630.2, z = -120.8, h = 35.4, rot = 5.796, tint = 0 },
	{ x = 1234.8, z = 692.3, h = 18.1, rot = 3.104, tint = 0 },
	{ x = -192.1, z = -53.2, h = 28.2, rot = 4.492, tint = 9 },
	{ x = 261.0, z = -124.2, h = 37.0, rot = 4.086, tint = 8 },
	{ x = -369.9, z = 304.4, h = 25.2, rot = 5.069, tint = 7 },
	{ x = -560.5, z = -869.9, h = 34.8, rot = 0.878, tint = 2 },
	{ x = 616.6, z = -247.1, h = 19.2, rot = 5.734, tint = 5 },
	{ x = 892.8, z = 708.8, h = 38.5, rot = 5.697, tint = 0 },
	{ x = 650.5, z = 1015.3, h = 28.8, rot = 3.47, tint = 0 },
	{ x = 222.4, z = 24.6, h = 27.4, rot = 6.062, tint = 0 },
	{ x = 1142.1, z = -48.2, h = 31.7, rot = 4.242, tint = 4 },
	{ x = -556.9, z = -813.4, h = 32.2, rot = 1.645, tint = 0 },
	{ x = -74.0, z = 395.0, h = 33.7, rot = 2.395, tint = 1 },
	{ x = 137.0, z = -497.6, h = 20.3, rot = 5.377, tint = 3 },
	{ x = -175.6, z = -834.4, h = 39.3, rot = 5.538, tint = 4 },
	{ x = -692.1, z = 348.6, h = 37.9, rot = 2.474, tint = 2 },
	{ x = -458.3, z = 938.6, h = 24.5, rot = 1.149, tint = 1 },
	{ x = 64.6, z = -515.7, h = 29.1, rot = 5.044, tint = 2 },
	{ x = 508.4, z = -261.0, h = 30.1, rot = 1.296, tint = 1 },
	{ x = 379.8, z = 292.9, h = 29.8, rot = 3.903, tint = 2 },
	{ x = -1427.4, z = -180.0, h = 38.9, rot = 0.861, tint = 3 },
	{ x = -253.9, z = -659.6, h = 20.6, rot = 4.815, tint = 4 },
	{ x = 136.2, z = -273.7, h = 26.0, rot = 6.014, tint = 4 },
	{ x = -701.1, z = -706.7, h = 32.9, rot = 5.693, tint = 3 },
	{ x = -49.8, z = -1072.6, h = 36.8, rot = 4.479, tint = 1 },
	{ x = 312.3, z = -412.8, h = 18.0, rot = 1.15, tint = 6 },
	{ x = 145.9, z = 89.8, h = 20.1, rot = 5.859, tint = 6 },
	{ x = -301.2, z = -464.5, h = 26.2, rot = 2.539, tint = 6 },
	{ x = -969.4, z = -697.1, h = 33.4, rot = 0.057, tint = 9 },
	{ x = -488.6, z = 843.2, h = 38.9, rot = 1.336, tint = 6 },
	{ x = 345.4, z = 743.6, h = 31.8, rot = 0.206, tint = 7 },
	{ x = 54.7, z = 222.8, h = 27.1, rot = 2.052, tint = 6 },
	{ x = 909.8, z = 555.3, h = 23.6, rot = 1.095, tint = 3 },
	{ x = -568.8, z = 14.6, h = 35.0, rot = 4.647, tint = 5 },
	{ x = 1015.8, z = -838.7, h = 20.1, rot = 4.333, tint = 2 },
	{ x = 29.3, z = 1053.2, h = 39.1, rot = 5.831, tint = 9 },
	{ x = -337.8, z = -997.9, h = 20.5, rot = 5.138, tint = 2 },
	{ x = 1309.3, z = 103.7, h = 19.7, rot = 4.727, tint = 0 },
	{ x = 773.7, z = -1182.0, h = 39.5, rot = 3.26, tint = 5 },
	{ x = 559.7, z = 126.9, h = 30.1, rot = 2.33, tint = 0 },
	{ x = -205.6, z = 857.9, h = 24.5, rot = 0.089, tint = 3 },
	{ x = 660.4, z = 450.8, h = 33.5, rot = 1.128, tint = 0 },
	{ x = -1416.7, z = 289.5, h = 23.9, rot = 2.947, tint = 4 },
	{ x = -249.9, z = 1341.5, h = 21.7, rot = 5.834, tint = 2 },
	{ x = -534.1, z = -368.0, h = 28.1, rot = 0.631, tint = 6 },
	{ x = 668.3, z = 81.9, h = 29.0, rot = 3.883, tint = 0 },
	{ x = 476.8, z = -416.7, h = 35.4, rot = 1.516, tint = 4 },
	{ x = 724.4, z = -984.0, h = 32.9, rot = 4.879, tint = 0 },
	{ x = -423.3, z = 307.0, h = 36.6, rot = 2.764, tint = 9 },
	{ x = 888.7, z = -1012.0, h = 31.2, rot = 0.95, tint = 1 },
}

W.BANK.walls = {
	{ x = -135.9, z = -595.3, w = 64.0, h = 19.8, d = 7.6, rot = 0.549, tint = 6 },
	{ x = -141.7, z = -563.6, w = 92.3, h = 12.1, d = 13.9, rot = 5.748, tint = 1 },
	{ x = 83.2, z = -1211.0, w = 61.6, h = 15.6, d = 9.9, rot = 0.43, tint = 6 },
	{ x = 226.3, z = 459.3, w = 50.0, h = 10.8, d = 8.8, rot = 4.719, tint = 5 },
	{ x = 648.9, z = -589.2, w = 117.2, h = 21.3, d = 7.8, rot = 4.804, tint = 2 },
	{ x = -560.7, z = 162.8, w = 67.7, h = 17.4, d = 8.2, rot = 0.975, tint = 7 },
	{ x = 301.6, z = -890.3, w = 73.3, h = 22.6, d = 13.0, rot = 0.084, tint = 1 },
	{ x = 420.1, z = -397.8, w = 94.8, h = 15.0, d = 14.3, rot = 0.574, tint = 9 },
	{ x = 577.9, z = -116.0, w = 118.2, h = 10.9, d = 8.0, rot = 2.54, tint = 5 },
	{ x = 345.1, z = 1243.2, w = 32.3, h = 11.5, d = 10.1, rot = 2.215, tint = 7 },
	{ x = -920.2, z = -394.9, w = 56.0, h = 23.7, d = 15.1, rot = 1.025, tint = 7 },
	{ x = 382.0, z = 114.8, w = 87.6, h = 6.1, d = 14.9, rot = 1.459, tint = 6 },
	{ x = -120.6, z = 1142.2, w = 118.8, h = 9.2, d = 15.0, rot = 4.211, tint = 4 },
	{ x = 758.1, z = 334.9, w = 84.1, h = 8.8, d = 12.8, rot = 1.328, tint = 3 },
	{ x = -736.0, z = -435.6, w = 115.8, h = 17.8, d = 15.4, rot = 5.164, tint = 2 },
	{ x = 263.2, z = 113.8, w = 38.9, h = 21.7, d = 7.2, rot = 0.854, tint = 5 },
	{ x = -167.1, z = -52.3, w = 94.3, h = 10.8, d = 15.7, rot = 5.77, tint = 7 },
	{ x = 1106.2, z = 434.1, w = 116.8, h = 17.5, d = 7.0, rot = 5.848, tint = 0 },
	{ x = -38.3, z = 215.3, w = 108.5, h = 21.2, d = 11.2, rot = 1.839, tint = 8 },
	{ x = 798.0, z = 246.0, w = 108.9, h = 8.9, d = 14.2, rot = 3.224, tint = 8 },
	{ x = 501.3, z = 665.2, w = 46.5, h = 18.4, d = 14.0, rot = 0.959, tint = 9 },
	{ x = -166.2, z = 1269.6, w = 80.2, h = 8.0, d = 8.5, rot = 0.479, tint = 0 },
	{ x = -129.8, z = 100.9, w = 70.5, h = 21.7, d = 15.2, rot = 4.216, tint = 1 },
	{ x = 960.2, z = 803.9, w = 86.6, h = 9.4, d = 12.4, rot = 2.126, tint = 3 },
	{ x = 21.2, z = -148.8, w = 111.2, h = 8.6, d = 13.1, rot = 2.703, tint = 3 },
	{ x = -1146.4, z = 197.5, w = 81.9, h = 24.8, d = 7.1, rot = 0.913, tint = 4 },
	{ x = -410.9, z = -48.5, w = 63.3, h = 7.4, d = 12.4, rot = 6.262, tint = 3 },
	{ x = -63.8, z = 163.3, w = 87.3, h = 21.2, d = 11.3, rot = 0.486, tint = 6 },
	{ x = -85.3, z = 563.9, w = 108.2, h = 6.4, d = 15.2, rot = 3.79, tint = 1 },
	{ x = 234.7, z = -1307.4, w = 35.6, h = 23.5, d = 12.3, rot = 4.398, tint = 2 },
	{ x = 474.8, z = -192.5, w = 44.6, h = 18.0, d = 9.7, rot = 4.002, tint = 1 },
	{ x = -71.4, z = -267.9, w = 100.5, h = 12.9, d = 10.9, rot = 3.217, tint = 5 },
	{ x = 75.1, z = 872.8, w = 68.9, h = 15.8, d = 14.2, rot = 1.367, tint = 0 },
	{ x = 154.2, z = -195.2, w = 32.0, h = 20.5, d = 13.9, rot = 1.693, tint = 2 },
	{ x = -173.1, z = 125.6, w = 47.5, h = 18.5, d = 12.8, rot = 5.514, tint = 7 },
	{ x = -389.9, z = -551.5, w = 37.8, h = 16.6, d = 12.8, rot = 2.056, tint = 8 },
	{ x = -425.0, z = 1174.5, w = 110.5, h = 8.8, d = 7.2, rot = 4.509, tint = 0 },
	{ x = -1009.6, z = -417.9, w = 48.4, h = 20.7, d = 7.5, rot = 4.458, tint = 8 },
	{ x = 303.2, z = 207.4, w = 84.9, h = 25.9, d = 14.1, rot = 0.534, tint = 6 },
	{ x = 102.1, z = -281.0, w = 32.5, h = 23.1, d = 12.4, rot = 0.734, tint = 8 },
	{ x = -334.8, z = 59.4, w = 108.4, h = 14.9, d = 15.2, rot = 2.624, tint = 0 },
	{ x = 1248.7, z = 12.5, w = 106.0, h = 22.6, d = 12.9, rot = 2.213, tint = 2 },
	{ x = -396.5, z = -608.6, w = 109.4, h = 14.9, d = 12.5, rot = 4.427, tint = 7 },
	{ x = 846.0, z = 303.1, w = 76.2, h = 18.2, d = 6.5, rot = 4.267, tint = 7 },
	{ x = 331.9, z = 678.8, w = 71.1, h = 21.9, d = 10.5, rot = 3.85, tint = 4 },
	{ x = 202.2, z = -147.8, w = 51.5, h = 7.8, d = 10.4, rot = 0.837, tint = 1 },
	{ x = -46.9, z = -470.3, w = 89.7, h = 11.6, d = 7.5, rot = 0.43, tint = 1 },
	{ x = 37.1, z = 980.1, w = 67.8, h = 8.9, d = 11.6, rot = 2.018, tint = 8 },
	{ x = 575.4, z = 1089.8, w = 112.0, h = 23.2, d = 14.6, rot = 2.615, tint = 1 },
	{ x = 394.8, z = -171.2, w = 106.8, h = 19.6, d = 11.4, rot = 4.83, tint = 4 },
	{ x = 130.3, z = 1226.6, w = 62.0, h = 24.2, d = 7.2, rot = 2.779, tint = 6 },
	{ x = -242.5, z = -77.3, w = 58.6, h = 8.2, d = 7.5, rot = 1.927, tint = 1 },
	{ x = 110.5, z = -119.9, w = 41.6, h = 19.3, d = 8.5, rot = 6.016, tint = 7 },
	{ x = -83.4, z = -1048.1, w = 68.0, h = 11.9, d = 7.4, rot = 2.637, tint = 7 },
	{ x = 447.3, z = -1005.4, w = 35.5, h = 24.4, d = 11.1, rot = 1.27, tint = 0 },
	{ x = 321.4, z = 40.1, w = 65.6, h = 24.8, d = 10.9, rot = 3.488, tint = 4 },
	{ x = -958.6, z = -726.3, w = 32.3, h = 17.8, d = 9.2, rot = 4.681, tint = 6 },
	{ x = -864.6, z = -811.0, w = 87.4, h = 25.5, d = 15.9, rot = 5.165, tint = 1 },
	{ x = -273.2, z = 541.6, w = 111.8, h = 7.7, d = 7.3, rot = 5.546, tint = 5 },
	{ x = 401.3, z = 965.9, w = 35.7, h = 11.2, d = 9.5, rot = 2.187, tint = 3 },
	{ x = 385.2, z = 193.7, w = 101.2, h = 18.8, d = 13.4, rot = 5.111, tint = 3 },
	{ x = 965.8, z = 132.2, w = 75.9, h = 24.7, d = 6.3, rot = 3.016, tint = 1 },
	{ x = 160.9, z = -265.1, w = 61.5, h = 23.5, d = 9.0, rot = 2.895, tint = 9 },
	{ x = 626.8, z = -793.4, w = 93.6, h = 24.8, d = 15.4, rot = 3.571, tint = 8 },
	{ x = -461.0, z = 1273.9, w = 64.5, h = 25.1, d = 6.0, rot = 0.493, tint = 4 },
	{ x = 463.2, z = 193.6, w = 30.6, h = 19.3, d = 7.5, rot = 3.976, tint = 2 },
	{ x = -214.3, z = -218.2, w = 40.3, h = 16.6, d = 9.5, rot = 4.771, tint = 2 },
	{ x = -113.5, z = 380.2, w = 117.1, h = 11.0, d = 9.3, rot = 6.155, tint = 4 },
	{ x = -382.7, z = -909.2, w = 115.1, h = 24.1, d = 11.1, rot = 0.522, tint = 6 },
	{ x = -110.7, z = 170.8, w = 83.7, h = 7.1, d = 7.0, rot = 5.131, tint = 6 },
	{ x = -173.4, z = 392.2, w = 84.1, h = 12.0, d = 15.9, rot = 3.533, tint = 8 },
	{ x = -882.7, z = 846.8, w = 34.2, h = 16.5, d = 13.1, rot = 3.322, tint = 2 },
	{ x = 715.2, z = 43.0, w = 46.9, h = 16.5, d = 11.9, rot = 2.145, tint = 8 },
	{ x = -687.9, z = 136.3, w = 99.6, h = 24.6, d = 14.1, rot = 2.713, tint = 4 },
	{ x = -821.1, z = 974.4, w = 30.7, h = 24.2, d = 13.1, rot = 1.09, tint = 4 },
	{ x = 991.8, z = -225.1, w = 88.5, h = 11.5, d = 7.9, rot = 2.755, tint = 6 },
	{ x = -287.5, z = 1309.0, w = 32.4, h = 13.6, d = 10.1, rot = 1.086, tint = 3 },
	{ x = -627.0, z = 805.9, w = 78.8, h = 6.5, d = 7.1, rot = 1.427, tint = 1 },
	{ x = 912.8, z = 119.3, w = 42.5, h = 12.0, d = 12.8, rot = 5.707, tint = 9 },
	{ x = 165.7, z = 1062.0, w = 64.2, h = 17.2, d = 13.1, rot = 1.867, tint = 3 },
	{ x = 350.5, z = -499.7, w = 97.7, h = 15.5, d = 10.3, rot = 0.598, tint = 4 },
	{ x = -595.0, z = 137.2, w = 83.6, h = 11.3, d = 14.1, rot = 2.498, tint = 8 },
	{ x = -813.2, z = -955.0, w = 55.3, h = 10.3, d = 14.8, rot = 3.966, tint = 7 },
	{ x = -559.7, z = 227.2, w = 109.0, h = 11.2, d = 14.9, rot = 3.474, tint = 6 },
	{ x = -65.1, z = 321.1, w = 37.0, h = 22.8, d = 15.5, rot = 5.856, tint = 6 },
	{ x = -162.3, z = -148.6, w = 85.2, h = 23.8, d = 7.2, rot = 5.925, tint = 0 },
	{ x = -810.0, z = 220.3, w = 120.0, h = 7.0, d = 11.0, rot = 5.848, tint = 4 },
	{ x = -272.3, z = -120.4, w = 64.9, h = 25.6, d = 12.1, rot = 0.52, tint = 2 },
	{ x = -31.8, z = -594.2, w = 46.1, h = 7.9, d = 8.2, rot = 1.26, tint = 9 },
	{ x = -987.0, z = 774.9, w = 107.6, h = 21.3, d = 9.9, rot = 5.513, tint = 7 },
	{ x = -1149.2, z = -316.1, w = 89.9, h = 17.4, d = 15.9, rot = 2.581, tint = 5 },
	{ x = -245.4, z = -54.5, w = 64.1, h = 16.0, d = 14.4, rot = 6.12, tint = 3 },
	{ x = -234.5, z = -625.9, w = 30.3, h = 8.4, d = 9.2, rot = 4.104, tint = 3 },
	{ x = -260.2, z = 172.9, w = 37.5, h = 12.1, d = 13.4, rot = 0.4, tint = 9 },
	{ x = -134.8, z = 1021.6, w = 77.7, h = 21.8, d = 11.5, rot = 5.402, tint = 4 },
	{ x = 27.9, z = 156.9, w = 89.0, h = 21.1, d = 7.7, rot = 1.609, tint = 6 },
	{ x = -246.3, z = -254.3, w = 117.6, h = 9.2, d = 11.8, rot = 6.13, tint = 4 },
	{ x = -244.1, z = 670.3, w = 91.6, h = 11.7, d = 14.8, rot = 2.12, tint = 5 },
	{ x = -464.5, z = -112.9, w = 70.9, h = 11.2, d = 12.2, rot = 0.026, tint = 3 },
	{ x = -514.3, z = 358.3, w = 113.2, h = 16.1, d = 9.3, rot = 6.266, tint = 8 },
	{ x = 579.1, z = 1184.3, w = 34.9, h = 13.4, d = 8.1, rot = 5.099, tint = 1 },
	{ x = -659.2, z = -745.0, w = 61.0, h = 18.0, d = 11.1, rot = 2.384, tint = 4 },
	{ x = -40.1, z = -1319.2, w = 81.2, h = 9.9, d = 8.1, rot = 2.69, tint = 4 },
	{ x = 434.6, z = -85.0, w = 60.9, h = 17.3, d = 10.5, rot = 4.206, tint = 1 },
	{ x = 955.9, z = 895.9, w = 105.0, h = 13.2, d = 12.1, rot = 2.295, tint = 1 },
	{ x = 190.3, z = -72.3, w = 58.7, h = 19.1, d = 7.8, rot = 4.44, tint = 9 },
	{ x = 318.6, z = 243.2, w = 37.1, h = 22.0, d = 6.8, rot = 3.4, tint = 8 },
	{ x = 1267.5, z = 538.9, w = 97.5, h = 18.2, d = 12.7, rot = 2.164, tint = 4 },
	{ x = -56.0, z = 1327.2, w = 85.9, h = 13.9, d = 15.5, rot = 2.114, tint = 2 },
	{ x = -228.4, z = 67.1, w = 85.4, h = 10.3, d = 13.6, rot = 1.227, tint = 3 },
	{ x = 844.8, z = 777.6, w = 35.5, h = 15.2, d = 10.2, rot = 5.86, tint = 4 },
	{ x = 650.8, z = -1148.3, w = 108.6, h = 14.1, d = 14.2, rot = 2.914, tint = 4 },
	{ x = 1265.4, z = 464.8, w = 47.0, h = 6.3, d = 15.4, rot = 5.038, tint = 8 },
	{ x = 985.8, z = 162.1, w = 92.6, h = 10.8, d = 13.5, rot = 4.211, tint = 4 },
	{ x = 191.2, z = -134.9, w = 112.4, h = 18.5, d = 7.3, rot = 1.041, tint = 9 },
	{ x = -806.8, z = 374.5, w = 35.5, h = 9.4, d = 14.8, rot = 2.179, tint = 0 },
	{ x = 177.9, z = -22.7, w = 77.3, h = 7.0, d = 14.0, rot = 3.174, tint = 5 },
	{ x = 129.7, z = -455.0, w = 47.1, h = 23.1, d = 14.0, rot = 3.889, tint = 3 },
	{ x = 1137.7, z = -545.6, w = 110.3, h = 19.0, d = 8.4, rot = 2.282, tint = 0 },
	{ x = -420.8, z = -765.9, w = 65.8, h = 21.1, d = 7.5, rot = 5.457, tint = 0 },
	{ x = 67.8, z = 244.3, w = 112.6, h = 7.1, d = 15.2, rot = 2.385, tint = 9 },
	{ x = 320.2, z = 739.2, w = 96.2, h = 16.0, d = 10.6, rot = 0.551, tint = 6 },
	{ x = 56.1, z = 791.1, w = 37.6, h = 20.4, d = 13.7, rot = 0.674, tint = 1 },
	{ x = 530.6, z = -800.0, w = 78.0, h = 6.4, d = 9.8, rot = 4.307, tint = 3 },
	{ x = 675.9, z = 171.1, w = 34.0, h = 8.3, d = 12.0, rot = 1.432, tint = 7 },
	{ x = -747.0, z = 1144.7, w = 75.0, h = 17.2, d = 6.6, rot = 5.706, tint = 6 },
	{ x = -1241.4, z = 441.3, w = 44.1, h = 17.7, d = 7.1, rot = 5.336, tint = 9 },
	{ x = 303.3, z = 504.0, w = 39.7, h = 10.1, d = 14.1, rot = 4.893, tint = 3 },
	{ x = 838.4, z = 808.1, w = 44.4, h = 17.0, d = 10.3, rot = 5.378, tint = 8 },
	{ x = 171.9, z = 56.4, w = 47.6, h = 20.9, d = 6.9, rot = 6.242, tint = 4 },
	{ x = -138.2, z = 466.1, w = 117.0, h = 22.1, d = 15.1, rot = 2.905, tint = 5 },
	{ x = 891.6, z = -278.9, w = 43.8, h = 8.8, d = 8.3, rot = 3.325, tint = 1 },
	{ x = -447.5, z = -682.5, w = 45.6, h = 25.0, d = 7.2, rot = 3.206, tint = 3 },
	{ x = 504.8, z = -684.2, w = 45.8, h = 8.5, d = 14.3, rot = 4.799, tint = 0 },
	{ x = -132.8, z = 213.1, w = 60.5, h = 9.6, d = 6.0, rot = 2.877, tint = 1 },
	{ x = 699.8, z = 290.9, w = 117.1, h = 6.9, d = 11.4, rot = 2.21, tint = 7 },
	{ x = -422.4, z = 568.2, w = 94.5, h = 23.5, d = 12.1, rot = 3.067, tint = 8 },
	{ x = -355.2, z = -671.7, w = 98.3, h = 9.6, d = 15.4, rot = 2.758, tint = 9 },
	{ x = 1375.3, z = -14.0, w = 64.7, h = 10.7, d = 11.1, rot = 5.709, tint = 4 },
	{ x = -668.0, z = 1282.5, w = 92.1, h = 15.2, d = 9.8, rot = 1.221, tint = 7 },
	{ x = -1436.4, z = -89.8, w = 117.4, h = 18.6, d = 6.4, rot = 5.924, tint = 4 },
	{ x = 36.5, z = -273.9, w = 42.6, h = 11.2, d = 8.2, rot = 2.547, tint = 1 },
	{ x = 255.6, z = -12.1, w = 75.5, h = 10.2, d = 14.3, rot = 0.592, tint = 4 },
	{ x = 1102.6, z = -263.0, w = 30.8, h = 15.3, d = 11.7, rot = 2.345, tint = 7 },
	{ x = -635.1, z = 927.9, w = 78.6, h = 18.3, d = 9.5, rot = 0.729, tint = 4 },
	{ x = 627.0, z = -78.9, w = 68.8, h = 6.6, d = 6.4, rot = 5.182, tint = 8 },
	{ x = 1281.9, z = 128.6, w = 63.5, h = 13.1, d = 8.1, rot = 3.036, tint = 3 },
	{ x = -1047.6, z = -278.0, w = 32.6, h = 23.0, d = 13.8, rot = 0.07, tint = 0 },
	{ x = 271.0, z = -204.0, w = 100.7, h = 7.5, d = 9.4, rot = 5.098, tint = 9 },
	{ x = -364.2, z = -413.2, w = 39.5, h = 11.4, d = 14.6, rot = 5.347, tint = 6 },
	{ x = -508.2, z = -1078.4, w = 111.4, h = 19.9, d = 7.5, rot = 3.333, tint = 5 },
	{ x = 1051.9, z = -393.8, w = 114.0, h = 21.4, d = 11.6, rot = 2.281, tint = 8 },
	{ x = -613.8, z = -66.8, w = 49.6, h = 14.3, d = 10.5, rot = 4.664, tint = 0 },
	{ x = -607.8, z = -1119.5, w = 112.4, h = 10.3, d = 9.6, rot = 3.762, tint = 4 },
	{ x = 1004.5, z = 231.0, w = 58.5, h = 7.6, d = 11.8, rot = 5.749, tint = 8 },
	{ x = -289.6, z = 168.4, w = 61.5, h = 19.1, d = 8.3, rot = 2.237, tint = 6 },
	{ x = -442.7, z = 693.4, w = 64.5, h = 12.6, d = 15.5, rot = 1.578, tint = 3 },
	{ x = 1162.2, z = 828.0, w = 65.7, h = 9.6, d = 8.4, rot = 3.822, tint = 7 },
	{ x = 1050.2, z = -906.7, w = 100.3, h = 15.9, d = 8.8, rot = 4.563, tint = 9 },
	{ x = 978.0, z = 126.9, w = 68.6, h = 21.0, d = 8.5, rot = 2.107, tint = 2 },
	{ x = -1414.3, z = -33.1, w = 82.9, h = 18.4, d = 15.8, rot = 5.314, tint = 6 },
	{ x = -843.7, z = 923.6, w = 79.4, h = 21.6, d = 8.1, rot = 3.141, tint = 6 },
	{ x = 592.7, z = 79.9, w = 45.3, h = 9.4, d = 11.1, rot = 3.886, tint = 3 },
	{ x = -1142.1, z = 125.7, w = 109.9, h = 23.5, d = 10.5, rot = 2.577, tint = 3 },
	{ x = 1024.4, z = 224.8, w = 99.2, h = 9.9, d = 12.8, rot = 4.514, tint = 2 },
	{ x = -1189.1, z = -8.8, w = 111.9, h = 15.7, d = 12.6, rot = 2.635, tint = 6 },
	{ x = 649.6, z = -665.1, w = 106.7, h = 20.9, d = 12.2, rot = 4.299, tint = 5 },
	{ x = -226.9, z = -124.7, w = 113.2, h = 23.0, d = 12.6, rot = 4.242, tint = 9 },
	{ x = -23.8, z = -332.9, w = 79.9, h = 13.7, d = 10.3, rot = 6.209, tint = 9 },
	{ x = 214.3, z = -482.9, w = 86.9, h = 12.1, d = 10.4, rot = 1.867, tint = 1 },
	{ x = 1054.4, z = -530.6, w = 69.3, h = 18.9, d = 13.6, rot = 3.909, tint = 1 },
	{ x = -139.6, z = -769.6, w = 56.0, h = 17.0, d = 8.9, rot = 4.566, tint = 1 },
	{ x = 954.6, z = -5.9, w = 106.8, h = 23.6, d = 6.5, rot = 2.246, tint = 0 },
	{ x = 636.7, z = 542.8, w = 60.9, h = 17.2, d = 7.4, rot = 4.965, tint = 5 },
	{ x = 1055.4, z = -12.9, w = 63.8, h = 22.4, d = 6.5, rot = 1.111, tint = 6 },
	{ x = -338.0, z = 1148.5, w = 39.7, h = 21.2, d = 11.5, rot = 4.176, tint = 4 },
	{ x = 342.3, z = -28.5, w = 96.8, h = 14.3, d = 13.4, rot = 5.599, tint = 7 },
	{ x = -119.5, z = 190.5, w = 113.4, h = 18.6, d = 8.9, rot = 1.517, tint = 1 },
	{ x = 254.8, z = -125.7, w = 94.1, h = 18.1, d = 11.0, rot = 0.022, tint = 7 },
	{ x = 51.9, z = -272.1, w = 120.0, h = 23.8, d = 9.2, rot = 3.299, tint = 2 },
	{ x = -261.4, z = -255.7, w = 108.2, h = 24.4, d = 13.3, rot = 0.085, tint = 6 },
	{ x = 464.0, z = -836.1, w = 62.5, h = 6.3, d = 13.2, rot = 6.189, tint = 0 },
	{ x = -291.2, z = 1385.3, w = 109.2, h = 16.1, d = 10.1, rot = 4.081, tint = 4 },
	{ x = -837.8, z = 870.6, w = 76.2, h = 22.5, d = 9.7, rot = 4.524, tint = 8 },
	{ x = 784.2, z = 31.4, w = 113.6, h = 8.5, d = 8.1, rot = 1.006, tint = 8 },
	{ x = 388.1, z = 1057.4, w = 50.3, h = 20.1, d = 10.6, rot = 2.331, tint = 0 },
	{ x = -742.0, z = 1086.4, w = 35.3, h = 9.9, d = 8.7, rot = 2.929, tint = 6 },
	{ x = 692.3, z = -950.3, w = 100.2, h = 12.1, d = 11.3, rot = 1.135, tint = 1 },
	{ x = 286.6, z = -854.5, w = 79.0, h = 22.7, d = 11.4, rot = 0.419, tint = 4 },
	{ x = 817.4, z = -519.5, w = 60.1, h = 12.2, d = 12.7, rot = 4.531, tint = 2 },
	{ x = 570.0, z = -345.7, w = 43.6, h = 7.9, d = 9.3, rot = 5.994, tint = 3 },
	{ x = 687.5, z = 604.2, w = 55.2, h = 14.7, d = 6.6, rot = 2.961, tint = 7 },
	{ x = -17.3, z = -286.2, w = 66.1, h = 11.7, d = 10.2, rot = 4.411, tint = 2 },
	{ x = 252.2, z = 68.7, w = 109.6, h = 23.3, d = 14.8, rot = 3.352, tint = 5 },
	{ x = -484.5, z = -489.4, w = 72.2, h = 13.3, d = 14.4, rot = 1.899, tint = 4 },
	{ x = -186.5, z = 28.1, w = 84.4, h = 22.6, d = 14.6, rot = 2.46, tint = 2 },
	{ x = -455.6, z = 362.1, w = 51.6, h = 24.5, d = 13.0, rot = 3.176, tint = 8 },
	{ x = 381.9, z = -775.4, w = 90.1, h = 16.9, d = 9.5, rot = 5.505, tint = 1 },
	{ x = 107.3, z = -186.8, w = 100.8, h = 6.2, d = 13.7, rot = 0.717, tint = 0 },
	{ x = -140.8, z = -74.7, w = 58.5, h = 22.0, d = 8.7, rot = 1.806, tint = 5 },
	{ x = 819.4, z = -374.0, w = 37.7, h = 15.1, d = 6.4, rot = 2.372, tint = 5 },
	{ x = 154.1, z = -117.0, w = 64.2, h = 25.2, d = 9.8, rot = 0.672, tint = 8 },
	{ x = -235.1, z = 380.7, w = 111.3, h = 24.5, d = 7.3, rot = 0.55, tint = 2 },
	{ x = 214.6, z = 1028.0, w = 99.5, h = 19.2, d = 7.3, rot = 1.519, tint = 5 },
	{ x = -928.4, z = -282.5, w = 88.8, h = 11.3, d = 15.4, rot = 2.446, tint = 8 },
	{ x = -292.1, z = -889.3, w = 57.9, h = 21.2, d = 15.4, rot = 0.875, tint = 8 },
	{ x = -671.9, z = 235.9, w = 82.1, h = 10.3, d = 8.9, rot = 0.166, tint = 3 },
	{ x = 95.1, z = 1080.9, w = 53.7, h = 22.0, d = 12.2, rot = 4.584, tint = 9 },
	{ x = -369.2, z = 510.4, w = 55.3, h = 22.9, d = 9.7, rot = 1.517, tint = 4 },
	{ x = 30.0, z = 344.3, w = 75.6, h = 23.9, d = 9.5, rot = 1.238, tint = 8 },
	{ x = -443.5, z = -623.4, w = 62.2, h = 15.5, d = 15.2, rot = 1.638, tint = 4 },
	{ x = -5.5, z = 286.4, w = 93.0, h = 13.7, d = 8.6, rot = 4.016, tint = 5 },
	{ x = -88.3, z = -932.7, w = 113.3, h = 25.7, d = 15.6, rot = 6.086, tint = 0 },
	{ x = -267.4, z = -661.1, w = 33.0, h = 16.3, d = 8.0, rot = 3.986, tint = 4 },
	{ x = 187.5, z = 172.6, w = 70.1, h = 15.2, d = 15.0, rot = 4.373, tint = 2 },
	{ x = 479.7, z = 356.4, w = 85.9, h = 17.3, d = 9.2, rot = 4.168, tint = 4 },
	{ x = -904.5, z = 1093.2, w = 36.7, h = 10.8, d = 7.8, rot = 5.317, tint = 3 },
	{ x = -679.3, z = -198.6, w = 47.7, h = 14.7, d = 10.2, rot = 5.344, tint = 3 },
	{ x = -231.7, z = -274.9, w = 86.2, h = 18.3, d = 15.7, rot = 4.71, tint = 7 },
	{ x = 702.7, z = 667.9, w = 48.1, h = 12.1, d = 13.2, rot = 2.593, tint = 2 },
	{ x = 1212.4, z = 252.1, w = 74.7, h = 20.9, d = 8.1, rot = 5.285, tint = 3 },
	{ x = 836.7, z = 739.8, w = 31.8, h = 10.8, d = 10.6, rot = 2.754, tint = 8 },
	{ x = 382.6, z = -361.6, w = 115.6, h = 8.3, d = 14.3, rot = 3.763, tint = 9 },
	{ x = -1177.1, z = 26.6, w = 40.4, h = 23.4, d = 11.7, rot = 5.206, tint = 8 },
	{ x = 259.6, z = -25.6, w = 68.2, h = 6.2, d = 9.0, rot = 2.3, tint = 7 },
	{ x = -316.7, z = 293.0, w = 119.3, h = 6.9, d = 9.2, rot = 4.861, tint = 0 },
	{ x = -512.1, z = -305.1, w = 58.9, h = 20.5, d = 14.9, rot = 1.31, tint = 2 },
	{ x = 284.1, z = -760.3, w = 100.9, h = 12.2, d = 12.2, rot = 4.165, tint = 9 },
	{ x = 161.2, z = -219.4, w = 53.3, h = 16.8, d = 10.0, rot = 2.171, tint = 3 },
	{ x = 614.1, z = 138.0, w = 63.0, h = 19.3, d = 9.7, rot = 3.066, tint = 2 },
	{ x = -838.9, z = 609.8, w = 77.1, h = 9.1, d = 7.5, rot = 5.216, tint = 9 },
	{ x = -801.6, z = 654.3, w = 112.6, h = 19.9, d = 6.3, rot = 4.037, tint = 8 },
	{ x = -329.5, z = 326.4, w = 51.7, h = 8.0, d = 6.8, rot = 1.905, tint = 2 },
	{ x = 298.6, z = -290.8, w = 66.1, h = 14.9, d = 11.7, rot = 5.691, tint = 5 },
	{ x = 316.8, z = 844.7, w = 109.9, h = 24.1, d = 15.3, rot = 0.504, tint = 7 },
	{ x = 383.1, z = -58.8, w = 60.9, h = 22.2, d = 15.7, rot = 3.706, tint = 4 },
	{ x = 351.9, z = 110.4, w = 61.7, h = 20.0, d = 7.1, rot = 4.428, tint = 1 },
	{ x = 303.7, z = 1185.5, w = 69.4, h = 21.5, d = 7.4, rot = 6.045, tint = 8 },
	{ x = 42.9, z = 1348.7, w = 60.7, h = 19.4, d = 7.4, rot = 4.296, tint = 9 },
	{ x = 186.4, z = 408.9, w = 31.3, h = 16.3, d = 12.5, rot = 3.556, tint = 3 },
	{ x = -508.6, z = 57.0, w = 69.1, h = 19.1, d = 12.4, rot = 5.452, tint = 1 },
	{ x = -718.4, z = -490.9, w = 114.0, h = 9.0, d = 7.0, rot = 5.349, tint = 8 },
	{ x = 307.3, z = 250.1, w = 46.0, h = 6.0, d = 6.8, rot = 4.919, tint = 9 },
	{ x = 165.9, z = -365.9, w = 64.7, h = 15.9, d = 11.9, rot = 5.203, tint = 4 },
	{ x = -251.0, z = -359.7, w = 50.8, h = 23.1, d = 13.8, rot = 1.87, tint = 6 },
	{ x = -199.9, z = 7.7, w = 74.9, h = 15.3, d = 9.2, rot = 1.169, tint = 6 },
	{ x = 609.1, z = -651.8, w = 54.7, h = 20.5, d = 8.4, rot = 6.09, tint = 7 },
	{ x = -92.9, z = 601.8, w = 60.0, h = 11.4, d = 14.3, rot = 5.345, tint = 4 },
	{ x = 698.2, z = 194.8, w = 37.0, h = 25.2, d = 12.6, rot = 1.036, tint = 8 },
	{ x = 78.4, z = -1034.6, w = 60.7, h = 23.5, d = 14.6, rot = 4.935, tint = 4 },
	{ x = 1002.4, z = 212.6, w = 116.9, h = 19.2, d = 11.8, rot = 4.039, tint = 8 },
	{ x = 744.1, z = -413.5, w = 99.2, h = 19.4, d = 6.0, rot = 2.487, tint = 3 },
	{ x = -199.5, z = -603.2, w = 83.0, h = 24.4, d = 9.0, rot = 3.449, tint = 8 },
	{ x = -183.1, z = -992.9, w = 111.2, h = 24.0, d = 10.1, rot = 2.468, tint = 8 },
	{ x = 488.8, z = 1083.5, w = 30.7, h = 20.6, d = 10.3, rot = 3.336, tint = 6 },
	{ x = 235.4, z = -810.5, w = 39.5, h = 14.5, d = 8.9, rot = 5.331, tint = 8 },
	{ x = -737.6, z = 967.8, w = 75.3, h = 12.2, d = 11.6, rot = 1.809, tint = 7 },
	{ x = 508.1, z = -431.6, w = 104.4, h = 22.3, d = 9.7, rot = 2.184, tint = 5 },
	{ x = 111.5, z = -1139.0, w = 91.4, h = 13.3, d = 6.8, rot = 5.309, tint = 8 },
	{ x = 836.5, z = -785.8, w = 79.8, h = 19.6, d = 13.2, rot = 3.339, tint = 1 },
	{ x = 287.3, z = 723.9, w = 110.9, h = 7.1, d = 12.5, rot = 5.091, tint = 2 },
	{ x = 531.5, z = 390.0, w = 44.6, h = 18.2, d = 8.0, rot = 2.288, tint = 8 },
	{ x = -705.2, z = 1032.5, w = 46.7, h = 20.0, d = 15.7, rot = 4.788, tint = 2 },
	{ x = 625.1, z = -55.9, w = 118.8, h = 24.2, d = 14.6, rot = 0.572, tint = 5 },
	{ x = -383.0, z = -819.2, w = 76.9, h = 18.4, d = 13.7, rot = 0.858, tint = 3 },
	{ x = 29.3, z = 151.0, w = 82.9, h = 6.9, d = 15.6, rot = 1.59, tint = 1 },
	{ x = -810.9, z = -922.0, w = 104.5, h = 6.1, d = 14.2, rot = 0.508, tint = 1 },
	{ x = 127.5, z = 757.0, w = 46.8, h = 23.0, d = 10.3, rot = 3.665, tint = 3 },
	{ x = -953.2, z = -499.2, w = 117.7, h = 21.4, d = 12.7, rot = 6.141, tint = 5 },
	{ x = 377.3, z = -340.5, w = 58.2, h = 15.5, d = 12.8, rot = 1.977, tint = 1 },
	{ x = -1208.7, z = -589.0, w = 113.6, h = 24.4, d = 10.4, rot = 3.658, tint = 1 },
	{ x = -418.4, z = -941.0, w = 97.4, h = 20.8, d = 15.8, rot = 5.59, tint = 0 },
	{ x = 78.2, z = -717.2, w = 50.6, h = 12.5, d = 6.2, rot = 3.201, tint = 2 },
	{ x = 1330.7, z = 321.4, w = 42.3, h = 9.8, d = 14.2, rot = 1.028, tint = 2 },
	{ x = -1259.0, z = 277.0, w = 40.8, h = 10.9, d = 11.9, rot = 0.093, tint = 6 },
	{ x = -376.4, z = 534.8, w = 74.1, h = 21.6, d = 10.1, rot = 4.414, tint = 6 },
	{ x = -1018.1, z = -458.8, w = 108.5, h = 16.0, d = 15.8, rot = 2.445, tint = 9 },
	{ x = -1001.8, z = -111.1, w = 31.0, h = 15.2, d = 6.1, rot = 3.838, tint = 7 },
	{ x = 36.6, z = -539.9, w = 91.6, h = 23.2, d = 9.1, rot = 2.138, tint = 6 },
	{ x = -339.0, z = 649.3, w = 44.6, h = 17.0, d = 13.2, rot = 2.104, tint = 5 },
	{ x = 817.4, z = 863.8, w = 40.5, h = 9.7, d = 13.9, rot = 0.248, tint = 3 },
	{ x = -2.6, z = -595.8, w = 102.3, h = 8.4, d = 9.8, rot = 5.584, tint = 0 },
	{ x = -584.3, z = -1202.3, w = 37.3, h = 12.9, d = 14.0, rot = 4.004, tint = 2 },
	{ x = -396.6, z = -166.5, w = 30.9, h = 9.0, d = 15.6, rot = 2.058, tint = 2 },
	{ x = 1367.9, z = -229.4, w = 87.4, h = 10.6, d = 8.9, rot = 5.535, tint = 1 },
	{ x = -16.3, z = 1072.7, w = 115.2, h = 23.2, d = 7.2, rot = 4.971, tint = 1 },
	{ x = 357.3, z = 390.7, w = 83.0, h = 6.8, d = 6.6, rot = 2.518, tint = 8 },
	{ x = 293.8, z = -558.1, w = 103.2, h = 16.6, d = 15.3, rot = 6.145, tint = 0 },
	{ x = 159.2, z = 807.0, w = 30.7, h = 21.2, d = 10.4, rot = 1.286, tint = 9 },
	{ x = 1063.8, z = 502.1, w = 38.2, h = 15.4, d = 13.4, rot = 3.098, tint = 0 },
	{ x = -498.4, z = -536.8, w = 48.7, h = 15.8, d = 9.1, rot = 0.755, tint = 7 },
	{ x = -118.1, z = 1140.3, w = 73.1, h = 17.9, d = 13.6, rot = 5.799, tint = 4 },
	{ x = -934.7, z = 1037.7, w = 114.1, h = 9.9, d = 15.0, rot = 5.794, tint = 4 },
	{ x = -1234.5, z = -663.9, w = 42.5, h = 14.4, d = 15.6, rot = 1.493, tint = 8 },
	{ x = 22.3, z = 659.6, w = 30.3, h = 12.7, d = 15.3, rot = 1.261, tint = 8 },
	{ x = 890.5, z = -340.5, w = 95.1, h = 24.9, d = 9.4, rot = 5.518, tint = 8 },
	{ x = 74.5, z = -724.0, w = 119.1, h = 19.0, d = 10.6, rot = 1.916, tint = 6 },
	{ x = 877.7, z = -267.9, w = 55.7, h = 14.9, d = 7.9, rot = 1.308, tint = 2 },
	{ x = 134.9, z = 966.0, w = 102.7, h = 20.0, d = 10.4, rot = 4.516, tint = 9 },
	{ x = 345.9, z = -549.7, w = 104.0, h = 10.1, d = 11.0, rot = 3.046, tint = 5 },
}

W.BANK.pillars = {
	{ x = 106.1, z = -339.9, w = 11.2, h = 64.1, rot = 5.973, tint = 0 },
	{ x = -450.9, z = 219.8, w = 12.0, h = 104.3, rot = 0.322, tint = 7 },
	{ x = 1181.9, z = 565.1, w = 10.5, h = 34.5, rot = 2.037, tint = 9 },
	{ x = -844.8, z = -188.4, w = 6.9, h = 79.6, rot = 2.647, tint = 7 },
	{ x = 179.6, z = 0.7, w = 13.5, h = 99.8, rot = 0.148, tint = 2 },
	{ x = -137.6, z = -1119.1, w = 10.5, h = 94.3, rot = 5.756, tint = 8 },
	{ x = 658.8, z = 19.8, w = 6.5, h = 83.9, rot = 3.375, tint = 1 },
	{ x = 1123.6, z = -172.3, w = 15.2, h = 93.9, rot = 4.684, tint = 7 },
	{ x = 1107.0, z = 641.2, w = 13.0, h = 89.5, rot = 3.922, tint = 1 },
	{ x = 180.2, z = 1210.4, w = 14.1, h = 86.7, rot = 3.59, tint = 0 },
	{ x = -273.4, z = 422.6, w = 9.8, h = 51.3, rot = 1.073, tint = 3 },
	{ x = 758.0, z = -640.0, w = 6.6, h = 53.8, rot = 0.035, tint = 6 },
	{ x = -1307.6, z = -488.3, w = 10.3, h = 99.2, rot = 2.528, tint = 0 },
	{ x = 160.5, z = 76.9, w = 11.4, h = 41.3, rot = 1.491, tint = 4 },
	{ x = -1335.8, z = -313.4, w = 11.8, h = 73.6, rot = 4.65, tint = 7 },
	{ x = -532.3, z = -171.3, w = 13.0, h = 78.1, rot = 1.492, tint = 8 },
	{ x = 428.1, z = -649.7, w = 11.8, h = 88.4, rot = 2.581, tint = 4 },
	{ x = -684.8, z = 110.2, w = 7.0, h = 101.0, rot = 1.792, tint = 0 },
	{ x = 304.2, z = -334.8, w = 10.0, h = 39.1, rot = 0.656, tint = 9 },
	{ x = -520.1, z = 20.1, w = 11.4, h = 98.9, rot = 5.501, tint = 8 },
	{ x = 1203.0, z = -36.3, w = 11.5, h = 101.5, rot = 1.956, tint = 4 },
	{ x = 752.1, z = -588.7, w = 13.9, h = 42.8, rot = 5.057, tint = 1 },
	{ x = -1370.4, z = 390.5, w = 8.0, h = 53.8, rot = 4.458, tint = 3 },
	{ x = 817.3, z = -404.1, w = 11.1, h = 56.9, rot = 1.179, tint = 5 },
	{ x = -473.3, z = -195.9, w = 12.6, h = 69.3, rot = 2.396, tint = 5 },
	{ x = 161.6, z = -44.9, w = 13.9, h = 31.4, rot = 1.923, tint = 7 },
	{ x = -1185.7, z = 134.1, w = 6.3, h = 64.6, rot = 1.282, tint = 2 },
	{ x = -478.2, z = 130.1, w = 15.5, h = 64.0, rot = 1.133, tint = 4 },
	{ x = -704.0, z = 582.9, w = 12.7, h = 53.3, rot = 1.973, tint = 4 },
	{ x = 1090.6, z = 10.9, w = 10.1, h = 102.3, rot = 1.905, tint = 9 },
	{ x = 176.9, z = -191.9, w = 8.7, h = 80.7, rot = 4.496, tint = 2 },
	{ x = -636.1, z = 34.8, w = 12.2, h = 40.5, rot = 6.245, tint = 5 },
	{ x = 516.0, z = 165.3, w = 15.7, h = 40.2, rot = 5.188, tint = 7 },
	{ x = 1219.7, z = 34.2, w = 8.5, h = 86.3, rot = 4.243, tint = 9 },
	{ x = -319.0, z = -571.1, w = 10.9, h = 30.8, rot = 0.885, tint = 1 },
	{ x = -360.9, z = -918.4, w = 14.5, h = 44.8, rot = 4.116, tint = 7 },
	{ x = -33.5, z = -450.2, w = 8.7, h = 97.2, rot = 5.989, tint = 1 },
	{ x = 36.1, z = 268.5, w = 10.1, h = 106.2, rot = 4.495, tint = 5 },
	{ x = 487.7, z = -520.8, w = 12.8, h = 60.2, rot = 4.441, tint = 5 },
	{ x = -65.5, z = -1181.6, w = 15.0, h = 97.3, rot = 3.271, tint = 3 },
	{ x = 536.5, z = 1008.7, w = 10.6, h = 94.9, rot = 3.792, tint = 8 },
	{ x = -1364.9, z = 257.7, w = 8.4, h = 48.4, rot = 0.888, tint = 8 },
	{ x = -208.2, z = 720.7, w = 14.5, h = 59.1, rot = 1.697, tint = 8 },
	{ x = -414.9, z = 251.3, w = 7.4, h = 51.1, rot = 4.848, tint = 4 },
	{ x = -64.8, z = -142.7, w = 14.3, h = 51.6, rot = 6.032, tint = 6 },
	{ x = 375.0, z = -1078.5, w = 11.4, h = 93.6, rot = 2.997, tint = 5 },
	{ x = 749.0, z = 670.3, w = 13.8, h = 54.8, rot = 5.793, tint = 3 },
	{ x = -297.2, z = -351.9, w = 7.6, h = 38.1, rot = 2.742, tint = 9 },
	{ x = 830.6, z = 420.9, w = 15.7, h = 93.5, rot = 2.291, tint = 1 },
	{ x = -701.3, z = -350.4, w = 13.0, h = 70.8, rot = 0.218, tint = 0 },
	{ x = -940.3, z = 178.5, w = 15.7, h = 79.9, rot = 5.398, tint = 8 },
	{ x = 250.1, z = 139.2, w = 8.7, h = 65.9, rot = 5.07, tint = 3 },
	{ x = 304.8, z = 563.6, w = 9.8, h = 103.0, rot = 4.146, tint = 1 },
	{ x = -681.7, z = -433.5, w = 7.0, h = 100.5, rot = 0.024, tint = 5 },
	{ x = -1331.5, z = -571.4, w = 14.7, h = 91.8, rot = 0.842, tint = 1 },
	{ x = 984.4, z = -648.1, w = 15.1, h = 89.5, rot = 5.539, tint = 2 },
	{ x = -623.0, z = 914.1, w = 15.1, h = 74.8, rot = 3.711, tint = 8 },
	{ x = 798.2, z = -410.7, w = 7.3, h = 45.7, rot = 0.065, tint = 2 },
	{ x = 408.0, z = 756.2, w = 8.3, h = 76.3, rot = 4.117, tint = 6 },
	{ x = -401.2, z = 793.3, w = 10.5, h = 76.3, rot = 1.287, tint = 4 },
	{ x = 602.7, z = 864.6, w = 15.6, h = 64.0, rot = 6.133, tint = 0 },
	{ x = -414.4, z = 756.4, w = 15.1, h = 50.1, rot = 3.101, tint = 0 },
	{ x = 61.1, z = 220.8, w = 8.3, h = 56.4, rot = 0.142, tint = 3 },
	{ x = 1055.0, z = -326.6, w = 14.7, h = 28.4, rot = 5.993, tint = 1 },
	{ x = -369.0, z = -73.8, w = 9.3, h = 33.1, rot = 0.932, tint = 3 },
	{ x = 974.7, z = -73.4, w = 15.0, h = 53.3, rot = 6.148, tint = 9 },
	{ x = -538.4, z = 151.1, w = 16.0, h = 66.6, rot = 0.292, tint = 8 },
	{ x = -313.4, z = -503.9, w = 11.7, h = 35.3, rot = 3.617, tint = 4 },
	{ x = 842.3, z = 990.3, w = 11.6, h = 41.2, rot = 4.837, tint = 2 },
	{ x = -381.0, z = 679.1, w = 7.7, h = 81.1, rot = 4.859, tint = 0 },
	{ x = 127.0, z = 134.5, w = 6.7, h = 103.9, rot = 3.612, tint = 5 },
	{ x = -174.0, z = 1083.8, w = 9.1, h = 85.0, rot = 2.047, tint = 0 },
	{ x = 535.3, z = -88.1, w = 6.1, h = 59.4, rot = 0.941, tint = 0 },
	{ x = -555.9, z = -39.2, w = 15.8, h = 56.7, rot = 0.163, tint = 3 },
	{ x = 1126.0, z = 321.4, w = 9.1, h = 75.3, rot = 1.666, tint = 4 },
	{ x = 300.0, z = 1137.7, w = 9.5, h = 87.3, rot = 0.976, tint = 1 },
	{ x = 221.2, z = 63.6, w = 13.0, h = 71.0, rot = 1.41, tint = 4 },
	{ x = 790.4, z = 526.9, w = 7.0, h = 47.0, rot = 5.179, tint = 2 },
	{ x = -336.1, z = -330.8, w = 14.9, h = 99.6, rot = 0.823, tint = 4 },
	{ x = -293.6, z = 302.7, w = 12.5, h = 83.0, rot = 0.145, tint = 7 },
	{ x = 91.4, z = -602.2, w = 15.2, h = 56.7, rot = 2.838, tint = 5 },
	{ x = -1085.0, z = -23.2, w = 8.3, h = 45.7, rot = 1.4, tint = 8 },
	{ x = 211.9, z = 190.4, w = 6.2, h = 78.9, rot = 3.755, tint = 5 },
	{ x = -936.8, z = -103.8, w = 10.5, h = 99.7, rot = 3.976, tint = 8 },
	{ x = -423.9, z = -1027.3, w = 15.2, h = 98.4, rot = 5.817, tint = 3 },
	{ x = -50.2, z = 543.4, w = 8.1, h = 99.4, rot = 1.545, tint = 2 },
	{ x = -264.1, z = -202.6, w = 7.5, h = 64.7, rot = 2.305, tint = 4 },
	{ x = -291.8, z = -221.6, w = 15.5, h = 93.8, rot = 2.259, tint = 9 },
	{ x = 233.3, z = -749.9, w = 6.9, h = 72.8, rot = 4.52, tint = 6 },
	{ x = 827.8, z = 547.1, w = 12.6, h = 48.2, rot = 5.078, tint = 5 },
	{ x = -350.0, z = 1347.0, w = 13.8, h = 45.1, rot = 2.535, tint = 3 },
	{ x = 374.7, z = -1196.0, w = 9.8, h = 88.7, rot = 0.702, tint = 9 },
	{ x = 127.2, z = -220.2, w = 9.9, h = 78.8, rot = 1.391, tint = 6 },
	{ x = 169.8, z = 536.0, w = 11.4, h = 52.3, rot = 0.431, tint = 3 },
	{ x = -558.9, z = -493.5, w = 10.2, h = 64.1, rot = 2.682, tint = 4 },
	{ x = 732.2, z = 833.5, w = 12.7, h = 38.8, rot = 3.652, tint = 4 },
	{ x = 129.5, z = 92.8, w = 8.1, h = 61.9, rot = 4.665, tint = 8 },
	{ x = 1137.5, z = -272.6, w = 14.6, h = 81.6, rot = 5.777, tint = 4 },
	{ x = -559.4, z = 162.4, w = 14.5, h = 108.6, rot = 5.356, tint = 3 },
	{ x = 158.2, z = 133.0, w = 12.4, h = 69.3, rot = 3.592, tint = 0 },
	{ x = -262.3, z = -890.7, w = 15.1, h = 36.2, rot = 3.278, tint = 6 },
	{ x = 1303.2, z = 316.2, w = 10.6, h = 102.0, rot = 3.922, tint = 1 },
	{ x = 481.4, z = 521.2, w = 7.4, h = 95.9, rot = 5.422, tint = 4 },
	{ x = -372.7, z = 245.0, w = 7.3, h = 91.4, rot = 6.133, tint = 7 },
	{ x = 184.1, z = 230.1, w = 7.3, h = 66.8, rot = 0.375, tint = 7 },
	{ x = -560.0, z = -1137.8, w = 7.2, h = 58.9, rot = 5.195, tint = 2 },
	{ x = 403.5, z = -452.1, w = 8.0, h = 55.9, rot = 3.158, tint = 4 },
	{ x = 911.4, z = 374.6, w = 13.6, h = 72.0, rot = 6.176, tint = 8 },
	{ x = 424.8, z = 153.6, w = 12.0, h = 56.5, rot = 1.88, tint = 7 },
	{ x = 1169.0, z = -472.6, w = 13.3, h = 54.4, rot = 3.72, tint = 3 },
	{ x = 742.5, z = 591.9, w = 10.9, h = 40.3, rot = 5.242, tint = 0 },
	{ x = -1211.3, z = -388.6, w = 10.2, h = 73.4, rot = 2.417, tint = 8 },
	{ x = 721.8, z = 203.7, w = 13.0, h = 100.6, rot = 2.838, tint = 0 },
	{ x = 794.2, z = -986.9, w = 15.9, h = 75.7, rot = 4.127, tint = 3 },
	{ x = 231.9, z = 841.9, w = 6.7, h = 29.6, rot = 2.323, tint = 2 },
	{ x = -842.2, z = -1068.8, w = 8.2, h = 43.0, rot = 5.356, tint = 0 },
	{ x = 187.0, z = -1191.9, w = 13.3, h = 35.9, rot = 5.476, tint = 0 },
	{ x = 179.7, z = 344.5, w = 9.6, h = 42.3, rot = 1.894, tint = 8 },
	{ x = -1411.3, z = -362.5, w = 9.8, h = 87.4, rot = 5.237, tint = 5 },
	{ x = -178.2, z = 408.6, w = 6.9, h = 30.3, rot = 2.541, tint = 8 },
	{ x = 494.9, z = 145.0, w = 12.4, h = 41.1, rot = 3.914, tint = 8 },
	{ x = -247.7, z = -216.5, w = 15.0, h = 104.6, rot = 1.775, tint = 4 },
	{ x = 1068.5, z = 67.4, w = 6.9, h = 92.2, rot = 2.5, tint = 5 },
	{ x = -236.9, z = -487.4, w = 6.7, h = 98.2, rot = 0.876, tint = 5 },
	{ x = 214.4, z = -298.6, w = 15.1, h = 102.6, rot = 2.61, tint = 3 },
	{ x = -1352.1, z = -224.3, w = 8.1, h = 36.7, rot = 2.14, tint = 8 },
	{ x = 741.4, z = -32.0, w = 14.0, h = 80.3, rot = 5.327, tint = 8 },
	{ x = 659.1, z = 286.5, w = 10.0, h = 42.1, rot = 1.758, tint = 3 },
	{ x = -681.2, z = -559.3, w = 13.1, h = 41.5, rot = 1.079, tint = 0 },
	{ x = -173.6, z = 537.8, w = 15.5, h = 54.6, rot = 3.683, tint = 7 },
	{ x = 81.2, z = -242.1, w = 9.7, h = 82.9, rot = 1.475, tint = 7 },
	{ x = -423.9, z = 528.3, w = 10.5, h = 44.5, rot = 5.454, tint = 7 },
	{ x = -896.7, z = -1137.9, w = 13.6, h = 82.0, rot = 5.408, tint = 4 },
	{ x = -338.6, z = -1296.9, w = 6.6, h = 106.3, rot = 0.269, tint = 2 },
	{ x = 462.7, z = -258.9, w = 10.3, h = 76.1, rot = 0.563, tint = 2 },
	{ x = -1035.7, z = 207.4, w = 6.4, h = 99.6, rot = 5.673, tint = 7 },
	{ x = -239.0, z = -251.8, w = 15.0, h = 40.2, rot = 4.873, tint = 5 },
	{ x = -0.2, z = 169.8, w = 6.5, h = 75.7, rot = 0.976, tint = 4 },
	{ x = -374.8, z = -3.9, w = 12.0, h = 63.6, rot = 0.83, tint = 3 },
	{ x = -949.3, z = -78.4, w = 14.7, h = 35.6, rot = 6.122, tint = 6 },
	{ x = 594.2, z = -7.8, w = 11.4, h = 53.1, rot = 1.858, tint = 8 },
	{ x = -443.8, z = 102.3, w = 8.0, h = 58.7, rot = 1.172, tint = 2 },
	{ x = -522.1, z = 1140.9, w = 10.5, h = 67.1, rot = 1.01, tint = 4 },
	{ x = 1082.9, z = -286.0, w = 8.8, h = 56.3, rot = 1.255, tint = 0 },
	{ x = 312.1, z = -192.3, w = 8.5, h = 41.9, rot = 4.403, tint = 0 },
	{ x = -172.4, z = 149.0, w = 12.2, h = 46.4, rot = 5.571, tint = 0 },
	{ x = 315.1, z = -327.1, w = 9.5, h = 55.7, rot = 4.03, tint = 4 },
	{ x = -77.2, z = 1200.9, w = 14.7, h = 30.0, rot = 6.201, tint = 3 },
	{ x = -204.3, z = -460.7, w = 8.0, h = 31.5, rot = 1.746, tint = 2 },
	{ x = 231.0, z = -40.9, w = 10.7, h = 84.7, rot = 1.327, tint = 9 },
	{ x = -100.7, z = -173.7, w = 7.4, h = 99.0, rot = 1.555, tint = 8 },
	{ x = -756.8, z = 1094.0, w = 10.7, h = 97.6, rot = 4.549, tint = 8 },
	{ x = 414.9, z = -1333.7, w = 15.1, h = 48.7, rot = 2.532, tint = 1 },
	{ x = -234.4, z = 34.1, w = 6.0, h = 76.8, rot = 2.475, tint = 1 },
	{ x = 452.7, z = 940.1, w = 12.8, h = 98.8, rot = 3.212, tint = 8 },
	{ x = 363.4, z = 1406.9, w = 11.6, h = 58.1, rot = 2.921, tint = 4 },
	{ x = 666.9, z = 187.4, w = 8.6, h = 67.9, rot = 1.943, tint = 8 },
	{ x = 694.9, z = 598.5, w = 12.6, h = 75.4, rot = 0.675, tint = 1 },
	{ x = -668.9, z = 712.0, w = 10.3, h = 87.1, rot = 1.519, tint = 5 },
	{ x = -645.6, z = 231.0, w = 7.9, h = 53.2, rot = 1.281, tint = 6 },
	{ x = 96.7, z = 547.5, w = 15.8, h = 47.0, rot = 3.965, tint = 4 },
	{ x = -1133.3, z = -101.6, w = 11.9, h = 32.9, rot = 0.476, tint = 6 },
	{ x = 855.5, z = -584.3, w = 14.9, h = 108.1, rot = 5.599, tint = 5 },
	{ x = -647.0, z = 446.0, w = 11.6, h = 63.6, rot = 4.52, tint = 6 },
	{ x = -882.4, z = 1064.3, w = 12.9, h = 57.5, rot = 3.913, tint = 5 },
	{ x = -390.7, z = 88.4, w = 11.9, h = 47.2, rot = 2.241, tint = 1 },
	{ x = 1235.5, z = 310.2, w = 13.5, h = 38.6, rot = 3.657, tint = 6 },
	{ x = -71.2, z = 322.7, w = 6.1, h = 31.2, rot = 1.499, tint = 7 },
	{ x = -582.6, z = -1096.5, w = 7.8, h = 64.1, rot = 1.384, tint = 3 },
	{ x = -571.8, z = -883.6, w = 14.5, h = 104.2, rot = 2.516, tint = 5 },
	{ x = -1230.9, z = 737.2, w = 8.4, h = 91.2, rot = 6.152, tint = 8 },
	{ x = 204.7, z = 91.2, w = 6.5, h = 69.8, rot = 3.449, tint = 1 },
	{ x = 187.3, z = -385.3, w = 15.3, h = 59.8, rot = 2.198, tint = 9 },
	{ x = -332.4, z = 44.0, w = 6.3, h = 64.3, rot = 1.077, tint = 5 },
	{ x = -671.3, z = 395.7, w = 11.2, h = 42.1, rot = 2.047, tint = 0 },
	{ x = -887.1, z = 214.8, w = 10.0, h = 77.9, rot = 2.573, tint = 7 },
	{ x = -139.2, z = -855.2, w = 13.7, h = 84.8, rot = 4.981, tint = 1 },
	{ x = -719.3, z = -446.4, w = 15.8, h = 103.7, rot = 0.175, tint = 0 },
	{ x = 1248.4, z = 733.2, w = 8.6, h = 76.7, rot = 2.8, tint = 3 },
	{ x = -405.0, z = 207.6, w = 9.7, h = 102.4, rot = 0.268, tint = 8 },
	{ x = -707.4, z = 63.5, w = 6.6, h = 109.9, rot = 1.923, tint = 1 },
	{ x = 2.3, z = -405.2, w = 12.5, h = 48.3, rot = 4.768, tint = 8 },
	{ x = 79.4, z = 720.1, w = 13.5, h = 73.3, rot = 2.523, tint = 7 },
	{ x = -360.3, z = -1336.2, w = 6.3, h = 102.4, rot = 0.191, tint = 3 },
	{ x = 1424.5, z = 79.9, w = 13.1, h = 58.8, rot = 0.143, tint = 9 },
	{ x = 1073.4, z = 200.9, w = 10.7, h = 100.6, rot = 6.143, tint = 4 },
	{ x = -157.0, z = -761.5, w = 7.8, h = 105.1, rot = 4.443, tint = 2 },
	{ x = 1153.6, z = -180.5, w = 14.4, h = 72.4, rot = 4.322, tint = 6 },
	{ x = -378.2, z = -471.2, w = 8.0, h = 41.4, rot = 4.496, tint = 6 },
	{ x = -160.1, z = -98.2, w = 10.4, h = 45.7, rot = 4.925, tint = 8 },
	{ x = 855.1, z = 845.9, w = 6.4, h = 73.0, rot = 2.48, tint = 5 },
	{ x = 130.8, z = -1233.9, w = 15.7, h = 65.8, rot = 1.603, tint = 4 },
	{ x = -9.6, z = -922.1, w = 8.7, h = 98.2, rot = 0.933, tint = 1 },
	{ x = -196.5, z = 212.6, w = 10.2, h = 28.5, rot = 1.795, tint = 1 },
	{ x = 402.8, z = -780.1, w = 12.8, h = 91.1, rot = 2.445, tint = 7 },
	{ x = -216.5, z = -140.4, w = 6.4, h = 38.2, rot = 0.124, tint = 6 },
	{ x = 832.0, z = 865.3, w = 10.6, h = 87.5, rot = 4.168, tint = 1 },
	{ x = 78.7, z = 313.7, w = 9.1, h = 75.2, rot = 2.577, tint = 9 },
	{ x = -174.6, z = -250.1, w = 14.7, h = 45.8, rot = 3.072, tint = 7 },
	{ x = -549.9, z = -806.6, w = 8.3, h = 39.9, rot = 3.942, tint = 7 },
	{ x = 65.6, z = -187.5, w = 8.6, h = 55.7, rot = 6.209, tint = 1 },
	{ x = -1105.7, z = 550.0, w = 15.4, h = 51.3, rot = 0.684, tint = 6 },
	{ x = 624.0, z = -76.6, w = 9.5, h = 56.5, rot = 3.19, tint = 1 },
	{ x = -224.1, z = -97.8, w = 11.6, h = 104.0, rot = 1.156, tint = 2 },
	{ x = 627.6, z = -958.7, w = 10.9, h = 54.8, rot = 4.775, tint = 5 },
	{ x = -8.1, z = -166.7, w = 13.0, h = 34.5, rot = 0.522, tint = 8 },
	{ x = -898.5, z = 797.0, w = 13.7, h = 33.5, rot = 2.708, tint = 3 },
	{ x = 148.5, z = 113.1, w = 12.2, h = 107.5, rot = 2.818, tint = 7 },
	{ x = -277.1, z = 992.8, w = 15.5, h = 98.4, rot = 4.124, tint = 3 },
	{ x = -660.2, z = 198.2, w = 6.7, h = 56.8, rot = 4.237, tint = 9 },
	{ x = 481.6, z = -228.0, w = 7.7, h = 62.9, rot = 2.531, tint = 4 },
	{ x = -711.3, z = -79.6, w = 14.2, h = 36.2, rot = 4.9, tint = 6 },
	{ x = 408.6, z = 202.4, w = 13.8, h = 28.3, rot = 5.504, tint = 0 },
	{ x = -374.9, z = 1177.6, w = 9.5, h = 91.4, rot = 2.825, tint = 7 },
	{ x = 1033.8, z = 554.1, w = 11.5, h = 96.5, rot = 3.724, tint = 8 },
	{ x = -634.2, z = -801.5, w = 15.3, h = 62.2, rot = 3.531, tint = 0 },
	{ x = -1170.3, z = 127.6, w = 13.4, h = 88.5, rot = 4.113, tint = 9 },
	{ x = -444.1, z = -678.8, w = 12.8, h = 42.7, rot = 3.473, tint = 5 },
	{ x = 506.5, z = -243.5, w = 13.7, h = 103.2, rot = 2.612, tint = 6 },
	{ x = 457.4, z = -1359.1, w = 10.3, h = 28.5, rot = 0.466, tint = 6 },
}


-- ============================================================
-- W.dress — раскладка банков по миру (бюджет 180 партов)
-- ============================================================

W.dressStats = { parts = 0, banks = 0 }

function dressColor(tint)
	return W.DRESS_COLORS[(tint % #W.DRESS_COLORS) + 1]
end

function dressMat(tint)
	return W.DRESS_MATS[(tint % #W.DRESS_MATS) + 1]
end

local function dressPart(size, cframe, tint, name)
	local part = W.make({
		Name = name,
		Size = size,
		Material = dressMat(tint),
		Color = dressColor(tint),
		CFrame = cframe,
	})
	part.CastShadow = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	W.dressStats.parts = W.dressStats.parts + 1
	return part
end

local function dressAt(entry, y)
	return W.origin + Vector3.new(entry.x, y, entry.z)
end

function W.dressRuins(budgetLeft)
	local list = W.BANK.ruins
	local step = 18
	for i = 1, #list, step do
		if W.dressStats.parts >= budgetLeft then
			return
		end
		local e = list[i]
		local pos = dressAt(e, e.h * 0.5 - 6)
		local tilt = CFrame.Angles(F.rand(-0.06, 0.06), e.rot, F.rand(-0.06, 0.06))
		dressPart(Vector3.new(e.w, e.h, e.d), CFrame.new(pos) * tilt, e.tint, "dressRuin" .. string.upper(tostring(i)))
	end
	W.dressStats.banks = W.dressStats.banks + 1
end

function W.dressSpires(budgetLeft)
	local list = W.BANK.spires
	local step = 16
	for i = 1, #list, step do
		if W.dressStats.parts >= budgetLeft then
			return
		end
		local e = list[i]
		local pos = dressAt(e, e.h * 0.5 - 10)
		local top = pos + Vector3.new(0, e.h * 0.5, 0)
		dressPart(Vector3.new(e.w, e.h, e.d), CFrame.new(pos) * CFrame.Angles(F.rand(-0.09, 0.09), e.rot, F.rand(-0.09, 0.09)), e.tint, "dressSpire" .. tostring(i))
		dressPart(Vector3.new(e.w * 0.4, e.h * 0.16, e.d * 0.4), CFrame.new(top + Vector3.new(0, e.h * 0.06, 0)) * CFrame.Angles(F.rand(-0.3, 0.3), e.rot, F.rand(-0.3, 0.3)), e.tint, "dressSpireTip" .. tostring(i))
	end
	W.dressStats.banks = W.dressStats.banks + 1
end

function W.dressObelisks(budgetLeft)
	local list = W.BANK.obelisks
	local step = 18
	for i = 1, #list, step do
		if W.dressStats.parts >= budgetLeft then
			return
		end
		local e = list[i]
		local pos = dressAt(e, e.h * 0.5 - 8)
		dressPart(Vector3.new(e.w, e.h, e.d), CFrame.new(pos) * CFrame.Angles(0, e.rot, 0), e.tint, "dressObelisk" .. tostring(i))
	end
	W.dressStats.banks = W.dressStats.banks + 1
end

function W.dressArches(budgetLeft)
	local list = W.BANK.arches
	local step = 26
	for i = 1, #list, step do
		if W.dressStats.parts + 3 > budgetLeft then
			return
		end
		local e = list[i]
		local base = dressAt(e, 2)
		local half = e.span * 0.5
		local right = Vector3.new(math.cos(e.rot), 0, math.sin(e.rot)) * half
		local legSize = Vector3.new(e.d, e.h, e.d)
		dressPart(legSize, CFrame.new(base + right + Vector3.new(0, e.h * 0.5, 0)) * CFrame.Angles(0, e.rot, 0), e.tint, "dressArchL" .. tostring(i))
		dressPart(legSize, CFrame.new(base - right + Vector3.new(0, e.h * 0.5, 0)) * CFrame.Angles(0, e.rot, 0), e.tint, "dressArchR" .. tostring(i))
		dressPart(Vector3.new(e.span + e.d, e.h * 0.18, e.d), CFrame.new(base + Vector3.new(0, e.h + e.h * 0.09, 0)) * CFrame.Angles(0, e.rot, 0), e.tint, "dressArchTop" .. tostring(i))
	end
	W.dressStats.banks = W.dressStats.banks + 1
end

function W.dressTrees(budgetLeft)
	local list = W.BANK.deadTrees
	local step = 25
	for i = 1, #list, step do
		if W.dressStats.parts + 3 > budgetLeft then
			return
		end
		local e = list[i]
		local base = dressAt(e, 0)
		local trunkSize = Vector3.new(e.w * 0.4, e.h, e.w * 0.4)
		dressPart(trunkSize, CFrame.new(base + Vector3.new(0, e.h * 0.5, 0)) * CFrame.Angles(F.rand(-0.05, 0.05), e.rot, F.rand(-0.05, 0.05)), e.tint, "dressTrunk" .. tostring(i))
		for b = 1, 2 do
			local ang = e.rot + (b == 1 and 0.9 or -1.2)
			local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
			local branchPos = base + Vector3.new(0, e.h * (0.5 + b * 0.12), 0) + dir * (e.w * 0.5)
			dressPart(Vector3.new(e.w * 0.22, e.h * 0.3, e.w * 0.22), CFrame.new(branchPos) * CFrame.Angles(0.6 * b, ang, 0.35), e.tint, "dressBranch" .. tostring(i) .. "_" .. tostring(b))
		end
	end
	W.dressStats.banks = W.dressStats.banks + 1
end

function W.dressWrecks(budgetLeft)
	local list = W.BANK.wrecks
	local step = 24
	for i = 1, #list, step do
		if W.dressStats.parts + 2 > budgetLeft then
			return
		end
		local e = list[i]
		local base = dressAt(e, e.h * 0.5 + 1)
		local body = CFrame.new(base) * CFrame.Angles(F.rand(-0.12, 0.12), e.rot, F.rand(-0.2, 0.2))
		dressPart(Vector3.new(e.w, e.h, e.d), body, e.tint, "dressWreck" .. tostring(i))
		dressPart(Vector3.new(e.w * 0.7, e.h * 0.5, e.d * 0.28), body * CFrame.new(0, e.h * 0.6, -e.d * 0.22), e.tint + 3, "dressWreckCab" .. tostring(i))
	end
	W.dressStats.banks = W.dressStats.banks + 1
end

function W.dressLamps(budgetLeft)
	local list = W.BANK.lamps
	local step = 30
	for i = 1, #list, step do
		if W.dressStats.parts + 2 > budgetLeft then
			return
		end
		local e = list[i]
		local base = dressAt(e, 0)
		dressPart(Vector3.new(1.6, e.h, 1.6), CFrame.new(base + Vector3.new(0, e.h * 0.5, 0)) * CFrame.Angles(0, e.rot, 0), e.tint, "dressLampPost" .. tostring(i))
		dressPart(Vector3.new(6, 2.4, 6), CFrame.new(base + Vector3.new(0, e.h + 1.2, 0)) * CFrame.Angles(0, e.rot, 0), e.tint + 5, "dressLampHead" .. tostring(i))
	end
	W.dressStats.banks = W.dressStats.banks + 1
end

function W.dressWalls(budgetLeft)
	local list = W.BANK.walls
	local step = 26
	for i = 1, #list, step do
		if W.dressStats.parts >= budgetLeft then
			return
		end
		local e = list[i]
		local base = dressAt(e, e.h * 0.5)
		dressPart(Vector3.new(e.w, e.h, e.d), CFrame.new(base) * CFrame.Angles(0, e.rot, F.rand(-0.04, 0.04)), e.tint, "dressWall" .. tostring(i))
	end
	W.dressStats.banks = W.dressStats.banks + 1
end

function W.dressPillars(budgetLeft)
	local list = W.BANK.pillars
	local step = 22
	for i = 1, #list, step do
		if W.dressStats.parts + 3 > budgetLeft then
			return
		end
		local e = list[i]
		local base = dressAt(e, 0)
		dressPart(Vector3.new(e.w * 1.8, e.w * 0.6, e.w * 1.8), CFrame.new(base + Vector3.new(0, e.w * 0.3, 0)) * CFrame.Angles(0, e.rot, 0), e.tint, "dressPillarBase" .. tostring(i))
		dressPart(Vector3.new(e.w, e.h, e.w), CFrame.new(base + Vector3.new(0, e.h * 0.5 + e.w * 0.6, 0)) * CFrame.Angles(F.rand(-0.03, 0.03), e.rot, F.rand(-0.03, 0.03)), e.tint, "dressPillarShaft" .. tostring(i))
		dressPart(Vector3.new(e.w * 2, e.w * 0.7, e.w * 2), CFrame.new(base + Vector3.new(0, e.h + e.w * 0.95, 0)) * CFrame.Angles(0, e.rot, 0), e.tint + 2, "dressPillarCap" .. tostring(i))
	end
	W.dressStats.banks = W.dressStats.banks + 1
end

function W.dress()
	if W.dressed or not W.folder then
		return
	end
	W.dressed = true
	local budget = 172
	W.dressStats.parts = 0
	W.dressStats.banks = 7
	W.dressRuins(budget)
	W.dressSpires(budget)
	W.dressObelisks(budget)
	W.dressArches(budget)
	W.dressTrees(budget)
	W.dressWrecks(budget)
	W.dressLamps(budget)
	W.dressWalls(budget)
	W.dressPillars(budget)
end
-- ============================================================
-- DOZA NUCLEAR // 10 SOUND DESIGN
-- 480 рецептов слоёв для взрыва, 12 микросцен детонации,
-- дальние бумы, гул гриба, стекло и обвалы.
-- ============================================================

S.RECIPES = {
	{ sub = 1.50, body = 1.12, crack = 0.53, air = 0.20, debris = 0.35, pitch = 0.942 },
	{ sub = 1.30, body = 1.43, crack = 0.57, air = 0.26, debris = 0.26, pitch = 0.869 },
	{ sub = 2.13, body = 1.42, crack = 0.46, air = 0.46, debris = 0.59, pitch = 0.863 },
	{ sub = 1.39, body = 1.14, crack = 0.54, air = 0.43, debris = 0.37, pitch = 0.986 },
	{ sub = 1.57, body = 0.93, crack = 0.59, air = 0.48, debris = 0.22, pitch = 0.931 },
	{ sub = 1.32, body = 1.58, crack = 0.98, air = 0.32, debris = 0.26, pitch = 0.975 },
	{ sub = 1.60, body = 1.10, crack = 0.67, air = 0.51, debris = 0.54, pitch = 0.971 },
	{ sub = 1.47, body = 1.03, crack = 0.53, air = 0.30, debris = 0.26, pitch = 0.860 },
	{ sub = 1.49, body = 0.94, crack = 0.63, air = 0.24, debris = 0.59, pitch = 0.912 },
	{ sub = 1.58, body = 1.36, crack = 0.99, air = 0.20, debris = 0.35, pitch = 0.916 },
	{ sub = 1.48, body = 1.43, crack = 0.91, air = 0.52, debris = 0.32, pitch = 0.906 },
	{ sub = 2.04, body = 1.55, crack = 0.95, air = 0.50, debris = 0.51, pitch = 0.984 },
	{ sub = 2.13, body = 1.54, crack = 0.79, air = 0.20, debris = 0.27, pitch = 0.896 },
	{ sub = 1.99, body = 1.02, crack = 0.93, air = 0.27, debris = 0.43, pitch = 0.949 },
	{ sub = 2.18, body = 1.57, crack = 0.61, air = 0.28, debris = 0.54, pitch = 0.872 },
	{ sub = 1.43, body = 1.08, crack = 0.93, air = 0.25, debris = 0.37, pitch = 0.923 },
	{ sub = 1.97, body = 1.45, crack = 0.88, air = 0.39, debris = 0.31, pitch = 0.871 },
	{ sub = 1.44, body = 1.46, crack = 0.81, air = 0.52, debris = 0.51, pitch = 0.989 },
	{ sub = 1.89, body = 1.16, crack = 0.99, air = 0.28, debris = 0.39, pitch = 0.990 },
	{ sub = 1.93, body = 0.92, crack = 0.96, air = 0.44, debris = 0.22, pitch = 0.886 },
	{ sub = 2.01, body = 1.12, crack = 0.77, air = 0.22, debris = 0.38, pitch = 0.892 },
	{ sub = 2.08, body = 1.35, crack = 0.46, air = 0.51, debris = 0.50, pitch = 0.925 },
	{ sub = 2.00, body = 1.00, crack = 0.74, air = 0.34, debris = 0.52, pitch = 0.889 },
	{ sub = 1.81, body = 1.41, crack = 0.71, air = 0.41, debris = 0.55, pitch = 0.920 },
	{ sub = 1.57, body = 1.32, crack = 0.55, air = 0.50, debris = 0.36, pitch = 0.872 },
	{ sub = 1.74, body = 0.93, crack = 0.64, air = 0.41, debris = 0.43, pitch = 0.965 },
	{ sub = 2.17, body = 0.96, crack = 0.69, air = 0.51, debris = 0.54, pitch = 0.915 },
	{ sub = 2.15, body = 1.14, crack = 0.92, air = 0.44, debris = 0.48, pitch = 0.974 },
	{ sub = 1.45, body = 1.29, crack = 0.60, air = 0.53, debris = 0.56, pitch = 0.901 },
	{ sub = 2.13, body = 0.97, crack = 0.80, air = 0.52, debris = 0.40, pitch = 0.931 },
	{ sub = 1.49, body = 1.39, crack = 0.66, air = 0.29, debris = 0.37, pitch = 0.975 },
	{ sub = 2.15, body = 1.12, crack = 0.77, air = 0.32, debris = 0.38, pitch = 0.922 },
	{ sub = 1.90, body = 0.97, crack = 0.61, air = 0.42, debris = 0.30, pitch = 0.891 },
	{ sub = 2.19, body = 1.40, crack = 0.94, air = 0.55, debris = 0.63, pitch = 0.922 },
	{ sub = 2.20, body = 1.60, crack = 0.45, air = 0.34, debris = 0.40, pitch = 0.902 },
	{ sub = 1.55, body = 1.16, crack = 0.92, air = 0.25, debris = 0.60, pitch = 0.862 },
	{ sub = 1.94, body = 1.06, crack = 0.71, air = 0.54, debris = 0.27, pitch = 0.862 },
	{ sub = 1.79, body = 1.34, crack = 0.78, air = 0.44, debris = 0.28, pitch = 0.906 },
	{ sub = 1.81, body = 1.00, crack = 0.85, air = 0.44, debris = 0.43, pitch = 0.962 },
	{ sub = 1.47, body = 0.91, crack = 0.90, air = 0.31, debris = 0.52, pitch = 0.974 },
	{ sub = 2.18, body = 1.21, crack = 0.70, air = 0.51, debris = 0.21, pitch = 0.884 },
	{ sub = 2.07, body = 1.53, crack = 0.60, air = 0.35, debris = 0.25, pitch = 0.913 },
	{ sub = 1.68, body = 0.98, crack = 0.95, air = 0.24, debris = 0.40, pitch = 0.870 },
	{ sub = 2.08, body = 1.07, crack = 0.42, air = 0.31, debris = 0.57, pitch = 0.945 },
	{ sub = 2.06, body = 1.31, crack = 0.92, air = 0.34, debris = 0.24, pitch = 0.960 },
	{ sub = 1.58, body = 1.28, crack = 0.94, air = 0.50, debris = 0.44, pitch = 0.915 },
	{ sub = 2.11, body = 1.52, crack = 0.83, air = 0.52, debris = 0.39, pitch = 0.936 },
	{ sub = 1.87, body = 1.56, crack = 0.46, air = 0.39, debris = 0.39, pitch = 0.986 },
	{ sub = 1.91, body = 0.98, crack = 0.95, air = 0.35, debris = 0.38, pitch = 0.916 },
	{ sub = 1.61, body = 1.50, crack = 0.57, air = 0.39, debris = 0.21, pitch = 0.943 },
	{ sub = 1.55, body = 1.39, crack = 0.92, air = 0.44, debris = 0.41, pitch = 0.942 },
	{ sub = 1.47, body = 0.97, crack = 0.94, air = 0.20, debris = 0.28, pitch = 0.975 },
	{ sub = 1.39, body = 1.04, crack = 0.76, air = 0.34, debris = 0.27, pitch = 0.863 },
	{ sub = 1.91, body = 1.49, crack = 0.86, air = 0.49, debris = 0.48, pitch = 0.865 },
	{ sub = 1.84, body = 1.58, crack = 0.45, air = 0.22, debris = 0.59, pitch = 0.960 },
	{ sub = 1.96, body = 1.20, crack = 0.73, air = 0.32, debris = 0.54, pitch = 0.939 },
	{ sub = 2.15, body = 1.18, crack = 0.78, air = 0.31, debris = 0.49, pitch = 0.896 },
	{ sub = 1.88, body = 1.57, crack = 0.67, air = 0.42, debris = 0.64, pitch = 0.974 },
	{ sub = 1.65, body = 1.54, crack = 0.86, air = 0.39, debris = 0.49, pitch = 0.904 },
	{ sub = 1.59, body = 0.95, crack = 1.00, air = 0.44, debris = 0.54, pitch = 0.930 },
	{ sub = 1.81, body = 1.28, crack = 1.00, air = 0.28, debris = 0.56, pitch = 0.923 },
	{ sub = 1.98, body = 0.92, crack = 0.74, air = 0.48, debris = 0.21, pitch = 0.893 },
	{ sub = 1.32, body = 0.92, crack = 0.60, air = 0.45, debris = 0.49, pitch = 0.897 },
	{ sub = 1.59, body = 1.43, crack = 0.47, air = 0.50, debris = 0.24, pitch = 0.913 },
	{ sub = 1.52, body = 1.34, crack = 0.73, air = 0.34, debris = 0.60, pitch = 0.971 },
	{ sub = 2.05, body = 1.49, crack = 0.42, air = 0.22, debris = 0.45, pitch = 0.923 },
	{ sub = 1.88, body = 1.15, crack = 0.67, air = 0.27, debris = 0.65, pitch = 0.958 },
	{ sub = 1.63, body = 1.51, crack = 0.43, air = 0.54, debris = 0.46, pitch = 0.953 },
	{ sub = 2.19, body = 1.46, crack = 0.58, air = 0.54, debris = 0.27, pitch = 0.860 },
	{ sub = 1.87, body = 1.10, crack = 0.60, air = 0.30, debris = 0.57, pitch = 0.945 },
	{ sub = 1.90, body = 1.21, crack = 0.91, air = 0.26, debris = 0.46, pitch = 0.939 },
	{ sub = 1.84, body = 1.57, crack = 0.63, air = 0.23, debris = 0.55, pitch = 0.897 },
	{ sub = 1.99, body = 1.48, crack = 0.76, air = 0.32, debris = 0.27, pitch = 0.988 },
	{ sub = 1.48, body = 1.48, crack = 0.83, air = 0.51, debris = 0.62, pitch = 0.977 },
	{ sub = 1.64, body = 1.16, crack = 0.72, air = 0.28, debris = 0.46, pitch = 0.918 },
	{ sub = 1.91, body = 1.08, crack = 0.90, air = 0.30, debris = 0.40, pitch = 0.940 },
	{ sub = 1.51, body = 1.03, crack = 0.48, air = 0.44, debris = 0.32, pitch = 0.939 },
	{ sub = 1.55, body = 1.11, crack = 1.00, air = 0.43, debris = 0.58, pitch = 0.851 },
	{ sub = 1.90, body = 1.29, crack = 0.49, air = 0.49, debris = 0.26, pitch = 0.861 },
	{ sub = 1.44, body = 0.99, crack = 0.62, air = 0.48, debris = 0.59, pitch = 0.957 },
	{ sub = 1.66, body = 1.43, crack = 0.99, air = 0.25, debris = 0.61, pitch = 0.978 },
	{ sub = 1.42, body = 1.42, crack = 0.95, air = 0.31, debris = 0.58, pitch = 0.872 },
	{ sub = 2.01, body = 1.55, crack = 0.99, air = 0.39, debris = 0.62, pitch = 0.887 },
	{ sub = 1.84, body = 1.08, crack = 0.95, air = 0.47, debris = 0.57, pitch = 0.905 },
	{ sub = 1.30, body = 1.38, crack = 0.41, air = 0.30, debris = 0.42, pitch = 0.898 },
	{ sub = 1.77, body = 1.18, crack = 0.78, air = 0.54, debris = 0.30, pitch = 0.978 },
	{ sub = 1.62, body = 1.24, crack = 0.66, air = 0.38, debris = 0.63, pitch = 0.988 },
	{ sub = 1.89, body = 1.02, crack = 0.69, air = 0.20, debris = 0.47, pitch = 0.963 },
	{ sub = 1.31, body = 1.22, crack = 0.49, air = 0.39, debris = 0.51, pitch = 0.889 },
	{ sub = 1.49, body = 1.35, crack = 0.96, air = 0.42, debris = 0.53, pitch = 0.980 },
	{ sub = 1.31, body = 0.97, crack = 0.89, air = 0.43, debris = 0.52, pitch = 0.936 },
	{ sub = 1.47, body = 1.57, crack = 0.76, air = 0.43, debris = 0.24, pitch = 0.864 },
	{ sub = 1.46, body = 0.93, crack = 0.68, air = 0.39, debris = 0.25, pitch = 0.912 },
	{ sub = 1.63, body = 0.93, crack = 0.97, air = 0.54, debris = 0.45, pitch = 0.931 },
	{ sub = 1.50, body = 1.48, crack = 0.69, air = 0.49, debris = 0.42, pitch = 0.939 },
	{ sub = 2.10, body = 1.57, crack = 0.56, air = 0.32, debris = 0.61, pitch = 0.892 },
	{ sub = 2.10, body = 0.92, crack = 0.64, air = 0.22, debris = 0.38, pitch = 0.915 },
	{ sub = 1.53, body = 1.42, crack = 0.78, air = 0.29, debris = 0.50, pitch = 0.983 },
	{ sub = 2.20, body = 1.59, crack = 0.65, air = 0.54, debris = 0.62, pitch = 0.875 },
	{ sub = 1.31, body = 1.06, crack = 0.62, air = 0.20, debris = 0.45, pitch = 0.908 },
	{ sub = 1.67, body = 1.27, crack = 0.46, air = 0.54, debris = 0.63, pitch = 0.861 },
	{ sub = 1.55, body = 1.57, crack = 0.88, air = 0.21, debris = 0.38, pitch = 0.904 },
	{ sub = 1.93, body = 1.06, crack = 0.88, air = 0.44, debris = 0.32, pitch = 0.933 },
	{ sub = 2.16, body = 1.35, crack = 0.88, air = 0.27, debris = 0.65, pitch = 0.850 },
	{ sub = 1.38, body = 1.51, crack = 0.41, air = 0.34, debris = 0.31, pitch = 0.956 },
	{ sub = 1.89, body = 1.36, crack = 0.60, air = 0.39, debris = 0.38, pitch = 0.982 },
	{ sub = 1.42, body = 1.04, crack = 0.56, air = 0.41, debris = 0.52, pitch = 0.857 },
	{ sub = 1.45, body = 0.95, crack = 0.74, air = 0.38, debris = 0.34, pitch = 0.918 },
	{ sub = 2.16, body = 1.58, crack = 0.60, air = 0.29, debris = 0.37, pitch = 0.930 },
	{ sub = 1.94, body = 0.98, crack = 0.44, air = 0.32, debris = 0.60, pitch = 0.953 },
	{ sub = 1.32, body = 1.02, crack = 0.51, air = 0.47, debris = 0.29, pitch = 0.855 },
	{ sub = 1.95, body = 1.26, crack = 0.86, air = 0.30, debris = 0.22, pitch = 0.984 },
	{ sub = 1.89, body = 1.45, crack = 0.59, air = 0.40, debris = 0.55, pitch = 0.939 },
	{ sub = 1.53, body = 1.24, crack = 0.84, air = 0.48, debris = 0.53, pitch = 0.989 },
	{ sub = 1.31, body = 1.19, crack = 0.64, air = 0.31, debris = 0.30, pitch = 0.953 },
	{ sub = 2.20, body = 1.34, crack = 0.85, air = 0.47, debris = 0.26, pitch = 0.975 },
	{ sub = 2.15, body = 1.03, crack = 0.41, air = 0.29, debris = 0.27, pitch = 0.889 },
	{ sub = 2.06, body = 0.92, crack = 0.96, air = 0.45, debris = 0.42, pitch = 0.984 },
	{ sub = 1.44, body = 0.96, crack = 0.95, air = 0.22, debris = 0.27, pitch = 0.882 },
	{ sub = 1.64, body = 1.42, crack = 0.58, air = 0.37, debris = 0.52, pitch = 0.940 },
	{ sub = 1.48, body = 1.28, crack = 0.59, air = 0.39, debris = 0.64, pitch = 0.960 },
	{ sub = 1.42, body = 1.47, crack = 0.43, air = 0.34, debris = 0.28, pitch = 0.927 },
	{ sub = 1.46, body = 1.36, crack = 0.67, air = 0.52, debris = 0.28, pitch = 0.978 },
	{ sub = 1.81, body = 1.35, crack = 0.67, air = 0.26, debris = 0.57, pitch = 0.867 },
	{ sub = 1.88, body = 1.34, crack = 0.94, air = 0.39, debris = 0.25, pitch = 0.934 },
	{ sub = 1.92, body = 1.52, crack = 0.78, air = 0.52, debris = 0.64, pitch = 0.858 },
	{ sub = 1.89, body = 1.10, crack = 0.52, air = 0.49, debris = 0.27, pitch = 0.888 },
	{ sub = 2.06, body = 1.11, crack = 0.77, air = 0.34, debris = 0.59, pitch = 0.870 },
	{ sub = 1.93, body = 1.29, crack = 0.78, air = 0.22, debris = 0.22, pitch = 0.916 },
	{ sub = 1.44, body = 1.32, crack = 0.52, air = 0.24, debris = 0.20, pitch = 0.974 },
	{ sub = 1.94, body = 1.51, crack = 0.88, air = 0.30, debris = 0.43, pitch = 0.946 },
	{ sub = 1.53, body = 1.23, crack = 0.65, air = 0.23, debris = 0.21, pitch = 0.893 },
	{ sub = 2.20, body = 1.16, crack = 0.67, air = 0.45, debris = 0.51, pitch = 0.903 },
	{ sub = 2.18, body = 1.08, crack = 0.54, air = 0.26, debris = 0.30, pitch = 0.918 },
	{ sub = 1.45, body = 1.38, crack = 0.69, air = 0.27, debris = 0.42, pitch = 0.901 },
	{ sub = 2.17, body = 1.19, crack = 0.96, air = 0.45, debris = 0.25, pitch = 0.972 },
	{ sub = 1.78, body = 1.32, crack = 0.49, air = 0.48, debris = 0.62, pitch = 0.861 },
	{ sub = 1.96, body = 1.22, crack = 0.63, air = 0.50, debris = 0.22, pitch = 0.866 },
	{ sub = 1.56, body = 1.37, crack = 0.72, air = 0.27, debris = 0.37, pitch = 0.956 },
	{ sub = 1.68, body = 1.02, crack = 0.70, air = 0.29, debris = 0.37, pitch = 0.895 },
	{ sub = 1.37, body = 1.50, crack = 0.81, air = 0.41, debris = 0.33, pitch = 0.965 },
	{ sub = 2.15, body = 0.96, crack = 0.96, air = 0.35, debris = 0.58, pitch = 0.940 },
	{ sub = 1.67, body = 1.09, crack = 0.87, air = 0.52, debris = 0.30, pitch = 0.964 },
	{ sub = 2.12, body = 1.18, crack = 0.70, air = 0.44, debris = 0.25, pitch = 0.960 },
	{ sub = 1.33, body = 1.49, crack = 0.89, air = 0.26, debris = 0.27, pitch = 0.970 },
	{ sub = 1.81, body = 1.09, crack = 0.66, air = 0.54, debris = 0.40, pitch = 0.894 },
	{ sub = 1.44, body = 1.41, crack = 0.62, air = 0.31, debris = 0.41, pitch = 0.865 },
	{ sub = 1.71, body = 1.39, crack = 0.59, air = 0.24, debris = 0.50, pitch = 0.857 },
	{ sub = 1.59, body = 1.44, crack = 0.47, air = 0.26, debris = 0.60, pitch = 0.908 },
	{ sub = 1.41, body = 1.18, crack = 0.80, air = 0.54, debris = 0.45, pitch = 0.988 },
	{ sub = 1.50, body = 1.07, crack = 0.51, air = 0.45, debris = 0.65, pitch = 0.967 },
	{ sub = 1.78, body = 1.28, crack = 0.81, air = 0.32, debris = 0.46, pitch = 0.869 },
	{ sub = 1.77, body = 1.48, crack = 0.65, air = 0.27, debris = 0.21, pitch = 0.923 },
	{ sub = 1.72, body = 0.94, crack = 0.74, air = 0.29, debris = 0.49, pitch = 0.870 },
	{ sub = 1.75, body = 1.47, crack = 0.81, air = 0.48, debris = 0.53, pitch = 0.893 },
	{ sub = 1.82, body = 1.44, crack = 0.47, air = 0.22, debris = 0.22, pitch = 0.921 },
	{ sub = 2.12, body = 1.05, crack = 0.64, air = 0.30, debris = 0.56, pitch = 0.899 },
	{ sub = 1.34, body = 1.04, crack = 0.86, air = 0.34, debris = 0.60, pitch = 0.853 },
	{ sub = 1.47, body = 1.49, crack = 0.69, air = 0.51, debris = 0.22, pitch = 0.873 },
	{ sub = 2.06, body = 1.14, crack = 0.89, air = 0.55, debris = 0.33, pitch = 0.975 },
	{ sub = 2.11, body = 1.31, crack = 0.68, air = 0.44, debris = 0.30, pitch = 0.939 },
	{ sub = 1.38, body = 0.97, crack = 0.68, air = 0.53, debris = 0.35, pitch = 0.971 },
	{ sub = 1.64, body = 1.24, crack = 0.97, air = 0.49, debris = 0.45, pitch = 0.974 },
	{ sub = 1.42, body = 1.01, crack = 0.91, air = 0.41, debris = 0.28, pitch = 0.920 },
	{ sub = 1.63, body = 1.52, crack = 0.87, air = 0.43, debris = 0.56, pitch = 0.985 },
	{ sub = 1.82, body = 1.41, crack = 0.76, air = 0.55, debris = 0.64, pitch = 0.943 },
	{ sub = 1.49, body = 1.54, crack = 0.47, air = 0.23, debris = 0.54, pitch = 0.893 },
	{ sub = 1.71, body = 1.11, crack = 0.50, air = 0.52, debris = 0.28, pitch = 0.907 },
	{ sub = 2.05, body = 1.12, crack = 0.40, air = 0.22, debris = 0.21, pitch = 0.921 },
	{ sub = 1.44, body = 1.02, crack = 0.83, air = 0.31, debris = 0.34, pitch = 0.856 },
	{ sub = 1.90, body = 1.10, crack = 0.48, air = 0.37, debris = 0.35, pitch = 0.884 },
	{ sub = 1.93, body = 1.23, crack = 0.62, air = 0.35, debris = 0.42, pitch = 0.935 },
	{ sub = 1.90, body = 0.97, crack = 0.69, air = 0.33, debris = 0.21, pitch = 0.979 },
	{ sub = 1.72, body = 1.08, crack = 0.99, air = 0.52, debris = 0.28, pitch = 0.929 },
	{ sub = 2.08, body = 0.93, crack = 0.91, air = 0.47, debris = 0.22, pitch = 0.919 },
	{ sub = 1.99, body = 1.03, crack = 0.42, air = 0.37, debris = 0.37, pitch = 0.909 },
	{ sub = 1.51, body = 1.43, crack = 0.43, air = 0.27, debris = 0.34, pitch = 0.907 },
	{ sub = 1.62, body = 1.37, crack = 0.42, air = 0.43, debris = 0.42, pitch = 0.873 },
	{ sub = 1.51, body = 1.56, crack = 0.64, air = 0.36, debris = 0.23, pitch = 0.854 },
	{ sub = 1.89, body = 1.36, crack = 0.84, air = 0.55, debris = 0.24, pitch = 0.938 },
	{ sub = 2.00, body = 1.35, crack = 0.84, air = 0.49, debris = 0.37, pitch = 0.932 },
	{ sub = 1.59, body = 1.06, crack = 0.79, air = 0.26, debris = 0.56, pitch = 0.868 },
	{ sub = 1.36, body = 1.33, crack = 0.60, air = 0.31, debris = 0.30, pitch = 0.958 },
	{ sub = 1.71, body = 1.49, crack = 0.98, air = 0.38, debris = 0.30, pitch = 0.902 },
	{ sub = 2.09, body = 1.51, crack = 0.89, air = 0.43, debris = 0.28, pitch = 0.903 },
	{ sub = 1.95, body = 1.43, crack = 0.63, air = 0.37, debris = 0.38, pitch = 0.909 },
	{ sub = 1.79, body = 0.98, crack = 0.85, air = 0.33, debris = 0.52, pitch = 0.874 },
	{ sub = 1.95, body = 1.54, crack = 0.83, air = 0.21, debris = 0.61, pitch = 0.978 },
	{ sub = 1.98, body = 1.29, crack = 0.94, air = 0.25, debris = 0.56, pitch = 0.990 },
	{ sub = 2.07, body = 1.31, crack = 0.76, air = 0.24, debris = 0.20, pitch = 0.940 },
	{ sub = 2.08, body = 1.20, crack = 0.52, air = 0.41, debris = 0.43, pitch = 0.905 },
	{ sub = 1.72, body = 1.06, crack = 0.55, air = 0.49, debris = 0.36, pitch = 0.930 },
	{ sub = 1.37, body = 1.59, crack = 0.75, air = 0.44, debris = 0.21, pitch = 0.855 },
	{ sub = 1.49, body = 1.32, crack = 0.41, air = 0.25, debris = 0.48, pitch = 0.883 },
	{ sub = 1.97, body = 1.48, crack = 0.78, air = 0.20, debris = 0.50, pitch = 0.859 },
	{ sub = 1.93, body = 1.58, crack = 0.81, air = 0.45, debris = 0.62, pitch = 0.863 },
	{ sub = 1.49, body = 0.97, crack = 0.67, air = 0.43, debris = 0.37, pitch = 0.977 },
	{ sub = 1.59, body = 1.21, crack = 0.73, air = 0.55, debris = 0.39, pitch = 0.956 },
	{ sub = 1.59, body = 1.02, crack = 0.72, air = 0.22, debris = 0.62, pitch = 0.912 },
	{ sub = 2.18, body = 0.98, crack = 0.68, air = 0.51, debris = 0.27, pitch = 0.980 },
	{ sub = 1.61, body = 1.05, crack = 0.57, air = 0.51, debris = 0.53, pitch = 0.959 },
	{ sub = 1.84, body = 0.94, crack = 0.97, air = 0.42, debris = 0.33, pitch = 0.953 },
	{ sub = 1.56, body = 1.45, crack = 0.57, air = 0.49, debris = 0.25, pitch = 0.872 },
	{ sub = 1.40, body = 0.95, crack = 0.53, air = 0.31, debris = 0.23, pitch = 0.882 },
	{ sub = 2.08, body = 1.27, crack = 0.60, air = 0.51, debris = 0.48, pitch = 0.916 },
	{ sub = 1.57, body = 1.51, crack = 0.91, air = 0.44, debris = 0.46, pitch = 0.852 },
	{ sub = 1.93, body = 1.40, crack = 0.56, air = 0.30, debris = 0.59, pitch = 0.919 },
	{ sub = 2.03, body = 1.28, crack = 0.42, air = 0.27, debris = 0.43, pitch = 0.854 },
	{ sub = 1.61, body = 1.13, crack = 0.73, air = 0.52, debris = 0.27, pitch = 0.913 },
	{ sub = 1.32, body = 1.49, crack = 0.48, air = 0.35, debris = 0.34, pitch = 0.864 },
	{ sub = 1.84, body = 1.37, crack = 0.93, air = 0.36, debris = 0.49, pitch = 0.970 },
	{ sub = 1.96, body = 1.55, crack = 0.70, air = 0.51, debris = 0.62, pitch = 0.954 },
	{ sub = 1.64, body = 1.16, crack = 0.44, air = 0.23, debris = 0.25, pitch = 0.884 },
	{ sub = 1.97, body = 1.59, crack = 0.81, air = 0.39, debris = 0.36, pitch = 0.932 },
	{ sub = 1.42, body = 1.37, crack = 0.53, air = 0.55, debris = 0.50, pitch = 0.873 },
	{ sub = 1.57, body = 1.02, crack = 0.52, air = 0.27, debris = 0.21, pitch = 0.934 },
	{ sub = 1.81, body = 1.12, crack = 0.67, air = 0.26, debris = 0.63, pitch = 0.923 },
	{ sub = 2.04, body = 1.08, crack = 0.63, air = 0.47, debris = 0.52, pitch = 0.941 },
	{ sub = 1.81, body = 1.40, crack = 0.61, air = 0.28, debris = 0.59, pitch = 0.872 },
	{ sub = 1.57, body = 1.60, crack = 0.75, air = 0.40, debris = 0.32, pitch = 0.968 },
	{ sub = 1.97, body = 1.03, crack = 0.90, air = 0.23, debris = 0.47, pitch = 0.890 },
	{ sub = 2.04, body = 0.97, crack = 0.79, air = 0.52, debris = 0.29, pitch = 0.963 },
	{ sub = 2.11, body = 1.05, crack = 0.81, air = 0.31, debris = 0.43, pitch = 0.864 },
	{ sub = 1.80, body = 1.27, crack = 0.83, air = 0.23, debris = 0.46, pitch = 0.970 },
	{ sub = 1.56, body = 1.48, crack = 0.96, air = 0.45, debris = 0.25, pitch = 0.963 },
	{ sub = 1.93, body = 1.27, crack = 0.64, air = 0.52, debris = 0.25, pitch = 0.909 },
	{ sub = 1.67, body = 0.94, crack = 0.55, air = 0.45, debris = 0.28, pitch = 0.938 },
	{ sub = 1.98, body = 1.49, crack = 0.87, air = 0.35, debris = 0.28, pitch = 0.909 },
	{ sub = 1.98, body = 1.18, crack = 0.59, air = 0.28, debris = 0.29, pitch = 0.910 },
	{ sub = 1.54, body = 1.32, crack = 0.41, air = 0.38, debris = 0.52, pitch = 0.910 },
	{ sub = 1.71, body = 1.05, crack = 0.41, air = 0.45, debris = 0.27, pitch = 0.878 },
	{ sub = 1.81, body = 1.02, crack = 0.77, air = 0.51, debris = 0.62, pitch = 0.921 },
	{ sub = 1.32, body = 1.03, crack = 0.41, air = 0.44, debris = 0.28, pitch = 0.963 },
	{ sub = 1.31, body = 1.47, crack = 0.54, air = 0.34, debris = 0.42, pitch = 0.881 },
	{ sub = 1.31, body = 1.14, crack = 1.00, air = 0.27, debris = 0.35, pitch = 0.875 },
	{ sub = 1.31, body = 1.03, crack = 0.98, air = 0.51, debris = 0.36, pitch = 0.879 },
	{ sub = 1.76, body = 0.96, crack = 0.86, air = 0.47, debris = 0.55, pitch = 0.934 },
	{ sub = 1.76, body = 1.13, crack = 0.45, air = 0.22, debris = 0.23, pitch = 0.879 },
	{ sub = 2.04, body = 1.26, crack = 0.52, air = 0.52, debris = 0.46, pitch = 0.907 },
	{ sub = 1.63, body = 1.50, crack = 0.92, air = 0.37, debris = 0.58, pitch = 0.906 },
	{ sub = 2.14, body = 0.99, crack = 0.78, air = 0.42, debris = 0.63, pitch = 0.943 },
	{ sub = 1.45, body = 1.22, crack = 0.62, air = 0.27, debris = 0.30, pitch = 0.878 },
	{ sub = 1.42, body = 1.58, crack = 0.90, air = 0.23, debris = 0.23, pitch = 0.923 },
	{ sub = 1.83, body = 1.53, crack = 0.86, air = 0.53, debris = 0.29, pitch = 0.938 },
	{ sub = 1.58, body = 1.26, crack = 0.80, air = 0.43, debris = 0.35, pitch = 0.863 },
	{ sub = 2.12, body = 1.25, crack = 0.71, air = 0.46, debris = 0.25, pitch = 0.897 },
	{ sub = 1.63, body = 1.18, crack = 0.59, air = 0.28, debris = 0.42, pitch = 0.883 },
	{ sub = 1.90, body = 1.26, crack = 0.74, air = 0.23, debris = 0.39, pitch = 0.968 },
	{ sub = 1.71, body = 1.13, crack = 0.48, air = 0.41, debris = 0.37, pitch = 0.949 },
	{ sub = 1.42, body = 1.28, crack = 0.85, air = 0.21, debris = 0.22, pitch = 0.894 },
	{ sub = 2.15, body = 1.31, crack = 0.72, air = 0.27, debris = 0.48, pitch = 0.960 },
	{ sub = 2.02, body = 1.43, crack = 0.51, air = 0.32, debris = 0.25, pitch = 0.990 },
	{ sub = 1.46, body = 0.91, crack = 0.46, air = 0.46, debris = 0.26, pitch = 0.951 },
	{ sub = 1.71, body = 1.10, crack = 0.65, air = 0.33, debris = 0.61, pitch = 0.982 },
	{ sub = 1.50, body = 0.94, crack = 0.41, air = 0.50, debris = 0.59, pitch = 0.939 },
	{ sub = 1.81, body = 1.14, crack = 0.93, air = 0.24, debris = 0.41, pitch = 0.899 },
	{ sub = 1.49, body = 0.95, crack = 0.85, air = 0.40, debris = 0.61, pitch = 0.868 },
	{ sub = 1.47, body = 1.15, crack = 0.63, air = 0.40, debris = 0.59, pitch = 0.888 },
	{ sub = 1.34, body = 1.30, crack = 0.70, air = 0.35, debris = 0.48, pitch = 0.981 },
	{ sub = 1.31, body = 1.57, crack = 0.67, air = 0.26, debris = 0.56, pitch = 0.890 },
	{ sub = 2.13, body = 1.15, crack = 0.80, air = 0.45, debris = 0.40, pitch = 0.898 },
	{ sub = 1.49, body = 1.29, crack = 0.70, air = 0.50, debris = 0.33, pitch = 0.923 },
	{ sub = 1.43, body = 1.57, crack = 0.41, air = 0.21, debris = 0.36, pitch = 0.956 },
	{ sub = 2.16, body = 1.14, crack = 0.98, air = 0.35, debris = 0.56, pitch = 0.905 },
	{ sub = 1.44, body = 1.07, crack = 0.95, air = 0.25, debris = 0.24, pitch = 0.967 },
	{ sub = 2.20, body = 1.36, crack = 0.94, air = 0.44, debris = 0.26, pitch = 0.929 },
	{ sub = 2.19, body = 1.32, crack = 0.80, air = 0.35, debris = 0.52, pitch = 0.930 },
	{ sub = 1.55, body = 1.33, crack = 0.52, air = 0.55, debris = 0.58, pitch = 0.864 },
	{ sub = 1.42, body = 1.53, crack = 0.76, air = 0.26, debris = 0.20, pitch = 0.946 },
	{ sub = 2.18, body = 1.25, crack = 0.48, air = 0.44, debris = 0.36, pitch = 0.921 },
	{ sub = 2.07, body = 1.16, crack = 0.63, air = 0.26, debris = 0.60, pitch = 0.880 },
	{ sub = 1.57, body = 1.53, crack = 1.00, air = 0.43, debris = 0.46, pitch = 0.871 },
	{ sub = 1.96, body = 1.27, crack = 0.46, air = 0.54, debris = 0.25, pitch = 0.868 },
	{ sub = 1.71, body = 1.29, crack = 0.63, air = 0.46, debris = 0.27, pitch = 0.936 },
	{ sub = 2.07, body = 1.43, crack = 0.84, air = 0.21, debris = 0.22, pitch = 0.986 },
	{ sub = 1.31, body = 1.47, crack = 0.73, air = 0.41, debris = 0.48, pitch = 0.857 },
	{ sub = 1.89, body = 0.97, crack = 0.48, air = 0.33, debris = 0.37, pitch = 0.935 },
	{ sub = 1.92, body = 1.19, crack = 0.87, air = 0.54, debris = 0.40, pitch = 0.857 },
	{ sub = 1.91, body = 1.44, crack = 0.40, air = 0.25, debris = 0.37, pitch = 0.946 },
	{ sub = 1.90, body = 1.03, crack = 0.83, air = 0.50, debris = 0.53, pitch = 0.892 },
	{ sub = 2.18, body = 1.31, crack = 0.97, air = 0.31, debris = 0.24, pitch = 0.897 },
	{ sub = 2.11, body = 1.38, crack = 0.49, air = 0.33, debris = 0.25, pitch = 0.880 },
	{ sub = 1.60, body = 1.54, crack = 0.61, air = 0.30, debris = 0.60, pitch = 0.884 },
	{ sub = 1.88, body = 1.33, crack = 0.61, air = 0.28, debris = 0.21, pitch = 0.924 },
	{ sub = 1.59, body = 1.39, crack = 0.79, air = 0.24, debris = 0.53, pitch = 0.882 },
	{ sub = 1.60, body = 1.60, crack = 0.57, air = 0.49, debris = 0.38, pitch = 0.854 },
	{ sub = 1.76, body = 1.26, crack = 0.59, air = 0.34, debris = 0.45, pitch = 0.936 },
	{ sub = 1.84, body = 1.03, crack = 0.59, air = 0.40, debris = 0.61, pitch = 0.871 },
	{ sub = 2.13, body = 1.17, crack = 0.88, air = 0.55, debris = 0.31, pitch = 0.989 },
	{ sub = 1.44, body = 1.19, crack = 0.67, air = 0.42, debris = 0.41, pitch = 0.904 },
	{ sub = 1.65, body = 1.58, crack = 0.64, air = 0.21, debris = 0.54, pitch = 0.920 },
	{ sub = 2.16, body = 1.20, crack = 0.69, air = 0.39, debris = 0.25, pitch = 0.908 },
	{ sub = 2.13, body = 1.59, crack = 1.00, air = 0.21, debris = 0.23, pitch = 0.945 },
	{ sub = 1.68, body = 1.01, crack = 0.61, air = 0.25, debris = 0.62, pitch = 0.869 },
	{ sub = 1.67, body = 1.10, crack = 0.92, air = 0.48, debris = 0.21, pitch = 0.922 },
	{ sub = 1.99, body = 1.49, crack = 0.83, air = 0.28, debris = 0.31, pitch = 0.924 },
	{ sub = 2.02, body = 1.53, crack = 0.95, air = 0.37, debris = 0.63, pitch = 0.852 },
	{ sub = 1.56, body = 1.52, crack = 0.86, air = 0.51, debris = 0.21, pitch = 0.861 },
	{ sub = 1.34, body = 1.56, crack = 0.57, air = 0.44, debris = 0.23, pitch = 0.905 },
	{ sub = 2.20, body = 1.02, crack = 0.66, air = 0.25, debris = 0.50, pitch = 0.949 },
	{ sub = 1.41, body = 1.53, crack = 0.44, air = 0.34, debris = 0.48, pitch = 0.884 },
	{ sub = 1.53, body = 0.96, crack = 0.42, air = 0.55, debris = 0.34, pitch = 0.890 },
	{ sub = 2.16, body = 1.29, crack = 0.69, air = 0.21, debris = 0.27, pitch = 0.988 },
	{ sub = 2.16, body = 1.53, crack = 0.87, air = 0.46, debris = 0.46, pitch = 0.870 },
	{ sub = 1.80, body = 1.35, crack = 0.65, air = 0.49, debris = 0.29, pitch = 0.870 },
	{ sub = 2.01, body = 1.56, crack = 0.63, air = 0.43, debris = 0.25, pitch = 0.941 },
	{ sub = 1.95, body = 1.57, crack = 0.70, air = 0.55, debris = 0.40, pitch = 0.900 },
	{ sub = 1.60, body = 0.96, crack = 0.92, air = 0.35, debris = 0.50, pitch = 0.935 },
	{ sub = 1.50, body = 1.24, crack = 0.79, air = 0.38, debris = 0.64, pitch = 0.987 },
	{ sub = 1.61, body = 1.49, crack = 0.93, air = 0.26, debris = 0.36, pitch = 0.851 },
	{ sub = 1.88, body = 1.57, crack = 0.68, air = 0.55, debris = 0.55, pitch = 0.979 },
	{ sub = 1.59, body = 1.58, crack = 0.47, air = 0.28, debris = 0.30, pitch = 0.912 },
	{ sub = 1.40, body = 1.12, crack = 0.90, air = 0.29, debris = 0.24, pitch = 0.901 },
	{ sub = 1.38, body = 1.04, crack = 0.62, air = 0.38, debris = 0.56, pitch = 0.958 },
	{ sub = 1.94, body = 1.54, crack = 0.77, air = 0.31, debris = 0.26, pitch = 0.903 },
	{ sub = 2.16, body = 0.99, crack = 0.51, air = 0.32, debris = 0.39, pitch = 0.922 },
	{ sub = 1.85, body = 1.48, crack = 0.77, air = 0.51, debris = 0.36, pitch = 0.880 },
	{ sub = 1.73, body = 1.24, crack = 0.86, air = 0.30, debris = 0.23, pitch = 0.918 },
	{ sub = 2.01, body = 1.04, crack = 0.93, air = 0.38, debris = 0.32, pitch = 0.925 },
	{ sub = 2.01, body = 1.15, crack = 0.83, air = 0.37, debris = 0.41, pitch = 0.925 },
	{ sub = 1.34, body = 1.56, crack = 0.54, air = 0.50, debris = 0.28, pitch = 0.976 },
	{ sub = 2.17, body = 1.46, crack = 0.43, air = 0.37, debris = 0.63, pitch = 0.939 },
	{ sub = 1.34, body = 1.46, crack = 0.92, air = 0.36, debris = 0.53, pitch = 0.860 },
	{ sub = 1.84, body = 1.57, crack = 0.74, air = 0.37, debris = 0.26, pitch = 0.983 },
	{ sub = 1.57, body = 1.47, crack = 0.59, air = 0.42, debris = 0.31, pitch = 0.882 },
	{ sub = 1.34, body = 1.18, crack = 0.82, air = 0.54, debris = 0.41, pitch = 0.958 },
	{ sub = 1.67, body = 1.03, crack = 0.96, air = 0.24, debris = 0.37, pitch = 0.894 },
	{ sub = 1.70, body = 0.97, crack = 0.52, air = 0.40, debris = 0.28, pitch = 0.855 },
	{ sub = 1.52, body = 1.04, crack = 0.43, air = 0.51, debris = 0.23, pitch = 0.859 },
	{ sub = 2.02, body = 0.91, crack = 0.71, air = 0.36, debris = 0.34, pitch = 0.926 },
	{ sub = 1.77, body = 1.21, crack = 0.62, air = 0.21, debris = 0.42, pitch = 0.940 },
	{ sub = 1.96, body = 1.35, crack = 0.45, air = 0.55, debris = 0.49, pitch = 0.958 },
	{ sub = 2.03, body = 1.18, crack = 0.56, air = 0.31, debris = 0.25, pitch = 0.862 },
	{ sub = 1.33, body = 1.21, crack = 0.79, air = 0.50, debris = 0.51, pitch = 0.903 },
	{ sub = 1.62, body = 1.03, crack = 0.65, air = 0.46, debris = 0.49, pitch = 0.956 },
	{ sub = 2.00, body = 1.33, crack = 0.62, air = 0.40, debris = 0.47, pitch = 0.902 },
	{ sub = 2.06, body = 1.22, crack = 0.84, air = 0.39, debris = 0.41, pitch = 0.942 },
	{ sub = 2.07, body = 1.57, crack = 0.78, air = 0.25, debris = 0.34, pitch = 0.881 },
	{ sub = 1.50, body = 1.36, crack = 0.48, air = 0.29, debris = 0.55, pitch = 0.878 },
	{ sub = 2.19, body = 1.38, crack = 0.51, air = 0.29, debris = 0.53, pitch = 0.950 },
	{ sub = 1.94, body = 1.13, crack = 0.81, air = 0.45, debris = 0.31, pitch = 0.930 },
	{ sub = 1.89, body = 1.03, crack = 0.95, air = 0.40, debris = 0.37, pitch = 0.938 },
	{ sub = 1.57, body = 1.46, crack = 0.89, air = 0.36, debris = 0.61, pitch = 0.948 },
	{ sub = 1.99, body = 1.49, crack = 0.98, air = 0.32, debris = 0.50, pitch = 0.988 },
	{ sub = 2.13, body = 0.90, crack = 0.75, air = 0.37, debris = 0.49, pitch = 0.890 },
	{ sub = 2.17, body = 1.02, crack = 0.57, air = 0.35, debris = 0.56, pitch = 0.886 },
	{ sub = 1.39, body = 1.55, crack = 0.96, air = 0.50, debris = 0.58, pitch = 0.885 },
	{ sub = 1.38, body = 1.40, crack = 0.68, air = 0.38, debris = 0.38, pitch = 0.959 },
	{ sub = 2.01, body = 1.44, crack = 0.71, air = 0.51, debris = 0.64, pitch = 0.894 },
	{ sub = 1.91, body = 1.27, crack = 0.85, air = 0.36, debris = 0.22, pitch = 0.923 },
	{ sub = 2.11, body = 1.00, crack = 0.99, air = 0.50, debris = 0.60, pitch = 0.897 },
	{ sub = 1.50, body = 1.04, crack = 0.97, air = 0.24, debris = 0.41, pitch = 0.891 },
	{ sub = 1.68, body = 1.03, crack = 0.70, air = 0.21, debris = 0.28, pitch = 0.933 },
	{ sub = 2.12, body = 0.96, crack = 0.70, air = 0.43, debris = 0.61, pitch = 0.872 },
	{ sub = 2.09, body = 1.58, crack = 0.55, air = 0.46, debris = 0.60, pitch = 0.984 },
	{ sub = 1.57, body = 0.92, crack = 0.84, air = 0.51, debris = 0.35, pitch = 0.868 },
	{ sub = 1.39, body = 1.36, crack = 0.91, air = 0.47, debris = 0.60, pitch = 0.906 },
	{ sub = 1.38, body = 1.30, crack = 0.95, air = 0.51, debris = 0.47, pitch = 0.903 },
	{ sub = 1.43, body = 1.38, crack = 0.93, air = 0.45, debris = 0.35, pitch = 0.964 },
	{ sub = 1.88, body = 1.19, crack = 0.74, air = 0.33, debris = 0.41, pitch = 0.976 },
	{ sub = 2.19, body = 1.46, crack = 0.66, air = 0.47, debris = 0.48, pitch = 0.971 },
	{ sub = 1.78, body = 1.18, crack = 0.75, air = 0.51, debris = 0.38, pitch = 0.881 },
	{ sub = 1.82, body = 1.32, crack = 0.45, air = 0.35, debris = 0.59, pitch = 0.899 },
	{ sub = 1.79, body = 1.34, crack = 0.69, air = 0.42, debris = 0.39, pitch = 0.903 },
	{ sub = 1.77, body = 1.03, crack = 0.91, air = 0.25, debris = 0.49, pitch = 0.871 },
	{ sub = 1.93, body = 1.42, crack = 0.97, air = 0.25, debris = 0.45, pitch = 0.949 },
	{ sub = 1.58, body = 1.17, crack = 0.96, air = 0.21, debris = 0.45, pitch = 0.979 },
	{ sub = 1.44, body = 1.42, crack = 0.81, air = 0.28, debris = 0.49, pitch = 0.980 },
	{ sub = 1.84, body = 1.36, crack = 0.98, air = 0.48, debris = 0.54, pitch = 0.986 },
	{ sub = 1.80, body = 1.31, crack = 0.96, air = 0.50, debris = 0.32, pitch = 0.933 },
	{ sub = 1.45, body = 1.17, crack = 0.67, air = 0.54, debris = 0.24, pitch = 0.865 },
	{ sub = 1.66, body = 1.48, crack = 0.60, air = 0.46, debris = 0.25, pitch = 0.882 },
	{ sub = 1.74, body = 1.59, crack = 0.56, air = 0.38, debris = 0.63, pitch = 0.881 },
	{ sub = 1.41, body = 1.46, crack = 0.68, air = 0.20, debris = 0.55, pitch = 0.952 },
	{ sub = 1.87, body = 1.14, crack = 0.66, air = 0.48, debris = 0.41, pitch = 0.850 },
	{ sub = 1.75, body = 1.13, crack = 0.95, air = 0.40, debris = 0.65, pitch = 0.881 },
	{ sub = 1.75, body = 1.06, crack = 0.45, air = 0.36, debris = 0.30, pitch = 0.955 },
	{ sub = 1.87, body = 1.57, crack = 0.72, air = 0.29, debris = 0.21, pitch = 0.904 },
	{ sub = 1.63, body = 1.01, crack = 0.56, air = 0.33, debris = 0.64, pitch = 0.891 },
	{ sub = 1.54, body = 1.05, crack = 0.83, air = 0.36, debris = 0.48, pitch = 0.902 },
	{ sub = 1.60, body = 1.04, crack = 0.45, air = 0.52, debris = 0.30, pitch = 0.983 },
	{ sub = 1.32, body = 1.30, crack = 0.41, air = 0.44, debris = 0.51, pitch = 0.935 },
	{ sub = 1.88, body = 1.50, crack = 0.57, air = 0.41, debris = 0.30, pitch = 0.914 },
	{ sub = 2.06, body = 1.33, crack = 0.53, air = 0.32, debris = 0.36, pitch = 0.965 },
	{ sub = 1.38, body = 1.49, crack = 0.87, air = 0.44, debris = 0.64, pitch = 0.868 },
	{ sub = 2.13, body = 1.16, crack = 0.95, air = 0.41, debris = 0.54, pitch = 0.868 },
	{ sub = 2.05, body = 1.16, crack = 0.95, air = 0.42, debris = 0.49, pitch = 0.940 },
	{ sub = 1.70, body = 1.30, crack = 0.73, air = 0.44, debris = 0.21, pitch = 0.982 },
	{ sub = 2.06, body = 1.06, crack = 0.61, air = 0.32, debris = 0.63, pitch = 0.887 },
	{ sub = 1.88, body = 0.97, crack = 0.67, air = 0.37, debris = 0.38, pitch = 0.990 },
	{ sub = 1.71, body = 1.53, crack = 0.75, air = 0.22, debris = 0.22, pitch = 0.863 },
	{ sub = 2.01, body = 1.51, crack = 0.81, air = 0.42, debris = 0.49, pitch = 0.852 },
	{ sub = 1.71, body = 1.56, crack = 0.88, air = 0.31, debris = 0.60, pitch = 0.949 },
	{ sub = 1.90, body = 1.53, crack = 0.94, air = 0.50, debris = 0.52, pitch = 0.947 },
	{ sub = 1.51, body = 1.12, crack = 0.86, air = 0.28, debris = 0.20, pitch = 0.886 },
	{ sub = 1.78, body = 1.17, crack = 0.97, air = 0.33, debris = 0.49, pitch = 0.870 },
	{ sub = 2.13, body = 1.26, crack = 0.64, air = 0.41, debris = 0.32, pitch = 0.935 },
	{ sub = 1.69, body = 1.20, crack = 0.49, air = 0.47, debris = 0.22, pitch = 0.897 },
	{ sub = 1.88, body = 1.02, crack = 0.79, air = 0.42, debris = 0.39, pitch = 0.987 },
	{ sub = 1.92, body = 1.10, crack = 0.41, air = 0.33, debris = 0.25, pitch = 0.892 },
	{ sub = 1.87, body = 1.59, crack = 0.54, air = 0.28, debris = 0.38, pitch = 0.969 },
	{ sub = 1.58, body = 1.36, crack = 0.78, air = 0.35, debris = 0.35, pitch = 0.986 },
	{ sub = 1.45, body = 0.91, crack = 0.55, air = 0.47, debris = 0.24, pitch = 0.942 },
	{ sub = 2.18, body = 1.55, crack = 0.51, air = 0.26, debris = 0.41, pitch = 0.880 },
	{ sub = 1.49, body = 1.37, crack = 0.74, air = 0.39, debris = 0.32, pitch = 0.969 },
	{ sub = 1.49, body = 1.42, crack = 0.90, air = 0.41, debris = 0.24, pitch = 0.871 },
	{ sub = 1.48, body = 1.26, crack = 0.88, air = 0.51, debris = 0.42, pitch = 0.969 },
	{ sub = 1.78, body = 1.20, crack = 0.79, air = 0.22, debris = 0.55, pitch = 0.892 },
	{ sub = 1.92, body = 1.43, crack = 0.74, air = 0.26, debris = 0.39, pitch = 0.982 },
	{ sub = 1.50, body = 1.41, crack = 0.74, air = 0.50, debris = 0.50, pitch = 0.933 },
	{ sub = 1.65, body = 1.60, crack = 0.69, air = 0.30, debris = 0.38, pitch = 0.952 },
	{ sub = 1.71, body = 1.03, crack = 0.49, air = 0.46, debris = 0.30, pitch = 0.966 },
	{ sub = 1.36, body = 1.04, crack = 0.54, air = 0.23, debris = 0.40, pitch = 0.949 },
	{ sub = 1.57, body = 1.35, crack = 0.67, air = 0.26, debris = 0.31, pitch = 0.986 },
	{ sub = 1.76, body = 0.92, crack = 0.93, air = 0.40, debris = 0.32, pitch = 0.944 },
	{ sub = 1.75, body = 1.47, crack = 0.66, air = 0.21, debris = 0.30, pitch = 0.980 },
	{ sub = 1.32, body = 1.36, crack = 0.58, air = 0.33, debris = 0.25, pitch = 0.926 },
	{ sub = 1.56, body = 1.02, crack = 0.54, air = 0.51, debris = 0.49, pitch = 0.968 },
	{ sub = 1.46, body = 1.43, crack = 0.54, air = 0.21, debris = 0.46, pitch = 0.853 },
	{ sub = 1.54, body = 1.06, crack = 0.98, air = 0.30, debris = 0.26, pitch = 0.891 },
	{ sub = 1.39, body = 1.27, crack = 0.63, air = 0.26, debris = 0.26, pitch = 0.876 },
	{ sub = 2.15, body = 1.39, crack = 0.62, air = 0.26, debris = 0.63, pitch = 0.882 },
	{ sub = 1.91, body = 0.98, crack = 0.86, air = 0.51, debris = 0.46, pitch = 0.883 },
	{ sub = 1.50, body = 1.25, crack = 0.82, air = 0.49, debris = 0.52, pitch = 0.863 },
	{ sub = 1.63, body = 1.45, crack = 0.94, air = 0.51, debris = 0.32, pitch = 0.988 },
	{ sub = 1.59, body = 1.24, crack = 0.91, air = 0.34, debris = 0.56, pitch = 0.977 },
	{ sub = 2.18, body = 1.13, crack = 0.57, air = 0.39, debris = 0.51, pitch = 0.869 },
	{ sub = 2.10, body = 1.08, crack = 0.56, air = 0.46, debris = 0.33, pitch = 0.873 },
	{ sub = 2.12, body = 1.03, crack = 0.90, air = 0.24, debris = 0.30, pitch = 0.951 },
	{ sub = 1.90, body = 1.58, crack = 0.76, air = 0.33, debris = 0.48, pitch = 0.877 },
	{ sub = 1.50, body = 1.39, crack = 0.63, air = 0.43, debris = 0.60, pitch = 0.959 },
	{ sub = 2.16, body = 0.97, crack = 0.67, air = 0.47, debris = 0.64, pitch = 0.917 },
	{ sub = 2.02, body = 1.32, crack = 0.76, air = 0.27, debris = 0.26, pitch = 0.880 },
	{ sub = 1.72, body = 1.55, crack = 0.82, air = 0.49, debris = 0.51, pitch = 0.941 },
	{ sub = 1.57, body = 1.06, crack = 0.48, air = 0.25, debris = 0.53, pitch = 0.939 },
	{ sub = 1.91, body = 1.40, crack = 0.55, air = 0.24, debris = 0.57, pitch = 0.907 },
	{ sub = 1.99, body = 0.91, crack = 0.59, air = 0.54, debris = 0.61, pitch = 0.884 },
	{ sub = 1.37, body = 1.01, crack = 0.67, air = 0.43, debris = 0.41, pitch = 0.855 },
	{ sub = 1.82, body = 0.90, crack = 0.43, air = 0.42, debris = 0.40, pitch = 0.884 },
	{ sub = 1.87, body = 0.96, crack = 0.78, air = 0.30, debris = 0.65, pitch = 0.917 },
	{ sub = 1.97, body = 1.18, crack = 0.84, air = 0.21, debris = 0.47, pitch = 0.975 },
	{ sub = 2.05, body = 1.43, crack = 0.76, air = 0.49, debris = 0.25, pitch = 0.948 },
	{ sub = 2.01, body = 0.96, crack = 0.86, air = 0.42, debris = 0.50, pitch = 0.936 },
	{ sub = 1.58, body = 0.99, crack = 0.54, air = 0.41, debris = 0.38, pitch = 0.899 },
	{ sub = 1.50, body = 1.48, crack = 0.90, air = 0.35, debris = 0.60, pitch = 0.928 },
	{ sub = 1.48, body = 1.26, crack = 0.80, air = 0.44, debris = 0.42, pitch = 0.978 },
	{ sub = 2.05, body = 1.30, crack = 0.99, air = 0.32, debris = 0.45, pitch = 0.985 },
	{ sub = 1.67, body = 1.57, crack = 0.67, air = 0.22, debris = 0.53, pitch = 0.988 },
	{ sub = 1.92, body = 1.40, crack = 0.86, air = 0.37, debris = 0.48, pitch = 0.936 },
	{ sub = 1.45, body = 1.26, crack = 0.77, air = 0.44, debris = 0.24, pitch = 0.934 },
	{ sub = 1.78, body = 1.53, crack = 0.44, air = 0.33, debris = 0.60, pitch = 0.860 },
	{ sub = 2.03, body = 1.15, crack = 0.74, air = 0.29, debris = 0.63, pitch = 0.881 },
	{ sub = 1.92, body = 1.14, crack = 0.48, air = 0.40, debris = 0.64, pitch = 0.904 },
	{ sub = 1.87, body = 1.60, crack = 0.50, air = 0.27, debris = 0.57, pitch = 0.853 },
	{ sub = 1.93, body = 1.31, crack = 0.91, air = 0.38, debris = 0.45, pitch = 0.853 },
	{ sub = 1.90, body = 1.57, crack = 0.41, air = 0.39, debris = 0.62, pitch = 0.965 },
	{ sub = 2.20, body = 1.24, crack = 0.63, air = 0.41, debris = 0.32, pitch = 0.922 },
	{ sub = 1.93, body = 1.54, crack = 0.76, air = 0.53, debris = 0.40, pitch = 0.874 },
	{ sub = 1.34, body = 1.30, crack = 0.44, air = 0.37, debris = 0.50, pitch = 0.854 },
	{ sub = 2.10, body = 1.22, crack = 0.89, air = 0.21, debris = 0.39, pitch = 0.864 },
	{ sub = 1.51, body = 1.35, crack = 0.79, air = 0.54, debris = 0.59, pitch = 0.882 },
	{ sub = 1.78, body = 1.38, crack = 0.57, air = 0.55, debris = 0.32, pitch = 0.945 },
	{ sub = 1.69, body = 0.90, crack = 0.83, air = 0.24, debris = 0.63, pitch = 0.877 },
	{ sub = 1.76, body = 0.91, crack = 0.56, air = 0.48, debris = 0.34, pitch = 0.906 },
	{ sub = 1.51, body = 0.93, crack = 0.56, air = 0.47, debris = 0.57, pitch = 0.978 },
	{ sub = 2.17, body = 1.21, crack = 0.68, air = 0.39, debris = 0.45, pitch = 0.902 },
	{ sub = 1.92, body = 1.21, crack = 0.55, air = 0.37, debris = 0.55, pitch = 0.927 },
	{ sub = 1.55, body = 1.52, crack = 0.89, air = 0.50, debris = 0.23, pitch = 0.986 },
	{ sub = 1.77, body = 1.30, crack = 0.59, air = 0.30, debris = 0.47, pitch = 0.930 },
	{ sub = 2.15, body = 1.16, crack = 0.94, air = 0.33, debris = 0.56, pitch = 0.906 },
	{ sub = 1.34, body = 1.57, crack = 0.70, air = 0.28, debris = 0.30, pitch = 0.928 },
	{ sub = 2.06, body = 1.47, crack = 0.58, air = 0.49, debris = 0.31, pitch = 0.946 },
	{ sub = 1.36, body = 1.21, crack = 0.84, air = 0.52, debris = 0.22, pitch = 0.880 },
	{ sub = 1.51, body = 1.16, crack = 0.99, air = 0.53, debris = 0.55, pitch = 0.976 },
	{ sub = 1.85, body = 1.08, crack = 0.82, air = 0.22, debris = 0.45, pitch = 0.977 },
	{ sub = 1.35, body = 1.48, crack = 0.77, air = 0.21, debris = 0.32, pitch = 0.959 },
	{ sub = 1.59, body = 1.24, crack = 0.74, air = 0.40, debris = 0.33, pitch = 0.954 },
	{ sub = 1.68, body = 1.22, crack = 0.89, air = 0.42, debris = 0.44, pitch = 0.982 },
	{ sub = 2.10, body = 1.19, crack = 0.89, air = 0.42, debris = 0.26, pitch = 0.943 },
	{ sub = 1.37, body = 1.21, crack = 0.75, air = 0.53, debris = 0.51, pitch = 0.977 },
}

S.IMPACT_SCENES = {
	{ name = "flash", at = 0.00, sub = 0.27, crack = 0.54, air = 0.56 },
	{ name = "compression", at = 0.04, sub = 0.45, crack = 0.54, air = 0.57 },
	{ name = "thermal", at = 0.10, sub = 0.30, crack = 0.76, air = 0.42 },
	{ name = "groundWave", at = 0.22, sub = 0.34, crack = 0.35, air = 0.39 },
	{ name = "airWave", at = 0.38, sub = 0.22, crack = 0.39, air = 0.22 },
	{ name = "subBass", at = 0.62, sub = 0.26, crack = 0.67, air = 0.32 },
	{ name = "bodyRoll", at = 0.95, sub = 0.79, crack = 0.94, air = 0.33 },
	{ name = "fracture", at = 1.30, sub = 0.75, crack = 0.76, air = 0.17 },
	{ name = "collapse", at = 1.90, sub = 0.36, crack = 0.81, air = 0.43 },
	{ name = "debrisRain", at = 2.60, sub = 0.27, crack = 0.81, air = 0.50 },
	{ name = "dustFront", at = 3.50, sub = 0.36, crack = 0.82, air = 0.45 },
	{ name = "reverbTail", at = 5.00, sub = 0.68, crack = 0.32, air = 0.41 },
}


function S.impactMix(index, anchor, delay)
	local r = S.RECIPES[((index or 1) - 1) % #S.RECIPES + 1]
	local base = delay or 0
	S.play("blastSub", r.sub, 0.56 * r.pitch, base, anchor)
	S.play("blastBody", r.body, 0.72 * r.pitch, base + 0.014, anchor)
	S.play("blastCrack", r.crack, 1.05 * r.pitch, base + 0.03, anchor)
	S.play("debris", r.debris, 1.0 * r.pitch, base + 0.06, anchor)
	S.play("dust", r.air, 0.6 * r.pitch, base + 0.1, anchor)
	return r
end

function S.impactScene(seed, anchor)
	local base = (seed or 1) % #S.RECIPES + 1
	for i = 1, #S.IMPACT_SCENES do
		local scene = S.IMPACT_SCENES[i]
		local r = S.RECIPES[((base + i * 31 - 1) % #S.RECIPES) + 1]
		task.delay(scene.at, function()
			if not ST.active or not r or not S.RECIPES[1] then
				return
			end
			if scene.at < 0.15 then
				S.play("flash", 0.8 * scene.crack, 1.4 * r.pitch, 0, anchor)
			end
			S.play("blastSub", r.sub * scene.sub, 0.52 * r.pitch, 0, anchor)
			if i >= 2 and i <= 8 then
				S.play("blastBody", r.body * scene.sub, 0.7 * r.pitch, 0.02, anchor)
			end
			if i >= 7 then
				S.play("debris", r.debris * scene.air, 0.95, 0.03, anchor)
			end
			if i >= 10 then
				S.play("glass", 0.3, 1.5, 0.02, anchor)
			end
		end)
	end
end

function S.distantBoom(index, anchor, distance)
	local r = S.RECIPES[((index or 1) - 1) % #S.RECIPES + 1]
	local far = F.clamp01((distance or 900) / 2000) * 0.3
	S.play("blastSub", r.sub * (0.5 - far * 0.2), 0.48 * r.pitch, 0, anchor)
	S.play("rumble", r.body * (0.35 - far * 0.12), 0.34 * r.pitch, 0.08, anchor)
	S.play("dust", r.air, 0.5, 0.14, anchor)
end

function S.mushroomGroan(anchor)
	local index = math.floor(ST.T * 5) % #S.RECIPES + 1
	local r = S.RECIPES[index]
	S.play("rumble", 0.8 + r.body * 0.2, 0.3 * r.pitch, 0, anchor)
	S.play("wind", 0.35, 0.38, 0.2, anchor)
end
-- ============================================================
-- DOZA NUCLEAR // 11 MUSIC "COUNTDOWN"
-- Сирены, низкий хор, брамсы, женский вокал, тайко,
-- обрыв в тишину на вспышке, гул после, финальный аккорд.
-- ============================================================

MUS = MUS or {}
MUS.PITCH = { 0.420, 0.472, 0.500, 0.561, 0.630, 0.667, 0.749, 0.841, 1.000, 1.189 }
MUS.SCORE = {
	{ t = 2.00, layer = 1, note = 0, vol = 0.18 },
	{ t = 2.00, layer = 5, note = 0, vol = 0.32 },
	{ t = 2.35, layer = 4, note = 0, vol = 0.23 },
	{ t = 2.72, layer = 1, note = 0, vol = 0.18 },
	{ t = 2.72, layer = 5, note = 0, vol = 0.20 },
	{ t = 3.07, layer = 4, note = 0, vol = 0.23 },
	{ t = 3.44, layer = 1, note = 4, vol = 0.24 },
	{ t = 3.44, layer = 5, note = 0, vol = 0.22 },
	{ t = 3.79, layer = 4, note = 0, vol = 0.24 },
	{ t = 4.16, layer = 1, note = 2, vol = 0.21 },
	{ t = 4.16, layer = 5, note = 0, vol = 0.25 },
	{ t = 4.51, layer = 4, note = 0, vol = 0.24 },
	{ t = 4.88, layer = 1, note = 5, vol = 0.23 },
	{ t = 4.88, layer = 5, note = 0, vol = 0.21 },
	{ t = 5.23, layer = 4, note = 0, vol = 0.25 },
	{ t = 5.60, layer = 1, note = 0, vol = 0.23 },
	{ t = 5.60, layer = 5, note = 0, vol = 0.26 },
	{ t = 5.95, layer = 4, note = 0, vol = 0.19 },
	{ t = 6.32, layer = 1, note = 4, vol = 0.25 },
	{ t = 6.32, layer = 5, note = 0, vol = 0.27 },
	{ t = 6.67, layer = 4, note = 0, vol = 0.19 },
	{ t = 7.04, layer = 1, note = 2, vol = 0.22 },
	{ t = 7.04, layer = 5, note = 0, vol = 0.33 },
	{ t = 7.39, layer = 4, note = 0, vol = 0.17 },
	{ t = 7.76, layer = 1, note = 2, vol = 0.21 },
	{ t = 7.76, layer = 5, note = 0, vol = 0.30 },
	{ t = 8.11, layer = 4, note = 0, vol = 0.23 },
	{ t = 8.40, layer = 2, note = 2, vol = 0.26 },
	{ t = 8.48, layer = 4, note = 2, vol = 0.35 },
	{ t = 8.56, layer = 1, note = 0, vol = 0.19 },
	{ t = 8.64, layer = 3, note = 4, vol = 0.18 },
	{ t = 8.90, layer = 2, note = 2, vol = 0.39 },
	{ t = 8.98, layer = 4, note = 2, vol = 0.41 },
	{ t = 9.06, layer = 1, note = 5, vol = 0.30 },
	{ t = 9.14, layer = 3, note = 4, vol = 0.24 },
	{ t = 9.39, layer = 2, note = 0, vol = 0.41 },
	{ t = 9.47, layer = 4, note = 0, vol = 0.28 },
	{ t = 9.55, layer = 1, note = 2, vol = 0.22 },
	{ t = 9.63, layer = 3, note = 4, vol = 0.16 },
	{ t = 9.86, layer = 2, note = 4, vol = 0.39 },
	{ t = 9.94, layer = 4, note = 0, vol = 0.30 },
	{ t = 10.02, layer = 1, note = 7, vol = 0.21 },
	{ t = 10.10, layer = 3, note = 4, vol = 0.20 },
	{ t = 10.32, layer = 2, note = 0, vol = 0.39 },
	{ t = 10.40, layer = 4, note = 1, vol = 0.35 },
	{ t = 10.48, layer = 1, note = 2, vol = 0.23 },
	{ t = 10.56, layer = 3, note = 4, vol = 0.21 },
	{ t = 10.76, layer = 2, note = 6, vol = 0.33 },
	{ t = 10.84, layer = 4, note = 0, vol = 0.43 },
	{ t = 10.92, layer = 1, note = 7, vol = 0.30 },
	{ t = 11.00, layer = 3, note = 4, vol = 0.14 },
	{ t = 11.19, layer = 2, note = 2, vol = 0.43 },
	{ t = 11.27, layer = 4, note = 0, vol = 0.45 },
	{ t = 11.35, layer = 1, note = 0, vol = 0.21 },
	{ t = 11.43, layer = 3, note = 4, vol = 0.18 },
	{ t = 11.61, layer = 2, note = 0, vol = 0.32 },
	{ t = 11.69, layer = 4, note = 1, vol = 0.31 },
	{ t = 11.77, layer = 1, note = 2, vol = 0.20 },
	{ t = 11.85, layer = 3, note = 4, vol = 0.19 },
	{ t = 12.01, layer = 2, note = 0, vol = 0.29 },
	{ t = 12.09, layer = 4, note = 2, vol = 0.28 },
	{ t = 12.17, layer = 1, note = 2, vol = 0.23 },
	{ t = 12.25, layer = 3, note = 4, vol = 0.20 },
	{ t = 12.40, layer = 2, note = 0, vol = 0.37 },
	{ t = 12.48, layer = 4, note = 1, vol = 0.37 },
	{ t = 12.56, layer = 1, note = 7, vol = 0.29 },
	{ t = 12.64, layer = 3, note = 4, vol = 0.23 },
	{ t = 12.77, layer = 2, note = 6, vol = 0.40 },
	{ t = 12.85, layer = 4, note = 1, vol = 0.39 },
	{ t = 12.93, layer = 1, note = 2, vol = 0.19 },
	{ t = 13.01, layer = 3, note = 5, vol = 0.20 },
	{ t = 13.13, layer = 2, note = 6, vol = 0.37 },
	{ t = 13.21, layer = 4, note = 0, vol = 0.45 },
	{ t = 13.29, layer = 1, note = 2, vol = 0.26 },
	{ t = 13.37, layer = 3, note = 5, vol = 0.18 },
	{ t = 13.48, layer = 2, note = 4, vol = 0.26 },
	{ t = 13.56, layer = 4, note = 0, vol = 0.35 },
	{ t = 13.64, layer = 1, note = 7, vol = 0.24 },
	{ t = 13.72, layer = 3, note = 5, vol = 0.20 },
	{ t = 13.81, layer = 2, note = 6, vol = 0.40 },
	{ t = 13.89, layer = 4, note = 2, vol = 0.34 },
	{ t = 13.97, layer = 1, note = 0, vol = 0.19 },
	{ t = 14.05, layer = 3, note = 5, vol = 0.18 },
	{ t = 14.13, layer = 2, note = 2, vol = 0.27 },
	{ t = 14.21, layer = 4, note = 1, vol = 0.27 },
	{ t = 14.29, layer = 1, note = 2, vol = 0.23 },
	{ t = 14.37, layer = 3, note = 5, vol = 0.20 },
	{ t = 14.43, layer = 2, note = 4, vol = 0.28 },
	{ t = 14.51, layer = 4, note = 2, vol = 0.40 },
	{ t = 14.59, layer = 1, note = 2, vol = 0.20 },
	{ t = 14.67, layer = 3, note = 5, vol = 0.24 },
	{ t = 14.72, layer = 2, note = 4, vol = 0.42 },
	{ t = 14.80, layer = 4, note = 0, vol = 0.35 },
	{ t = 14.88, layer = 1, note = 5, vol = 0.21 },
	{ t = 14.96, layer = 3, note = 5, vol = 0.17 },
	{ t = 15.00, layer = 2, note = 2, vol = 0.36 },
	{ t = 15.08, layer = 4, note = 2, vol = 0.39 },
	{ t = 15.16, layer = 1, note = 5, vol = 0.21 },
	{ t = 15.24, layer = 3, note = 5, vol = 0.24 },
	{ t = 15.26, layer = 2, note = 4, vol = 0.35 },
	{ t = 15.34, layer = 4, note = 0, vol = 0.45 },
	{ t = 15.42, layer = 1, note = 0, vol = 0.29 },
	{ t = 15.50, layer = 3, note = 5, vol = 0.22 },
	{ t = 15.51, layer = 2, note = 2, vol = 0.39 },
	{ t = 15.59, layer = 4, note = 0, vol = 0.46 },
	{ t = 15.67, layer = 1, note = 5, vol = 0.23 },
	{ t = 15.75, layer = 2, note = 4, vol = 0.29 },
	{ t = 15.75, layer = 3, note = 5, vol = 0.22 },
	{ t = 15.83, layer = 4, note = 2, vol = 0.37 },
	{ t = 15.91, layer = 1, note = 5, vol = 0.22 },
	{ t = 15.99, layer = 2, note = 6, vol = 0.44 },
	{ t = 15.99, layer = 3, note = 5, vol = 0.20 },
	{ t = 16.07, layer = 4, note = 0, vol = 0.40 },
	{ t = 16.15, layer = 1, note = 2, vol = 0.25 },
	{ t = 16.23, layer = 2, note = 6, vol = 0.35 },
	{ t = 16.23, layer = 3, note = 5, vol = 0.14 },
	{ t = 16.31, layer = 4, note = 2, vol = 0.28 },
	{ t = 16.39, layer = 1, note = 7, vol = 0.22 },
	{ t = 16.47, layer = 2, note = 2, vol = 0.29 },
	{ t = 16.47, layer = 3, note = 5, vol = 0.20 },
	{ t = 16.55, layer = 4, note = 2, vol = 0.29 },
	{ t = 16.63, layer = 1, note = 0, vol = 0.20 },
	{ t = 16.71, layer = 2, note = 0, vol = 0.26 },
	{ t = 16.71, layer = 3, note = 6, vol = 0.23 },
	{ t = 16.79, layer = 4, note = 2, vol = 0.42 },
	{ t = 16.87, layer = 1, note = 5, vol = 0.23 },
	{ t = 16.95, layer = 2, note = 2, vol = 0.33 },
	{ t = 16.95, layer = 3, note = 6, vol = 0.14 },
	{ t = 17.03, layer = 4, note = 2, vol = 0.46 },
	{ t = 17.11, layer = 1, note = 2, vol = 0.21 },
	{ t = 17.19, layer = 2, note = 2, vol = 0.37 },
	{ t = 17.19, layer = 3, note = 6, vol = 0.22 },
	{ t = 17.27, layer = 4, note = 0, vol = 0.33 },
	{ t = 17.35, layer = 1, note = 7, vol = 0.26 },
	{ t = 17.43, layer = 2, note = 6, vol = 0.36 },
	{ t = 17.43, layer = 3, note = 6, vol = 0.17 },
	{ t = 17.51, layer = 4, note = 0, vol = 0.40 },
	{ t = 17.59, layer = 1, note = 2, vol = 0.26 },
	{ t = 17.67, layer = 2, note = 2, vol = 0.26 },
	{ t = 17.67, layer = 3, note = 6, vol = 0.15 },
	{ t = 17.75, layer = 4, note = 0, vol = 0.32 },
	{ t = 17.83, layer = 1, note = 0, vol = 0.26 },
	{ t = 17.91, layer = 2, note = 2, vol = 0.44 },
	{ t = 17.91, layer = 3, note = 6, vol = 0.22 },
	{ t = 17.99, layer = 4, note = 1, vol = 0.38 },
	{ t = 18.07, layer = 1, note = 5, vol = 0.22 },
	{ t = 18.15, layer = 2, note = 4, vol = 0.25 },
	{ t = 18.15, layer = 3, note = 6, vol = 0.23 },
	{ t = 18.23, layer = 4, note = 1, vol = 0.32 },
	{ t = 18.31, layer = 1, note = 0, vol = 0.27 },
	{ t = 18.39, layer = 2, note = 4, vol = 0.26 },
	{ t = 18.39, layer = 3, note = 6, vol = 0.16 },
	{ t = 18.47, layer = 4, note = 0, vol = 0.30 },
	{ t = 18.55, layer = 1, note = 7, vol = 0.27 },
	{ t = 18.63, layer = 2, note = 2, vol = 0.39 },
	{ t = 18.63, layer = 3, note = 6, vol = 0.22 },
	{ t = 18.71, layer = 4, note = 0, vol = 0.43 },
	{ t = 18.79, layer = 1, note = 2, vol = 0.19 },
	{ t = 18.87, layer = 2, note = 4, vol = 0.33 },
	{ t = 18.87, layer = 3, note = 6, vol = 0.20 },
	{ t = 18.95, layer = 4, note = 1, vol = 0.44 },
	{ t = 19.03, layer = 1, note = 5, vol = 0.29 },
	{ t = 19.11, layer = 2, note = 2, vol = 0.33 },
	{ t = 19.11, layer = 3, note = 6, vol = 0.24 },
	{ t = 19.19, layer = 4, note = 1, vol = 0.27 },
	{ t = 19.27, layer = 1, note = 7, vol = 0.25 },
	{ t = 19.35, layer = 2, note = 0, vol = 0.34 },
	{ t = 19.35, layer = 3, note = 6, vol = 0.20 },
	{ t = 19.43, layer = 4, note = 2, vol = 0.35 },
	{ t = 19.51, layer = 1, note = 5, vol = 0.21 },
	{ t = 19.59, layer = 2, note = 2, vol = 0.39 },
	{ t = 19.59, layer = 3, note = 6, vol = 0.17 },
	{ t = 19.67, layer = 4, note = 2, vol = 0.45 },
	{ t = 19.75, layer = 1, note = 5, vol = 0.26 },
	{ t = 19.83, layer = 2, note = 6, vol = 0.35 },
	{ t = 19.83, layer = 3, note = 6, vol = 0.16 },
	{ t = 19.91, layer = 4, note = 1, vol = 0.42 },
	{ t = 19.99, layer = 1, note = 7, vol = 0.25 },
	{ t = 20.07, layer = 2, note = 4, vol = 0.39 },
	{ t = 20.07, layer = 3, note = 6, vol = 0.21 },
	{ t = 20.15, layer = 4, note = 0, vol = 0.29 },
	{ t = 20.23, layer = 1, note = 7, vol = 0.20 },
	{ t = 20.31, layer = 2, note = 2, vol = 0.29 },
	{ t = 20.31, layer = 3, note = 6, vol = 0.20 },
	{ t = 20.39, layer = 4, note = 2, vol = 0.31 },
	{ t = 20.47, layer = 1, note = 7, vol = 0.21 },
	{ t = 20.55, layer = 2, note = 2, vol = 0.32 },
	{ t = 20.55, layer = 3, note = 6, vol = 0.22 },
	{ t = 20.63, layer = 4, note = 0, vol = 0.38 },
	{ t = 20.71, layer = 1, note = 5, vol = 0.27 },
	{ t = 20.79, layer = 2, note = 6, vol = 0.43 },
	{ t = 20.79, layer = 3, note = 7, vol = 0.17 },
	{ t = 20.87, layer = 4, note = 1, vol = 0.38 },
	{ t = 20.95, layer = 1, note = 2, vol = 0.18 },
	{ t = 21.03, layer = 2, note = 0, vol = 0.37 },
	{ t = 21.03, layer = 3, note = 7, vol = 0.19 },
	{ t = 21.11, layer = 4, note = 1, vol = 0.41 },
	{ t = 21.19, layer = 1, note = 5, vol = 0.23 },
	{ t = 21.27, layer = 2, note = 2, vol = 0.44 },
	{ t = 21.27, layer = 3, note = 7, vol = 0.14 },
	{ t = 21.35, layer = 4, note = 1, vol = 0.45 },
	{ t = 21.43, layer = 1, note = 5, vol = 0.20 },
	{ t = 21.51, layer = 2, note = 6, vol = 0.30 },
	{ t = 21.51, layer = 3, note = 7, vol = 0.18 },
	{ t = 21.59, layer = 4, note = 0, vol = 0.34 },
	{ t = 21.67, layer = 1, note = 5, vol = 0.21 },
	{ t = 21.75, layer = 2, note = 0, vol = 0.33 },
	{ t = 21.75, layer = 3, note = 7, vol = 0.23 },
	{ t = 21.83, layer = 4, note = 1, vol = 0.34 },
	{ t = 21.91, layer = 1, note = 0, vol = 0.21 },
	{ t = 21.99, layer = 2, note = 6, vol = 0.34 },
	{ t = 21.99, layer = 3, note = 7, vol = 0.17 },
	{ t = 22.07, layer = 4, note = 0, vol = 0.38 },
	{ t = 22.15, layer = 1, note = 2, vol = 0.27 },
	{ t = 22.23, layer = 2, note = 0, vol = 0.29 },
	{ t = 22.23, layer = 3, note = 7, vol = 0.23 },
	{ t = 22.31, layer = 4, note = 2, vol = 0.27 },
	{ t = 22.39, layer = 1, note = 5, vol = 0.21 },
	{ t = 22.47, layer = 2, note = 6, vol = 0.26 },
	{ t = 22.47, layer = 3, note = 7, vol = 0.22 },
	{ t = 22.55, layer = 4, note = 1, vol = 0.45 },
	{ t = 22.63, layer = 1, note = 7, vol = 0.30 },
	{ t = 22.71, layer = 2, note = 4, vol = 0.40 },
	{ t = 22.71, layer = 3, note = 7, vol = 0.16 },
	{ t = 22.79, layer = 4, note = 2, vol = 0.38 },
	{ t = 22.87, layer = 1, note = 2, vol = 0.29 },
	{ t = 22.95, layer = 2, note = 4, vol = 0.30 },
	{ t = 22.95, layer = 3, note = 7, vol = 0.17 },
	{ t = 23.03, layer = 4, note = 2, vol = 0.40 },
	{ t = 23.11, layer = 1, note = 2, vol = 0.27 },
	{ t = 23.19, layer = 2, note = 6, vol = 0.25 },
	{ t = 23.19, layer = 3, note = 7, vol = 0.16 },
	{ t = 23.27, layer = 4, note = 2, vol = 0.42 },
	{ t = 23.35, layer = 1, note = 0, vol = 0.19 },
	{ t = 23.43, layer = 2, note = 2, vol = 0.30 },
	{ t = 23.43, layer = 3, note = 7, vol = 0.23 },
	{ t = 23.51, layer = 4, note = 1, vol = 0.29 },
	{ t = 23.59, layer = 1, note = 0, vol = 0.19 },
	{ t = 23.67, layer = 2, note = 6, vol = 0.26 },
	{ t = 23.67, layer = 3, note = 7, vol = 0.18 },
	{ t = 23.75, layer = 4, note = 1, vol = 0.26 },
	{ t = 23.83, layer = 1, note = 5, vol = 0.30 },
	{ t = 23.91, layer = 2, note = 2, vol = 0.28 },
	{ t = 23.91, layer = 3, note = 7, vol = 0.18 },
	{ t = 23.99, layer = 4, note = 2, vol = 0.38 },
	{ t = 24.07, layer = 1, note = 2, vol = 0.29 },
	{ t = 24.15, layer = 2, note = 0, vol = 0.42 },
	{ t = 24.15, layer = 3, note = 7, vol = 0.20 },
	{ t = 24.23, layer = 4, note = 2, vol = 0.44 },
	{ t = 24.31, layer = 1, note = 2, vol = 0.30 },
	{ t = 24.39, layer = 2, note = 2, vol = 0.38 },
	{ t = 24.39, layer = 3, note = 7, vol = 0.16 },
	{ t = 24.47, layer = 4, note = 0, vol = 0.39 },
	{ t = 24.55, layer = 1, note = 5, vol = 0.23 },
	{ t = 24.63, layer = 2, note = 0, vol = 0.36 },
	{ t = 24.63, layer = 3, note = 7, vol = 0.18 },
	{ t = 24.71, layer = 4, note = 2, vol = 0.29 },
	{ t = 24.79, layer = 1, note = 7, vol = 0.19 },
	{ t = 24.87, layer = 2, note = 6, vol = 0.29 },
	{ t = 24.87, layer = 3, note = 8, vol = 0.21 },
	{ t = 24.95, layer = 4, note = 1, vol = 0.28 },
	{ t = 25.03, layer = 1, note = 5, vol = 0.28 },
	{ t = 25.11, layer = 2, note = 0, vol = 0.32 },
	{ t = 25.11, layer = 3, note = 8, vol = 0.23 },
	{ t = 25.19, layer = 4, note = 1, vol = 0.27 },
	{ t = 25.27, layer = 1, note = 0, vol = 0.18 },
	{ t = 25.35, layer = 2, note = 0, vol = 0.37 },
	{ t = 25.35, layer = 3, note = 8, vol = 0.21 },
	{ t = 25.43, layer = 4, note = 0, vol = 0.41 },
	{ t = 25.51, layer = 1, note = 2, vol = 0.27 },
	{ t = 25.59, layer = 2, note = 2, vol = 0.29 },
	{ t = 25.59, layer = 3, note = 8, vol = 0.16 },
	{ t = 25.67, layer = 4, note = 1, vol = 0.42 },
	{ t = 25.75, layer = 1, note = 5, vol = 0.28 },
	{ t = 25.83, layer = 2, note = 6, vol = 0.24 },
	{ t = 25.83, layer = 3, note = 8, vol = 0.16 },
	{ t = 25.91, layer = 4, note = 0, vol = 0.32 },
	{ t = 25.99, layer = 1, note = 0, vol = 0.22 },
	{ t = 26.00, layer = 2, note = 1, vol = 0.32 },
	{ t = 26.07, layer = 3, note = 8, vol = 0.23 },
	{ t = 26.10, layer = 4, note = 0, vol = 0.34 },
	{ t = 26.20, layer = 3, note = 6, vol = 0.30 },
	{ t = 26.26, layer = 2, note = 2, vol = 0.50 },
	{ t = 26.36, layer = 4, note = 0, vol = 0.52 },
	{ t = 26.46, layer = 3, note = 6, vol = 0.32 },
	{ t = 26.52, layer = 2, note = 1, vol = 0.43 },
	{ t = 26.62, layer = 4, note = 0, vol = 0.42 },
	{ t = 26.72, layer = 3, note = 6, vol = 0.22 },
	{ t = 26.78, layer = 2, note = 0, vol = 0.48 },
	{ t = 26.88, layer = 4, note = 0, vol = 0.47 },
	{ t = 26.98, layer = 3, note = 6, vol = 0.27 },
	{ t = 27.04, layer = 2, note = 2, vol = 0.35 },
	{ t = 27.14, layer = 4, note = 0, vol = 0.49 },
	{ t = 27.24, layer = 3, note = 6, vol = 0.24 },
	{ t = 27.30, layer = 2, note = 2, vol = 0.38 },
	{ t = 27.40, layer = 4, note = 0, vol = 0.40 },
	{ t = 27.50, layer = 3, note = 6, vol = 0.30 },
	{ t = 27.56, layer = 2, note = 0, vol = 0.41 },
	{ t = 27.66, layer = 4, note = 0, vol = 0.48 },
	{ t = 27.76, layer = 3, note = 6, vol = 0.28 },
	{ t = 27.82, layer = 2, note = 0, vol = 0.47 },
	{ t = 27.92, layer = 4, note = 0, vol = 0.33 },
	{ t = 28.02, layer = 3, note = 6, vol = 0.31 },
	{ t = 28.08, layer = 2, note = 1, vol = 0.39 },
	{ t = 28.18, layer = 4, note = 0, vol = 0.34 },
	{ t = 28.28, layer = 3, note = 7, vol = 0.21 },
	{ t = 28.34, layer = 2, note = 2, vol = 0.38 },
	{ t = 28.44, layer = 4, note = 0, vol = 0.50 },
	{ t = 28.54, layer = 3, note = 7, vol = 0.20 },
	{ t = 28.60, layer = 2, note = 0, vol = 0.37 },
	{ t = 28.70, layer = 4, note = 0, vol = 0.48 },
	{ t = 28.80, layer = 3, note = 7, vol = 0.21 },
	{ t = 28.86, layer = 2, note = 0, vol = 0.50 },
	{ t = 28.96, layer = 4, note = 0, vol = 0.35 },
	{ t = 29.06, layer = 3, note = 7, vol = 0.26 },
	{ t = 29.12, layer = 2, note = 0, vol = 0.35 },
	{ t = 29.22, layer = 4, note = 0, vol = 0.38 },
	{ t = 29.32, layer = 3, note = 7, vol = 0.32 },
	{ t = 29.38, layer = 2, note = 1, vol = 0.44 },
	{ t = 29.48, layer = 4, note = 0, vol = 0.43 },
	{ t = 29.58, layer = 3, note = 7, vol = 0.27 },
	{ t = 29.64, layer = 2, note = 1, vol = 0.45 },
	{ t = 29.74, layer = 4, note = 0, vol = 0.33 },
	{ t = 29.84, layer = 3, note = 7, vol = 0.20 },
	{ t = 29.90, layer = 2, note = 2, vol = 0.33 },
	{ t = 30.00, layer = 4, note = 0, vol = 0.37 },
	{ t = 30.10, layer = 3, note = 7, vol = 0.31 },
	{ t = 30.16, layer = 2, note = 1, vol = 0.46 },
	{ t = 30.26, layer = 4, note = 0, vol = 0.38 },
	{ t = 30.36, layer = 3, note = 8, vol = 0.23 },
	{ t = 30.42, layer = 2, note = 2, vol = 0.32 },
	{ t = 30.52, layer = 4, note = 0, vol = 0.36 },
	{ t = 30.62, layer = 3, note = 8, vol = 0.24 },
	{ t = 30.68, layer = 2, note = 0, vol = 0.42 },
	{ t = 30.78, layer = 4, note = 0, vol = 0.47 },
	{ t = 30.88, layer = 3, note = 8, vol = 0.31 },
	{ t = 30.94, layer = 2, note = 2, vol = 0.45 },
	{ t = 31.04, layer = 4, note = 0, vol = 0.51 },
	{ t = 31.14, layer = 3, note = 8, vol = 0.27 },
	{ t = 31.20, layer = 2, note = 1, vol = 0.36 },
	{ t = 31.30, layer = 3, note = 9, vol = 0.42 },
	{ t = 31.30, layer = 4, note = 0, vol = 0.49 },
	{ t = 31.35, layer = 1, note = 7, vol = 0.38 },
	{ t = 31.40, layer = 3, note = 8, vol = 0.22 },
	{ t = 36.00, layer = 5, note = 0, vol = 0.20 },
	{ t = 36.50, layer = 1, note = 2, vol = 0.10 },
	{ t = 37.00, layer = 3, note = 5, vol = 0.11 },
	{ t = 37.35, layer = 5, note = 2, vol = 0.17 },
	{ t = 37.40, layer = 4, note = 0, vol = 0.10 },
	{ t = 37.85, layer = 1, note = 5, vol = 0.11 },
	{ t = 38.35, layer = 3, note = 5, vol = 0.12 },
	{ t = 38.70, layer = 5, note = 2, vol = 0.19 },
	{ t = 39.20, layer = 1, note = 2, vol = 0.15 },
	{ t = 39.70, layer = 3, note = 3, vol = 0.12 },
	{ t = 40.05, layer = 5, note = 0, vol = 0.20 },
	{ t = 40.55, layer = 1, note = 5, vol = 0.16 },
	{ t = 41.05, layer = 3, note = 2, vol = 0.09 },
	{ t = 41.40, layer = 5, note = 0, vol = 0.15 },
	{ t = 41.90, layer = 1, note = 0, vol = 0.12 },
	{ t = 42.40, layer = 3, note = 5, vol = 0.13 },
	{ t = 42.75, layer = 5, note = 2, vol = 0.20 },
	{ t = 43.25, layer = 1, note = 5, vol = 0.14 },
	{ t = 43.75, layer = 3, note = 4, vol = 0.10 },
	{ t = 44.10, layer = 5, note = 1, vol = 0.15 },
	{ t = 44.15, layer = 4, note = 0, vol = 0.13 },
	{ t = 44.60, layer = 1, note = 2, vol = 0.14 },
	{ t = 45.10, layer = 3, note = 5, vol = 0.12 },
	{ t = 45.45, layer = 5, note = 2, vol = 0.19 },
	{ t = 45.95, layer = 1, note = 5, vol = 0.15 },
	{ t = 46.45, layer = 3, note = 2, vol = 0.11 },
	{ t = 46.80, layer = 5, note = 1, vol = 0.17 },
	{ t = 46.85, layer = 4, note = 0, vol = 0.13 },
	{ t = 47.30, layer = 1, note = 0, vol = 0.12 },
	{ t = 47.80, layer = 3, note = 3, vol = 0.12 },
	{ t = 48.15, layer = 5, note = 0, vol = 0.17 },
	{ t = 48.65, layer = 1, note = 0, vol = 0.13 },
	{ t = 49.15, layer = 3, note = 3, vol = 0.09 },
	{ t = 49.50, layer = 5, note = 0, vol = 0.18 },
	{ t = 49.55, layer = 4, note = 0, vol = 0.15 },
	{ t = 50.00, layer = 1, note = 2, vol = 0.11 },
	{ t = 50.50, layer = 3, note = 2, vol = 0.14 },
	{ t = 50.85, layer = 5, note = 2, vol = 0.19 },
	{ t = 51.35, layer = 1, note = 0, vol = 0.18 },
	{ t = 51.85, layer = 3, note = 3, vol = 0.13 },
	{ t = 52.20, layer = 5, note = 1, vol = 0.14 },
	{ t = 52.70, layer = 1, note = 2, vol = 0.19 },
	{ t = 53.20, layer = 3, note = 2, vol = 0.16 },
	{ t = 53.55, layer = 5, note = 1, vol = 0.20 },
	{ t = 54.05, layer = 1, note = 2, vol = 0.16 },
	{ t = 54.55, layer = 3, note = 2, vol = 0.11 },
	{ t = 54.90, layer = 5, note = 2, vol = 0.13 },
	{ t = 55.40, layer = 1, note = 0, vol = 0.17 },
	{ t = 55.90, layer = 3, note = 5, vol = 0.11 },
	{ t = 56.25, layer = 5, note = 1, vol = 0.19 },
	{ t = 56.30, layer = 4, note = 0, vol = 0.17 },
	{ t = 56.75, layer = 1, note = 0, vol = 0.15 },
	{ t = 57.25, layer = 3, note = 2, vol = 0.15 },
	{ t = 57.60, layer = 5, note = 1, vol = 0.17 },
	{ t = 58.10, layer = 1, note = 0, vol = 0.11 },
	{ t = 58.50, layer = 1, note = 0, vol = 0.32 },
	{ t = 58.50, layer = 3, note = 1, vol = 0.28 },
	{ t = 58.50, layer = 5, note = 0, vol = 0.40 },
	{ t = 58.55, layer = 1, note = 2, vol = 0.32 },
	{ t = 58.55, layer = 3, note = 3, vol = 0.28 },
	{ t = 58.55, layer = 5, note = 0, vol = 0.40 },
	{ t = 58.60, layer = 1, note = 4, vol = 0.32 },
	{ t = 58.60, layer = 3, note = 3, vol = 0.13 },
	{ t = 58.60, layer = 3, note = 5, vol = 0.28 },
	{ t = 58.60, layer = 5, note = 0, vol = 0.40 },
	{ t = 58.65, layer = 1, note = 6, vol = 0.32 },
	{ t = 58.65, layer = 3, note = 7, vol = 0.28 },
	{ t = 58.65, layer = 5, note = 0, vol = 0.40 },
	{ t = 59.00, layer = 4, note = 0, vol = 0.13 },
	{ t = 64.00, layer = 2, note = 1, vol = 0.10 },
	{ t = 64.50, layer = 3, note = 2, vol = 0.10 },
	{ t = 65.00, layer = 5, note = 2, vol = 0.15 },
	{ t = 65.50, layer = 2, note = 2, vol = 0.15 },
	{ t = 66.00, layer = 3, note = 4, vol = 0.09 },
	{ t = 66.50, layer = 5, note = 0, vol = 0.22 },
	{ t = 67.00, layer = 2, note = 1, vol = 0.11 },
	{ t = 67.50, layer = 3, note = 6, vol = 0.13 },
	{ t = 68.00, layer = 5, note = 0, vol = 0.21 },
	{ t = 68.50, layer = 2, note = 1, vol = 0.12 },
	{ t = 69.00, layer = 3, note = 2, vol = 0.10 },
	{ t = 69.50, layer = 5, note = 0, vol = 0.18 },
	{ t = 70.00, layer = 2, note = 4, vol = 0.10 },
	{ t = 70.50, layer = 3, note = 4, vol = 0.11 },
	{ t = 71.00, layer = 5, note = 0, vol = 0.19 },
	{ t = 71.50, layer = 2, note = 4, vol = 0.18 },
	{ t = 72.00, layer = 3, note = 2, vol = 0.08 },
	{ t = 72.50, layer = 5, note = 0, vol = 0.21 },
	{ t = 73.00, layer = 2, note = 2, vol = 0.19 },
	{ t = 73.50, layer = 3, note = 2, vol = 0.14 },
	{ t = 74.00, layer = 5, note = 2, vol = 0.14 },
	{ t = 74.50, layer = 2, note = 4, vol = 0.15 },
	{ t = 75.00, layer = 3, note = 4, vol = 0.08 },
	{ t = 75.50, layer = 5, note = 2, vol = 0.20 },
	{ t = 76.00, layer = 2, note = 4, vol = 0.14 },
	{ t = 76.50, layer = 3, note = 4, vol = 0.14 },
	{ t = 77.00, layer = 5, note = 2, vol = 0.13 },
	{ t = 77.50, layer = 2, note = 4, vol = 0.11 },
	{ t = 78.00, layer = 3, note = 4, vol = 0.12 },
	{ t = 78.50, layer = 5, note = 2, vol = 0.18 },
	{ t = 79.00, layer = 2, note = 0, vol = 0.20 },
	{ t = 79.50, layer = 3, note = 4, vol = 0.10 },
	{ t = 80.00, layer = 5, note = 2, vol = 0.13 },
	{ t = 80.50, layer = 2, note = 1, vol = 0.19 },
	{ t = 81.00, layer = 3, note = 2, vol = 0.12 },
	{ t = 81.50, layer = 5, note = 2, vol = 0.21 },
	{ t = 82.00, layer = 2, note = 2, vol = 0.16 },
	{ t = 82.50, layer = 3, note = 4, vol = 0.12 },
	{ t = 83.00, layer = 5, note = 0, vol = 0.22 },
	{ t = 83.50, layer = 2, note = 2, vol = 0.15 },
	{ t = 84.00, layer = 3, note = 4, vol = 0.08 },
	{ t = 84.50, layer = 5, note = 0, vol = 0.14 },
	{ t = 85.00, layer = 2, note = 1, vol = 0.14 },
	{ t = 85.50, layer = 3, note = 2, vol = 0.15 },
	{ t = 86.00, layer = 5, note = 2, vol = 0.12 },
	{ t = 87.00, layer = 1, note = 0, vol = 0.32 },
	{ t = 87.00, layer = 3, note = 1, vol = 0.28 },
	{ t = 87.00, layer = 5, note = 0, vol = 0.40 },
	{ t = 87.05, layer = 1, note = 2, vol = 0.32 },
	{ t = 87.05, layer = 3, note = 3, vol = 0.28 },
	{ t = 87.05, layer = 5, note = 0, vol = 0.40 },
	{ t = 87.10, layer = 1, note = 4, vol = 0.32 },
	{ t = 87.10, layer = 3, note = 5, vol = 0.28 },
	{ t = 87.10, layer = 5, note = 0, vol = 0.40 },
	{ t = 87.15, layer = 1, note = 6, vol = 0.32 },
	{ t = 87.15, layer = 3, note = 7, vol = 0.28 },
	{ t = 87.15, layer = 5, note = 0, vol = 0.40 },
}


MUS.active = false
MUS.index = 1
MUS.ducked = false

local function musicCue(layer)
	if layer == 1 then
		return "choirStab"
	elseif layer == 2 then
		return "brassHit"
	elseif layer == 3 then
		return "vocalNote"
	elseif layer == 4 then
		return "timpani"
	end
	return "bassNote"
end

function MUS.setup()
	if S.cues.choirStab then
		return
	end
	S.cues.choirStab = { ids = MUSIC.choir, group = "music", pitch = { 0.45, 1.2 }, volume = { 0.3, 0.7 }, slots = 1, rolloff = 80 }
	S.cues.brassHit = { ids = MUSIC.tension, group = "music", pitch = { 0.35, 0.85 }, volume = { 0.4, 0.8 }, slots = 1, rolloff = 80 }
	S.cues.vocalNote = { ids = MUSIC.atmos, group = "music", pitch = { 0.55, 1.35 }, volume = { 0.25, 0.55 }, slots = 1, rolloff = 80 }
	S.cues.timpani = { ids = MUSIC.tension, group = "music", pitch = { 0.28, 0.5 }, volume = { 0.5, 0.95 }, slots = 1, rolloff = 80 }
	S.cues.bassNote = { ids = MUSIC.drone, group = "music", pitch = { 0.26, 0.48 }, volume = { 0.35, 0.7 }, slots = 1, rolloff = 80 }
end

function MUS.start()
	MUS.setup()
	MUS.active = true
	MUS.index = 1
	MUS.ducked = false
end

function MUS.stop()
	MUS.active = false
	MUS.index = 1
	MUS.ducked = false
end

function MUS.update(T)
	if not MUS.active then
		return
	end
	local score = MUS.SCORE
	while MUS.index <= #score and score[MUS.index].t <= T do
		local ev = score[MUS.index]
		MUS.index = MUS.index + 1
		local silent = (T >= CFG.IMPACT_T and T < CFG.IMPACT_T + 2.4)
		if not silent and not MUS.ducked then
			local pitch = MUS.PITCH[math.min(#MUS.PITCH, ev.note + 1)]
			local cue = musicCue(ev.layer)
			pcall(function()
				S.play(cue, ev.vol * 0.75, pitch, 0, nil)
			end)
		end
	end
	if T >= CFG.IMPACT_T and T < CFG.IMPACT_T + 2.4 then
		MUS.ducked = true
	elseif T >= CFG.IMPACT_T + 2.4 then
		MUS.ducked = false
	end
end
-- ============================================================
-- DOZA METEOR v3 // DETAIL PASS
-- Банки мелкого мусора, шлака, трещин, лестниц и осколков,
-- используемые W.detail() и D.launchDebris().
-- ============================================================

W.BANK.rubble = {
	{ x = 916.0, z = -588.7, w = 4.6, h = 6.7, d = 6.9, rot = 2.761, tint = 9 },
	{ x = 901.7, z = 787.7, w = 11.6, h = 3.4, d = 11.7, rot = 1.233, tint = 1 },
	{ x = -72.4, z = 87.8, w = 2.9, h = 2.8, d = 5.4, rot = 5.974, tint = 2 },
	{ x = 445.5, z = -283.8, w = 7.5, h = 5.4, d = 9.5, rot = 2.055, tint = 9 },
	{ x = 777.3, z = -233.8, w = 2.1, h = 5.0, d = 3.5, rot = 4.287, tint = 3 },
	{ x = -528.0, z = -1008.3, w = 3.3, h = 1.9, d = 5.8, rot = 2.011, tint = 5 },
	{ x = -173.0, z = -102.6, w = 6.1, h = 4.9, d = 7.9, rot = 1.061, tint = 0 },
	{ x = -330.4, z = 1110.3, w = 7.2, h = 2.1, d = 6.1, rot = 1.62, tint = 2 },
	{ x = -468.9, z = 818.6, w = 11.9, h = 1.9, d = 11.2, rot = 1.739, tint = 8 },
	{ x = 7.5, z = 171.6, w = 10.5, h = 2.9, d = 11.9, rot = 4.455, tint = 0 },
	{ x = 790.6, z = -877.1, w = 7.4, h = 4.2, d = 2.1, rot = 1.037, tint = 9 },
	{ x = -535.8, z = -76.8, w = 10.4, h = 2.5, d = 9.2, rot = 3.909, tint = 7 },
	{ x = 903.4, z = 1113.0, w = 9.1, h = 2.7, d = 7.3, rot = 4.937, tint = 1 },
	{ x = 937.9, z = 873.7, w = 7.9, h = 5.9, d = 11.1, rot = 1.948, tint = 2 },
	{ x = 48.8, z = 184.4, w = 7.9, h = 5.4, d = 10.7, rot = 1.933, tint = 7 },
	{ x = -1101.8, z = -471.6, w = 4.9, h = 4.5, d = 3.4, rot = 3.589, tint = 9 },
	{ x = -295.0, z = 1270.2, w = 10.9, h = 1.4, d = 10.0, rot = 0.574, tint = 3 },
	{ x = -182.9, z = 1176.7, w = 4.8, h = 4.2, d = 8.4, rot = 6.15, tint = 9 },
	{ x = -774.1, z = 123.0, w = 4.5, h = 5.0, d = 3.0, rot = 2.371, tint = 9 },
	{ x = 203.2, z = 238.9, w = 10.5, h = 1.1, d = 8.2, rot = 5.613, tint = 2 },
	{ x = -136.6, z = 150.8, w = 8.2, h = 3.4, d = 10.7, rot = 1.455, tint = 6 },
	{ x = -316.8, z = 701.4, w = 10.2, h = 4.3, d = 11.2, rot = 3.219, tint = 5 },
	{ x = 639.7, z = -491.5, w = 2.8, h = 5.9, d = 4.0, rot = 2.971, tint = 3 },
	{ x = 843.7, z = 314.7, w = 10.9, h = 5.9, d = 6.3, rot = 3.626, tint = 2 },
	{ x = -310.0, z = 838.3, w = 8.4, h = 6.1, d = 9.8, rot = 4.548, tint = 4 },
	{ x = 406.8, z = -1321.4, w = 10.5, h = 5.4, d = 3.6, rot = 0.935, tint = 0 },
	{ x = 808.1, z = 99.1, w = 3.3, h = 3.2, d = 8.8, rot = 6.103, tint = 6 },
	{ x = -130.9, z = 1385.4, w = 9.5, h = 4.4, d = 5.4, rot = 4.856, tint = 2 },
	{ x = 467.0, z = 425.5, w = 3.5, h = 6.4, d = 4.4, rot = 5.465, tint = 2 },
	{ x = 979.2, z = 1028.6, w = 2.6, h = 4.8, d = 8.6, rot = 5.209, tint = 4 },
	{ x = 480.4, z = 678.9, w = 2.2, h = 1.4, d = 5.9, rot = 5.758, tint = 3 },
	{ x = -137.1, z = -1479.4, w = 4.8, h = 3.7, d = 4.8, rot = 1.654, tint = 1 },
	{ x = 1287.0, z = 360.3, w = 3.1, h = 4.2, d = 7.0, rot = 3.672, tint = 5 },
	{ x = -146.5, z = -218.1, w = 5.1, h = 6.3, d = 5.8, rot = 0.578, tint = 9 },
	{ x = 291.1, z = -519.6, w = 6.7, h = 4.9, d = 6.2, rot = 4.395, tint = 5 },
	{ x = -215.0, z = 461.2, w = 11.5, h = 2.4, d = 8.8, rot = 5.592, tint = 5 },
	{ x = 30.5, z = -733.6, w = 5.7, h = 3.5, d = 8.6, rot = 1.98, tint = 2 },
	{ x = 613.9, z = 535.2, w = 10.2, h = 2.5, d = 3.0, rot = 2.778, tint = 3 },
	{ x = -42.5, z = 782.6, w = 10.9, h = 2.7, d = 2.4, rot = 2.178, tint = 5 },
	{ x = -504.2, z = 1009.5, w = 5.7, h = 3.6, d = 8.0, rot = 0.618, tint = 8 },
	{ x = -1285.2, z = 493.5, w = 5.2, h = 6.3, d = 5.0, rot = 1.483, tint = 0 },
	{ x = -69.3, z = 29.0, w = 9.8, h = 5.0, d = 9.2, rot = 3.655, tint = 9 },
	{ x = 32.9, z = -81.4, w = 11.4, h = 3.3, d = 5.9, rot = 3.801, tint = 0 },
	{ x = 532.5, z = -515.5, w = 9.6, h = 2.9, d = 3.1, rot = 2.09, tint = 3 },
	{ x = -1199.3, z = -263.7, w = 10.2, h = 2.5, d = 6.9, rot = 1.39, tint = 1 },
	{ x = 640.9, z = 610.4, w = 11.6, h = 2.5, d = 2.7, rot = 2.396, tint = 4 },
	{ x = 88.3, z = -12.3, w = 6.8, h = 1.6, d = 3.9, rot = 6.067, tint = 1 },
	{ x = 137.1, z = -183.5, w = 7.5, h = 6.1, d = 5.8, rot = 4.768, tint = 6 },
	{ x = 92.8, z = 134.6, w = 8.2, h = 2.3, d = 6.0, rot = 4.589, tint = 7 },
	{ x = -856.5, z = -290.9, w = 10.7, h = 4.3, d = 2.1, rot = 3.902, tint = 0 },
	{ x = 1423.0, z = -400.2, w = 8.5, h = 3.4, d = 5.5, rot = 3.901, tint = 6 },
	{ x = -317.2, z = 735.4, w = 8.1, h = 4.0, d = 4.2, rot = 2.337, tint = 5 },
	{ x = -137.0, z = 516.6, w = 11.1, h = 4.3, d = 11.1, rot = 2.518, tint = 1 },
	{ x = -946.5, z = -553.8, w = 4.1, h = 1.1, d = 5.1, rot = 1.052, tint = 6 },
	{ x = 323.3, z = -83.6, w = 2.1, h = 2.0, d = 10.5, rot = 6.099, tint = 4 },
	{ x = -1173.7, z = 637.5, w = 11.3, h = 4.2, d = 3.1, rot = 4.759, tint = 7 },
	{ x = -310.9, z = 1338.7, w = 6.7, h = 6.4, d = 10.7, rot = 3.69, tint = 1 },
	{ x = -191.2, z = -830.2, w = 9.8, h = 3.6, d = 7.3, rot = 2.538, tint = 8 },
	{ x = -291.8, z = -196.4, w = 5.8, h = 4.6, d = 8.0, rot = 3.895, tint = 3 },
	{ x = -561.3, z = 485.9, w = 9.5, h = 6.5, d = 5.4, rot = 0.336, tint = 3 },
	{ x = -838.4, z = 944.0, w = 8.5, h = 4.3, d = 9.2, rot = 2.71, tint = 6 },
	{ x = -95.9, z = 17.9, w = 10.0, h = 2.9, d = 3.5, rot = 6.204, tint = 4 },
	{ x = -464.0, z = 216.5, w = 3.5, h = 3.8, d = 2.5, rot = 6.096, tint = 6 },
	{ x = 148.4, z = -472.1, w = 10.3, h = 5.8, d = 2.4, rot = 0.991, tint = 3 },
	{ x = 266.0, z = -505.3, w = 5.6, h = 3.5, d = 5.0, rot = 4.662, tint = 0 },
	{ x = 470.3, z = 1392.2, w = 2.7, h = 5.1, d = 10.4, rot = 5.763, tint = 6 },
	{ x = 1499.3, z = -12.3, w = 5.6, h = 3.2, d = 5.1, rot = 3.29, tint = 4 },
	{ x = 486.1, z = -268.8, w = 4.4, h = 1.4, d = 4.0, rot = 5.612, tint = 3 },
	{ x = -186.7, z = 30.2, w = 6.4, h = 4.9, d = 11.9, rot = 0.977, tint = 8 },
	{ x = 1000.3, z = 438.3, w = 10.8, h = 2.3, d = 7.7, rot = 1.856, tint = 8 },
	{ x = -435.3, z = -461.3, w = 9.3, h = 4.8, d = 4.1, rot = 0.355, tint = 6 },
	{ x = -642.3, z = 888.0, w = 9.9, h = 3.2, d = 10.1, rot = 0.068, tint = 9 },
	{ x = -562.2, z = -598.2, w = 7.6, h = 4.0, d = 2.6, rot = 5.694, tint = 1 },
	{ x = -228.6, z = -101.9, w = 11.8, h = 6.0, d = 3.7, rot = 3.148, tint = 3 },
	{ x = -1365.3, z = -331.8, w = 3.2, h = 4.5, d = 2.9, rot = 2.953, tint = 5 },
	{ x = 410.2, z = -534.5, w = 11.5, h = 4.0, d = 4.5, rot = 0.592, tint = 1 },
	{ x = -256.0, z = 696.6, w = 8.8, h = 3.6, d = 9.0, rot = 2.251, tint = 9 },
	{ x = 708.2, z = -1209.8, w = 3.0, h = 3.7, d = 3.3, rot = 1.628, tint = 2 },
	{ x = -343.2, z = 685.4, w = 9.9, h = 3.4, d = 11.7, rot = 4.538, tint = 9 },
	{ x = 200.5, z = 936.8, w = 4.6, h = 3.1, d = 4.4, rot = 3.959, tint = 4 },
	{ x = 921.7, z = -9.4, w = 12.0, h = 5.4, d = 3.5, rot = 5.495, tint = 1 },
	{ x = -44.6, z = 360.0, w = 6.4, h = 6.8, d = 4.8, rot = 4.452, tint = 4 },
	{ x = 310.2, z = -211.8, w = 4.9, h = 4.2, d = 10.4, rot = 4.636, tint = 6 },
	{ x = 1031.8, z = 904.9, w = 6.6, h = 4.0, d = 5.0, rot = 5.589, tint = 2 },
	{ x = 88.0, z = -10.0, w = 5.8, h = 6.5, d = 2.0, rot = 6.127, tint = 7 },
	{ x = -89.9, z = -52.0, w = 7.1, h = 4.5, d = 8.4, rot = 4.152, tint = 1 },
	{ x = -660.4, z = -1210.7, w = 3.3, h = 6.4, d = 9.8, rot = 3.312, tint = 7 },
	{ x = 54.4, z = -1012.9, w = 11.0, h = 5.6, d = 6.4, rot = 5.067, tint = 7 },
	{ x = -325.0, z = 513.6, w = 8.6, h = 2.6, d = 9.8, rot = 3.6, tint = 6 },
	{ x = 1179.1, z = -321.5, w = 4.7, h = 2.3, d = 10.8, rot = 0.21, tint = 4 },
	{ x = 672.1, z = 63.4, w = 8.1, h = 6.7, d = 7.2, rot = 5.594, tint = 5 },
	{ x = -12.7, z = -100.7, w = 3.1, h = 3.3, d = 9.9, rot = 0.109, tint = 6 },
	{ x = 113.7, z = -77.7, w = 5.7, h = 2.6, d = 8.8, rot = 2.672, tint = 1 },
	{ x = 149.6, z = -112.2, w = 11.2, h = 4.8, d = 9.9, rot = 4.435, tint = 2 },
	{ x = -1402.2, z = 376.9, w = 2.5, h = 3.0, d = 7.0, rot = 6.125, tint = 5 },
	{ x = 282.5, z = 1258.4, w = 5.9, h = 6.8, d = 8.5, rot = 1.434, tint = 1 },
	{ x = 59.4, z = 42.8, w = 11.2, h = 2.5, d = 3.9, rot = 2.843, tint = 3 },
	{ x = 122.0, z = 906.6, w = 5.3, h = 6.0, d = 4.7, rot = 3.608, tint = 1 },
	{ x = -547.6, z = 471.2, w = 6.5, h = 6.5, d = 3.3, rot = 6.059, tint = 6 },
	{ x = 1488.5, z = 43.2, w = 11.8, h = 1.1, d = 11.0, rot = 0.433, tint = 1 },
	{ x = 54.4, z = 1069.9, w = 4.0, h = 4.0, d = 2.0, rot = 0.726, tint = 3 },
	{ x = -884.0, z = 1117.6, w = 6.2, h = 5.1, d = 9.2, rot = 5.572, tint = 6 },
	{ x = 799.2, z = -971.0, w = 4.8, h = 3.5, d = 11.5, rot = 5.621, tint = 1 },
	{ x = -1081.1, z = -1012.0, w = 11.5, h = 6.1, d = 10.4, rot = 2.221, tint = 5 },
	{ x = 845.8, z = -424.5, w = 3.1, h = 4.1, d = 8.3, rot = 4.869, tint = 1 },
	{ x = -127.8, z = -15.7, w = 2.9, h = 7.0, d = 11.6, rot = 4.299, tint = 2 },
	{ x = -135.9, z = 305.0, w = 8.4, h = 1.2, d = 11.0, rot = 5.582, tint = 7 },
	{ x = -365.3, z = -363.9, w = 3.7, h = 2.3, d = 3.2, rot = 1.696, tint = 1 },
	{ x = -39.1, z = 384.9, w = 3.3, h = 6.9, d = 8.6, rot = 4.354, tint = 0 },
	{ x = 26.2, z = -225.4, w = 10.3, h = 1.2, d = 2.1, rot = 1.86, tint = 7 },
	{ x = 92.1, z = 1137.3, w = 4.7, h = 6.0, d = 8.3, rot = 4.11, tint = 0 },
	{ x = 917.2, z = 684.3, w = 6.4, h = 3.5, d = 4.9, rot = 2.041, tint = 7 },
	{ x = -835.5, z = 357.8, w = 7.4, h = 6.8, d = 7.6, rot = 3.999, tint = 4 },
	{ x = 755.1, z = -1081.3, w = 7.9, h = 6.1, d = 9.3, rot = 2.895, tint = 7 },
	{ x = -756.8, z = -107.7, w = 5.9, h = 6.0, d = 4.4, rot = 0.195, tint = 8 },
	{ x = 1071.3, z = 99.9, w = 5.8, h = 1.2, d = 2.4, rot = 0.15, tint = 4 },
	{ x = -421.4, z = -131.5, w = 10.4, h = 4.4, d = 11.8, rot = 0.92, tint = 6 },
	{ x = 561.0, z = 823.9, w = 9.4, h = 2.9, d = 5.3, rot = 4.56, tint = 8 },
	{ x = -358.4, z = 39.8, w = 11.2, h = 1.1, d = 4.3, rot = 0.051, tint = 4 },
	{ x = 31.6, z = -776.6, w = 2.3, h = 2.0, d = 4.4, rot = 1.472, tint = 5 },
	{ x = -30.4, z = -260.0, w = 8.1, h = 6.5, d = 3.4, rot = 5.565, tint = 7 },
	{ x = -163.2, z = 5.8, w = 5.0, h = 1.1, d = 7.1, rot = 2.009, tint = 8 },
	{ x = -51.9, z = 874.9, w = 10.9, h = 6.6, d = 5.3, rot = 6.262, tint = 2 },
	{ x = 702.7, z = -1219.9, w = 2.6, h = 5.8, d = 2.2, rot = 0.198, tint = 6 },
	{ x = 110.7, z = -482.2, w = 2.6, h = 2.4, d = 8.6, rot = 0.935, tint = 9 },
	{ x = 1117.4, z = 481.7, w = 6.3, h = 1.3, d = 11.9, rot = 3.99, tint = 4 },
	{ x = 127.4, z = 84.7, w = 6.7, h = 1.3, d = 2.6, rot = 6.146, tint = 5 },
	{ x = 75.1, z = -702.0, w = 7.3, h = 6.3, d = 6.1, rot = 1.18, tint = 1 },
	{ x = 68.8, z = 311.0, w = 11.5, h = 4.7, d = 4.5, rot = 2.94, tint = 7 },
	{ x = -107.1, z = -76.3, w = 6.5, h = 6.1, d = 9.6, rot = 3.991, tint = 3 },
	{ x = -24.5, z = 1425.3, w = 2.8, h = 5.4, d = 11.0, rot = 2.88, tint = 6 },
	{ x = 640.6, z = -373.8, w = 2.7, h = 3.8, d = 11.4, rot = 6.229, tint = 9 },
	{ x = 72.4, z = 2.4, w = 11.4, h = 1.4, d = 4.1, rot = 2.621, tint = 0 },
	{ x = 30.2, z = 109.9, w = 4.1, h = 1.2, d = 9.1, rot = 1.05, tint = 2 },
	{ x = -345.7, z = 761.5, w = 8.5, h = 1.2, d = 7.3, rot = 5.677, tint = 8 },
	{ x = -190.5, z = -245.8, w = 5.0, h = 2.7, d = 5.7, rot = 1.714, tint = 7 },
	{ x = -104.1, z = -338.4, w = 5.7, h = 1.2, d = 10.5, rot = 4.501, tint = 4 },
	{ x = 170.4, z = -142.1, w = 2.9, h = 2.5, d = 11.4, rot = 0.882, tint = 6 },
	{ x = -412.2, z = -738.0, w = 5.9, h = 5.8, d = 3.1, rot = 5.042, tint = 0 },
	{ x = -146.2, z = 13.4, w = 9.4, h = 1.9, d = 11.6, rot = 4.793, tint = 1 },
	{ x = -898.7, z = 1189.1, w = 7.6, h = 6.7, d = 5.7, rot = 4.049, tint = 5 },
	{ x = 24.8, z = -1492.2, w = 9.5, h = 1.1, d = 7.2, rot = 0.766, tint = 5 },
	{ x = -91.0, z = -98.8, w = 6.0, h = 5.2, d = 4.3, rot = 5.898, tint = 5 },
	{ x = -831.3, z = 182.9, w = 7.1, h = 1.0, d = 10.1, rot = 0.282, tint = 7 },
	{ x = -1075.4, z = 34.0, w = 10.4, h = 5.7, d = 2.8, rot = 4.51, tint = 7 },
	{ x = -806.9, z = 1173.9, w = 7.5, h = 3.0, d = 6.4, rot = 5.946, tint = 5 },
	{ x = 303.0, z = -24.0, w = 10.6, h = 3.0, d = 5.2, rot = 0.743, tint = 3 },
	{ x = -18.0, z = -95.9, w = 5.2, h = 6.5, d = 5.3, rot = 1.154, tint = 0 },
	{ x = 223.2, z = -56.3, w = 11.9, h = 6.2, d = 10.5, rot = 5.681, tint = 3 },
	{ x = -50.2, z = -283.2, w = 11.5, h = 5.2, d = 3.5, rot = 1.419, tint = 4 },
	{ x = -126.4, z = -75.2, w = 4.3, h = 6.8, d = 6.8, rot = 2.154, tint = 6 },
	{ x = 649.0, z = 88.8, w = 8.2, h = 1.8, d = 11.7, rot = 0.553, tint = 9 },
	{ x = 665.8, z = 626.5, w = 2.6, h = 5.6, d = 6.2, rot = 0.49, tint = 8 },
	{ x = 938.7, z = -182.7, w = 11.3, h = 6.9, d = 4.6, rot = 2.499, tint = 3 },
	{ x = 756.7, z = 452.6, w = 2.3, h = 5.5, d = 9.2, rot = 3.432, tint = 0 },
	{ x = 693.4, z = 1144.2, w = 5.8, h = 1.7, d = 7.0, rot = 1.234, tint = 5 },
	{ x = 181.2, z = 1325.9, w = 3.3, h = 5.3, d = 9.7, rot = 5.018, tint = 2 },
	{ x = -146.7, z = -106.8, w = 5.6, h = 5.6, d = 10.5, rot = 5.289, tint = 7 },
	{ x = -7.3, z = 552.7, w = 5.3, h = 6.5, d = 6.4, rot = 1.908, tint = 4 },
	{ x = 94.3, z = -1111.8, w = 7.6, h = 1.9, d = 9.9, rot = 3.782, tint = 2 },
	{ x = -300.3, z = -97.0, w = 6.3, h = 2.7, d = 8.0, rot = 4.544, tint = 7 },
	{ x = -599.7, z = -1051.3, w = 7.7, h = 3.7, d = 11.9, rot = 3.799, tint = 7 },
	{ x = 182.3, z = 1145.5, w = 9.0, h = 1.2, d = 7.8, rot = 2.64, tint = 4 },
	{ x = -202.6, z = -26.8, w = 8.8, h = 5.3, d = 11.5, rot = 0.37, tint = 0 },
	{ x = -414.9, z = 39.8, w = 9.2, h = 6.4, d = 6.4, rot = 4.111, tint = 2 },
	{ x = 241.6, z = 377.9, w = 9.9, h = 4.4, d = 10.2, rot = 5.555, tint = 8 },
	{ x = 412.6, z = 23.1, w = 10.9, h = 2.3, d = 2.9, rot = 6.022, tint = 6 },
	{ x = -192.3, z = -1478.0, w = 4.0, h = 3.6, d = 10.8, rot = 4.335, tint = 8 },
	{ x = 337.3, z = -843.1, w = 4.1, h = 3.4, d = 8.4, rot = 6.246, tint = 3 },
	{ x = -557.9, z = -621.7, w = 5.0, h = 3.8, d = 11.9, rot = 3.685, tint = 3 },
	{ x = -178.7, z = -1373.1, w = 5.1, h = 3.1, d = 4.0, rot = 3.411, tint = 1 },
	{ x = 62.4, z = -59.7, w = 4.7, h = 5.9, d = 5.3, rot = 0.648, tint = 6 },
	{ x = -175.5, z = 159.8, w = 6.7, h = 6.5, d = 9.8, rot = 5.265, tint = 6 },
	{ x = 563.2, z = 706.8, w = 10.3, h = 6.9, d = 8.5, rot = 3.73, tint = 1 },
	{ x = -883.7, z = 987.0, w = 3.1, h = 2.4, d = 6.7, rot = 3.495, tint = 6 },
	{ x = -242.6, z = 152.3, w = 8.6, h = 3.3, d = 11.2, rot = 2.727, tint = 0 },
	{ x = -883.4, z = 437.2, w = 8.9, h = 4.7, d = 8.2, rot = 0.431, tint = 1 },
	{ x = 159.1, z = 610.9, w = 9.1, h = 4.8, d = 2.9, rot = 3.14, tint = 6 },
	{ x = 1164.8, z = 129.8, w = 5.1, h = 1.5, d = 4.2, rot = 2.674, tint = 9 },
	{ x = -1444.1, z = 210.3, w = 9.1, h = 1.7, d = 3.8, rot = 1.477, tint = 5 },
	{ x = 601.5, z = -314.1, w = 2.6, h = 1.1, d = 10.8, rot = 6.177, tint = 4 },
	{ x = 227.6, z = -723.8, w = 2.7, h = 1.2, d = 6.5, rot = 4.193, tint = 2 },
	{ x = 764.5, z = 1270.2, w = 7.9, h = 4.7, d = 8.6, rot = 2.957, tint = 6 },
	{ x = 102.7, z = -352.3, w = 9.9, h = 2.2, d = 6.7, rot = 3.796, tint = 4 },
	{ x = 428.8, z = -923.6, w = 3.0, h = 4.8, d = 6.4, rot = 0.709, tint = 7 },
	{ x = 80.9, z = 61.9, w = 8.1, h = 4.6, d = 10.5, rot = 4.653, tint = 5 },
	{ x = 148.0, z = -531.5, w = 10.5, h = 1.6, d = 6.6, rot = 4.593, tint = 5 },
	{ x = -121.6, z = -786.4, w = 11.1, h = 2.2, d = 5.7, rot = 0.273, tint = 6 },
	{ x = 1003.1, z = -936.7, w = 7.8, h = 6.8, d = 9.4, rot = 2.404, tint = 8 },
	{ x = 714.9, z = -245.8, w = 6.0, h = 2.3, d = 5.4, rot = 0.96, tint = 3 },
	{ x = 1370.1, z = -422.6, w = 3.3, h = 1.7, d = 3.2, rot = 3.598, tint = 6 },
	{ x = 46.7, z = -79.2, w = 8.2, h = 4.2, d = 6.1, rot = 1.097, tint = 0 },
	{ x = -682.8, z = 307.9, w = 3.1, h = 5.2, d = 7.0, rot = 0.572, tint = 1 },
	{ x = -22.4, z = -104.4, w = 11.2, h = 6.7, d = 8.8, rot = 5.706, tint = 3 },
	{ x = -550.6, z = 122.9, w = 6.6, h = 4.6, d = 7.8, rot = 3.677, tint = 0 },
	{ x = 801.4, z = -1224.3, w = 3.7, h = 6.6, d = 11.1, rot = 0.518, tint = 6 },
	{ x = 254.8, z = -282.6, w = 3.0, h = 1.8, d = 7.6, rot = 3.022, tint = 7 },
	{ x = 520.6, z = 763.0, w = 7.4, h = 4.5, d = 9.2, rot = 2.232, tint = 1 },
	{ x = 1021.6, z = -466.3, w = 7.5, h = 1.8, d = 2.8, rot = 5.361, tint = 0 },
	{ x = 260.3, z = 68.7, w = 10.9, h = 3.0, d = 11.0, rot = 5.561, tint = 7 },
	{ x = -274.9, z = -353.2, w = 7.9, h = 6.8, d = 11.1, rot = 6.207, tint = 5 },
	{ x = -46.1, z = 165.1, w = 5.6, h = 6.1, d = 8.9, rot = 5.696, tint = 1 },
	{ x = 21.6, z = -180.9, w = 10.4, h = 6.3, d = 7.1, rot = 1.711, tint = 7 },
	{ x = -478.4, z = 401.0, w = 9.6, h = 6.8, d = 11.9, rot = 3.359, tint = 0 },
	{ x = 1168.3, z = -364.2, w = 8.3, h = 6.1, d = 11.9, rot = 3.178, tint = 2 },
	{ x = 899.9, z = -240.5, w = 7.1, h = 4.4, d = 11.8, rot = 4.979, tint = 4 },
	{ x = -30.3, z = 91.8, w = 7.0, h = 2.0, d = 4.3, rot = 1.22, tint = 1 },
	{ x = 614.2, z = 816.7, w = 7.3, h = 2.5, d = 3.2, rot = 3.207, tint = 8 },
	{ x = -217.3, z = 205.1, w = 11.0, h = 6.9, d = 8.1, rot = 1.124, tint = 7 },
	{ x = 467.1, z = 58.2, w = 3.4, h = 6.5, d = 2.4, rot = 5.958, tint = 8 },
	{ x = -353.7, z = -694.0, w = 9.6, h = 1.2, d = 11.3, rot = 3.652, tint = 1 },
	{ x = -1121.2, z = -851.3, w = 3.4, h = 6.5, d = 3.9, rot = 4.749, tint = 6 },
	{ x = 304.0, z = 369.3, w = 2.6, h = 4.4, d = 12.0, rot = 1.935, tint = 8 },
	{ x = -763.3, z = -818.7, w = 6.7, h = 4.0, d = 5.7, rot = 2.442, tint = 4 },
	{ x = 595.8, z = -47.9, w = 2.8, h = 2.3, d = 6.1, rot = 3.435, tint = 7 },
	{ x = -83.3, z = 289.5, w = 4.3, h = 3.6, d = 8.7, rot = 2.89, tint = 9 },
	{ x = 168.3, z = -51.0, w = 6.8, h = 7.0, d = 8.7, rot = 2.99, tint = 8 },
	{ x = -239.5, z = 995.2, w = 5.1, h = 5.3, d = 3.3, rot = 1.197, tint = 2 },
	{ x = -346.0, z = 1022.7, w = 7.4, h = 4.5, d = 9.1, rot = 5.947, tint = 5 },
	{ x = -825.4, z = -979.2, w = 4.9, h = 6.9, d = 4.6, rot = 1.598, tint = 1 },
	{ x = -116.6, z = -63.3, w = 8.3, h = 1.7, d = 6.8, rot = 2.09, tint = 1 },
	{ x = 244.9, z = -507.5, w = 4.2, h = 1.8, d = 2.8, rot = 0.289, tint = 2 },
	{ x = 171.6, z = 467.5, w = 2.2, h = 4.4, d = 2.8, rot = 4.078, tint = 4 },
	{ x = -967.4, z = -17.8, w = 6.2, h = 1.2, d = 3.4, rot = 4.688, tint = 1 },
	{ x = 263.1, z = -336.5, w = 4.5, h = 3.6, d = 6.6, rot = 5.895, tint = 5 },
	{ x = -41.1, z = -113.4, w = 3.1, h = 3.2, d = 2.1, rot = 0.717, tint = 5 },
	{ x = 544.2, z = -17.0, w = 5.2, h = 1.0, d = 9.7, rot = 0.687, tint = 1 },
	{ x = -32.7, z = -190.0, w = 7.8, h = 6.7, d = 10.1, rot = 4.147, tint = 5 },
	{ x = 293.1, z = 300.6, w = 7.9, h = 4.9, d = 5.5, rot = 2.1, tint = 6 },
	{ x = 536.5, z = 522.3, w = 12.0, h = 5.6, d = 9.0, rot = 6.26, tint = 7 },
	{ x = 1396.3, z = -161.5, w = 10.1, h = 6.7, d = 6.8, rot = 1.212, tint = 1 },
	{ x = 449.1, z = -312.7, w = 8.9, h = 3.1, d = 7.2, rot = 6.098, tint = 4 },
	{ x = 277.4, z = 12.8, w = 7.0, h = 4.5, d = 7.4, rot = 1.669, tint = 0 },
	{ x = 11.2, z = -60.1, w = 5.0, h = 5.8, d = 3.3, rot = 0.076, tint = 3 },
	{ x = 36.5, z = 401.2, w = 7.7, h = 3.5, d = 10.5, rot = 3.822, tint = 4 },
	{ x = -88.6, z = 309.0, w = 9.3, h = 2.9, d = 5.2, rot = 0.891, tint = 5 },
	{ x = 200.9, z = -45.4, w = 9.4, h = 4.6, d = 2.9, rot = 4.282, tint = 9 },
	{ x = -64.4, z = 23.2, w = 10.4, h = 2.6, d = 9.8, rot = 2.934, tint = 3 },
	{ x = 199.7, z = -521.6, w = 10.7, h = 6.1, d = 6.5, rot = 3.193, tint = 0 },
	{ x = -74.7, z = 128.8, w = 10.6, h = 4.0, d = 9.8, rot = 0.05, tint = 5 },
	{ x = -318.0, z = -115.9, w = 2.9, h = 4.8, d = 9.0, rot = 2.521, tint = 3 },
	{ x = 79.2, z = 223.5, w = 10.6, h = 4.5, d = 7.6, rot = 0.764, tint = 8 },
	{ x = -975.6, z = -832.5, w = 5.5, h = 1.6, d = 10.9, rot = 6.004, tint = 3 },
	{ x = -180.5, z = 135.4, w = 7.9, h = 6.4, d = 9.6, rot = 3.275, tint = 1 },
	{ x = -380.3, z = -581.2, w = 7.0, h = 7.0, d = 8.5, rot = 0.25, tint = 8 },
	{ x = 173.4, z = -624.9, w = 10.3, h = 6.6, d = 6.2, rot = 1.413, tint = 3 },
	{ x = -1152.4, z = -548.8, w = 2.2, h = 3.8, d = 6.4, rot = 5.431, tint = 5 },
	{ x = -453.1, z = -158.4, w = 5.1, h = 5.2, d = 9.6, rot = 4.601, tint = 8 },
	{ x = -268.8, z = -1101.2, w = 8.6, h = 3.3, d = 3.3, rot = 4.461, tint = 5 },
	{ x = -365.7, z = -560.1, w = 3.1, h = 5.7, d = 10.4, rot = 4.223, tint = 6 },
	{ x = -401.0, z = 155.3, w = 6.1, h = 3.0, d = 9.0, rot = 3.431, tint = 5 },
	{ x = 42.1, z = 333.2, w = 10.1, h = 6.8, d = 5.9, rot = 4.686, tint = 0 },
	{ x = 439.0, z = -898.3, w = 7.2, h = 6.0, d = 2.1, rot = 5.795, tint = 1 },
	{ x = 61.7, z = -50.9, w = 11.1, h = 4.2, d = 9.8, rot = 5.608, tint = 6 },
	{ x = -297.3, z = 437.2, w = 4.0, h = 1.5, d = 10.2, rot = 2.271, tint = 0 },
	{ x = -256.4, z = -867.5, w = 3.5, h = 1.6, d = 4.7, rot = 5.097, tint = 6 },
	{ x = 899.7, z = 570.3, w = 3.2, h = 1.9, d = 4.1, rot = 1.625, tint = 0 },
	{ x = 733.3, z = 274.3, w = 4.2, h = 4.5, d = 10.5, rot = 1.708, tint = 3 },
	{ x = 199.4, z = 38.6, w = 6.5, h = 5.9, d = 9.3, rot = 3.979, tint = 9 },
	{ x = -405.8, z = 612.4, w = 2.9, h = 3.6, d = 11.3, rot = 3.105, tint = 1 },
	{ x = 1119.2, z = 540.6, w = 6.3, h = 4.3, d = 3.6, rot = 0.997, tint = 8 },
	{ x = -254.9, z = 150.9, w = 8.7, h = 5.0, d = 7.4, rot = 5.46, tint = 2 },
	{ x = 125.4, z = -285.7, w = 9.0, h = 6.2, d = 5.8, rot = 3.064, tint = 5 },
	{ x = -157.2, z = 376.9, w = 7.8, h = 5.1, d = 2.9, rot = 3.447, tint = 9 },
	{ x = -1355.1, z = -79.2, w = 2.2, h = 4.5, d = 9.6, rot = 2.647, tint = 8 },
	{ x = -82.2, z = -49.6, w = 9.2, h = 3.9, d = 6.2, rot = 0.801, tint = 9 },
	{ x = 83.5, z = 97.0, w = 4.4, h = 6.1, d = 8.4, rot = 3.369, tint = 9 },
	{ x = 347.9, z = -852.2, w = 9.4, h = 3.8, d = 10.7, rot = 4.066, tint = 9 },
	{ x = 366.1, z = -120.6, w = 2.0, h = 2.6, d = 7.4, rot = 3.077, tint = 5 },
	{ x = 26.4, z = -700.7, w = 7.0, h = 3.5, d = 7.9, rot = 0.782, tint = 2 },
	{ x = -55.3, z = 163.1, w = 2.4, h = 2.7, d = 2.3, rot = 3.695, tint = 2 },
	{ x = 198.9, z = -27.9, w = 8.6, h = 5.2, d = 11.0, rot = 5.843, tint = 7 },
	{ x = 156.4, z = -84.7, w = 6.4, h = 3.5, d = 3.7, rot = 1.169, tint = 3 },
	{ x = -126.7, z = 43.2, w = 6.0, h = 3.2, d = 9.1, rot = 2.32, tint = 6 },
	{ x = 626.1, z = 106.8, w = 7.9, h = 1.0, d = 5.3, rot = 1.243, tint = 9 },
	{ x = -313.3, z = -1295.0, w = 8.0, h = 3.2, d = 6.7, rot = 2.611, tint = 7 },
	{ x = -705.4, z = -597.0, w = 10.7, h = 2.6, d = 5.0, rot = 0.503, tint = 7 },
	{ x = -718.1, z = -740.0, w = 9.6, h = 2.8, d = 4.7, rot = 2.065, tint = 1 },
	{ x = -824.5, z = 343.3, w = 3.7, h = 4.5, d = 2.0, rot = 2.419, tint = 5 },
	{ x = 479.5, z = -878.5, w = 3.9, h = 4.7, d = 9.9, rot = 3.364, tint = 3 },
	{ x = -537.5, z = -750.7, w = 5.2, h = 3.1, d = 2.4, rot = 2.73, tint = 5 },
	{ x = -203.1, z = -610.0, w = 11.2, h = 4.4, d = 3.6, rot = 1.51, tint = 5 },
	{ x = 253.1, z = -376.7, w = 10.9, h = 2.3, d = 5.7, rot = 3.056, tint = 0 },
	{ x = -706.1, z = -73.3, w = 2.3, h = 4.1, d = 6.9, rot = 3.773, tint = 8 },
	{ x = 134.1, z = -463.5, w = 10.9, h = 2.9, d = 2.7, rot = 0.733, tint = 9 },
	{ x = 453.0, z = -701.2, w = 11.0, h = 5.8, d = 11.5, rot = 0.411, tint = 6 },
	{ x = 358.0, z = 749.1, w = 4.2, h = 2.8, d = 5.4, rot = 2.559, tint = 1 },
	{ x = 800.1, z = 234.4, w = 2.5, h = 3.5, d = 2.9, rot = 3.079, tint = 7 },
	{ x = 597.9, z = 318.9, w = 5.4, h = 3.2, d = 3.7, rot = 1.263, tint = 8 },
	{ x = -69.1, z = 1206.2, w = 6.5, h = 2.0, d = 6.1, rot = 0.032, tint = 0 },
	{ x = -82.8, z = 361.2, w = 7.7, h = 4.8, d = 4.3, rot = 2.721, tint = 7 },
	{ x = 203.8, z = -1325.3, w = 6.3, h = 3.2, d = 6.0, rot = 2.638, tint = 4 },
	{ x = -832.8, z = 149.5, w = 3.1, h = 4.6, d = 7.2, rot = 3.359, tint = 4 },
	{ x = 509.4, z = 400.3, w = 9.1, h = 3.6, d = 7.3, rot = 0.111, tint = 0 },
	{ x = -642.1, z = -231.8, w = 2.9, h = 3.8, d = 11.0, rot = 3.005, tint = 1 },
	{ x = -485.6, z = 1190.9, w = 7.9, h = 3.7, d = 10.9, rot = 3.031, tint = 0 },
	{ x = 188.5, z = -132.1, w = 2.2, h = 6.6, d = 4.7, rot = 4.391, tint = 5 },
	{ x = 806.5, z = 34.7, w = 3.3, h = 5.2, d = 5.1, rot = 5.372, tint = 7 },
	{ x = -0.4, z = -294.8, w = 9.8, h = 4.5, d = 6.0, rot = 4.686, tint = 5 },
	{ x = 329.1, z = -23.1, w = 7.4, h = 3.2, d = 5.2, rot = 2.243, tint = 1 },
	{ x = 356.3, z = 1351.3, w = 9.6, h = 6.3, d = 11.5, rot = 2.333, tint = 7 },
	{ x = -695.5, z = 615.7, w = 8.7, h = 2.9, d = 5.7, rot = 0.108, tint = 2 },
	{ x = 826.6, z = -631.3, w = 7.6, h = 5.8, d = 9.7, rot = 3.523, tint = 5 },
	{ x = 1353.6, z = 172.8, w = 5.2, h = 1.3, d = 2.7, rot = 0.901, tint = 1 },
	{ x = -771.2, z = 50.7, w = 4.4, h = 3.2, d = 10.7, rot = 4.585, tint = 1 },
	{ x = -1117.9, z = 709.6, w = 7.8, h = 1.3, d = 5.3, rot = 3.63, tint = 0 },
	{ x = 269.1, z = -182.6, w = 7.3, h = 5.9, d = 10.6, rot = 0.986, tint = 5 },
	{ x = -566.3, z = -74.8, w = 10.6, h = 5.2, d = 10.8, rot = 5.119, tint = 9 },
	{ x = 425.3, z = 861.0, w = 11.2, h = 6.3, d = 3.9, rot = 0.822, tint = 8 },
	{ x = -1129.6, z = 744.3, w = 4.4, h = 1.4, d = 9.5, rot = 1.988, tint = 3 },
	{ x = 9.2, z = 139.1, w = 2.2, h = 4.3, d = 4.8, rot = 2.592, tint = 8 },
	{ x = -726.6, z = -596.5, w = 5.3, h = 4.0, d = 2.3, rot = 0.153, tint = 5 },
	{ x = -1178.9, z = 561.6, w = 4.3, h = 4.9, d = 5.6, rot = 0.136, tint = 1 },
	{ x = 148.1, z = 1008.6, w = 11.7, h = 3.1, d = 2.5, rot = 2.041, tint = 4 },
	{ x = 294.8, z = -332.3, w = 11.5, h = 5.2, d = 9.3, rot = 5.436, tint = 2 },
	{ x = 245.6, z = 192.2, w = 6.9, h = 4.7, d = 2.5, rot = 2.329, tint = 7 },
	{ x = 56.5, z = 163.9, w = 5.0, h = 5.5, d = 4.4, rot = 6.195, tint = 5 },
	{ x = -853.6, z = 85.3, w = 6.2, h = 5.7, d = 6.0, rot = 3.969, tint = 4 },
	{ x = 505.8, z = 321.4, w = 7.7, h = 1.3, d = 5.9, rot = 4.229, tint = 5 },
	{ x = 62.3, z = -205.4, w = 4.3, h = 4.7, d = 6.0, rot = 0.515, tint = 4 },
	{ x = -362.1, z = -246.3, w = 9.9, h = 6.7, d = 8.8, rot = 5.587, tint = 0 },
	{ x = -454.1, z = 715.9, w = 11.7, h = 6.0, d = 11.1, rot = 5.975, tint = 8 },
	{ x = 133.7, z = 1235.2, w = 6.2, h = 2.9, d = 6.5, rot = 5.575, tint = 3 },
	{ x = 163.7, z = -43.7, w = 4.3, h = 5.3, d = 11.0, rot = 5.898, tint = 8 },
	{ x = -1044.7, z = 686.8, w = 7.9, h = 5.9, d = 5.1, rot = 1.538, tint = 9 },
	{ x = -536.2, z = -1146.8, w = 10.3, h = 6.7, d = 6.2, rot = 5.763, tint = 3 },
	{ x = 1286.5, z = -262.4, w = 8.9, h = 2.3, d = 3.4, rot = 2.11, tint = 5 },
	{ x = 8.7, z = -556.0, w = 3.3, h = 1.5, d = 10.1, rot = 0.61, tint = 4 },
	{ x = 1140.2, z = 215.7, w = 8.1, h = 1.3, d = 6.2, rot = 5.621, tint = 1 },
	{ x = 901.1, z = -1147.6, w = 9.4, h = 4.6, d = 11.5, rot = 3.831, tint = 7 },
	{ x = 133.6, z = 2.5, w = 10.1, h = 6.0, d = 5.4, rot = 2.984, tint = 4 },
	{ x = 865.7, z = 700.1, w = 6.7, h = 3.8, d = 6.7, rot = 0.895, tint = 1 },
	{ x = 891.2, z = 387.3, w = 3.8, h = 1.6, d = 3.9, rot = 0.573, tint = 7 },
	{ x = 126.9, z = -248.2, w = 2.0, h = 2.5, d = 4.1, rot = 5.144, tint = 2 },
	{ x = -162.2, z = -676.4, w = 9.7, h = 4.7, d = 6.7, rot = 0.882, tint = 4 },
	{ x = 10.7, z = 95.7, w = 3.9, h = 3.3, d = 6.5, rot = 4.16, tint = 6 },
	{ x = 253.5, z = -511.0, w = 2.8, h = 3.9, d = 7.9, rot = 3.366, tint = 8 },
	{ x = -121.2, z = -360.5, w = 6.5, h = 1.4, d = 4.5, rot = 3.909, tint = 5 },
	{ x = -627.8, z = -252.5, w = 4.9, h = 1.4, d = 9.4, rot = 0.944, tint = 3 },
	{ x = -6.7, z = -800.6, w = 7.5, h = 6.1, d = 4.2, rot = 2.351, tint = 0 },
	{ x = 290.4, z = -950.2, w = 10.1, h = 3.5, d = 11.8, rot = 4.032, tint = 9 },
	{ x = 387.1, z = 24.4, w = 10.8, h = 4.9, d = 7.1, rot = 2.022, tint = 8 },
	{ x = 584.3, z = 468.6, w = 2.7, h = 3.6, d = 3.3, rot = 5.172, tint = 7 },
	{ x = -118.2, z = -695.3, w = 2.9, h = 2.6, d = 7.5, rot = 2.649, tint = 7 },
	{ x = -168.4, z = -553.4, w = 4.6, h = 3.2, d = 11.1, rot = 1.008, tint = 5 },
	{ x = 1243.0, z = -94.9, w = 11.6, h = 2.6, d = 2.1, rot = 2.453, tint = 9 },
	{ x = -347.1, z = 635.0, w = 8.3, h = 4.9, d = 8.6, rot = 4.603, tint = 6 },
	{ x = 124.1, z = 407.1, w = 4.7, h = 3.4, d = 4.2, rot = 5.971, tint = 0 },
	{ x = 87.0, z = 48.8, w = 7.0, h = 6.2, d = 6.2, rot = 1.542, tint = 1 },
	{ x = 68.9, z = -853.2, w = 6.3, h = 2.6, d = 8.3, rot = 0.119, tint = 3 },
	{ x = 144.8, z = -364.0, w = 11.6, h = 2.5, d = 10.2, rot = 4.972, tint = 1 },
	{ x = 355.0, z = -464.5, w = 10.3, h = 1.7, d = 10.6, rot = 5.981, tint = 6 },
	{ x = -68.6, z = 163.0, w = 7.8, h = 3.4, d = 4.6, rot = 4.39, tint = 1 },
	{ x = -643.8, z = 350.6, w = 8.2, h = 2.6, d = 6.5, rot = 3.102, tint = 8 },
	{ x = 725.1, z = -653.1, w = 5.1, h = 4.0, d = 5.4, rot = 2.768, tint = 3 },
	{ x = 278.7, z = -390.8, w = 2.4, h = 5.4, d = 10.1, rot = 6.148, tint = 9 },
	{ x = -797.0, z = -1013.5, w = 10.3, h = 3.4, d = 7.6, rot = 5.079, tint = 1 },
	{ x = 691.9, z = -233.3, w = 4.1, h = 5.3, d = 8.8, rot = 3.944, tint = 6 },
	{ x = -223.2, z = 651.1, w = 7.3, h = 3.4, d = 2.1, rot = 2.126, tint = 1 },
	{ x = 570.2, z = -912.3, w = 2.3, h = 4.8, d = 5.5, rot = 4.198, tint = 2 },
	{ x = 323.1, z = -98.2, w = 3.1, h = 4.1, d = 8.8, rot = 2.019, tint = 3 },
	{ x = -678.0, z = 775.9, w = 11.8, h = 1.5, d = 5.4, rot = 4.987, tint = 3 },
	{ x = -690.3, z = -1059.7, w = 5.7, h = 6.4, d = 2.0, rot = 3.184, tint = 1 },
	{ x = -943.3, z = 29.8, w = 9.8, h = 5.2, d = 5.5, rot = 4.782, tint = 5 },
	{ x = 401.1, z = 941.4, w = 11.9, h = 6.8, d = 8.3, rot = 4.39, tint = 4 },
	{ x = -1145.6, z = 784.7, w = 4.1, h = 1.8, d = 12.0, rot = 4.622, tint = 1 },
	{ x = 24.6, z = -466.7, w = 7.3, h = 1.2, d = 9.9, rot = 0.495, tint = 2 },
	{ x = -103.6, z = 16.4, w = 3.3, h = 2.6, d = 2.5, rot = 6.071, tint = 6 },
	{ x = 1315.8, z = 524.0, w = 3.1, h = 5.1, d = 7.2, rot = 1.626, tint = 7 },
	{ x = 1296.0, z = -505.9, w = 4.6, h = 2.9, d = 5.6, rot = 5.581, tint = 7 },
	{ x = 37.7, z = 90.4, w = 10.8, h = 1.6, d = 4.6, rot = 4.947, tint = 3 },
	{ x = -792.7, z = 351.7, w = 9.0, h = 1.4, d = 10.8, rot = 1.358, tint = 2 },
	{ x = 1317.1, z = -638.2, w = 5.3, h = 6.8, d = 11.3, rot = 3.982, tint = 0 },
	{ x = -851.9, z = -913.7, w = 8.1, h = 3.7, d = 3.1, rot = 3.78, tint = 7 },
	{ x = -1380.6, z = 334.3, w = 7.4, h = 1.5, d = 9.9, rot = 3.161, tint = 1 },
	{ x = -307.9, z = -469.6, w = 7.1, h = 5.4, d = 8.0, rot = 2.307, tint = 5 },
	{ x = -180.0, z = 744.4, w = 9.8, h = 3.5, d = 11.3, rot = 0.505, tint = 1 },
	{ x = 117.5, z = 301.4, w = 9.4, h = 5.2, d = 12.0, rot = 0.763, tint = 2 },
	{ x = 362.8, z = -439.9, w = 5.2, h = 2.0, d = 10.3, rot = 3.371, tint = 9 },
	{ x = -957.7, z = -748.5, w = 9.5, h = 5.0, d = 9.7, rot = 4.869, tint = 9 },
	{ x = 54.0, z = 795.0, w = 8.5, h = 5.2, d = 8.7, rot = 1.782, tint = 9 },
	{ x = 78.4, z = -38.8, w = 4.7, h = 2.5, d = 12.0, rot = 5.43, tint = 7 },
	{ x = 667.2, z = -528.8, w = 4.5, h = 6.0, d = 7.0, rot = 0.147, tint = 5 },
	{ x = 168.7, z = -509.7, w = 3.3, h = 2.3, d = 4.8, rot = 3.003, tint = 3 },
	{ x = -36.0, z = 121.1, w = 8.0, h = 2.3, d = 10.9, rot = 4.55, tint = 3 },
	{ x = -274.2, z = 184.3, w = 11.4, h = 4.9, d = 4.3, rot = 3.531, tint = 1 },
	{ x = -45.5, z = -136.3, w = 3.3, h = 5.9, d = 10.8, rot = 3.654, tint = 2 },
	{ x = 230.4, z = -40.8, w = 8.7, h = 5.3, d = 6.2, rot = 3.093, tint = 9 },
	{ x = -269.2, z = 1429.2, w = 11.5, h = 5.9, d = 5.7, rot = 2.986, tint = 6 },
	{ x = 147.4, z = -139.9, w = 9.2, h = 5.3, d = 2.2, rot = 4.364, tint = 4 },
	{ x = -590.0, z = -1285.0, w = 9.1, h = 1.2, d = 3.7, rot = 0.198, tint = 8 },
	{ x = -571.7, z = -632.0, w = 5.2, h = 1.1, d = 11.1, rot = 0.406, tint = 6 },
	{ x = 21.7, z = -881.0, w = 3.6, h = 6.0, d = 3.0, rot = 5.869, tint = 0 },
	{ x = -1261.6, z = -141.1, w = 8.3, h = 1.7, d = 6.2, rot = 0.98, tint = 9 },
	{ x = -322.0, z = -367.5, w = 5.9, h = 3.6, d = 9.1, rot = 3.178, tint = 1 },
	{ x = 554.3, z = 1127.8, w = 4.6, h = 6.5, d = 7.6, rot = 3.616, tint = 3 },
	{ x = 300.3, z = 846.8, w = 7.9, h = 3.8, d = 4.4, rot = 2.323, tint = 8 },
	{ x = 237.0, z = -297.5, w = 4.4, h = 5.3, d = 10.8, rot = 1.716, tint = 1 },
	{ x = -1115.8, z = -356.7, w = 3.8, h = 1.4, d = 5.8, rot = 5.574, tint = 9 },
	{ x = 273.1, z = 451.8, w = 3.3, h = 5.7, d = 6.6, rot = 5.398, tint = 8 },
	{ x = -545.4, z = -791.4, w = 6.2, h = 1.7, d = 7.3, rot = 2.984, tint = 0 },
	{ x = -66.5, z = -971.5, w = 11.2, h = 5.0, d = 2.7, rot = 4.586, tint = 7 },
	{ x = -4.3, z = -86.9, w = 11.5, h = 1.1, d = 11.7, rot = 3.51, tint = 8 },
	{ x = 332.8, z = -174.2, w = 11.7, h = 3.0, d = 3.3, rot = 0.159, tint = 1 },
	{ x = 82.1, z = 105.6, w = 11.2, h = 6.9, d = 8.2, rot = 5.469, tint = 9 },
	{ x = 649.7, z = 201.7, w = 2.2, h = 6.5, d = 3.8, rot = 0.809, tint = 1 },
	{ x = 260.0, z = 210.7, w = 3.0, h = 4.5, d = 7.6, rot = 0.47, tint = 1 },
	{ x = 947.0, z = 122.8, w = 2.6, h = 6.9, d = 8.6, rot = 1.334, tint = 4 },
	{ x = -91.9, z = 166.6, w = 4.5, h = 2.3, d = 9.1, rot = 5.318, tint = 4 },
	{ x = -100.3, z = -204.9, w = 2.7, h = 4.8, d = 11.5, rot = 4.431, tint = 8 },
	{ x = -582.4, z = 368.1, w = 5.2, h = 6.2, d = 9.0, rot = 2.16, tint = 9 },
	{ x = 108.5, z = 177.1, w = 8.6, h = 4.0, d = 6.8, rot = 2.164, tint = 1 },
	{ x = -515.2, z = 576.7, w = 9.7, h = 3.1, d = 3.0, rot = 2.318, tint = 1 },
	{ x = 347.0, z = 72.5, w = 7.8, h = 5.7, d = 4.2, rot = 1.021, tint = 5 },
	{ x = -307.7, z = 48.6, w = 11.6, h = 5.6, d = 6.3, rot = 1.605, tint = 2 },
	{ x = 949.6, z = -212.5, w = 7.7, h = 5.6, d = 11.2, rot = 0.819, tint = 9 },
	{ x = 186.4, z = -508.1, w = 11.1, h = 2.6, d = 5.5, rot = 4.557, tint = 2 },
	{ x = -375.8, z = -1117.6, w = 9.6, h = 6.5, d = 6.7, rot = 1.338, tint = 3 },
	{ x = 465.5, z = 1288.2, w = 9.5, h = 6.5, d = 11.7, rot = 1.426, tint = 1 },
	{ x = -378.3, z = -196.2, w = 2.6, h = 1.9, d = 2.4, rot = 0.468, tint = 2 },
	{ x = 552.8, z = 633.1, w = 6.6, h = 4.7, d = 10.4, rot = 1.556, tint = 4 },
	{ x = -795.5, z = -35.3, w = 4.8, h = 3.7, d = 2.3, rot = 4.431, tint = 9 },
	{ x = -1077.8, z = -423.5, w = 2.4, h = 1.9, d = 11.9, rot = 5.886, tint = 0 },
	{ x = -130.5, z = 197.8, w = 4.2, h = 5.1, d = 9.7, rot = 5.212, tint = 5 },
	{ x = -84.0, z = -67.9, w = 9.2, h = 6.7, d = 11.4, rot = 0.787, tint = 2 },
	{ x = 945.3, z = -211.6, w = 8.0, h = 6.5, d = 6.3, rot = 2.965, tint = 7 },
	{ x = 511.1, z = -198.9, w = 3.1, h = 4.1, d = 8.9, rot = 2.5, tint = 1 },
	{ x = -441.7, z = -1208.7, w = 8.1, h = 5.2, d = 10.4, rot = 5.487, tint = 5 },
	{ x = 802.8, z = -831.9, w = 6.2, h = 5.4, d = 5.1, rot = 5.565, tint = 2 },
	{ x = -669.4, z = -1128.5, w = 9.0, h = 6.9, d = 11.8, rot = 3.072, tint = 0 },
	{ x = 436.6, z = 510.2, w = 3.1, h = 3.8, d = 9.7, rot = 2.614, tint = 5 },
	{ x = 10.1, z = 934.6, w = 7.5, h = 1.6, d = 9.8, rot = 2.355, tint = 2 },
	{ x = -518.4, z = -957.0, w = 9.9, h = 2.0, d = 4.9, rot = 1.525, tint = 3 },
	{ x = 115.4, z = 223.5, w = 11.8, h = 3.6, d = 9.0, rot = 4.429, tint = 0 },
	{ x = -952.0, z = 703.8, w = 7.1, h = 4.9, d = 6.7, rot = 5.22, tint = 5 },
	{ x = 354.8, z = 532.4, w = 10.0, h = 4.7, d = 5.5, rot = 1.735, tint = 1 },
	{ x = 516.1, z = 40.9, w = 9.8, h = 2.6, d = 5.2, rot = 0.41, tint = 1 },
	{ x = -773.6, z = 192.3, w = 5.1, h = 6.9, d = 9.1, rot = 0.447, tint = 8 },
	{ x = -313.8, z = 906.5, w = 7.6, h = 5.1, d = 7.6, rot = 1.491, tint = 3 },
	{ x = 581.3, z = -358.2, w = 7.4, h = 3.7, d = 11.0, rot = 3.795, tint = 5 },
	{ x = -864.1, z = -923.1, w = 9.8, h = 4.3, d = 5.4, rot = 4.58, tint = 4 },
	{ x = -197.7, z = -39.1, w = 5.7, h = 6.3, d = 5.6, rot = 0.237, tint = 3 },
	{ x = 1422.2, z = 351.1, w = 11.7, h = 5.3, d = 11.5, rot = 3.187, tint = 5 },
	{ x = -15.7, z = 1192.5, w = 9.8, h = 6.5, d = 2.4, rot = 0.002, tint = 2 },
	{ x = -304.2, z = -1467.7, w = 11.3, h = 6.4, d = 10.9, rot = 1.099, tint = 8 },
	{ x = 353.8, z = 551.1, w = 9.0, h = 5.7, d = 9.3, rot = 5.501, tint = 7 },
	{ x = -1375.6, z = 475.2, w = 8.5, h = 3.4, d = 8.5, rot = 3.313, tint = 9 },
	{ x = -1001.2, z = 895.3, w = 5.2, h = 3.6, d = 11.6, rot = 0.27, tint = 0 },
	{ x = -502.5, z = -1109.1, w = 5.8, h = 2.4, d = 10.2, rot = 5.419, tint = 9 },
	{ x = 1006.4, z = -449.7, w = 7.7, h = 1.8, d = 3.7, rot = 5.306, tint = 2 },
	{ x = 125.2, z = 870.9, w = 5.8, h = 5.0, d = 5.9, rot = 4.011, tint = 6 },
	{ x = -717.2, z = -308.7, w = 5.2, h = 5.7, d = 10.6, rot = 2.002, tint = 3 },
	{ x = -112.9, z = 223.7, w = 2.6, h = 3.4, d = 4.1, rot = 5.134, tint = 9 },
	{ x = -1458.4, z = 25.7, w = 9.3, h = 4.7, d = 10.3, rot = 2.488, tint = 9 },
	{ x = 491.0, z = -713.7, w = 9.4, h = 4.4, d = 10.1, rot = 5.504, tint = 0 },
	{ x = 972.5, z = 80.9, w = 3.0, h = 4.4, d = 11.8, rot = 4.563, tint = 2 },
	{ x = 28.3, z = -210.2, w = 4.4, h = 6.7, d = 5.5, rot = 5.766, tint = 6 },
	{ x = -743.3, z = 687.8, w = 3.1, h = 2.0, d = 11.6, rot = 5.474, tint = 4 },
	{ x = 780.2, z = 1163.2, w = 7.3, h = 2.8, d = 4.9, rot = 4.835, tint = 5 },
	{ x = -101.8, z = 166.4, w = 10.9, h = 2.8, d = 8.7, rot = 0.174, tint = 4 },
	{ x = 1060.5, z = 296.9, w = 5.8, h = 6.9, d = 9.4, rot = 5.314, tint = 4 },
	{ x = -1089.5, z = -841.0, w = 4.3, h = 3.0, d = 3.3, rot = 4.337, tint = 7 },
	{ x = -1457.8, z = 187.0, w = 4.6, h = 4.1, d = 6.0, rot = 0.698, tint = 2 },
	{ x = 122.7, z = 209.5, w = 3.7, h = 4.0, d = 6.0, rot = 0.403, tint = 8 },
	{ x = 323.0, z = -750.2, w = 10.3, h = 4.4, d = 6.5, rot = 2.915, tint = 5 },
	{ x = 755.4, z = -609.9, w = 8.4, h = 2.7, d = 10.3, rot = 5.4, tint = 6 },
	{ x = 724.4, z = 843.1, w = 2.4, h = 3.9, d = 12.0, rot = 5.292, tint = 8 },
	{ x = 153.5, z = 288.5, w = 6.7, h = 5.2, d = 2.8, rot = 1.237, tint = 1 },
	{ x = 358.0, z = -955.1, w = 4.8, h = 6.0, d = 11.9, rot = 3.941, tint = 0 },
	{ x = 40.8, z = 575.6, w = 6.8, h = 2.8, d = 7.3, rot = 2.257, tint = 2 },
	{ x = -398.8, z = 151.3, w = 3.5, h = 3.5, d = 6.1, rot = 5.735, tint = 0 },
	{ x = -80.9, z = -255.6, w = 9.3, h = 6.5, d = 8.0, rot = 4.998, tint = 0 },
	{ x = 28.4, z = -957.4, w = 8.1, h = 5.5, d = 9.0, rot = 4.412, tint = 1 },
	{ x = -920.7, z = -712.2, w = 11.0, h = 3.8, d = 10.5, rot = 5.421, tint = 1 },
	{ x = -316.7, z = -238.4, w = 3.5, h = 1.9, d = 3.2, rot = 2.292, tint = 7 },
	{ x = -1348.1, z = 121.1, w = 10.3, h = 6.9, d = 2.9, rot = 1.716, tint = 3 },
	{ x = -610.4, z = -44.9, w = 8.5, h = 4.4, d = 6.0, rot = 4.902, tint = 8 },
	{ x = 464.0, z = -974.0, w = 5.5, h = 6.3, d = 2.8, rot = 0.452, tint = 7 },
	{ x = 148.5, z = 33.2, w = 10.5, h = 4.3, d = 6.2, rot = 6.04, tint = 1 },
	{ x = -980.9, z = 216.9, w = 9.7, h = 1.0, d = 9.0, rot = 4.686, tint = 7 },
	{ x = -178.7, z = -267.2, w = 3.7, h = 2.2, d = 4.2, rot = 2.046, tint = 8 },
	{ x = 507.4, z = 866.4, w = 7.5, h = 5.0, d = 3.6, rot = 4.504, tint = 4 },
	{ x = -198.8, z = -111.3, w = 6.4, h = 2.9, d = 3.5, rot = 5.316, tint = 4 },
	{ x = 780.4, z = -702.9, w = 8.7, h = 6.6, d = 5.6, rot = 2.268, tint = 9 },
	{ x = -1219.8, z = 171.4, w = 2.2, h = 6.4, d = 9.6, rot = 5.093, tint = 7 },
	{ x = -575.4, z = -662.2, w = 6.8, h = 1.7, d = 3.4, rot = 4.578, tint = 7 },
	{ x = 339.5, z = 1213.5, w = 11.4, h = 3.6, d = 8.5, rot = 6.197, tint = 9 },
	{ x = 437.6, z = -662.7, w = 11.8, h = 3.9, d = 5.9, rot = 0.887, tint = 7 },
	{ x = -403.8, z = 24.9, w = 10.7, h = 3.1, d = 7.0, rot = 6.201, tint = 5 },
	{ x = 93.0, z = 655.9, w = 10.2, h = 3.9, d = 5.6, rot = 3.924, tint = 0 },
	{ x = -897.2, z = -816.6, w = 5.5, h = 4.9, d = 10.1, rot = 4.322, tint = 9 },
	{ x = 1491.7, z = -151.5, w = 9.9, h = 7.0, d = 8.6, rot = 5.632, tint = 6 },
	{ x = -983.6, z = -230.7, w = 10.9, h = 2.2, d = 8.6, rot = 1.764, tint = 9 },
	{ x = -503.1, z = 210.1, w = 8.2, h = 1.2, d = 9.4, rot = 0.399, tint = 1 },
	{ x = -149.3, z = 1050.4, w = 6.7, h = 4.7, d = 10.8, rot = 1.86, tint = 7 },
	{ x = -1180.7, z = 458.8, w = 4.2, h = 4.0, d = 6.7, rot = 2.063, tint = 5 },
	{ x = -895.2, z = -170.7, w = 9.2, h = 3.3, d = 3.8, rot = 6.227, tint = 5 },
	{ x = -43.7, z = 417.9, w = 10.3, h = 6.0, d = 9.1, rot = 2.052, tint = 9 },
	{ x = -265.8, z = 26.0, w = 5.8, h = 2.3, d = 8.4, rot = 1.036, tint = 2 },
	{ x = 478.7, z = -1102.5, w = 10.5, h = 4.8, d = 9.4, rot = 3.526, tint = 5 },
	{ x = 360.5, z = -11.6, w = 10.3, h = 4.0, d = 8.8, rot = 4.702, tint = 1 },
	{ x = -607.7, z = -964.2, w = 7.5, h = 5.9, d = 7.2, rot = 5.575, tint = 0 },
	{ x = -370.1, z = 441.0, w = 3.2, h = 6.9, d = 3.9, rot = 2.802, tint = 8 },
	{ x = 351.7, z = -488.9, w = 10.4, h = 5.2, d = 5.6, rot = 3.642, tint = 5 },
	{ x = 273.7, z = -1069.3, w = 3.3, h = 5.5, d = 11.8, rot = 4.024, tint = 5 },
	{ x = -73.7, z = 21.9, w = 7.1, h = 4.7, d = 7.5, rot = 3.151, tint = 1 },
	{ x = -172.1, z = -57.1, w = 8.3, h = 2.4, d = 11.2, rot = 1.202, tint = 4 },
	{ x = 665.8, z = 917.4, w = 5.9, h = 1.8, d = 4.8, rot = 1.622, tint = 1 },
	{ x = -331.6, z = -135.3, w = 5.6, h = 6.1, d = 7.8, rot = 3.581, tint = 0 },
	{ x = 582.4, z = 71.4, w = 6.6, h = 6.0, d = 8.8, rot = 2.543, tint = 5 },
	{ x = -964.3, z = -826.2, w = 2.2, h = 3.8, d = 7.6, rot = 6.102, tint = 7 },
	{ x = -1289.4, z = -312.0, w = 7.9, h = 3.8, d = 10.2, rot = 0.974, tint = 6 },
	{ x = -328.8, z = 931.8, w = 8.5, h = 5.3, d = 7.5, rot = 5.165, tint = 1 },
	{ x = -60.9, z = -175.9, w = 8.2, h = 4.5, d = 8.2, rot = 4.239, tint = 8 },
	{ x = 1011.0, z = 59.7, w = 10.0, h = 2.6, d = 3.1, rot = 5.937, tint = 9 },
	{ x = -421.7, z = -356.9, w = 10.4, h = 1.6, d = 8.9, rot = 4.813, tint = 5 },
	{ x = 1022.2, z = 103.6, w = 6.8, h = 6.0, d = 2.7, rot = 5.868, tint = 8 },
	{ x = -613.6, z = -422.9, w = 2.3, h = 3.0, d = 9.7, rot = 2.775, tint = 7 },
	{ x = -237.0, z = 1105.5, w = 6.6, h = 6.1, d = 5.1, rot = 0.241, tint = 0 },
	{ x = 461.5, z = -20.4, w = 8.7, h = 6.3, d = 7.5, rot = 3.498, tint = 7 },
}

W.BANK.slag = {
	{ x = 788.6, z = -326.2, w = 11.7, h = 1.3, d = 13.3, rot = 2.319, tint = 4 },
	{ x = -1121.6, z = 290.7, w = 14.7, h = 0.6, d = 15.0, rot = 0.763, tint = 4 },
	{ x = -124.1, z = -13.0, w = 7.9, h = 1.3, d = 8.5, rot = 3.544, tint = 6 },
	{ x = -1039.3, z = -719.3, w = 7.9, h = 1.6, d = 14.4, rot = 0.004, tint = 6 },
	{ x = -199.4, z = 963.1, w = 16.1, h = 2.3, d = 13.8, rot = 3.215, tint = 4 },
	{ x = -924.1, z = -907.6, w = 17.8, h = 2.0, d = 13.7, rot = 3.534, tint = 6 },
	{ x = -817.2, z = 1022.6, w = 10.5, h = 2.0, d = 9.4, rot = 2.464, tint = 1 },
	{ x = 227.6, z = -102.0, w = 14.8, h = 2.5, d = 15.2, rot = 3.826, tint = 3 },
	{ x = -800.2, z = -1236.5, w = 4.4, h = 2.8, d = 16.8, rot = 4.493, tint = 5 },
	{ x = 349.9, z = -1378.3, w = 12.1, h = 1.0, d = 16.9, rot = 5.574, tint = 8 },
	{ x = 379.5, z = 34.6, w = 13.8, h = 1.0, d = 11.0, rot = 1.985, tint = 2 },
	{ x = 134.9, z = 924.9, w = 3.5, h = 2.9, d = 10.4, rot = 4.049, tint = 3 },
	{ x = 644.0, z = 279.9, w = 5.5, h = 3.0, d = 15.3, rot = 0.327, tint = 1 },
	{ x = -689.3, z = 199.4, w = 3.5, h = 1.0, d = 14.6, rot = 1.951, tint = 8 },
	{ x = 738.2, z = 739.1, w = 3.1, h = 1.4, d = 5.9, rot = 3.684, tint = 2 },
	{ x = -202.2, z = -103.1, w = 15.7, h = 2.6, d = 15.6, rot = 5.42, tint = 6 },
	{ x = 281.8, z = 296.7, w = 11.8, h = 3.0, d = 9.8, rot = 1.958, tint = 4 },
	{ x = 637.5, z = 755.7, w = 16.1, h = 2.1, d = 10.0, rot = 4.158, tint = 0 },
	{ x = -493.7, z = 214.9, w = 8.2, h = 2.0, d = 3.9, rot = 2.768, tint = 9 },
	{ x = -828.8, z = 820.9, w = 5.4, h = 2.1, d = 7.2, rot = 5.407, tint = 5 },
	{ x = 966.4, z = -993.4, w = 13.8, h = 1.0, d = 17.1, rot = 5.48, tint = 2 },
	{ x = 1207.9, z = 393.6, w = 13.6, h = 2.4, d = 17.3, rot = 3.813, tint = 5 },
	{ x = -2.0, z = 483.9, w = 12.9, h = 1.1, d = 10.5, rot = 4.786, tint = 4 },
	{ x = 537.7, z = 439.3, w = 12.5, h = 0.7, d = 9.8, rot = 5.101, tint = 9 },
	{ x = 1264.1, z = -362.4, w = 3.3, h = 2.1, d = 14.9, rot = 4.828, tint = 0 },
	{ x = -562.2, z = 631.8, w = 7.0, h = 1.5, d = 9.4, rot = 6.249, tint = 0 },
	{ x = -702.3, z = 290.0, w = 12.6, h = 2.5, d = 12.1, rot = 0.56, tint = 4 },
	{ x = -413.6, z = 563.5, w = 14.7, h = 1.7, d = 15.4, rot = 6.204, tint = 7 },
	{ x = -46.5, z = -160.9, w = 5.8, h = 2.0, d = 5.9, rot = 1.347, tint = 3 },
	{ x = 430.3, z = 818.9, w = 7.9, h = 0.7, d = 4.1, rot = 2.829, tint = 8 },
	{ x = -606.8, z = -1002.3, w = 6.6, h = 1.0, d = 12.0, rot = 3.356, tint = 0 },
	{ x = -1169.9, z = -758.8, w = 13.1, h = 2.2, d = 9.9, rot = 2.997, tint = 7 },
	{ x = 730.3, z = 795.3, w = 8.0, h = 1.1, d = 6.3, rot = 5.843, tint = 4 },
	{ x = 820.9, z = -1078.5, w = 6.2, h = 2.8, d = 4.9, rot = 3.317, tint = 5 },
	{ x = 226.4, z = -316.0, w = 11.1, h = 1.4, d = 6.6, rot = 2.664, tint = 7 },
	{ x = 1242.1, z = -586.5, w = 12.5, h = 1.6, d = 14.9, rot = 1.527, tint = 0 },
	{ x = 416.2, z = -352.1, w = 10.4, h = 2.8, d = 3.0, rot = 4.701, tint = 7 },
	{ x = -282.9, z = 589.9, w = 11.9, h = 2.8, d = 14.9, rot = 4.746, tint = 7 },
	{ x = -817.2, z = -921.7, w = 3.5, h = 1.4, d = 17.4, rot = 0.446, tint = 6 },
	{ x = -1481.0, z = 217.2, w = 14.7, h = 0.9, d = 17.0, rot = 0.533, tint = 8 },
	{ x = 62.7, z = -269.3, w = 15.4, h = 1.4, d = 6.7, rot = 1.154, tint = 2 },
	{ x = 871.8, z = -722.7, w = 14.9, h = 2.0, d = 12.5, rot = 0.458, tint = 1 },
	{ x = -444.7, z = 271.8, w = 7.0, h = 1.4, d = 12.8, rot = 1.68, tint = 1 },
	{ x = 820.5, z = 371.3, w = 12.5, h = 1.6, d = 13.5, rot = 5.937, tint = 0 },
	{ x = 482.9, z = -634.4, w = 14.1, h = 2.5, d = 15.0, rot = 1.507, tint = 6 },
	{ x = 211.0, z = 51.0, w = 16.3, h = 2.1, d = 12.1, rot = 1.572, tint = 4 },
	{ x = -110.5, z = -309.1, w = 14.0, h = 1.8, d = 3.8, rot = 1.232, tint = 0 },
	{ x = 104.8, z = -910.0, w = 15.7, h = 1.0, d = 11.3, rot = 1.172, tint = 7 },
	{ x = 843.6, z = -19.6, w = 9.5, h = 2.7, d = 17.6, rot = 2.536, tint = 7 },
	{ x = -259.0, z = 1100.0, w = 13.8, h = 1.8, d = 9.7, rot = 4.334, tint = 5 },
	{ x = -227.5, z = 408.5, w = 9.3, h = 1.2, d = 4.7, rot = 3.491, tint = 8 },
	{ x = 20.7, z = 1046.4, w = 15.8, h = 0.6, d = 9.1, rot = 3.574, tint = 8 },
	{ x = -1347.2, z = 34.5, w = 14.2, h = 1.3, d = 15.7, rot = 1.505, tint = 9 },
	{ x = -180.3, z = 1387.4, w = 3.5, h = 2.7, d = 8.5, rot = 4.533, tint = 7 },
	{ x = -370.5, z = 702.7, w = 8.6, h = 2.1, d = 4.6, rot = 0.831, tint = 2 },
	{ x = 685.0, z = 389.5, w = 13.9, h = 2.3, d = 14.9, rot = 3.94, tint = 1 },
	{ x = -777.5, z = -406.2, w = 4.4, h = 1.6, d = 17.7, rot = 3.358, tint = 4 },
	{ x = -128.5, z = -248.4, w = 11.6, h = 1.6, d = 8.6, rot = 3.394, tint = 8 },
	{ x = -454.3, z = 498.3, w = 7.3, h = 3.0, d = 10.4, rot = 5.541, tint = 5 },
	{ x = -1394.0, z = -299.2, w = 4.7, h = 2.1, d = 7.2, rot = 6.271, tint = 5 },
	{ x = 126.0, z = 463.0, w = 5.6, h = 1.0, d = 6.0, rot = 0.658, tint = 6 },
	{ x = 308.4, z = -183.2, w = 10.8, h = 2.7, d = 6.9, rot = 3.724, tint = 4 },
	{ x = -189.3, z = -263.2, w = 15.9, h = 2.9, d = 11.2, rot = 3.495, tint = 1 },
	{ x = 954.6, z = -328.3, w = 11.9, h = 2.8, d = 12.4, rot = 4.927, tint = 1 },
	{ x = -348.4, z = -429.7, w = 12.1, h = 1.7, d = 5.0, rot = 6.25, tint = 2 },
	{ x = 390.6, z = -154.7, w = 12.0, h = 2.8, d = 18.0, rot = 4.485, tint = 7 },
	{ x = -203.7, z = -167.9, w = 8.3, h = 1.4, d = 14.2, rot = 4.166, tint = 3 },
	{ x = -809.5, z = 116.2, w = 12.0, h = 2.4, d = 17.9, rot = 3.55, tint = 1 },
	{ x = 1310.5, z = -367.2, w = 13.9, h = 1.7, d = 5.3, rot = 3.28, tint = 7 },
	{ x = -9.2, z = 295.1, w = 3.7, h = 2.7, d = 3.7, rot = 5.114, tint = 9 },
	{ x = 679.6, z = -1075.3, w = 3.0, h = 2.5, d = 10.3, rot = 3.894, tint = 6 },
	{ x = 1005.6, z = -449.3, w = 15.2, h = 0.7, d = 12.9, rot = 5.037, tint = 9 },
	{ x = -124.0, z = -95.0, w = 12.8, h = 2.5, d = 4.4, rot = 3.172, tint = 9 },
	{ x = -802.6, z = -1037.5, w = 8.0, h = 1.1, d = 10.9, rot = 2.015, tint = 1 },
	{ x = -268.1, z = 353.3, w = 14.6, h = 0.7, d = 16.9, rot = 4.694, tint = 3 },
	{ x = -913.1, z = -841.2, w = 16.4, h = 1.2, d = 11.9, rot = 3.27, tint = 0 },
	{ x = 49.7, z = 118.9, w = 3.8, h = 0.9, d = 8.6, rot = 5.62, tint = 6 },
	{ x = -913.5, z = -391.0, w = 3.3, h = 1.5, d = 9.9, rot = 3.693, tint = 0 },
	{ x = -360.0, z = 741.1, w = 12.4, h = 2.3, d = 7.3, rot = 1.737, tint = 5 },
	{ x = -307.6, z = -1260.4, w = 14.8, h = 2.1, d = 16.8, rot = 5.839, tint = 3 },
	{ x = -396.5, z = -757.2, w = 17.8, h = 2.7, d = 3.2, rot = 5.822, tint = 7 },
	{ x = -648.9, z = -736.3, w = 3.4, h = 2.9, d = 16.9, rot = 5.028, tint = 9 },
	{ x = -419.1, z = -82.1, w = 4.9, h = 2.9, d = 14.0, rot = 4.326, tint = 9 },
	{ x = -682.5, z = -959.3, w = 6.6, h = 0.9, d = 4.7, rot = 0.747, tint = 4 },
	{ x = 333.5, z = 1060.2, w = 7.3, h = 2.1, d = 6.3, rot = 1.503, tint = 2 },
	{ x = -45.5, z = 42.0, w = 6.2, h = 1.8, d = 7.9, rot = 0.571, tint = 0 },
	{ x = 524.4, z = -1126.6, w = 11.4, h = 1.2, d = 15.2, rot = 4.856, tint = 7 },
	{ x = -1314.6, z = 411.8, w = 3.6, h = 2.2, d = 6.2, rot = 4.067, tint = 2 },
	{ x = -404.9, z = -423.9, w = 15.3, h = 2.3, d = 12.4, rot = 3.746, tint = 3 },
	{ x = -993.4, z = 743.6, w = 10.0, h = 1.1, d = 6.6, rot = 4.876, tint = 0 },
	{ x = -426.5, z = -273.0, w = 4.5, h = 1.1, d = 8.7, rot = 4.471, tint = 3 },
	{ x = 1074.0, z = 228.9, w = 9.7, h = 1.2, d = 17.7, rot = 2.203, tint = 7 },
	{ x = -560.1, z = -139.1, w = 4.5, h = 0.9, d = 14.9, rot = 3.272, tint = 9 },
	{ x = 401.0, z = 183.9, w = 16.3, h = 1.1, d = 12.0, rot = 5.734, tint = 5 },
	{ x = -1064.1, z = -508.0, w = 13.5, h = 1.6, d = 9.3, rot = 4.026, tint = 1 },
	{ x = -253.4, z = -163.3, w = 5.0, h = 1.5, d = 8.8, rot = 5.214, tint = 3 },
	{ x = -1227.2, z = 132.5, w = 11.3, h = 1.8, d = 11.3, rot = 1.202, tint = 5 },
	{ x = -952.0, z = 1091.6, w = 17.5, h = 1.6, d = 17.8, rot = 3.587, tint = 2 },
	{ x = 328.2, z = 82.1, w = 4.4, h = 1.6, d = 16.0, rot = 1.996, tint = 9 },
	{ x = 856.5, z = 977.0, w = 13.2, h = 2.0, d = 14.4, rot = 1.053, tint = 5 },
	{ x = -435.0, z = -612.8, w = 14.8, h = 2.3, d = 8.4, rot = 1.364, tint = 6 },
	{ x = 199.4, z = 969.8, w = 3.6, h = 2.1, d = 16.5, rot = 1.817, tint = 8 },
	{ x = -3.7, z = 257.1, w = 3.8, h = 1.5, d = 8.7, rot = 0.777, tint = 3 },
	{ x = -715.5, z = 193.9, w = 8.0, h = 2.1, d = 4.3, rot = 2.903, tint = 7 },
	{ x = -983.5, z = 529.1, w = 9.1, h = 2.6, d = 17.7, rot = 5.0, tint = 2 },
	{ x = -157.5, z = 1450.2, w = 8.2, h = 2.4, d = 10.5, rot = 4.878, tint = 3 },
	{ x = 81.7, z = 1090.6, w = 8.7, h = 2.1, d = 13.4, rot = 6.279, tint = 3 },
	{ x = -469.8, z = 229.6, w = 5.9, h = 1.3, d = 11.2, rot = 3.714, tint = 3 },
	{ x = 401.7, z = 997.7, w = 6.6, h = 2.4, d = 7.1, rot = 3.679, tint = 5 },
	{ x = 723.7, z = 364.9, w = 6.6, h = 2.4, d = 10.0, rot = 5.681, tint = 5 },
	{ x = -79.3, z = 276.7, w = 13.4, h = 2.0, d = 6.3, rot = 1.112, tint = 3 },
	{ x = 263.9, z = -926.2, w = 16.2, h = 1.4, d = 11.7, rot = 2.637, tint = 0 },
	{ x = -952.0, z = -1157.2, w = 13.5, h = 2.5, d = 10.7, rot = 4.347, tint = 2 },
	{ x = -224.8, z = 128.9, w = 17.9, h = 0.8, d = 17.9, rot = 2.764, tint = 8 },
	{ x = -50.7, z = -637.7, w = 4.7, h = 1.0, d = 16.2, rot = 4.987, tint = 0 },
	{ x = -1348.5, z = 136.1, w = 8.7, h = 2.9, d = 12.7, rot = 5.07, tint = 5 },
	{ x = -164.2, z = 80.5, w = 7.5, h = 0.9, d = 9.6, rot = 3.083, tint = 1 },
	{ x = 650.1, z = -680.4, w = 10.2, h = 2.8, d = 5.2, rot = 2.527, tint = 7 },
	{ x = -28.5, z = 114.9, w = 16.8, h = 0.7, d = 12.2, rot = 3.198, tint = 0 },
	{ x = 120.2, z = -265.8, w = 10.9, h = 2.4, d = 6.0, rot = 0.483, tint = 3 },
	{ x = -1126.8, z = 936.8, w = 5.7, h = 0.9, d = 12.3, rot = 1.577, tint = 7 },
	{ x = -376.4, z = -192.3, w = 8.3, h = 1.2, d = 5.5, rot = 2.374, tint = 3 },
	{ x = -166.8, z = 139.5, w = 8.3, h = 2.8, d = 9.6, rot = 5.697, tint = 4 },
	{ x = -35.4, z = -125.0, w = 7.3, h = 2.1, d = 4.6, rot = 5.767, tint = 0 },
	{ x = -146.4, z = 242.5, w = 17.5, h = 1.6, d = 5.1, rot = 2.26, tint = 1 },
	{ x = -803.3, z = -71.2, w = 10.6, h = 0.7, d = 8.7, rot = 4.177, tint = 5 },
	{ x = -554.9, z = -67.1, w = 16.6, h = 1.5, d = 15.5, rot = 1.943, tint = 3 },
	{ x = 554.5, z = -409.6, w = 14.1, h = 2.4, d = 5.9, rot = 0.26, tint = 6 },
	{ x = -51.0, z = -207.2, w = 8.6, h = 1.9, d = 3.9, rot = 3.179, tint = 2 },
	{ x = -273.3, z = 253.4, w = 15.2, h = 1.7, d = 3.8, rot = 2.85, tint = 5 },
	{ x = 1077.8, z = -336.0, w = 8.5, h = 2.0, d = 9.1, rot = 1.785, tint = 2 },
	{ x = -220.0, z = 93.2, w = 9.9, h = 2.2, d = 10.8, rot = 4.108, tint = 8 },
	{ x = -118.1, z = 695.7, w = 17.5, h = 1.0, d = 9.2, rot = 1.225, tint = 8 },
	{ x = 629.4, z = 64.4, w = 12.7, h = 2.5, d = 13.7, rot = 1.703, tint = 8 },
	{ x = 472.7, z = -60.0, w = 4.4, h = 2.3, d = 11.7, rot = 0.791, tint = 2 },
	{ x = 322.6, z = 1074.1, w = 13.0, h = 1.2, d = 11.8, rot = 2.189, tint = 6 },
	{ x = 443.5, z = 569.3, w = 3.0, h = 2.1, d = 5.9, rot = 2.729, tint = 9 },
	{ x = 232.9, z = 296.6, w = 11.2, h = 2.3, d = 6.8, rot = 2.667, tint = 6 },
	{ x = 52.7, z = 1037.4, w = 14.4, h = 2.3, d = 17.4, rot = 4.346, tint = 5 },
	{ x = 386.4, z = -289.0, w = 11.9, h = 1.4, d = 16.3, rot = 1.682, tint = 3 },
	{ x = 442.9, z = -1188.8, w = 5.1, h = 1.8, d = 10.7, rot = 5.832, tint = 5 },
	{ x = 97.0, z = -70.6, w = 15.4, h = 2.3, d = 8.4, rot = 2.662, tint = 2 },
	{ x = 550.1, z = -221.1, w = 3.0, h = 0.6, d = 13.1, rot = 3.607, tint = 4 },
	{ x = -1200.1, z = 93.3, w = 16.6, h = 3.0, d = 6.9, rot = 1.802, tint = 2 },
	{ x = -524.9, z = -1219.7, w = 17.9, h = 1.7, d = 10.9, rot = 1.223, tint = 8 },
	{ x = -980.9, z = -516.2, w = 5.6, h = 1.4, d = 13.0, rot = 0.878, tint = 5 },
	{ x = 506.3, z = -73.5, w = 12.9, h = 2.9, d = 7.3, rot = 0.589, tint = 1 },
	{ x = 1136.7, z = -385.8, w = 14.6, h = 1.6, d = 8.2, rot = 5.528, tint = 8 },
	{ x = -278.2, z = -930.9, w = 17.9, h = 1.1, d = 8.6, rot = 5.495, tint = 0 },
	{ x = 253.5, z = -666.3, w = 10.0, h = 2.0, d = 4.7, rot = 1.478, tint = 3 },
	{ x = 47.2, z = 236.9, w = 17.0, h = 2.5, d = 8.0, rot = 3.893, tint = 9 },
	{ x = 66.6, z = 756.4, w = 10.3, h = 2.5, d = 10.4, rot = 2.801, tint = 1 },
	{ x = -944.0, z = -203.6, w = 7.4, h = 1.9, d = 4.3, rot = 1.453, tint = 1 },
	{ x = -0.1, z = 687.8, w = 13.0, h = 2.5, d = 17.8, rot = 4.755, tint = 7 },
	{ x = 408.4, z = -544.4, w = 6.5, h = 1.2, d = 8.4, rot = 1.452, tint = 0 },
	{ x = -301.0, z = 327.6, w = 12.1, h = 1.9, d = 14.2, rot = 3.977, tint = 7 },
	{ x = 318.6, z = 496.1, w = 6.0, h = 1.2, d = 4.3, rot = 2.463, tint = 5 },
	{ x = 247.6, z = -1083.7, w = 3.6, h = 2.8, d = 13.3, rot = 2.48, tint = 9 },
	{ x = 262.4, z = -555.1, w = 12.1, h = 1.3, d = 8.8, rot = 1.638, tint = 5 },
	{ x = -545.9, z = 94.0, w = 17.4, h = 1.8, d = 10.4, rot = 4.563, tint = 3 },
	{ x = 378.9, z = -336.5, w = 3.0, h = 1.2, d = 7.0, rot = 4.038, tint = 2 },
	{ x = -586.2, z = 1185.6, w = 6.6, h = 2.7, d = 15.0, rot = 1.716, tint = 3 },
	{ x = 359.2, z = 590.2, w = 12.9, h = 0.6, d = 12.4, rot = 3.519, tint = 6 },
	{ x = 320.8, z = 968.7, w = 15.9, h = 1.4, d = 17.6, rot = 6.246, tint = 8 },
	{ x = -106.6, z = 418.8, w = 11.4, h = 1.7, d = 11.8, rot = 0.286, tint = 7 },
	{ x = 630.7, z = 24.6, w = 11.6, h = 2.3, d = 5.1, rot = 0.961, tint = 7 },
	{ x = -350.3, z = 590.8, w = 4.8, h = 1.3, d = 12.9, rot = 2.476, tint = 4 },
	{ x = 223.1, z = 323.4, w = 5.4, h = 1.9, d = 9.6, rot = 0.713, tint = 6 },
	{ x = -483.4, z = -1123.3, w = 15.3, h = 1.1, d = 8.0, rot = 1.636, tint = 7 },
	{ x = -862.7, z = -876.7, w = 8.4, h = 1.5, d = 9.0, rot = 4.992, tint = 8 },
	{ x = 207.8, z = -183.4, w = 7.4, h = 1.9, d = 16.2, rot = 3.729, tint = 2 },
	{ x = 151.8, z = 484.3, w = 6.7, h = 1.9, d = 9.1, rot = 1.944, tint = 7 },
	{ x = -379.4, z = 31.0, w = 11.9, h = 2.8, d = 16.6, rot = 1.837, tint = 8 },
	{ x = 102.0, z = -465.7, w = 6.7, h = 1.6, d = 14.5, rot = 2.821, tint = 4 },
	{ x = -74.7, z = -2.9, w = 8.9, h = 0.7, d = 16.5, rot = 1.758, tint = 0 },
	{ x = -844.4, z = 1162.5, w = 7.3, h = 1.6, d = 17.9, rot = 0.956, tint = 6 },
	{ x = -235.5, z = -131.9, w = 4.5, h = 2.5, d = 6.7, rot = 4.817, tint = 2 },
	{ x = 682.7, z = -101.9, w = 15.9, h = 0.9, d = 7.9, rot = 3.201, tint = 2 },
	{ x = 1351.2, z = -501.2, w = 3.6, h = 2.7, d = 16.1, rot = 2.316, tint = 5 },
	{ x = 132.1, z = 988.7, w = 7.0, h = 2.9, d = 8.9, rot = 0.558, tint = 1 },
	{ x = -394.6, z = 207.8, w = 14.4, h = 1.5, d = 7.4, rot = 6.243, tint = 3 },
	{ x = 440.2, z = 654.9, w = 7.1, h = 1.6, d = 3.4, rot = 1.761, tint = 3 },
	{ x = -53.3, z = -67.6, w = 10.7, h = 1.2, d = 7.5, rot = 0.305, tint = 3 },
	{ x = -1017.2, z = 628.7, w = 11.4, h = 2.7, d = 17.7, rot = 4.959, tint = 5 },
	{ x = 286.3, z = -907.4, w = 8.8, h = 0.7, d = 6.0, rot = 3.159, tint = 3 },
	{ x = 442.6, z = 0.4, w = 8.4, h = 2.1, d = 17.0, rot = 5.234, tint = 3 },
	{ x = -145.1, z = -78.4, w = 9.3, h = 0.7, d = 15.9, rot = 2.867, tint = 4 },
	{ x = -435.2, z = -403.3, w = 15.3, h = 2.3, d = 15.4, rot = 3.174, tint = 7 },
	{ x = -979.1, z = -818.7, w = 4.0, h = 2.6, d = 14.6, rot = 2.528, tint = 6 },
	{ x = 565.3, z = -23.3, w = 17.7, h = 0.8, d = 13.0, rot = 2.511, tint = 1 },
	{ x = 404.5, z = 167.7, w = 3.4, h = 1.1, d = 3.3, rot = 1.019, tint = 6 },
	{ x = -940.0, z = -125.2, w = 15.5, h = 1.8, d = 17.5, rot = 2.832, tint = 0 },
	{ x = -1237.5, z = 665.8, w = 3.2, h = 1.2, d = 14.9, rot = 5.147, tint = 0 },
	{ x = -849.1, z = 3.1, w = 4.5, h = 1.3, d = 14.0, rot = 4.536, tint = 9 },
	{ x = -1337.0, z = 563.0, w = 16.4, h = 2.4, d = 15.9, rot = 1.841, tint = 9 },
	{ x = -273.0, z = -36.6, w = 16.0, h = 2.7, d = 6.5, rot = 5.648, tint = 8 },
	{ x = 700.1, z = -715.4, w = 13.4, h = 1.2, d = 4.7, rot = 2.765, tint = 8 },
	{ x = -1110.0, z = 773.5, w = 12.8, h = 1.7, d = 14.2, rot = 2.557, tint = 0 },
	{ x = -37.6, z = 199.5, w = 10.5, h = 1.9, d = 8.7, rot = 3.745, tint = 1 },
	{ x = -157.4, z = -497.5, w = 11.0, h = 2.9, d = 12.8, rot = 5.913, tint = 3 },
	{ x = -370.0, z = 1305.3, w = 14.6, h = 1.8, d = 8.4, rot = 4.084, tint = 5 },
	{ x = 380.6, z = -343.5, w = 16.5, h = 0.8, d = 7.3, rot = 0.955, tint = 6 },
	{ x = -322.7, z = 824.2, w = 8.0, h = 2.5, d = 17.0, rot = 2.233, tint = 9 },
	{ x = 486.0, z = 257.3, w = 6.7, h = 1.8, d = 11.8, rot = 4.435, tint = 9 },
	{ x = -1129.5, z = -445.2, w = 8.5, h = 2.9, d = 3.2, rot = 2.618, tint = 3 },
	{ x = -746.0, z = -1125.4, w = 5.5, h = 2.0, d = 15.6, rot = 5.584, tint = 1 },
	{ x = -87.9, z = 930.3, w = 13.2, h = 0.7, d = 3.6, rot = 2.275, tint = 3 },
	{ x = 372.1, z = -916.7, w = 11.8, h = 1.2, d = 13.0, rot = 5.367, tint = 1 },
	{ x = -1004.4, z = 482.2, w = 3.2, h = 2.7, d = 13.1, rot = 0.539, tint = 6 },
	{ x = -3.6, z = 115.6, w = 17.0, h = 1.6, d = 16.0, rot = 0.225, tint = 6 },
	{ x = 631.1, z = 564.8, w = 14.4, h = 1.0, d = 14.0, rot = 3.464, tint = 9 },
	{ x = 463.5, z = -541.9, w = 10.2, h = 2.6, d = 3.5, rot = 4.701, tint = 1 },
	{ x = 42.4, z = -537.9, w = 4.6, h = 2.0, d = 7.5, rot = 0.099, tint = 4 },
	{ x = -425.9, z = 1075.1, w = 15.1, h = 1.6, d = 8.2, rot = 2.561, tint = 2 },
	{ x = -3.0, z = 422.9, w = 4.8, h = 2.7, d = 12.8, rot = 0.238, tint = 1 },
	{ x = -6.1, z = 317.6, w = 13.4, h = 1.9, d = 16.6, rot = 4.8, tint = 6 },
	{ x = -311.7, z = 329.8, w = 7.0, h = 2.6, d = 12.4, rot = 2.39, tint = 7 },
	{ x = -184.8, z = 276.4, w = 12.7, h = 2.9, d = 15.2, rot = 2.834, tint = 8 },
	{ x = 1370.3, z = 410.4, w = 8.0, h = 2.7, d = 8.7, rot = 3.338, tint = 3 },
	{ x = 891.8, z = 98.5, w = 16.2, h = 1.4, d = 8.9, rot = 2.322, tint = 5 },
	{ x = -1009.5, z = 91.7, w = 15.8, h = 2.3, d = 3.1, rot = 4.784, tint = 5 },
	{ x = 1164.7, z = 808.8, w = 17.2, h = 1.7, d = 10.5, rot = 1.881, tint = 2 },
	{ x = -918.3, z = 915.0, w = 4.8, h = 2.1, d = 16.8, rot = 3.277, tint = 4 },
	{ x = -980.3, z = -990.2, w = 3.2, h = 2.9, d = 12.6, rot = 1.783, tint = 5 },
	{ x = 65.3, z = 136.3, w = 13.3, h = 1.8, d = 15.8, rot = 4.67, tint = 2 },
	{ x = -712.0, z = 1220.2, w = 9.4, h = 1.4, d = 11.3, rot = 4.58, tint = 4 },
	{ x = 91.4, z = -93.2, w = 6.6, h = 2.6, d = 9.2, rot = 3.763, tint = 9 },
	{ x = 409.8, z = 360.1, w = 5.8, h = 2.7, d = 12.6, rot = 2.157, tint = 5 },
	{ x = -21.9, z = 128.0, w = 7.1, h = 2.4, d = 15.3, rot = 0.624, tint = 5 },
	{ x = -33.0, z = -249.6, w = 7.0, h = 1.7, d = 7.8, rot = 1.153, tint = 5 },
	{ x = -209.8, z = 181.6, w = 7.4, h = 1.8, d = 16.0, rot = 5.086, tint = 6 },
	{ x = 442.9, z = -751.5, w = 13.0, h = 1.3, d = 13.3, rot = 5.656, tint = 0 },
	{ x = -1387.7, z = -363.8, w = 3.2, h = 2.8, d = 16.7, rot = 5.146, tint = 3 },
	{ x = 1055.9, z = 543.0, w = 17.7, h = 1.9, d = 10.1, rot = 0.336, tint = 7 },
	{ x = -656.6, z = -173.6, w = 13.9, h = 2.2, d = 3.3, rot = 1.091, tint = 5 },
	{ x = 454.7, z = 198.2, w = 16.9, h = 2.7, d = 9.1, rot = 5.713, tint = 2 },
	{ x = -28.1, z = -114.6, w = 14.9, h = 1.2, d = 8.3, rot = 5.586, tint = 1 },
	{ x = -1210.0, z = -135.4, w = 10.7, h = 1.1, d = 3.2, rot = 3.926, tint = 2 },
	{ x = -151.7, z = 736.1, w = 12.2, h = 0.6, d = 15.4, rot = 5.025, tint = 6 },
	{ x = -495.9, z = 192.1, w = 13.3, h = 2.4, d = 5.0, rot = 3.61, tint = 2 },
	{ x = -87.9, z = 95.2, w = 11.1, h = 0.9, d = 7.1, rot = 1.584, tint = 3 },
	{ x = 307.3, z = -414.0, w = 15.0, h = 1.5, d = 12.7, rot = 4.19, tint = 9 },
	{ x = 121.7, z = 14.3, w = 16.6, h = 0.7, d = 4.3, rot = 1.633, tint = 8 },
	{ x = 41.8, z = 821.2, w = 16.5, h = 2.3, d = 4.3, rot = 0.521, tint = 3 },
	{ x = -376.3, z = -1049.2, w = 8.9, h = 2.0, d = 15.6, rot = 2.215, tint = 0 },
	{ x = -519.6, z = -331.9, w = 7.4, h = 1.8, d = 4.3, rot = 6.191, tint = 5 },
	{ x = 994.8, z = -552.8, w = 5.3, h = 0.8, d = 6.4, rot = 4.596, tint = 9 },
	{ x = 12.4, z = -188.0, w = 9.6, h = 2.5, d = 5.7, rot = 1.134, tint = 8 },
	{ x = -133.8, z = 57.0, w = 17.5, h = 2.5, d = 12.5, rot = 3.948, tint = 1 },
	{ x = -274.3, z = -225.2, w = 3.7, h = 2.2, d = 16.2, rot = 4.149, tint = 9 },
	{ x = 566.7, z = 311.1, w = 9.1, h = 2.9, d = 14.9, rot = 5.135, tint = 0 },
	{ x = 189.2, z = -1386.8, w = 15.1, h = 1.0, d = 14.8, rot = 2.834, tint = 5 },
	{ x = 329.8, z = -197.7, w = 8.1, h = 1.6, d = 12.0, rot = 2.265, tint = 3 },
	{ x = -388.9, z = 88.8, w = 9.4, h = 1.5, d = 17.0, rot = 5.107, tint = 4 },
	{ x = -174.3, z = -1198.9, w = 15.8, h = 1.6, d = 14.2, rot = 3.86, tint = 3 },
	{ x = -488.1, z = -994.1, w = 5.3, h = 1.3, d = 16.1, rot = 4.053, tint = 8 },
	{ x = -173.6, z = 136.6, w = 3.3, h = 2.7, d = 8.0, rot = 1.205, tint = 9 },
	{ x = -1045.4, z = -212.4, w = 5.2, h = 0.7, d = 13.5, rot = 1.956, tint = 6 },
	{ x = -862.2, z = 928.9, w = 3.1, h = 2.7, d = 14.6, rot = 3.759, tint = 5 },
	{ x = -82.8, z = 876.5, w = 5.2, h = 2.5, d = 16.1, rot = 2.311, tint = 9 },
}

W.BANK.cracks = {
	{ x = -1065.7, z = 1004.0, w = 1.1, len = 37.2, rot = 6.017 },
	{ x = -68.6, z = -332.4, w = 1.3, len = 58.4, rot = 1.966 },
	{ x = 1024.1, z = -166.5, w = 1.7, len = 59.4, rot = 2.272 },
	{ x = -65.8, z = -133.3, w = 1.0, len = 25.6, rot = 4.346 },
	{ x = 1035.2, z = -726.9, w = 1.8, len = 111.7, rot = 5.094 },
	{ x = 32.7, z = -431.8, w = 1.5, len = 154.1, rot = 5.643 },
	{ x = 420.7, z = 307.4, w = 0.9, len = 167.5, rot = 4.732 },
	{ x = 1153.4, z = -710.7, w = 1.2, len = 57.9, rot = 0.95 },
	{ x = 325.6, z = 1215.0, w = 2.6, len = 65.0, rot = 2.605 },
	{ x = -39.6, z = 961.1, w = 1.8, len = 138.9, rot = 5.199 },
	{ x = 134.1, z = -1459.6, w = 2.4, len = 169.2, rot = 4.818 },
	{ x = 340.6, z = 140.0, w = 2.2, len = 37.8, rot = 1.261 },
	{ x = -403.4, z = -426.6, w = 1.5, len = 148.4, rot = 5.369 },
	{ x = 82.3, z = -814.9, w = 1.3, len = 168.8, rot = 2.292 },
	{ x = 238.8, z = -109.3, w = 2.1, len = 129.1, rot = 2.64 },
	{ x = -628.5, z = 269.9, w = 2.3, len = 83.3, rot = 2.788 },
	{ x = -84.8, z = 74.0, w = 0.9, len = 145.4, rot = 1.639 },
	{ x = -1246.5, z = -578.3, w = 1.9, len = 98.1, rot = 0.24 },
	{ x = -32.1, z = -113.1, w = 1.1, len = 66.3, rot = 1.766 },
	{ x = -729.1, z = -326.8, w = 2.3, len = 20.1, rot = 3.154 },
	{ x = 56.6, z = 744.7, w = 1.2, len = 35.5, rot = 2.255 },
	{ x = -372.1, z = -1240.7, w = 1.9, len = 85.1, rot = 2.48 },
	{ x = -693.1, z = 764.9, w = 1.3, len = 93.9, rot = 1.0 },
	{ x = -93.0, z = -10.5, w = 1.9, len = 177.3, rot = 0.156 },
	{ x = 310.3, z = 751.0, w = 2.5, len = 77.5, rot = 0.021 },
	{ x = 5.5, z = 622.4, w = 1.2, len = 52.1, rot = 6.05 },
	{ x = 584.4, z = 280.9, w = 2.3, len = 99.2, rot = 0.748 },
	{ x = -215.0, z = 308.1, w = 2.4, len = 122.6, rot = 1.279 },
	{ x = -560.3, z = 382.2, w = 1.1, len = 43.1, rot = 4.902 },
	{ x = 1324.8, z = -358.4, w = 1.6, len = 61.2, rot = 5.952 },
	{ x = -201.9, z = -213.1, w = 1.2, len = 73.3, rot = 5.001 },
	{ x = -885.0, z = -185.3, w = 1.0, len = 159.2, rot = 4.656 },
	{ x = 112.0, z = -924.4, w = 1.6, len = 159.3, rot = 2.877 },
	{ x = -924.9, z = -174.4, w = 1.1, len = 124.8, rot = 2.667 },
	{ x = -246.4, z = -1358.6, w = 2.5, len = 167.2, rot = 4.156 },
	{ x = 98.5, z = -636.1, w = 0.8, len = 36.8, rot = 0.012 },
	{ x = 120.8, z = 245.8, w = 2.5, len = 148.6, rot = 4.429 },
	{ x = -1378.9, z = 98.9, w = 2.4, len = 117.8, rot = 6.199 },
	{ x = -262.2, z = -268.6, w = 1.9, len = 112.3, rot = 3.575 },
	{ x = -384.7, z = 630.0, w = 1.5, len = 138.1, rot = 1.467 },
	{ x = 663.8, z = 798.1, w = 1.5, len = 45.8, rot = 1.811 },
	{ x = -73.3, z = 1489.1, w = 1.9, len = 130.0, rot = 5.668 },
	{ x = 1270.7, z = -397.5, w = 0.8, len = 53.5, rot = 5.653 },
	{ x = -1300.1, z = -627.1, w = 1.1, len = 98.6, rot = 4.674 },
	{ x = -734.0, z = 1302.3, w = 1.7, len = 133.9, rot = 2.276 },
	{ x = -973.2, z = -93.1, w = 1.4, len = 42.8, rot = 1.943 },
	{ x = -761.5, z = -426.3, w = 2.4, len = 54.3, rot = 5.326 },
	{ x = 706.6, z = 658.3, w = 0.9, len = 153.0, rot = 0.273 },
	{ x = -1246.7, z = -259.8, w = 2.5, len = 109.8, rot = 5.211 },
	{ x = -1164.0, z = -186.0, w = 2.6, len = 77.3, rot = 3.05 },
	{ x = 810.6, z = 1243.2, w = 0.9, len = 78.6, rot = 1.547 },
	{ x = 297.9, z = 1371.9, w = 1.2, len = 20.4, rot = 0.147 },
	{ x = -439.4, z = 1361.3, w = 1.7, len = 47.5, rot = 3.042 },
	{ x = -715.5, z = -1142.8, w = 1.2, len = 75.5, rot = 0.951 },
	{ x = 614.4, z = -447.2, w = 2.0, len = 26.5, rot = 5.917 },
	{ x = -315.1, z = 363.5, w = 1.3, len = 38.9, rot = 2.931 },
	{ x = -27.7, z = -145.3, w = 1.8, len = 122.0, rot = 2.844 },
	{ x = -662.9, z = -715.3, w = 2.3, len = 25.9, rot = 3.978 },
	{ x = -1160.7, z = 863.4, w = 2.0, len = 81.4, rot = 5.95 },
	{ x = 676.6, z = 23.0, w = 2.1, len = 86.2, rot = 4.81 },
	{ x = 468.8, z = -17.9, w = 2.0, len = 47.3, rot = 0.681 },
	{ x = -417.1, z = 988.7, w = 1.0, len = 33.3, rot = 1.508 },
	{ x = 351.2, z = -496.5, w = 2.3, len = 31.4, rot = 5.005 },
	{ x = -323.2, z = -805.9, w = 1.6, len = 143.5, rot = 1.71 },
	{ x = -253.6, z = -221.3, w = 2.0, len = 175.5, rot = 5.749 },
	{ x = -262.8, z = -111.9, w = 1.4, len = 88.1, rot = 0.792 },
	{ x = -81.7, z = -88.5, w = 2.2, len = 78.3, rot = 3.394 },
	{ x = 307.8, z = 1227.0, w = 1.5, len = 142.0, rot = 3.699 },
	{ x = 740.3, z = 1173.4, w = 2.5, len = 58.1, rot = 1.483 },
	{ x = -739.4, z = 312.2, w = 1.6, len = 112.0, rot = 5.039 },
	{ x = -574.2, z = 49.3, w = 1.0, len = 171.0, rot = 3.513 },
	{ x = 577.6, z = -571.6, w = 1.1, len = 108.6, rot = 5.856 },
	{ x = 1402.2, z = -92.9, w = 0.9, len = 126.6, rot = 0.926 },
	{ x = -459.3, z = -452.0, w = 1.2, len = 176.1, rot = 6.051 },
	{ x = 146.6, z = -65.0, w = 1.0, len = 101.0, rot = 5.127 },
	{ x = -158.6, z = 641.8, w = 2.2, len = 67.5, rot = 3.72 },
	{ x = 407.9, z = -160.6, w = 1.7, len = 36.4, rot = 5.865 },
	{ x = -539.0, z = 803.0, w = 2.2, len = 53.7, rot = 0.631 },
	{ x = 167.8, z = -55.8, w = 1.3, len = 127.4, rot = 1.631 },
	{ x = 135.4, z = -970.5, w = 1.9, len = 142.2, rot = 3.894 },
	{ x = 200.4, z = 52.7, w = 2.5, len = 161.7, rot = 3.581 },
	{ x = -233.2, z = 1325.1, w = 1.3, len = 73.1, rot = 0.056 },
	{ x = -1358.1, z = -351.7, w = 1.0, len = 113.3, rot = 1.05 },
	{ x = -967.8, z = 891.9, w = 1.1, len = 28.1, rot = 2.227 },
	{ x = 88.1, z = 474.0, w = 2.0, len = 93.9, rot = 5.906 },
	{ x = 964.1, z = 113.3, w = 1.6, len = 88.5, rot = 2.717 },
	{ x = -968.2, z = 1032.6, w = 0.9, len = 118.8, rot = 0.259 },
	{ x = 460.8, z = -729.1, w = 2.3, len = 88.6, rot = 2.213 },
	{ x = -592.9, z = -210.7, w = 1.6, len = 132.2, rot = 2.439 },
	{ x = -1074.0, z = -457.1, w = 1.7, len = 47.8, rot = 2.048 },
	{ x = -111.1, z = 1022.5, w = 2.0, len = 26.4, rot = 4.825 },
	{ x = -629.0, z = -1022.7, w = 1.8, len = 21.1, rot = 5.348 },
	{ x = 834.0, z = 659.4, w = 1.4, len = 120.3, rot = 6.053 },
	{ x = -1267.6, z = 311.0, w = 1.2, len = 36.1, rot = 2.313 },
	{ x = -1158.0, z = -138.9, w = 0.9, len = 122.1, rot = 0.047 },
	{ x = -417.3, z = -772.4, w = 1.1, len = 164.2, rot = 4.73 },
	{ x = -454.7, z = -188.2, w = 0.9, len = 79.8, rot = 2.02 },
	{ x = -702.3, z = -275.2, w = 2.1, len = 154.5, rot = 2.581 },
	{ x = 1010.3, z = 566.5, w = 1.9, len = 37.1, rot = 0.594 },
	{ x = 173.6, z = -262.9, w = 1.2, len = 73.9, rot = 5.325 },
	{ x = 171.3, z = -610.5, w = 1.6, len = 27.5, rot = 3.671 },
	{ x = -246.7, z = -309.8, w = 1.4, len = 65.0, rot = 3.0 },
	{ x = 274.9, z = 98.5, w = 1.4, len = 113.0, rot = 5.209 },
	{ x = -429.7, z = 443.9, w = 2.3, len = 81.5, rot = 4.768 },
	{ x = -503.5, z = 1305.0, w = 2.3, len = 154.2, rot = 1.844 },
	{ x = 844.0, z = -185.4, w = 0.9, len = 113.5, rot = 1.514 },
	{ x = -1015.8, z = 303.8, w = 1.4, len = 128.9, rot = 0.082 },
	{ x = 1017.4, z = -138.4, w = 1.2, len = 91.5, rot = 4.997 },
	{ x = -855.0, z = -998.0, w = 2.4, len = 147.2, rot = 4.076 },
	{ x = -370.8, z = -1375.1, w = 1.3, len = 20.2, rot = 1.376 },
	{ x = -327.3, z = -19.1, w = 2.3, len = 115.2, rot = 5.625 },
	{ x = -153.8, z = -1481.9, w = 2.1, len = 56.8, rot = 1.833 },
	{ x = 79.5, z = 1105.3, w = 1.9, len = 163.0, rot = 1.798 },
	{ x = -1046.5, z = -512.5, w = 2.2, len = 25.9, rot = 4.308 },
	{ x = -67.9, z = -66.8, w = 1.9, len = 149.5, rot = 0.047 },
	{ x = -1064.2, z = 998.5, w = 1.6, len = 171.9, rot = 3.123 },
	{ x = -917.0, z = -501.5, w = 1.6, len = 57.8, rot = 0.389 },
	{ x = -299.4, z = -893.3, w = 2.2, len = 75.2, rot = 3.093 },
	{ x = 349.4, z = -173.2, w = 1.8, len = 25.5, rot = 1.796 },
	{ x = 369.7, z = -81.6, w = 2.5, len = 118.5, rot = 1.291 },
	{ x = 55.5, z = -161.2, w = 2.0, len = 123.1, rot = 5.469 },
	{ x = 874.0, z = 698.1, w = 2.6, len = 44.1, rot = 0.509 },
	{ x = -681.0, z = 1326.7, w = 2.4, len = 45.1, rot = 1.64 },
	{ x = -91.6, z = 489.0, w = 2.4, len = 169.6, rot = 3.834 },
	{ x = -229.4, z = -621.9, w = 1.4, len = 52.4, rot = 1.856 },
	{ x = -406.4, z = -316.3, w = 1.6, len = 70.7, rot = 2.916 },
	{ x = 482.1, z = 650.5, w = 2.1, len = 29.7, rot = 0.806 },
	{ x = 535.7, z = -138.0, w = 1.2, len = 34.7, rot = 1.311 },
	{ x = -216.4, z = -17.0, w = 2.4, len = 102.4, rot = 4.193 },
	{ x = -1101.8, z = 93.4, w = 1.7, len = 67.2, rot = 4.945 },
	{ x = 1372.4, z = 203.2, w = 1.8, len = 30.8, rot = 3.866 },
	{ x = 887.0, z = -55.2, w = 1.0, len = 58.3, rot = 6.016 },
	{ x = 859.4, z = 180.5, w = 2.0, len = 115.5, rot = 4.776 },
	{ x = -162.2, z = 74.7, w = 1.0, len = 56.4, rot = 5.111 },
	{ x = -68.2, z = 416.5, w = 2.2, len = 72.2, rot = 4.288 },
	{ x = -1111.4, z = -197.0, w = 2.1, len = 177.5, rot = 4.755 },
	{ x = 650.5, z = 3.9, w = 1.3, len = 21.5, rot = 0.527 },
	{ x = -867.2, z = -387.7, w = 2.5, len = 103.1, rot = 1.14 },
	{ x = -49.1, z = 38.5, w = 1.6, len = 153.6, rot = 1.213 },
	{ x = 252.9, z = -539.2, w = 2.2, len = 106.3, rot = 0.092 },
	{ x = -545.7, z = 235.0, w = 2.4, len = 101.6, rot = 2.386 },
	{ x = -28.8, z = -168.7, w = 2.3, len = 175.3, rot = 4.694 },
	{ x = 792.2, z = 896.3, w = 1.4, len = 84.5, rot = 4.707 },
	{ x = -98.6, z = 844.7, w = 1.9, len = 76.4, rot = 1.484 },
	{ x = 1324.6, z = -257.7, w = 2.1, len = 23.4, rot = 3.034 },
	{ x = -215.4, z = -325.6, w = 2.3, len = 40.2, rot = 1.856 },
	{ x = 700.7, z = 717.1, w = 0.9, len = 69.6, rot = 5.43 },
	{ x = -260.8, z = 21.1, w = 2.5, len = 63.5, rot = 3.382 },
	{ x = 635.5, z = 73.4, w = 1.3, len = 58.5, rot = 0.727 },
	{ x = -563.7, z = -477.1, w = 1.1, len = 39.5, rot = 1.644 },
	{ x = -355.4, z = 68.9, w = 2.4, len = 51.4, rot = 1.492 },
	{ x = 91.0, z = -85.8, w = 1.6, len = 125.3, rot = 2.215 },
	{ x = 231.1, z = -1287.7, w = 1.7, len = 158.1, rot = 6.101 },
	{ x = -289.2, z = 377.2, w = 2.0, len = 122.2, rot = 6.26 },
	{ x = -783.7, z = -992.5, w = 1.0, len = 89.0, rot = 0.238 },
	{ x = 1206.7, z = -361.6, w = 2.2, len = 136.7, rot = 1.399 },
	{ x = 1244.6, z = 63.5, w = 2.1, len = 57.0, rot = 5.671 },
	{ x = -239.3, z = -1215.3, w = 1.2, len = 110.0, rot = 0.725 },
	{ x = 986.9, z = -201.3, w = 1.5, len = 20.4, rot = 4.966 },
	{ x = 262.8, z = -190.5, w = 1.5, len = 130.1, rot = 1.122 },
	{ x = -242.4, z = 86.7, w = 1.1, len = 110.8, rot = 3.941 },
	{ x = 1169.0, z = 440.0, w = 2.3, len = 98.4, rot = 2.77 },
	{ x = 411.3, z = -130.0, w = 2.4, len = 61.0, rot = 2.595 },
	{ x = -789.3, z = -517.6, w = 2.3, len = 21.7, rot = 3.254 },
	{ x = -982.3, z = -897.7, w = 2.2, len = 168.5, rot = 0.642 },
	{ x = 80.5, z = 335.2, w = 1.3, len = 176.6, rot = 5.204 },
	{ x = 298.9, z = 845.5, w = 2.5, len = 95.2, rot = 0.102 },
	{ x = 452.3, z = -440.5, w = 1.6, len = 58.2, rot = 2.192 },
	{ x = 51.0, z = 349.9, w = 2.4, len = 145.1, rot = 6.247 },
	{ x = 255.6, z = 67.4, w = 1.1, len = 108.7, rot = 4.987 },
	{ x = 619.9, z = -989.7, w = 1.3, len = 39.3, rot = 2.252 },
	{ x = -1369.4, z = 483.8, w = 1.6, len = 29.6, rot = 4.924 },
	{ x = 500.1, z = 491.8, w = 1.1, len = 128.9, rot = 5.628 },
	{ x = -233.1, z = -172.6, w = 1.4, len = 154.4, rot = 0.868 },
	{ x = -208.2, z = -960.6, w = 1.9, len = 74.9, rot = 0.729 },
	{ x = 619.7, z = -270.2, w = 1.6, len = 49.8, rot = 6.163 },
	{ x = 395.4, z = 343.3, w = 2.5, len = 137.5, rot = 3.949 },
	{ x = -1087.7, z = 406.4, w = 1.2, len = 154.4, rot = 3.862 },
	{ x = 216.8, z = 125.9, w = 2.3, len = 168.4, rot = 3.128 },
	{ x = -814.0, z = 585.5, w = 2.4, len = 93.4, rot = 4.233 },
	{ x = -585.7, z = -522.5, w = 2.0, len = 121.5, rot = 3.193 },
	{ x = 807.5, z = -413.4, w = 1.4, len = 53.0, rot = 5.839 },
	{ x = -310.6, z = -68.9, w = 1.5, len = 117.5, rot = 2.624 },
	{ x = -516.9, z = -162.4, w = 1.9, len = 106.8, rot = 3.269 },
	{ x = 753.8, z = 223.3, w = 1.3, len = 67.9, rot = 5.789 },
	{ x = 709.8, z = -112.5, w = 2.0, len = 107.2, rot = 0.691 },
	{ x = -475.9, z = -1360.9, w = 1.0, len = 61.1, rot = 1.909 },
	{ x = -898.9, z = -898.9, w = 1.2, len = 97.7, rot = 3.95 },
	{ x = -168.4, z = -368.8, w = 1.5, len = 50.0, rot = 5.699 },
	{ x = 128.7, z = -674.1, w = 2.4, len = 122.5, rot = 2.493 },
	{ x = -1071.4, z = -861.8, w = 1.1, len = 128.2, rot = 2.164 },
	{ x = -1094.6, z = 419.0, w = 1.4, len = 178.5, rot = 5.437 },
	{ x = 54.9, z = -299.2, w = 1.0, len = 45.5, rot = 3.48 },
	{ x = 282.9, z = -1194.1, w = 2.4, len = 163.7, rot = 0.915 },
	{ x = -488.9, z = 528.8, w = 1.0, len = 29.2, rot = 1.061 },
	{ x = -324.6, z = -968.6, w = 1.7, len = 126.0, rot = 4.209 },
	{ x = -92.6, z = -444.6, w = 1.2, len = 131.0, rot = 3.536 },
	{ x = -23.8, z = 455.7, w = 2.4, len = 146.1, rot = 1.213 },
	{ x = 37.3, z = -137.7, w = 2.1, len = 155.5, rot = 1.245 },
	{ x = -125.9, z = -295.7, w = 1.8, len = 122.3, rot = 1.19 },
	{ x = 551.9, z = 145.0, w = 2.5, len = 148.6, rot = 5.797 },
	{ x = -695.6, z = -20.5, w = 2.2, len = 141.0, rot = 2.538 },
	{ x = -886.6, z = -568.8, w = 1.1, len = 20.6, rot = 4.532 },
	{ x = -328.3, z = 363.1, w = 2.6, len = 112.2, rot = 3.591 },
	{ x = 131.1, z = -304.4, w = 2.4, len = 111.9, rot = 4.874 },
	{ x = -181.7, z = 133.2, w = 2.0, len = 93.4, rot = 5.203 },
	{ x = -116.0, z = 1020.2, w = 2.0, len = 23.8, rot = 3.558 },
	{ x = -1468.3, z = 145.2, w = 2.3, len = 68.9, rot = 6.147 },
	{ x = -857.3, z = 1051.0, w = 2.0, len = 154.0, rot = 3.433 },
	{ x = 40.8, z = -270.3, w = 2.5, len = 125.7, rot = 3.007 },
	{ x = -449.0, z = -569.8, w = 2.6, len = 85.7, rot = 5.894 },
	{ x = 466.8, z = 295.2, w = 1.9, len = 21.9, rot = 4.81 },
	{ x = -22.0, z = 164.4, w = 1.7, len = 61.6, rot = 5.892 },
	{ x = 222.1, z = -123.7, w = 1.9, len = 34.5, rot = 6.252 },
	{ x = -985.9, z = 943.8, w = 2.6, len = 56.3, rot = 3.261 },
	{ x = 416.0, z = -581.9, w = 1.6, len = 175.4, rot = 2.319 },
	{ x = -605.7, z = 738.1, w = 1.2, len = 157.7, rot = 3.233 },
	{ x = -712.2, z = -426.3, w = 1.9, len = 127.5, rot = 0.854 },
	{ x = 65.1, z = -34.4, w = 2.1, len = 132.4, rot = 0.511 },
	{ x = -198.4, z = -699.6, w = 1.7, len = 73.5, rot = 2.486 },
}

W.BANK.stairs = {
	{ x = -73.9, z = -1356.7, w = 22.8, h = 8.9, d = 18.6, rot = 1.83, tint = 2 },
	{ x = 948.2, z = -927.2, w = 24.2, h = 8.0, d = 23.1, rot = 2.681, tint = 7 },
	{ x = -409.5, z = 441.1, w = 21.9, h = 10.2, d = 19.8, rot = 1.401, tint = 9 },
	{ x = 1032.0, z = -846.9, w = 28.2, h = 11.5, d = 17.7, rot = 2.594, tint = 3 },
	{ x = -368.1, z = 360.9, w = 18.5, h = 11.9, d = 19.1, rot = 4.4, tint = 9 },
	{ x = 443.7, z = -97.0, w = 21.1, h = 11.9, d = 25.1, rot = 2.054, tint = 5 },
	{ x = -336.4, z = 856.6, w = 29.8, h = 9.2, d = 19.8, rot = 3.849, tint = 6 },
	{ x = 1378.3, z = -486.3, w = 19.6, h = 11.8, d = 15.4, rot = 6.045, tint = 5 },
	{ x = 696.0, z = 1202.2, w = 16.4, h = 10.0, d = 23.2, rot = 4.092, tint = 7 },
	{ x = -758.8, z = -726.2, w = 11.7, h = 15.2, d = 23.1, rot = 0.223, tint = 5 },
	{ x = -26.4, z = 168.8, w = 21.0, h = 4.4, d = 22.7, rot = 2.92, tint = 2 },
	{ x = 116.6, z = 1340.4, w = 12.0, h = 4.8, d = 20.4, rot = 0.008, tint = 3 },
	{ x = -751.4, z = -735.1, w = 29.4, h = 10.4, d = 18.4, rot = 0.581, tint = 6 },
	{ x = 803.6, z = 1224.4, w = 19.4, h = 9.3, d = 18.5, rot = 5.939, tint = 7 },
	{ x = 97.8, z = 1271.6, w = 29.8, h = 8.2, d = 15.3, rot = 1.718, tint = 2 },
	{ x = 45.4, z = 245.5, w = 12.3, h = 7.6, d = 14.1, rot = 6.012, tint = 1 },
	{ x = -245.7, z = 565.0, w = 29.3, h = 4.8, d = 16.3, rot = 4.416, tint = 2 },
	{ x = -1093.3, z = -766.4, w = 12.7, h = 4.9, d = 18.5, rot = 4.723, tint = 2 },
	{ x = 109.5, z = -51.9, w = 29.8, h = 8.6, d = 21.1, rot = 2.318, tint = 4 },
	{ x = -33.9, z = 239.9, w = 19.0, h = 9.8, d = 14.9, rot = 6.058, tint = 6 },
	{ x = 158.7, z = -302.9, w = 15.6, h = 4.7, d = 23.7, rot = 3.646, tint = 0 },
	{ x = 368.1, z = -803.5, w = 12.8, h = 5.8, d = 15.8, rot = 5.159, tint = 5 },
	{ x = 808.9, z = -157.4, w = 28.4, h = 7.8, d = 19.4, rot = 3.372, tint = 8 },
	{ x = -13.1, z = 282.9, w = 17.0, h = 5.9, d = 18.4, rot = 4.871, tint = 8 },
	{ x = -140.1, z = -517.5, w = 10.9, h = 10.9, d = 24.3, rot = 0.942, tint = 8 },
	{ x = -48.3, z = -94.0, w = 17.1, h = 9.7, d = 14.2, rot = 5.769, tint = 3 },
	{ x = 623.0, z = 595.7, w = 10.9, h = 13.3, d = 25.4, rot = 4.744, tint = 2 },
	{ x = 1134.3, z = 735.1, w = 29.4, h = 8.2, d = 17.4, rot = 3.289, tint = 0 },
	{ x = 816.0, z = 688.7, w = 14.5, h = 14.5, d = 19.2, rot = 0.531, tint = 6 },
	{ x = 791.3, z = 512.8, w = 18.6, h = 14.2, d = 18.8, rot = 4.549, tint = 1 },
	{ x = -315.4, z = -38.5, w = 11.6, h = 7.0, d = 22.2, rot = 0.531, tint = 5 },
	{ x = 1195.3, z = -210.3, w = 16.5, h = 12.3, d = 18.5, rot = 4.745, tint = 8 },
	{ x = 807.9, z = -809.1, w = 17.5, h = 6.1, d = 23.8, rot = 4.116, tint = 5 },
	{ x = -973.3, z = -597.3, w = 29.9, h = 4.1, d = 16.2, rot = 0.235, tint = 1 },
	{ x = -826.9, z = -54.2, w = 11.2, h = 13.2, d = 17.0, rot = 2.631, tint = 7 },
	{ x = -72.7, z = -962.7, w = 18.8, h = 13.9, d = 20.0, rot = 2.646, tint = 4 },
	{ x = 157.4, z = -326.2, w = 24.5, h = 7.9, d = 23.7, rot = 1.071, tint = 4 },
	{ x = 23.6, z = 696.8, w = 28.5, h = 6.0, d = 17.1, rot = 0.911, tint = 7 },
	{ x = -296.7, z = 8.5, w = 17.8, h = 12.2, d = 23.0, rot = 6.185, tint = 9 },
	{ x = -363.8, z = -517.9, w = 11.8, h = 14.8, d = 14.7, rot = 0.478, tint = 2 },
	{ x = -765.4, z = -902.4, w = 27.7, h = 6.0, d = 14.2, rot = 3.937, tint = 3 },
	{ x = 711.8, z = -60.8, w = 25.1, h = 15.8, d = 14.9, rot = 5.457, tint = 9 },
	{ x = -90.0, z = 828.5, w = 28.0, h = 9.8, d = 18.2, rot = 0.273, tint = 4 },
	{ x = -905.3, z = -250.9, w = 20.7, h = 13.6, d = 19.2, rot = 6.101, tint = 0 },
	{ x = 609.9, z = -518.1, w = 28.3, h = 11.3, d = 23.3, rot = 5.379, tint = 2 },
	{ x = 369.2, z = 1061.2, w = 18.3, h = 13.2, d = 19.2, rot = 1.538, tint = 5 },
	{ x = -351.7, z = -221.2, w = 24.0, h = 14.6, d = 20.3, rot = 0.534, tint = 7 },
	{ x = -626.9, z = 819.2, w = 26.7, h = 13.9, d = 25.0, rot = 1.145, tint = 6 },
	{ x = -716.4, z = -65.7, w = 29.9, h = 10.0, d = 19.3, rot = 4.525, tint = 5 },
	{ x = -40.5, z = 287.3, w = 21.2, h = 13.6, d = 21.7, rot = 0.112, tint = 0 },
	{ x = 859.5, z = -691.1, w = 15.6, h = 11.6, d = 17.1, rot = 0.622, tint = 7 },
	{ x = 831.0, z = -223.9, w = 18.2, h = 12.8, d = 14.8, rot = 4.037, tint = 3 },
	{ x = -1018.9, z = -998.8, w = 11.7, h = 10.4, d = 23.8, rot = 4.375, tint = 4 },
	{ x = 232.7, z = 229.7, w = 28.4, h = 14.9, d = 23.5, rot = 2.228, tint = 4 },
	{ x = -447.0, z = -155.3, w = 13.0, h = 12.2, d = 25.1, rot = 3.983, tint = 2 },
	{ x = -93.2, z = 505.8, w = 13.8, h = 7.9, d = 18.0, rot = 0.402, tint = 6 },
	{ x = -52.3, z = -135.4, w = 28.1, h = 11.5, d = 21.7, rot = 3.896, tint = 0 },
	{ x = -103.1, z = 56.7, w = 21.5, h = 15.3, d = 18.4, rot = 4.518, tint = 4 },
	{ x = 928.6, z = -884.7, w = 16.9, h = 6.4, d = 21.1, rot = 1.952, tint = 2 },
	{ x = 323.5, z = 7.1, w = 19.8, h = 14.8, d = 19.0, rot = 5.705, tint = 4 },
	{ x = 1178.1, z = -384.1, w = 21.3, h = 4.2, d = 19.2, rot = 0.745, tint = 1 },
	{ x = -563.3, z = 1365.6, w = 13.7, h = 10.9, d = 22.2, rot = 5.913, tint = 9 },
	{ x = -372.8, z = 649.3, w = 10.6, h = 14.5, d = 23.7, rot = 4.212, tint = 3 },
	{ x = 1119.3, z = -481.4, w = 14.7, h = 4.1, d = 16.2, rot = 2.65, tint = 8 },
	{ x = 473.0, z = -25.2, w = 14.0, h = 7.8, d = 20.1, rot = 0.334, tint = 5 },
	{ x = -640.7, z = -609.4, w = 12.9, h = 8.8, d = 23.8, rot = 1.684, tint = 4 },
	{ x = -123.2, z = -761.6, w = 29.1, h = 11.0, d = 16.3, rot = 3.92, tint = 8 },
	{ x = -170.6, z = -2.3, w = 12.7, h = 15.0, d = 23.3, rot = 4.858, tint = 7 },
	{ x = -95.5, z = -418.6, w = 27.9, h = 10.8, d = 25.0, rot = 4.046, tint = 0 },
	{ x = -316.4, z = -232.4, w = 14.7, h = 15.4, d = 19.1, rot = 4.574, tint = 1 },
	{ x = -1125.3, z = 643.7, w = 26.0, h = 15.2, d = 21.1, rot = 0.142, tint = 1 },
	{ x = -347.7, z = -1167.8, w = 28.0, h = 8.6, d = 25.8, rot = 6.103, tint = 0 },
	{ x = 820.0, z = -996.4, w = 15.9, h = 8.1, d = 18.9, rot = 6.035, tint = 7 },
	{ x = 356.4, z = 202.2, w = 14.3, h = 5.7, d = 19.3, rot = 2.623, tint = 3 },
	{ x = 866.4, z = 312.3, w = 28.3, h = 9.9, d = 21.2, rot = 4.778, tint = 4 },
	{ x = 953.1, z = 27.6, w = 25.4, h = 12.0, d = 23.9, rot = 0.802, tint = 6 },
	{ x = 757.0, z = 719.5, w = 21.3, h = 11.8, d = 21.3, rot = 4.191, tint = 8 },
	{ x = -271.8, z = 119.3, w = 12.1, h = 6.9, d = 17.9, rot = 1.801, tint = 2 },
	{ x = -1134.5, z = 861.7, w = 17.1, h = 13.5, d = 26.0, rot = 3.983, tint = 1 },
	{ x = -551.4, z = 329.5, w = 19.5, h = 12.3, d = 15.3, rot = 2.529, tint = 8 },
	{ x = -1062.4, z = 721.5, w = 18.3, h = 13.4, d = 19.7, rot = 3.849, tint = 6 },
	{ x = 267.5, z = -337.9, w = 27.5, h = 12.1, d = 25.8, rot = 1.593, tint = 5 },
	{ x = 473.8, z = 380.8, w = 27.3, h = 11.0, d = 17.5, rot = 0.463, tint = 1 },
	{ x = -464.8, z = 780.4, w = 23.1, h = 14.0, d = 25.7, rot = 2.481, tint = 1 },
	{ x = 605.3, z = -442.4, w = 19.6, h = 10.7, d = 17.0, rot = 0.839, tint = 4 },
	{ x = -72.3, z = 56.2, w = 16.1, h = 12.4, d = 15.2, rot = 5.501, tint = 2 },
	{ x = 494.9, z = -492.7, w = 18.4, h = 15.2, d = 21.1, rot = 5.16, tint = 2 },
	{ x = -1082.2, z = 387.2, w = 15.9, h = 15.1, d = 17.1, rot = 3.796, tint = 7 },
	{ x = -345.0, z = 234.3, w = 10.8, h = 4.5, d = 25.8, rot = 5.121, tint = 9 },
	{ x = -425.5, z = -26.6, w = 14.4, h = 7.0, d = 25.2, rot = 4.579, tint = 9 },
	{ x = -690.5, z = 589.5, w = 20.4, h = 14.7, d = 19.5, rot = 2.285, tint = 6 },
	{ x = -132.6, z = -184.0, w = 14.6, h = 12.6, d = 16.9, rot = 3.15, tint = 4 },
	{ x = 547.4, z = 744.9, w = 16.7, h = 7.1, d = 20.8, rot = 0.817, tint = 3 },
	{ x = -495.0, z = -298.3, w = 20.0, h = 4.7, d = 24.8, rot = 1.075, tint = 2 },
	{ x = -186.9, z = -365.8, w = 26.9, h = 12.2, d = 20.7, rot = 4.702, tint = 7 },
	{ x = -1124.1, z = 178.6, w = 19.3, h = 14.2, d = 23.8, rot = 1.751, tint = 9 },
	{ x = 90.4, z = -212.3, w = 23.8, h = 7.8, d = 19.3, rot = 0.664, tint = 0 },
	{ x = 60.3, z = 50.5, w = 26.5, h = 5.1, d = 21.3, rot = 4.086, tint = 2 },
	{ x = -849.6, z = 1058.8, w = 23.3, h = 16.0, d = 24.0, rot = 3.024, tint = 8 },
	{ x = 931.0, z = 989.8, w = 23.8, h = 11.2, d = 21.2, rot = 4.129, tint = 9 },
	{ x = -639.6, z = -233.0, w = 27.4, h = 6.3, d = 20.9, rot = 3.297, tint = 5 },
	{ x = -1239.9, z = -385.4, w = 28.9, h = 9.0, d = 23.6, rot = 4.14, tint = 7 },
	{ x = -1233.0, z = 642.8, w = 21.6, h = 15.6, d = 19.3, rot = 0.17, tint = 3 },
	{ x = 94.2, z = 419.5, w = 12.3, h = 11.2, d = 14.8, rot = 5.075, tint = 1 },
	{ x = -818.6, z = -630.6, w = 21.8, h = 14.0, d = 19.8, rot = 2.502, tint = 8 },
	{ x = 104.3, z = 119.7, w = 23.4, h = 7.3, d = 18.2, rot = 6.195, tint = 3 },
	{ x = 921.4, z = -38.0, w = 11.1, h = 9.2, d = 16.6, rot = 2.709, tint = 5 },
	{ x = 401.9, z = 325.0, w = 19.8, h = 7.1, d = 20.0, rot = 0.949, tint = 6 },
	{ x = 847.6, z = 939.9, w = 13.7, h = 15.7, d = 18.8, rot = 1.654, tint = 3 },
	{ x = 1373.0, z = -252.9, w = 10.6, h = 6.4, d = 20.8, rot = 1.495, tint = 5 },
	{ x = -693.8, z = -40.6, w = 17.8, h = 14.2, d = 20.8, rot = 2.955, tint = 1 },
	{ x = -786.2, z = -533.8, w = 16.5, h = 15.9, d = 16.1, rot = 1.019, tint = 5 },
	{ x = -1221.6, z = 370.7, w = 15.8, h = 12.9, d = 16.2, rot = 1.198, tint = 7 },
	{ x = 304.3, z = -845.0, w = 16.6, h = 5.0, d = 21.8, rot = 5.757, tint = 9 },
	{ x = -53.2, z = 35.6, w = 15.2, h = 13.8, d = 15.6, rot = 0.773, tint = 7 },
	{ x = -360.6, z = -432.1, w = 24.5, h = 6.0, d = 17.8, rot = 4.761, tint = 1 },
	{ x = 36.6, z = 1477.0, w = 19.8, h = 6.2, d = 16.1, rot = 3.489, tint = 8 },
	{ x = -662.4, z = -925.2, w = 17.7, h = 15.3, d = 24.8, rot = 4.981, tint = 2 },
	{ x = 1299.0, z = -82.2, w = 25.1, h = 8.7, d = 17.1, rot = 4.384, tint = 8 },
	{ x = -170.8, z = 234.7, w = 18.7, h = 5.3, d = 21.5, rot = 5.125, tint = 0 },
	{ x = -925.7, z = -309.2, w = 24.4, h = 9.9, d = 14.4, rot = 5.867, tint = 5 },
	{ x = 903.8, z = -50.8, w = 14.3, h = 15.5, d = 23.9, rot = 1.784, tint = 9 },
	{ x = 296.4, z = 22.6, w = 15.0, h = 12.2, d = 14.0, rot = 3.324, tint = 1 },
	{ x = 354.3, z = -787.8, w = 12.7, h = 8.1, d = 24.7, rot = 3.994, tint = 8 },
	{ x = -1041.6, z = 801.1, w = 19.1, h = 6.8, d = 25.0, rot = 0.932, tint = 0 },
	{ x = 127.9, z = -573.1, w = 27.2, h = 12.4, d = 22.9, rot = 6.213, tint = 0 },
	{ x = -417.5, z = -479.5, w = 29.9, h = 14.0, d = 21.4, rot = 3.074, tint = 0 },
	{ x = -101.2, z = 712.2, w = 15.2, h = 6.5, d = 19.6, rot = 0.892, tint = 3 },
	{ x = -516.9, z = -861.5, w = 10.4, h = 5.3, d = 22.1, rot = 3.545, tint = 8 },
	{ x = -144.1, z = -138.4, w = 23.5, h = 7.9, d = 17.8, rot = 3.098, tint = 3 },
	{ x = 443.3, z = 1049.2, w = 19.3, h = 9.7, d = 17.3, rot = 5.493, tint = 2 },
	{ x = 808.5, z = -466.4, w = 26.4, h = 14.3, d = 14.5, rot = 6.009, tint = 8 },
	{ x = 493.9, z = 895.9, w = 14.7, h = 4.9, d = 25.6, rot = 3.03, tint = 8 },
	{ x = 1450.5, z = 120.7, w = 27.1, h = 11.4, d = 18.5, rot = 1.694, tint = 2 },
	{ x = 439.4, z = -142.3, w = 18.2, h = 12.4, d = 24.5, rot = 1.191, tint = 4 },
	{ x = 341.3, z = 1124.1, w = 28.4, h = 4.8, d = 24.0, rot = 3.793, tint = 3 },
	{ x = 297.1, z = 361.6, w = 18.5, h = 9.0, d = 25.6, rot = 5.727, tint = 9 },
	{ x = 1012.8, z = 12.2, w = 23.8, h = 10.7, d = 17.0, rot = 3.528, tint = 8 },
	{ x = -865.0, z = -323.0, w = 15.5, h = 5.4, d = 17.2, rot = 2.146, tint = 1 },
	{ x = -367.3, z = -606.8, w = 21.8, h = 4.9, d = 22.0, rot = 2.462, tint = 4 },
	{ x = 1177.0, z = -734.9, w = 18.3, h = 5.2, d = 20.9, rot = 4.672, tint = 6 },
	{ x = -580.1, z = -235.3, w = 29.0, h = 8.4, d = 20.7, rot = 5.89, tint = 1 },
	{ x = -104.4, z = -378.0, w = 19.9, h = 10.2, d = 18.9, rot = 1.749, tint = 8 },
	{ x = 869.7, z = 277.6, w = 21.4, h = 12.1, d = 17.4, rot = 5.513, tint = 8 },
	{ x = 706.7, z = 218.6, w = 21.2, h = 15.3, d = 21.7, rot = 0.24, tint = 7 },
	{ x = -856.4, z = -679.0, w = 22.0, h = 10.0, d = 18.6, rot = 1.425, tint = 8 },
	{ x = -484.4, z = -820.3, w = 20.2, h = 11.8, d = 16.2, rot = 3.453, tint = 6 },
	{ x = 105.4, z = -876.9, w = 22.2, h = 12.5, d = 16.4, rot = 2.501, tint = 0 },
	{ x = 197.8, z = -200.1, w = 25.4, h = 11.4, d = 21.6, rot = 2.389, tint = 7 },
	{ x = -924.9, z = 440.6, w = 14.1, h = 4.8, d = 15.7, rot = 4.849, tint = 3 },
	{ x = 118.7, z = 528.9, w = 14.9, h = 10.8, d = 14.8, rot = 1.128, tint = 2 },
	{ x = 12.8, z = -594.4, w = 11.2, h = 13.8, d = 14.3, rot = 2.228, tint = 4 },
	{ x = 1182.9, z = 457.5, w = 20.5, h = 12.8, d = 25.9, rot = 5.782, tint = 6 },
	{ x = -204.0, z = 80.9, w = 24.0, h = 4.9, d = 19.4, rot = 3.135, tint = 7 },
	{ x = 71.8, z = -309.8, w = 16.1, h = 8.4, d = 20.4, rot = 0.026, tint = 7 },
	{ x = -28.5, z = 267.0, w = 26.3, h = 13.8, d = 24.1, rot = 2.193, tint = 8 },
	{ x = -569.6, z = -699.5, w = 13.1, h = 15.9, d = 25.1, rot = 3.832, tint = 4 },
	{ x = -45.9, z = -134.8, w = 25.6, h = 11.0, d = 15.0, rot = 0.97, tint = 3 },
	{ x = 1164.2, z = 894.2, w = 15.9, h = 9.8, d = 25.5, rot = 4.224, tint = 8 },
	{ x = -347.6, z = 862.3, w = 29.7, h = 6.9, d = 17.3, rot = 5.076, tint = 3 },
	{ x = 29.3, z = 1479.7, w = 11.2, h = 13.9, d = 24.9, rot = 6.227, tint = 6 },
	{ x = 73.5, z = -268.9, w = 20.3, h = 9.8, d = 17.6, rot = 0.185, tint = 9 },
	{ x = -197.9, z = 768.1, w = 17.8, h = 5.5, d = 22.4, rot = 4.332, tint = 8 },
	{ x = -1017.5, z = 825.5, w = 24.3, h = 6.0, d = 22.0, rot = 1.225, tint = 0 },
	{ x = 66.6, z = -111.4, w = 23.6, h = 10.0, d = 20.9, rot = 1.325, tint = 8 },
	{ x = 370.8, z = -1029.7, w = 25.0, h = 6.6, d = 15.5, rot = 2.192, tint = 4 },
	{ x = 474.5, z = 64.9, w = 28.3, h = 4.1, d = 20.1, rot = 2.409, tint = 5 },
	{ x = 104.4, z = 207.7, w = 10.2, h = 15.7, d = 15.7, rot = 1.506, tint = 8 },
	{ x = -772.4, z = 647.4, w = 24.5, h = 5.5, d = 19.0, rot = 4.888, tint = 3 },
	{ x = -45.0, z = 116.6, w = 19.7, h = 9.6, d = 25.9, rot = 2.311, tint = 8 },
	{ x = 763.6, z = 148.4, w = 17.6, h = 12.9, d = 16.4, rot = 4.735, tint = 0 },
	{ x = -639.4, z = 677.8, w = 10.2, h = 5.0, d = 24.4, rot = 5.739, tint = 6 },
	{ x = -796.2, z = -967.8, w = 18.9, h = 10.3, d = 23.3, rot = 3.736, tint = 5 },
	{ x = -877.2, z = -549.3, w = 13.9, h = 13.9, d = 21.8, rot = 0.88, tint = 2 },
	{ x = 1093.5, z = -764.6, w = 28.2, h = 5.8, d = 15.8, rot = 2.945, tint = 9 },
	{ x = -174.7, z = -371.6, w = 10.6, h = 12.9, d = 14.7, rot = 0.066, tint = 4 },
	{ x = 143.4, z = 155.3, w = 29.1, h = 12.0, d = 15.3, rot = 3.229, tint = 7 },
	{ x = 301.1, z = 552.7, w = 13.8, h = 15.3, d = 17.0, rot = 5.22, tint = 9 },
	{ x = -164.8, z = -30.4, w = 20.7, h = 12.3, d = 21.4, rot = 4.744, tint = 5 },
	{ x = 313.9, z = 107.9, w = 24.7, h = 12.9, d = 21.3, rot = 2.915, tint = 8 },
}

D.DEBRIS_SPECS = {
	{ w = 2.8, h = 5.2, d = 5.9, pitch = 0.93, tint = 6 },
	{ w = 4.6, h = 5.4, d = 8.3, pitch = 0.82, tint = 0 },
	{ w = 1.4, h = 3.4, d = 2.1, pitch = 1.18, tint = 7 },
	{ w = 5.4, h = 3.3, d = 2.7, pitch = 0.96, tint = 5 },
	{ w = 6.3, h = 6.4, d = 5.0, pitch = 0.99, tint = 9 },
	{ w = 2.2, h = 2.3, d = 6.3, pitch = 1.28, tint = 8 },
	{ w = 1.7, h = 6.8, d = 2.8, pitch = 1.26, tint = 3 },
	{ w = 2.3, h = 5.0, d = 8.0, pitch = 1.13, tint = 8 },
	{ w = 7.0, h = 6.6, d = 5.1, pitch = 0.86, tint = 6 },
	{ w = 3.6, h = 3.9, d = 1.4, pitch = 0.82, tint = 6 },
	{ w = 1.9, h = 1.2, d = 6.5, pitch = 1.28, tint = 0 },
	{ w = 5.2, h = 5.8, d = 1.4, pitch = 1.22, tint = 9 },
	{ w = 5.9, h = 2.1, d = 5.0, pitch = 0.96, tint = 4 },
	{ w = 5.2, h = 1.1, d = 2.0, pitch = 1.03, tint = 7 },
	{ w = 7.9, h = 2.6, d = 8.4, pitch = 1.12, tint = 5 },
	{ w = 5.9, h = 1.9, d = 8.2, pitch = 1.16, tint = 8 },
	{ w = 1.8, h = 2.1, d = 2.5, pitch = 1.25, tint = 2 },
	{ w = 2.5, h = 2.2, d = 7.6, pitch = 0.83, tint = 9 },
	{ w = 4.6, h = 5.9, d = 5.5, pitch = 1.01, tint = 7 },
	{ w = 7.8, h = 1.1, d = 7.7, pitch = 0.83, tint = 8 },
	{ w = 6.9, h = 2.7, d = 5.9, pitch = 0.88, tint = 2 },
	{ w = 2.7, h = 1.7, d = 2.6, pitch = 1.09, tint = 5 },
	{ w = 5.5, h = 3.9, d = 6.3, pitch = 1.12, tint = 2 },
	{ w = 5.6, h = 4.2, d = 3.5, pitch = 0.84, tint = 5 },
	{ w = 2.2, h = 1.6, d = 4.0, pitch = 1.1, tint = 6 },
	{ w = 5.1, h = 5.3, d = 2.8, pitch = 0.93, tint = 8 },
	{ w = 1.5, h = 3.4, d = 5.2, pitch = 1.26, tint = 1 },
	{ w = 5.2, h = 6.9, d = 5.2, pitch = 1.23, tint = 4 },
	{ w = 2.5, h = 4.3, d = 4.6, pitch = 0.92, tint = 4 },
	{ w = 2.9, h = 3.5, d = 6.0, pitch = 0.81, tint = 3 },
	{ w = 4.5, h = 5.5, d = 4.6, pitch = 1.13, tint = 8 },
	{ w = 1.9, h = 4.3, d = 7.1, pitch = 0.94, tint = 4 },
	{ w = 3.5, h = 4.0, d = 5.2, pitch = 1.22, tint = 9 },
	{ w = 6.9, h = 4.2, d = 5.9, pitch = 1.29, tint = 7 },
	{ w = 6.3, h = 1.4, d = 1.4, pitch = 0.82, tint = 8 },
	{ w = 6.3, h = 3.3, d = 2.8, pitch = 1.1, tint = 2 },
	{ w = 6.8, h = 1.8, d = 2.1, pitch = 0.93, tint = 0 },
	{ w = 7.0, h = 5.7, d = 7.3, pitch = 0.99, tint = 5 },
	{ w = 1.9, h = 6.5, d = 2.3, pitch = 1.03, tint = 9 },
	{ w = 5.6, h = 6.9, d = 5.2, pitch = 1.3, tint = 5 },
	{ w = 7.4, h = 1.9, d = 7.7, pitch = 1.12, tint = 1 },
	{ w = 8.1, h = 4.5, d = 1.8, pitch = 1.25, tint = 9 },
	{ w = 5.8, h = 6.9, d = 2.4, pitch = 0.94, tint = 8 },
	{ w = 7.5, h = 2.8, d = 4.7, pitch = 1.03, tint = 5 },
	{ w = 6.6, h = 4.0, d = 6.5, pitch = 1.18, tint = 2 },
	{ w = 3.6, h = 2.5, d = 2.8, pitch = 1.1, tint = 9 },
	{ w = 3.8, h = 1.4, d = 2.4, pitch = 1.06, tint = 1 },
	{ w = 1.7, h = 2.4, d = 4.9, pitch = 1.11, tint = 8 },
	{ w = 6.6, h = 6.5, d = 8.3, pitch = 1.1, tint = 6 },
	{ w = 2.8, h = 3.7, d = 2.7, pitch = 0.94, tint = 4 },
	{ w = 3.4, h = 3.7, d = 4.5, pitch = 1.29, tint = 8 },
	{ w = 8.4, h = 3.5, d = 4.8, pitch = 1.09, tint = 3 },
	{ w = 5.0, h = 2.4, d = 5.4, pitch = 0.86, tint = 2 },
	{ w = 4.1, h = 1.4, d = 8.4, pitch = 1.17, tint = 0 },
	{ w = 6.1, h = 4.5, d = 8.4, pitch = 1.26, tint = 3 },
	{ w = 4.0, h = 6.5, d = 6.3, pitch = 1.13, tint = 2 },
	{ w = 3.9, h = 3.3, d = 6.0, pitch = 1.07, tint = 6 },
	{ w = 3.1, h = 1.3, d = 1.4, pitch = 1.25, tint = 0 },
	{ w = 8.2, h = 5.3, d = 2.2, pitch = 1.09, tint = 2 },
	{ w = 6.3, h = 2.9, d = 1.8, pitch = 1.22, tint = 3 },
	{ w = 4.9, h = 5.2, d = 4.2, pitch = 1.23, tint = 6 },
	{ w = 5.6, h = 2.6, d = 2.5, pitch = 1.13, tint = 4 },
	{ w = 5.7, h = 1.4, d = 4.4, pitch = 1.08, tint = 5 },
	{ w = 2.6, h = 5.1, d = 6.0, pitch = 1.14, tint = 3 },
	{ w = 1.7, h = 3.4, d = 3.3, pitch = 0.83, tint = 3 },
	{ w = 7.3, h = 5.0, d = 3.8, pitch = 0.91, tint = 0 },
	{ w = 5.0, h = 3.3, d = 8.1, pitch = 1.01, tint = 2 },
	{ w = 6.7, h = 1.1, d = 2.9, pitch = 1.26, tint = 2 },
	{ w = 1.9, h = 3.4, d = 5.5, pitch = 0.88, tint = 7 },
	{ w = 3.5, h = 1.7, d = 7.8, pitch = 0.81, tint = 2 },
	{ w = 4.8, h = 3.6, d = 3.9, pitch = 0.94, tint = 3 },
	{ w = 6.7, h = 1.6, d = 8.1, pitch = 1.01, tint = 3 },
	{ w = 2.2, h = 4.7, d = 2.1, pitch = 1.01, tint = 1 },
	{ w = 7.6, h = 6.1, d = 6.9, pitch = 0.92, tint = 2 },
	{ w = 4.9, h = 5.5, d = 8.0, pitch = 1.14, tint = 1 },
	{ w = 7.4, h = 1.4, d = 8.2, pitch = 0.99, tint = 6 },
	{ w = 1.5, h = 3.4, d = 5.4, pitch = 1.2, tint = 6 },
	{ w = 2.9, h = 5.5, d = 3.5, pitch = 1.02, tint = 9 },
	{ w = 4.8, h = 3.9, d = 5.3, pitch = 0.88, tint = 4 },
	{ w = 6.8, h = 4.7, d = 2.5, pitch = 0.92, tint = 2 },
	{ w = 7.6, h = 5.6, d = 7.3, pitch = 0.9, tint = 5 },
	{ w = 3.7, h = 3.9, d = 1.8, pitch = 1.09, tint = 4 },
	{ w = 5.4, h = 3.7, d = 8.1, pitch = 0.86, tint = 0 },
	{ w = 4.8, h = 6.4, d = 4.7, pitch = 1.02, tint = 1 },
	{ w = 2.5, h = 3.9, d = 7.0, pitch = 0.97, tint = 7 },
	{ w = 4.6, h = 1.5, d = 1.4, pitch = 0.97, tint = 8 },
	{ w = 6.5, h = 3.1, d = 2.2, pitch = 1.04, tint = 3 },
	{ w = 4.3, h = 2.2, d = 1.7, pitch = 1.05, tint = 4 },
	{ w = 5.3, h = 1.3, d = 6.8, pitch = 1.26, tint = 1 },
	{ w = 3.7, h = 6.2, d = 6.8, pitch = 0.98, tint = 1 },
	{ w = 5.7, h = 6.6, d = 4.7, pitch = 0.92, tint = 6 },
	{ w = 2.6, h = 2.0, d = 6.9, pitch = 1.28, tint = 5 },
	{ w = 6.4, h = 1.2, d = 6.9, pitch = 0.97, tint = 1 },
	{ w = 2.9, h = 2.0, d = 6.8, pitch = 1.15, tint = 8 },
	{ w = 2.0, h = 4.8, d = 6.1, pitch = 0.95, tint = 2 },
	{ w = 8.5, h = 5.6, d = 3.2, pitch = 0.98, tint = 5 },
	{ w = 5.6, h = 2.4, d = 5.6, pitch = 0.89, tint = 7 },
	{ w = 6.2, h = 3.4, d = 4.1, pitch = 1.12, tint = 4 },
	{ w = 5.8, h = 2.8, d = 2.4, pitch = 0.87, tint = 3 },
	{ w = 2.2, h = 5.4, d = 7.2, pitch = 1.1, tint = 2 },
	{ w = 1.5, h = 1.6, d = 1.7, pitch = 1.22, tint = 2 },
	{ w = 7.1, h = 5.1, d = 8.1, pitch = 1.06, tint = 9 },
	{ w = 2.2, h = 1.5, d = 2.4, pitch = 1.23, tint = 1 },
	{ w = 5.4, h = 1.5, d = 4.5, pitch = 0.91, tint = 7 },
	{ w = 1.4, h = 6.3, d = 6.3, pitch = 1.0, tint = 1 },
	{ w = 1.8, h = 3.0, d = 2.1, pitch = 1.22, tint = 0 },
	{ w = 3.8, h = 3.7, d = 2.7, pitch = 1.0, tint = 4 },
	{ w = 3.5, h = 1.3, d = 7.9, pitch = 1.04, tint = 1 },
	{ w = 5.0, h = 3.4, d = 5.5, pitch = 0.81, tint = 4 },
	{ w = 6.8, h = 5.4, d = 3.9, pitch = 1.27, tint = 5 },
	{ w = 3.4, h = 6.1, d = 4.0, pitch = 1.16, tint = 7 },
	{ w = 2.1, h = 5.2, d = 5.6, pitch = 0.98, tint = 2 },
	{ w = 7.6, h = 3.6, d = 7.4, pitch = 0.86, tint = 3 },
	{ w = 7.3, h = 5.5, d = 8.2, pitch = 0.98, tint = 9 },
	{ w = 7.1, h = 3.8, d = 5.3, pitch = 1.06, tint = 9 },
	{ w = 7.4, h = 2.8, d = 2.6, pitch = 0.91, tint = 7 },
	{ w = 6.9, h = 5.9, d = 3.9, pitch = 0.96, tint = 1 },
	{ w = 2.9, h = 6.4, d = 2.1, pitch = 1.01, tint = 2 },
	{ w = 7.2, h = 6.0, d = 2.5, pitch = 1.1, tint = 2 },
	{ w = 3.9, h = 5.0, d = 2.2, pitch = 1.26, tint = 2 },
	{ w = 6.2, h = 6.4, d = 3.1, pitch = 1.09, tint = 2 },
	{ w = 2.7, h = 1.3, d = 2.7, pitch = 1.04, tint = 9 },
	{ w = 5.0, h = 3.6, d = 1.8, pitch = 0.95, tint = 6 },
	{ w = 7.7, h = 5.8, d = 1.6, pitch = 1.06, tint = 3 },
	{ w = 3.8, h = 1.1, d = 5.6, pitch = 1.14, tint = 3 },
	{ w = 6.3, h = 5.4, d = 2.7, pitch = 1.19, tint = 1 },
	{ w = 1.6, h = 4.8, d = 2.1, pitch = 0.91, tint = 1 },
	{ w = 1.4, h = 1.9, d = 2.6, pitch = 0.9, tint = 9 },
	{ w = 5.7, h = 6.5, d = 2.7, pitch = 1.05, tint = 4 },
	{ w = 4.7, h = 2.9, d = 6.5, pitch = 0.93, tint = 7 },
	{ w = 3.8, h = 3.9, d = 3.4, pitch = 1.17, tint = 6 },
	{ w = 2.1, h = 3.2, d = 3.5, pitch = 0.94, tint = 8 },
	{ w = 4.2, h = 4.3, d = 5.6, pitch = 1.1, tint = 0 },
	{ w = 2.3, h = 4.8, d = 5.7, pitch = 1.09, tint = 3 },
	{ w = 3.7, h = 5.3, d = 6.8, pitch = 1.25, tint = 8 },
	{ w = 6.2, h = 3.0, d = 1.7, pitch = 0.96, tint = 7 },
	{ w = 5.9, h = 3.4, d = 8.2, pitch = 0.82, tint = 2 },
	{ w = 4.5, h = 1.8, d = 5.9, pitch = 1.03, tint = 6 },
	{ w = 6.8, h = 5.5, d = 1.6, pitch = 0.85, tint = 1 },
	{ w = 3.4, h = 3.4, d = 2.1, pitch = 0.93, tint = 2 },
	{ w = 6.2, h = 1.3, d = 3.6, pitch = 0.85, tint = 1 },
	{ w = 5.4, h = 4.9, d = 3.3, pitch = 1.21, tint = 9 },
	{ w = 4.4, h = 2.3, d = 8.4, pitch = 0.87, tint = 8 },
	{ w = 6.4, h = 4.9, d = 2.2, pitch = 1.26, tint = 4 },
	{ w = 7.8, h = 5.3, d = 2.6, pitch = 1.02, tint = 2 },
	{ w = 2.0, h = 4.1, d = 4.5, pitch = 1.28, tint = 0 },
	{ w = 3.2, h = 1.1, d = 8.3, pitch = 1.0, tint = 1 },
	{ w = 2.7, h = 5.5, d = 7.6, pitch = 1.0, tint = 5 },
	{ w = 5.1, h = 7.0, d = 4.1, pitch = 0.98, tint = 7 },
	{ w = 8.3, h = 4.9, d = 1.6, pitch = 1.28, tint = 3 },
	{ w = 5.5, h = 5.0, d = 7.6, pitch = 0.89, tint = 2 },
	{ w = 3.4, h = 1.6, d = 6.9, pitch = 1.28, tint = 0 },
	{ w = 5.2, h = 2.2, d = 2.2, pitch = 1.12, tint = 8 },
	{ w = 6.5, h = 6.2, d = 1.6, pitch = 0.95, tint = 3 },
	{ w = 4.9, h = 5.0, d = 6.7, pitch = 0.87, tint = 4 },
	{ w = 2.8, h = 6.3, d = 5.3, pitch = 1.15, tint = 7 },
	{ w = 1.3, h = 2.8, d = 5.0, pitch = 1.19, tint = 4 },
	{ w = 4.6, h = 5.6, d = 6.4, pitch = 0.82, tint = 3 },
	{ w = 2.4, h = 4.9, d = 3.4, pitch = 0.81, tint = 6 },
	{ w = 2.2, h = 5.8, d = 4.0, pitch = 0.9, tint = 5 },
	{ w = 6.4, h = 5.4, d = 2.4, pitch = 0.93, tint = 9 },
	{ w = 7.7, h = 3.9, d = 2.1, pitch = 1.17, tint = 9 },
	{ w = 6.0, h = 2.1, d = 2.9, pitch = 0.92, tint = 7 },
	{ w = 7.0, h = 4.1, d = 7.2, pitch = 1.01, tint = 1 },
	{ w = 2.3, h = 2.6, d = 7.7, pitch = 1.23, tint = 9 },
	{ w = 4.6, h = 3.8, d = 7.4, pitch = 1.28, tint = 7 },
	{ w = 7.0, h = 2.8, d = 5.7, pitch = 1.24, tint = 9 },
	{ w = 3.6, h = 2.3, d = 2.2, pitch = 1.22, tint = 8 },
	{ w = 4.3, h = 2.5, d = 1.2, pitch = 1.23, tint = 2 },
	{ w = 5.1, h = 2.7, d = 3.7, pitch = 1.14, tint = 1 },
	{ w = 4.9, h = 5.1, d = 3.5, pitch = 1.27, tint = 2 },
	{ w = 2.8, h = 6.4, d = 4.2, pitch = 1.11, tint = 4 },
	{ w = 1.9, h = 4.5, d = 2.1, pitch = 0.81, tint = 4 },
	{ w = 2.3, h = 4.4, d = 1.5, pitch = 0.99, tint = 1 },
	{ w = 2.3, h = 3.5, d = 4.1, pitch = 1.23, tint = 9 },
	{ w = 2.5, h = 2.6, d = 4.6, pitch = 1.16, tint = 1 },
	{ w = 7.6, h = 4.5, d = 8.1, pitch = 1.07, tint = 9 },
	{ w = 5.5, h = 5.3, d = 8.3, pitch = 0.89, tint = 7 },
	{ w = 1.8, h = 6.1, d = 6.5, pitch = 1.29, tint = 5 },
	{ w = 6.4, h = 6.2, d = 5.3, pitch = 1.26, tint = 8 },
	{ w = 1.7, h = 5.5, d = 6.9, pitch = 0.94, tint = 7 },
	{ w = 4.8, h = 4.3, d = 4.7, pitch = 1.06, tint = 6 },
	{ w = 6.1, h = 6.7, d = 5.6, pitch = 1.09, tint = 3 },
	{ w = 3.3, h = 3.0, d = 6.8, pitch = 1.29, tint = 3 },
	{ w = 1.7, h = 3.7, d = 2.1, pitch = 1.24, tint = 9 },
	{ w = 1.8, h = 1.6, d = 7.8, pitch = 1.23, tint = 4 },
	{ w = 8.4, h = 6.5, d = 3.6, pitch = 1.01, tint = 9 },
	{ w = 4.9, h = 4.8, d = 7.0, pitch = 1.19, tint = 4 },
	{ w = 2.5, h = 5.1, d = 7.3, pitch = 1.08, tint = 1 },
	{ w = 7.4, h = 3.6, d = 3.9, pitch = 1.21, tint = 4 },
	{ w = 7.7, h = 2.0, d = 1.7, pitch = 0.89, tint = 4 },
	{ w = 5.5, h = 5.0, d = 2.8, pitch = 1.07, tint = 5 },
	{ w = 3.1, h = 5.4, d = 1.3, pitch = 0.88, tint = 7 },
	{ w = 2.4, h = 4.6, d = 3.9, pitch = 1.01, tint = 9 },
	{ w = 4.0, h = 6.8, d = 2.8, pitch = 1.22, tint = 0 },
	{ w = 3.7, h = 4.7, d = 6.3, pitch = 0.81, tint = 6 },
	{ w = 1.7, h = 5.2, d = 1.3, pitch = 1.24, tint = 9 },
	{ w = 5.0, h = 2.1, d = 4.8, pitch = 1.13, tint = 7 },
	{ w = 5.3, h = 4.0, d = 6.5, pitch = 1.28, tint = 4 },
	{ w = 2.6, h = 2.6, d = 6.5, pitch = 0.94, tint = 7 },
	{ w = 6.8, h = 3.3, d = 2.0, pitch = 0.92, tint = 2 },
	{ w = 7.2, h = 1.1, d = 7.4, pitch = 1.27, tint = 0 },
	{ w = 1.9, h = 3.9, d = 7.4, pitch = 1.26, tint = 2 },
	{ w = 3.6, h = 6.2, d = 2.1, pitch = 0.97, tint = 1 },
	{ w = 7.1, h = 5.7, d = 1.3, pitch = 1.09, tint = 0 },
	{ w = 7.8, h = 3.3, d = 6.1, pitch = 0.9, tint = 4 },
	{ w = 6.1, h = 5.6, d = 4.5, pitch = 1.19, tint = 6 },
	{ w = 2.5, h = 3.3, d = 2.4, pitch = 1.18, tint = 2 },
	{ w = 8.2, h = 5.2, d = 3.7, pitch = 0.82, tint = 2 },
	{ w = 2.4, h = 2.3, d = 2.7, pitch = 0.96, tint = 0 },
	{ w = 4.7, h = 2.1, d = 5.4, pitch = 1.01, tint = 6 },
	{ w = 4.0, h = 2.3, d = 3.2, pitch = 0.9, tint = 1 },
	{ w = 4.2, h = 3.5, d = 3.6, pitch = 0.84, tint = 2 },
	{ w = 3.9, h = 1.8, d = 3.9, pitch = 1.19, tint = 9 },
	{ w = 4.8, h = 1.3, d = 2.2, pitch = 0.83, tint = 4 },
	{ w = 7.2, h = 4.6, d = 1.5, pitch = 0.82, tint = 5 },
	{ w = 1.9, h = 6.8, d = 5.5, pitch = 1.27, tint = 0 },
	{ w = 5.4, h = 2.2, d = 6.2, pitch = 1.19, tint = 0 },
	{ w = 1.4, h = 5.3, d = 4.4, pitch = 1.15, tint = 9 },
	{ w = 4.9, h = 1.1, d = 3.3, pitch = 1.23, tint = 3 },
	{ w = 5.2, h = 6.0, d = 7.7, pitch = 1.0, tint = 5 },
	{ w = 4.4, h = 4.9, d = 2.3, pitch = 1.25, tint = 5 },
	{ w = 3.0, h = 6.0, d = 3.2, pitch = 1.09, tint = 6 },
	{ w = 4.4, h = 2.4, d = 1.8, pitch = 0.94, tint = 0 },
	{ w = 8.4, h = 5.6, d = 7.0, pitch = 1.22, tint = 1 },
	{ w = 5.5, h = 1.9, d = 3.3, pitch = 1.02, tint = 8 },
	{ w = 2.1, h = 2.3, d = 4.5, pitch = 0.95, tint = 0 },
	{ w = 7.1, h = 1.0, d = 4.7, pitch = 1.17, tint = 6 },
	{ w = 4.4, h = 3.1, d = 7.3, pitch = 1.26, tint = 0 },
	{ w = 2.4, h = 2.6, d = 7.7, pitch = 1.08, tint = 7 },
	{ w = 4.2, h = 3.3, d = 7.3, pitch = 0.91, tint = 8 },
	{ w = 6.0, h = 6.6, d = 7.5, pitch = 1.14, tint = 2 },
	{ w = 4.9, h = 5.7, d = 3.9, pitch = 1.23, tint = 6 },
	{ w = 6.6, h = 1.6, d = 2.2, pitch = 1.13, tint = 7 },
	{ w = 5.9, h = 1.8, d = 1.5, pitch = 1.19, tint = 4 },
	{ w = 1.9, h = 1.5, d = 3.0, pitch = 1.24, tint = 7 },
	{ w = 6.5, h = 2.6, d = 6.5, pitch = 1.01, tint = 0 },
	{ w = 3.8, h = 5.6, d = 6.1, pitch = 0.84, tint = 5 },
	{ w = 1.5, h = 5.1, d = 7.2, pitch = 0.83, tint = 0 },
	{ w = 7.5, h = 5.6, d = 2.5, pitch = 1.0, tint = 7 },
	{ w = 8.3, h = 5.3, d = 5.5, pitch = 1.08, tint = 6 },
	{ w = 8.1, h = 5.0, d = 7.7, pitch = 1.29, tint = 0 },
	{ w = 1.3, h = 6.5, d = 4.9, pitch = 1.25, tint = 0 },
	{ w = 1.9, h = 5.2, d = 4.2, pitch = 1.21, tint = 9 },
	{ w = 7.1, h = 5.4, d = 4.4, pitch = 1.17, tint = 0 },
	{ w = 3.7, h = 6.8, d = 7.2, pitch = 1.05, tint = 0 },
	{ w = 6.1, h = 5.9, d = 5.3, pitch = 1.01, tint = 7 },
	{ w = 8.0, h = 2.0, d = 7.3, pitch = 1.2, tint = 7 },
	{ w = 5.7, h = 3.9, d = 2.6, pitch = 0.9, tint = 5 },
	{ w = 6.3, h = 2.8, d = 4.9, pitch = 1.09, tint = 2 },
	{ w = 5.6, h = 6.0, d = 6.8, pitch = 0.81, tint = 4 },
	{ w = 2.8, h = 6.6, d = 6.9, pitch = 1.09, tint = 1 },
	{ w = 7.0, h = 3.8, d = 7.4, pitch = 0.83, tint = 2 },
	{ w = 6.2, h = 3.4, d = 2.9, pitch = 1.15, tint = 2 },
	{ w = 2.8, h = 6.8, d = 7.0, pitch = 0.91, tint = 5 },
	{ w = 5.7, h = 2.0, d = 4.4, pitch = 0.84, tint = 7 },
	{ w = 2.4, h = 1.8, d = 4.0, pitch = 1.27, tint = 2 },
	{ w = 2.4, h = 6.9, d = 7.1, pitch = 0.93, tint = 5 },
	{ w = 6.7, h = 6.7, d = 3.3, pitch = 1.12, tint = 5 },
	{ w = 2.2, h = 3.6, d = 3.3, pitch = 0.89, tint = 5 },
	{ w = 5.3, h = 3.9, d = 1.6, pitch = 1.19, tint = 1 },
	{ w = 5.8, h = 2.3, d = 7.0, pitch = 1.3, tint = 6 },
	{ w = 1.9, h = 5.9, d = 3.1, pitch = 1.1, tint = 4 },
	{ w = 5.4, h = 6.9, d = 1.8, pitch = 1.06, tint = 6 },
	{ w = 5.5, h = 5.9, d = 5.1, pitch = 1.06, tint = 2 },
	{ w = 5.9, h = 2.7, d = 5.7, pitch = 0.98, tint = 5 },
	{ w = 8.3, h = 4.7, d = 4.6, pitch = 1.07, tint = 2 },
	{ w = 1.7, h = 3.6, d = 2.1, pitch = 1.16, tint = 1 },
	{ w = 3.6, h = 5.4, d = 1.3, pitch = 1.3, tint = 0 },
	{ w = 4.7, h = 5.6, d = 6.9, pitch = 0.91, tint = 1 },
	{ w = 7.0, h = 2.5, d = 5.8, pitch = 0.88, tint = 9 },
	{ w = 1.6, h = 3.1, d = 3.7, pitch = 0.97, tint = 4 },
	{ w = 4.1, h = 5.7, d = 7.6, pitch = 1.26, tint = 0 },
	{ w = 3.5, h = 3.4, d = 5.2, pitch = 1.1, tint = 3 },
	{ w = 5.4, h = 3.7, d = 8.4, pitch = 1.08, tint = 6 },
	{ w = 3.9, h = 3.5, d = 3.5, pitch = 1.3, tint = 7 },
	{ w = 5.4, h = 4.4, d = 7.5, pitch = 1.23, tint = 9 },
	{ w = 3.3, h = 2.8, d = 4.4, pitch = 1.24, tint = 8 },
	{ w = 5.3, h = 4.1, d = 7.6, pitch = 0.98, tint = 5 },
	{ w = 2.6, h = 2.8, d = 4.7, pitch = 1.13, tint = 8 },
	{ w = 2.6, h = 3.6, d = 3.5, pitch = 0.85, tint = 0 },
	{ w = 6.2, h = 1.3, d = 6.5, pitch = 1.29, tint = 7 },
	{ w = 4.3, h = 3.8, d = 5.5, pitch = 1.02, tint = 4 },
	{ w = 7.4, h = 3.8, d = 4.8, pitch = 0.99, tint = 6 },
	{ w = 1.9, h = 3.0, d = 2.7, pitch = 1.13, tint = 9 },
	{ w = 1.5, h = 4.1, d = 5.6, pitch = 1.11, tint = 0 },
	{ w = 1.3, h = 4.0, d = 8.5, pitch = 0.94, tint = 4 },
	{ w = 1.8, h = 3.7, d = 1.6, pitch = 0.9, tint = 9 },
	{ w = 2.0, h = 4.0, d = 7.8, pitch = 1.28, tint = 2 },
	{ w = 1.8, h = 1.6, d = 4.7, pitch = 0.89, tint = 7 },
	{ w = 5.9, h = 5.0, d = 4.7, pitch = 1.27, tint = 9 },
	{ w = 7.4, h = 4.8, d = 4.9, pitch = 1.25, tint = 6 },
	{ w = 6.4, h = 5.0, d = 6.5, pitch = 1.05, tint = 2 },
	{ w = 3.9, h = 5.0, d = 1.3, pitch = 1.07, tint = 3 },
	{ w = 3.4, h = 2.0, d = 7.8, pitch = 0.97, tint = 8 },
	{ w = 2.0, h = 6.3, d = 7.9, pitch = 0.89, tint = 9 },
	{ w = 5.1, h = 6.5, d = 3.1, pitch = 1.05, tint = 2 },
	{ w = 4.2, h = 5.4, d = 2.5, pitch = 1.04, tint = 2 },
	{ w = 4.4, h = 2.0, d = 2.5, pitch = 1.18, tint = 5 },
	{ w = 2.7, h = 5.6, d = 4.8, pitch = 0.98, tint = 9 },
	{ w = 7.4, h = 1.1, d = 8.0, pitch = 1.21, tint = 0 },
	{ w = 7.5, h = 4.1, d = 3.9, pitch = 1.09, tint = 3 },
	{ w = 1.5, h = 1.3, d = 6.5, pitch = 1.27, tint = 1 },
	{ w = 7.8, h = 2.4, d = 6.3, pitch = 1.15, tint = 2 },
	{ w = 5.4, h = 6.6, d = 3.3, pitch = 0.87, tint = 0 },
	{ w = 6.8, h = 4.2, d = 7.6, pitch = 1.01, tint = 7 },
	{ w = 2.5, h = 1.8, d = 1.4, pitch = 1.06, tint = 3 },
	{ w = 7.7, h = 1.2, d = 4.3, pitch = 1.14, tint = 2 },
	{ w = 4.0, h = 3.6, d = 8.5, pitch = 1.17, tint = 5 },
	{ w = 7.5, h = 4.2, d = 7.9, pitch = 0.81, tint = 4 },
	{ w = 2.1, h = 2.3, d = 4.3, pitch = 0.84, tint = 8 },
	{ w = 8.4, h = 2.9, d = 7.2, pitch = 1.14, tint = 1 },
	{ w = 8.0, h = 3.6, d = 8.2, pitch = 1.27, tint = 5 },
	{ w = 7.5, h = 5.2, d = 4.9, pitch = 1.25, tint = 9 },
	{ w = 7.4, h = 2.8, d = 1.9, pitch = 1.12, tint = 7 },
	{ w = 5.5, h = 5.3, d = 3.2, pitch = 1.3, tint = 7 },
	{ w = 7.6, h = 4.2, d = 1.3, pitch = 1.26, tint = 6 },
	{ w = 6.2, h = 5.8, d = 5.1, pitch = 0.93, tint = 7 },
	{ w = 1.8, h = 1.4, d = 8.1, pitch = 1.22, tint = 3 },
	{ w = 2.7, h = 1.9, d = 6.3, pitch = 0.98, tint = 2 },
	{ w = 6.3, h = 4.6, d = 6.0, pitch = 0.84, tint = 5 },
	{ w = 5.2, h = 5.0, d = 2.9, pitch = 1.05, tint = 3 },
	{ w = 8.4, h = 4.4, d = 7.8, pitch = 1.17, tint = 4 },
	{ w = 5.9, h = 5.3, d = 2.5, pitch = 1.24, tint = 8 },
	{ w = 7.3, h = 2.3, d = 8.0, pitch = 0.8, tint = 7 },
	{ w = 2.3, h = 6.6, d = 8.4, pitch = 1.02, tint = 7 },
	{ w = 8.1, h = 5.3, d = 5.4, pitch = 0.98, tint = 5 },
	{ w = 3.0, h = 3.3, d = 6.5, pitch = 0.82, tint = 7 },
	{ w = 2.7, h = 5.8, d = 5.4, pitch = 1.09, tint = 9 },
	{ w = 4.8, h = 1.0, d = 3.1, pitch = 1.11, tint = 5 },
	{ w = 5.6, h = 5.8, d = 7.2, pitch = 0.9, tint = 8 },
	{ w = 4.6, h = 6.8, d = 6.5, pitch = 0.87, tint = 6 },
	{ w = 4.9, h = 1.2, d = 6.1, pitch = 1.08, tint = 6 },
	{ w = 3.2, h = 3.8, d = 5.3, pitch = 1.06, tint = 5 },
	{ w = 6.3, h = 3.9, d = 4.5, pitch = 1.01, tint = 8 },
	{ w = 6.6, h = 4.9, d = 7.4, pitch = 0.9, tint = 4 },
	{ w = 4.2, h = 2.8, d = 5.7, pitch = 1.05, tint = 2 },
	{ w = 5.4, h = 1.2, d = 1.6, pitch = 1.05, tint = 8 },
	{ w = 8.4, h = 6.5, d = 6.8, pitch = 0.95, tint = 2 },
	{ w = 3.2, h = 1.8, d = 8.3, pitch = 1.24, tint = 6 },
	{ w = 5.2, h = 2.2, d = 2.1, pitch = 0.8, tint = 0 },
	{ w = 3.9, h = 4.3, d = 6.4, pitch = 0.88, tint = 3 },
	{ w = 3.9, h = 4.4, d = 4.7, pitch = 0.93, tint = 8 },
	{ w = 1.5, h = 6.9, d = 1.3, pitch = 0.99, tint = 4 },
	{ w = 2.2, h = 5.0, d = 5.4, pitch = 1.01, tint = 5 },
	{ w = 3.5, h = 1.1, d = 4.7, pitch = 0.97, tint = 9 },
	{ w = 4.2, h = 4.2, d = 7.8, pitch = 0.94, tint = 4 },
	{ w = 5.6, h = 5.6, d = 7.2, pitch = 0.93, tint = 7 },
	{ w = 1.2, h = 5.4, d = 6.1, pitch = 0.85, tint = 1 },
	{ w = 5.8, h = 5.8, d = 5.1, pitch = 1.16, tint = 5 },
	{ w = 8.4, h = 2.5, d = 6.4, pitch = 1.03, tint = 0 },
	{ w = 6.4, h = 4.0, d = 6.5, pitch = 0.81, tint = 3 },
	{ w = 6.9, h = 2.2, d = 4.4, pitch = 1.23, tint = 2 },
	{ w = 3.0, h = 4.0, d = 4.0, pitch = 1.19, tint = 4 },
	{ w = 3.4, h = 3.4, d = 6.7, pitch = 1.04, tint = 9 },
	{ w = 4.2, h = 6.6, d = 6.0, pitch = 1.05, tint = 9 },
	{ w = 4.5, h = 3.1, d = 2.5, pitch = 1.01, tint = 7 },
	{ w = 3.0, h = 3.6, d = 6.3, pitch = 0.97, tint = 9 },
	{ w = 4.8, h = 1.7, d = 2.7, pitch = 1.17, tint = 2 },
	{ w = 2.6, h = 1.5, d = 2.6, pitch = 0.89, tint = 9 },
}


-- ============================================================
-- W.detail — мелкая детализация мира (бюджет 210 партов)
-- ============================================================

W.detailStats = { parts = 0 }

local function detailPart(size, cframe, tint, name, material)
	local part = W.make({
		Name = name,
		Size = size,
		Material = material or dressMat(tint),
		Color = dressColor(tint),
		CFrame = cframe,
	})
	part.CastShadow = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	W.detailStats.parts = W.detailStats.parts + 1
	return part
end

function W.detailRubble(budget)
	local list = W.BANK.rubble
	for i = 1, #list, 12 do
		if W.detailStats.parts >= budget then
			return
		end
		local e = list[i]
		local pos = W.origin + Vector3.new(e.x, e.h * 0.5 - 2, e.z)
		local tilt = CFrame.Angles(F.rand(-0.22, 0.22), e.rot, F.rand(-0.22, 0.22))
		detailPart(Vector3.new(e.w, e.h, e.d), CFrame.new(pos) * tilt, e.tint, "detailRubble" .. tostring(i))
	end
end

function W.detailSlag(budget)
	local list = W.BANK.slag
	for i = 1, #list, 11 do
		if W.detailStats.parts >= budget then
			return
		end
		local e = list[i]
		local pos = W.origin + Vector3.new(e.x, 1.2, e.z)
		local part = detailPart(Vector3.new(e.w, e.h, e.d), CFrame.new(pos) * CFrame.Angles(0, e.rot, 0), e.tint, "detailSlag" .. tostring(i), Enum.Material.CrackedLava)
		part.Color = Color3.fromRGB(F.randInt(22, 40), F.randInt(18, 30), F.randInt(16, 26))
	end
end

function W.detailCracks(budget)
	local list = W.BANK.cracks
	for i = 1, #list, 18 do
		if W.detailStats.parts >= budget then
			return
		end
		local e = list[i]
		local pos = W.origin + Vector3.new(e.x, 0.8, e.z)
		local part = detailPart(Vector3.new(e.len, 0.5, e.w), CFrame.new(pos) * CFrame.Angles(0, e.rot, 0), 0, "detailCrack" .. tostring(i), Enum.Material.Neon)
		part.Color = F.pick({ PAL.lava, PAL.lavaDeep, PAL.crack })
		part.Transparency = 0.18
	end
end

function W.detailStairs(budget)
	local list = W.BANK.stairs
	for i = 1, #list, 15 do
		if W.detailStats.parts + 3 > budget then
			return
		end
		local e = list[i]
		local base = W.origin + Vector3.new(e.x, 0, e.z)
		for step = 0, 2 do
			local y = e.h * 0.5 + step * e.h * 0.5
			local size = Vector3.new(e.w - step * 2.4, e.h * 0.5, e.d)
			local offset = Vector3.new(0, y, step * e.d * 0.28)
			detailPart(size, CFrame.new(base + offset) * CFrame.Angles(0, e.rot, 0), e.tint, "detailStair" .. tostring(i) .. "_" .. tostring(step))
		end
	end
end

function W.detail()
	if W.detailed or not W.folder then
		return
	end
	W.detailed = true
	W.detailStats.parts = 0
	local budget = 214
	W.detailRubble(budget)
	W.detailSlag(budget)
	W.detailCracks(budget)
	W.detailStairs(budget)
end
-- ============================================================
-- DOZA METEOR v3 // SKY SYSTEM
-- 48 пресетов неба: час, туман, атмосфера, облака, свет, грейд.
-- Пресеты применяются SKY.apply() на старте, ударе и в новом мире.
-- ============================================================

SKY = {}
SKY.PRESETS = {
	{
		name = "dawn_1",
		clock = 11.38,
		brightness = 0.92,
		fogStart = 220,
		fogEnd = 6187,
		fog = Color3.fromRGB(122, 89, 129),
		atmosDensity = 0.28,
		atmosHaze = 1.16,
		atmosGlow = 0.10,
		atmosGlare = 0.15,
		cloudCover = 0.31,
		cloudDensity = 0.72,
		cloudColor = Color3.fromRGB(205, 220, 222),
		cloudShadows = true,
		exposure = -0.04,
		bloomIntensity = 0.42,
		bloomSize = 47.1,
		bloomThreshold = 1.00,
		ccBrightness = -0.02,
		ccContrast = 0.06,
		ccSaturation = -0.20,
	},
	{
		name = "dawn_2",
		clock = 10.43,
		brightness = 1.34,
		fogStart = 655,
		fogEnd = 19937,
		fog = Color3.fromRGB(134, 123, 140),
		atmosDensity = 0.19,
		atmosHaze = 2.10,
		atmosGlow = 0.09,
		atmosGlare = 0.03,
		cloudCover = 0.64,
		cloudDensity = 0.70,
		cloudColor = Color3.fromRGB(209, 228, 151),
		cloudShadows = true,
		exposure = 0.09,
		bloomIntensity = 1.35,
		bloomSize = 44.2,
		bloomThreshold = 1.38,
		ccBrightness = 0.01,
		ccContrast = 0.22,
		ccSaturation = 0.22,
	},
	{
		name = "morning_1",
		clock = 11.08,
		brightness = 1.74,
		fogStart = 997,
		fogEnd = 10924,
		fog = Color3.fromRGB(134, 151, 144),
		atmosDensity = 0.36,
		atmosHaze = 3.47,
		atmosGlow = 0.21,
		atmosGlare = 0.22,
		cloudCover = 0.41,
		cloudDensity = 0.42,
		cloudColor = Color3.fromRGB(184, 187, 182),
		cloudShadows = true,
		exposure = 0.19,
		bloomIntensity = 0.67,
		bloomSize = 18.0,
		bloomThreshold = 1.11,
		ccBrightness = -0.01,
		ccContrast = 0.16,
		ccSaturation = 0.01,
	},
	{
		name = "morning_2",
		clock = 6.10,
		brightness = 1.30,
		fogStart = 427,
		fogEnd = 22550,
		fog = Color3.fromRGB(126, 99, 136),
		atmosDensity = 0.28,
		atmosHaze = 3.09,
		atmosGlow = 0.23,
		atmosGlare = 0.07,
		cloudCover = 0.69,
		cloudDensity = 0.55,
		cloudColor = Color3.fromRGB(227, 209, 160),
		cloudShadows = true,
		exposure = 0.04,
		bloomIntensity = 1.08,
		bloomSize = 31.4,
		bloomThreshold = 1.31,
		ccBrightness = -0.07,
		ccContrast = 0.07,
		ccSaturation = 0.05,
	},
	{
		name = "noon_1",
		clock = 16.98,
		brightness = 1.53,
		fogStart = 988,
		fogEnd = 13982,
		fog = Color3.fromRGB(97, 93, 87),
		atmosDensity = 0.23,
		atmosHaze = 1.70,
		atmosGlow = 0.18,
		atmosGlare = 0.09,
		cloudCover = 0.44,
		cloudDensity = 0.84,
		cloudColor = Color3.fromRGB(226, 184, 182),
		cloudShadows = false,
		exposure = 0.07,
		bloomIntensity = 1.29,
		bloomSize = 47.0,
		bloomThreshold = 1.26,
		ccBrightness = -0.02,
		ccContrast = 0.28,
		ccSaturation = -0.22,
	},
	{
		name = "noon_2",
		clock = 14.87,
		brightness = 2.45,
		fogStart = 260,
		fogEnd = 15922,
		fog = Color3.fromRGB(96, 139, 75),
		atmosDensity = 0.37,
		atmosHaze = 2.14,
		atmosGlow = 0.19,
		atmosGlare = 0.01,
		cloudCover = 0.31,
		cloudDensity = 0.66,
		cloudColor = Color3.fromRGB(202, 165, 183),
		cloudShadows = false,
		exposure = 0.03,
		bloomIntensity = 0.41,
		bloomSize = 32.5,
		bloomThreshold = 0.96,
		ccBrightness = -0.07,
		ccContrast = 0.19,
		ccSaturation = 0.22,
	},
	{
		name = "heat_1",
		clock = 9.94,
		brightness = 1.76,
		fogStart = 640,
		fogEnd = 14811,
		fog = Color3.fromRGB(141, 109, 91),
		atmosDensity = 0.13,
		atmosHaze = 2.84,
		atmosGlow = 0.23,
		atmosGlare = 0.19,
		cloudCover = 0.40,
		cloudDensity = 0.84,
		cloudColor = Color3.fromRGB(227, 203, 202),
		cloudShadows = false,
		exposure = 0.04,
		bloomIntensity = 0.49,
		bloomSize = 25.4,
		bloomThreshold = 1.32,
		ccBrightness = 0.02,
		ccContrast = 0.16,
		ccSaturation = 0.09,
	},
	{
		name = "heat_2",
		clock = 15.25,
		brightness = 2.38,
		fogStart = 1116,
		fogEnd = 9273,
		fog = Color3.fromRGB(127, 144, 119),
		atmosDensity = 0.25,
		atmosHaze = 1.85,
		atmosGlow = 0.14,
		atmosGlare = 0.20,
		cloudCover = 0.75,
		cloudDensity = 0.26,
		cloudColor = Color3.fromRGB(235, 163, 216),
		cloudShadows = false,
		exposure = 0.04,
		bloomIntensity = 0.31,
		bloomSize = 35.4,
		bloomThreshold = 0.74,
		ccBrightness = 0.00,
		ccContrast = 0.02,
		ccSaturation = 0.16,
	},
	{
		name = "golden_1",
		clock = 17.04,
		brightness = 3.06,
		fogStart = 835,
		fogEnd = 17728,
		fog = Color3.fromRGB(109, 108, 109),
		atmosDensity = 0.17,
		atmosHaze = 0.84,
		atmosGlow = 0.14,
		atmosGlare = 0.06,
		cloudCover = 0.60,
		cloudDensity = 0.21,
		cloudColor = Color3.fromRGB(206, 186, 152),
		cloudShadows = false,
		exposure = 0.11,
		bloomIntensity = 0.53,
		bloomSize = 16.3,
		bloomThreshold = 0.78,
		ccBrightness = -0.04,
		ccContrast = 0.14,
		ccSaturation = -0.24,
	},
	{
		name = "golden_2",
		clock = 12.05,
		brightness = 1.46,
		fogStart = 887,
		fogEnd = 13671,
		fog = Color3.fromRGB(122, 87, 71),
		atmosDensity = 0.28,
		atmosHaze = 2.01,
		atmosGlow = 0.10,
		atmosGlare = 0.12,
		cloudCover = 0.42,
		cloudDensity = 0.79,
		cloudColor = Color3.fromRGB(199, 208, 208),
		cloudShadows = true,
		exposure = 0.10,
		bloomIntensity = 1.33,
		bloomSize = 27.1,
		bloomThreshold = 1.35,
		ccBrightness = 0.03,
		ccContrast = 0.20,
		ccSaturation = -0.09,
	},
	{
		name = "sunsetPre_1",
		clock = 15.17,
		brightness = 1.27,
		fogStart = 291,
		fogEnd = 12857,
		fog = Color3.fromRGB(131, 146, 125),
		atmosDensity = 0.20,
		atmosHaze = 2.49,
		atmosGlow = 0.22,
		atmosGlare = 0.12,
		cloudCover = 0.49,
		cloudDensity = 0.85,
		cloudColor = Color3.fromRGB(203, 225, 167),
		cloudShadows = true,
		exposure = -0.06,
		bloomIntensity = 0.37,
		bloomSize = 32.8,
		bloomThreshold = 1.01,
		ccBrightness = -0.01,
		ccContrast = 0.07,
		ccSaturation = 0.05,
	},
	{
		name = "sunsetPre_2",
		clock = 8.10,
		brightness = 1.03,
		fogStart = 842,
		fogEnd = 13986,
		fog = Color3.fromRGB(141, 125, 120),
		atmosDensity = 0.33,
		atmosHaze = 3.21,
		atmosGlow = 0.25,
		atmosGlare = 0.28,
		cloudCover = 0.35,
		cloudDensity = 0.47,
		cloudColor = Color3.fromRGB(189, 214, 159),
		cloudShadows = false,
		exposure = 0.05,
		bloomIntensity = 0.87,
		bloomSize = 22.6,
		bloomThreshold = 0.97,
		ccBrightness = 0.08,
		ccContrast = 0.23,
		ccSaturation = 0.04,
	},
	{
		name = "sunset_1",
		clock = 13.83,
		brightness = 3.01,
		fogStart = 1141,
		fogEnd = 20408,
		fog = Color3.fromRGB(133, 95, 147),
		atmosDensity = 0.31,
		atmosHaze = 1.63,
		atmosGlow = 0.03,
		atmosGlare = 0.03,
		cloudCover = 0.52,
		cloudDensity = 0.29,
		cloudColor = Color3.fromRGB(211, 196, 162),
		cloudShadows = false,
		exposure = 0.05,
		bloomIntensity = 0.47,
		bloomSize = 36.4,
		bloomThreshold = 1.19,
		ccBrightness = -0.01,
		ccContrast = 0.18,
		ccSaturation = -0.07,
	},
	{
		name = "sunset_2",
		clock = 13.80,
		brightness = 2.24,
		fogStart = 579,
		fogEnd = 18752,
		fog = Color3.fromRGB(125, 146, 111),
		atmosDensity = 0.34,
		atmosHaze = 1.23,
		atmosGlow = 0.06,
		atmosGlare = 0.07,
		cloudCover = 0.51,
		cloudDensity = 0.43,
		cloudColor = Color3.fromRGB(233, 200, 211),
		cloudShadows = false,
		exposure = 0.19,
		bloomIntensity = 0.56,
		bloomSize = 45.2,
		bloomThreshold = 1.18,
		ccBrightness = 0.07,
		ccContrast = 0.24,
		ccSaturation = -0.13,
	},
	{
		name = "dusk_1",
		clock = 15.95,
		brightness = 1.38,
		fogStart = 986,
		fogEnd = 15334,
		fog = Color3.fromRGB(116, 94, 96),
		atmosDensity = 0.35,
		atmosHaze = 1.38,
		atmosGlow = 0.24,
		atmosGlare = 0.01,
		cloudCover = 0.72,
		cloudDensity = 0.28,
		cloudColor = Color3.fromRGB(193, 172, 180),
		cloudShadows = true,
		exposure = 0.02,
		bloomIntensity = 0.46,
		bloomSize = 36.5,
		bloomThreshold = 1.06,
		ccBrightness = 0.08,
		ccContrast = 0.29,
		ccSaturation = 0.24,
	},
	{
		name = "dusk_2",
		clock = 17.10,
		brightness = 1.49,
		fogStart = 70,
		fogEnd = 19208,
		fog = Color3.fromRGB(145, 103, 113),
		atmosDensity = 0.39,
		atmosHaze = 3.46,
		atmosGlow = 0.11,
		atmosGlare = 0.14,
		cloudCover = 0.54,
		cloudDensity = 0.71,
		cloudColor = Color3.fromRGB(237, 220, 207),
		cloudShadows = true,
		exposure = 0.08,
		bloomIntensity = 1.24,
		bloomSize = 33.7,
		bloomThreshold = 1.17,
		ccBrightness = -0.07,
		ccContrast = 0.15,
		ccSaturation = -0.22,
	},
	{
		name = "twilight_1",
		clock = 18.67,
		brightness = 2.82,
		fogStart = 667,
		fogEnd = 9983,
		fog = Color3.fromRGB(177, 130, 87),
		atmosDensity = 0.34,
		atmosHaze = 3.49,
		atmosGlow = 0.27,
		atmosGlare = 0.15,
		cloudCover = 0.70,
		cloudDensity = 0.69,
		cloudColor = Color3.fromRGB(235, 211, 178),
		cloudShadows = true,
		exposure = 0.20,
		bloomIntensity = 1.44,
		bloomSize = 47.7,
		bloomThreshold = 0.96,
		ccBrightness = -0.02,
		ccContrast = 0.25,
		ccSaturation = 0.06,
	},
	{
		name = "twilight_2",
		clock = 12.03,
		brightness = 1.02,
		fogStart = 665,
		fogEnd = 16013,
		fog = Color3.fromRGB(137, 133, 141),
		atmosDensity = 0.39,
		atmosHaze = 2.36,
		atmosGlow = 0.06,
		atmosGlare = 0.11,
		cloudCover = 0.86,
		cloudDensity = 0.85,
		cloudColor = Color3.fromRGB(234, 162, 150),
		cloudShadows = false,
		exposure = 0.12,
		bloomIntensity = 0.36,
		bloomSize = 22.3,
		bloomThreshold = 1.17,
		ccBrightness = 0.05,
		ccContrast = 0.29,
		ccSaturation = 0.16,
	},
	{
		name = "nightPre_1",
		clock = 8.78,
		brightness = 2.28,
		fogStart = 1144,
		fogEnd = 8357,
		fog = Color3.fromRGB(159, 150, 142),
		atmosDensity = 0.28,
		atmosHaze = 0.72,
		atmosGlow = 0.24,
		atmosGlare = 0.25,
		cloudCover = 0.46,
		cloudDensity = 0.36,
		cloudColor = Color3.fromRGB(203, 185, 158),
		cloudShadows = true,
		exposure = 0.04,
		bloomIntensity = 0.69,
		bloomSize = 27.2,
		bloomThreshold = 1.05,
		ccBrightness = -0.05,
		ccContrast = 0.16,
		ccSaturation = -0.22,
	},
	{
		name = "nightPre_2",
		clock = 11.28,
		brightness = 1.48,
		fogStart = 976,
		fogEnd = 14629,
		fog = Color3.fromRGB(162, 109, 134),
		atmosDensity = 0.27,
		atmosHaze = 3.57,
		atmosGlow = 0.02,
		atmosGlare = 0.23,
		cloudCover = 0.46,
		cloudDensity = 0.59,
		cloudColor = Color3.fromRGB(225, 200, 158),
		cloudShadows = true,
		exposure = -0.03,
		bloomIntensity = 0.91,
		bloomSize = 37.9,
		bloomThreshold = 1.14,
		ccBrightness = 0.02,
		ccContrast = 0.28,
		ccSaturation = 0.18,
	},
	{
		name = "night_1",
		clock = 18.71,
		brightness = 0.92,
		fogStart = 457,
		fogEnd = 19898,
		fog = Color3.fromRGB(171, 158, 90),
		atmosDensity = 0.19,
		atmosHaze = 3.38,
		atmosGlow = 0.07,
		atmosGlare = 0.17,
		cloudCover = 0.33,
		cloudDensity = 0.46,
		cloudColor = Color3.fromRGB(231, 211, 157),
		cloudShadows = false,
		exposure = 0.14,
		bloomIntensity = 0.81,
		bloomSize = 22.5,
		bloomThreshold = 1.08,
		ccBrightness = -0.02,
		ccContrast = 0.22,
		ccSaturation = 0.23,
	},
	{
		name = "night_2",
		clock = 8.30,
		brightness = 2.13,
		fogStart = 80,
		fogEnd = 20565,
		fog = Color3.fromRGB(111, 98, 102),
		atmosDensity = 0.35,
		atmosHaze = 0.64,
		atmosGlow = 0.12,
		atmosGlare = 0.05,
		cloudCover = 0.82,
		cloudDensity = 0.80,
		cloudColor = Color3.fromRGB(187, 180, 225),
		cloudShadows = false,
		exposure = -0.06,
		bloomIntensity = 0.42,
		bloomSize = 38.0,
		bloomThreshold = 1.32,
		ccBrightness = 0.02,
		ccContrast = 0.19,
		ccSaturation = -0.22,
	},
	{
		name = "ashDawn_1",
		clock = 9.30,
		brightness = 1.62,
		fogStart = 107,
		fogEnd = 19211,
		fog = Color3.fromRGB(129, 128, 118),
		atmosDensity = 0.40,
		atmosHaze = 2.20,
		atmosGlow = 0.24,
		atmosGlare = 0.14,
		cloudCover = 0.67,
		cloudDensity = 0.61,
		cloudColor = Color3.fromRGB(200, 199, 209),
		cloudShadows = true,
		exposure = 0.23,
		bloomIntensity = 1.09,
		bloomSize = 28.0,
		bloomThreshold = 1.17,
		ccBrightness = -0.02,
		ccContrast = 0.18,
		ccSaturation = -0.19,
	},
	{
		name = "ashDawn_2",
		clock = 12.25,
		brightness = 3.05,
		fogStart = 1194,
		fogEnd = 7259,
		fog = Color3.fromRGB(95, 141, 95),
		atmosDensity = 0.18,
		atmosHaze = 2.49,
		atmosGlow = 0.16,
		atmosGlare = 0.21,
		cloudCover = 0.21,
		cloudDensity = 0.30,
		cloudColor = Color3.fromRGB(186, 201, 170),
		cloudShadows = false,
		exposure = 0.18,
		bloomIntensity = 0.34,
		bloomSize = 28.5,
		bloomThreshold = 1.33,
		ccBrightness = -0.07,
		ccContrast = 0.07,
		ccSaturation = 0.08,
	},
	{
		name = "ashDay_1",
		clock = 18.56,
		brightness = 1.44,
		fogStart = 847,
		fogEnd = 19078,
		fog = Color3.fromRGB(105, 84, 104),
		atmosDensity = 0.25,
		atmosHaze = 0.75,
		atmosGlow = 0.25,
		atmosGlare = 0.12,
		cloudCover = 0.52,
		cloudDensity = 0.38,
		cloudColor = Color3.fromRGB(214, 183, 152),
		cloudShadows = false,
		exposure = -0.06,
		bloomIntensity = 0.30,
		bloomSize = 17.0,
		bloomThreshold = 0.72,
		ccBrightness = 0.05,
		ccContrast = 0.30,
		ccSaturation = -0.17,
	},
	{
		name = "ashDay_2",
		clock = 17.23,
		brightness = 2.98,
		fogStart = 548,
		fogEnd = 15029,
		fog = Color3.fromRGB(133, 157, 73),
		atmosDensity = 0.32,
		atmosHaze = 1.70,
		atmosGlow = 0.29,
		atmosGlare = 0.13,
		cloudCover = 0.35,
		cloudDensity = 0.77,
		cloudColor = Color3.fromRGB(198, 220, 173),
		cloudShadows = true,
		exposure = 0.01,
		bloomIntensity = 0.77,
		bloomSize = 27.3,
		bloomThreshold = 1.03,
		ccBrightness = 0.02,
		ccContrast = 0.04,
		ccSaturation = 0.15,
	},
	{
		name = "ashDusk_1",
		clock = 8.56,
		brightness = 2.06,
		fogStart = 317,
		fogEnd = 22791,
		fog = Color3.fromRGB(145, 130, 119),
		atmosDensity = 0.32,
		atmosHaze = 2.44,
		atmosGlow = 0.11,
		atmosGlare = 0.29,
		cloudCover = 0.85,
		cloudDensity = 0.77,
		cloudColor = Color3.fromRGB(182, 203, 158),
		cloudShadows = true,
		exposure = 0.11,
		bloomIntensity = 0.66,
		bloomSize = 33.2,
		bloomThreshold = 1.27,
		ccBrightness = 0.02,
		ccContrast = 0.24,
		ccSaturation = -0.15,
	},
	{
		name = "ashDusk_2",
		clock = 13.09,
		brightness = 2.67,
		fogStart = 847,
		fogEnd = 12141,
		fog = Color3.fromRGB(130, 126, 126),
		atmosDensity = 0.27,
		atmosHaze = 3.35,
		atmosGlow = 0.15,
		atmosGlare = 0.28,
		cloudCover = 0.33,
		cloudDensity = 0.77,
		cloudColor = Color3.fromRGB(181, 193, 176),
		cloudShadows = true,
		exposure = 0.05,
		bloomIntensity = 0.92,
		bloomSize = 24.3,
		bloomThreshold = 0.75,
		ccBrightness = 0.02,
		ccContrast = 0.25,
		ccSaturation = 0.24,
	},
	{
		name = "ashNight_1",
		clock = 16.13,
		brightness = 3.04,
		fogStart = 580,
		fogEnd = 20883,
		fog = Color3.fromRGB(132, 101, 75),
		atmosDensity = 0.13,
		atmosHaze = 1.29,
		atmosGlow = 0.09,
		atmosGlare = 0.20,
		cloudCover = 0.58,
		cloudDensity = 0.68,
		cloudColor = Color3.fromRGB(192, 178, 212),
		cloudShadows = true,
		exposure = 0.25,
		bloomIntensity = 0.81,
		bloomSize = 23.1,
		bloomThreshold = 1.17,
		ccBrightness = -0.01,
		ccContrast = 0.24,
		ccSaturation = -0.01,
	},
	{
		name = "ashNight_2",
		clock = 16.30,
		brightness = 1.15,
		fogStart = 115,
		fogEnd = 15739,
		fog = Color3.fromRGB(174, 155, 100),
		atmosDensity = 0.19,
		atmosHaze = 2.55,
		atmosGlow = 0.03,
		atmosGlare = 0.29,
		cloudCover = 0.50,
		cloudDensity = 0.22,
		cloudColor = Color3.fromRGB(217, 183, 155),
		cloudShadows = true,
		exposure = -0.02,
		bloomIntensity = 0.47,
		bloomSize = 16.5,
		bloomThreshold = 1.15,
		ccBrightness = -0.01,
		ccContrast = 0.16,
		ccSaturation = -0.21,
	},
	{
		name = "impactFlash_1",
		clock = 7.56,
		brightness = 1.49,
		fogStart = 1011,
		fogEnd = 11189,
		fog = Color3.fromRGB(170, 123, 136),
		atmosDensity = 0.22,
		atmosHaze = 3.24,
		atmosGlow = 0.15,
		atmosGlare = 0.22,
		cloudCover = 0.48,
		cloudDensity = 0.82,
		cloudColor = Color3.fromRGB(204, 214, 180),
		cloudShadows = false,
		exposure = 0.23,
		bloomIntensity = 0.77,
		bloomSize = 45.8,
		bloomThreshold = 1.11,
		ccBrightness = 0.01,
		ccContrast = 0.04,
		ccSaturation = 0.22,
	},
	{
		name = "impactFlash_2",
		clock = 11.16,
		brightness = 2.62,
		fogStart = 373,
		fogEnd = 16331,
		fog = Color3.fromRGB(140, 142, 110),
		atmosDensity = 0.25,
		atmosHaze = 1.73,
		atmosGlow = 0.10,
		atmosGlare = 0.14,
		cloudCover = 0.85,
		cloudDensity = 0.68,
		cloudColor = Color3.fromRGB(191, 185, 157),
		cloudShadows = false,
		exposure = -0.00,
		bloomIntensity = 1.41,
		bloomSize = 43.8,
		bloomThreshold = 0.96,
		ccBrightness = 0.04,
		ccContrast = 0.10,
		ccSaturation = 0.27,
	},
	{
		name = "impactHeat_1",
		clock = 7.22,
		brightness = 1.24,
		fogStart = 672,
		fogEnd = 16888,
		fog = Color3.fromRGB(180, 133, 83),
		atmosDensity = 0.34,
		atmosHaze = 3.37,
		atmosGlow = 0.09,
		atmosGlare = 0.07,
		cloudCover = 0.78,
		cloudDensity = 0.71,
		cloudColor = Color3.fromRGB(188, 191, 154),
		cloudShadows = true,
		exposure = 0.13,
		bloomIntensity = 0.34,
		bloomSize = 40.5,
		bloomThreshold = 0.97,
		ccBrightness = 0.02,
		ccContrast = 0.03,
		ccSaturation = 0.07,
	},
	{
		name = "impactHeat_2",
		clock = 13.82,
		brightness = 1.78,
		fogStart = 448,
		fogEnd = 15296,
		fog = Color3.fromRGB(103, 143, 89),
		atmosDensity = 0.31,
		atmosHaze = 2.72,
		atmosGlow = 0.16,
		atmosGlare = 0.06,
		cloudCover = 0.47,
		cloudDensity = 0.46,
		cloudColor = Color3.fromRGB(182, 230, 212),
		cloudShadows = true,
		exposure = 0.03,
		bloomIntensity = 0.95,
		bloomSize = 17.1,
		bloomThreshold = 0.90,
		ccBrightness = 0.01,
		ccContrast = 0.16,
		ccSaturation = 0.28,
	},
	{
		name = "impactDark_1",
		clock = 13.97,
		brightness = 2.65,
		fogStart = 86,
		fogEnd = 11513,
		fog = Color3.fromRGB(124, 112, 98),
		atmosDensity = 0.26,
		atmosHaze = 3.58,
		atmosGlow = 0.04,
		atmosGlare = 0.02,
		cloudCover = 0.59,
		cloudDensity = 0.54,
		cloudColor = Color3.fromRGB(227, 175, 177),
		cloudShadows = true,
		exposure = -0.05,
		bloomIntensity = 0.95,
		bloomSize = 41.2,
		bloomThreshold = 1.11,
		ccBrightness = -0.06,
		ccContrast = 0.12,
		ccSaturation = -0.08,
	},
	{
		name = "impactDark_2",
		clock = 15.17,
		brightness = 1.61,
		fogStart = 1154,
		fogEnd = 17455,
		fog = Color3.fromRGB(156, 100, 91),
		atmosDensity = 0.38,
		atmosHaze = 0.90,
		atmosGlow = 0.04,
		atmosGlare = 0.28,
		cloudCover = 0.67,
		cloudDensity = 0.57,
		cloudColor = Color3.fromRGB(232, 183, 170),
		cloudShadows = true,
		exposure = 0.12,
		bloomIntensity = 1.00,
		bloomSize = 34.6,
		bloomThreshold = 0.84,
		ccBrightness = -0.03,
		ccContrast = 0.09,
		ccSaturation = -0.20,
	},
	{
		name = "worldEntry_1",
		clock = 15.17,
		brightness = 2.20,
		fogStart = 497,
		fogEnd = 15879,
		fog = Color3.fromRGB(172, 142, 119),
		atmosDensity = 0.19,
		atmosHaze = 1.54,
		atmosGlow = 0.03,
		atmosGlare = 0.22,
		cloudCover = 0.48,
		cloudDensity = 0.25,
		cloudColor = Color3.fromRGB(206, 201, 190),
		cloudShadows = true,
		exposure = 0.02,
		bloomIntensity = 1.09,
		bloomSize = 34.7,
		bloomThreshold = 0.83,
		ccBrightness = -0.06,
		ccContrast = 0.27,
		ccSaturation = -0.18,
	},
	{
		name = "worldEntry_2",
		clock = 16.12,
		brightness = 2.21,
		fogStart = 654,
		fogEnd = 16694,
		fog = Color3.fromRGB(129, 97, 121),
		atmosDensity = 0.23,
		atmosHaze = 1.63,
		atmosGlow = 0.12,
		atmosGlare = 0.01,
		cloudCover = 0.70,
		cloudDensity = 0.75,
		cloudColor = Color3.fromRGB(228, 197, 200),
		cloudShadows = false,
		exposure = 0.16,
		bloomIntensity = 1.20,
		bloomSize = 46.2,
		bloomThreshold = 1.33,
		ccBrightness = 0.06,
		ccContrast = 0.11,
		ccSaturation = -0.06,
	},
	{
		name = "worldDeep_1",
		clock = 12.17,
		brightness = 2.72,
		fogStart = 936,
		fogEnd = 21679,
		fog = Color3.fromRGB(118, 150, 132),
		atmosDensity = 0.27,
		atmosHaze = 2.61,
		atmosGlow = 0.30,
		atmosGlare = 0.24,
		cloudCover = 0.89,
		cloudDensity = 0.24,
		cloudColor = Color3.fromRGB(218, 229, 155),
		cloudShadows = true,
		exposure = -0.08,
		bloomIntensity = 0.92,
		bloomSize = 35.0,
		bloomThreshold = 1.08,
		ccBrightness = 0.00,
		ccContrast = 0.18,
		ccSaturation = -0.23,
	},
	{
		name = "worldDeep_2",
		clock = 10.34,
		brightness = 2.03,
		fogStart = 604,
		fogEnd = 6019,
		fog = Color3.fromRGB(117, 88, 72),
		atmosDensity = 0.31,
		atmosHaze = 2.73,
		atmosGlow = 0.12,
		atmosGlare = 0.27,
		cloudCover = 0.62,
		cloudDensity = 0.52,
		cloudColor = Color3.fromRGB(226, 168, 212),
		cloudShadows = true,
		exposure = -0.08,
		bloomIntensity = 0.76,
		bloomSize = 29.9,
		bloomThreshold = 1.01,
		ccBrightness = -0.06,
		ccContrast = 0.16,
		ccSaturation = 0.05,
	},
	{
		name = "worldRim_1",
		clock = 14.53,
		brightness = 1.10,
		fogStart = 22,
		fogEnd = 15570,
		fog = Color3.fromRGB(132, 88, 136),
		atmosDensity = 0.26,
		atmosHaze = 2.00,
		atmosGlow = 0.09,
		atmosGlare = 0.08,
		cloudCover = 0.52,
		cloudDensity = 0.44,
		cloudColor = Color3.fromRGB(212, 179, 223),
		cloudShadows = true,
		exposure = 0.06,
		bloomIntensity = 0.63,
		bloomSize = 36.8,
		bloomThreshold = 1.11,
		ccBrightness = 0.03,
		ccContrast = 0.05,
		ccSaturation = -0.09,
	},
	{
		name = "worldRim_2",
		clock = 12.87,
		brightness = 3.00,
		fogStart = 705,
		fogEnd = 8313,
		fog = Color3.fromRGB(129, 126, 96),
		atmosDensity = 0.30,
		atmosHaze = 1.68,
		atmosGlow = 0.23,
		atmosGlare = 0.09,
		cloudCover = 0.77,
		cloudDensity = 0.79,
		cloudColor = Color3.fromRGB(218, 219, 218),
		cloudShadows = false,
		exposure = 0.05,
		bloomIntensity = 1.49,
		bloomSize = 30.4,
		bloomThreshold = 1.39,
		ccBrightness = -0.03,
		ccContrast = 0.16,
		ccSaturation = 0.20,
	},
	{
		name = "worldSky_1",
		clock = 7.70,
		brightness = 2.14,
		fogStart = 1023,
		fogEnd = 14092,
		fog = Color3.fromRGB(94, 84, 140),
		atmosDensity = 0.37,
		atmosHaze = 1.26,
		atmosGlow = 0.22,
		atmosGlare = 0.15,
		cloudCover = 0.43,
		cloudDensity = 0.33,
		cloudColor = Color3.fromRGB(220, 192, 204),
		cloudShadows = true,
		exposure = 0.06,
		bloomIntensity = 0.48,
		bloomSize = 35.6,
		bloomThreshold = 1.15,
		ccBrightness = 0.06,
		ccContrast = 0.22,
		ccSaturation = 0.04,
	},
	{
		name = "worldSky_2",
		clock = 13.36,
		brightness = 2.44,
		fogStart = 806,
		fogEnd = 8724,
		fog = Color3.fromRGB(164, 87, 82),
		atmosDensity = 0.22,
		atmosHaze = 3.19,
		atmosGlow = 0.19,
		atmosGlare = 0.26,
		cloudCover = 0.82,
		cloudDensity = 0.81,
		cloudColor = Color3.fromRGB(225, 190, 207),
		cloudShadows = true,
		exposure = -0.05,
		bloomIntensity = 0.93,
		bloomSize = 28.4,
		bloomThreshold = 1.36,
		ccBrightness = 0.06,
		ccContrast = 0.16,
		ccSaturation = 0.23,
	},
	{
		name = "worldGround_1",
		clock = 13.65,
		brightness = 1.92,
		fogStart = 1011,
		fogEnd = 14865,
		fog = Color3.fromRGB(136, 122, 90),
		atmosDensity = 0.15,
		atmosHaze = 1.35,
		atmosGlow = 0.07,
		atmosGlare = 0.25,
		cloudCover = 0.73,
		cloudDensity = 0.27,
		cloudColor = Color3.fromRGB(200, 196, 177),
		cloudShadows = true,
		exposure = 0.01,
		bloomIntensity = 1.00,
		bloomSize = 45.7,
		bloomThreshold = 0.91,
		ccBrightness = -0.01,
		ccContrast = 0.09,
		ccSaturation = -0.12,
	},
	{
		name = "worldGround_2",
		clock = 5.77,
		brightness = 2.53,
		fogStart = 83,
		fogEnd = 15617,
		fog = Color3.fromRGB(176, 160, 132),
		atmosDensity = 0.36,
		atmosHaze = 3.19,
		atmosGlow = 0.14,
		atmosGlare = 0.06,
		cloudCover = 0.79,
		cloudDensity = 0.76,
		cloudColor = Color3.fromRGB(211, 195, 183),
		cloudShadows = true,
		exposure = 0.08,
		bloomIntensity = 0.56,
		bloomSize = 18.9,
		bloomThreshold = 0.92,
		ccBrightness = -0.04,
		ccContrast = 0.14,
		ccSaturation = 0.06,
	},
	{
		name = "worldFinal_1",
		clock = 6.38,
		brightness = 2.21,
		fogStart = 226,
		fogEnd = 9807,
		fog = Color3.fromRGB(101, 134, 86),
		atmosDensity = 0.17,
		atmosHaze = 3.36,
		atmosGlow = 0.10,
		atmosGlare = 0.11,
		cloudCover = 0.79,
		cloudDensity = 0.77,
		cloudColor = Color3.fromRGB(207, 202, 171),
		cloudShadows = true,
		exposure = 0.14,
		bloomIntensity = 1.46,
		bloomSize = 35.4,
		bloomThreshold = 0.91,
		ccBrightness = 0.08,
		ccContrast = 0.28,
		ccSaturation = -0.08,
	},
	{
		name = "worldFinal_2",
		clock = 16.25,
		brightness = 3.03,
		fogStart = 147,
		fogEnd = 7230,
		fog = Color3.fromRGB(169, 115, 147),
		atmosDensity = 0.26,
		atmosHaze = 1.34,
		atmosGlow = 0.12,
		atmosGlare = 0.11,
		cloudCover = 0.85,
		cloudDensity = 0.30,
		cloudColor = Color3.fromRGB(231, 174, 222),
		cloudShadows = true,
		exposure = -0.01,
		bloomIntensity = 0.91,
		bloomSize = 25.4,
		bloomThreshold = 1.06,
		ccBrightness = -0.03,
		ccContrast = 0.23,
		ccSaturation = 0.25,
	},
}

-- Микродрейф камеры: медленное дыхание кадра (без тряски).
C.DRIFT = {
	{ a = 0.7470, b = -0.5807, c = 0.6681, d = 0.3774 },
	{ a = -0.2418, b = 0.8216, c = 0.4814, d = -0.0752 },
	{ a = -0.2089, b = -0.0686, c = -0.6012, d = -0.1409 },
	{ a = 0.4923, b = -0.1769, c = -0.9150, d = 0.3842 },
	{ a = 0.5159, b = -0.0432, c = -0.9930, d = 0.4232 },
	{ a = 0.4142, b = -0.8267, c = 0.1202, d = 0.5617 },
	{ a = 0.1237, b = 0.3335, c = -0.3433, d = 0.2839 },
	{ a = 0.7465, b = -0.2585, c = 0.4039, d = -0.6054 },
	{ a = 0.2164, b = 0.3499, c = 0.4478, d = -0.4953 },
	{ a = -0.8705, b = 0.6959, c = 0.0017, d = -0.6255 },
	{ a = 0.4811, b = -0.9375, c = -0.0725, d = 0.9244 },
	{ a = -0.5091, b = 0.2715, c = 0.1269, d = -0.7280 },
	{ a = 0.9123, b = -0.1808, c = -0.2721, d = -0.6042 },
	{ a = -0.5606, b = 0.7852, c = 0.7574, d = 0.1429 },
	{ a = -0.0154, b = -0.1662, c = -0.0394, d = -0.3815 },
	{ a = 0.8441, b = 0.2419, c = 0.0517, d = -0.2945 },
	{ a = -0.5553, b = -0.2309, c = 0.9980, d = -0.9459 },
	{ a = -0.1561, b = 0.2286, c = 0.4580, d = 0.0820 },
	{ a = -0.0225, b = 0.7999, c = -0.2446, d = 0.1929 },
	{ a = -0.3878, b = -0.0425, c = -0.5765, d = -0.8289 },
	{ a = -0.6140, b = 0.4803, c = -0.9723, d = -0.4365 },
	{ a = -0.1726, b = 0.6419, c = 0.7885, d = 0.2563 },
	{ a = 0.1594, b = 0.6704, c = -0.1565, d = -0.4755 },
	{ a = -0.0399, b = 0.8593, c = -0.9118, d = -0.6157 },
	{ a = -0.0360, b = 0.5491, c = -0.4662, d = -0.6012 },
	{ a = -0.1195, b = -0.4474, c = 0.6429, d = -0.9851 },
	{ a = -0.6501, b = 0.6236, c = 0.6596, d = 0.9802 },
	{ a = 0.1321, b = 0.5173, c = 0.7937, d = -0.8689 },
	{ a = -0.6002, b = -0.0419, c = -0.2486, d = -0.3618 },
	{ a = 0.1232, b = -0.7338, c = 0.3315, d = 0.5025 },
	{ a = 0.8084, b = 0.1940, c = 0.4761, d = 0.5167 },
	{ a = -0.8893, b = -0.7632, c = 0.2984, d = 0.3373 },
	{ a = 0.5744, b = 0.4332, c = -0.2401, d = 0.1779 },
	{ a = -0.4029, b = 0.9844, c = -0.5931, d = -0.0699 },
	{ a = -0.9016, b = -0.3866, c = 0.0676, d = 0.8085 },
	{ a = -0.4158, b = -0.3667, c = 0.3100, d = -0.9225 },
	{ a = 0.1588, b = 0.1769, c = -0.9327, d = 0.3628 },
	{ a = -0.5377, b = -0.0529, c = -0.7417, d = 0.6658 },
	{ a = 0.1522, b = 0.6960, c = 0.1081, d = -0.2146 },
	{ a = 0.4242, b = 0.3871, c = -0.5132, d = -0.7849 },
	{ a = -0.5074, b = -0.2392, c = -0.9426, d = -0.7691 },
	{ a = 0.6346, b = -0.1164, c = 0.0827, d = 0.4320 },
	{ a = 0.0109, b = -0.9419, c = -0.2237, d = -0.6921 },
	{ a = -0.9062, b = 0.9706, c = 0.0485, d = 0.0688 },
	{ a = -0.7552, b = 0.1316, c = -0.9219, d = 0.0816 },
	{ a = 0.0802, b = -0.1226, c = -0.5206, d = -0.1512 },
	{ a = -0.0574, b = 0.9675, c = -0.2661, d = -0.4647 },
	{ a = 0.4941, b = 0.9778, c = -0.6384, d = 0.7265 },
	{ a = 0.9383, b = -0.6824, c = 0.2509, d = 0.7424 },
	{ a = -0.5684, b = 0.7570, c = 0.7740, d = -0.8574 },
	{ a = 0.5647, b = -0.4527, c = -0.8650, d = 0.8808 },
	{ a = 0.5686, b = 0.4122, c = 0.3262, d = -0.8552 },
	{ a = -0.8597, b = 0.4297, c = 0.3752, d = 0.3159 },
	{ a = -0.0112, b = 0.4628, c = -0.5818, d = 0.4437 },
	{ a = 0.3610, b = 0.0296, c = -0.4962, d = 0.0641 },
	{ a = 0.1902, b = -0.5881, c = -0.6194, d = -0.7557 },
	{ a = 0.8629, b = 0.8438, c = -0.3695, d = -0.7774 },
	{ a = 0.8612, b = 0.8487, c = 0.1040, d = -0.2858 },
	{ a = 0.4658, b = -0.9622, c = -0.0474, d = -0.2233 },
	{ a = 0.3816, b = 0.4027, c = -0.5432, d = -0.8630 },
	{ a = -0.1857, b = 0.8603, c = 0.9016, d = 0.2753 },
	{ a = -0.3020, b = 0.4188, c = -0.8960, d = 0.9989 },
	{ a = 0.6098, b = -0.8798, c = -0.8977, d = -0.4407 },
	{ a = 0.2321, b = -0.8632, c = -0.9061, d = 0.4285 },
	{ a = -0.1412, b = -0.8205, c = 0.7966, d = 0.5298 },
	{ a = -0.2249, b = -0.7011, c = 0.8413, d = 0.1471 },
	{ a = 0.6880, b = 0.9430, c = -0.1761, d = -0.3903 },
	{ a = 0.8535, b = -0.0893, c = -0.9844, d = 0.3767 },
	{ a = -0.2087, b = 0.1765, c = 0.7362, d = 0.6195 },
	{ a = -0.3010, b = -0.3570, c = -0.4596, d = 0.2656 },
	{ a = 0.2422, b = 0.9659, c = -0.5731, d = 0.0202 },
	{ a = 0.9950, b = -0.0049, c = -0.9167, d = -0.8392 },
	{ a = -0.3522, b = 0.8652, c = -0.2964, d = -0.0043 },
	{ a = -0.9010, b = -0.1571, c = -0.8971, d = -0.8106 },
	{ a = 0.5414, b = 0.4715, c = 0.4618, d = 0.6789 },
	{ a = -0.5483, b = -0.7154, c = 0.5419, d = 0.2951 },
	{ a = -0.7228, b = 0.3104, c = 0.4333, d = 0.6542 },
	{ a = -0.3039, b = -0.1563, c = 0.2055, d = -0.0769 },
	{ a = -0.7900, b = -0.5031, c = 0.5232, d = -0.5728 },
	{ a = -0.3748, b = -0.4413, c = 0.6271, d = -0.0096 },
	{ a = -0.0901, b = -0.5662, c = 0.3900, d = -0.8298 },
	{ a = -0.3360, b = -0.9287, c = -0.9108, d = 0.7801 },
	{ a = 0.4954, b = 0.8469, c = 0.1735, d = -0.2319 },
	{ a = -0.4075, b = -0.0168, c = 0.8730, d = -0.1764 },
	{ a = -0.9354, b = -0.3177, c = 0.0377, d = -0.3961 },
	{ a = -0.0200, b = -0.8289, c = -0.0673, d = -0.2449 },
	{ a = -0.7739, b = 0.9755, c = -0.0239, d = 0.9229 },
	{ a = 0.0138, b = 0.3786, c = -0.5838, d = -0.5193 },
	{ a = 0.1168, b = 0.8657, c = -0.1037, d = 0.3878 },
	{ a = 0.3319, b = 0.1433, c = -0.4968, d = -0.5321 },
	{ a = 0.8281, b = -0.6151, c = -0.2629, d = 0.3692 },
	{ a = -0.1490, b = 0.0604, c = 0.9909, d = -0.7399 },
	{ a = 0.5994, b = -0.3891, c = 0.4419, d = -0.5340 },
	{ a = 0.2614, b = -0.4518, c = 0.9595, d = -0.4338 },
	{ a = 0.7540, b = 0.6198, c = -0.5186, d = -0.4203 },
	{ a = 0.5760, b = -0.1707, c = -0.6712, d = -0.8929 },
	{ a = 0.9502, b = 0.2243, c = 0.6230, d = 0.1822 },
	{ a = 0.7555, b = 0.6499, c = 0.9968, d = 0.6100 },
	{ a = 0.1694, b = 0.1506, c = -0.5914, d = 0.0252 },
	{ a = 0.0644, b = -0.1278, c = 0.0282, d = 0.4266 },
	{ a = -0.5765, b = -0.5269, c = -0.7325, d = -0.8159 },
	{ a = 0.1585, b = -0.9149, c = -0.7073, d = 0.9505 },
	{ a = -0.6318, b = 0.0403, c = -0.4814, d = 0.1652 },
	{ a = 0.5844, b = 0.7091, c = 0.0878, d = -0.4408 },
	{ a = 0.5742, b = -0.1029, c = -0.3572, d = 0.4104 },
	{ a = -0.5788, b = -0.1223, c = -0.2968, d = 0.7922 },
	{ a = 0.7976, b = 0.0337, c = -0.5133, d = 0.6843 },
	{ a = 0.4923, b = -0.1533, c = 0.3491, d = 0.4153 },
	{ a = 0.8080, b = 0.2015, c = -0.4660, d = -0.5803 },
	{ a = 0.9050, b = -0.6999, c = -0.1009, d = 0.2830 },
	{ a = 0.2214, b = -0.4231, c = 0.7392, d = 0.4919 },
	{ a = 0.2825, b = -0.9225, c = -0.6451, d = 0.1369 },
	{ a = 0.2988, b = -0.4375, c = -0.5380, d = -0.8846 },
	{ a = 0.0094, b = 0.9976, c = -0.4515, d = -0.8840 },
	{ a = -0.7819, b = -0.0803, c = 0.6621, d = 0.1424 },
	{ a = -0.7255, b = -0.5835, c = -0.3484, d = -0.2295 },
	{ a = 0.7656, b = -0.5752, c = 0.3835, d = -0.0277 },
	{ a = 0.2141, b = -0.7931, c = -0.6436, d = -0.5974 },
	{ a = -0.4584, b = 0.9576, c = -0.8980, d = -0.8267 },
	{ a = -0.2841, b = 0.4291, c = 0.4496, d = -0.4017 },
	{ a = -0.4408, b = 0.0635, c = -0.0428, d = -0.2015 },
	{ a = 0.1415, b = 0.9367, c = 0.0095, d = 0.9697 },
	{ a = 0.3759, b = -0.7890, c = -0.8889, d = 0.9863 },
	{ a = 0.9582, b = -0.0457, c = 0.3591, d = -0.7793 },
	{ a = -0.5605, b = -0.8279, c = -0.6682, d = 0.2248 },
	{ a = -0.0356, b = -0.6277, c = 0.0600, d = 0.1874 },
	{ a = -0.2177, b = 0.4475, c = -0.9249, d = -0.4180 },
	{ a = -0.3615, b = 0.7825, c = 0.0672, d = -0.3066 },
	{ a = -0.5009, b = -0.2436, c = 0.2236, d = -0.7017 },
	{ a = -0.6252, b = 0.5358, c = 0.4827, d = 0.6393 },
	{ a = -0.3501, b = -0.2666, c = -0.8004, d = 0.7315 },
	{ a = 0.9583, b = -0.6491, c = 0.1145, d = 0.6618 },
	{ a = -0.1563, b = 0.8268, c = 0.7290, d = -0.6012 },
	{ a = -0.3893, b = -0.2475, c = -0.3854, d = 0.8293 },
	{ a = -0.9156, b = -0.5009, c = 0.3732, d = -0.3627 },
	{ a = -0.0014, b = 0.0014, c = -0.0390, d = -0.1142 },
	{ a = -0.1762, b = 0.4174, c = 0.9150, d = -0.5045 },
	{ a = -0.6519, b = 0.9154, c = -0.6246, d = 0.0974 },
	{ a = -0.9459, b = 0.7449, c = -0.5201, d = 0.0781 },
	{ a = -0.5203, b = 0.9996, c = 0.2516, d = -0.2496 },
	{ a = -0.9424, b = -0.4231, c = -0.1293, d = 0.6528 },
	{ a = 0.7414, b = 0.9082, c = -0.7636, d = -0.6461 },
	{ a = -0.1065, b = 0.7193, c = -0.4370, d = -0.8321 },
	{ a = 0.8640, b = 0.5096, c = -0.8071, d = 0.5160 },
	{ a = 0.2268, b = 0.7840, c = 0.5922, d = -0.8542 },
	{ a = -0.4932, b = -0.9237, c = -0.5682, d = 0.2784 },
	{ a = 0.7691, b = 0.2045, c = -0.0012, d = 0.4495 },
	{ a = 0.7417, b = 0.7037, c = 0.2890, d = -0.2300 },
	{ a = 0.3193, b = 0.6932, c = -0.6996, d = -0.4778 },
	{ a = 0.7494, b = 0.0967, c = -0.6558, d = -0.7472 },
	{ a = 0.8044, b = 0.3491, c = 0.3418, d = 0.6260 },
	{ a = -0.6792, b = -0.4927, c = 0.8747, d = -0.2096 },
	{ a = -0.1686, b = 0.6637, c = -0.9765, d = 0.9712 },
	{ a = -0.0821, b = 0.3959, c = 0.0716, d = -0.5031 },
	{ a = 0.9342, b = -0.1022, c = -0.9320, d = 0.5374 },
	{ a = -0.6209, b = -0.4966, c = 0.9961, d = 0.7077 },
	{ a = 0.1129, b = 0.2406, c = 0.2370, d = -0.8097 },
	{ a = -0.5245, b = -0.0985, c = -0.3279, d = 0.3459 },
	{ a = 0.7532, b = -0.6253, c = -0.2456, d = -0.1926 },
	{ a = 0.4563, b = -0.9673, c = 0.2123, d = -0.2442 },
	{ a = -0.7736, b = 0.7687, c = -0.4143, d = 0.9149 },
	{ a = 0.5273, b = 0.3853, c = -0.0643, d = 0.7080 },
	{ a = -0.3151, b = -0.7674, c = -0.6049, d = -0.9522 },
	{ a = -0.9583, b = -0.0670, c = 0.9025, d = 0.8094 },
	{ a = 0.4145, b = 0.3798, c = 0.8417, d = 0.0307 },
	{ a = 0.6753, b = -0.2547, c = -0.0671, d = -0.8543 },
	{ a = -0.1951, b = -0.0741, c = 0.1970, d = 0.2071 },
	{ a = 0.1956, b = 0.6252, c = -0.7889, d = -0.2847 },
	{ a = -0.9966, b = -0.3530, c = -0.5123, d = 0.7039 },
	{ a = 0.1024, b = 0.1468, c = -0.6878, d = -0.9431 },
	{ a = 0.3559, b = 0.0633, c = 0.3080, d = 0.2628 },
	{ a = -0.4126, b = -0.8378, c = -0.3704, d = 0.8127 },
	{ a = -0.6920, b = -0.2821, c = -0.0393, d = 0.5721 },
	{ a = 0.7482, b = 0.3281, c = 0.6929, d = 0.0521 },
	{ a = 0.8808, b = -0.9610, c = -0.5208, d = 0.8147 },
	{ a = 0.4062, b = -0.3151, c = 0.6742, d = -0.0816 },
	{ a = 0.6511, b = -0.1088, c = -0.3709, d = 0.2028 },
	{ a = 0.4246, b = -0.3152, c = -0.9831, d = 0.9807 },
	{ a = 0.5618, b = -0.7551, c = 0.1250, d = 0.9804 },
	{ a = 0.1089, b = 0.5906, c = 0.7597, d = 0.0540 },
	{ a = -0.2577, b = 0.4141, c = 0.3594, d = -0.6921 },
	{ a = -0.4449, b = 0.6507, c = -0.5055, d = 0.3724 },
	{ a = 0.3894, b = -0.9151, c = 0.5374, d = 0.0965 },
	{ a = 0.2269, b = 0.8136, c = -0.1141, d = 0.2265 },
	{ a = -0.7483, b = 0.0068, c = 0.9477, d = 0.9119 },
	{ a = 0.6360, b = -0.1103, c = 0.6399, d = 0.0357 },
	{ a = 0.4934, b = -0.9901, c = 0.6355, d = 0.4608 },
	{ a = 0.6244, b = 0.2648, c = -0.4958, d = -0.3186 },
	{ a = -0.9566, b = 0.9872, c = 0.4532, d = 0.9607 },
	{ a = -0.3546, b = 0.6110, c = -0.3983, d = 0.0830 },
	{ a = -0.0981, b = -0.5068, c = 0.3388, d = 0.6068 },
	{ a = -0.4670, b = -0.4771, c = -0.2162, d = 0.4606 },
	{ a = 0.5778, b = -0.4129, c = 0.8980, d = -0.5969 },
	{ a = -0.6865, b = 0.9813, c = -0.3136, d = 0.8864 },
	{ a = 0.6401, b = 0.4618, c = 0.1675, d = 0.8555 },
	{ a = 0.4649, b = -0.0052, c = 0.4619, d = 0.4517 },
	{ a = -0.7387, b = -0.4305, c = 0.8041, d = -0.4172 },
	{ a = -0.4740, b = 0.4638, c = -0.8123, d = 0.5919 },
	{ a = 0.4027, b = 0.6790, c = -0.4212, d = -0.1705 },
	{ a = -0.4416, b = -0.6322, c = -0.2998, d = -0.0888 },
	{ a = -0.4363, b = 0.9794, c = -0.4135, d = -0.0239 },
	{ a = -0.2775, b = -0.0275, c = 0.5240, d = 0.9460 },
	{ a = -0.4870, b = 0.2524, c = 0.8751, d = 0.0267 },
	{ a = 0.3887, b = 0.0104, c = 0.7635, d = -0.4610 },
	{ a = 0.9797, b = 0.6330, c = 0.1122, d = 0.1757 },
	{ a = 0.8227, b = 0.2524, c = 0.8066, d = 0.5368 },
	{ a = -0.1902, b = 0.0429, c = 0.6700, d = 0.7686 },
	{ a = -0.3929, b = 0.9363, c = -0.0928, d = -0.3275 },
	{ a = -0.7968, b = -0.6870, c = -0.6617, d = 0.1005 },
	{ a = 0.8501, b = 0.9611, c = 0.3007, d = 0.5762 },
	{ a = -0.3288, b = -0.3683, c = -0.9508, d = 0.6165 },
	{ a = -0.0533, b = 0.7586, c = 0.2017, d = 0.8056 },
	{ a = 0.3940, b = -0.0663, c = -0.0297, d = -0.5794 },
	{ a = 0.9239, b = 0.7138, c = 0.3563, d = -0.3665 },
	{ a = -0.6012, b = -0.7123, c = 0.7511, d = -0.2260 },
	{ a = 0.0814, b = -0.5379, c = -0.1444, d = 0.0530 },
	{ a = -0.6109, b = 0.3681, c = -0.2559, d = -0.3001 },
	{ a = 0.2424, b = 0.7930, c = 0.0206, d = 0.9375 },
	{ a = -0.8202, b = 0.5682, c = 0.3310, d = -0.5385 },
	{ a = 0.3203, b = 0.1687, c = 0.3277, d = -0.9199 },
	{ a = 0.2117, b = -0.0755, c = 0.9590, d = 0.0428 },
	{ a = 0.4065, b = 0.4513, c = -0.1409, d = -0.3984 },
	{ a = 0.8821, b = -0.7140, c = 0.6341, d = 0.8421 },
	{ a = 0.0173, b = 0.2109, c = -0.2468, d = -0.0452 },
	{ a = 0.4929, b = -0.1915, c = 0.7228, d = 0.5995 },
	{ a = -0.5930, b = 0.5156, c = 0.0378, d = -0.0540 },
	{ a = 0.1861, b = -0.9782, c = -0.3090, d = 0.7757 },
	{ a = 0.6755, b = 0.2883, c = 0.9985, d = -0.3645 },
	{ a = -0.4277, b = 0.2597, c = -0.7885, d = -0.4172 },
	{ a = 0.2145, b = 0.7340, c = 0.8658, d = -0.8885 },
	{ a = -0.9039, b = 0.2153, c = 0.7431, d = -0.6920 },
	{ a = 0.3259, b = -0.9327, c = 0.1409, d = -0.1643 },
	{ a = -0.7336, b = 0.1423, c = 0.3190, d = 0.0094 },
	{ a = -0.5887, b = -0.6922, c = -0.1924, d = -0.4747 },
	{ a = 0.6394, b = 0.4892, c = 0.5247, d = 0.2379 },
	{ a = -0.0412, b = -0.1810, c = 0.4698, d = 0.6335 },
	{ a = -0.2762, b = 0.4311, c = -0.1261, d = 0.4982 },
	{ a = -0.9765, b = -0.6920, c = 0.7180, d = 0.6705 },
	{ a = -0.8962, b = 0.4257, c = -0.3610, d = -0.5688 },
	{ a = 0.0726, b = -0.0613, c = 0.6668, d = -0.6529 },
}


function SKY.preset(index)
	local list = SKY.PRESETS
	return list[((index or 1) - 1) % #list + 1]
end

function SKY.apply(index)
	local p = SKY.preset(index)
	if not p then
		return
	end
	pcall(function()
		Lighting.ClockTime = p.clock
		Lighting.Brightness = p.brightness
		Lighting.ExposureCompensation = p.exposure
		Lighting.FogStart = p.fogStart
		Lighting.FogEnd = p.fogEnd
		Lighting.FogColor = p.fog
	end)
	if ST.atmos then
		ST.atmos.Density = p.atmosDensity
		ST.atmos.Haze = p.atmosHaze
		ST.atmos.Glow = p.atmosGlow
		ST.atmos.Glare = p.atmosGlare
		ST.atmos.Color = p.fog
	end
	if ST.clouds then
		ST.clouds.Cover = p.cloudCover
		ST.clouds.Density = p.cloudDensity
		ST.clouds.Color = p.cloudColor
		ST.clouds.EnableShadows = p.cloudShadows
	end
	if ST.bloom then
		ST.bloom.Intensity = p.bloomIntensity
		ST.bloom.Size = p.bloomSize
		ST.bloom.Threshold = p.bloomThreshold
	end
	if ST.cc then
		ST.cc.Brightness = p.ccBrightness
		ST.cc.Contrast = p.ccContrast
		ST.cc.Saturation = p.ccSaturation
	end
	SKY.current = index or 1
	return p
end

function SKY.drift(elapsed)
	local list = C.DRIFT
	local speed = 0.55
	local f = elapsed * speed
	local i = math.floor(f) % #list + 1
	local j = i % #list + 1
	local alpha = f - math.floor(f)
	local a = list[i]
	local b = list[j]
	local x = F.lerp(a.a, b.a, alpha)
	local y = F.lerp(a.b, b.b, alpha)
	local z = F.lerp(a.c, b.c, alpha)
	local w = F.lerp(a.d, b.d, alpha)
	return Vector3.new(x, y, z) * 1.6, w * 0.012
end
-- ============================================================
-- DOZA NUCLEAR // 14 SELF CHECK
-- Проверки бюджета, отсутствия надписей, данных, таймлайна,
-- звуковых банков и сцены. Только консоль, без текста на экране.
-- ============================================================

SELF = { errors = 0, checks = 0, items = {} }

local function fail(name, detail)
	SELF.errors = SELF.errors + 1
	table.insert(SELF.items, { name = name, detail = detail, ok = false })
	warn("[NUKE] check failed: " .. name .. " :: " .. tostring(detail))
end

local function pass(name, detail)
	SELF.checks = SELF.checks + 1
	table.insert(SELF.items, { name = name, detail = detail, ok = true })
end

function SELF.checkBanks()
	local ok = true
	if not W.BANK.ruins or #W.BANK.ruins < 400 then
		fail("bankRuins", W.BANK.ruins and #W.BANK.ruins or 0)
		ok = false
	end
	if not W.BANK.rubble or #W.BANK.rubble < 500 then
		fail("bankRubble", W.BANK.rubble and #W.BANK.rubble or 0)
		ok = false
	end
	if not M.DETAIL or #M.DETAIL < 120 then
		fail("missileDetail", M.DETAIL and #M.DETAIL or 0)
		ok = false
	end
	if not S.RECIPES or #S.RECIPES < 400 then
		fail("soundRecipes", S.RECIPES and #S.RECIPES or 0)
		ok = false
	end
	if not S.IMPACT_SCENES or #S.IMPACT_SCENES < 10 then
		fail("impactScenes", S.IMPACT_SCENES and #S.IMPACT_SCENES or 0)
		ok = false
	end
	if not MUS.SCORE or #MUS.SCORE < 200 then
		fail("musicScore", MUS.SCORE and #MUS.SCORE or 0)
		ok = false
	end
	if not SKY.PRESETS or #SKY.PRESETS < 40 then
		fail("skyPresets", SKY.PRESETS and #SKY.PRESETS or 0)
		ok = false
	end
	if ok then
		pass("banks", "ok")
	end
end

function SELF.checkTimeline()
	local order = {
		{ CFG.SILO_OPEN_T, CFG.IGNITION_T, "siloIgnition" },
		{ CFG.IGNITION_T, CFG.LIFTOFF_T, "ignitionLiftoff" },
		{ CFG.LIFTOFF_T, CFG.STAGE1_END, "liftoffStage1" },
		{ CFG.STAGE1_END, CFG.STAGE2_END, "stage1Stage2" },
		{ CFG.STAGE2_END, CFG.REENTRY_T, "stage2Reentry" },
		{ CFG.REENTRY_T, CFG.IMPACT_T, "reentryImpact" },
		{ CFG.IMPACT_T, CFG.WORLD_JOIN, "impactWorld" },
		{ CFG.WORLD_JOIN, CFG.WORLD_END, "worldEnd" },
	}
	local ok = true
	for i = 1, #order do
		local a = order[i][1]
		local b = order[i][2]
		if not (a < b) then
			fail(order[i][3], tostring(a) .. ">=" .. tostring(b))
			ok = false
		end
	end
	if ok then
		pass("timeline", "ok")
	end
end

function SELF.checkNoLabels()
	local playerGui = Player:FindFirstChild("PlayerGui")
	if not playerGui then
		pass("noLabels", "no gui")
		return
	end
	local labels = 0
	local stack = { playerGui }
	while #stack > 0 do
		local node = table.remove(stack)
		if node:IsA("TextLabel") or node:IsA("TextButton") or node:IsA("TextBox") then
			labels = labels + 1
		end
		local children = node:GetChildren()
		for i = 1, #children do
			table.insert(stack, children[i])
		end
	end
	if labels > 0 then
		fail("noLabels", labels)
	else
		pass("noLabels", 0)
	end
end

function SELF.checkSounds()
	local ok = true
	for name, cue in pairs(S.cues or {}) do
		if cue.ids == nil or #cue.ids == 0 then
			fail("cueIds:" .. tostring(name), 0)
			ok = false
		end
	end
	if ok then
		pass("soundBanks", "ok")
	end
end

function SELF.checkScene()
	local cam = workspace.CurrentCamera
	if cam and C.active and cam.CameraType ~= Enum.CameraType.Scriptable then
		fail("cameraType", tostring(cam.CameraType))
	else
		pass("cameraType", "ok")
	end
	if ST.missile and M.core then
		local size = M.core.Size
		local longest = math.max(size.X, size.Y, size.Z)
		if longest > 40 then
			pass("missileLength", longest)
		else
			fail("missileLength", longest)
		end
	end
	if ST.impactPos then
		local d = (ST.impactPos - ST.siloPos).Magnitude
		if d < 1200 then
			fail("siloDistance", d)
		else
			pass("siloDistance", d)
		end
	end
end

function SELF.run()
	SELF.errors = 0
	SELF.checks = 0
	SELF.items = {}
	SELF.checkBanks()
	SELF.checkTimeline()
	SELF.checkNoLabels()
	SELF.checkSounds()
	SELF.checkScene()
	if SELF.errors == 0 then
		print("[NUKE] selfcheck passed: " .. tostring(SELF.checks) .. " checks")
	else
		warn("[NUKE] selfcheck errors: " .. tostring(SELF.errors))
	end
	return SELF.errors == 0
end

task.defer(function()
	SELF.checkBanks()
	SELF.checkTimeline()
end)
