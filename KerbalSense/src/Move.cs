using UnityEngine;

namespace KerbalSense
{
    public static class Move
    {
        public const string Lock = "KerbalSenseFly";
        public static bool Flying;
        static Vector3d given;
        static bool wasSpace;

        static Vessel V => FlightGlobals.ActiveVessel;
        public static void Forget() => given = Vector3d.zero;

        public static void Tick()
        {
            bool on = S.Fly.On && FlightGlobals.ready && V && !V.packed;
            if (on == Flying) return;
            Flying = on;
            given = Vector3d.zero;
            if (on) InputLockManager.SetControlLock(ControlTypes.PITCH | ControlTypes.ROLL | ControlTypes.YAW | ControlTypes.THROTTLE | ControlTypes.LINEAR | ControlTypes.STAGING | ControlTypes.GROUP_STAGE | ControlTypes.WHEEL_STEER | ControlTypes.WHEEL_THROTTLE | ControlTypes.EVA_INPUT, Lock);
            else InputLockManager.RemoveControlLock(Lock);
        }

        public static void Reset()
        {
            if (Flying) InputLockManager.RemoveControlLock(Lock);
            Flying = false;
            given = Vector3d.zero;
        }

        static Vector3d Wish()
        {
            if (Plugin.Quiet) return Vector3d.zero;
            var c = FlightCamera.fetch.mainCamera.transform;
            Vector3 d = Vector3.zero, up = V.upAxis;
            float K(KeyCode k) => Input.GetKey(k) ? 1 : 0;
            d += c.forward * (K(KeyCode.W) - K(KeyCode.S)) + c.right * (K(KeyCode.D) - K(KeyCode.A)) + up * (K(KeyCode.Space) - K(KeyCode.LeftControl));
            return (Vector3d)d.normalized * S.FlyV.V * (Input.GetKey(KeyCode.Tab) ? S.FlyF.V : 1);
        }

        // Speed over the ground, worked out from the physics body so it can't lag a frame behind.
        static Vector3d Ground()
        {
            Vector3d v = (Vector3d)V.rootPart.rb.velocity + Krakensbane.GetFrameVelocity();
            return V.mainBody.inverseRotation ? v : v - V.mainBody.getRFrmVel(V.CoMD);
        }

        public static void Fixed()
        {
            if (!FlightGlobals.ready || !V || V.packed || !V.rootPart || !V.rootPart.rb) { given = Vector3d.zero; return; }
            if (Flying)
            {
                bool space = !V.mainBody.inverseRotation;
                if (space != wasSpace) given = Vector3d.zero;
                wasSpace = space;
                var wish = Wish();
                if (space) { V.ChangeWorldVelocity(wish - given); given = wish; }
                else V.ChangeWorldVelocity(wish - Ground());
                if (S.FlyTurn.V)
                    foreach (var p in V.parts) if (p.rb) p.rb.angularVelocity = Vector3.zero;
                Calm();
                return;
            }
            if (S.Stop.On) { V.ChangeWorldVelocity(-Ground()); Calm(); }
            else if (S.Hover.On)
            {
                Vector3d up = V.upAxis;
                V.ChangeWorldVelocity(up * (S.HoverV.V - Vector3d.Dot(Ground(), up)));
                Calm();
            }
            if (S.Boost.On)
            {
                V.ChangeWorldVelocity((Vector3d)V.ReferenceTransform.up * S.BoostV.V * 9.81 * Time.fixedDeltaTime);
                Calm();
            }
        }

        static void Calm() { V.IgnoreGForces(5); V.IgnoreSpeed(5); }

        public static void Match(Vessel t)
        {
            if (!V || V.packed) { Hud.Log("Stop fast forward first"); return; }
            if (t == V) { Hud.Log("That's the ship you fly"); return; }
            if (t.mainBody != V.mainBody) { Hud.Log("It's at another planet"); return; }
            V.ChangeWorldVelocity(t.orbit.GetVel() - V.orbit.GetVel());
            Calm();
            Hud.Log("Same speed as " + t.GetDisplayName());
        }
    }
}
