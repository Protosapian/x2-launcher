class_name Guns
const D := {
	"m4": {
		"name": "M4A1", "big": 1.13, "cal": "5.56x45", "kind": "rifle", "mag": 30, "modes": ["AUTO", "SEMI"], "rpm": 800., "v": 890., "k": .00115, "zero": [100, 200, 300, 400],
		"rear": Vector3(0, .1097, .045), "front": Vector3(.0001, .1059, -.30), "eye": .135, "muzzle": Vector3(0, .0581, -.455), "eject": Vector3(.022, .058, -.06), "bore": .058,
		"kick": Vector2(1.05, .5), "back": .034, "rise": 2.3, "weight": 1., "len": .62,
		"cycle": {"bolt": .062}, "lock": {"bolt": .062}, "speed": 1.45, "hold_open": 5.5,
		"ev": {"reload": [[1.35, "mag_out"], [2.2, "mag_tug"], [4.75, "mag_in"], [4.8, "@mag"]], "reload_empty": [[1.35, "mag_out"], [2.2, "mag_tug"], [4.75, "mag_in"], [4.8, "@mag"], [5.55, "bolt_fwd"], [5.55, "@chamber"]], "charge": [[.5, "bolt_back"], [.55, "@eject"], [.8, "bolt_fwd"], [.8, "@chamber"]], "draw": [[.05, "draw"]], "check": [[.9, "mag_tug"], [4., "mag_in"]]}},
	"akm": {
		"name": "AKM", "big": 1.13, "cal": "7.62x39", "kind": "rifle", "mag": 30, "modes": ["AUTO", "SEMI"], "rpm": 600., "v": 715., "k": .0011, "zero": [100, 200, 300, 400],
		"rear": Vector3(0, .0574, -.135), "front": Vector3(-.0002, .0462, -.493), "eye": .315, "muzzle": Vector3(0, .0048, -.53), "eject": Vector3(.022, .03, -.07), "bore": .005,
		"kick": Vector2(1.55, .8), "back": .046, "rise": 3.4, "weight": 1.12, "len": .7,
		"cycle": {"bolt": .115}, "lock": {}, "speed": 1.45,
		"ev": {"reload": [[1.15, "mag_out"], [2.1, "mag_tug"], [4.35, "mag_in"], [4.4, "@mag"]], "reload_empty": [[1.1, "mag_out"], [2., "mag_tug"], [3.9, "mag_in"], [3.95, "@mag"], [4.5, "bolt_back"], [5.1, "bolt_fwd"], [5.1, "@chamber"]], "charge": [[1.1, "bolt_back"], [1.3, "@eject"], [1.75, "bolt_fwd"], [1.75, "@chamber"]], "draw": [[.05, "draw"]], "check": [[.9, "mag_tug"], [3.6, "mag_in"]]}},
	"glock": {
		"name": "Glock 17", "big": 1.15, "cal": "9x19", "kind": "pistol", "mag": 17, "modes": ["SEMI"], "rpm": 480., "v": 370., "k": .0024, "zero": [25, 50, 100],
		"rear": Vector3(0, .0436, .073), "front": Vector3(0, .0433, -.088), "eye": .355, "muzzle": Vector3(0, .0198, -.104), "eject": Vector3(.014, .034, -.01), "bore": .02,
		"kick": Vector2(1.9, .7), "back": .03, "rise": 11., "weight": .55, "len": .45,
		"cycle": {"slide": .044}, "lock": {"slide": .044}, "speed": .72,
		"ev": {"reload": [[.28, "mag_out"], [1.12, "mag_in"], [1.14, "@mag"]], "reload_empty": [[.28, "mag_out"], [1.1, "mag_in"], [1.12, "@mag"], [1.36, "slide_fwd"], [1.36, "@chamber"]]}},
	"m870": {
		"name": "Remington 870", "big": 1.12, "cal": "12ga 00 buck", "kind": "rifle", "mag": 7, "modes": ["PUMP"], "rpm": 300., "v": 400., "k": .006, "pellets": 9, "cone": .85, "zero": [25, 50],
		"rear": Vector3(0, .0988, -.072), "front": Vector3(0, .0872, -.705), "eye": .21, "muzzle": Vector3(0, .0644, -.717), "eject": Vector3(.024, .058, -.12), "bore": .064,
		"kick": Vector2(6., 1.6), "back": .085, "rise": 8.5, "weight": 1.15, "len": .86,
		"cycle": {}, "lock": {}, "speed": 1.15, "single": true, "shell": ["shell12", .0, 9.],
		"ev": {"pump": [[.12, "pump_back"], [.2, "@eject"], [.29, "pump_fwd"], [.32, "@chamber"]], "reload_start": [[1.02, "shell_in"], [1.05, "@shell"]], "reload_loop": [[.62, "shell_in"], [.65, "@shell"]], "reload_end": [[.58, "pump_back"], [.72, "pump_fwd"], [.72, "@chamber"]]}},
	"fal": {
		"name": "FN FAL", "big": 1.12, "cal": "7.62x51", "kind": "rifle", "mag": 20, "modes": ["SEMI", "AUTO"], "rpm": 650., "v": 840., "k": .0008, "zero": [100, 200, 300, 400],
		"rear": Vector3(0, .0914, .041), "front": Vector3(0, .0901, -.57), "eye": .105, "muzzle": Vector3(0, .04, -.862), "eject": Vector3(-.022, .045, -.15), "bore": .04,
		"kick": Vector2(2., .8), "back": .05, "rise": 3.8, "weight": 1.2, "len": .86,
		"cycle": {"bolt": .075}, "lock": {"bolt": .075}, "speed": .8, "hold_open": 1.95,
		"ev": {"draw": [[.05, "draw"]], "reload": [[.62, "mag_out"], [1.4, "mag_in"], [1.42, "@mag"]], "reload_empty": [[.62, "mag_out"], [1.4, "mag_in"], [1.42, "@mag"], [1.95, "bolt_back"], [2.2, "bolt_fwd"], [2.2, "@chamber"]], "charge": [[.28, "bolt_back"], [.35, "@eject"], [.68, "bolt_fwd"], [.68, "@chamber"]]}},
	"ump": {
		"name": "UMP45", "big": 1.12, "cal": ".45 ACP", "kind": "rifle", "mag": 25, "modes": ["AUTO", "SEMI"], "rpm": 600., "v": 285., "k": .0022, "zero": [50, 100],
		"rear": Vector3(0, .0912, .0), "front": Vector3(0, .0909, -.315), "eye": .19, "muzzle": Vector3(0, .04, -.37), "eject": Vector3(.022, .045, -.13), "bore": .045,
		"kick": Vector2(.85, .5), "back": .03, "rise": 1.9, "weight": .85, "len": .5,
		"cycle": {"bolt2": .06}, "lock": {}, "speed": .75,
		"ev": {"draw": [[.05, "draw"]], "reload": [[.48, "mag_out"], [1.05, "mag_in"], [1.07, "@mag"]], "reload_empty": [[.48, "mag_out"], [1.12, "mag_in"], [1.14, "@mag"], [1.7, "bolt_back"], [1.98, "bolt_fwd"], [1.98, "@chamber"]], "charge": [[.3, "bolt_back"], [.38, "@eject"], [.58, "bolt_fwd"], [.58, "@chamber"]]}},
	"mosin": {
		"name": "Mosin 91/30", "big": 1.12, "cal": "7.62x54R", "kind": "rifle", "mag": 5, "modes": ["BOLT"], "rpm": 300., "v": 860., "k": .0008, "zero": [100, 200, 300, 400, 500],
		"rear": Vector3(0, .0215, -.36), "front": Vector3(0, .0207, -.803), "eye": .33, "muzzle": Vector3(0, -.0092, -.824), "eject": Vector3(.018, .005, -.22), "bore": -.0092,
		"kick": Vector2(4., 1.1), "back": .066, "rise": 5.8, "weight": 1.12, "len": .84,
		"cycle": {}, "lock": {}, "speed": .95, "single": true, "shell": ["round", .3, .8],
		"ev": {"draw": [[.05, "draw"]], "bolt": [[.3, "bolt_up"], [.4, "bolt_back"], [.49, "@eject"], [.76, "bolt_fwd"], [.82, "@chamber"], [.88, "bolt_down"]], "reload_start": [[.3, "bolt_up"], [.4, "bolt_back"], [.49, "@eject"]], "reload_loop": [[.7, "round_in"], [.76, "@shell"]], "reload_end": [[.11, "bolt_fwd"], [.17, "@chamber"], [.23, "bolt_down"]]}},
	"m1911": {
		"name": "Colt M1911", "big": 1.15, "cal": ".45 ACP", "kind": "pistol", "mag": 7, "modes": ["SEMI"], "rpm": 420., "v": 255., "k": .0022, "zero": [25, 50],
		"rear": Vector3(0, .0448, .05), "front": Vector3(0, .0432, -.112), "eye": .345, "muzzle": Vector3(0, .0246, -.119), "eject": Vector3(.014, .036, -.02), "bore": .0246,
		"kick": Vector2(2.4, .8), "back": .034, "rise": 12.5, "weight": .62, "len": .45,
		"cycle": {"slide": .045}, "lock": {"slide": .045}, "speed": .7,
		"ev": {"reload": [[.28, "mag_out"], [1.12, "mag_in"], [1.14, "@mag"]], "reload_empty": [[.28, "mag_out"], [1.1, "mag_in"], [1.12, "@mag"], [1.36, "slide_fwd"], [1.36, "@chamber"]]}},
	"awm": {
		"name": "AWM", "big": 1.1, "cal": ".338 Lapua", "kind": "rifle", "mag": 5, "modes": ["BOLT"], "rpm": 300., "v": 915., "k": .0005, "zero": [100, 200, 300, 400, 500, 600],
		"rear": Vector3(0, .0982, 0), "front": Vector3(0, .0982, -1), "eye": .085, "scope": {"at": Vector3(0, .0982, -.0045), "r": .0153, "zoom": [5., 10.]}, "muzzle": Vector3(0, .02, -.97), "eject": Vector3(.022, .02, -.17), "bore": .02,
		"kick": Vector2(6., 1.5), "back": .085, "rise": 8., "weight": 1.35, "len": .97,
		"cycle": {}, "lock": {}, "speed": .85,
		"ev": {"draw": [[.05, "draw"]], "bolt": [[.42, "bolt_up"], [.52, "bolt_back"], [.6, "@eject"], [.98, "bolt_fwd"], [1.05, "@chamber"], [1.12, "bolt_down"]], "reload": [[.48, "mag_out"], [1.22, "mag_in"], [1.25, "@mag"]]}},
}
const ORDER := ["m4", "akm", "fal", "ump", "m870", "mosin", "awm", "glock", "m1911"]
