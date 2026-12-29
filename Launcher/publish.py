"""publish.py <launcher folder> <repo folder> <private key> "news line" ["news line" ...]"""
import hashlib, pathlib, shutil, sys, zipfile
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import ec, utils

src, repo, key, news = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2]), sys.argv[3], sys.argv[4:]
PRIVATE = {"files/Skyrend-v1.4.rbxl", "art/skyrend.jpg"}
STATE = {"seen.txt", "theme.txt", "update-number.txt", "halfsense.off", "x2-old.exe"}
WORDS = (pathlib.Path(key).parent / "private-words.txt").read_text().split()
app = repo / "app"
old = app / "update.txt"
number = 1 + (int(old.read_text().split("number=")[1].split("\n")[0]) if old.exists() else 0)
if app.exists(): shutil.rmtree(app)
files = [p for p in sorted(src.rglob("*")) if p.is_file() and p.relative_to(src).parts[0] in ("x2.exe", "library.txt", "README.txt", "CREDITS.txt", "news.txt", "update-url.txt", "art", "files")]
lines, bundle = [f"number={number}"] + [f"news={n}" for n in news], []
for p in files:
    rel = p.relative_to(src).as_posix()
    if rel in PRIVATE or rel in STATE: continue
    data = p.read_bytes()
    if any(w.encode(e) in data for w in WORDS for e in ("utf-8", "utf-16le")): sys.exit(f"{rel} has a private word in it")
    (app / rel).parent.mkdir(parents=True, exist_ok=True); (app / rel).write_bytes(data)
    lines.append(f"file={hashlib.sha256(data).hexdigest()} {rel}"); bundle.append((rel, data))
text = ("\n".join(lines) + "\n").encode()
r, s = utils.decode_dss_signature(serialization.load_pem_private_key(open(key, "rb").read(), None).sign(text, ec.ECDSA(hashes.SHA256())))
(app / "update.txt").write_bytes(text); (app / "update.sig").write_bytes(r.to_bytes(32, "big") + s.to_bytes(32, "big"))
with zipfile.ZipFile(repo / "x2-launcher.zip", "w", zipfile.ZIP_DEFLATED) as z:
    for rel, data in bundle: z.writestr("x2 launcher/" + rel, data)
    z.writestr("x2 launcher/update-number.txt", str(number))
print("update", number, len(bundle), "files")
