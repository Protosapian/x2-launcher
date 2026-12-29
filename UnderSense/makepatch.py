import struct, sys, zlib
import bsdiff4.core as core
old, new = (open(p, 'rb').read() for p in sys.argv[1:3])
ctrl, diff, extra = core.diff(old, new)
ctrl = b''.join(struct.pack('<i', -(n & 0x7fffffffffffffff) if n >> 63 else n) for n, in struct.iter_unpack('<Q', ctrl))
packed = [zlib.compress(b, 9) for b in (ctrl, diff, extra)]
sizes = [n for raw, z in zip((ctrl, diff, extra), packed) for n in (len(raw), len(z))]
open(sys.argv[3], 'wb').write(b'USP1' + struct.pack('<10I', len(old), zlib.crc32(old), len(new), zlib.crc32(new), *sizes) + b''.join(packed))
print('patch', 44 + sum(map(len, packed)), 'new bytes in it', len(extra))
