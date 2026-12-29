--native engine.Vector3=Vector3 --native engine.Pose=Pose
local Vector3 = { new = function(x: number, y: number, z: number): any return vector.create(x, y, z) end }
local Pose = { new = function(at: any, turn: number): any return table.freeze({ At = at, Turn = turn }) end }
