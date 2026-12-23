"""Six searches side by side: python scripts/seeds.py <night> <from> <to> [runs]. Prints the best seeds (scripts/pick.py)."""
import subprocess, sys, os, tempfile
n, a, b = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
runs = sys.argv[4] if len(sys.argv) > 4 else "12"
step = (b - a + 6) // 6
d = tempfile.mkdtemp()
ps = [subprocess.Popen(["lune", "run", "scripts/seeds", n, str(a + i * step), str(min(b, a + (i + 1) * step - 1)), runs], stdout=open(os.path.join(d, f"{i}.txt"), "w")) for i in range(6)]
for p in ps: p.wait()
subprocess.run([sys.executable, "scripts/pick.py"] + [os.path.join(d, f"{i}.txt") for i in range(6)])
