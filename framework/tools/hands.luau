-- What only a player's device does with their hands: where they aim, a button that stays down, how old their picture is. It stands in front of
-- visit.luau, which knows the server alone. The camera, the mouse and the actions here are made up, as Roblox's documentation has them; whether
-- it feels right, only a device says.
do
	local function holds(what: string, so: any) if not so then error(`the hands of a device: {what}`, 0) end end
	local function near(a, b) return (a - b).Magnitude < 0.001 end

	-- -------------------------------------------------------- what the stand-in does not have

	local index = vector_of.__index
	function vector_of.__index(v, name)
		if name == "Unit" then return v / v.Magnitude end
		if name == "Dot" then return function(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end end
		return index(v, name)
	end
	function method.GetState(action) return own(action).state end
	local fired = 0
	function method.Fire(bind, state) fired += 1; own(bind.Parent).state = state end
	function task.delay(long, f) task.spawn(function() task.wait(long); f() end) end
	for _, name in { "InputBegan", "Activated", "DescendantRemoving" } do EVENTS[name] = true end
	local function wait(long) seconds += long; wake() end
	local mouse = { PreferredInput = "KeyboardAndMouse", MouseBehavior = "Default", InputEnded = signal(), WindowFocusReleased = signal() }
	function mouse.GetMouseLocation() return { X = 10, Y = 20 } end
	local inputs = Instance.new("Folder", "Inputs")
	local gun = Instance.new("InputContext", "Gun", inputs)
	Instance.new("InputAction", "Fire", gun).Type = "Bool"
	services.UserInputService, services.ReplicatedStorage = mouse, Instance.new("ReplicatedStorage")
	services.ContentProvider, services.SoundService = {}, Instance.new("SoundService")
	services.ProximityPromptService.PromptShown, services.ProximityPromptService.PromptHidden = signal(), signal()
	inputs.Parent = services.ReplicatedStorage
	function method.Clone(i)
		local copy = Instance.new(i.ClassName, i.Name)
		for name, v in own(i).props do copy[name] = v end
		for _, kid in i:GetChildren() do kid:Clone().Parent = copy end
		return copy
	end
	RaycastParams = { new = function() return {} end }
	local cast, meets = nil, nil
	local function wall(at, clear) return { Position = at, Instance = { Anchored = true, Transparency = clear or 0, LocalTransparencyModifier = 0 } } end
	function method.Raycast(_, from, way, params) cast = { from = from, way = way, but = params.ExcludeInstances }; return meets end

	local Hands = make.Hands()
	made.Hands = Hands
	local me = Instance.new("Player", "Ada")
	me.UserId = 1
	Instance.new("PlayerGui", "PlayerGui", me)
	Hands.give(me)
	Hands.find(me)

	-- -------------------------------------------------------- the action

	local function aim_of() return me.Blood:FindFirstChild("Aim") end
	holds("nobody gets an aim in a game that does not ask for it", aim_of() == nil)
	Hands.let_aim(me)
	local action = aim_of()
	Hands.let_aim(me)
	holds("who has one gets no second", action and aim_of() == action and #me.Blood:GetChildren() == 3)
	holds("its length may be more than one", action.Script.ClampMagnitudeToOne == false and action.Type == "Direction3D")

	-- -------------------------------------------------------- where it points

	local figure = Instance.new("Model", "Ada", workspace)
	Instance.new("Part", "HumanoidRootPart", figure).CFrame = CFrame.new(0, 3, 0)
	-- twelve studs behind the figure and five above it; it looks straight ahead
	local looked
	workspace.CurrentCamera = {
		ViewportSize = Vector3.new(800, 600, 0),
		ViewportPointToRay = function(_, x, y) looked = { x, y }; return { Origin = Vector3.new(0, 8, 12), Direction = Vector3.new(0, 0, -1) } end,
	}
	Hands.aim(me, nil, 0)
	holds("without a figure nobody aims", own(action).state == nil)
	me.Character = figure
	local mech = Instance.new("Model", "Mech", workspace)
	meets = wall(Vector3.new(0, 8, -30))
	Hands.aim(me, mech, 0.118)
	holds("a mouse points itself", looked[1] == 10 and looked[2] == 20)
	holds("a pointer means all that it can lie on", near(cast.from, Vector3.new(0, 8, 12)) and near(cast.way, Vector3.new(0, 0, -2000)))
	holds("it goes through their own figure and what they sit in", cast.but[1] == figure and cast.but[2] == mech)
	local aim = own(action).state
	holds("the way goes from the eyes to what the ray met", near(aim / aim.Magnitude, Vector3.new(0, 3.5, -30).Unit))
	holds("its length is one and the age, in hundredths", math.abs(aim.Magnitude - 1.12) < 0.0001)
	local before = fired
	Hands.aim(me, mech, 0.121)
	holds("what did not change is not sent", fired == before)
	Hands.aim(me, mech, 7)
	holds("no picture is older than a quarter of a second", math.abs(own(action).state.Magnitude - 1.25) < 0.0001)
	meets = wall(Vector3.new(0, 8, -50), 1)
	meets.Instance.Anchored = false
	Hands.aim(me, nil, 0)
	holds("the clear body of something that moves is meant", near(own(action).state, Vector3.new(0, 3.5, -50).Unit))
	meets = nil
	Hands.aim(me, nil, 0)
	holds("into the sky it goes to the end of the ray", near(own(action).state, Vector3.new(0, 3.5, -1988).Unit))
	local function hand_of(part) return Hands.of({ code = { hand = function() return {} end } }, { id = 1, inst = me, part = part }, 1, 1 / 60) end
	holds("a hand brings it into the step", near(hand_of(figure:FindFirstChild("HumanoidRootPart")).aim, own(action).state))
	holds("who has no figure aims nowhere, whatever their device says", hand_of(nil).aim == nil)
	mouse.MouseBehavior = "LockCenter"
	Hands.aim(me, nil, 0)
	holds("a mouse that is held in the middle points there", looked[1] == 400 and looked[2] == 300)
	holds("and what is between the camera and the figure is not meant", near(cast.from, Vector3.new(0, 8, 0)))
	mouse.MouseBehavior = "Default"
	for _, with in { "Touch", "Gamepad" } do
		looked, mouse.PreferredInput = nil, with
		Hands.aim(me, nil, 0)
		holds(`{with} aims with the middle`, looked[1] == 400 and looked[2] == 300)
	end

	mouse.PreferredInput = "KeyboardAndMouse"

	-- A camera 40 studs behind the figure and 40 above it. The ground is at 0, and somebody as wide as a ball of 5 studs stands on it, on any side.
	do
		local flat, before = workspace.CurrentCamera, method.Raycast
		for _, at in { Vector3.new(0, 3, -20), Vector3.new(10, 3, 0), Vector3.new(0, 3, 6), Vector3.new(14, 3, 14), Vector3.new(0, 3, 12), Vector3.new(0, 3, 20) } do
			local eye = Vector3.new(0, 43, 40)
			workspace.CurrentCamera = { ViewportSize = flat.ViewportSize, ViewportPointToRay = function() return { Origin = eye, Direction = (at - eye).Unit } end }
			local roof = wall(nil, 1)
			function method.Raycast(_, from, way, params)
				-- over all of it lies a roof that the game hides
				if from.Y > 20 and not table.find(params.ExcludeInstances, roof.Instance) then return roof end
				local to = way.Unit
				local along, ground = (at - from):Dot(to), from.Y / -to.Y
				local beside = (at - from - to * along).Magnitude
				local till = if beside < 2.5 then along - math.sqrt(2.5 ^ 2 - beside ^ 2) else math.huge
				if till < 0 or from.Y < 0 then till = math.huge end
				if ground > 0 then till = math.min(till, ground) end
				return if till < math.huge then wall(from + to * till) else nil
			end
			Hands.aim(me, nil, 0)
			local way, to = own(action).state, at - Vector3.new(0, 4.5, 0)
			local along = to:Dot(way)
			holds(`from above a pointer on somebody at {at.X},{at.Z} aims at them`, along > 0 and (to - way * along).Magnitude <= 2.5)
		end
		method.Raycast, workspace.CurrentCamera = before, flat
	end

	-- What one sits in is left out, with what it hangs on, and not the stand in whose model it was built.
	local human, seat = Instance.new("Humanoid", "Humanoid", figure), Instance.new("Seat", "Seat", mech)
	human.MoveDirection, human.SeatPart = Vector3.zero, seat
	local stand = Instance.new("Model", "Stand", workspace)
	local rows, hangs = { { inst = stand, of = 0 }, { inst = mech, of = 1 } }, false
	local sits = { late = 0, look = { frame = nothing }, draw = { frame = nothing }, side = {
		me = me, aims = true, rows = rows, thing_of = function() return 2 end, carried = function(_, row) return hangs and row.of ~= 0 end,
	} }
	need("Device").frame(sits)
	holds("somebody in a mech aims past it", cast.but[2] == mech)
	hangs = true
	need("Device").frame(sits)
	holds("and past what that hangs on", cast.but[2] == stand)
	human.Parent, stand.Parent = nil, nil

	-- -------------------------------------------------------- a button that stays down

	local asked = {}
	local look = need("Look").new(
		{ me = me, kinds = {}, prompts = {}, order = {}, say = function(_, text) error(text, 0) end, code = {
			screen_kinds = function() return {} end, screens = function() return {} end, why = function() return "" end,
			press = function(hand, name) return { wants = name } end,
		} },
		function(name) table.insert(asked, name); Hands.ask(me, name) end,
		function(name, down) if down then return Hands.down(me, name) end Hands.up(me, name); return true end
	)
	local function button(asks)
		local b = Instance.new("TextButton", asks, me.PlayerGui)
		b:SetAttribute("Asks", asks)
		b.Interactable, b.Visible, b.Text, b.BackgroundTransparency = true, true, asks, 0
		return b
	end
	local fire, buy = button("Fire"), button("Buy")
	for n = 1, 3 do look:frame({ now = n, hands = { all = { {} } } }) end
	local pull = me.Gun:FindFirstChild("Fire")
	local function finger(kind) return { UserInputType = kind, UserInputState = "Begin" } end
	local one, other = finger("Touch"), finger("Touch")
	fire.InputBegan.fire(one)
	holds("it is down as soon as the finger is", own(pull).state == true)
	wait(3)
	mouse.InputEnded.fire(other)
	holds("another finger does not let it go", own(pull).state == true)
	mouse.InputEnded.fire(one)
	fire.Activated.fire(one)
	wait(0.01)
	holds("it is up when this one is, and its click is no second press", own(pull).state == false and #asked == 0)
	wait(0.3)
	fire.InputBegan.fire(one)
	wait(0.02)
	mouse.InputEnded.fire(one)
	wait(0.02)
	holds("a short touch lasts a tenth of a second", own(pull).state == true)
	wait(0.1)
	holds("and no longer", own(pull).state == false)
	wait(0.3)
	fire.InputBegan.fire(finger("MouseButton1"))
	wait(1)
	mouse.WindowFocusReleased.fire()
	wait(0.3)
	holds("nothing stays down when the window is left", own(pull).state == false)
	-- One for the left thumb and one for the right.
	local right = button("Fire")
	for n = 4, 8 do look:frame({ now = n, hands = { all = { {} } } }) end
	for _, second in { right, fire } do
		for _, first in { one, other } do
			fire.InputBegan.fire(one)
			wait(1)
			second.InputBegan.fire(other)
			wait(0.3)
			mouse.InputEnded.fire(first)
			wait(0.3)
			holds("it is down as long as one finger is on a button for it", own(pull).state == true)
			mouse.InputEnded.fire(if first == one then other else one)
			wait(0.3)
			holds("and up with the last one", own(pull).state == false)
		end
	end
	fire.InputBegan.fire(one)
	fire.InputBegan.fire(one)
	mouse.InputEnded.fire(one)
	wait(0.3)
	holds("one finger counts once", own(pull).state == false)
	right.Parent = nil
	fire.Activated.fire(finger("Gamepad1"))
	holds("a gamepad that clicks it presses it", own(pull).state == true and asked[1] == "Fire")
	wait(0.3)
	holds("for a moment", own(pull).state == false)
	fire.Interactable = false
	fire.InputBegan.fire(one)
	holds("a grey one is not pressed", own(pull).state == false)
	buy.InputBegan.fire(one)
	mouse.InputEnded.fire(one)
	holds("one without an action waits for the click", #asked == 1)
	buy.Activated.fire(one)
	holds("and asks then", asked[2] == "Buy")

	-- -------------------------------------------------------- how old the picture is

	local device = { ages = {}, late = 0, side = { me = me, find = nothing, kinds = {}, id_of = {}, for_tests = nothing } }
	workspace.AuthorityMode = "Server"
	me:SetAttribute("Playing", nil)
	need("Device").start(device)
	for _, age in { 0.1, 0.12, 0.9, 0.11, 0.1, 0.12 } do
		seconds += 1
		script.Parent:SetAttribute("Clock", seconds - age)
	end
	holds("it is the middle one of the last five", math.abs(device.late - 0.12) < 0.0001)

	-- the visit begins with nothing of this
	made.Hands, made.Look, made.Device, made.Draw, seconds = nil, nil, nil, nil, 0
	own(workspace).on, own(script.Parent).on, own(script.Parent).attrs.Clock = {}, {}, nil
	services.Players.PlayerAdded, services.Players.PlayerRemoving, services.ProximityPromptService.PromptTriggered = signal(), signal(), signal()
	figure.Parent, mech.Parent = nil, nil
	tell("the hands of a device do as they should")
end
