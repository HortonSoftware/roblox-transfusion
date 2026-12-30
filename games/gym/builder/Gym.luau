-- What the game looks for in the gym, and no more than that. The check reads it; the whole place stands in games/gym/place.txt.
-- One instance a line, children two spaces deeper: `#Tag`, `@x,y,z` where it stands, `Name=value` an attribute, `:Name=value` a property.
return [[
StarterPlayer Credits=500
Workspace :AuthorityMode="Server"
  Spawn SpawnLocation @15,3,-8
  WallNorth Part @0,3,-140 :Size=400,40,10
  WallSouth Part @0,3,60 :Size=400,40,10
  MechSpot Model #Exhibit @-20,3,-10 Reach=90 Wait=5
    Board Part
      Face SurfaceGui
        Sign TextLabel
      PutBack ProximityPrompt :ActionText="Put back" Asks="PutBack"
    Mech Model #Mech @0,3,-20 Model="Scout"
      Seat Seat
      Prompt ProximityPrompt :ActionText="Get in" Asks="Board"
      Lamp SpotLight
      Motor AudioPlayer
    Kaiju Model #Kaiju @0,3,-70 :Orientation=0,180,0 Health=300 Full=300
  DoorSpot Model #Exhibit @100,3,-30 Reach=30 Wait=5
    Board Part
      Face SurfaceGui
        Sign TextLabel :Text="Opens at the prompt, and closes by itself."
    Door Model #Door @100,3,-30 Stay=3
      Hinge HingeConstraint
      Prompt ProximityPrompt :ActionText="Open" Asks="Open"
  ShopSpot Model #Exhibit @-100,3,-30 Reach=30 Wait=5
    Board Part
      Face SurfaceGui
        Sign TextLabel :Text="Power fists hit twice as hard. With Coolant you boost every 2 seconds."
    Terminal Model #Terminal @-100,3,-30
  BriefingSpot Model #Exhibit @38,3,-22 Reach=30 Wait=5
    Board Part
      Face SurfaceGui
        Sign TextLabel :Text="A film, a question to everybody, and an answer."
    Desk Model #Desk @38,3,-22
      Air TextLabel
      Prompt ProximityPrompt :ActionText="Begin" Asks="Begin"
    Briefing Configuration #Scene
  Shots Folder
    Hall Part @-38,27,44
    Eye Part @-1,5,-46
]]
