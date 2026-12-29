using System.Text.RegularExpressions; using UndertaleModLib; using UndertaleModLib.Models; using UndertaleModLib.Decompiler; using UndertaleModLib.Compiler; using Underanalyzer.Decompiler;

string game = args[0], src = args[1], output = args[2];
UndertaleData data; using (var f = File.OpenRead(game)) data = UndertaleIO.Read(f);

var ids = Regex.Matches(File.ReadAllText(src + "/opts.h"), @"X\((\w+),").Select((m, i) => (m.Groups[1].Value, i)).ToDictionary(p => p.Value, p => p.i);
string[] story = "dummymonster fakefroggit napstablook torielboss papyrusboss undyneboss undynebattle2 undyne_ex maddummy gladdummy mkid_battle mettatonb_quiz mettatonb_second mettatonb_third mettatonex mettaton_neo sansb asgoreb asgore_finalintro spiderb asrielb asrielfinal ripoff_undyne ripoff_papyrus ripoff_sans ripoff_alphys ripoff_toriel ripoff_asgore lemonbread reaperbird snowdrakemom memoryhead endogeny battlebomb sosorry shyren".Split(' ');
string isStory = string.Join(" || ", story.Select(s => "us_o == obj_" + s));
var before = new GlobalDecompileContext(data);
string Text(UndertaleCode c) => new DecompileContext(before, c, data.ToolInfo.DecompilerSettings).DecompileToString();
string[] harmless = "obj_heart obj_questionasker obj_sansb_body obj_sorrybody obj_maintem obj_answernodule obj_anybt obj_bulletblocker obj_greenarmor obj_guidearrows obj_s_fakefightbt obj_purpleheart obj_swordtwinkle obj_vertplanegreen blt_hat".Split(' ');
int soul = data.GameObjects.IndexOf(data.GameObjects.ByName("obj_heart")), otherSoul = data.GameObjects.IndexOf(data.GameObjects.ByName("obj_fakeheart"));
var hurts = data.GameObjects.Where(o => !harmless.Contains(o.Name.Content) && (o.Events[(int)EventType.Collision].Any(e => e.EventSubtype == soul || e.EventSubtype == otherSoul)
    || o.Events.SelectMany(l => l).SelectMany(e => e.Actions).Any(a => a.CodeId != null && Regex.IsMatch(Text(a.CodeId), @"scr_damagestandard|global\.hp -= ")))).Append(data.GameObjects.ByName("obj_floweybullet_parent")).ToHashSet();
bool Covered(UndertaleGameObject o) { for (var p = o.ParentId; p != null; p = p.ParentId) if (hurts.Contains(p)) return true; return false; }
var bullets = hurts.Where(o => !Covered(o)).Select(o => o.Name.Content).ToList();
string bulletList = string.Join("\n", bullets.Select((b, i) => $"    us_p[{i}] = {b};")) + $"\n    var us_pn = {bullets.Count};";
string Gml(string name) => Regex.Replace(File.ReadAllText($"{src}/game/{name}.gml"), @"@(\w+)", m => m.Groups[1].Value == "story" ? isStory : m.Groups[1].Value == "bullets" ? bulletList : ids[m.Groups[1].Value].ToString());

var group = new CodeImportGroup(data, before) { ThrowOnNoOpFindReplace = true };
group.QueueAppend("gml_Object_obj_time_Create_0", Gml("create"));
group.QueueAppend("gml_Object_obj_time_Step_1", Gml("begin"));
group.QueueAppend("gml_Object_obj_time_Step_2", Gml("end"));
group.QueueAppend("gml_Object_obj_time_Draw_64", Gml("gui"));
group.QueuePrepend("gml_Script_scr_gameoverb", "if (global.us_god)\n{\n    global.hp = global.maxhp;\n    exit;\n}");
group.QueueAppend("gml_Script_scr_attackcalc", "if (global.us_onehit)\n{\n    damage = 99999;\n}");
group.QueueAppend("gml_Script_scr_mercystandard", "if (global.us_spareable)\n{\n    mercy = -1;\n}");
foreach (var bar in new[] { "obj_targetchoice", "obj_targetchoiceHITSEVERYONE" })
    group.QueueFindReplace($"gml_Object_{bar}_Step_0", "if (control_check_pressed(0))", "if (control_check_pressed(0) || (global.us_perfect && abs((x + (sprite_width / 2)) - (obj_target.x + (obj_target.sprite_width / 2))) <= 12))");
group.QueueFindReplace("gml_Object_obj_targetchoicefist_Step_0", "if (control_check_pressed(0) && punches < maxpunches)", "if ((control_check_pressed(0) || global.us_perfect) && punches < maxpunches)");
group.QueueFindReplace("gml_Object_obj_targetchoicefist_Step_0", "if (control_check_pressed(0))", "if (control_check_pressed(0) || (global.us_perfect && abs((x + (sprite_width / 2)) - (obj_target.x + (obj_target.sprite_width / 2))) <= 12))");
group.QueueFindReplace("gml_Object_obj_shoetargettest_Draw_0", "    hit = 1;\n", "    hit = 1;\n    if (global.us_perfect)\n    {\n        myscore = 440 * (num / 4);\n    }\n");
group.Import();

var hero = data.GameObjects.ByName("obj_mainchara");
var rooms = data.Rooms.Select((r, i) => (r, i)).Where(p => p.r.GameObjects.Any(o => o.ObjectDefinition == hero)).Select(p => p.i);
var speeds = data.Rooms.Where(r => r.Speed != 30).Select(r => r.Name.Content + "=" + r.Speed);
var context = new GlobalDecompileContext(data);
var fights = new SortedDictionary<int, List<string>>(); int at = 0;
foreach (var line in new DecompileContext(context, data.Code.ByName("gml_Script_scr_battlegroup"), data.ToolInfo.DecompilerSettings).DecompileToString().Split('\n')) {
    var c = Regex.Match(line, @"case (\d+):"); if (c.Success) at = int.Parse(c.Groups[1].Value);
    var m = Regex.Match(line, @"monsterinstance\[\d\] = instance_create\(.*, (\w+)\)"); if (m.Success) { if (!fights.ContainsKey(at)) fights[at] = new(); fights[at].Add(Regex.Replace(m.Groups[1].Value, "^obj_|boss$", "")); }
}
File.WriteAllText(src + "/loader/gen.h", "#pragma once\ninline const short ROOMS[] = { " + string.Join(", ", rooms) + " };\nstruct Fight { short id; const char* name; bool story; };\ninline const Fight FIGHTS[] = {\n"
    + string.Join("", fights.Select(p => $"    {{ {p.Key}, \"{string.Join(" + ", p.Value.Select(Name))}\", {(p.Value.Any(v => story.Any(s => Regex.Replace(s, "boss$", "") == v)) ? "true" : "false")} }},\n")) + "};\n");
using (var f = File.Create(output)) UndertaleIO.Write(f, data);
Console.WriteLine($"{bullets.Count} kinds of bullets, rooms not at 30: {string.Join(" ", speeds)}");

if (args.Length > 3) {
    Directory.CreateDirectory(args[3]);
    foreach (var c in data.Code) if (c.ParentEntry == null) File.WriteAllText($"{args[3]}/{c.Name.Content}.gml", new DecompileContext(context, c, data.ToolInfo.DecompilerSettings).DecompileToString());
}

static string Name(string s) => s switch {
    "movedoge" => "Doggo", "lesserdoge" => "Lesser Dog", "mandog" => "Dogamy", "womandog" => "Dogaressa", "greatdog" => "Greater Dog", "tembattle" => "Temmie", "bara01" => "Royal Guard 1", "bara02" => "Royal Guard 2",
    "bara03" => "RG 03", "bara04" => "RG 04", "spiderb" => "Muffet", "mettatonb_quiz" => "Mettaton quiz", "mettatonb_second" => "Mettaton news", "mettatonb_third" => "Mettaton musical", "mettatonex" => "Mettaton EX", "mettaton_neo" => "Mettaton NEO",
    "undynebattle2" => "Undyne at home", "undyne_ex" => "Undyne the Undying", "mkid_battle" => "Monster Kid", "sansb" => "Sans", "asgoreb" => "Asgore", "asgore_finalintro" => "Asgore intro", "asrielb" => "Asriel", "asrielfinal" => "Asriel final form",
    "moldsmalx" => "Moldbygg", "wizard" => "Madjick", "finalknight" => "Knight Knight", "finalfroggit" => "Final Froggit", "battlebomb" => "Bomb", "glydeb" => "Glyde", "dummymonster" => "Dummy", "fakefroggit" => "Tutorial Froggit", "snowdrakemom" => "Snowdrake's Mother", "sosorry" => "So Sorry",
    _ => string.Join(" ", s.Split('_').Select(w => char.ToUpper(w[0]) + w[1..])) };
