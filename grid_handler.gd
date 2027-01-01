extends Node2D

#might wanna move level defaults somewhere else eventually
## Dictionary containing dictionaries for storing level defaults.
##
## May change this later to an array of dictionaries, or to a Resource if that feels like a better way to do this
##[br] Level default stuff: defaultX, defaultY, levelScale, playerStartX, playerStartY, playerStartFacing, and specialTilesList
const LevelDefaults = {
	"test":{
		"defaultX":12,
		"defaultY":5,
		"levelScale":0.78,
		"playerStartX":5,
		"playerStartY":0,
		"playerStartFacing":2,
		#coordinates of walls, frozen tiles, etc. that are within the grid, may add a list of crate coords later
		"specialTilesList":{
			#Use grid coords
			"-3,0" : "wall",
			"-3,1":"wall",
			"0,0":"frozen",
			"0,1":"frozen"
		}
	},
	"smile":{
		"defaultX":12,
		"defaultY":6,
		"levelScale":0.78,
		"playerStartX":-9,
		"playerStartY":-3,
		"playerStartFacing":1,
		"specialTilesList":{
			"0,-1":"wall",
			"0,1":"wall",
			"1,2":"wall",
			"2,2":"wall",
			"3,2":"wall",
			"4,-1":"wall",
			"4,1":"wall",
			"4,2":"wall",
		}
	},	
}
## Dictionary of active objects (things that can move) in a level. 
var ActiveGridCoord = {} 
## Array of active objects that are currently sliding.
var ActiveGridSliding = [] 
## Dictionary of inactive objects (tiles and walls).
var InactiveGridCoord = {} 

## level grid X size, may need to be dynamic, doubles the value entered
var ActiveGridMaxX: int #test size: 12
## level grid Y size, may need to be dynamic, doubles the value entered
var ActiveGridMaxY: int #test size: 5
## scale active objects by this number
var ActiveLevelScale: float #test size: 0.78 <- intended for 9 x 3 grid, scale everything accordingly

## semi-command pattern inputs, inputs can go to the grid, UI, or dialogue (only grid inputs can be undone)
var InputMode = "GRIDbutcooler"
## is a list, that has lists, of dictionaries of objects' dictionaries of states
##
## Order of lists are previous states, each key is the object, value is a list of metadata of the object
var GameState = []

##Object directions 
##
##RIGHT = 0, increases clockwise, NEUTRAL = 6, SPAWNED = 7
enum Direction {RIGHT,ROWN,LOWN,LEFT,LUP,RUP,NEUTRAL,SPAWNED} 
##Direction that player character is facing
var CharacterFacing := Direction.RIGHT 

#Hexagons but square internal grid cause thats easier :)
#-2- 4 hours later, square internal grid NOT easy, square internal grid fucking HARD
#okay now this has turned into general update things on board function, i should probably split it.....
#wrong! i do not want to split this: undoing game states
func InternalposToGamepos(object,moveto: Direction,force = false):
	
	#i swear, as you code, more and more ghosts appear. its sort of freaky
	if object is String:
		print(str(object)+" tried to move " + str(Direction.keys()[moveto]))
		return false
	if !(is_instance_valid(object)):
		print("ghost tried to move "+str(Direction.keys()[moveto]))
		return false
	
	var X = object.get_meta("X")
	var Y = object.get_meta("Y")
	#specific objects properties before movement validation
	if  object.get_meta("type") == "wall":
		return false
	if  object.get_meta("type") == "cubefrozen":
		force = true
	
	#update new position (if facing is RIGHT, move obj to the RIGHT)
	if moveto == Direction.RIGHT:
		if str(X+1)+","+str(Y) not in ActiveGridCoord or ActiveGridCoord[str(X+1)+","+str(Y)] is String:
			ActiveGridCoord.erase(str(X)+","+str(Y))
			X += 1
		else:
			if force and ActiveGridCoord.has(str(X+1)+","+str(Y)) and InternalposToGamepos(ActiveGridCoord[str(X+1)+","+str(Y)],moveto) == true:
				ActiveGridCoord.erase(str(X)+","+str(Y))
				X += 1
			else:
				return false
		ActiveGridCoord[str(X)+","+str(Y)] = object
	elif moveto == Direction.LEFT:
		if str(X-1)+","+str(Y) not in ActiveGridCoord or ActiveGridCoord[str(X-1)+","+str(Y)] is String:
			ActiveGridCoord.erase(str(X)+","+str(Y))
			X -= 1
		else:
			if force and ActiveGridCoord.has(str(X-1)+","+str(Y)) and InternalposToGamepos(ActiveGridCoord[str(X-1)+","+str(Y)],moveto) == true:
				ActiveGridCoord.erase(str(X)+","+str(Y))
				X -= 1
			else:
				return false
		ActiveGridCoord[str(X)+","+str(Y)] = object
	elif moveto == Direction.LOWN:
		if abs(Y) % 2 == 0:
			if str(X-1)+","+str(Y+1) not in ActiveGridCoord or ActiveGridCoord[str(X-1)+","+str(Y+1)] is String:
				ActiveGridCoord.erase(str(X)+","+str(Y))
				X -= 1
				Y += 1
			else:
				if force and ActiveGridCoord.has(str(X-1)+","+str(Y+1)) and InternalposToGamepos(ActiveGridCoord[str(X-1)+","+str(Y+1)],moveto) == true:
					ActiveGridCoord.erase(str(X)+","+str(Y))
					X -= 1
					Y += 1
				else:
					return false
		else:
			if str(X)+","+str(Y+1) not in ActiveGridCoord or ActiveGridCoord[str(X)+","+str(Y+1)] is String:
				ActiveGridCoord.erase(str(X)+","+str(Y))
				Y+= 1
			else:
				if force and ActiveGridCoord.has(str(X)+","+str(Y+1)) and InternalposToGamepos(ActiveGridCoord[str(X)+","+str(Y+1)],moveto) == true:
					ActiveGridCoord.erase(str(X)+","+str(Y))
					Y+= 1
				else:
					return false
		ActiveGridCoord[str(X)+","+str(Y)] = object
	elif moveto == Direction.ROWN:
		if abs(Y) % 2 == 1:
			if str(X+1)+","+str(Y+1) not in ActiveGridCoord or ActiveGridCoord[str(X+1)+","+str(Y+1)] is String:
				ActiveGridCoord.erase(str(X)+","+str(Y))
				X += 1
				Y += 1
			else:
				if force and ActiveGridCoord.has(str(X+1)+","+str(Y+1)) and InternalposToGamepos(ActiveGridCoord[str(X+1)+","+str(Y+1)],moveto) == true:
					ActiveGridCoord.erase(str(X)+","+str(Y))
					X += 1
					Y += 1
				else:
					return false
		else:
			if str(X)+","+str(Y+1) not in ActiveGridCoord or ActiveGridCoord[str(X)+","+str(Y+1)] is String:
				ActiveGridCoord.erase(str(X)+","+str(Y))
				Y += 1
			else:
				if force and ActiveGridCoord.has(str(X)+","+str(Y+1)) and InternalposToGamepos(ActiveGridCoord[str(X)+","+str(Y+1)],moveto) == true:
					ActiveGridCoord.erase(str(X)+","+str(Y))
					Y += 1
				else:
					return false
		ActiveGridCoord[str(X)+","+str(Y)] = object
	elif moveto == Direction.LUP:
		if abs(Y) % 2 == 0:
			if str(X-1)+","+str(Y-1) not in ActiveGridCoord or ActiveGridCoord[str(X-1)+","+str(Y-1)] is String:
				ActiveGridCoord.erase(str(X)+","+str(Y))
				X -= 1
				Y -= 1
			else:
				if force and ActiveGridCoord.has(str(X-1)+","+str(Y-1)) and InternalposToGamepos(ActiveGridCoord[str(X-1)+","+str(Y-1)],moveto) == true:
					ActiveGridCoord.erase(str(X)+","+str(Y))
					X -= 1
					Y -= 1
				else:
					return false
		else:
			if str(X)+","+str(Y-1) not in ActiveGridCoord or ActiveGridCoord[str(X)+","+str(Y-1)] is String:
				ActiveGridCoord.erase(str(X)+","+str(Y))
				Y -= 1
			else:
				if force and ActiveGridCoord.has(str(X)+","+str(Y-1)) and InternalposToGamepos(ActiveGridCoord[str(X)+","+str(Y-1)],moveto) == true:
					ActiveGridCoord.erase(str(X)+","+str(Y))
					Y -= 1
				else:
					return false
		ActiveGridCoord[str(X)+","+str(Y)] = object
	elif moveto == Direction.RUP:
		if abs(Y) % 2 == 1:
			if str(X+1)+","+str(Y-1) not in ActiveGridCoord or ActiveGridCoord[str(X+1)+","+str(Y-1)] is String:
				ActiveGridCoord.erase(str(X)+","+str(Y))
				X += 1
				Y -= 1
			else:
				if force and ActiveGridCoord.has(str(X+1)+","+str(Y-1)) and InternalposToGamepos(ActiveGridCoord[str(X+1)+","+str(Y-1)],moveto) == true:
					ActiveGridCoord.erase(str(X)+","+str(Y))
					X += 1
					Y -= 1
				else:
					return false
		else:
			if str(X)+","+str(Y-1) not in ActiveGridCoord or ActiveGridCoord[str(X)+","+str(Y-1)] is String:
				ActiveGridCoord.erase(str(X)+","+str(Y))
				Y -= 1
			else:
				if force and ActiveGridCoord.has(str(X)+","+str(Y-1)) and InternalposToGamepos(ActiveGridCoord[str(X)+","+str(Y-1)],moveto) == true:
					ActiveGridCoord.erase(str(X)+","+str(Y))
					Y -= 1
				else:
					return false
		#one well-placed catch/try for an invalid dictionary key could have saved 50% of this code
		#but, cant really blame godot for not having that built into their system
		#still. would have saved a lot of code.
		ActiveGridCoord[str(X)+","+str(Y)] = object
	elif moveto == Direction.NEUTRAL:
		return true
	elif moveto == Direction.SPAWNED:
		#lmao bye then
		ActiveGridCoord.erase(str(X)+","+str(Y))
		object.queue_free()
		#guess you could say it, moved on?
		#....
		return true
	else:
		print("moving object did not have valid facing direction")
		#maybe also print direction it tried to face? if this is ever needed
		return false
	
	#Sliding cases
	if InactiveGridCoord[str(X)+","+str(Y)].get_meta("type") == "frozen":
		object.set_meta("sliding", true)
	else:
		if object.get_meta("type") == "cubeice" or object.get_meta("type") == "cubefrozen":
			object.set_meta("sliding", true)
			if object.get_meta("type") == "cubefrozen":
				InactiveGridCoord[str(X)+","+str(Y)].set_meta("type","frozen")
				InactiveGridCoord[str(X)+","+str(Y)].texture = load("res://textures/prealpha/tile_slippy.png")
		else:
			object.set_meta("sliding", false)
			#print("internal direction: " + str(Direction.find_key(moveto)))
			#print(object.get_meta("type") + "'s metadata: " + str(Direction.find_key(moveto)))
			if object in ActiveGridSliding:
				ActiveGridSliding = ActiveGridSliding.filter(func(item): return item != object)
	if object.get_meta("sliding") == true:
		object.set_meta("facing", Direction.keys()[moveto])
		#print(object.get_meta("type") + " is sliding")
		#print("internal direction: " + str(Direction.find_key(moveto)))
		#print(object.get_meta("type") + "'s metadata: " + str(Direction.find_key(moveto)))
		if object not in ActiveGridSliding:
			ActiveGridSliding.append(object)
	
	#1 internalx = 64 externalx
	#1 internaly = 50 externaly
	#the actual updating, is really simple
	object.set_meta("X",X)
	object.set_meta("Y",Y)
	if abs(Y) % 2 == 1:
		object.position = Vector2(int(round(ActiveLevelScale*((X * 64) + 32))),int(round(ActiveLevelScale*(Y * 50))))
	else:
		object.position = Vector2(int(round(ActiveLevelScale*(X * 64))),int(round(ActiveLevelScale*(Y * 50))))
	
	return true
## helper function to create undo functionality
func StoreState():
	var ThisGamesState = []
	var ThisObjectsState = {}
	for key in ActiveGridCoord:
		var MetaLofObject = {}
		var object = ActiveGridCoord[key]
		if object is not String: #if its a string, its considered an aesthetic tile that doesnt change
			if object.get_meta("type") != "wall": #(regular) walls dont change. would take too much memory
				for metaVal in object.get_meta_list(): 
					MetaLofObject[metaVal] = object.get_meta(metaVal)
				ThisObjectsState[object] = MetaLofObject
				ThisGamesState.append(ThisObjectsState)
				if object.get_meta("facing") == Direction.keys()[7]: 
					object.set_meta("facing", Direction.keys()[6]) # Direction.keys()[7]
	GameState.append(ThisGamesState) #updating list of list of dictionaries of objects' dictionaries of their metadata
	return true
## Function called on undo (reverse Store State & Spawn Entity) 
##
##(also no redoing, womp womp)
func UndoState(): 
	#add: undo inactive grid changes too so frozen spots aren't still frozen
	if GameState.size() == 1:
		return false
	InterfaceHandler.clockTick(-1)
	#remove ActiveGridCoord entries so objects dont push their ghost selves
	for uhWhatWasThisListAgain in GameState[-1]:
		#print(uhWhatWasThisListAgain)
		for shitDoesItReturnTheObjectsNow in uhWhatWasThisListAgain:
			#print(shitDoesItReturnTheObjectsNow)
			#updating external position, from internalPos function
			
			var X = shitDoesItReturnTheObjectsNow.get_meta("X")
			var Y = shitDoesItReturnTheObjectsNow.get_meta("Y")
			ActiveGridCoord.erase(str(X)+","+str(Y))
			if shitDoesItReturnTheObjectsNow.get_meta("facing") == Direction.keys()[7]:
				shitDoesItReturnTheObjectsNow.queue_free()
				
	#update to previous state
	for uhWhatWasThisListAgain in GameState[-2]:
		for shitDoesItReturnTheObjectsNow in uhWhatWasThisListAgain:
			for thenThenItsTheMetaNow in uhWhatWasThisListAgain[shitDoesItReturnTheObjectsNow]:
				#shitDoesItReturnTheObjectsNow.set_meta(thenThenItsTheMetaNow)
				var nowImUnderstanding = (uhWhatWasThisListAgain[shitDoesItReturnTheObjectsNow])[thenThenItsTheMetaNow]
				shitDoesItReturnTheObjectsNow.set_meta(thenThenItsTheMetaNow, nowImUnderstanding)
			#updating external position, from internalPos function
			var X = shitDoesItReturnTheObjectsNow.get_meta("X")
			var Y = shitDoesItReturnTheObjectsNow.get_meta("Y")
			#ActiveGridCoord.erase(str(X)+","+str(Y))
			ActiveGridCoord[str(X)+","+str(Y)] = shitDoesItReturnTheObjectsNow
			if abs(Y) % 2 == 1:
				shitDoesItReturnTheObjectsNow.position = Vector2(int(round(ActiveLevelScale*((X * 64) + 32))),int(round(ActiveLevelScale*(Y * 50))))
			else:
				shitDoesItReturnTheObjectsNow.position = Vector2(int(round(ActiveLevelScale*(X * 64))),int(round(ActiveLevelScale*(Y * 50))))
	GameState.pop_at(-1) #doesnt remove the (now current) gamestate, removes the one that was "ahead" of it (no redoing)
#General use case spawning scrip for cubes, crates (buttons), walls, etc
var cube = load("res://scenes/cube.tscn")
var cubeIce = load("res://scenes/cube_ice.tscn")
var cubeFrozen = load("res://scenes/cube_frozen.tscn")
var tileWall = load("res://scenes/tile_wall.tscn")
@onready var InterfaceHandler = $InterfaceHandler
func SpawnEntity(X,Y,LevelObject):
	if str(X)+","+str(Y) not in ActiveGridCoord or ActiveGridCoord[str(X)+","+str(Y)] is String:
			var inst = LevelObject.instantiate()
			if abs(Y) % 2 == 1:
				inst.position = Vector2(int(round(ActiveLevelScale*(((X) * 64) + 32))),int(round(ActiveLevelScale*(Y * 50))))
			else:
				inst.position = Vector2(int(round(ActiveLevelScale*((X) * 64))),int(round(ActiveLevelScale*(Y * 50))))
			inst.set_meta("X",X)
			inst.set_meta("Y",Y)
			inst.scale = Vector2(ActiveLevelScale*2,ActiveLevelScale*2)
			add_child(inst)
			ActiveGridCoord[str(X)+","+str(Y)] = inst
	else:
		return false

##Sets [param tile]'s metadata and texture based on the [param type] of tile it should be
func setTileType(tile: Sprite2D, type):
	tile.set_meta("type",type)
	match type:
		"basic":
			tile.texture = load("res://textures/prealpha/tile.png")
		"wall":
			tile.texture = load("res://textures/prealpha/tile_wall.png")
		"frozen":
			tile.texture = load("res://textures/prealpha/tile_slippy.png")
		_:
			print("No texture exists for " + str(type) + ", or " + str(tile) + " isn't a tile, so it can't be assigned a new tile texture")

##Helper function for gengrid for use in the loops, creates a tile and returns the created tile
##
##[param x]: X-coordinate to set tile's metadata and grid coords to. [br]
##[param y]: Y-coordinate to set tile's metadata and grid coords to (doubles grid y-coord). [br]
##[param type]: Type of tile to set (wall, frozen, basic, etc.). [br]
##[param isActiveGrid]: Puts tile in ActiveGridCoord if true, InactiveGridCoord if false. [br]
##[param isOdd]: Adds one to grid y-coord if true. [br]
func createTile(x, y, type, isActiveGrid, isOdd) -> Sprite2D:
	var tile = Sprite2D.new()
	tile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tile.scale = Vector2(ActiveLevelScale*2,ActiveLevelScale*2)
	var x2 = x*2 #x2 only exists bc tile name x is different from grid x
	var y2 = y*2
	var vectorX = x*64
	var vectorY = y*100
	if isOdd:
		x2 += 1
		y2 += 1 #y2++ doesn't work :<
		vectorX += 32 
		vectorY += 50 
	tile.position = Vector2(int(round(ActiveLevelScale*vectorX)), int(round(ActiveLevelScale*vectorY)))
	tile.name = "grid, "+str(x2)+", "+str(y2)
	tile.set_meta("X",x) 
	tile.set_meta("Y",y2) #change back to just y if metadata being different from grid coords is important
	setTileType(tile, type)
	if isActiveGrid:
		tile.z_index = -2
		ActiveGridCoord[str(x)+","+str(y2)] = tile
	else:
		tile.z_index = -3
		InactiveGridCoord[str(x)+","+str(y2)] = tile
	return tile
	
#generating grid of level (old, doesnt use scenes, should probably get optimized haha)
func gengrid(currentLevel) -> void:
	#should probably make sure the level to be accessed is a valid one
	ActiveGridMaxX = LevelDefaults[currentLevel]["defaultX"]
	ActiveGridMaxY = LevelDefaults[currentLevel]["defaultY"]
	ActiveLevelScale = LevelDefaults[currentLevel]["levelScale"]
	
	#half of them, even row
	for ix in range(-(ActiveGridMaxX-1),ActiveGridMaxX):
		for iy in range(-(ActiveGridMaxY-1),ActiveGridMaxY):
			var specialTileType = LevelDefaults[currentLevel]["specialTilesList"].get(str(ix)+","+str(iy*2)) 
			var isWall = (ix <= -ActiveGridMaxX+2 or iy <= -ActiveGridMaxY+2 or ix >= ActiveGridMaxX-2 or iy >= ActiveGridMaxY-2) or specialTileType == "wall"
			#I think I was originally gonna use isWall for more than one thing but I think it can be put back in the if statement
			if isWall:
				add_child(createTile(ix, iy, "wall", true, false))
			elif specialTileType == "frozen": #if adding more kinds of tiles, remove == "frozen" and replace the frozen in the fumction call with specialTileType
				add_child(createTile(ix, iy, "frozen", false, false))
			else:
				add_child(createTile(ix, iy, "basic", false, false))

	#other half, odd row
	for ix in range(-ActiveGridMaxX,ActiveGridMaxX):
		for iy in range(-ActiveGridMaxY,ActiveGridMaxY):
			var specialTileType = LevelDefaults[currentLevel]["specialTilesList"].get(str(ix)+","+str((iy*2)+1))
			var isWall = (ix <= -ActiveGridMaxX+1 or iy <= -ActiveGridMaxY+2 or ix >= ActiveGridMaxX-2 or iy >= ActiveGridMaxY-3) or specialTileType == "wall"
			if isWall:
				add_child(createTile(ix, iy, "wall", true, true))
			elif specialTileType == "frozen": #if adding more kinds of tiles, remove == "frozen" and replace the frozen in the fumction call with specialTileType
				add_child(createTile(ix, iy, "frozen", false, true))
			else:
				add_child(createTile(ix, iy, "basic", false, true))
				
	#print("inactive: " + str(InactiveGridCoord.keys()))
	#print(". . .")
	#print("active: " + str(ActiveGridCoord.keys()))
	
	#OLD: 
	#		#half of them, even row
	#for ix in range(-(ActiveGridMaxX-1),ActiveGridMaxX):
	#	for iy in range(-(ActiveGridMaxY-1),ActiveGridMaxY):
	#		var tile = Sprite2D.new()
	#		tile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	#		tile.scale = Vector2(ActiveLevelScale*2,ActiveLevelScale*2)
	#		tile.position = Vector2(int(round(ActiveLevelScale*ix*64)),int(round(ActiveLevelScale*iy*100)))
	#		tile.name = "grid, "+str(ix*2)+", "+str(iy*2)
	#		
	#		if ix <= -ActiveGridMaxX+2 or iy <= -ActiveGridMaxY+2 or ix >= ActiveGridMaxX-2 or iy >= ActiveGridMaxY-2:
	#			tile.z_index = -2
	#			tile.texture = load("res://textures/prealpha/tile_wall.png")
	#			ActiveGridCoord[str(ix)+","+str(iy*2)] = tile
	#			tile.set_meta("X",ix)
	#			tile.set_meta("Y",iy)
	#			tile.set_meta("type","wall")
	#		else:
	#			tile.z_index = -3
	#			tile.texture = load("res://textures/prealpha/tile.png")
	#			InactiveGridCoord[str(ix)+","+str(iy*2)] = tile
	#			tile.set_meta("X",ix)
	#			tile.set_meta("Y",iy)
	#			tile.set_meta("type","basic")
	#			#why don't "basic" type tiles have coordinate metadata?
	#			#also the grid coordinate name is different from the metadata coordinate which is different from the grid coordinate
	#			#and the walls are active while basic tiles are not
	#		add_child(tile)
	#other half, odd row
	#for ix in range(-ActiveGridMaxX,ActiveGridMaxX):
	#	for iy in range(-ActiveGridMaxY,ActiveGridMaxY):
	#		var tile = Sprite2D.new()
	#		tile.texture = load("res://textures/prealpha/tile.png")
	#		tile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	#		tile.scale = Vector2(ActiveLevelScale*2,ActiveLevelScale*2)
	#		tile.position = Vector2(int(round(ActiveLevelScale*((ix*64)+32))),(int(round(ActiveLevelScale*((iy*100)+50)))))
	#		tile.name = "grid, "+str((ix*2)+1)+", "+str((iy*2)+1)
	#		if ix <= -ActiveGridMaxX+1 or iy <= -ActiveGridMaxY+2 or ix >= ActiveGridMaxX-2 or iy >= ActiveGridMaxY-3:
	#			tile.z_index = -2
	#			tile.texture = load("res://textures/prealpha/tile_wall.png")
	#			ActiveGridCoord[str(ix)+","+str((iy*2)+1)] = tile
	#			tile.set_meta("X",ix)
	#			tile.set_meta("Y",iy)
	#			tile.set_meta("type","wall")
	#		else:
	#			tile.z_index = -3
	#			tile.texture = load("res://textures/prealpha/tile.png")
	#			InactiveGridCoord[str(ix)+","+str((iy*2)+1)] = tile
	#			tile.set_meta("X",ix)
	#			tile.set_meta("Y",iy)
	#			tile.set_meta("type","basic")
	#		add_child(tile)

##Clear grid and set it to the [param nextLevel]
##
##Returns true if grid successfully set to next level, false if [param nextLevel] is not a valid level
func resetGrid(nextLevel):
	#level selector will provide next level name
	if LevelDefaults.has(nextLevel):
		var currentDefaults = LevelDefaults[nextLevel]
		GameState.clear() 
		ActiveGridSliding.clear()
		var character
		#new level size + special tiles list
		#simplest way to do it is probably just clearing all the grid arrays/dictionaries and readding everything, but I don't rlly wanna readd everything :P
		#all tiles will be either active or inactive, so maybe just move tiles between grids
		#go through inactive grid first, if the tile is supposed to be a wall in this case then move it to active grid
		#clear sliding active grid
		#then go through active grid, remove all non-tile objects and move tiles that are meant to be inactive into the inactive grid
		#or maybe go through active grid first, remove all non-tile objects, and 
		for key in ActiveGridCoord.keys():
			print(key)
			var tile = ActiveGridCoord[key]
			if tile.get_meta("type") != "wall": #can stay as wall since walls are the only tiles in active
				if tile != $Character:
					print("removing non-tile")
					tile.queue_free()
				else:
					print("saving character")
					character = $Character
				ActiveGridCoord.erase(key)
			else:
				#if within range and shouldn't be a wall move to inactive
				if not currentDefaults["specialTilesList"].has(key):
					print("setting tile to basic")
					setTileType(tile,"basic")
					InactiveGridCoord[key] = tile
					ActiveGridCoord.erase(key)
		
		for key in InactiveGridCoord.keys():
			var tile = InactiveGridCoord[key]
			#if outside of range or should be a wall move to active (opposite of active condition)
			if currentDefaults["specialTilesList"].has(key):
				print("setting tile to wall")
				setTileType(tile,"wall")
				ActiveGridCoord[key] = tile
				InactiveGridCoord.erase(key)
		resetPlayer(nextLevel)
		return true
	else:
		return false
	

##Adds player (Character) to ActiveGridCoord, then sets the player position and direction to the default specified for the [param level].
##
##Returns true if [param level] is a valid level, false if not.
func resetPlayer(level: String) -> bool:
	if LevelDefaults.has(level):
		ActiveGridCoord[str(LevelDefaults[level]["playerStartX"])+","+str(LevelDefaults[level]["playerStartY"])] = $Character
		$Character.set_meta("X",LevelDefaults[level]["playerStartX"])
		$Character.set_meta("Y",LevelDefaults[level]["playerStartY"])
		CharacterFacing = LevelDefaults[level]["playerStartFacing"] 
		$Character/Arrow.rotation_degrees = CharacterFacing*60
		$Character.set_meta("facing",Direction.find_key(CharacterFacing))
		InternalposToGamepos($Character,CharacterFacing, true)
		return true
	return false

#var CharacterFacing = 0
#var forSakeOfCodeReadabilityTheCharacterIsFacing = "RIGHT"
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var testLevel = "test"
	#will change this later, hardcoding start level to test 
	gengrid(testLevel)
	$Character.scale = Vector2(ActiveLevelScale*2,ActiveLevelScale*2)
	resetPlayer(testLevel)
	StoreState()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	#Swapping input modes grid/ui elements
	if Input.is_action_just_pressed("ACCEPT"):
		if InputMode == "GRIDbutcooler":
			InputMode = "UIMode"
			$Character/Arrow.visible = !$Character/Arrow.visible
		elif InputMode == "UIMode":
			InputMode = "DialogueOption"
		elif InputMode == "DialogueOption":
			InputMode = "GRIDbutcooler"
			$Character/Arrow.visible = !$Character/Arrow.visible
	
	elif Input.is_action_just_pressed("DENY"):
		#spawn cube / ice cube [temp]
		if InputMode == "GRIDbutcooler":
			SpawnEntity($Character.get_meta("X")-1,$Character.get_meta("Y"),cube)
			SpawnEntity($Character.get_meta("X")+1,$Character.get_meta("Y"),cubeIce)
			SpawnEntity($Character.get_meta("X"),$Character.get_meta("Y")+1,cubeFrozen)
			updateTime()
		
	if Input.is_action_just_pressed("WAIT"):
		updateTime()
	
	#player stuff!
	elif InputMode == "GRIDbutcooler":
		#it has now been updated, move the next direction to step
		if Input.is_action_just_pressed("LEFT"):
			if CharacterFacing == 0:
				CharacterFacing = 6
			CharacterFacing -= 1
			#$Character/Arrow.offset.x = (cos(CharacterFacing*(3.14/3))*25)
			#$Character/Arrow.offset.y = (sin(CharacterFacing*(3.14/3))*25)
			$Character/Arrow.rotation_degrees = CharacterFacing*60
		elif Input.is_action_just_pressed("RIGHT"):
			CharacterFacing += 1
			if CharacterFacing == 6:
				CharacterFacing = 0
			#$Character/Arrow.offset.x = (cos(CharacterFacing*(3.14/3))*25)
			#$Character/Arrow.offset.y = (sin(CharacterFacing*(3.14/3))*25)
			$Character/Arrow.rotation_degrees = CharacterFacing*60
		elif Input.is_action_just_pressed("FORWARD"):
			$Character.set_meta("facing",Direction.find_key(CharacterFacing))
			InternalposToGamepos($Character,CharacterFacing, true)
			updateTime()
		elif Input.is_action_just_pressed("UNDO"):
			UndoState()
	
	if Input.is_action_just_pressed("TESTSETGRID"):
		print("resetting grid...")
		print(resetGrid("smile"))
		#print(resetPlayer("smile"))

func updateTime():
	var popTicker = 0
	ActiveGridSliding = ActiveGridSliding.filter(func(sliders): return is_instance_valid(sliders))#supposedly this is a good safeguard. thanks godot forums
	for slider in ActiveGridSliding:
		#..maybe switching to an enum wasn't the best idea O.o
		#or maybe I should change the direction metadata to not need a string (or not compare a string to an int)
		# good thing this has its own branch :P
		if slider.get_meta("facing") == Direction.keys()[6]: 
			ActiveGridSliding.pop_at(popTicker)
		elif InternalposToGamepos(slider, Direction[slider.get_meta("facing")]) == false:
				slider.set_meta("sliding", false)
				slider.set_meta("facing", Direction.keys()[6])
				ActiveGridSliding.pop_at(popTicker)
		popTicker += 1
	InterfaceHandler.clockTick(1)
	StoreState()
