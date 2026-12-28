import hashlib
from pathlib import Path

root = Path(__file__).resolve().parent
src = root / "src"
read = lambda name: (src / name).read_text().rstrip("\n")

main = (src / "main.sh").read_bytes()
(src / "main.sh.sha256").write_text(f"{hashlib.sha256(main).hexdigest()}  main.sh\n")

install = read("install.sh").replace("@START@", read("start.sh")).replace("@MAIN@", read("main.sh"))
script = "\n".join(" " * 6 + line if line else "" for line in install.split("\n"))
(root / "egg-gmod-turbo.yaml").write_text(read("egg.yaml").replace("@INSTALL@", script) + "\n")
