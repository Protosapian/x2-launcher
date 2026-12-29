using Microsoft.Xna.Framework;

namespace TerraSense
{
    public static class Icons
    {
        public const int Count = 12, Size = 64;

        static float Seg(V2 p, float ax, float ay, float bx, float by)
        {
            var a = new V2(ax, ay); var d = new V2(bx, by) - a; var q = p - a;
            return (q - d * Mathf.Clamp01(V2.Dot(q, d) / V2.Dot(d, d))).magnitude;
        }
        static float Ring(V2 p, float x, float y, float r) => Mathf.Abs((p - new V2(x, y)).magnitude - r);
        static float Dot(V2 p, float x, float y, float r) => (p - new V2(x, y)).magnitude - r;
        static float Box(V2 p, float x, float y, float w, float h, float r = 0)
        {
            float qx = Mathf.Abs(p.x - x) - w + r, qy = Mathf.Abs(p.y - y) - h + r;
            return new V2(Mathf.Max(qx, 0), Mathf.Max(qy, 0)).magnitude + Mathf.Min(Mathf.Max(qx, qy), 0) - r;
        }
        static float Min(params float[] v) => Mathf.Min(v);

        // Distance fields over [-1,1], y up; negative is inside.
        static float D(int i, V2 p)
        {
            const float t = 0.07f;
            float an = Mathf.Atan2(p.y, p.x);
            switch (i)
            {
                case 0: return Min(Ring(p, 0, 0, 0.55f) - t, Seg(p, 0, 0.3f, 0, 0.85f) - t, Seg(p, 0, -0.3f, 0, -0.85f) - t, Seg(p, 0.3f, 0, 0.85f, 0) - t, Seg(p, -0.3f, 0, -0.85f, 0) - t, Dot(p, 0, 0, 0.09f));
                case 1: return Min(Mathf.Max(Ring(p, 0, 0, 0.68f) - t, 0.6f - Mathf.Abs(an - 0.4f) > 0 ? 0.6f - Mathf.Abs(an - 0.4f) : -1), Seg(p, 0.38f, 0.62f, 0.72f, 0.72f) - t, Seg(p, 0.38f, 0.62f, 0.44f, 0.26f) - t, Dot(p, 0, 0.27f, 0.16f), Box(p, 0, -0.18f, 0.2f, 0.22f, 0.12f));
                case 2: return Min(Mathf.Abs(Box(p, 0, 0, 0.45f, 0.72f, 0.42f)) - t, Seg(p, 0, 0.7f, 0, 0.1f) - t * 0.8f, Seg(p, -0.42f, 0.08f, 0.42f, 0.08f) - t * 0.8f);
                case 3: return Min(Mathf.Abs(Mathf.Max(Dot(p, 0, -0.62f, 1.05f), Dot(p, 0, 0.62f, 1.05f))) - t, Dot(p, 0, 0, 0.24f));
                case 4: return Min(Star(p, 0.05f, 0.05f, 0.62f), Star(p, -0.55f, 0.55f, 0.3f), Star(p, 0.6f, -0.55f, 0.3f));
                case 5: return Mathf.Max(Min(Dot(p, 0, 0, 0.55f), Mathf.Max(Dot(p, 0, 0, 0.78f), 0.25f * (0.2f - Mathf.Cos(an * 8)))), -Dot(p, 0, 0, 0.24f));
                case 6: return Min(Seg(p, -0.62f, -0.62f, -0.1f, -0.1f) - 0.13f, Mathf.Abs(Tri(p)) - t);
                case 7: return Min(Dot(p, 0, 0.36f, 0.3f), Mathf.Max(Dot(p, 0, -0.75f, 0.68f), -0.7f - p.y));
                case 9: return Min(Mathf.Max(Dot(p, 0, 0.35f, 0.95f), p.y + 0.2f), Seg(p, 0, -0.2f, 0, 0.8f) - t, Mathf.Max(Mathf.Max(p.x - 0.62f + (p.y + 0.05f) * 0.72f, 0.12f - p.x), -0.05f - p.y));
                case 10: return Min(Mathf.Abs(Box(p, 0, -0.18f, 0.6f, 0.5f, 0.14f)) - t, Mathf.Max(Ring(p, 0, 0.32f, 0.32f) - t, 0.32f - p.y), Seg(p, -0.6f, -0.1f, 0.6f, -0.1f) - t * 0.8f, Box(p, 0, -0.14f, 0.12f, 0.16f, 0.04f));
                case 11: return Min(Ring(p, 0, 0, 0.7f) - t, Mathf.Max(Dot(p, 0, 0, 0.7f), Min(Mathf.Abs(p.y) - 0.05f, Mathf.Abs(p.x) - 0.05f, Mathf.Abs(new V2(p.x * 1.9f, p.y).magnitude - 0.68f) - 0.08f)));
                default: return Mathf.Max(Min(Mathf.Abs(Box(p, 0, 0, 0.66f, 0.66f, 0.12f)) - t, Box(p, 0, 0.42f, 0.34f, 0.24f), Mathf.Abs(Box(p, 0, -0.32f, 0.4f, 0.3f)) - t * 0.8f), -Box(p, 0.15f, 0.42f, 0.07f, 0.14f));
            }
        }
        static float Star(V2 p, float x, float y, float r) { p -= new V2(x, y); return (Mathf.Sqrt(Mathf.Abs(p.x)) + Mathf.Sqrt(Mathf.Abs(p.y)) - Mathf.Sqrt(r)) * 0.35f; }
        static float Tri(V2 p) { float a = (p.x + p.y) * 0.707f, b = (p.x - p.y) * 0.707f; return Mathf.Max(Mathf.Abs(b) - 0.24f, Mathf.Abs(a - 0.42f) - 0.48f); }

        public static Color[] Build()
        {
            var px = new Color[Count * Size * Size];
            for (int c = 0; c < Count; c++)
                for (int y = 0; y < Size; y++)
                    for (int x = 0; x < Size; x++)
                    {
                        float d = D(c, new V2((x + 0.5f) / Size * 2 - 1, 1 - (y + 0.5f) / Size * 2));
                        px[y * Count * Size + c * Size + x] = Color.White * Mathf.Clamp01(0.5f - d * Size * 0.35f);
                    }
            return px;
        }
    }
}
