using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace EscapistsSense
{
    public static class Law
    {
        static readonly List<Character> folk = new List<Character>();
        static float next;

        public static void Reset() { folk.Clear(); S.Folk.Clear(); next = 0; }

        public static bool Frozen(Character c) => S.Frz.On && c && !(c is Player) && S.FrzW.Has(Game.Kind(c));

        public static void Tick()
        {
            if (S.Stars.On && S.NoLock.On && SolitaryManager.GetInstance().IsLockdownActive()) SolitaryManager.GetInstance().SetLockdownActive_Quest(false);
            if (!Menu.Open || Time.unscaledTime < next) return;
            next = Time.unscaledTime + 1;
            folk.Clear(); S.Folk.Clear();
            foreach (var c in Character.GetAllCharacters().Where(c => c && c != Game.Me && (S.Who.V == 4 ? Keys(c).Any() : Game.Kind(c) == S.Who.V || S.Who.V == 3 && c is Player)).OrderBy(Game.Name))
            {
                folk.Add(c);
                S.Folk.Add(Game.Name(c) + (c.GetIsKnockedOut() ? " (out)" : ""));
            }
        }

        public static IEnumerable<Item> Keys(Character c) => Game.Carried(c).Where(i => Game.KeyOf(i) != KeyFunctionality.KeyColour.None);

        public static void Act()
        {
            var to = S.To.V == 1 ? folk.Where(c => c).ToList() : folk.Skip(S.FolkL.Sel).Take(1).Where(c => c).ToList();
            if (to.Count == 0) { S.Log("Pick somebody first"); return; }
            var me = Game.Me;
            foreach (var c in to)
                switch (S.ActC.V)
                {
                    case 0: Body.Go(c.transform.position, c.CurrentFloor); return;
                    case 1:
                        if (c is Player) { S.Log("Friends can't be moved"); continue; }
                        c.RequestStopInteraction();
                        c.Teleport(me.transform.position, me.CurrentFloor);
                        break;
                    case 2: if (!(c is Player)) c.DamageSelf(c, 1000); break;
                    case 3: if (c.m_bIsBound) c.EscapeBindings(); else c.RegainConsciousness(); break;
                    case 4: foreach (var k in Keys(c).ToList()) Stuff.Give(k.ItemDataID, 1); break;
                    case 5: if (c.m_CharacterOpinions) c.m_CharacterOpinions.SetOpinionOf(me, 100); break;
                    case 6: if (c.m_CharacterOpinions) c.m_CharacterOpinions.SetOpinionOf(me, 0); break;
                }
            S.Log(S.ActC.Text + ": " + (to.Count == 1 ? Game.Name(to[0]) : to.Count + " people"));
        }

        public static void Free()
        {
            var s = SolitaryManager.GetInstance();
            if (!s.IsWantedForSolitary(Game.Me)) { S.Log("You aren't wanted for solitary"); return; }
            s.SetWantedForSolitary(Game.Me, false);
            S.Log("You're free");
        }
    }
}
