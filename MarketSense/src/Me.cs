using UnityEngine;

namespace MarketSense
{
    public static class Me
    {
        static FirstPersonController body;
        static float walk, sprint, jump, fov;
        static bool fovOn;

        public static void Reset() { body = null; fovOn = false; }

        public static void Tick()
        {
            var f = Game.Me.FirstPersonController;
            if (!f) return;
            if (body != f) { body = f; walk = f.MoveSpeed; sprint = f.SprintSpeed; jump = f.JumpHeight; }
            float k = S.Run.On ? S.RunV.V / 100 : 1;
            f.MoveSpeed = walk * k; f.SprintSpeed = sprint * k;
            f.JumpHeight = S.Jump.On ? S.JumpV.V : jump;
            if (S.Fly.On && f.MovementInteraction && !Menu.Open)
                f._verticalVelocity = In.Key(KeyCode.Space) ? S.FlyV.V : In.Key(KeyCode.LeftControl) ? -S.FlyV.V : Mathf.Abs(f.m_Gravity) * Time.deltaTime;

            var c = Game.Me.CameraSettings;
            bool on = S.Fov.On || S.Zoom.On;
            if (!c || !on && !fovOn) return;
            if (on && !fovOn) fov = Game.Cam.fieldOfView;
            c.SetFOV(S.Zoom.On ? S.ZoomV.V : S.Fov.On ? S.FovV.V : fov);
            fovOn = on;
        }
    }
}
