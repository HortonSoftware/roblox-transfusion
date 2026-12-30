--!strict
-- What one feels of a fight beside the two bodies: sparks and splinters, dust, light, the ring over the floor, a camera that shakes a little, and
-- the sounds that come later than the moment of a cue or go on all the time. The cues of the place call it, once for each moment and on every
-- device. It is only for eye and ear: no rule reads anything of it.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local V = Vector3.new
local rgb = Color3.fromRGB

-- As in games/gym: how far a blow reaches, when a fist has come to its target, when the fists of a stomp meet the floor, and how fast and far its
-- ring runs. When the kaiju falls stands in games/gym/shapes.
local REACH, HEAVY_REACH = 14, 17
local LANDS, HEAVY_LANDS = 0.15, 0.24
local STRIKES, RUNS, FAR = 0.6, 45, 45
local FALLS = 1.5
-- The steps one hears of each: how loud, how fast the recording is played, and the fewest seconds from one to the next. Not each step is
-- heard, for a gallop on four limbs would be a drum roll.
local TREADS = { Mech = { loud = 0.4, speed = 1, apart = 0.6 }, Kaiju = { loud = 0.7, speed = 0.7, apart = 0.75 } }
local FEET = { Mech = { "LeftFoot", "RightFoot" }, Kaiju = { "LeftHand", "RightHand", "LeftFoot", "RightFoot" } }

local WHITE, COLD, BLOOD = rgb(255, 246, 232), rgb(230, 236, 244), rgb(190, 8, 22)
local SQUARE, SMOKE = "rbxasset://textures/particles/SquareParticle.png", "rbxasset://textures/particles/smoke_main.dds"
local WAVE = "rbxasset://textures/particles/explosion01_shockwave_main.dds"

local range, sizes, all = NumberRange.new, NumberSequence.new, Vector2.new(180, 180)
local function from_to(...: number): NumberSequence
	local keys, given = {}, { ... }
	for i = 1, #given, 2 do keys[(i + 1) / 2] = NumberSequenceKeypoint.new(given[i], given[i + 1]) end
	return sizes(keys)
end
local FADES = from_to(0, 0, 0.7, 0, 1, 1)
local KINDS: { [string]: { [string]: any } } = {
	Sparks = {
		Texture = SQUARE, Color = ColorSequence.new(WHITE), LightEmission = 1, LightInfluence = 0, Brightness = 3, Lifetime = range(0.15, 0.5),
		Speed = range(20, 75), Drag = 2, Acceleration = V(0, -70, 0), SpreadAngle = all, Size = sizes(0.34, 0), Squash = sizes(1.6),
		Orientation = Enum.ParticleOrientation.VelocityParallel,
	},
	Splinters = {
		Texture = SQUARE, Color = ColorSequence.new(rgb(20, 20, 21)), LightInfluence = 1, Lifetime = range(0.6, 1.2), Speed = range(14, 42),
		Acceleration = V(0, -80, 0), SpreadAngle = Vector2.new(75, 75), Size = from_to(0, 0.42, 1, 0.2), Squash = sizes(0.7), Transparency = FADES,
		Rotation = range(0, 360), RotSpeed = range(-400, 400),
	},
	Drops = {
		Texture = SQUARE, Color = ColorSequence.new(BLOOD), LightInfluence = 0.3, Lifetime = range(0.5, 1), Speed = range(10, 26),
		Acceleration = V(0, -70, 0), SpreadAngle = Vector2.new(65, 65), Size = from_to(0, 0.6, 1, 0.35), Transparency = FADES, Rotation = range(0, 360),
	},
	Dust = {
		Texture = SMOKE, Color = ColorSequence.new(rgb(150, 148, 144)), LightInfluence = 1, Lifetime = range(0.5, 1.2), Speed = range(4, 13), Drag = 3,
		SpreadAngle = Vector2.new(80, 80), Size = from_to(0, 1.6, 1, 5.5), Transparency = from_to(0, 0.55, 1, 1), Rotation = range(0, 360),
	},
	-- Around in a circle, as fast as the ring runs. It is not seen at first, when all of it is still in one spot.
	Around = {
		Texture = SMOKE, Color = ColorSequence.new(rgb(170, 168, 164)), LightInfluence = 1, Lifetime = range(FAR / RUNS), Speed = range(RUNS * 0.94, RUNS),
		EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(0, 180), Rotation = range(0, 360), Size = from_to(0, 2, 1, 7),
		Transparency = from_to(0, 1, 0.2, 0.45, 1, 1),
	},
	Wave = {
		Texture = WAVE, Color = ColorSequence.new(WHITE), LightEmission = 1, LightInfluence = 0, Brightness = 2, Lifetime = range(0.22), Speed = range(0),
		Size = from_to(0, 3, 1, 20), Transparency = from_to(0, 0, 1, 1),
	},
	Breath = {
		Texture = SMOKE, Color = ColorSequence.new(COLD), LightEmission = 0.4, LightInfluence = 0.5, Lifetime = range(0.5, 1), Speed = range(18, 34),
		Drag = 2, EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(16, 24), Rotation = range(0, 360), Rate = 60,
		Size = from_to(0, 1, 1, 7), Transparency = from_to(0, 0.5, 1, 1),
	},
}

-- What is heard at the moment itself stands in Cues.model.json, with distances of its own. What this file plays, but for the hum, is as loud as
-- it gets up to 40 studs away, for a pilot's camera stands at 27 to 60, then less and less, and from 400 on nothing.
local SOUNDS = { Stone = 75118594843062, Slam = 78441343164247, Rubble = 72803828814941, Motor = 135472559601203, Hum = 112735951134561 }
local HEARD = range(40, 400)

local function wire(from: Instance, to: Instance)
	local it = Instance.new("Wire")
	it.SourceInstance, it.TargetInstance, it.Parent = from, to, from
end
-- Gives an AudioPlayer its recording, and has it sound from where it stands. `dull`: only the lowest of it is heard.
local function voice(it: AudioPlayer, name: string, loud: number, speed: number, dull: boolean?)
	local mouth = Instance.new("AudioEmitter")
	it.Asset, it.Volume, it.PlaybackSpeed = "rbxassetid://" .. SOUNDS[name], loud, speed
	mouth.DistanceAttenuationMode, mouth.DistanceAttenuationBounds, mouth.Parent = Enum.DistanceAttenuationMode.InverseTapered, HEARD, it.Parent
	if not dull then wire(it, mouth) return end
	local low = Instance.new("AudioFilter")
	low.FilterType, low.Frequency, low.Parent = Enum.AudioFilterType.Lowpass12dB, 300, it.Parent
	wire(it, low)
	wire(low, mouth)
end
-- No two of them are quite alike, so that the ear does not tire. `from`: how many seconds of it are left out.
local function sound(name: string, on: Instance, loud: number, speed: number, from: number?, dull: boolean?)
	local it = Instance.new("AudioPlayer")
	it.Parent = on
	voice(it, name, loud, speed * (0.9 + 0.2 * math.random()), dull)
	it.TimePosition = from or 0
	it:Play()
end
-- One of each is kept, so that it has been loaded when it is needed.
for name, asset in SOUNDS do
	local it = Instance.new("AudioPlayer")
	it.Name, it.Asset, it.Parent = name, "rbxassetid://" .. asset, script
end

local function emitter(kind: string, parent: Instance): ParticleEmitter
	local it: any = Instance.new("ParticleEmitter")
	for key, value in KINDS[kind] do it[key] = value end
	it.Enabled, it.Parent = false, parent
	return it
end
-- A spot in the world that stays for 4 seconds, for light, particles and sound.
local function spot(at: CFrame): Attachment
	local it = Instance.new("Attachment")
	it.CFrame, it.Parent = at, workspace.Terrain
	Debris:AddItem(it, 4)
	return it
end
local function burst(on: Attachment, kinds: { [string]: number })
	for kind, many in kinds do
		local it = emitter(kind, on)
		task.defer(it.Emit, it, many)
	end
end
local function ease(it: Instance, seconds: number, to: { [string]: any }, style: Enum.EasingStyle?)
	TweenService:Create(it, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), to):Play()
end
-- Some eyes cannot bear more than three flashes in a second, so a fourth one is left out.
local shone = { -9, -9, -9 }
local function flash(on: Instance, color: Color3, bright: number, far: number, seconds: number)
	local now = os.clock()
	if now - shone[1] < 1 then return end
	shone = { shone[2], shone[3], now }
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Parent = color, bright, far, on
	ease(light, seconds, { Brightness = 0 })
	Debris:AddItem(light, seconds)
end

-- The camera is pushed and not turned: Roblox's own camera reads its turn from the last picture, and would drift away.
local push = 0
local function shake(at: Vector3, power: number)
	if GuiService.ReducedMotionEnabled then return end
	local far = (workspace.CurrentCamera.CFrame.Position - at).Magnitude
	push = math.max(push, power * math.clamp(1.3 - far / 100, 0, 1))
end

-- A piece of a limb. Which one is not said: on a device they need not stand in the order in which they were built.
local function limb(body: Instance, name: string): BasePart?
	local it = body:FindFirstChild(name)
	return it and it:FindFirstChildWhichIsA("BasePart")
end
-- Where one sees that limb, or its body when it is not there. A mech holds a kaiju off, so that one is not drawn where the rules have it.
local function seen(body: Model, name: string): Vector3
	return (limb(body, name) or body.PrimaryPart :: BasePart).Position
end

-- Waits until so many seconds after the moment `name` of a thing. The rules count in the same time, so what one sees is where they have it.
local function wait_for(thing: Instance, name: string, seconds: number)
	task.wait(seconds - (time() - (thing:GetAttribute(name) or time())))
end

local Effects = {}

-- The fist that is farthest ahead is the one that strikes. It meets stone when a kaiju is near enough.
function Effects.swung(mech: Model)
	local heavy = (mech:GetAttribute("Swing") or 0) % 3 == 2
	wait_for(mech, "Swung", if heavy then HEAVY_LANDS else LANDS)
	local root = mech.PrimaryPart :: BasePart
	local look, near = root.CFrame.LookVector, false
	for _, kaiju in CollectionService:GetTagged("Kaiju") do
		local far = kaiju:GetPivot().Position - root.Position
		near = near or far.Magnitude <= (if heavy then HEAVY_REACH else REACH) and kaiju:IsDescendantOf(workspace)
	end
	local fist, ahead = nil :: BasePart?, 0
	for _, name in { "LeftFist", "RightFist" } do
		local part = limb(mech, name)
		local far = if part then (part.Position - root.Position):Dot(look) else 0
		if far > ahead then fist, ahead = part, far end
	end
	if not (near and fist) then return end
	local at = spot(CFrame.lookAlong(fist.Position + look * 1.5, -look))
	burst(at, if heavy then { Sparks = 70, Splinters = 36, Dust = 10, Wave = 1 } else { Sparks = 26, Splinters = 12, Dust = 4, Wave = 1 })
	sound("Stone", at, if heavy then 0.6 else 0.55, if heavy then 0.8 else 1)
	sound("Rubble", at, if heavy then 0.35 else 0.2, if heavy then 1 else 1.3, 0.1 + 0.6 * math.random())
	if heavy then sound("Slam", at, 0.3, 1.1) end
	flash(at, WHITE, if heavy then 6 else 4, if heavy then 40 else 26, if heavy then 0.35 else 0.2)
	shake(at.WorldPosition, if heavy then 1.1 else 0.4)
end

-- The ribbon between its nozzles, and what they blow out.
function Effects.boosted(mech: Model)
	local ribbon, root = mech:FindFirstChild("Ribbon", true) :: Trail?, mech.PrimaryPart :: BasePart
	if not ribbon then return end
	ribbon.Enabled = true
	task.delay(0.35, function() ribbon.Enabled = false end)
	local at = spot(root.CFrame * CFrame.new(0, 4, 6) * CFrame.Angles(math.rad(110), 0, 0))
	burst(at, { Sparks = 40, Dust = 14 })
	flash(ribbon.Parent :: Instance, WHITE, 6, 36, 0.4)
	shake(root.Position, 0.35)
end

-- A light that climbs out of its shoulders and burns down.
function Effects.flared(mech: Model)
	local at = spot(mech:GetPivot() * CFrame.new(0, 11, 2))
	local sparks = emitter("Sparks", at)
	sparks.Rate, sparks.Enabled = 90, true
	ease(at, 1.6, { Position = at.Position + V(0, 20, 0) })
	flash(at, WHITE, 16, 60, 2.4)
	task.delay(1.8, function() sparks.Enabled = false end)
end

-- What is thrown back slides, and the floor under it smokes.
function Effects.thrown(thing: Model)
	local floor = thing:GetPivot().Y - 2.6
	for _ = 1, 6 do
		burst(spot(CFrame.new(seen(thing, "Hips") * V(1, 0, 1) + V(0, floor, 0))), { Dust = 5, Sparks = 4 })
		task.wait(0.07)
	end
end

-- It loses blood.
function Effects.hurt(mech: Model)
	local tank = limb(mech, "Blood")
	if not tank then return end
	local at = spot(tank.CFrame.Rotation + tank.Position + V(0, 1, 0))
	burst(at, { Drops = 34, Sparks = 18 })
	flash(at, WHITE, 6, 26, 0.25)
	shake(at.WorldPosition, 0.9)
end

function Effects.roaring(kaiju: Model)
	local jaw = limb(kaiju, "Jaw")
	if not jaw then return end
	local mouth = Instance.new("Attachment")
	mouth.Parent = jaw
	mouth.WorldCFrame = CFrame.lookAlong(jaw.Position, (jaw.Position - seen(kaiju, "Hips")) * V(1, 0, 1))
	Debris:AddItem(mouth, 2.5)
	local breath = emitter("Breath", mouth)
	flash(jaw, COLD, 5, 36, 1.2)
	for _ = 1, 8 do
		breath.Enabled = true
		shake(jaw.Position, 0.35)
		task.wait(0.12)
	end
	breath.Enabled = false
end

-- Where the ring is, by four beams that are a quarter of it each. They run in a straight line outward, and so it stays round.
local QUARTER = 0.5523 -- of the radius: how far the two middle points of the curve lie from its ends
local function ring(middle: Vector3)
	local ends = {}
	for i = 0, 3 do
		local out = CFrame.Angles(0, -math.pi / 2 * i, 0)
		ends[i] = spot(CFrame.new(middle) * out * CFrame.Angles(0, -math.pi / 2, 0))
		ease(ends[i], FAR / RUNS, { Position = middle + out * V(FAR, 0, 0) }, Enum.EasingStyle.Linear)
	end
	for i = 0, 3 do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1, beam.Segments = ends[i], ends[(i + 1) % 4], 24
		beam.Width0, beam.Width1, beam.Color, beam.LightEmission, beam.LightInfluence = 2.4, 2.4, ColorSequence.new(WHITE), 1, 0
		beam.Transparency, beam.CurveSize0, beam.CurveSize1, beam.Parent = sizes(0.1), 0, 0, ends[i]
		ease(beam, FAR / RUNS, { CurveSize0 = FAR * QUARTER, CurveSize1 = FAR * QUARTER, Width0 = 0.6, Width1 = 0.6 }, Enum.EasingStyle.Linear)
		Debris:AddItem(beam, FAR / RUNS)
	end
end
-- The floor cracks around the fists, and after a while it is whole again.
local function cracks(middle: Vector3)
	local many = 9
	for i = 1, many do
		local long = math.random(5, 13)
		local out = CFrame.new(middle) * CFrame.Angles(0, (i + math.random() * 0.7) * 2 * math.pi / many, 0)
		local it = Instance.new("WedgePart")
		it.Anchored, it.CanCollide, it.CanQuery, it.CanTouch, it.CastShadow = true, false, false, false, false
		-- It lies on its side, so that it runs out to a point.
		it.Size, it.CFrame = V(0.04, 0.9, long), out * CFrame.new(0, 0, -1.5 - long / 2) * CFrame.Angles(0, 0, math.rad(90))
		it.Material, it.Color, it.Parent = Enum.Material.Slate, Color3.new(), workspace.CurrentCamera
		task.delay(2.5, ease, it, 1, { Transparency = 1 })
		Debris:AddItem(it, 3.5)
	end
end
function Effects.stomped(kaiju: Model)
	local from = (kaiju.PrimaryPart :: BasePart).Position - V(0, 2.8, 0)
	wait_for(kaiju, "Stomped", STRIKES)
	-- The ring runs from where the rules have it. All else comes from under its fists.
	ring(from)
	burst(spot(CFrame.new(from + V(0, 0.8, 0))), { Around = 90 })
	local fists = (seen(kaiju, "LeftHand") + seen(kaiju, "RightHand")) / 2 * V(1, 0, 1) + V(0, from.Y, 0)
	cracks(fists - V(0, 0.12, 0))
	local at = spot(CFrame.new(fists + V(0, 0.8, 0)))
	burst(at, { Splinters = 50, Dust = 16 })
	sound("Slam", at, 0.6, 1)
	sound("Rubble", at, 0.4, 1)
	-- High above the dust: a light in the middle of it would make one white ball of it.
	flash(spot(CFrame.new(fists + V(0, 13, 0))), COLD, 4, 45, 0.6)
	shake(fists, 1.5)
end

function Effects.stunned(kaiju: Model)
	local at = spot(CFrame.new(seen(kaiju, "Head")))
	burst(at, { Splinters = 40, Dust = 20 })
	shake(at.WorldPosition, 1)
end
function Effects.dead(kaiju: Model)
	wait_for(kaiju, "MoodSince", FALLS)
	local at = spot(CFrame.new(seen(kaiju, "Hips") * V(1, 0, 1) + V(0, kaiju:GetPivot().Y - 2, 0)))
	burst(at, { Dust = 50, Splinters = 40 })
	sound("Slam", at, 0.65, 0.75)
	sound("Rubble", at, 0.4, 0.9)
	shake(at.WorldPosition, 1.3)
end

-- ------------------------------------------------------------ what goes on all the time

-- The motor of a mech runs as long as its lamp is on, which is for a pilot. How high it howls is a rule of the game.
local function runs(body: Instance)
	local motor, lamp = (body:QueryDescendants("AudioPlayer#Motor") :: any)[1], (body:QueryDescendants("SpotLight#Lamp") :: any)[1]
	if not (motor and lamp) or motor:FindFirstChildOfClass("Wire") then return end
	voice(motor, "Motor", 0, motor.PlaybackSpeed)
	local function turned()
		if lamp.Enabled then motor:Play() end
		ease(motor, 0.6, { Volume = if lamp.Enabled then 0.25 else 0 })
	end
	lamp:GetPropertyChangedSignal("Enabled"):Connect(turned)
	turned()
end

-- Dust where a heavy foot comes down: it fell in the last picture, and does no longer.
type Foot = { part: BasePart, dust: ParticleEmitter, y: number, falls: boolean }
local bodies: { [Instance]: { Foot } } = {}
local trod: { [Instance]: number } = {}
local function feet_of(body: Instance, names: { string }): { Foot }
	local feet = {}
	for _, name in names do
		local part = limb(body, name)
		if part then table.insert(feet, { part = part, dust = emitter("Dust", part), y = part.Position.Y, falls = false }) end
	end
	if #feet == #names then bodies[body] = feet; runs(body) end
	return feet
end
local function steps(dt: number)
	for tag, names in FEET do
		for _, body in CollectionService:GetTagged(tag) do
			for _, foot in bodies[body] or feet_of(body, names) do
				local y = foot.part.Position.Y
				local speed = (y - foot.y) / dt
				if foot.falls and speed > -1 then
					foot.dust:Emit(if tag == "Kaiju" then 7 else 4)
					shake(foot.part.Position, if tag == "Kaiju" then 0.3 else 0.08)
					local tread = TREADS[tag]
					if os.clock() - (trod[body] or 0) > tread.apart then
						trod[body] = os.clock()
						sound("Slam", spot(foot.part.CFrame), tread.loud, tread.speed, 0, true)
					end
				end
				foot.y, foot.falls = y, speed < -4
			end
		end
	end
end
CollectionService:GetInstanceRemovedSignal("Mech"):Connect(function(body) bodies[body], trod[body] = nil, nil end)
CollectionService:GetInstanceRemovedSignal("Kaiju"):Connect(function(body) bodies[body], trod[body] = nil, nil end)

RunService:BindToRenderStep("Shake", Enum.RenderPriority.Camera.Value + 1, function(dt)
	steps(math.max(dt, 1 / 240))
	if push < 0.01 then return end
	local camera, t = workspace.CurrentCamera, os.clock() * 36
	camera.CFrame *= CFrame.new(math.sin(t) * push, math.sin(t * 1.31 + 2) * push, 0)
	push *= math.exp(-7 * dt)
end)

-- The hall hums, everywhere alike, and as soon as this player has ears it answers to all that they hear in it.
task.spawn(function()
	local hum, walls, out = Instance.new("AudioPlayer"), Instance.new("AudioReverb"), Instance.new("AudioDeviceOutput")
	hum.Name, hum.Asset, hum.Looping, hum.Volume, hum.Parent = "Hum", "rbxassetid://" .. SOUNDS.Hum, true, 0, SoundService
	-- The sound itself goes straight to the speakers. From here comes only what the walls throw back.
	walls.Name, walls.DryLevel, walls.WetLevel, walls.DecayTime, walls.HighCutFrequency, walls.Parent = "Walls", -80, -14, 1.8, 4000, SoundService
	out.Name, out.Parent = "Hall", SoundService
	wire(hum, out)
	wire(walls, out)
	hum:Play()
	ease(hum, 3, { Volume = 0.25 })
	local ears
	repeat
		task.wait(0.5)
		ears = workspace.CurrentCamera:FindFirstChildWhichIsA("AudioListener", true)
	until ears
	wire(ears, walls)
end)

-- Who sits in a mech looks at it from so far away that they see all of it.
local me = Players.LocalPlayer
local function look_from_afar(figure: Model)
	local human = figure:WaitForChild("Humanoid") :: Humanoid
	human.Seated:Connect(function(sits, seat)
		local body: Instance? = if sits then seat else nil
		while body and not body:HasTag("Mech") do body = body.Parent end
		me.CameraMinZoomDistance, me.CameraMaxZoomDistance = if body then 27 else 0.5, if body then 60 else 14
		task.wait(0.2)
		me.CameraMaxZoomDistance = if body then 60 else 128
	end)
end
if me.Character then task.spawn(look_from_afar, me.Character) end
me.CharacterAdded:Connect(look_from_afar)

return Effects
