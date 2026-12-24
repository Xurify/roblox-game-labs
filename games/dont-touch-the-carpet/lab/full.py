"""Runs lab/lab.py with Studio's device window at its real size, so a picture can be larger than the hidden window.
The lab fits a device into its window, which leaves about 830 lines. Only this hidden session is changed."""
import json
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "lab"))
import lab  # noqa: E402

plain = json.dumps


def dumps(o, *a, **k):
    if isinstance(o, dict) and "shots" in o and "device" in o:
        o = {**o, "scaling": "ActualResolution"}
    return plain(o, *a, **k)


json.dumps = dumps
lab.main()
