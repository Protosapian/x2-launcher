class_name Data

const GUNS := {
	bat = {name = "Baseball Bat", slot = 1, price = 0, kind = "melee", dmg = 55, rpm = 105, mag = 0, auto = true, hip = 0, ads = 0, kick = 0, climb = 0, reload = 0, fov = 1.0, snd = "swing"},
	pistol = {name = "USC-45", slot = 2, price = 400, kind = "pistol", dmg = 28, rpm = 420, mag = 15, auto = false, hip = 1.1, ads = 0.15, kick = 1.0, climb = 0.9, reload = 1.6, fov = 0.95, snd = "pistol", sup = true, back = 0.035},
	m1911 = {name = "Model 11 .45", slot = 2, price = 650, kind = "pistol", dmg = 40, rpm = 340, mag = 8, auto = false, hip = 1.1, ads = 0.12, kick = 1.4, climb = 1.3, reload = 1.5, fov = 0.95, snd = "pistol45", sup = true, back = 0.04},
	ruger = {name = "Mark .22", slot = 2, price = 300, kind = "pistol", dmg = 18, rpm = 520, mag = 10, auto = false, hip = 0.7, ads = 0.05, kick = 0.4, climb = 0.35, reload = 1.4, fov = 0.95, snd = "p22", sup = true, back = 0.022},
	revolver = {name = "Viper .357", slot = 2, price = 900, kind = "pistol", dmg = 72, rpm = 170, mag = 6, auto = false, hip = 1.4, ads = 0.1, kick = 2.2, climb = 2.6, reload = 2.2, fov = 0.95, snd = "revolver", noshell = true},
	smg = {eye = 0.17, name = "KS5", slot = 3, price = 1400, kind = "rifle", dmg = 21, rpm = 820, mag = 30, auto = true, hip = 1.9, ads = 0.45, kick = 0.6, climb = 0.5, reload = 2.0, fov = 0.93, snd = "smg", sup = true, rail = true},
	mp7 = {name = "PD-7", slot = 3, price = 1700, kind = "rifle", dmg = 18, rpm = 950, mag = 40, auto = true, hip = 1.7, ads = 0.4, kick = 0.45, climb = 0.4, reload = 1.8, fov = 0.93, snd = "pdw", sup = true, rail = true},
	vector = {name = "Vex .45", slot = 3, price = 2100, kind = "rifle", dmg = 23, rpm = 1150, mag = 33, auto = true, hip = 1.9, ads = 0.4, kick = 0.4, climb = 0.32, reload = 1.8, fov = 0.93, snd = "smg45", sup = true, rail = true},
	ar = {name = "CR4A1", slot = 4, price = 2600, kind = "rifle", dmg = 34, rpm = 760, mag = 30, auto = true, hip = 1.8, ads = 0.22, kick = 0.8, climb = 0.65, reload = 2.1, fov = 0.92, snd = "ar", sup = true, rail = true, back = 0.05},
	ak = {eye = 0.3, name = "AK-47", slot = 4, price = 2300, kind = "rifle", dmg = 42, rpm = 600, mag = 30, auto = true, hip = 2.2, ads = 0.35, kick = 1.15, climb = 1.0, reload = 2.4, fov = 0.92, snd = "ak", sup = true, rail = true, back = 0.06},
	scar = {name = "SKR Heavy", slot = 4, price = 3400, kind = "rifle", dmg = 52, rpm = 560, mag = 20, auto = true, hip = 2.0, ads = 0.16, kick = 1.25, climb = 1.05, reload = 2.3, fov = 0.92, snd = "scar", sup = true, rail = true, back = 0.05},
	shotgun = {eye = 0.24, name = "M590 Pump", slot = 5, price = 1300, kind = "rifle", dmg = 15, rpm = 80, mag = 8, auto = false, pellets = 9, hip = 3.0, ads = 2.0, kick = 3.2, climb = 3.2, reload = 3.0, fov = 0.95, snd = "shotgun", shell = "shell12", cycle = 0.62, back = 0.085, pump = true},
	stubby = {eye = 0.24, name = "Stubby 12", slot = 5, price = 1100, kind = "rifle", dmg = 16, rpm = 85, mag = 5, auto = false, pellets = 10, hip = 5.0, ads = 4.2, kick = 4.0, climb = 4.2, reload = 2.3, fov = 0.95, snd = "shotgun", shell = "shell12", cycle = 0.58, back = 0.08, pump = true},
	autosg = {eye = 0.2, name = "M4 Tactical", slot = 5, price = 2800, kind = "rifle", dmg = 13, rpm = 210, mag = 8, auto = false, pellets = 9, hip = 3.4, ads = 2.4, kick = 2.7, climb = 2.8, reload = 2.8, fov = 0.95, snd = "shotgun_b", shell = "shell12", rail = true, back = 0.075},
	lever = {eye = 0.26, name = "Frontier 94", slot = 6, price = 1500, kind = "rifle", dmg = 78, rpm = 75, mag = 7, auto = false, hip = 2.2, ads = 0.06, kick = 2.2, climb = 2.2, reload = 2.6, fov = 0.9, snd = "lever", cycle = 0.62},
	hunting = {name = "Ridge .308", slot = 6, price = 2400, kind = "rifle", dmg = 115, rpm = 50, mag = 4, auto = false, hip = 4.0, ads = 0.0, kick = 2.8, climb = 3.0, reload = 2.7, fov = 0.28, snd = "hunting", cycle = 0.8, scope = true, bolt = true, back = 0.07},
	sniper = {name = "Arctic .338", slot = 6, price = 5200, kind = "rifle", dmg = 180, rpm = 44, mag = 5, auto = false, hip = 4.5, ads = 0.0, kick = 3.4, climb = 3.6, reload = 2.9, fov = 0.2, snd = "sniper", cycle = 0.85, scope = true, bolt = true, back = 0.08, sup = true},
	minigun = {name = "Minigun", slot = 7, price = 15000, kind = "heavy", dmg = 24, rpm = 2400, mag = 400, auto = true, hip = 2.4, ads = 1.6, kick = 0.35, climb = 0.16, reload = 3.6, fov = 0.88, snd = "minigun", spin = 0.7},
	rpg = {name = "Rocket Launcher", slot = 7, price = 9000, kind = "rpg", dmg = 220, rpm = 40, mag = 1, auto = false, hip = 1.0, ads = 0.1, kick = 3.0, climb = 2.4, reload = 2.6, fov = 0.45, scope = true, snd = "rpg", noshell = true, rocket = true},
	grabber = {name = "Grabber", slot = 8, price = 0, kind = "rifle", dmg = 0, rpm = 60, mag = 0, auto = true, hip = 0, ads = 0, kick = 0, climb = 0, reload = 0, fov = 1.0, snd = "grab", tool = true},
}
const GUN_ORDER := ["bat", "pistol", "m1911", "ruger", "revolver", "smg", "mp7", "vector", "ar", "ak", "scar", "shotgun", "stubby", "autosg", "lever", "hunting", "sniper", "minigun", "rpg", "grabber"]
const OPTICS := ["", "reddot", "holo", "x2"]
const OPTIC_NAMES := {"": "Iron sights", "reddot": "Red dot sight", "holo": "Holographic sight", "x2": "2x sight"}

const CARS := {
	sedan = {name = "Sedan", mass = 1350, power = 7200, top = 52, hp = 100, wheel = 0.335},
	taxi = {name = "Taxi", mass = 1400, power = 7200, top = 52, hp = 100, wheel = 0.335, paint = Color(0.85, 0.52, 0.02)},
	police = {name = "Police Cruiser", mass = 1500, power = 10500, top = 66, hp = 140, wheel = 0.335, paint = Color(0.015, 0.016, 0.02)},
	sports = {name = "Sports Car", mass = 1250, power = 14500, top = 88, hp = 80, wheel = 0.34},
	suv = {name = "SUV", mass = 1900, power = 11000, top = 54, hp = 130, wheel = 0.39},
	pickup = {name = "Pickup Truck", mass = 2000, power = 12000, top = 54, hp = 140, wheel = 0.42},
	van = {name = "Van", mass = 2100, power = 10000, top = 45, hp = 130, wheel = 0.37},
	bus = {name = "City Bus", mass = 7500, power = 32000, top = 32, hp = 260, wheel = 0.5, paint = Color(0.1, 0.24, 0.5)},
}
const PAINTS := [Color(0.42, 0.015, 0.015), Color(0.02, 0.05, 0.2), Color(0.58, 0.6, 0.62), Color(0.72, 0.73, 0.74), Color(0.012, 0.013, 0.015), Color(0.13, 0.14, 0.15), Color(0.03, 0.12, 0.07), Color(0.3, 0.2, 0.1), Color(0.05, 0.2, 0.32), Color(0.55, 0.18, 0.02)]

const CIVS := ["m01", "m02", "m03", "m04", "m05", "m06", "m07", "m08", "m09", "m10", "m11", "m12", "f01", "f02", "f03", "f04", "f05", "f06", "f07", "f08"]
const PEOPLE := {
	civ = {name = "Random Civilian", skins = CIVS, role = "civ", hp = 100},
	m06 = {name = "Businessman", skins = ["m06"], role = "civ", hp = 100},
	f03 = {name = "Office Worker", skins = ["f03"], role = "civ", hp = 100},
	m07 = {name = "Mechanic", skins = ["m07"], role = "civ", hp = 100},
	f02 = {name = "Jogger", skins = ["f02"], role = "civ", hp = 100},
	dancer = {name = "Dancer", skins = CIVS, role = "dance", hp = 100},
	cop = {name = "Police Officer", skins = ["cop1", "cop2"], role = "cop", hp = 130, guns = ["pistol", "pistol", "pistol", "shotgun"]},
	swat = {name = "SWAT", skins = ["swat"], role = "cop", hp = 200, guns = ["ar", "smg", "mp7", "autosg"]},
	gang = {name = "Gangster", skins = ["gang1", "gang2"], role = "gang", hp = 110, guns = ["pistol", "smg", "m1911", "stubby", "vector"]},
	gang_ak = {name = "Gangster (AK)", skins = ["gang1", "gang2"], role = "gang", hp = 130, guns = ["ak"]},
	gang_sg = {name = "Gangster (Shotgun)", skins = ["gang1", "gang2"], role = "gang", hp = 130, guns = ["shotgun"]},
	guard = {name = "Bodyguard", skins = ["guard"], role = "guard", hp = 260, guns = ["smg", "pistol"]},
}

const PROPS := {
	crate = {name = "Wooden Crate", mass = 40, snd = "wood", hp = 60}, barrel = {name = "Explosive Barrel", mass = 35, snd = "metal", hp = 25, boom = true},
	bluebarrel = {name = "Barrel", mass = 30, snd = "metal"}, gascan = {name = "Gas Can", mass = 8, snd = "metal", hp = 10, boom = true, small = true},
	cone = {name = "Traffic Cone", mass = 3, snd = "impact"}, barrier = {name = "Concrete Barrier", mass = 900, snd = "impact"},
	dumpster = {name = "Dumpster", mass = 260, snd = "metal"}, bench = {name = "Bench", mass = 45, snd = "wood"}, table = {name = "Table", mass = 25, snd = "wood"},
	chair = {name = "Chair", mass = 7, snd = "wood"}, sofa = {name = "Sofa", mass = 50, snd = "impact"}, fridge = {name = "Fridge", mass = 80, snd = "metal"},
	container = {name = "Shipping Container", mass = 2800, snd = "metal"}, tire = {name = "Tire", mass = 10, snd = "impact"}, ball = {name = "Basketball", mass = 1, snd = "impact", bounce = 0.82},
	ramp = {name = "Ramp", mass = 700, snd = "wood"}, plank = {name = "Plank", mass = 14, snd = "wood"}, wall = {name = "Concrete Wall", mass = 1500, snd = "impact"},
	trampoline = {name = "Trampoline", mass = 120, snd = "metal", jump = 15.0}, trash = {name = "Trash Can", mass = 20, snd = "metal"}, hydrant = {name = "Fire Hydrant", mass = 90, snd = "metal"}, mailbox = {name = "Mailbox", mass = 60, snd = "metal"},
}
