X2.Categories = { "Combat", "Visuals", "Movement", "World", "Fun" }
X2.Modules = {}
X2.ById = {}

X2.ColorNames = { "White", "Red", "Orange", "Yellow", "Green", "Cyan", "Blue", "Purple", "Pink", "Rainbow" }
X2.Colors = {
	White = Color(255, 255, 255), Red = Color(255, 60, 60), Orange = Color(255, 140, 40), Yellow = Color(255, 215, 60),
	Green = Color(80, 230, 110), Cyan = Color(70, 220, 255), Blue = Color(80, 130, 255), Purple = Color(170, 90, 255), Pink = Color(255, 110, 190)
}

function X2.GetColor(name)
	if name ~= "Rainbow" then return X2.Colors[name] or X2.Colors.White end
	local c = HSVToColor(CurTime() * 80 % 360, 0.85, 1)
	return Color(c.r, c.g, c.b)
end

local function num(id, name, def, min, max, step, suffix) return { id = id, name = name, type = "num", def = def, min = min, max = max, step = step or 1, suffix = suffix or "" } end
local function bool(id, name, def) return { id = id, name = name, type = "bool", def = def } end
local function choice(id, name, options, def) return { id = id, name = name, type = "choice", options = options, def = def or options[1] } end
local function color(def, id, name) return { id = id or "color", name = name or "Color", type = "color", def = def } end

local function add(cat, id, name, info, settings, extra)
	local m = { cat = cat, id = id, name = name, info = info, settings = settings or {} }
	for k, v in pairs(extra or {}) do m[k] = v end
	X2.Modules[#X2.Modules + 1] = m
	X2.ById[id] = m
end

local ACTION = { action = true, server = true }
local SERVERSIDE = { server = true }
X2.Styles = { "Liquid", "Solid", "Lit", "Chrome", "Plasma", "Energy", "Glass", "Hologram", "Wireframe" }

add("Combat", "aimbot", "Aimbot", "Pulls your view onto the closest NPC.", {
	choice("hold", "Works when", { "Holding right click", "Shooting", "Always" }),
	choice("part", "Aim at", { "Head", "Body" }),
	num("fov", "Range from crosshair", 15, 1, 180, 1, "°"),
	num("smooth", "Smoothing", 4, 0, 20, 0.5),
	bool("visible", "Only when I can see them", true),
	bool("ring", "Show range on screen", true)
})
add("Combat", "silent", "Silent aim", "Bullets hit the NPC without your view moving.", {
	choice("part", "Aim at", { "Head", "Body" }),
	num("fov", "Range from crosshair", 20, 1, 180, 1, "°"),
	bool("walls", "Shoot through walls", false)
}, SERVERSIDE)
add("Combat", "trigger", "Triggerbot", "Shoots by itself when an NPC is under your crosshair.", { num("delay", "Reaction time", 0, 0, 500, 10, " ms") })
add("Combat", "norecoil", "No recoil", "Stops your gun kicking. Some modded guns do their own thing.", {}, SERVERSIDE)
add("Combat", "nospread", "No spread", "Every bullet goes dead center.", {}, SERVERSIDE)
add("Combat", "rapid", "Rapid fire", "Shoots way faster than the gun should.", {
	num("rate", "Shots per second", 20, 5, 60),
	bool("auto", "Hold to spam pistols", true)
}, SERVERSIDE)
add("Combat", "ammo", "Infinite ammo", "Never reload, never run out.", {}, SERVERSIDE)
add("Combat", "damage", "Damage boost", "Multiplies the damage you do to NPCs.", { num("mult", "Damage", 10, 1, 100, 1, "x") }, SERVERSIDE)
add("Combat", "explosive", "Explosive bullets", "Every bullet blows up. It won't hurt you.", {
	num("radius", "Size", 150, 50, 600, 10), num("dmg", "Damage", 60, 0, 500, 10)
}, SERVERSIDE)
add("Combat", "magic", "Magic bullets", "Bullets do something weird to whatever they hit.", {
	choice("kind", "Effect", { "Launch", "Ignite", "Dissolve", "Shrink", "Grow", "Freeze" })
}, SERVERSIDE)

add("Visuals", "esp", "ESP", "Boxes and info on every NPC.", {
	color("Red"),
	choice("box", "Box", { "Corners", "Full", "Off" }),
	bool("name", "Name", true), bool("health", "Health bar", true), bool("distance", "Distance", true),
	bool("weapon", "Weapon", false), bool("skeleton", "Skeleton", false), bool("lines", "Lines to them", false),
	bool("friends", "Friends too", true), bool("items", "Guns and items", false),
	num("range", "Range", 6000, 500, 20000, 500)
})
add("Visuals", "chams", "NPC chams", "Recolors NPCs and shows them through walls.", {
	choice("style", "Style", X2.Styles, "Solid"), color("Cyan"),
	bool("walls", "Through walls", true), color("Red", "hidden", "Color behind walls"), bool("friends", "Friends too", true)
})
add("Visuals", "hands", "Hand chams", "Custom material on your hands.", { choice("style", "Style", X2.Styles, "Liquid"), color("Cyan") })
add("Visuals", "guns", "Gun chams", "Custom material on your gun, physgun and gravity gun.", { choice("style", "Style", X2.Styles, "Chrome"), color("Purple") })
add("Visuals", "glow", "Glow outline", "A glowing edge around NPCs, through walls.", { color("Yellow"), num("size", "Thickness", 3, 1, 10) })
add("Visuals", "tracers", "Bullet tracers", "Leaves a beam where every bullet went.", { color("Yellow"), num("time", "Stays for", 1.5, 0.2, 6, 0.1, "s"), num("width", "Thickness", 4, 1, 20) }, SERVERSIDE)
add("Visuals", "hits", "Damage numbers", "Hitmarker, floating damage and a kill sound.", { color("White"), bool("sound", "Sounds", true) }, SERVERSIDE)
add("Visuals", "radar", "Radar", "Shows NPCs around you.", { num("range", "Range", 2000, 500, 8000, 250), num("size", "Size", 200, 120, 400, 10) })
add("Visuals", "crosshair", "Crosshair", "Your own crosshair.", { color("Green"), num("size", "Length", 8, 2, 40), num("gap", "Gap", 4, 0, 30), num("thick", "Thickness", 2, 1, 8), bool("dot", "Dot", false) })
add("Visuals", "fov", "Field of view", "Zoom the view out or in.", { num("fov", "FOV", 110, 30, 150) })
add("Visuals", "third", "Third person", "See yourself from behind.", { num("dist", "Distance", 110, 40, 400, 10), num("side", "To the side", 0, -60, 60, 5) })
add("Visuals", "bright", "Fullbright", "No darkness anywhere.")
add("Visuals", "fog", "Custom fog", "Colored fog over the whole map.", { color("Purple"), num("dist", "See up to", 1800, 200, 10000, 100), num("thick", "Thickness", 90, 10, 100, 5, "%") })
add("Visuals", "filter", "Screen filter", "Changes the colors of the whole game.", { choice("kind", "Look", { "Vibrant", "Noir", "Blood", "Night vision", "Sunset", "Acid" }) })
add("Visuals", "physcolor", "Physgun color", "Changes your physgun beam.", { color("Rainbow") }, SERVERSIDE)
add("Visuals", "list", "Active list", "Shows what's turned on in the corner.")

add("Movement", "noclip", "Noclip", "Fly through walls.", { num("speed", "Speed", 5, 1, 30) }, { server = true, key = KEY_NONE })
add("Movement", "god", "God mode", "You can't take damage.", {}, SERVERSIDE)
add("Movement", "ghost", "Invisible", "NPCs ignore you.", {}, SERVERSIDE)
add("Movement", "bhop", "Bhop", "Hold jump to keep hopping.", { bool("strafe", "Auto strafe for speed", true) })
add("Movement", "speed", "Speed", "Run faster.", { num("mult", "Speed", 2.5, 1, 10, 0.1, "x") }, SERVERSIDE)
add("Movement", "jump", "Super jump", "Jump way higher.", { num("power", "Power", 500, 200, 2000, 50) }, SERVERSIDE)
add("Movement", "airjump", "Air jump", "Jump again in midair as much as you want.", { num("power", "Power", 280, 100, 1000, 20) }, SERVERSIDE)
add("Movement", "jetpack", "Jetpack", "Hold jump to fly up.", { num("power", "Power", 1400, 700, 4000, 100) }, SERVERSIDE)
add("Movement", "nofall", "No fall damage", "Land from any height.", {}, SERVERSIDE)
add("Movement", "spin", "Spinbot", "Your body spins but your camera doesn't. Use third person to see it.", { num("speed", "Speed", 900, 90, 3600, 90) })
add("Movement", "size", "Player size", "Be tiny or massive.", { num("scale", "Size", 2, 0.2, 8, 0.1, "x") }, SERVERSIDE)
add("Movement", "teleport", "Teleport", "Go where you're aiming. Give it a key.", {}, ACTION)
add("Movement", "heal", "Heal", "Full health and armor.", {}, ACTION)

add("World", "respawn", "NPCs respawn", "Dead NPCs come back where they started.", {
	num("delay", "Comes back after", 10, 1, 120, 1, "s"), bool("hidden", "Only when I'm not looking", true)
}, SERVERSIDE)
add("World", "populate", "Fill the map", "Keeps NPCs roaming around you.", {
	choice("who", "Who", { "Combine", "Metrocops", "Zombies", "Antlions", "Rebels", "Everything" }),
	num("count", "How many", 12, 1, 50), num("delay", "New one every", 2, 0.5, 30, 0.5, "s"), num("range", "Within", 3000, 800, 10000, 100)
}, SERVERSIDE)
add("World", "war", "NPC war", "Changes who NPCs fight.", { choice("kind", "Sides", { "Everyone fights everyone", "Everyone protects me" }) }, SERVERSIDE)
add("World", "freeze", "Freeze NPCs", "Everyone stops thinking.", {}, SERVERSIDE)
add("World", "gravity", "Gravity", "Normal is 600.", { num("amount", "Amount", 150, 0, 2400, 25) }, SERVERSIDE)
add("World", "time", "Time speed", "Slow motion or fast forward.", { num("speed", "Speed", 0.3, 0.1, 4, 0.05, "x") }, SERVERSIDE)
add("World", "killall", "Kill all NPCs", "Drops everyone on the map.", {}, ACTION)
add("World", "burnall", "Burn all NPCs", "Sets everyone on fire.", {}, ACTION)
add("World", "dustall", "Dissolve all NPCs", "Turns everyone to dust.", {}, ACTION)
add("World", "cleanup", "Reset the map", "Puts the map back how it started and removes your stuff.", {}, ACTION)

add("Fun", "chaos", "Chaos mode", "A random event every few seconds.", { num("every", "Every", 15, 5, 120, 1, "s") }, SERVERSIDE)
add("Fun", "propgun", "Prop gun", "Shoots props out of whatever you're holding.", {
	choice("prop", "Prop", { "Melon", "Explosive barrel", "Toilet", "Couch", "Sawblade", "Bathtub", "Random" }),
	num("speed", "Speed", 2500, 200, 8000, 100), num("rate", "Per second", 6, 1, 20)
}, SERVERSIDE)
add("Fun", "npcgun", "NPC gun", "Shoots live NPCs.", {
	choice("npc", "NPC", { "Headcrab", "Manhack", "Crow", "Zombie", "Rollermine", "Rebel" }), num("speed", "Speed", 1200, 200, 4000, 100)
}, SERVERSIDE)
add("Fun", "storm", "Prop storm", "Every prop near you flies in circles around you.", { num("range", "Range", 1000, 300, 3000, 100), num("radius", "Circle size", 250, 100, 800, 25) }, SERVERSIDE)
add("Fun", "punt", "Super punt", "The gravity gun launches stuff to space.", { num("force", "Force", 8, 2, 50, 1, "x") }, SERVERSIDE)
add("Fun", "hole", "Black hole", "Sucks everything in where you're aiming, then explodes.", { num("time", "Lasts", 5, 1, 15, 1, "s"), num("range", "Range", 1500, 300, 5000, 100) }, ACTION)
add("Fun", "nuke", "Explode target", "Blows up where you're aiming.", { num("radius", "Size", 400, 100, 2000, 50) }, ACTION)
add("Fun", "resize", "Resize target", "Makes what you're aiming at bigger or smaller.", { num("scale", "Size", 3, 0.2, 8, 0.1, "x") }, ACTION)
add("Fun", "launchall", "Launch everything", "Throws every NPC and prop into the air.", { num("power", "Power", 900, 200, 4000, 100) }, ACTION)
add("Fun", "yeet", "Yeet yourself", "Straight up.", { num("power", "Power", 2000, 500, 6000, 100) }, ACTION)
