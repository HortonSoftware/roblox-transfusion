--native records.Vector3=Vector3 --native records.Pose=Pose --native records.Size=Size
local Vector3 = { new = function(x: any, y: any, z: any): any return vector.create(x or 0, y or 0, z or 0) end }
local Pose = { new = function(at: any, turn: any): any return table.freeze({ At = at or vector.zero, Turn = turn or 0 }) end }
local Size = { new = function(wide: any, high: any, deep: any): any return table.freeze({ Wide = wide or 0, High = high or 0, Deep = deep or 0 }) end }
