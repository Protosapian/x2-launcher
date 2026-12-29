using UnityEngine;
using UnityStandardAssets.Characters.FirstPerson;

namespace RavenSense
{
    public static class AntiAim
    {
        public static float FakeYaw, RealYaw;
        public static bool Active;
        static float jitT, manual;
        static bool jitFlip;
        static float jitRnd;
        static bool lw, rw, bw;

        public static void Tick()
        {
            bool l = S.ManL.On, r = S.ManR.On, b = S.ManB.On;
            if (l && !lw) { S.ManR.B.Toggled = S.ManB.B.Toggled = false; r = b = false; }
            else if (r && !rw) { S.ManL.B.Toggled = S.ManB.B.Toggled = false; l = b = false; }
            else if (b && !bw) { S.ManL.B.Toggled = S.ManR.B.Toggled = false; l = r = false; }
            lw = l; rw = r; bw = b;
            manual = l ? -90 : r ? 90 : b ? 180 : 0;

            bool was = Active;
            Active = Game.Alive && S.Aa.On && !Game.Me.IsSeated() && !Game.Me.IsOnLadder() && !Game.Me.fallenOver && !Game.Me.IsSwimming();
            if (was && !Active && Game.Me != null) Game.Me.transform.rotation = Quaternion.Euler(0, Game.Me.transform.eulerAngles.y, 0);
            if (!Active) return;

            RealYaw = Game.Ctl.fpCamera.transform.eulerAngles.y;
            float yaw = RealYaw;
            Info near = null;
            if (S.AaBase.V == 1 || S.AaFree.On)
            {
                float best = 1e9f;
                foreach (var e in Game.Enemies)
                {
                    float d = (e.A.Position() - Game.Me.Position()).sqrMagnitude;
                    if (d < best) { best = d; near = e; }
                }
                if (near != null && S.AaBase.V == 1)
                {
                    Vector3 d = near.A.Position() - Game.Me.Position();
                    yaw = Mathf.Atan2(d.x, d.z) * Mathf.Rad2Deg;
                }
            }
            bool man = l || r || b;
            if (man) yaw += manual;
            else if (S.AaFree.On && near != null && Free(near, out float side)) yaw += side;
            else
                switch (S.AaYaw.V)
                {
                    case 1: yaw += 180; break;
                    case 2: yaw = Time.time * S.AaSpin.V; break;
                    case 3: yaw = 0; break;
                    case 4: yaw += 90; break;
                }
            if (Time.time - jitT > S.AaJitMs.V / 1000) { jitT = Time.time; jitFlip = !jitFlip; jitRnd = Random.Range(-0.5f, 0.5f); }
            float j = S.AaJitAmt.V;
            yaw += S.AaYawOff.V + (S.AaJit.V == 1 ? (jitFlip ? j : 0) : S.AaJit.V == 2 ? (jitFlip ? j / 2 : -j / 2) : S.AaJit.V == 3 ? jitRnd * j : 0);
            if (S.OnShot.V && Time.time - Motion.LastShot < 0.18f) yaw = RealYaw;
            FakeYaw = yaw;
        }

        static bool Free(Info near, out float side)
        {
            Vector3 head = Game.Ctl.fpCamera.transform.position, to = near.A.CenterPosition(), right = Vector3.Cross(Vector3.up, to - head).normalized * 0.7f;
            bool l = Game.Clear(to, head - right, null), r = Game.Clear(to, head + right, null);
            side = l ? 90 : -90;
            return l != r;
        }

        public static void Apply(bool ik)
        {
            if (!Active || Game.Me == null) return;
            var t = Game.Me.transform;
            t.rotation = Quaternion.Euler(0, FakeYaw, S.AaRoll.V);
            if (!ik) return;
            float p = S.OnShot.V && Time.time - Motion.LastShot < 0.18f ? 0 : S.AaPitch.V == 1 ? 75 : S.AaPitch.V == 2 ? -75 : S.AaPitch.V == 4 ? jitRnd * 170 : 0;
            if (S.AaPitch.V == 0) p = Mathf.DeltaAngle(0, Game.Ctl.fpCamera.transform.eulerAngles.x);
            F.Ik(Game.Me).aimPoint = t.position + Quaternion.Euler(p, FakeYaw, 0) * Vector3.forward * 100;
        }
    }

    public static class Motion
    {
        public static float LastShot = -9;
        static float hop = 1, groundT, baseJump, baseGrav;
        public static Vector3 PeekAt;
        public static bool Peeking;
        static bool peekBack;
        static float peekT;
        static FirstPersonController jumpOwner;
        static bool speedTouched, stuck, slowed, froze, god;
        public static bool Jumped;

        public static void Tick()
        {
            if (!Game.Ready) { hop = 1; froze = god = false; return; }
            var me = Game.Me; var ctl = Game.Ctl; var fps = ctl.controller;
            bool ground = fps.OnGround();
            groundT = ground ? groundT + Time.deltaTime : 0;
            if (groundT > 0.25f) hop = 1;

            float m = (S.Speed.On ? S.SpeedPct.V / 100 : 1) * (S.Slow.On ? S.SlowPct.V / 100 : 1) * (S.Bhop.V ? hop : 1);
            if (m != 1 || speedTouched) { me.speedMultiplier = m; speedTouched = m != 1; }

            if (jumpOwner != fps) { jumpOwner = fps; baseJump = fps.m_JumpSpeed; baseGrav = F.Gravity(fps); }
            F.Gravity(fps) = S.LowGrav.V ? baseGrav * S.GravPct.V / 100 : baseGrav;
            ctl.allowFireWhileSprinting = S.FireAir.V;

            bool peek = S.Peek.On && Game.Alive && !me.IsSeated();
            if (peek && !Peeking) { PeekAt = me.Position(); peekT = Time.time; peekBack = false; }
            Peeking = peek;
            if (Peeking && LastShot > peekT) { peekBack = true; peekT = Time.time; }
            fps.m_JumpSpeed = S.JumpH.V ? baseJump * Mathf.Sqrt(S.JumpPct.V / 100) : baseJump;

            bool st = S.AirStuck.On && Game.Alive;
            if (st != stuck) { ctl.controllerMovementEnabled = !st; stuck = st; }

            if (S.NoFall.V && Game.Alive && !ground && me.balance < me.maxBalance) me.balance = me.maxBalance;
            if (S.God.V || god) { me.isInvulnerable = S.God.V; god = S.God.V; }

            bool kill = S.KillSlow.V && Time.unscaledTime - Hud.KillT < 0.5f, sl = (S.TimeS.On || kill) && !GameManager.IsPaused();
            float scale = S.TimeS.On ? S.TimePct.V / 100 : 0.25f;
            if (sl) { if (Mathf.Abs(Time.timeScale - scale) > 0.001f) GameManager.SetTimeScale(scale); }
            else if (slowed && !GameManager.IsPaused()) GameManager.SetTimeScale(1);
            if (!GameManager.IsPaused()) slowed = sl;

            bool fr = S.Freeze.On;
            if (fr) foreach (var e in Game.Enemies) { if (!e.A.isFrozen) e.A.Freeze(); }
            else if (froze) foreach (var a in ActorManager.instance.actors) if (a != null && a.isFrozen) a.Unfreeze();
            froze = fr;
        }

        public static void PeekBack(FirstPersonController c, ref float x, ref float y)
        {
            if (!Peeking || !peekBack || Game.Ctl == null || c != Game.Ctl.controller) return;
            Vector3 d = PeekAt - Game.Me.Position(); d.y = 0;
            if (d.magnitude < 0.35f) { peekBack = false; return; }
            Vector3 f = c.cameraParent.forward; f.y = 0; f = f.normalized; d = d.normalized;
            x = Vector3.Dot(d, Vector3.Cross(Vector3.up, f)); y = Vector3.Dot(d, f);
        }

        public static void Legs(Actor me)
        {
            if (S.Legs.V == 1)
            {
                me.animator.SetBool(Actor.ANIM_PAR_MOVING, false);
                me.animator.SetBool(Actor.ANIM_PAR_SPRINTING, false);
                return;
            }
            me.animator.SetFloat(Actor.ANIM_PAR_MOVEMENT_X, -me.animator.GetFloat(Actor.ANIM_PAR_MOVEMENT_X));
            me.animator.SetFloat(Actor.ANIM_PAR_MOVEMENT_Y, -me.animator.GetFloat(Actor.ANIM_PAR_MOVEMENT_Y));
        }

        public static bool Jump(FirstPersonController c, float x, float y, bool jump)
        {
            if (Game.Ctl == null || c != Game.Ctl.controller || !Game.Alive || Menu.Typing) return jump;
            bool ground = c.OnGround();
            if (S.Bhop.V && ground && SteelInput.GetButton(SteelInput.KeyBinds.Jump)) jump = true;
            if (S.Edge.On && ground && x * x + y * y > 0.1f)
            {
                Vector3 v = c.Velocity(); v.y = 0;
                Vector3 p = c.transform.position + Vector3.up * 0.3f + v * 0.06f;
                if (v.magnitude > 1 && !Physics.Raycast(p, Vector3.down, 1.1f, Game.Solid)) jump = true;
            }
            if (jump && ground && !Jumped)
            {
                Jumped = true;
                if (S.BhopGain.V > 0) hop = Mathf.Min(hop * (1 + S.BhopGain.V / 100), S.BhopMax.V / 100);
                Fx.JumpRing(Game.Me.Position());
            }
            if (!ground) Jumped = false;
            return jump;
        }

        public static bool FlyStep(FirstPersonController c)
        {
            if (!S.Fly.On || !Game.Alive || Game.Ctl == null || c != Game.Ctl.controller || Game.Me.IsSeated() || Game.Me.fallenOver) return false;
            Transform t = c.cameraParent;
            Vector3 d = t.forward * SteelInput.GetAxis(SteelInput.KeyBinds.Vertical) - t.right * SteelInput.GetAxis(SteelInput.KeyBinds.Horizontal);
            if (!Menu.Typing) d += Vector3.up * ((Input.GetKey(KeyCode.Space) ? 1 : 0) - (Input.GetKey(KeyCode.LeftControl) ? 1 : 0));
            c.ResetVelocity();
            d = Vector3.ClampMagnitude(d, 1) * S.FlySpd.V * Time.fixedDeltaTime;
            if (S.NoClip.V) { c.transform.position += d; Physics.SyncTransforms(); }
            else c.Move(d);
            return true;
        }
    }

    public static class View
    {
        const int FpLayer = 1 << FpsActorController.FIRST_PERSON_LAYER;
        public static bool Third;
        static float dist;
        static int mask;
        static bool fovOn, zoomOn, vmOn, postOff;
        static float vmBase;

        public static void Tick()
        {
            if (!Game.Ready) { Third = fovOn = zoomOn = vmOn = false; return; }
            var c = Game.Ctl; var me = Game.Me;
            bool free = Game.Alive && !me.IsSeated() && !me.fallenOver && !c.IsUsingOverrideCamera() && !c.inPhotoMode && !c.playingVictoryAnimation;
            bool want = S.Tp.On && free && !(S.TpAim.V && me.IsAiming());
            if (want)
            {
                if (!Third) { mask = c.tpCamera.cullingMask; dist = 0.4f; }
                if (!c.tpCamera.enabled) c.ThirdPersonCamera();
                c.tpCamera.cullingMask = mask & ~FpLayer;
                c.fpViewModelCamera.enabled = false;
                Third = true;
            }
            else if (Third)
            {
                Third = false;
                c.tpCamera.cullingMask = mask;
                c.fpViewModelCamera.enabled = true;
                if (Game.Alive && !me.fallenOver && !c.playingVictoryAnimation) c.FirstPersonCamera();
            }

            var fp = c.fpParent;
            float asp = (float)Screen.width / Screen.height;
            float Vert(float h) => 2 * Mathf.Rad2Deg * Mathf.Atan(Mathf.Tan(h * 0.5f * Mathf.Deg2Rad) / asp);
            if (!S.OvFov.V && fovOn || !S.OvZoom.V && zoomOn) c.SetupWeaponFov(me.activeWeapon);
            fovOn = S.OvFov.V; zoomOn = S.OvZoom.V;
            if (fovOn) F.NormalFov(fp) = Vert(S.Fov.V);
            if (zoomOn) F.ZoomFov(fp) = Vert(S.ZoomFov.V);
            if (S.OvVm.V)
            {
                if (!vmOn) { vmBase = c.fpViewModelCamera.fieldOfView; vmOn = true; }
                c.fpViewModelCamera.fieldOfView = S.VmFov.V;
            }
            else if (vmOn) { c.fpViewModelCamera.fieldOfView = vmBase; vmOn = false; }

            var w = Game.Gun;
            if (S.NoScope.V && w != null && w.configuration.scopeAimObject != null && w.configuration.scopeAimObject.activeSelf) w.configuration.scopeAimObject.SetActive(false);
            var pp = PostProcessingManager.instance;
            if (pp != null && S.NoPost.V != postOff) { postOff = S.NoPost.V; pp.globalVolume.enabled = pp.aoVolume.enabled = !postOff; }
        }

        public static void Place(Camera cam)
        {
            if (!Third || cam != Game.Ctl.tpCamera) return;
            Transform eye = Game.Ctl.fpCamera.transform;
            dist = Mathf.MoveTowards(dist, S.TpDist.V / 10, Time.unscaledDeltaTime * 14);
            Vector3 back = -eye.forward * dist + eye.right * (S.TpSide.V / 10) + eye.up * 0.15f;
            if (Physics.SphereCast(eye.position, 0.18f, back.normalized, out var hit, back.magnitude, Game.Solid)) back = back.normalized * hit.distance;
            cam.transform.SetPositionAndRotation(eye.position + back, eye.rotation);
            cam.fieldOfView = Game.Ctl.fpCamera.fieldOfView;
        }
    }
}
