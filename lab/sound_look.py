"""Fetches the waveform of recordings from a hidden Studio, so that somebody who cannot listen can at least look.
python lab/sound_look.py 9114661760 9112919271 ...          (kept in lab/out/waves/<id>.npy, known ones are skipped)
python lab/sound_look.py --sheet NAME 9114661760 ...        (also draws lab/out/waves/NAME.png: loudness and pitch over time)
python lab/sound_look.py --seconds 60 9112919271            (how much of a long one, default 40 s)
Studio only reads the files (AudioPlayer:GetWaveformAsync); nothing is played."""
import base64, http.server, json, os, re, subprocess, sys, threading
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out", "waves")
ROJO = os.path.expanduser(r"~\.rokit\bin\rojo.exe")
RATE = 24000
# the client may read waveforms, only the server may send them out of the game
SERVER = r"""
local Http = game:GetService("HttpService")
local up = Instance.new("RemoteEvent")
up.Name = "Up"
up.Parent = game:GetService("ReplicatedStorage")
-- only 500 posts a minute are allowed, but each may hold 1 MB: so many pieces travel in one post
local queue: { string } = {}
local ended = false
up.OnServerEvent:Connect(function(_, path: string, body: any)
	local text = if typeof(body) == "buffer" then buffer.tostring(game:GetService("EncodingService"):Base64Encode(body)) else ""
	table.insert(queue, path .. " " .. text)
	ended = ended or path == "end/0"
end)
for _ = 1, 6000 do
	task.wait(0.2)
	local list, size = {}, 0
	while queue[1] and size + #queue[1] < 900000 do
		local one = table.remove(queue, 1) :: string
		size += #one + 1
		table.insert(list, one)
	end
	if #list > 0 then
		for try = 1, 4 do
			local ok, why = pcall(function() Http:PostAsync("http://localhost:%d/", table.concat(list, "\n"), Enum.HttpContentType.TextPlain) end)
			if ok then break end
			if try == 4 then print("LOOK lost " .. tostring(why)) end
			task.wait(1)
		end
	elseif ended then
		break
	end
end
print("LOOK end")
workspace:SetAttribute("LookDone", true)
"""
CLIENT = r"""
return function()
	local up = game:GetService("ReplicatedStorage"):WaitForChild("Up", 20)
	local ids = { %s }
	local RATE, MOST = %d, %d
	local CHUNK = 8000
	local at, live = 0, 0
	local function one(id: number)
		local p = Instance.new("AudioPlayer")
		p.Asset = "rbxassetid://" .. id
		p.Parent = workspace
		for _ = 1, 250 do
			if p.IsReady then break end
			task.wait(0.1)
		end
		if not p.IsReady then
			up:FireServer("dead/" .. id)
			p:Destroy()
			return
		end
		local long = p.TimeLength
		local n = math.floor(math.min(long, MOST) * RATE)
		local parts = math.ceil(n / CHUNK)
		local next, open = 0, math.min(6, parts)
		for _ = 1, open do
			task.spawn(function()
				while next < parts do
					local i = next * CHUNK
					next += 1
					local m = math.min(CHUNK, n - i)
					local got = {}
					for try = 1, 5 do
						local ok, r = pcall(function() return p:GetWaveformAsync(NumberRange.new(i / RATE, (i + m) / RATE), m) end)
						if ok and #r > 0 then got = r break end
						if try == 5 then print("LOOK bad", id, i, ok, ok and #r or r) got = table.create(m, 0) end
						task.wait(0.3)
					end
					local b = buffer.create(#got * 2)
					for k, v in got do buffer.writei16(b, (k - 1) * 2, math.round(math.clamp(v, -1, 1) * 32767)) end
					up:FireServer(string.format("wave/%%d/%%d/%%.4f/%%d", id, i, long, #got), b)
				end
				open -= 1
			end)
		end
		for _ = 1, 3000 do
			if open == 0 then break end
			task.wait(0.1)
		end
		up:FireServer("done/" .. id .. "/" .. n)
		p:Destroy()
	end
	local left = 24
	for _ = 1, 24 do
		task.spawn(function()
			while at < #ids do
				at += 1
				local ok, err = pcall(one, ids[at])
				if not ok then print("LOOK fail " .. tostring(err)) end
			end
			left -= 1
		end)
	end
	for _ = 1, 1200 do
		if left == 0 then break end
		task.wait(0.5)
	end
	task.wait(1)
	up:FireServer("end/0")
	for _ = 1, 40 do
		if workspace:GetAttribute("LookDone") then break end
		task.wait(0.5)
	end
end
"""


def fetch(ids, most):
    os.makedirs(OUT, exist_ok=True)
    got, facts, want, end = {}, {}, {}, threading.Event()
    lock = threading.Lock()

    def finish(i):
        c = got.get(i, {})
        if i in want and sum(map(len, c.values())) >= want[i]:
            np.save(os.path.join(OUT, i + ".npy"), np.concatenate([c[k] for k in sorted(c)]) if c else np.zeros(0, "<i2"))
            json.dump({"len": facts.get(i, 0)}, open(os.path.join(OUT, i + ".json"), "w"))
            got.pop(i, None)
            want.pop(i)

    class H(http.server.BaseHTTPRequestHandler):
        def do_POST(self):
            text = self.rfile.read(int(self.headers.get("Content-Length", 0))).decode()
            with lock:
                for line in text.split("\n"):
                    path, body = line.split(" ", 1)
                    p = path.split("/")
                    if p[0] == "wave":
                        got.setdefault(p[1], {})[int(p[2])] = np.frombuffer(base64.b64decode(body), "<i2")
                        facts[p[1]] = float(p[3])
                        finish(p[1])
                    elif p[0] == "dead":
                        print(p[1], "DOES NOT LOAD")
                        json.dump({"dead": True}, open(os.path.join(OUT, p[1] + ".json"), "w"))
                    elif p[0] == "done":
                        want[p[1]] = int(p[2])
                        finish(p[1])
                    elif p[0] == "end":
                        end.set()
            self.send_response(200)
            self.end_headers()

        def log_message(self, *a):
            pass

    srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), H)
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    work = os.path.join(OUT, "place")
    os.makedirs(work, exist_ok=True)
    open(os.path.join(work, "Look.server.luau"), "w", encoding="utf8").write(SERVER % srv.server_port)
    json.dump({"name": "look", "tree": {"$className": "DataModel", "HttpService": {"$properties": {"HttpEnabled": True}},
               "ServerScriptService": {"Look": {"$path": "Look.server.luau"}}}}, open(os.path.join(work, "default.project.json"), "w"))
    place = os.path.join(OUT, "look.rbxl")
    subprocess.run([ROJO, "build", work, "-o", place], check=True, capture_output=True)
    drv = os.path.join(OUT, "driver.luau")
    open(drv, "w", encoding="utf8").write(CLIENT % (", ".join(ids), RATE, most))
    secs = 200 + len(ids) * most / 6  # Studio alone can take two minutes when many work on this PC
    r = subprocess.run([sys.executable, os.path.join(HERE, "lab.py"), place, os.path.join(OUT, "run"), "--driver", drv,
                        "--seconds", str(int(secs)), "--shots", "1"], capture_output=True, text=True, encoding="utf8", errors="replace")
    if not end.is_set() or want:
        print("look: did not finish", list(want), "\n" + r.stdout[-900:])
    log = os.path.join(OUT, "run", "output.log")
    if os.path.exists(log):
        for ln in re.findall(r".*(?:LOOK|Look:|DRIVER_ERR).*", open(log, encoding="utf8", errors="replace").read())[:8]:
            print(ln[:200])


def main():
    a = sys.argv[1:]
    most, sheet = 40, None
    if "--seconds" in a:
        i = a.index("--seconds")
        most = int(a[i + 1])
        del a[i:i + 2]
    if "--sheet" in a:
        i = a.index("--sheet")
        sheet = a[i + 1]
        del a[i:i + 2]
    ids = list(dict.fromkeys(x for x in a if x.isdigit()))
    todo = [i for i in ids if not os.path.exists(os.path.join(OUT, i + ".json"))]
    if todo:
        fetch(todo, most)
    if sheet:
        import sound_draw
        print(sound_draw.sheet(ids, os.path.join(OUT, sheet + ".png")))


main()
