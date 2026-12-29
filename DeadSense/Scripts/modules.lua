local BONES = { "Head", "Neck", "Chest", "Closest" }
local KEYS = { "Right mouse", "Left mouse", "Side button", "Alt", "Always" }
local COLORS = { "White", "Red", "Green", "Blue", "Purple", "Yellow" }

local function slider(id, name, value, min, max, step, unit, help)
    return { id = id, name = name, kind = "slider", value = value, min = min, max = max, step = step, unit = unit or "", help = help }
end
local function choice(id, name, options, value, help)
    return { id = id, name = name, kind = "choice", options = options, value = value or 1, help = help }
end
local function check(id, name, value, help)
    return { id = id, name = name, kind = "check", value = value, help = help }
end
local function module(id, name, help, settings, on)
    settings[#settings + 1] = { id = "bind", name = "Key", kind = "key", value = "None", help = "Click, then press a key to turn " .. name .. " on and off with it. Escape clears it." }
    local made = { id = id, name = name, help = help, settings = settings, on = on or false, open = false, get = {} }
    for _, setting in ipairs(settings) do made.get[setting.id] = setting end
    return made
end

local list = {
    module("aimbot", "Aimbot", "Pulls your aim onto enemies while you hold the aim key.", {
        choice("key", "Aim key", KEYS, 1, "Hold this to aim."),
        slider("fov", "FOV", 150, 20, 600, 5, "px", "How close to your crosshair an enemy has to be."),
        slider("smooth", "Smoothing", 4, 1, 20, 1, "", "Higher is slower and looks more natural. 1 snaps."),
        choice("bone", "Aim at", BONES, 1, "Which part of the body to aim at."),
        choice("first", "Pick", { "Near crosshair", "Nearest to you", "Lowest health" }, 1, "Who it goes for first."),
        check("visible", "Only if visible", true, "Ignores enemies behind walls.")
    }),
    module("silent", "Silent Aim", "Your shots hit the enemy nearest your crosshair. Your camera doesn't move.", {
        slider("fov", "FOV", 120, 20, 600, 5, "px", "How close to your crosshair an enemy has to be."),
        choice("bone", "Hit", BONES, 1, "Which part of the body gets hit."),
        check("visible", "Only if visible", true, "Off means you can hit through walls.")
    }),
    module("trigger", "Triggerbot", "Shoots by itself when you're on an enemy.", {
        slider("delay", "Delay", 80, 0, 500, 10, "ms", "Wait this long before shooting."),
        slider("size", "Size", 14, 4, 60, 1, "px", "How close to the body counts as being on it.")
    }),
    module("recoil", "No Recoil", "Stops the gun kicking your view up.", { check("shake", "No camera shake", true, "Also removes the screen shake.") }),
    module("rapid", "Rapid Fire", "Hold left mouse to spray any gun.", {
        slider("rate", "Shots per second", 15, 2, 40, 1, "", "How fast the gun fires.")
    }),
    module("ammo", "Infinite Ammo", "Refills your mag after every shot.", {}),
    module("esp", "Enemy ESP", "Shows enemies through walls.", {
        choice("color", "Visible", { "White", "Red", "Green", "Blue", "Purple", "Yellow", "Rainbow" }, 1, "Color when you can see them."),
        choice("hidden", "Behind walls", { "White", "Red", "Green", "Blue", "Purple", "Yellow", "Rainbow" }, 2, "Color when they're behind something."),
        check("kinds", "Color by type", false, "Zombies green, humans red, animals orange."),
        check("box", "Box", true, "A box around each enemy."),
        choice("style", "Box style", { "Full", "Corners", "Filled" }, 1, "Shape of the box."),
        check("outline", "Box outline", false, "Black edge so it's easier to see. Costs a bit of FPS."),
        slider("thick", "Line thickness", 1, 1, 4, 1, "px", "Box and skeleton lines."),
        check("skeleton", "Skeleton", true, "Draws the bones."),
        choice("bonecolor", "Skeleton color", { "White", "Red", "Green", "Blue", "Purple", "Yellow", "Rainbow", "Same as box" }, 8, "Color of the bones."),
        slider("bones", "Skeleton range", 25, 5, 100, 5, "m", "Skeletons cost the most FPS."),
        check("dot", "Head dot", false, "A dot on the head."),
        check("health", "Health", true, "Shows how much health is left."),
        choice("hpstyle", "Health style", { "Side bar", "Bottom bar", "Bar and number", "Number" }, 1, "How health looks."),
        check("name", "Name", true, "Name above the box."),
        choice("namecolor", "Name color", { "White", "Red", "Green", "Blue", "Purple", "Yellow", "Rainbow", "Same as box" }, 1, "Color of the name."),
        check("distance", "Distance", true, "Metres under the box."),
        slider("text", "Text size", 9, 6, 18, 1, "", "Size of all the ESP text."),
        check("snap", "Snaplines", false, "A line to each enemy."),
        choice("snapfrom", "Lines from", { "Bottom", "Middle", "Top" }, 1, "Where snaplines start."),
        slider("alpha", "Opacity", 95, 20, 100, 5, "%", "How see-through it is."),
        check("fade", "Fade far ones", false, "Far enemies look fainter."),
        check("seen", "Only visible ones", false, "Hides enemies behind walls."),
        check("auto", "Auto FPS saver", true, "Drops skeletons by itself when your FPS gets low."),
        slider("range", "Range", 120, 20, 400, 10, "m", "Lower this if your FPS drops."),
        slider("max", "Max enemies", 12, 1, 40, 1, "", "Lower this if your FPS drops.")
    }),
    module("arrows", "Off-screen Arrows", "Points at enemies you can't see on screen.", {
        choice("color", "Color", { "White", "Red", "Green", "Blue", "Purple", "Yellow", "Rainbow" }, 2, "Arrow color."),
        slider("range", "Range", 40, 5, 200, 5, "m", "How close they have to be."),
        slider("radius", "Distance out", 200, 60, 450, 10, "px", "How far from the middle."),
        slider("size", "Size", 12, 6, 30, 1, "px", "Arrow size.")
    }),
    module("horde", "Horde Boost", "Makes big hordes run faster.", {
        check("bodies", "Remove bodies", true, "Dead zombies vanish. Loot them first!"),
        slider("after", "Remove after", 15, 2, 120, 1, "s", "How long bodies stay."),
        check("simple", "Simple far zombies", true, "Far zombies look choppier but cost way less."),
        slider("far", "Far means", 15, 5, 60, 5, "m", "Closer than this stays normal.")
    }, true),
    module("nofall", "No Fall", "No fall damage and no stuck landing animation.", {}),
    module("targets", "Targets", "What ESP and all the aim stuff goes for.", {
        check("zombie", "Zombies", true, "Zombies of every kind."),
        check("human", "Humans", true, "Bandits and other armed people."),
        check("animal", "Animals", true, "Wolves and other animals.")
    }, true),
    module("radar", "Radar", "Little map of enemies around you. Up is where you're looking.", {
        slider("size", "Size", 150, 100, 300, 10, "px", "How big the radar is."),
        slider("range", "Range", 60, 20, 200, 10, "m", "How far it sees.")
    }),
    module("circle", "FOV Circle", "Shows how far Aimbot or Silent Aim reaches.", { choice("color", "Color", { "White", "Red", "Green", "Blue", "Purple", "Yellow", "Rainbow" }, 1, "Circle color.") }),
    module("crosshair", "Crosshair", "Your own crosshair in the middle of the screen.", {
        slider("size", "Size", 6, 1, 20, 1, "px", "Length of each line."),
        slider("gap", "Gap", 3, 0, 15, 1, "px", "Space in the middle."),
        check("dot", "Dot", false, "A dot in the middle."),
        check("spin", "Spin", false, "It spins."),
        choice("color", "Color", { "White", "Red", "Green", "Blue", "Purple", "Yellow", "Rainbow" }, 3, "Crosshair color.")
    }),
    module("marker", "Hitmarker", "An X when you hit something.", {}),
    module("log", "Hit Log", "Says what you hit and for how much.", {}),
    module("numbers", "Damage Numbers", "Damage pops off whatever you hit.", {}),
    module("streak", "Kill Streaks", "DOUBLE KILL and all that.", { slider("time", "Keep going within", 6, 2, 20, 1, "s", "How long you have to get the next kill.") }),
    module("tracers", "Bullet Tracers", "A line where each shot went.", {
        slider("time", "Stays for", 1.5, 0.5, 5, 0.5, "s", "How long the line stays."),
        choice("color", "Color", COLORS, 5, "Tracer color.")
    }),
    module("bhop", "Bhop", "Hold space to keep hopping and build up speed.", {
        slider("gain", "Speed per hop", 12, 0, 50, 1, "%", "How much faster each hop makes you."),
        slider("max", "Max speed", 1400, 600, 3000, 50, "", "Sprinting is 650."),
        check("strafe", "Auto strafe", true, "Turns your speed to where you're looking in the air.")
    }),
    module("fly", "Fly", "WASD to fly where you look. Space goes up, left control goes down.", {
        slider("speed", "Speed", 1500, 200, 8000, 100, "", "Sprinting is 650."),
        check("noclip", "Go through walls", false, "Come out of the wall before turning this off.")
    }),
    module("speed", "Speed", "Run faster.", { slider("value", "Speed", 1300, 400, 5000, 100, "", "Sprinting is 650.") }),
    module("jump", "Super Jump", "Jump way higher.", { slider("value", "Height", 1200, 500, 4000, 100, "", "How hard you jump.") }),
    module("blink", "Blink", "Teleports you forward once. Put it on a key.", { slider("distance", "Distance", 15, 3, 60, 1, "m", "Walls stop you.") }),
    module("mark", "Save Spot", "Remembers where you're standing. Put it on a key.", {}),
    module("recall", "Go To Spot", "Teleports you to your saved spot. Put it on a key.", {}),
    module("cratetp", "Crate Teleport", "Teleports you to the nearest crate Loot ESP shows.", {}),
    module("spin", "Spinbot", "Spins your body. Your camera stays still. Third person only.", {
        choice("mode", "Mode", { "Spin", "Jitter", "Backwards" }, 1, "How your body moves."),
        slider("speed", "Speed", 900, 90, 3600, 90, "", "Degrees per second.")
    }),
    module("god", "God Mode", "You can't take damage.", {}),
    module("ghost", "Ghost", "Tries to make enemies not notice you.", {}),
    module("onetap", "One Tap", "Enemies near you die in one hit.", {}),
    module("aura", "Kill Aura", "Hits everything close to you by itself. Hold a gun.", {
        slider("range", "Range", 10, 2, 60, 1, "m", "How far it reaches."),
        slider("rate", "Hits per second", 6, 1, 20, 1, "", "How fast it hits."),
        check("visible", "Only if visible", true, "Off means it hits through walls.")
    }),
    module("magnet", "Magnet", "Pulls nearby enemies in front of you.", {
        slider("range", "Range", 40, 5, 150, 5, "m", "How far it grabs from."),
        slider("hold", "Hold at", 5, 2, 20, 1, "m", "How far in front of you they go.")
    }),
    module("freeze", "Freeze", "Stops or slows enemies.", { slider("speed", "Their speed", 0, 0, 90, 5, "%", "0 stops them. Turn it off and on after changing this.") }),
    module("resize", "Enemy Size", "Giant or tiny enemies.", { slider("scale", "Size", 2, 0.2, 5, 0.1, "x", "1 is normal.") }),
    module("vehicle", "Car God", "Cars near you never break or run out of fuel.", {}),
    module("chain", "Chain Lightning", "Hitting one enemy zaps the ones next to it.", {
        slider("count", "Jumps", 4, 1, 15, 1, "", "How many extra enemies get hit."),
        slider("range", "Range", 8, 2, 30, 1, "m", "How far it can jump.")
    }),
    module("boost", "Damage Boost", "Every hit counts more than once.", { slider("times", "Damage", 3, 2, 15, 1, "x", "How many times each hit counts.") }),
    module("steal", "Life Steal", "Hitting things heals you.", { slider("amount", "Heal per hit", 3, 1, 25, 1, "", "Health you get back.") }),
    module("hands", "Fast Hands", "Reload and swap guns faster.", { slider("speed", "Speed", 3, 1.5, 8, 0.5, "x", "1 is normal.") }),
    module("field", "Force Field", "Shoves away anything that gets close.", {
        slider("range", "Range", 4, 2, 15, 1, "m", "How big it is."),
        slider("power", "Power", 900, 200, 4000, 100, "", "How hard it shoves.")
    }),
    module("slam", "Ground Slam", "Landing sends enemies flying.", {
        slider("range", "Range", 8, 2, 25, 1, "m", "How big the hit is."),
        check("hurt", "Hurts them", true, "Needs a gun in your hands.")
    }),
    module("yeet", "Yeet", "Launches everything in front of you. Put it on a key.", {
        slider("range", "Range", 15, 3, 60, 1, "m", "How far it reaches."),
        slider("power", "Power", 2500, 500, 8000, 250, "", "How far they fly.")
    }),
    module("heal", "Auto Heal", "Your health fills back up.", {
        slider("rate", "Health per second", 10, 1, 100, 1, "", "How fast you heal."),
        check("cure", "Cure everything", true, "Stops bleeding, broken bones, sickness and infection.")
    }),
    module("float", "Float", "Enemies float around like they're in space.", { slider("gravity", "Their gravity", 5, 0, 60, 5, "%", "Turn it off and on after changing this.") }),
    module("rave", "Zombie Rave", "Nearby enemies spin.", {}),
    module("hopping", "Hopping Zombies", "Enemies keep jumping.", { slider("height", "Height", 500, 200, 2000, 100, "", "How high they jump.") }),
    module("war", "Zombie War", "Tries to make zombies attack each other.", {}),
    module("target", "Target Info", "Shows who you're aiming at and their health.", {
        slider("fov", "FOV", 200, 30, 600, 10, "px", "How close to your crosshair they have to be."),
        choice("color", "Color", { "White", "Red", "Green", "Blue", "Purple", "Yellow", "Rainbow" }, 2, "Marker color.")
    }),
    module("items", "Item ESP", "Guns and gear lying around.", { slider("range", "Range", 80, 10, 300, 10, "m", "How far it shows.") }),
    module("traps", "Landmine ESP", "Shows landmines so you don't step on one.", { slider("range", "Range", 60, 10, 300, 10, "m", "How far it shows.") }),
    module("cars", "Car ESP", "Shows cars.", { slider("range", "Range", 200, 20, 400, 20, "m", "How far it shows.") }),
    module("burst", "Kill Effect", "A burst where enemies die.", { choice("color", "Color", { "White", "Red", "Green", "Blue", "Purple", "Yellow", "Rainbow" }, 7, "Burst color.") }),
    module("wings", "Wings", "Flapping wings. Third person only.", {
        choice("color", "Color", { "White", "Red", "Green", "Blue", "Purple", "Yellow", "Rainbow" }, 7, "Wing color."),
        slider("size", "Size", 100, 50, 250, 10, "%", "How big they are."),
        slider("speed", "Flap speed", 5, 1, 15, 1, "", "How fast they flap.")
    }),
    module("orbit", "Orbs", "Glowing balls circle around you.", {
        choice("color", "Color", { "White", "Red", "Green", "Blue", "Purple", "Yellow", "Rainbow" }, 7, "Orb color."),
        slider("count", "How many", 5, 1, 12, 1, "", "Number of orbs."),
        slider("speed", "Speed", 2, 0.5, 8, 0.5, "", "How fast they circle.")
    }),
    module("after", "Afterimage", "Leaves ghosts of you behind when you move.", { choice("color", "Color", { "White", "Red", "Green", "Blue", "Purple", "Yellow", "Rainbow" }, 7, "Ghost color.") }),
    module("airjump", "Air Jump", "Jump again in the air, as many times as you want.", { slider("power", "Power", 600, 300, 2000, 50, "", "How high each jump goes.") }),
    module("gravity", "Gravity", "Changes your gravity.", { slider("value", "Gravity", 35, 5, 300, 5, "%", "100 is normal.") }),
    module("climb", "Wall Climb", "Hold W and space against a wall to go up it.", { slider("speed", "Speed", 400, 200, 1500, 50, "", "How fast you climb.") }),
    module("dash", "Dash", "A quick burst forward. Put it on a key.", { slider("power", "Power", 2500, 800, 8000, 100, "", "How far you go.") }),
    module("step", "Step", "Walk straight up ledges and steep hills.", { slider("height", "Height", 120, 50, 400, 10, "", "How tall of a ledge.") }),
    module("carfly", "Car Fly", "Fly any car. W and S, space up, left control down.", { slider("speed", "Speed", 3000, 500, 10000, 250, "", "How fast it goes.") }),
    module("info", "Info", "Numbers in the bottom left.", {
        check("speed", "Speed", true, "How fast you're going."),
        check("coords", "Coordinates", true, "Where you are."),
        check("around", "Enemies near", true, "How many are close."),
        check("kills", "Kills", true, "Your total kills."),
        check("clock", "Real time", false, "The actual time, so you know it's 3am.")
    }),
    module("keys", "Keystrokes", "Shows the keys you press.", { choice("color", "Color", { "White", "Red", "Green", "Blue", "Purple", "Yellow", "Rainbow" }, 1, "Color of pressed keys.") }),
    module("panic", "Turn Everything Off", "Turns off every cheat. Put it on a key.", {}),
    module("needs", "No Needs", "Stamina, hunger and thirst stay full, radiation stays at 0.", {}),
    module("fov", "FOV Changer", "Makes your view wider or tighter.", {
        slider("value", "FOV", 110, 60, 150, 1, "", "Goes back to normal while you aim down sights.")
    }),
    module("loot", "Loot ESP", "Shows crates you haven't looted.", {
        check("military", "Military", true, "Military and high tier crates."),
        check("guns", "Guns and ammo", true, "Gun cases, lockers and ammo boxes."),
        check("medical", "Medical", false, "Medical crates."),
        check("locked", "Safes and keycards", true, "Safes, locked lockers and keycard cases."),
        check("rest", "Everything else", false, "Cupboards, bins, food and the rest."),
        slider("range", "Range", 80, 10, 400, 10, "m", "How far it shows."),
        slider("max", "Max shown", 12, 1, 25, 1, "", "Nearest ones first.")
    }),
    module("import", "Import Model", "Become a model from the models folder. Read the README in there.", {
        choice("file", "Model", { "robot" }, 1, "Every .obj in the models folder."),
        slider("scale", "Size", 1, 0.2, 4, 0.1, "x", "1 is your height."),
        slider("turn", "Turn", 0, 0, 345, 15, "", "If it faces the wrong way."),
        check("waddle", "Waddle", true, "Rocks side to side when you walk.")
    }),
    module("chams", "Self Chams", "Paints your whole body one color. Third person only.", {
        choice("color", "Color", { "White", "Red", "Green", "Blue", "Purple", "Yellow", "Rainbow" }, 7, "Body color."),
        check("edge", "Dark edge", true, "A dark line around the outside."),
        slider("thick", "Thickness", 100, 50, 200, 10, "%", "Make it fatter or skinnier.")
    }),
    module("echams", "Enemy Chams", "Paints enemies one color, even through walls.", {
        choice("color", "Visible", { "White", "Red", "Green", "Blue", "Purple", "Yellow", "Rainbow" }, 3, "Color when you can see them."),
        choice("hidden", "Behind walls", { "White", "Red", "Green", "Blue", "Purple", "Yellow", "Rainbow" }, 2, "Color when they're behind something."),
        check("edge", "Dark edge", true, "A dark line around the outside."),
        slider("range", "Range", 60, 10, 200, 10, "m", "Lower this if your FPS drops.")
    }),
    module("hat", "Hat", "Third person only.", {
        choice("style", "Style", { "China hat", "Halo" }, 1, "Which one you wear."),
        choice("color", "Color", { "White", "Red", "Green", "Blue", "Purple", "Yellow", "Rainbow" }, 7, "Hat color."),
        slider("size", "Size", 35, 15, 90, 5, "", "How wide it is.")
    }),
    module("rings", "Jump Rings", "A ring spreads out every time you land.", {
        choice("color", "Color", { "White", "Red", "Green", "Blue", "Purple", "Yellow", "Rainbow" }, 7, "Ring color.")
    }),
    module("model", "Model Changer", "Turns you into something else. Third person only.", {
        choice("what", "Become", { "Zombie", "Human", "Animal", "Prop" }, 1, "Copies the nearest one. Turn it off and on to pick again.")
    }),
    module("size", "Your Size", "Giant you or tiny you.", { slider("scale", "Size", 0.5, 0.2, 4, 0.1, "x", "1 is normal.") }),
    module("trail", "Trail", "Leaves a line behind you.", {
        slider("time", "Stays for", 2, 0.5, 6, 0.5, "s", "How long it stays."),
        choice("color", "Color", { "White", "Red", "Green", "Blue", "Purple", "Yellow", "Rainbow" }, 7, "Trail color.")
    }),
    module("slow", "Slow Motion", "Slows the whole world down.", {
        slider("value", "World speed", 40, 5, 100, 5, "%", "100 is normal."),
        check("me", "Only them", true, "You keep moving at normal speed.")
    }),
    module("clock", "Time of Day", "Locks the time.", { slider("hour", "Hour", 12, 0, 23, 1, ":00", "12 is noon, 0 is midnight.") }),
    module("fps", "FPS Boost", "Turns off pretty stuff so the game runs faster.", {
        check("grass", "No grass", true, "Hides grass, bushes and flowers."),
        check("trees", "No trees", false, "Hides trees. You can still bump into them."),
        check("flat", "Flat textures", true, "Trees, ground and everything turn into plain colors."),
        check("shadows", "No shadows", true, "One of the biggest ones for your CPU."),
        check("light", "Simple lighting", true, "No fancy bounce light or reflections."),
        check("sky", "No clouds or fog", true, "Clear view all the way."),
        check("effects", "No blur or bloom", true, "No motion blur, bloom or depth of field."),
        check("clutter", "No clutter", true, "Hides papers, trash and other small junk on the floor."),
        slider("view", "Draw distance", 60, 20, 100, 10, "%", "Lower means far stuff disappears sooner.")
    }),
    module("tint", "World Color", "Colors the whole world.", {
        choice("color", "Color", COLORS, 5, "White means no color."),
        slider("strength", "Strength", 40, 0, 100, 5, "%", "How strong the color is."),
        slider("bright", "Brightness", 0, -4, 5, 0.5, "", "Above 0 lets you see at night."),
        slider("color2", "Saturation", 100, 0, 250, 10, "%", "0 is black and white.")
    }),
    module("hud", "HUD", "Logo and list of what's on, top left.", { check("list", "Module list", true, "Shows what's turned on."), check("fps", "FPS", true, "Shows your FPS.") }, true),
    module("menu", "Menu", "How this menu looks.", {
        choice("theme", "Theme", { "Black", "White" }, 1, "Menu color."),
        choice("accent", "Accent", { "White", "Red", "Green", "Blue", "Purple", "Yellow", "Rainbow" }, 1, "Color of the bar next to cheats that are on. White matches the theme."),
        slider("opacity", "Opacity", 100, 40, 100, 5, "%", "How see-through the menu is.")
    }, true)
}

local GROUPS = {
    { name = "Aim", open = true, "aimbot", "silent", "trigger", "targets", "circle", "crosshair", "target" },
    { name = "Combat", "recoil", "rapid", "ammo", "hands", "onetap", "boost", "chain", "aura", "steal", "heal", "field", "slam", "yeet" },
    { name = "Visuals", "esp", "arrows", "echams", "loot", "items", "cars", "traps", "radar", "tracers", "marker", "numbers", "log", "streak", "burst" },
    { name = "You", "chams", "import", "model", "size", "hat", "wings", "orbit", "after", "trail", "rings", "spin", "god", "needs", "ghost" },
    { name = "Movement", "fly", "bhop", "speed", "jump", "airjump", "nofall", "gravity", "climb", "step", "dash", "blink", "mark", "recall", "cratetp", "carfly" },
    { name = "Enemies", "magnet", "freeze", "resize", "float", "rave", "hopping", "war" },
    { name = "World", "fps", "horde", "tint", "clock", "slow", "fov", "vehicle" },
    { name = "Menu", "hud", "info", "keys", "menu", "panic" }
}
local byId = {}
for _, made in ipairs(list) do byId[made.id] = made end
local sorted = { groups = GROUPS }
for _, group in ipairs(GROUPS) do
    for i, id in ipairs(group) do
        group[i] = assert(byId[id], id)
        sorted[#sorted + 1] = byId[id]
    end
end
assert(#sorted == #list, "a module has no group")
return sorted
