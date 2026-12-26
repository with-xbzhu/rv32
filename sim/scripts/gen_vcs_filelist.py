import os
import sys

src = sys.argv[1]
dst = sys.argv[2]

with open(src, "r") as fin, open(dst, "w") as fout:
    for line in fin:
        line = line.strip()

        if not line or line.startswith("//") or line.startswith("#"):
            fout.write(line + "\n")
        elif line.startswith("+incdir+"):
            paths = line[len("+incdir+"):].split("+")
            paths = [os.path.abspath(p) for p in paths]
            fout.write("+incdir+" + "+".join(paths) + "\n")
        elif line.startswith(("+", "-")):
            fout.write(line + "\n")
        else:
            fout.write(os.path.abspath(line) + "\n")