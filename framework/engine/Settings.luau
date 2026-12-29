--!strict
-- The numbers of the engine's side, all in one place. While a game runs, an attribute with the same name on
-- `ReplicatedStorage.Blood` goes before the number here, so that something can be tried without a build.
local Settings = {
	--- Steps a second. Roblox knows 60, 30, 15, 10, 5 and 1.
	StepsASecond = 60,
	--- A device that guessed wrong stays wrong as long as nothing changes on the server. So the server touches what a device
	--- guesses right after it refused its player something, and once every so many seconds without a reason; 0 is never.
	TouchAfterRefusal = true,
	TouchEvery = 1,
	--- Whether a device also runs ahead the rules of the few big things near its player. Then these may bump into its player and
	--- their machine; else they go through each other, because what is guessed must not bump into what is not.
	GuessNear = false,
	--- Of a kind with more things than this in the place, none counts as one of the few.
	GuessFew = 8,
	--- How near, in studs.
	GuessWithin = 120,
	--- Whether all places of a step are written in one call.
	BulkMove = true,
	--- So many asks by a button does the server take from one player in a second.
	AsksASecond = 10,
	--- In Studio saves stay in the memory of the server. With this they go to Roblox's data store, but to one for tests alone,
	--- never to the one with the saves of your players.
	RealSaves = false,
}

return {
	get = function(name: string): any
		local tried = (script.Parent :: any):GetAttribute(name)
		return if tried ~= nil then tried else (Settings :: any)[name]
	end,
}
