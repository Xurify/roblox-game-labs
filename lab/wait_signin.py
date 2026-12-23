"""Ends when someone has signed in to Roblox Studio after the rig marked it as signed out. Reads Studio's logs only."""
import os, sys, time

sys.argv = sys.argv[:1]
import lab

since = os.path.getmtime(lab.SIGNED_OUT) if os.path.exists(lab.SIGNED_OUT) else time.time()
stop = time.time() + 7000
while time.time() < stop:
    if lab.signed_in_since(since):
        time.sleep(5)  # let the new login reach disk
        print("signed in", time.strftime("%H:%M:%S"))
        raise SystemExit(0)
    time.sleep(5)
print("nobody signed in within 116 minutes")
raise SystemExit(1)
