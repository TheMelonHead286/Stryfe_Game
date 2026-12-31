extends Node2D

#Comments with double hash instead of single are documentation comments, kinda like javadocs but for godot
#For descriptions of functions, might wanna add descriptions of the parameters and what it returns in addition to what it is
## Dictionary containing dictionaries for storing level defaults.
##
## Each level is named with 2 numbers separated by a dash. First number is the week, second is the day. May change this later to an array of dictionaries, or to a Resource if that feels like a better way to do this
##[br] Level default stuff: defaultX, defaultY, levelScale, playerStartX, playerStartY, playerStartFacing, and specialTilesList
var LevelDefaults = {
	"0-1":{
		"defaultX":12,
		"defaultY":5,
		"levelScale":0.78,
		"playerStartX":5,
		"playerStartY":0,
		"playerStartFacing":2,
		#coordinates of walls, frozen tiles, etc. that are within the grid
		##Coordinates must be separated by a comma, no spaces or parentheses
		"specialTilesList":{
			#Use grid coords
			"-3,0" : "wall",
			"-3,1":"wall",
			"0,0":"frozen",
			"0,1":"frozen"
		}
	},
	"0-2":{
		"defaultX":12,
		"defaultY":6,
		"levelScale":0.78,
		"playerStartX":-6,
		"playerStartY":0,
		"playerStartFacing":0
		#,
		#coordinates of walls, frozen tiles, etc. that are within the grid
		#"specialTilesList":{
			
		#}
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
var CharacterFacing := Direction.RIGHT #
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
		#print(Direction.NEUTRAL)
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
		object.set_meta("facing", Direction.find_key(moveto))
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
				if object.get_meta("facing") == Direction.find_key("SPAWNED"): #str(Direction.find_key("SPAWNED"))
					object.set_meta("facing", Direction.find_key("NEUTRAL")) # Direction.keys()[7]
	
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
			if shitDoesItReturnTheObjectsNow.get_meta("facing") == Direction.find_key("SPAWNED"):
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

##Helper function for gengrid. ONLY use with gengrid.
##
##[param tile]: Tile to change. [br]
##[param texturePath]: Path to texture to load for the tile. Example: "res://textures/prealpha/tile_wall.png" [br]
##[param x]: X-coordinate to set tile's metadata and grid coords to. [br]
##[param y]: Y-coordinate to set tile's metadata and grid coords to (doubles grid y-coord). [br]
##[param type]: Type of tile to set (wall, frozen, basic, etc.). [br]
##[param isActiveGrid]: Puts tile in ActiveGridCoord if true, InactiveGridCoord if false. [br]
##[param isOdd]: Adds one to grid y-coord if true. [br]
func setTileInfo(tile: Sprite2D, texturePath, x, y, type, isActiveGrid, isOdd):
	tile.set_meta("X",x)
	tile.set_meta("Y",y)
	tile.set_meta("type",type)
	tile.texture = load(texturePath)
	var y2 = y*2
	if isOdd:
		y2 += 1
	if isActiveGrid:
		tile.z_index = -2
		ActiveGridCoord[str(x)+","+str(y2)] = tile
	else:
		tile.z_index = -3
		InactiveGridCoord[str(x)+","+str(y2)] = tile
	
#generating grid of level (old, doesnt use scenes, should probably get optimized haha)
func gengrid(currentLevel) -> void:
	ActiveGridMaxX = LevelDefaults[currentLevel]["defaultX"]
	ActiveGridMaxY = LevelDefaults[currentLevel]["defaultY"]
	ActiveLevelScale = LevelDefaults[currentLevel]["levelScale"]
	
	#half of them, even row
	for ix in range(-(ActiveGridMaxX-1),ActiveGridMaxX):
		for iy in range(-(ActiveGridMaxY-1),ActiveGridMaxY):
			var tile = Sprite2D.new()
			#May turn setTileInfo into a createTile function if that would make things more readable, but 7 parameters is already a lot...
			tile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tile.scale = Vector2(ActiveLevelScale*2,ActiveLevelScale*2)
			tile.position = Vector2(int(round(ActiveLevelScale*ix*64)),int(round(ActiveLevelScale*iy*100)))
			tile.name = "grid, "+str(ix*2)+", "+str(iy*2)
			var specialTileType = LevelDefaults[currentLevel]["specialTilesList"].get(str(ix)+","+str(iy*2))
			var isWall = (ix <= -ActiveGridMaxX+2 or iy <= -ActiveGridMaxY+2 or ix >= ActiveGridMaxX-2 or iy >= ActiveGridMaxY-2) or specialTileType == "wall"
			#setTileInfo(tile, "res://textures/prealpha/tile.png", ix, iy, "basic", isWall, false)
			#the tile name coordinate is different from the metadata coordinate which is different from the grid coordinate
			#and the walls are active while basic tiles are not
			if isWall:
				setTileInfo(tile, "res://textures/prealpha/tile_wall.png", ix, iy, "wall", true, false)
			elif specialTileType == "frozen":
				#might be a bit annoying to read but hopefully it'll be faster to add new tile types later :>
				setTileInfo(tile, "res://textures/prealpha/tile_slippy.png", ix, iy, "frozen", false, false)
			else:
				setTileInfo(tile, "res://textures/prealpha/tile.png", ix, iy, "basic", false, false)
			#if (ix <= -ActiveGridMaxX+2 or iy <= -ActiveGridMaxY+2 or ix >= ActiveGridMaxX-2 or iy >= ActiveGridMaxY-2) or specialTileType == "wall":
			#	tile.z_index = -2
			#	tile.texture = load("res://textures/prealpha/tile_wall.png")
			#	ActiveGridCoord[str(ix)+","+str(iy*2)] = tile
			#	tile.set_meta("X",ix)
			#	tile.set_meta("Y",iy)
			#	tile.set_meta("type","wall")
			#	#print("EVEN WALL: " + str(ix) + "," + str(iy) + " (" + str(iy*2) + ")")
			#elif specialTileType == "frozen": #adjust later for mroe than one tile type, also i might just make a "load tile" helper function bc there's a LOT of copied blocks O.o
			#	tile.z_index = -3
			#	tile.texture = load("res://textures/prealpha/tile_slippy.png")
			#	InactiveGridCoord[str(ix)+","+str(iy*2)] = tile
			#	tile.set_meta("X",ix)
			#	tile.set_meta("Y",iy)
			#	tile.set_meta("type","frozen")
			#else:
			#	tile.z_index = -3
			#	tile.texture = load("res://textures/prealpha/tile.png")
			#	InactiveGridCoord[str(ix)+","+str(iy*2)] = tile
			#	tile.set_meta("X",ix)
			#	tile.set_meta("Y",iy)
			#	tile.set_meta("type","basic")
				#print("EVEN FLOOR: " + str(ix) + "," + str(iy) + " (" + str(iy*2) + ")")
			add_child(tile)
	#other half, odd row
	for ix in range(-ActiveGridMaxX,ActiveGridMaxX):
		for iy in range(-ActiveGridMaxY,ActiveGridMaxY):
			var tile = Sprite2D.new()
			tile.texture = load("res://textures/prealpha/tile.png")
			tile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tile.scale = Vector2(ActiveLevelScale*2,ActiveLevelScale*2)
			tile.position = Vector2(int(round(ActiveLevelScale*((ix*64)+32))),(int(round(ActiveLevelScale*((iy*100)+50)))))
			tile.name = "grid, "+str((ix*2)+1)+", "+str((iy*2)+1)
			var specialTileType = LevelDefaults[currentLevel]["specialTilesList"].get(str(ix)+","+str((iy*2)+1))
			var isWall = (ix <= -ActiveGridMaxX+1 or iy <= -ActiveGridMaxY+2 or ix >= ActiveGridMaxX-2 or iy >= ActiveGridMaxY-3) or specialTileType == "wall"
			if isWall:
				setTileInfo(tile, "res://textures/prealpha/tile_wall.png", ix, iy, "wall", true, true)
			elif specialTileType == "frozen":
				setTileInfo(tile, "res://textures/prealpha/tile_slippy.png", ix, iy, "frozen", false, true)
			else:
				setTileInfo(tile, "res://textures/prealpha/tile.png", ix, iy, "basic", false, true)
			#if (ix <= -ActiveGridMaxX+1 or iy <= -ActiveGridMaxY+2 or ix >= ActiveGridMaxX-2 or iy >= ActiveGridMaxY-3) or specialTileType == "wall":
			#	tile.z_index = -2
			#	tile.texture = load("res://textures/prealpha/tile_wall.png")
			#	ActiveGridCoord[str(ix)+","+str((iy*2)+1)] = tile
			#	tile.set_meta("X",ix)
			#	tile.set_meta("Y",iy)
			#	tile.set_meta("type","wall")
			#	#print("ODD WALL: " + str(ix) + "," + str(iy) + " (" + str(iy*2) + ")")
			#else:
			#	tile.z_index = -3
			#	tile.texture = load("res://textures/prealpha/tile.png")
			#	InactiveGridCoord[str(ix)+","+str((iy*2)+1)] = tile
			#	tile.set_meta("X",ix)
			#	tile.set_meta("Y",iy)
			#	tile.set_meta("type","basic")
			#	#print("ODD FLOOR: " + str(ix) + "," + str(iy) + " (" + str(iy*2) + ")")
			add_child(tile)
			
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

#var CharacterFacing = 0
#var forSakeOfCodeReadabilityTheCharacterIsFacing = "RIGHT"
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var testLevel = "0-1"
	#will change this later, hardcoding start level to test 
	gengrid(testLevel)
	#set player start position (may want to make this its own function so player position can be reset without removing the level handler
	ActiveGridCoord[str(LevelDefaults[testLevel]["playerStartX"])+","+str(LevelDefaults[testLevel]["playerStartY"])] = $Character
	$Character.set_meta("X",LevelDefaults[testLevel]["playerStartX"])
	$Character.set_meta("Y",LevelDefaults[testLevel]["playerStartY"])
	$Character.scale = Vector2(ActiveLevelScale*2,ActiveLevelScale*2)
	CharacterFacing = LevelDefaults[testLevel]["playerStartFacing"] 
	$Character/Arrow.rotation_degrees = CharacterFacing*60
	$Character.set_meta("facing",Direction.find_key(CharacterFacing))
	InternalposToGamepos($Character,CharacterFacing, true)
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
