#!/usr/bin/env bash
# rooms.sh <night> [runs]: what a careful player sees on the second trip, for every room person 2 could sit in
export PATH="$HOME/.rokit/bin:$PATH"
cd "$(dirname "$0")/.." || exit 1
cat > scripts/tmpr$1.luau <<'L'
--!nocheck
local process = require("@lune/process")
local Night = require("../src/shared/Sim/Night")
local Trips = require("../src/shared/Sim/Trips")
local n = tonumber(process.args[1])
for _, p in Trips.places(Night.make(n)) do print(p.room) end
L
rooms=$(lune run scripts/tmpr$1 $1 | tr -d '\r'); rm scripts/tmpr$1.luau
for r in $rooms; do echo "room $r $(nice -n 19 lune run scripts/four ${2:-20} $1 2 careful x $r $r | head -1 | cut -c1-220)"; done
