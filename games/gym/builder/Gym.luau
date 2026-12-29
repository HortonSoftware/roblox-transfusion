-- What the game looks for in the gym: `GYM` of games/gym/places_tests.blood, word for word. The check reads it.
-- One instance a line, children two spaces deeper: `#Tag`, `@x,y,z` where it stands, `Name=value` an attribute, `:Name=value` a property.
return [[
StarterPlayer Credits=500
Workspace :AuthorityMode="Server"
  Spawn SpawnLocation @20,3,6
  WallNorth Part @0,3,-140 :Size=400,40,10
  WallSouth Part @0,3,60 :Size=400,40,10
  MechSpot Model #Exhibit @0,3,-30 Reach=90 Wait=5
    Board Part
      Face SurfaceGui
        Sign TextLabel
    Mech Model #Mech @0,3,-20 Model="Scout"
      Seat Seat
      Prompt ProximityPrompt :ActionText="Get in" Asks="Board"
      Lamp SpotLight
      Motor AudioPlayer
    Kaiju Model #Kaiju @0,3,-70 Health=300 Full=300
  DoorSpot Model #Exhibit @100,3,-30 Reach=30 Wait=5
    Board Part
      Face SurfaceGui
        Sign TextLabel
    Door Model #Door @100,3,-30 Stay=3
      Hinge HingeConstraint
      Prompt ProximityPrompt :ActionText="Open" Asks="Open"
  ShopSpot Model #Exhibit @-100,3,-30 Reach=30 Wait=5
    Board Part
      Face SurfaceGui
        Sign TextLabel
    Terminal Model #Terminal @-100,3,-30
]]
