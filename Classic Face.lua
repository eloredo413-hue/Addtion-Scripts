-- [[ CLASSIC FACE (Addtion-Scripts copy of the "Classic faces" gist) ]]
-- Every player's head as a classic head with a 2D face.
--
-- What it shows:
--   * the face the player really wears: the 2D face already on their head, else the face item in the
--     avatar the game gave them (any classic face, not only the ones in the list below), else the
--     classic face named like their dynamic head, else (only when the game's avatar can't be read)
--     the same from their website avatar, else the classic smile
--   * heads without a face of their own stay as they are (Roundy, Blockhead, Peabrain, the plain classic
--     head...: R6 head meshes and R15 classic head MeshParts), with the face put on
--   * heads with the face part of the head (dynamic heads: a moving face, a 3D texture, or the face drawn
--     into the head's texture, as R6 avatars show them) are covered by a classic head: the classic model
--     of their shape when they have one (the 2026 classic-shape dynamic heads: Roundy, Blockhead, Trim,
--     Barrel, Hex, ...; read from Roblox's head shape, the head item's name or its mesh), else the plain one
--
-- The classic head on a dynamic head has the head's skin colour and follows it when it changes (a game that
-- paints you, a skin tone block), and the body's material (the same matte look, not shinier). It works with iw
-- legacy lighting (lit like the body).
--
-- Nothing of the player's own is deleted: their face decals and dynamic head are only hidden, so
-- getgenv().ClassicFace.Stop() puts every head back as it was. It waits for each avatar to load, and
-- follows changes (a new head, a new face) while it runs.
-- getgenv().ClassicFace = { Start, Stop, IsRunning, Refresh, SetHead }
--
-- (Addtion-Scripts) One head for everyone: ClassicFace.SetHead({ meshId, textureId, scale, name }) (Hammer stuff 2's
-- "2008 players" sets the 2006 head) covers every head but headless ones with a classic head of that mesh, the face
-- each player really wears on it, the same way a dynamic head is covered. SetHead(nil) goes back to the rules above.
-- (Also read from getgenv().BPClassicFaceHead.)

local Env = (getgenv and getgenv()) or _G
if Env.ClassicFace and type(Env.ClassicFace.Stop) == "function" then
	pcall(Env.ClassicFace.Stop)
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")
local AvatarEditorService = game:GetService("AvatarEditorService")

local HEAD_SCALE = Vector3.new(1.25, 1.25, 1.25)
local DEFAULT_SMILE_TEXTURE = "rbxasset://textures/face.png"
local OUR_DECAL = "BPClassicFace"
local OUR_HEAD = "ClassicHead"
local OUR_MESH = "BPClassicHeadMesh"

-- Complete 2009-2018 + 102 Classic Face Asset Database
local ALLOWED_FACES = {
	-- === 2009 ===
	{ name = ";3", catalogId = 15432080 },
	{ name = ";D", catalogId = 16132514 },
	{ name = ";P", catalogId = 14861743 },
	{ name = "Adorable Puppy", catalogId = 11389372 },
	{ name = "Aghast", catalogId = 9250633 },
	{ name = "Alien Ambassador", catalogId = 11913700 },
	{ name = "Alright", catalogId = 7131541 },
	{ name = "And then we'll take over the world!", catalogId = 12732366 },
	{ name = "Anguished", catalogId = 8560975 },
	{ name = "Bad Dog", catalogId = 10678423 },
	{ name = "Bird of Prey", catalogId = 10907547 },
	{ name = "Blerg!", catalogId = 12777646, aliases = { "blerg" } },
	{ name = "Blinky", catalogId = 7506135 },
	{ name = "Bubble Trouble", catalogId = 19264845 },
	{ name = "Check It", catalogId = 7074786, texture = "rbxassetid://7074764", extraIds = { 7074780 } },
	{ name = "Chill", catalogId = 7074764, texture = "rbxassetid://7074749" },
	{ name = "Classic Vampire", catalogId = 7074836, texture = "rbxassetid://29532362", extraIds = { 29532363, 15498335489, 15498314260 }, aliases = { "vampire" } },
	{ name = "Commando", catalogId = 10527010 },
	{ name = "Concerned", catalogId = 9250660 },
	{ name = "Crazy Abstract Artist", catalogId = 10907546 },
	{ name = "Cute Kitty", catalogId = 11389441 },
	{ name = "Cutiemouse", catalogId = 15885121 },
	{ name = "D:", catalogId = 14812981 },
	{ name = "D=", catalogId = 17138027 },
	{ name = "Daring", catalogId = 8329690, texture = "rbxassetid://15177471" },
	{ name = "Demented Mouse", catalogId = 12188176 },
	{ name = "Distaught Alien Invader", catalogId = 11913668, aliases = { "distraught alien invader" } },
	{ name = "Dizzy Face", catalogId = 10907551, aliases = { "dizzy" } },
	{ name = "Dragonface", catalogId = 12908359 },
	{ name = "Drool", catalogId = 7074893, texture = "rbxassetid://7074882" },
	{ name = "Emotionally Distressed Zombie", catalogId = 7506136 },
	{ name = "Existential Angst", catalogId = 7074814 },
	{ name = "EXtreme", catalogId = 10831454 },
	{ name = "Eyes of Azurewrath", catalogId = 17999992 },
	{ name = "Fang", catalogId = 7075142 },
	{ name = "Fearless", catalogId = 7074991 },
	{ name = "Finn McCool", catalogId = 10907549 },
	{ name = "Freckles", catalogId = 12145366 },
	{ name = "Friendly Pirate", catalogId = 19366445 },
	{ name = "Frightful", catalogId = 7699193 },
	{ name = "Ghostface", catalogId = 12467159 },
	{ name = "Glee", catalogId = 7074729, texture = "rbxassetid://7074712" },
	{ name = "Good Intentioned", catalogId = 7317793, texture = "rbxassetid://7317606" },
	{ name = "Grr!", catalogId = 19398554, aliases = { "grr" } },
	{ name = "Gt lt", catalogId = 15324577, aliases = { "><", "> <" } },
	{ name = "Hmmm...", catalogId = 7076076, aliases = { "hmmm" } },
	{ name = "Hut Hut Hike!", catalogId = 15470849 },
	{ name = "Hypnoface", catalogId = 10770436 },
	{ name = "I Am Not Amused", catalogId = 7131886, texture = "rbxassetid://15637705", aliases = { "unamused" } },
	{ name = "I Hate Noobs", catalogId = 14030577 },
	{ name = "I Lack Personal Confidence", catalogId = 7506144 },
	{ name = "I wuv u", catalogId = 10907545 },
	{ name = "ILOVEFOOTBOLL!", catalogId = 15470861 },
	{ name = "It's Go Time!", catalogId = 7506141 },
	{ name = "Jack Frost Face", catalogId = 19396123 },
	{ name = "Jungle Commando", catalogId = 16678138 },
	{ name = "Lazy Eye", catalogId = 7075502, texture = "rbxassetid://15858100" },
	{ name = "Lion", catalogId = 11956548 },
	{ name = "Love", catalogId = 11611321 },
	{ name = "Meanie", catalogId = 9250643 },
	{ name = "Meow?", catalogId = 10907529 },
	{ name = "Mischievous", catalogId = 9250654 },
	{ name = "Mr. Chuckles", catalogId = 10907541 },
	{ name = "Mr. Oinkers", catalogId = 11123827 },
	{ name = "Muttdawg", catalogId = 11647324 },
	{ name = "Mysterious", catalogId = 7132035 },
	{ name = "NetHack Addict", catalogId = 16357383 },
	{ name = "Nibbles, Devourer of Worlds", catalogId = 11913734 },
	{ name = "Ninja", catalogId = 11453609 },
	{ name = "No Z", catalogId = 14405720 },
	{ name = "O.o", catalogId = 7074595 },
	{ name = "Ochre Ogre", catalogId = 16723499 },
	{ name = "Oh Deer", catalogId = 12145328 },
	{ name = "Oh Noes Another Dog", catalogId = 13038397 },
	{ name = "Old Man Jenkins", catalogId = 13335647 },
	{ name = "Owl", catalogId = 11123805 },
	{ name = "Pieface Jellyfreckles", catalogId = 19381787 },
	{ name = "Pony Face", catalogId = 13656095 },
	{ name = "Poor Man", catalogId = 7699183 },
	{ name = "Pumpkin Face", extraIds = { 313095003 } },
	{ name = "Quackface McGraw", catalogId = 11647296 },
	{ name = "Quijibo", catalogId = 10907532 },
	{ name = "RAWR" },
	{ name = "RAWR Bear", catalogId = 10678427 },
	{ name = "Red Fang", catalogId = 16722419 },
	{ name = "Red Tango", catalogId = 16652251 },
	{ name = "Redonkulous", catalogId = 10907534 },
	{ name = "Retro Smiley", catalogId = 10770432 },
	{ name = "Rudolph" },
	{ name = "Sad", catalogId = 7699177 },
	{ name = "Sad Zombie", catalogId = 7131361 },
	{ name = "Sapphire Drool", catalogId = 16723481 },
	{ name = "Scarecrow Face", catalogId = 14721869, texture = "rbxassetid://26260786", aliases = { "scarecrow" } },
	{ name = "Semi Colon Open Paren", catalogId = 16179646, aliases = { ";(" } },
	{ name = "Serious Cat", catalogId = 10678414 },
	{ name = "Serious Dog", catalogId = 10678418 },
	{ name = "Shhh...", catalogId = 7076159, aliases = { "shhh" } },
	{ name = "Shy Lady", catalogId = 10831438 },
	{ name = "Silence", catalogId = 10860397 },
	{ name = "Silly Fun", catalogId = 7699174, texture = "rbxassetid://10747371", extraIds = { 10747382 } },
	{ name = "Sinister", catalogId = 8329686 },
	{ name = "Sir Rich McMoneyston, III", catalogId = 10831390 },
	{ name = "Skeletar", catalogId = 10770395 },
	{ name = "Slick Fang", catalogId = 7317765 },
	{ name = "Slobbery Villain", catalogId = 10907536 },
	{ name = "Smile", catalogId = 144075659, texture = DEFAULT_SMILE_TEXTURE, extraIds = { 144080495 }, aliases = { "classic smile" } },
	{ name = "Classic Male - Face", catalogId = 4018617474, aliases = { "classic male", "classic male v2" } },
	{ name = "Classic Female - Face", catalogId = 4018627046, aliases = { "classic female", "classic female v2" } },
	{ name = "Friendly Smile", catalogId = 616381207 },
	{ name = "Cheerful Grin", catalogId = 33321848 },
	{ name = "Happy :D", catalogId = 406000730, aliases = { "happy" } },
	{ name = "Joyful Smile", catalogId = 209995366 },
	{ name = "Friendly Trusting Smile", catalogId = 402304145 },
	{ name = "Smiling Girl", catalogId = 209994875 },
	{ name = "Overjoyed Smile", catalogId = 1428416217 },
	{ name = "Tango", catalogId = 16101765 },
	{ name = "The Big Dog", catalogId = 10860384 },
	{ name = "Toothless" },
	{ name = "Toothy Drool", catalogId = 8560980 },
	{ name = "Toothy Grin", catalogId = 7075434 },
	{ name = "Two Guys on a Boat", catalogId = 14127171 },
	{ name = "Visual Studio Seized Up For 45 Seconds... Again", catalogId = 14083380 },
	{ name = "Walk the Plank You Scurvy Dogs!", catalogId = 13478124 },
	{ name = "WHAAAaaa!", catalogId = 14127194 },
	{ name = "Whatchoo Talkin Bout", catalogId = 7075089, aliases = { "whatchoo talkin' bout" } },
	{ name = "Winky", catalogId = 7074864, texture = "rbxassetid://7075459", aliases = { "wink" } },
	{ name = "X x", catalogId = 15395327, aliases = { "x_x" } },
	{ name = "XD", catalogId = 15054426 },
	{ name = "Yawn", catalogId = 20010377 },
	{ name = "Yuck!", catalogId = 10907531 },
	{ name = "ZOMG", catalogId = 8329682 },
	{ name = "ZOMG Hat Selling!", catalogId = 16413496 },

	-- === 2010 ===
	{ name = "Adoration", catalogId = 28878297 },
	{ name = "Alien", catalogId = 31317701 },
	{ name = "Awesome Face", catalogId = 30394850 },
	{ name = "Awkward", catalogId = 23932048 },
	{ name = "Bandage", catalogId = 20418682 },
	{ name = "Bling", catalogId = 25975243 },
	{ name = "Braces", catalogId = 30394484 },
	{ name = "Butterfly", catalogId = 24727929 },
	{ name = "Camoface", catalogId = 24441888 },
	{ name = "Clown Face" },
	{ name = "Clown School Dropout", catalogId = 21392863 },
	{ name = "Daydreaming", catalogId = 29296146 },
	{ name = "Disbelief", catalogId = 20337343, aliases = { "disbelief face" } },
	{ name = "Downcast", catalogId = 21352013 },
	{ name = "Drooling Noob", catalogId = 24067718 },
	{ name = "Embarrassed", catalogId = 21272995 },
	{ name = "Emperor", catalogId = 25267538 },
	{ name = "Epic Face", catalogId = 42070576, texture = "rbxassetid://15133335", extraIds = { 15548514852, 15548498729, 15548477956 } },
	{ name = "Err...", catalogId = 20418658, aliases = { "err" } },
	{ name = "Exclamation Face", catalogId = 35168581 },
	{ name = "Eyes of Everfrost", catalogId = 22972723 },
	{ name = "Facepalm", catalogId = 30394594 },
	{ name = "Fast Car", catalogId = 22587894 },
	{ name = "Freckled Cheeks", catalogId = 25556219 },
	{ name = "Friendly Cyclops" },
	{ name = "Friendly Grin", catalogId = 25321961, texture = "rbxassetid://25321744" },
	{ name = "Friendly Puppy", catalogId = 27725434 },
	{ name = "Frightening Unibrow", catalogId = 8560985 },
	{ name = "Gigglypuff", catalogId = 35397243 },
	{ name = "Glory on the Gridiron", catalogId = 21802396 },
	{ name = "Goofball", catalogId = 27134344 },
	{ name = "Heeeeeey...", catalogId = 21635565, aliases = { "heeeeeey" } },
	{ name = "Hilarious", catalogId = 27861352 },
	{ name = "I -3 New Site Theme", catalogId = 32723404, aliases = { "i <3 new site theme" } },
	{ name = "Imagine", catalogId = 30394316 },
	{ name = "It's so beautiful!", catalogId = 26674400 },
	{ name = "Know-It-All Grin", catalogId = 26424808 },
	{ name = "Lady Lashes", catalogId = 29348122 },
	{ name = "Lightning Speaker", catalogId = 22588801, aliases = { "speaker of lightning" } },
	{ name = "Look At My Nose", catalogId = 23311761 },
	{ name = "Magical Dragon", catalogId = 34871168 },
	{ name = "Masque", catalogId = 22432782 },
	{ name = "Mick McCann", catalogId = 23264604 },
	{ name = "Mr. Bubbles", catalogId = 31616411 },
	{ name = "Nervous", catalogId = 23219981 },
	{ name = "Not Again!", catalogId = 28119051 },
	{ name = "Old Timer", catalogId = 27003636 },
	{ name = "Optimist", catalogId = 21024661 },
	{ name = "Paintball Enthusiast", catalogId = 23310997 },
	{ name = "Prankster", catalogId = 20052135 },
	{ name = "Puck", catalogId = 20298988 },
	{ name = "Pwnda Face", catalogId = 28281786 },
	{ name = "Raccoon", catalogId = 27052537 },
	{ name = "Robot Smile", catalogId = 30265169 },
	{ name = "Secret Service", catalogId = 20612949 },
	{ name = "Seeing Stars", catalogId = 27599954 },
	{
		name = "Shiny Teeth",
		catalogId = 20722130,
		texture = "rbxassetid://20722053",
		extraIds = { 15554865353, 15554825571, 15554837849, 265345, 946937, 66319941 },
	},
	{ name = "Shutter Shades: The Face", catalogId = 34673712 },
	{ name = "Sick Day", catalogId = 26619096 },
	{ name = "Sigmund", catalogId = 21311601 },
	{ name = "Skeptic", catalogId = 31117267 },
	{ name = "Smith McCool", catalogId = 27412825 },
	{ name = "So Funny", catalogId = 32058239, aliases = { "funny" } },
	{ name = "Sophisticated Spectacles", catalogId = 25930613 },
	{ name = "Square Eyes", catalogId = 22119034 },
	{ name = "Squiggle Mouth", catalogId = 25166274 },
	{ name = "Starface", catalogId = 32873408 },
	{ name = "Surprise!", catalogId = 23261769 },
	{ name = "Sweat It Out", catalogId = 20909103 },
	{ name = "Tattletale", catalogId = 26343188 },
	{ name = "The Dog Whisperer", catalogId = 34764447 },
	{ name = "The First Time I Ever Played ROBLOX...", catalogId = 22070623 },
	{ name = "The Friendly Eviscerator", catalogId = 22500129 },
	{ name = "Thinking", catalogId = 29716262 },
	{ name = "Timmy McPwnage", catalogId = 22023062 },
	{ name = "Toughguy", catalogId = 21439665, aliases = { "tough guy" } },
	{ name = "Where are the eggs?", catalogId = 24975496 },
	{ name = "Whistle", catalogId = 22877700 },
	{ name = "Wink-Blink", catalogId = 22828351 },
	{ name = "Winter", catalogId = 22587828 },
	{ name = "Woebegone", catalogId = 21755022 },
	{ name = "You ated my caik!", catalogId = 21635583 },
	{ name = "Yum!", catalogId = 26019070 },
	{ name = "Zip It!", catalogId = 24126147 },

	-- === 2011 ===
	{ name = "Angelic", catalogId = 45084008 },
	{ name = "Bored", catalogId = 66330106 },
	{ name = "Country Morning", catalogId = 51241522 },
	{ name = "Crazy Happy", catalogId = 45515121 },
	{ name = "Crimson Laser Vision", catalogId = 45514606 },
	{ name = "Emerald Ambassador", catalogId = 66330060 },
	{ name = "Emerald Laser Vision", catalogId = 66330165 },
	{ name = "Eyes of Crimsonwrath", catalogId = 49493376 },
	{ name = "Golden Lightning Speaker", catalogId = 66330231 },
	{ name = "Golden Shiny Teeth", catalogId = 66319941 },
	{ name = "Grandma's Lipstick", catalogId = 51241480 },
	{ name = "Green-eyed Awesome Face", catalogId = 66330144 },
	{ name = "Not So Friendly Eviscerator", catalogId = 66330204 },
	{ name = "NOWAI!", catalogId = 51241862 },
	{ name = "O o", catalogId = 66330265, aliases = { "o_o" } },
	{ name = "Obvious Wink", catalogId = 51241537 },
	{ name = "Singing", catalogId = 66330310 },
	{ name = "Sunny Fun", catalogId = 51241171 },

	-- === 2012 ===
	{ name = "Man Face", catalogId = 86487700, texture = "rbxassetid://83017053" },
	{ name = "Woman Face", catalogId = 86487766, texture = "rbxassetid://83022608" },
	{ name = "IFace", catalogId = 100290429 },

	-- === 2013 ===
	{ name = "Beast Mode", catalogId = 128992838 },
	{ name = "Blue Starface", catalogId = 119812715 },
	{ name = "Green Starface", catalogId = 119812738 },
	{ name = "Bombo Face", catalogId = 121947053 },
	{ name = "Egg on your Face", catalogId = 110207471 },
	{ name = "Evil Skeptic", catalogId = 110336757, aliases = { "evil skeptic face" } },
	{ name = "I Didn't Eat That Cookie", catalogId = 116042990 },
	{ name = "Manlier Face", catalogId = 76383151 },
	{ name = "Punk Face", catalogId = 119812659 },
	{ name = "Purple Starface", catalogId = 119812765 },
	{ name = "ROBLOX Madness Face", catalogId = 130213380, aliases = { "madness face" } },
	{ name = "Sadfaic", catalogId = 117522793 },
	{ name = "Spring Bunny", catalogId = 110207437 },
	{ name = "Zombie Face", catalogId = 133360789 },

	-- === 2014 ===
	{ name = "Angry Zombie", catalogId = 173789114 },
	{ name = "Awkward Eyeroll", catalogId = 150182378 },
	{ name = "Awkward Grin", catalogId = 150182501 },
	{ name = "Classic Alien Face", catalogId = 159199178 },
	{ name = "Crimson Starface", catalogId = 162200633 },
	{ name = "Epic Vampire Face", catalogId = 181651981 },
	{ name = "Hockey Face", catalogId = 142464206 },
	{ name = "Huh?", catalogId = 150182466 },
	{ name = "Not sure if...", catalogId = 173789324 },
	{ name = "Red Glowing Eyes", catalogId = 180660043 },
	{ name = "Shocked", catalogId = 147144644, texture = "rbxassetid://147144198" },
	{ name = "Tired Face", catalogId = 141728790 },
	{ name = "YAAAWWN", catalogId = 162068415 },
	{ name = "Yellow Starface", catalogId = 162200696 },

	-- === 2015 ===
	{ name = "Bad News Face", catalogId = 268603331 },
	{ name = "Blizzard Beast Mode", catalogId = 209995252 },
	{ name = "Blue Bubble Trouble", catalogId = 330296924 },
	{ name = "Blue Eyeroll", catalogId = 323191979 },
	{ name = "Blue Trance", catalogId = 244160970 },
	{ name = "Daring Blonde Beard Face", catalogId = 323191430 },
	{ name = "Desert Commando", catalogId = 323191683 },
	{ name = "Egg Crazed", catalogId = 233616117 },
	{ name = "Eyes of Emeraldwrath", catalogId = 209994352 },
	{ name = "Furious Finn Face", catalogId = 295492723 },
	{ name = "Furious George", catalogId = 277950647 },
	{ name = "Green Super Happy Joy", catalogId = 323191596 },
	{ name = "Green Trance", catalogId = 260303894 },
	{ name = "Green Whatchoo Talkin' Bout", catalogId = 323191787 },
	{ name = "Happy Girl Face", catalogId = 293226229 },
	{ name = "Happy Wink", catalogId = 236399287 },
	{ name = "Just Trouble", catalogId = 244160766 },
	{ name = "Krezak - Face", catalogId = 293309580 },
	{ name = "Mildly Irritated Face", catalogId = 280988393 },
	{ name = "Miss Scarlet", catalogId = 334656210 },
	{ name = "Oakley's Face", catalogId = 301827237 },
	{ name = "Orange Trance", catalogId = 260303960 },
	{ name = "Pink Shades McCool", catalogId = 323192138 },
	{ name = "Purple Alien", catalogId = 323192193 },
	{ name = "Purple Butterfly Smile", catalogId = 238983270 },
	{ name = "Purple Trance", catalogId = 260304187 },
	{ name = "Raig Face", catalogId = 209994783 },
	{ name = "RBX-90 Face", catalogId = 293236669 },
	{ name = "Sad Clown", catalogId = 250654457 },
	{ name = "Sapphire Laser Vision", catalogId = 209994074 },
	{ name = "Serena's Face" },
	{ name = "Serious Scar Face", catalogId = 255827175 },
	{ name = "Sharpnine's Face of Disappointment", catalogId = 209994270 },
	{ name = "Sly Guy Face", catalogId = 238983378 },
	{ name = "Sneaky Green-Eyed Snake", catalogId = 334656353 },
	{ name = "Stay Positive", catalogId = 209994875 },
	{ name = "Super Happy Joy", catalogId = 280988698 },
	{ name = "Suspicious", catalogId = 209994929 },
	{ name = "Teal Rock Star Smile", catalogId = 334656546 },
	{ name = "Tiger Chase Fear Face", catalogId = 258198928 },
	{ name = "Too Much Candy", catalogId = 295763789 },

	-- === 2016 ===
	{ name = "Big Sad Eyes", catalogId = 391496223 },
	{ name = "Blue Galaxy Gaze", catalogId = 440739518 },
	{ name = "Blue Wistful Wink", catalogId = 583721561 },
	{ name = "Blue-eyed Awesome Face", catalogId = 386188363 },
	{ name = "Casey's Face", catalogId = 301827157 },
	{ name = "Cheerful Hello", catalogId = 362051644 },
	{ name = "Chill McCool", catalogId = 376813144 },
	{ name = "Crazybot 10000", catalogId = 554650579 },
	{ name = "Cuckookrazybot 10000", catalogId = 554663025 },
	{ name = "Don't Wake Me Up", catalogId = 343619993 },
	{ name = "Eyes of Everflame", catalogId = 362051773 },
	{ name = "Ezebel Face", catalogId = 293303927 },
	{ name = "Green Bubble Trouble", catalogId = 380754227 },
	{ name = "Green Drool Angry Zombie", catalogId = 406001532 },
	{ name = "Green Galaxy Gaze", catalogId = 440739783 },
	{ name = "Green Glowing Eyes", catalogId = 398676450 },
	{ name = "Green Wistful Wink", catalogId = 583722932 },
	{ name = "Gritty Bombo", catalogId = 406000562 },
	{ name = "Madbot 10000", catalogId = 554658475 },
	{ name = "Manicbot 10000", catalogId = 554663566 },
	{ name = "Monarch Butterfly Smile", catalogId = 383607653 },
	{ name = "Monster Smile", catalogId = 398675917 },
	{ name = "Pink Galaxy Gaze", catalogId = 440738448 },
	{ name = "Pink Wistful Wink", catalogId = 583721990 },
	{ name = "Purple Bubble Trouble", catalogId = 362051999 },
	{ name = "Purple Galaxy Gaze", catalogId = 440739240 },
	{ name = "Purple Super Happy Joy", catalogId = 376812961 },
	{ name = "Purple Wistful Wink", catalogId = 583722710 },
	{ name = "Really Embarrassed", catalogId = 376812736 },
	{ name = "Red Rock Star Smile", catalogId = 376809691 },
	{ name = "Red Serious Scar Face", catalogId = 406000421, aliases = { "serious red eye scar" } },
	{ name = "Red White and Starface", catalogId = 445117183 },
	{ name = "ROAR!!!", catalogId = 406001167 },
	{ name = "Sharpnine's Face of Joy", catalogId = 406002032 },
	{ name = "Silver Punk Face", catalogId = 387256603 },
	{ name = "Smug", catalogId = 406001308 },
	{ name = "Stink Eye", catalogId = 416846143 },
	{ name = "Super Crazy Face", catalogId = 391496123 },
	{ name = "Super Super Happy Face", catalogId = 494291269, texture = "rbxassetid://494290547", aliases = { "super super happy face (sshf)", "sshf" } },
	{ name = "Tix Vision", catalogId = 385889916 },
	{ name = "True Love Smile", catalogId = 362051405 },
	{ name = "Yellow Glowing Eyes", catalogId = 416846000 },
	{ name = "¬ ¬ 2.0", catalogId = 406000958 },

	-- === 2017 ===
	{ name = "Bacon Face", catalogId = 399021751 },
	{ name = "BiteyMcFace", catalogId = 743690770 },
	{ name = "Blue Amazeface", catalogId = 835095003 },
	{ name = "Blue Goof", catalogId = 1191162013 },
	{ name = "Blue Moonstruck", catalogId = 878941449 },
	{ name = "Catching Snowflakes", catalogId = 1213472762 },
	{ name = "Crimson Evil Eye", catalogId = 1016184756 },
	{ name = "DDotty Smile", catalogId = 667681953 },
	{ name = "Death's Grin", catalogId = 880471415 },
	{ name = "Dex's Face", catalogId = 807335973 },
	{ name = "Drill Sergeant", catalogId = 141728899 },
	{ name = "Emerald Evil Eye", catalogId = 1016185535 },
	{ name = "Golden Bling Braces", catalogId = 1191136166 },
	{ name = "Golden Evil Eye", catalogId = 1016185809 },
	{ name = "Green Amazeface", catalogId = 835094544 },
	{ name = "Green Goof", catalogId = 1191162539 },
	{ name = "Jacob: The Storm Breaker Face", catalogId = 599913343 },
	{ name = "Pink Moonstruck", catalogId = 878940145 },
	{ name = "Purple Moonstruck", catalogId = 878942257 },
	{ name = "Red Goof", catalogId = 1191125008 },
	{ name = "Rose Amazeface", catalogId = 835095880 },
	{ name = "Rosey Smile", catalogId = 116043052 },
	{ name = "Sapphire Evil Eye", catalogId = 1016184964 },
	{ name = "Sneaky Steve", catalogId = 823012694 },
	{ name = "Squinty Assassin Face", catalogId = 880474146 },
	{ name = "Up To Something", catalogId = 1016186364 },

	-- === 2018 + Extra Classic Faces ===
	{ name = "8-Bit Heart Face", catalogId = 2568799765 },
	{ name = "Absolutely Shocked", catalogId = 2620506085 },
	{ name = "Alexandra Ninniflip - Face", catalogId = 2553655919 },
	{ name = "Arachnid Queen", catalogId = 2528319611 },
	{ name = "Astral Isle Clan: Windsor the Blue - Face", catalogId = 2627730985 },
	{ name = "Ballerina Face", catalogId = 2571850406 },
	{ name = "Barb the Barbarian - Face", catalogId = 2506466407 },
	{ name = "Baroness Callidora - Face", catalogId = 2517386054 },
	{ name = "Beekeeper - Face", catalogId = 2553407112 },
	{ name = "Billionaire Heiress' Face", catalogId = 2571975661 },
	{ name = "Blue Rock Star Smile", catalogId = 1428409936 },
	{ name = "Blue Starry Sight", catalogId = 2222775067 },
	{ name = "Blue Ultimate Dragon Face", catalogId = 1772529256 },
	{ name = "C.Y.N.D.I - Face", catalogId = 2535415411 },
	{ name = "Chester Finkleton - Face", catalogId = 2648884861 },
	{ name = "City Life Man - Face", catalogId = 2490662812 },
	{ name = "City Life Woman - Face", catalogId = 2492678267 },
	{ name = "Crybaby", catalogId = 2620506513 },
	{ name = "Dark Age Apprentice - Face", catalogId = 2510119972 },
	{ name = "DIY Cardboard Knight - Face", catalogId = 2517411290 },
	{ name = "Dr. Lauren, Artifact Excavator - Face", catalogId = 2510140104 },
	{ name = "Elf Guardian of the Northern Border - Face", catalogId = 2510329394 },
	{ name = "Fearless Ocean Diver - Face", catalogId = 2517364030 },
	{ name = "Gamin the Scaled Sorcerer - Face", catalogId = 2573899789 },
	{ name = "Genni the Snail Knight-Errant - Face", catalogId = 2628039027 },
	{ name = "Green Starry Sight", catalogId = 2222774106 },
	{ name = "Green Ultimate Dragon Face", catalogId = 1772531407 },
	{ name = "High Seas: Pirate King Xerxes - Face", catalogId = 2627741912 },
	{ name = "Hold It In", catalogId = 2222771916 },
	{ name = "Icicle Fairy Face", catalogId = 2585828360 },
	{ name = "InsectZoids: Dr. Mantis Face", catalogId = 2585562096 },
	{ name = "Knight of Chivalry - Face", catalogId = 2510299324 },
	{ name = "Knight of Courage - Face", catalogId = 2535711033 },
	{ name = "Knight of Splintered Skies Ascendant - Face", catalogId = 2506721000 },
	{ name = "Knights of Redcliff: Elite Dragoon - Face", catalogId = 2667060123 },
	{ name = "Knights of Redcliff: General - Face", catalogId = 2535457291 },
	{ name = "Knights of Redcliff: Paladin - Face", catalogId = 2493587489 },
	{ name = "Lynn - Face", catalogId = 2610492664 },
	{ name = "Minerva Bright - Face", catalogId = 2608317303 },
	{ name = "Otakufaic", catalogId = 1665638148 },
	{ name = "Pepper Krinklesnaps - Face", catalogId = 2648912542 },
	{ name = "Pink Mermaid Princess", catalogId = 1428418448 },
	{ name = "Playful Vampire", catalogId = 2409285794 },
	{ name = "Poisonous Beast Mode", catalogId = 2606177838 },
	{ name = "Police Officer Nash - Face", catalogId = 2506787960 },
	{ name = "Purple Mermaid Princess", catalogId = 1428424821 },
	{ name = "Rach - Face", catalogId = 2608325060 },
	{ name = "Radioactive Beast Mode", catalogId = 2225761296 },
	{ name = "Rainbow Barf Face", catalogId = 1665629400 },
	{ name = "Red Ultimate Dragon Face", catalogId = 1772530315 },
	{ name = "Rock Star Guitarist - Face", catalogId = 2614552625 },
	{ name = "Rock Star Singer - Face", catalogId = 2517188619 },
	{ name = "Rogue Era Magus - Face", catalogId = 2499710871 },
	{ name = "Rogueish Good Looks", catalogId = 1665511048 },
	{ name = "Samantha - Face", catalogId = 2535487974 },
	{ name = "Sapphire Gaze", catalogId = 880473016 },
	{ name = "Satyr Face", catalogId = 2571733048 },
	{ name = "Snow Queen Smile", catalogId = 2569005011 },
	{ name = "So Super Excited - Blue", catalogId = 2569001052 },
	{ name = "So Super Excited - Pink", catalogId = 2568801198 },
	{ name = "So Super Excited - Purple", catalogId = 2568804274 },
	{ name = "Sparkle Time Sparkle Eyes", catalogId = 2620507161 },
	{ name = "Specter Informant - Face", catalogId = 2608277633 },
	{ name = "Squad Ghouls: Drop Dead Tedd - Zombie Face", catalogId = 2499652255 },
	{ name = "Squad Ghouls: Zoe Saberhagen - Face", catalogId = 2517100778 },
	{ name = "Sunstar - Face", catalogId = 2506403983 },
	{ name = "Supreme Claus - Face", catalogId = 2648932224 },
	{ name = "Teal Mermaid Queen", catalogId = 1428417334 },
	{ name = "Terrain Assault Specialist - Face", catalogId = 2573925976 },
	{ name = "The Harbinger - Face", catalogId = 2535843445 },
	{ name = "The High Seas: Beatrix The Pirate Queen - Face", catalogId = 2493717709 },
	{ name = "The Phantom Phalanx: Cygnus-34 - Face", catalogId = 2628025496 },
	{ name = "Tohru: The Phantom Claw's Face", catalogId = 1384270693 },
	{ name = "Upside Down Face", catalogId = 1772578399 },
	{ name = "Violet Starry Sight", catalogId = 2222775930 },
	{ name = "Wanted Desperado - Face", catalogId = 2506426052 },
	{ name = "Winning Smile", catalogId = 880469676, extraIds = { 6531805594 }, aliases = { "the winning smile", "award-winning smile", "award winning smile" } },
	{ name = "Wyldfire Fairy - Face", catalogId = 2517242922 },
	{ name = "Wistful Wink" },
	{ name = "Derp Face", catalogId = 66330120 },
	{ name = "C:" },
	{ name = "Disapproving Unibrow", catalogId = 66330360 },
	{ name = "Ugh" },
	{ name = "Stare", catalogId = 8560971 },
	{ name = "Goof", texture = "rbxassetid://15471076", aliases = { "classic goof" } },
	{ name = "Worried" },
	{ name = "Troublemaker", catalogId = 22920501 },
	{ name = "Trance", catalogId = 29109681 },
}

local FACE_BY_ID = {}
local FACE_BY_NAME = {}

local function normalizeFaceName(rawName)
	if not rawName then return "" end
	local s = string.lower(tostring(rawName))
	s = string.gsub(s, "–", "-")
	s = string.gsub(s, "—", "-")
	s = string.gsub(s, "’", "'")
	s = string.gsub(s, "‘", "'")
	-- Strip Roblox Dynamic Head / Face catalog suffixes
	s = string.gsub(s, "%s*%-%s*dynamic head$", "")
	s = string.gsub(s, "%s*dynamic head$", "")
	s = string.gsub(s, "%s*%-%s*head$", "")
	s = string.gsub(s, "%s*%-%s*face$", "")
	s = string.gsub(s, "^%s+", "")
	s = string.gsub(s, "%s+$", "")
	return s
end

local function extractNumericId(raw)
	if not raw then return nil end
	return string.match(tostring(raw), "%d+")
end

local function registerNameVariants(nameStr, entry)
	if not nameStr or nameStr == "" then return end
	local exactLower = string.lower(tostring(nameStr))
	local norm = normalizeFaceName(nameStr)

	FACE_BY_NAME[exactLower] = FACE_BY_NAME[exactLower] or entry
	if norm ~= "" then
		FACE_BY_NAME[norm] = FACE_BY_NAME[norm] or entry
		local noApostrophe = string.gsub(norm, "'", "")
		FACE_BY_NAME[noApostrophe] = FACE_BY_NAME[noApostrophe] or entry
		local strippedPunct = string.gsub(norm, "[%.!%?]+$", "")
		if strippedPunct ~= "" and string.find(strippedPunct, "%w") then
			FACE_BY_NAME[strippedPunct] = FACE_BY_NAME[strippedPunct] or entry
		end
	end
end

for _, entry in ipairs(ALLOWED_FACES) do
	if entry.catalogId then
		FACE_BY_ID[tostring(entry.catalogId)] = entry
	end
	if entry.texture then
		local texNum = extractNumericId(entry.texture)
		if texNum then
			FACE_BY_ID[texNum] = entry
		end
	end
	if entry.extraIds then
		for _, id in ipairs(entry.extraIds) do
			FACE_BY_ID[tostring(id)] = entry
		end
	end

	registerNameVariants(entry.name, entry)
	if entry.aliases then
		for _, alias in ipairs(entry.aliases) do
			registerNameVariants(alias, entry)
		end
	end
end

----------------------------------------------------------------------------------------------------
-- LOOKING UP FACES
----------------------------------------------------------------------------------------------------
local textureCache = {}   -- face catalog id -> its 2D texture (false: none)
local assetNameCache = {} -- asset id -> its name (false: unknown)

local function isDefaultTexture(tex)
	if not tex or tex == "" then return true end
	local lower = string.lower(tex)
	return lower == DEFAULT_SMILE_TEXTURE or string.find(lower, "textures/face.png", 1, true) ~= nil
end

-- The 2D texture inside a face item (any face, by its catalog id)
local function textureFromFaceAsset(catId)
	local numId = tonumber(extractNumericId(catId))
	if not numId or numId == 0 then return nil end
	local cached = textureCache[numId]
	if cached ~= nil then return cached or nil end

	local found = nil
	-- (Addtion-Scripts) only a face item: an id that's a place, a model or a shirt loaded some other picture
	-- (most of the list's ids were wrong, so many players got the same wrong face)
	local okInfo, info = pcall(function() return MarketplaceService:GetProductInfo(numId, Enum.InfoType.Asset) end)
	if okInfo and info and info.AssetTypeId and info.AssetTypeId ~= 18 then
		textureCache[numId] = false
		return nil
	end
	if type(game.GetObjects) == "function" then
		pcall(function()
			local objs = game:GetObjects("rbxassetid://" .. tostring(numId))
			local root = objs and objs[1]
			if root then
				local decal = root:IsA("Decal") and root or root:FindFirstChildWhichIsA("Decal", true)
				local tex = decal and decal.Texture
				if tex and tex ~= "" then found = tex end
				pcall(function() root:Destroy() end)
			end
		end)
	end
	if not found then
		pcall(function()
			local desc = Instance.new("HumanoidDescription")
			desc.Face = numId
			local model = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R6)
			local h = model and model:FindFirstChild("Head")
			local d = h and h:FindFirstChildOfClass("Decal")
			if d and not isDefaultTexture(d.Texture) then found = d.Texture end
			if model then model:Destroy() end
		end)
	end
	textureCache[numId] = found or false
	return found
end

-- The texture for a face in the list (its known texture, its catalog item, or a catalog search)
local function entryTexture(entry)
	if not entry then return nil end
	if entry.texture and entry.texture ~= "" then return entry.texture end
	if entry.catalogId then
		local tex = textureFromFaceAsset(entry.catalogId)
		if tex then
			entry.texture = tex
			return tex
		end
	end
	if entry.name and AvatarEditorService and not entry.searched then
		entry.searched = true
		pcall(function()
			local params = CatalogSearchParams.new()
			params.SearchKeyword = entry.name
			params.AssetTypes = { Enum.AvatarAssetType.Face }
			params.IncludeOffSale = true
			local page = AvatarEditorService:SearchCatalog(params):GetCurrentPage()
			for _, item in ipairs(page) do
				if item.Id and normalizeFaceName(item.Name) == normalizeFaceName(entry.name) then
					local tex = textureFromFaceAsset(item.Id)
					if tex then
						entry.catalogId = item.Id
						entry.texture = tex
						FACE_BY_ID[tostring(item.Id)] = entry
						break
					end
				end
			end
		end)
		if entry.texture then return entry.texture end
	end
	return nil
end

local function assetName(assetId)
	local numId = tonumber(extractNumericId(assetId))
	if not numId or numId == 0 then return nil end
	local cached = assetNameCache[numId]
	if cached == nil then
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfo(numId, Enum.InfoType.Asset)
		end)
		cached = (ok and info and info.Name) or false
		assetNameCache[numId] = cached
	end
	return cached or nil
end

-- Face names longest first, for finding one inside a longer item name ("Chill" in
-- "Chill Face - Dynamic Head"). Very short names (":D", ";3") only count as the whole name.
local NAMES_LONGEST_FIRST = {}
for name, entry in pairs(FACE_BY_NAME) do
	if #name >= 4 and string.find(name, "%a") then
		table.insert(NAMES_LONGEST_FIRST, { name = name, entry = entry })
	end
end
table.sort(NAMES_LONGEST_FIRST, function(a, b) return #a.name > #b.name end)

local function escapePattern(s)
	return (string.gsub(s, "[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"))
end

local function entryByName(name)
	if not name then return nil end
	local norm = normalizeFaceName(name)
	local direct = FACE_BY_NAME[norm] or FACE_BY_NAME[string.lower(name)] or FACE_BY_NAME[(string.gsub(norm, "'", ""))]
	if direct then return direct end
	for _, item in ipairs(NAMES_LONGEST_FIRST) do
		local pattern = "%f[%w]" .. escapePattern(item.name) .. "%f[%W]"
		if string.find(norm, pattern) then return item.entry end
	end
	return nil
end

-- The face of a HumanoidDescription: its face item (any face), else its head named like a face in the list
local function textureFromDescription(desc)
	if not desc then return nil end
	local faceId = extractNumericId(desc.Face)
	if faceId and faceId ~= "0" then
		local entry = FACE_BY_ID[faceId]
		local tex = (entry and entryTexture(entry)) or textureFromFaceAsset(faceId)
		if not tex then tex = entryTexture(entryByName(assetName(faceId))) end
		if tex then return tex end
	end
	local headId = extractNumericId(desc.Head)
	if headId and headId ~= "0" then
		local entry = FACE_BY_ID[headId] or entryByName(assetName(headId))
		local tex = entryTexture(entry)
		if tex then return tex end
	end
	return nil
end

-- The 2D face already on the head (the player's own, not ours, not the default smile)
local function wornDecalTexture(head)
	for _, child in ipairs(head:GetChildren()) do
		if child:IsA("Decal") and child.Name ~= OUR_DECAL and child.Face == Enum.NormalId.Front
		   and not isDefaultTexture(child.Texture) then
			local texId = extractNumericId(child.Texture)
			local entry = texId and FACE_BY_ID[texId]
			-- a face in the list with a classic version of its texture uses that one
			return (entry and entry.texture) or child.Texture
		end
	end
	return nil
end

-- The player's own (website) avatar, read once per player. Used when the avatar the game gave them doesn't
-- say which head / face they wear (games that load characters their own way give Head = 0 and Face = 0).
local websiteDescCache = {}
local function websiteDescription(player)
	if not player or not player.UserId or player.UserId <= 0 then return nil end
	local cached = websiteDescCache[player.UserId]
	if cached ~= nil then return cached or nil end
	local ok, desc = pcall(function() return Players:GetHumanoidDescriptionFromUserId(player.UserId) end)
	cached = (ok and desc) or false
	websiteDescCache[player.UserId] = cached
	return cached or nil
end

local function appliedDescription(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return nil end
	local ok, desc = pcall(function() return humanoid:GetAppliedDescription() end)
	return ok and desc or nil
end

-- a description that says which head the player wears: the game's, else the website one
local function headDescription(player, character)
	local applied = appliedDescription(character)
	local appliedHead = applied and tonumber(extractNumericId(applied.Head)) or 0
	if applied and appliedHead ~= 0 then return applied, "game" end
	local website = websiteDescription(player)
	local websiteHead = website and tonumber(extractNumericId(website.Head)) or 0
	if website and websiteHead ~= 0 then return website, "website" end
	return applied or website, applied and "game" or (website and "website" or nil)
end

local function detectFace(player, character, head)
	-- 1. the 2D face the player has on now
	local worn = wornDecalTexture(head)
	if worn then return worn, "the 2D face on their head" end

	-- 2. the avatar the game gave them
	local applied = appliedDescription(character)
	if applied then
		local tex = textureFromDescription(applied)
		if tex then return tex, "their avatar (face item / head name)" end
	end

	-- 3. a dynamic head's name, read from the head itself
	if head:IsA("MeshPart") then
		local entry = FACE_BY_ID[extractNumericId(head.MeshId) or ""] or entryByName(assetName(head.MeshId))
		local tex = entryTexture(entry)
		if tex then return tex, "their head's name" end
	end

	-- 4. their website avatar, when the game's avatar doesn't say (games that load characters their own way)
	local website = websiteDescription(player)
	if website then
		local tex = textureFromDescription(website)
		if tex then return tex, "their website avatar" end
	end

	-- (what was seen, for the console)
	local function said(desc)
		if not desc then return "none" end
		local face = tonumber(extractNumericId(desc.Face)) or 0
		local headItem = tonumber(extractNumericId(desc.Head)) or 0
		return string.format("face %s, head %s%s", tostring(face), tostring(headItem),
			headItem ~= 0 and (" " .. tostring(assetName(headItem) or "?")) or "")
	end
	return DEFAULT_SMILE_TEXTURE, "nothing found: the classic smile [game avatar: " .. said(applied)
		.. "; website avatar: " .. said(website) .. "]"
end

----------------------------------------------------------------------------------------------------
-- HEADS
----------------------------------------------------------------------------------------------------
-- The classic head shapes and their models: Roblox's classic head items (catalog id) and the head mesh in
-- each (read from the items themselves). Dynamic heads in these shapes (the ones Roblox swapped classic
-- heads to in 2026, "Classic Smile Roundy - Dynamic Head" and the like) get the classic model of their
-- shape, with the classic face on it.
--   words: how the shape is named in a head item's name. "loose" words ("roll", "trim", ...) only count at
--   the end of the name or in [brackets], since other heads use them too ("Rock and Roll Head"); "exact"
--   ones only as the whole name ("Man Face - Head" is the Man head, "Spider Man Face" isn't).
--   items: other head items of that shape (the dynamic heads Roblox's bundles give now)
local CLASSIC_SHAPES = {
	{ key = "Blockhead",        assetId = 6340101,   mesh = 5560742512,  words = { "blockhead", "block head" } },
	{ key = "Roundy",           assetId = 6340213,   mesh = 5560742556,  words = { "roundy" } },
	{ key = "Trim",             assetId = 6340227,   mesh = 5560742658,  loose = { "trim" } },
	{ key = "Barrel",           assetId = 6340170,   mesh = 5591362929,  loose = { "barrel" } },
	{ key = "Cool Thing",       assetId = 6340258,   mesh = 5591363019,  words = { "cool thing" } },
	{ key = "Cylinder Madness", assetId = 6340192,   mesh = 5591363143,  words = { "cylinder madness" }, loose = { "cylinder" } },
	{ key = "Eraser Head",      assetId = 6340161,   mesh = 5591363284,  words = { "eraser head", "eraserhead" }, loose = { "eraser" } },
	{ key = "Flat Top",         assetId = 6340208,   mesh = 5591363456,  words = { "flat top", "flattop" } },
	{ key = "Hex",              assetId = 6340141,   mesh = 5591363498,  loose = { "hex", "hex head" } },
	{ key = "Octoblox",         assetId = 6340133,   mesh = 5591363533,  words = { "octoblox" } },
	{ key = "Perfection",       assetId = 6340269,   mesh = 5591363762,  loose = { "perfection" } },
	{ key = "Roll",             assetId = 6340198,   mesh = 5591363641,  loose = { "roll" } },
	{ key = "ROX BOX",          assetId = 6340154,   mesh = 5591363588,  words = { "rox box", "roxbox" } },
	{ key = "Cheeks",           assetId = 746767604, mesh = 13916684351, loose = { "cheeks" } },
	{ key = "Narrow",           assetId = 746774687, mesh = 8635369445,  loose = { "narrow" } },
	{ key = "Chiseled",         assetId = 616387160, mesh = 8635368660,  loose = { "chiseled" } },
	{ key = "Paragon",          assetId = 616398268, mesh = 8635368843,  loose = { "paragon" } },
	{ key = "Strong Jaw",       assetId = 616399508, mesh = 8635369015,  words = { "strong jaw", "strongjaw" } },
	-- the Man and Woman packages' heads (the default avatars); their bundles now give "Man Face - Head" and
	-- "Woman Face - Head", dynamic heads of these shapes
	{ key = "Man",              assetId = 86498048,  mesh = 8635368147,  exact = { "man" },   items = { 10725826963 } },
	{ key = "Woman",            assetId = 86498113,  mesh = 8635368421,  exact = { "woman" }, items = { 10725626210 } },
}
local SHAPE_BY_ASSET, SHAPE_BY_MESH, SHAPE_BY_KEY = {}, {}, {}
local SHAPE_BY_COMPACT = {}
local function compact(text)
	return (string.gsub(string.lower(text or ""), "[^%w]", ""))
end
for _, shape in ipairs(CLASSIC_SHAPES) do
	for _, list in ipairs({ { shape.key }, shape.words or {}, shape.loose or {}, shape.exact or {} }) do
		for _, word in ipairs(list) do SHAPE_BY_COMPACT[compact(word)] = shape end
	end
end
for _, shape in ipairs(CLASSIC_SHAPES) do
	SHAPE_BY_ASSET[shape.assetId] = shape
	for _, itemId in ipairs(shape.items or {}) do SHAPE_BY_ASSET[itemId] = shape end
	SHAPE_BY_MESH[shape.mesh] = shape
	SHAPE_BY_KEY[string.lower(shape.key)] = shape
end

-- A head item name's shape: "Classic Smile Roundy - Dynamic Head", "Happy Pixel Face [Blockhead]", "Roundy"
local function shapeFromName(name)
	if not name or name == "" then return nil end
	local lower = string.lower(name)
	if SHAPE_BY_KEY[lower] then return SHAPE_BY_KEY[lower] end
	-- the name without "- Dynamic Head", "- Head", "Head" and "Face" at the end: "Man Face - Head" -> "man"
	local core = string.gsub(lower, "%s*%-%s*dynamic head%s*$", "")
	core = string.gsub(core, "%s*%-%s*head%s*$", "")
	core = string.gsub(core, "%s+head%s*$", "")
	core = string.gsub(core, "%s+face%s*$", "")
	core = string.gsub(core, "^%s+", "")
	core = string.gsub(core, "%s+$", "")
	local bracket = string.match(core, "%[([^%]]+)%]")
	for _, shape in ipairs(CLASSIC_SHAPES) do
		for _, word in ipairs(shape.exact or {}) do
			if core == word then return shape end
		end
		for _, word in ipairs(shape.words or {}) do
			if string.find(lower, "%f[%w]" .. escapePattern(word) .. "%f[%W]") then return shape end
		end
		for _, word in ipairs(shape.loose or {}) do
			local pat = escapePattern(word)
			if (bracket and string.find(bracket, "^%s*" .. pat .. "%s*$"))
			   or string.find(core, "%f[%w]" .. pat .. "$") then
				return shape
			end
		end
	end
	return nil
end

-- A classic head item that isn't in the list: its mesh, read from the item itself (once)
local shapeFromAssetCache = {}
local function shapeFromAsset(assetId)
	assetId = tonumber(assetId)
	if not assetId or assetId == 0 then return nil end
	if SHAPE_BY_ASSET[assetId] then return SHAPE_BY_ASSET[assetId] end
	local cached = shapeFromAssetCache[assetId]
	if cached ~= nil then return cached or nil end
	local found = false
	pcall(function()
		local objects = game:GetObjects("rbxassetid://" .. assetId)
		for _, obj in ipairs(objects or {}) do
			local mesh = obj:IsA("SpecialMesh") and obj or obj:FindFirstChildWhichIsA("SpecialMesh", true)
			if mesh and mesh.MeshType == Enum.MeshType.FileMesh and mesh.MeshId ~= "" and mesh.TextureId == "" then
				local meshId = tonumber(extractNumericId(mesh.MeshId))
				found = (meshId and SHAPE_BY_MESH[meshId])
					or { key = "the shape of classic head item " .. assetId, assetId = assetId, mesh = meshId, scale = mesh.Scale }
				break
			end
		end
	end)
	shapeFromAssetCache[assetId] = found
	return found or nil
end

-- The head shape Roblox gives a dynamic head (BodyPartDescription.HeadShape), if there is one
local function headShapeOf(desc)
	if not desc then return nil, nil end
	local value = nil
	pcall(function()
		for _, part in ipairs(desc:GetChildren()) do
			if part:IsA("BodyPartDescription") and part.BodyPart == Enum.BodyPart.Head then
				value = part.HeadShape
			end
		end
	end)
	if type(value) ~= "string" or value == "" then return nil, nil end
	-- (a classic head item's id, or a shape's name in any spelling: "Man", "ManHead", "Man_Head", "man head")
	local numeric = string.match(value, "^%s*(%d+)%s*$")
	local c = compact(value)
	local shape = (numeric and shapeFromAsset(numeric)) or SHAPE_BY_KEY[string.lower(value)]
		or SHAPE_BY_COMPACT[c] or SHAPE_BY_COMPACT[(string.gsub(c, "head$", ""))] or shapeFromName(value)
	return shape, value
end

-- A headless head: left as it is (no face is put on nothing).
local function isHeadlessName(name)
	return name ~= nil and string.find(string.lower(name), "headless", 1, true) ~= nil
end

-- The mesh the head shows (its SpecialMesh, else its MeshPart mesh) and whether a face is drawn into it
local function headMeshInfo(head)
	local special = head:FindFirstChildWhichIsA("SpecialMesh")
	if special then
		local textured = special.MeshType == Enum.MeshType.FileMesh and special.TextureId ~= nil and special.TextureId ~= ""
		return tonumber(extractNumericId(special.MeshId)), textured
	end
	if head:IsA("MeshPart") then
		return tonumber(extractNumericId(head.MeshId)), head.TextureID ~= nil and head.TextureID ~= ""
	end
	return nil, false
end

-- "dynamic": its face is part of the head (a moving face, a 3D texture, or a face drawn into the head's
--   texture, which is how an R6 avatar shows a dynamic head): it is covered by a classic head, of its
--   classic shape when it has one (shape), else the plain one
-- "classic": no face of its own (a classic head, the plain head, any untextured head): kept, with the face on
-- "headless": left as it is
local function headKind(character, head, player)
	local desc, descFrom = headDescription(player, character)
	local headId = desc and (tonumber(extractNumericId(desc.Head)) or 0) or nil
	local headName = (headId and headId ~= 0) and assetName(headId) or nil

	if isHeadlessName(headName) then return "headless" end
	local meshId, textured = headMeshInfo(head)
	local baked = head:FindFirstChildOfClass("FaceControls") ~= nil
		or head:FindFirstChildOfClass("SurfaceAppearance") ~= nil
		or textured
		or (headName ~= nil and string.find(string.lower(headName), "dynamic head", 1, true) ~= nil)
	if not baked then return "classic" end
	local shapeFromRoblox, headShapeValue = headShapeOf(desc)
	local shape = shapeFromRoblox
		or (meshId and SHAPE_BY_MESH[meshId])
		or (headId and SHAPE_BY_ASSET[headId])
		or shapeFromName(headName)
	-- what was seen, for the console when the shape isn't known
	local seen = string.format("head item %s (%s, from the %s avatar), Roblox head shape %s, mesh %s",
		tostring(headName or "?"), tostring(headId or "?"), tostring(descFrom or "no"),
		headShapeValue and ('"' .. headShapeValue .. '"') or "none", tostring(meshId or "?"))
	return "dynamic", shape, seen
end

-- The skin colour the head has right now, so the classic head follows it: a game that paints you (a "touch to
-- change your skin" block) sets the head's colour, not the body colours. Read through iw legacy lighting when it
-- is on (it darkens every colour, and gives the game's own value back); the body colours only as a last resort.
-- The classic head's material: the body's (its torso's), so it has the same matte look as the rest of the body
-- under any lighting. (It was SmoothPlastic, which is shinier than the body's Plastic: under old-style lighting
-- the forehead showed a bright white shine.)
local function bodyMaterial(character)
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if torso and torso:IsA("BasePart") then return torso.Material end
	return Enum.Material.Plastic
end

local function headSkinColor(character, head)
	local original = Env.LegacyLightingOriginal
	if type(original) == "function" then
		local ok, color = pcall(original, head, "Color")
		if ok and typeof(color) == "Color3" then return color end
	end
	local ok, color = pcall(function() return head.Color end)
	if ok and typeof(color) == "Color3" then return color end
	local bodyColors = character:FindFirstChildOfClass("BodyColors")
	if bodyColors then return bodyColors.HeadColor3 end
	return Color3.new(1, 1, 1)
end

local running = false
local states = {}       -- character -> what was changed on it (to put it back)
local watchers = {}     -- player -> connections
local fakeHeads = {}    -- character -> state (for the first-person / colour follow)
local globalConns = {}

local function undo(character)
	local st = states[character]
	if not st then return end
	states[character] = nil
	fakeHeads[character] = nil
	if st.fake then pcall(function() st.fake:Destroy() end) end
	if st.decal then pcall(function() st.decal:Destroy() end) end
	if st.mesh then pcall(function() st.mesh:Destroy() end) end
	if st.head and st.headTransparency ~= nil then
		pcall(function() st.head.Transparency = st.headTransparency end)
	end
	for decal, was in pairs(st.hiddenDecals) do
		pcall(function() decal.Transparency = was end)
	end
end

local function hideOwnDecals(head, st)
	for _, child in ipairs(head:GetChildren()) do
		if child:IsA("Decal") and child.Name ~= OUR_DECAL and st.hiddenDecals[child] == nil then
			st.hiddenDecals[child] = child.Transparency
			child.Transparency = 1
		end
	end
end

local function makeFaceDecal(texture)
	local decal = Instance.new("Decal")
	decal.Name = OUR_DECAL
	decal.Face = Enum.NormalId.Front
	decal.Texture = texture
	return decal
end

-- the one head everyone gets, when set (see SetHead at the top)
local function headOverride()
	local spec = Env.BPClassicFaceHead
	if type(spec) == "table" then return spec end
	return nil
end

-- HOW BIG THE CLASSIC HEAD IS: as big as the game makes the character's head. Some games make characters smaller (the
-- model scaled down, the avatar's head scale turned down, or the parts resized by the game), and a full-size classic head
-- on those looked far too big. The size comes from, smallest first:
--   * the character's scale (Model:GetScale, what games that scale characters with ScaleTo change),
--   * on R15, the avatar's HeadScale,
--   * the real head's own size, when it is clearly smaller than a normal head (R6: 1 stud tall; R15: about 1.2)
-- (a big stylised head never makes the classic head bigger than normal)
local NORMAL_HEAD_HEIGHT_R6, NORMAL_HEAD_HEIGHT_R15 = 1, 1.2
local function headSizeFactor(character, head)
	local factor = 1
	pcall(function()
		local s = character:GetScale()
		if type(s) == "number" and s > 0 then factor = s end
	end)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local isR15 = humanoid and humanoid.RigType == Enum.HumanoidRigType.R15
	if isR15 then
		local hs = humanoid:FindFirstChild("HeadScale")
		if hs and hs:IsA("NumberValue") and hs.Value > 0 then factor = factor * hs.Value end
	end
	local normal = isR15 and NORMAL_HEAD_HEIGHT_R15 or NORMAL_HEAD_HEIGHT_R6
	local byOwnSize = head.Size.Y / normal
	if byOwnSize < 0.85 and byOwnSize < factor then factor = byOwnSize end
	return math.clamp(factor, 0.2, 1)
end

local generation = setmetatable({}, { __mode = "k" }) -- character -> number of the latest refresh
local lastReport = setmetatable({}, { __mode = "k" })

local function apply(player, character)
	if not running or not character or not character.Parent then return end
	local head = character:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then return end

	-- looking the face up can take a moment: if another refresh starts meanwhile, only the newest one counts
	local gen = (generation[character] or 0) + 1
	generation[character] = gen
	undo(character)
	local texture, source = detectFace(player, character, head)
	if generation[character] ~= gen then return end
	if not running or not character.Parent or character:FindFirstChild("Head") ~= head then return end
	undo(character)

	local st = { head = head, hiddenDecals = {} }
	states[character] = st
	hideOwnDecals(head, st)

	local kind, shape, seen = headKind(character, head, player)
	if generation[character] ~= gen then return end
	if kind == "headless" then
		-- nothing put on a headless head
		st.report = "headless head, left as it is"
		if lastReport[character] ~= st.report then
			lastReport[character] = st.report
			print("[Classic Face] " .. tostring(player.Name) .. ": " .. st.report)
		end
		-- (its own decals were hidden above: give them back, it shows nothing anyway)
		for decal, was in pairs(st.hiddenDecals) do pcall(function() decal.Transparency = was end) end
		st.hiddenDecals = {}
		return
	end
	local override = headOverride()
	if kind == "dynamic" or override then
		-- a dynamic head (or, with one head for everyone, any head): hidden, with a classic head on top
		st.headTransparency = head.Transparency
		head.Transparency = 1

		local factor = headSizeFactor(character, head)
		local fake = Instance.new("Part")
		fake.Name = OUR_HEAD
		fake.Size = Vector3.new(2, 1, 1) * factor -- (the plain head mesh grows and shrinks with its part)
		st.skin = headSkinColor(character, head)
		fake.Color = st.skin
		fake.Material = bodyMaterial(character)
		fake.CanCollide = false
		fake.CanTouch = false
		fake.CanQuery = false
		fake.Massless = true
		fake.CFrame = head.CFrame

		local mesh = Instance.new("SpecialMesh")
		if override then
			-- the one head everyone gets (the 2006 head for "2008 players")
			if type(override.meshId) == "string" and override.meshId ~= "" then
				mesh.MeshType = Enum.MeshType.FileMesh
				mesh.MeshId = override.meshId
				mesh.TextureId = type(override.textureId) == "string" and override.textureId or ""
			else
				mesh.MeshType = Enum.MeshType.Head
			end
			mesh.Scale = typeof(override.scale) == "Vector3" and override.scale or HEAD_SCALE
			-- (a model's mesh keeps its own size whatever its part's size: scaled by hand)
			if mesh.MeshType == Enum.MeshType.FileMesh then mesh.Scale = mesh.Scale * factor end
		elseif shape and shape.mesh then
			-- the classic model of its shape (Roundy, Blockhead, ...)
			mesh.MeshType = Enum.MeshType.FileMesh
			mesh.MeshId = "rbxassetid://" .. tostring(shape.mesh)
			mesh.TextureId = ""
			mesh.Scale = (shape.scale or Vector3.new(1, 1, 1)) * factor
		else
			mesh.MeshType = Enum.MeshType.Head
			mesh.Scale = HEAD_SCALE
		end
		mesh.Parent = fake

		makeFaceDecal(texture).Parent = fake

		-- (a smaller classic head sits on the neck, not floating in the middle of the real head)
		local fakeHeight = 1.25 * factor
		local drop = math.max(0, (head.Size.Y - fakeHeight) / 2)
		st.offset = CFrame.new(0, -drop, 0)
		fake.CFrame = head.CFrame * st.offset
		local weld = Instance.new("Weld")
		weld.Part0 = head
		weld.Part1 = fake
		weld.C0 = st.offset
		weld.Parent = fake

		fake.Parent = character
		st.fake = fake
		st.weld = weld
		fakeHeads[character] = st
		if override then
			st.report = (kind == "dynamic" and "dynamic" or "classic") .. " head -> " .. tostring(override.name or "the one head")
				.. ", face from " .. tostring(source)
		else
			st.report = "dynamic head -> classic head" .. (shape and (" (" .. shape.key .. ")") or "")
				.. ", face from " .. tostring(source)
				.. (shape and "" or (" [its shape isn't known, so the plain head: " .. tostring(seen) .. "]"))
		end
	else
		-- a classic head (R6 mesh, R15 classic head, or the plain head): kept, with the face on it
		if not head:IsA("MeshPart") and not head:FindFirstChildWhichIsA("DataModelMesh") then
			local mesh = Instance.new("SpecialMesh")
			mesh.Name = OUR_MESH
			mesh.MeshType = Enum.MeshType.Head
			mesh.Scale = HEAD_SCALE
			mesh.Parent = head
			st.mesh = mesh
		end
		local decal = makeFaceDecal(texture)
		decal.Parent = head
		st.decal = decal
		st.report = "classic head kept, face from " .. tostring(source)
	end
	local line = st.report .. " (" .. tostring(texture) .. ")"
	if lastReport[character] ~= line then
		lastReport[character] = line
		print("[Classic Face] " .. tostring(player.Name) .. ": " .. line)
	end
end

-- a moment after things settle, so a burst of changes is one refresh
local pending = {}
local function scheduleApply(player, character, delay)
	if pending[character] then return end
	pending[character] = true
	task.delay(delay or 0.3, function()
		pending[character] = nil
		if running and player.Character == character then
			apply(player, character)
		end
	end)
end

local function isOurs(obj)
	return obj.Name == OUR_DECAL or obj.Name == OUR_HEAD or obj.Name == OUR_MESH
		or (obj.Parent and obj.Parent.Name == OUR_HEAD)
end

local function watchCharacter(player, character, conns)
	-- wait for the avatar to load (the head and face arrive after the character)
	task.spawn(function()
		local t0 = os.clock()
		while running and player.Character == character and os.clock() - t0 < 8 do
			local ok, loaded = pcall(function() return player:HasAppearanceLoaded() end)
			if ok and loaded then break end
			task.wait(0.2)
		end
		if running and player.Character == character then apply(player, character) end
	end)

	local headConn = nil
	local function watchHead(head)
		if headConn then headConn:Disconnect() headConn = nil end
		if not head or not head:IsA("BasePart") then return end
		headConn = head.ChildAdded:Connect(function(child)
			if isOurs(child) then return end
			if child:IsA("Decal") or child:IsA("FaceControls") or child:IsA("SurfaceAppearance")
			   or child:IsA("DataModelMesh") then
				scheduleApply(player, character)
			end
		end)
		table.insert(conns, headConn)
		-- (the game resizing the head, or the character: the classic head follows)
		table.insert(conns, head:GetPropertyChangedSignal("Size"):Connect(function()
			if states[character] and states[character].fake then scheduleApply(player, character, 0.5) end
		end))
	end
	watchHead(character:FindFirstChild("Head"))

	table.insert(conns, character.ChildAdded:Connect(function(child)
		if child.Name == "Head" and child:IsA("BasePart") then
			watchHead(child)
			scheduleApply(player, character)
		end
	end))
	table.insert(conns, character.AncestryChanged:Connect(function(_, parent)
		if not parent then undo(character) end
	end))
end

local function disconnectAll(list)
	for _, c in ipairs(list) do pcall(function() c:Disconnect() end) end
	table.clear(list)
end

local function setupPlayer(player)
	if watchers[player] then return end
	local w = { player = {}, character = {} }
	watchers[player] = w
	if player.Character then watchCharacter(player, player.Character, w.character) end
	table.insert(w.player, player.CharacterAdded:Connect(function(character)
		disconnectAll(w.character)
		watchCharacter(player, character, w.character)
	end))
end

local function forgetPlayer(player)
	local w = watchers[player]
	watchers[player] = nil
	if w then
		disconnectAll(w.player)
		disconnectAll(w.character)
	end
	if player.Character then undo(player.Character) end
end

local api = {}

function api.Start()
	if running then return end
	running = true
	for _, player in ipairs(Players:GetPlayers()) do setupPlayer(player) end
	table.insert(globalConns, Players.PlayerAdded:Connect(setupPlayer))
	table.insert(globalConns, Players.PlayerRemoving:Connect(forgetPlayer))
	-- the classic heads on dynamic heads: skin colour and first-person see-through follow the real head
	table.insert(globalConns, RunService.RenderStepped:Connect(function()
		for character, st in pairs(fakeHeads) do
			local head, fake = st.head, st.fake
			if head and head.Parent and fake and fake.Parent then
				if head.Transparency ~= 1 then head.Transparency = 1 end
				-- written only when the head's colour changes (painted, new skin): comparing with fake.Color itself
				-- fought iw legacy lighting, which darkens it, every frame
				local color = headSkinColor(character, head)
				if st.skin ~= color then
					st.skin = color
					fake.Color = color
				end
				-- (the body's material, if something changes it: the old avatar makes the body SmoothPlastic)
				local material = bodyMaterial(character)
				if fake.Material ~= material then fake.Material = material end
				if fake.LocalTransparencyModifier ~= head.LocalTransparencyModifier then
					fake.LocalTransparencyModifier = head.LocalTransparencyModifier
				end
				local where = st.offset and (head.CFrame * st.offset) or head.CFrame
				if not st.weld.Parent or (fake.Position - where.Position).Magnitude > 0.5 then
					fake.CFrame = where
				end
			end
		end
	end))
	print("[Classic Face] On.")
end

function api.Stop()
	if not running then return end
	running = false
	for _, c in ipairs(globalConns) do pcall(function() c:Disconnect() end) end
	table.clear(globalConns)
	for player in pairs(watchers) do forgetPlayer(player) end
	for character in pairs(states) do undo(character) end
	print("[Classic Face] Off, heads and faces as they were.")
end

function api.IsRunning()
	return running
end

function api.Refresh()
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then scheduleApply(player, player.Character, 0) end
	end
end

-- one head for everyone (nil: back to each head's own rules), every head done again
function api.SetHead(spec)
	Env.BPClassicFaceHead = (type(spec) == "table") and spec or nil
	if running then api.Refresh() end
end

Env.ClassicFace = api
api.Start()
