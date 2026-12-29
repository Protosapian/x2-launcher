using System;
using System.IO;
using System.Text;

namespace RavenSense
{
    public static class WavFile
    {
        public static float[] Read(byte[] d, out int channels, out int rate)
        {
            channels = rate = 0;
            if (d.Length < 44 || Encoding.ASCII.GetString(d, 0, 4) != "RIFF" || Encoding.ASCII.GetString(d, 8, 4) != "WAVE") throw new InvalidDataException("not a wav file");
            int format = 0, bits = 0;
            for (int p = 12; p + 8 <= d.Length;)
            {
                string id = Encoding.ASCII.GetString(d, p, 4);
                long len = BitConverter.ToUInt32(d, p + 4);
                p += 8;
                if (id == "fmt ")
                {
                    format = BitConverter.ToUInt16(d, p); channels = BitConverter.ToUInt16(d, p + 2); rate = BitConverter.ToInt32(d, p + 4); bits = BitConverter.ToUInt16(d, p + 14);
                    if (format == 0xFFFE && len >= 26) format = BitConverter.ToUInt16(d, p + 24);
                }
                if (id == "data")
                {
                    if (channels < 1 || rate < 1 || !(format == 1 && (bits == 8 || bits == 16 || bits == 24 || bits == 32) || format == 3 && bits == 32)) throw new InvalidDataException("this kind of wav isn't supported");
                    int size = bits / 8, n = (int)Math.Min(len, d.Length - p) / size;
                    n = Math.Min(n - n % channels, rate * channels * 20);
                    var r = new float[n];
                    for (int i = 0; i < n; i++)
                    {
                        int o = p + i * size;
                        r[i] = format == 3 ? BitConverter.ToSingle(d, o) : bits == 8 ? (d[o] - 128) / 128f : bits == 16 ? BitConverter.ToInt16(d, o) / 32768f
                            : bits == 24 ? (d[o] << 8 | d[o + 1] << 16 | d[o + 2] << 24) / 2147483648f : BitConverter.ToInt32(d, o) / 2147483648f;
                    }
                    return r;
                }
                p = (int)Math.Min(p + len + (len & 1), d.Length);
            }
            throw new InvalidDataException("no sound in this wav");
        }
    }
}
