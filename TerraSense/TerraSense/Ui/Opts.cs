using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using Microsoft.Xna.Framework.Input;

namespace TerraSense
{
    public enum BindMode { AlwaysOn, Hold, Toggle, HoldOff }

    public class Bind
    {
        public Keys Key;
        public BindMode Mode = BindMode.Hold;
        public bool Toggled;
        public bool Active;
        public string Name;

        public void Tick()
        {
            if (Mode == BindMode.AlwaysOn) { Active = true; return; }
            if (Key == Keys.None) { Active = false; return; }
            if (In.KeyDown(Key)) Toggled = !Toggled;
            Active = Mode == BindMode.Toggle ? Toggled : In.Key(Key) == (Mode == BindMode.Hold);
        }
    }

    public abstract class Opt
    {
        public string Label, Id;
        public Func<bool> Show;
        public virtual string Save() => null;
        public virtual void Load(string s) { }
        public virtual void Reset() { }
        public bool Visible => Show == null || Show();
    }

    public class Check : Opt
    {
        public bool V, Def;
        public Bind B;
        public List<Col> Cols = new List<Col>();
        public bool On => V && (B == null || B.Active);

        public Check Key(BindMode mode = BindMode.Hold, Keys key = Keys.None)
        {
            B = new Bind { Mode = mode, Key = key, Name = Label };
            Opts.Binds.Add(this);
            defMode = mode; defKey = key;
            return this;
        }
        BindMode defMode; Keys defKey;

        public Check Tint(out Col c, string hex, string name = "color")
        {
            c = new Col(hex) { Id = Id + "." + name, Label = Label };
            Cols.Add(c);
            Opts.All.Add(c);
            return this;
        }

        public Check When(Func<bool> f) { Show = f; return this; }
        public override string Save() => (V ? "1" : "0") + (B == null ? "" : "," + (int)B.Key + "," + (int)B.Mode);
        public override void Load(string s)
        {
            var p = s.Split(',');
            V = p[0] == "1";
            if (B == null || p.Length < 3) return;
            B.Key = (Keys)int.Parse(p[1]);
            B.Mode = (BindMode)int.Parse(p[2]);
            B.Toggled = false;
        }
        public override void Reset() { V = Def; if (B != null) { B.Key = defKey; B.Mode = defMode; B.Toggled = false; } }
    }

    public class Slider : Opt
    {
        public float V, Def, Min, Max, Step;
        public string Suffix;
        public Dictionary<float, string> Names = new Dictionary<float, string>();
        public Slider Named(float v, string n) { Names[v] = n; return this; }
        public Slider When(Func<bool> f) { Show = f; return this; }
        public string Text => Names.TryGetValue(V, out var n) ? n : V.ToString(Step < 0.1f ? "0.00" : Step < 1 ? "0.0" : "0", CultureInfo.InvariantCulture) + Suffix;
        public void Set(float v) => V = Mathf.Clamp(Mathf.Round(v / Step) * Step, Min, Max);
        public override string Save() => V.ToString("R", CultureInfo.InvariantCulture);
        public override void Load(string s) => Set(float.Parse(s, CultureInfo.InvariantCulture));
        public override void Reset() => V = Def;
    }

    public class Combo : Opt
    {
        public int V, Def;
        public string[] Items;
        public bool Multi;
        public bool Has(int i) => (V & (1 << i)) != 0;
        public Combo When(Func<bool> f) { Show = f; return this; }
        public string Text => !Multi ? Items[V] : V == 0 ? "-" : string.Join(", ", Items.Where((x, i) => Has(i)));
        public override string Save() => V.ToString();
        public override void Load(string s) => V = Multi ? int.Parse(s) : Mathf.Clamp(int.Parse(s), 0, Items.Length - 1);
        public override void Reset() => V = Def;
    }

    public class Col : Opt
    {
        public float H, S, Br, A;
        readonly string def;
        Cf cached;
        public Col(string hex) { def = hex; Load(hex); }
        public Cf C => cached;
        public Cf WithA(float a) => new Cf(cached.r, cached.g, cached.b, cached.a * a);
        public void Update() { cached = Cf.HSVToRGB(H, S, Br); cached.a = A; }
        public override string Save() { C32 c = cached; return $"{c.r:X2}{c.g:X2}{c.b:X2}{c.a:X2}"; }
        public override void Load(string s)
        {
            byte p(int i) => byte.Parse(s.Substring(i * 2, 2), NumberStyles.HexNumber);
            Cf c = new C32(p(0), p(1), p(2), p(3));
            Cf.RGBToHSV(c, out H, out S, out Br);
            A = c.a;
            Update();
        }
        public override void Reset() => Load(def);
    }

    public class Str : Opt { public string V = ""; public override string Save() => V; public override void Load(string s) => V = s; public override void Reset() => V = ""; }
    public class Button : Opt { public Action Click; public Button When(Func<bool> f) { Show = f; return this; } }
    public class TextBox : Opt { public string V = ""; }
    public class ListBox : Opt { public Func<IList<string>> Items; public int Sel, Rows = 8; public float Scroll; }
    public class Note : Opt { public Note When(Func<bool> f) { Show = f; return this; } }

    public class Grid : Opt
    {
        public Func<IList<int>> Items;
        public Func<int, (Microsoft.Xna.Framework.Graphics.Texture2D, Microsoft.Xna.Framework.Rectangle)?> Icon;
        public Func<int, string[]> Tip;
        public Action<int, bool> Pick;
        public int Rows = 8;
        public float Scroll;
    }

    public class Group
    {
        public string Name;
        public int Col;
        public float Frac;
        public Tab Tab;
        public float Scroll;
        public List<Opt> Items = new List<Opt>();

        T Add<T>(T o, string label) where T : Opt
        {
            o.Label = label;
            o.Id = $"{Tab.Name}.{Name}.{label}".Replace(' ', '_').ToLowerInvariant();
            Items.Add(o);
            Opts.All.Add(o);
            return o;
        }

        public Check Check(string l, bool def = false) => Add(new Check { V = def, Def = def }, l);
        public Slider Slider(string l, float def, float min, float max, string suffix = "", float step = 1) => Add(new Slider { V = def, Def = def, Min = min, Max = max, Suffix = suffix, Step = step }, l);
        public Combo Combo(string l, int def, params string[] items) => Add(new Combo { V = def, Def = def, Items = items }, l);
        public Combo Multi(string l, int def, params string[] items) => Add(new Combo { V = def, Def = def, Items = items, Multi = true }, l);
        public Button Button(string l, Action a) => Add(new Button { Click = a }, l);
        public TextBox Text(string l) => Add(new TextBox(), l);
        public ListBox List(string l, int rows, Func<IList<string>> items) => Add(new ListBox { Items = items, Rows = rows }, l);
        public Grid Grid(string l, int rows, Func<IList<int>> items) => Add(new Grid { Items = items, Rows = rows }, l);
        public Note Note(string l) => Add(new Note(), l);
    }

    public class Tab
    {
        public string Name;
        public int Icon;
        public float Split = 0.5f;
        public List<Group> Groups = new List<Group>();
        public Group Group(string name, int col, float frac)
        {
            var g = new Group { Name = name, Col = col, Frac = frac, Tab = this };
            Groups.Add(g);
            return g;
        }
    }

    public static class Opts
    {
        public static readonly List<Opt> All = new List<Opt>();
        public static readonly List<Check> Binds = new List<Check>();
        public static readonly List<Tab> Tabs = new List<Tab>();
        public static string Dir = ".";

        public static Tab Tab(string name, int icon) { var t = new Tab { Name = name, Icon = icon }; Tabs.Add(t); return t; }

        public static Str Hidden(string id) { var s = new Str { Id = id, Label = id }; All.Add(s); return s; }

        public static string Export() => string.Join("\n", All.Where(o => o.Save() != null).Select(o => o.Id + "=" + o.Save()));

        public static void Import(string text)
        {
            var map = All.Where(o => o.Save() != null).ToDictionary(o => o.Id);
            foreach (var line in text.Split('\n'))
            {
                int i = line.IndexOf('=');
                if (i < 0 || !map.TryGetValue(line.Substring(0, i), out var o)) continue;
                try { o.Load(line.Substring(i + 1).Trim()); }
                catch (Exception e) when (e is FormatException || e is OverflowException || e is ArgumentException) { o.Reset(); }
            }
        }

        public static string[] Files() => Directory.GetFiles(Dir, "*.cfg").Select(Path.GetFileNameWithoutExtension).OrderBy(x => x).ToArray();
        public static string PathOf(string n) => Path.Combine(Dir, string.Concat(n.Split(Path.GetInvalidFileNameChars())) + ".cfg");
        public static void SaveFile(string n) => File.WriteAllText(PathOf(n), Export());
        public static void DeleteFile(string n) => File.Delete(PathOf(n));
        public static bool LoadFile(string n)
        {
            if (!File.Exists(PathOf(n))) return false;
            ResetAll();
            Import(File.ReadAllText(PathOf(n)));
            return true;
        }
        public static void ResetAll() { foreach (var o in All) o.Reset(); }
    }
}
