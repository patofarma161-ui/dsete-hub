-- DSETE HUB build


local Players = game:GetService(string.char(80,108,97,121,101,114,115))
local UIS = game:GetService(string.char(85,115,101,114,73,110,112,117,116,83,101,114,118,105,99,101))
local RS = game:GetService(string.char(82,117,110,83,101,114,118,105,99,101))
local LP = Players.LocalPlayer

local IMG_URL = string.char(104,116,116,112,115,58,47,47,101,110,99,114,121,112,116,101,100,45,116,98,110,48,46,103,115,116,97,116,105,99,46,99,111,109,47,105,109,97,103,101,115,63,113,61,116,98,110,58,65,78,100,57,71,99,84,86,89,119,45,118,107,75,100,77,114,90,68,98,73,49,110,65,77,68,78,78,66,90,48,119,108,99,71,113,103,104,77,68,57,65,104,74,48,99,90,76,97,81,38,115,61,49,48)
local BG_FILE = string.char(100,115,101,116,101,95,104,117,98,95,98,103,46,106,112,103)

local function getCamera()
	local cam = workspace.CurrentCamera
	if not cam then cam = workspace:FindFirstChildOfClass(string.char(67,97,109,101,114,97)) end
	return cam
end

local function safeRead(path)
	if isfile and isfile(path) then
		local ok, data = pcall(readfile, path)
		if ok and type(data) == string.char(115,116,114,105,110,103) and #data > 100 then return data end
	end
	return nil
end

local function safeWrite(path, data)
	if writefile then pcall(writefile, path, data) end
end

local function fetchBytes(url)
	if not request then return nil end
	local ok, res = pcall(request, { Url = url, Method = string.char(71,69,84) })
	if ok and type(res) == string.char(116,97,98,108,101) and (res.StatusCode == 200 or res.StatusCode == 304) and type(res.Body) == string.char(115,116,114,105,110,103) and #res.Body > 100 then
		return res.Body
	end
	return nil
end

local function loadBgAsset()
	local data = safeRead(BG_FILE)
	if not data then
		data = fetchBytes(IMG_URL)
		if data then safeWrite(BG_FILE, data) end
	end
	if data and writefile and getcustomasset then
		pcall(writefile, BG_FILE, data)
		local ok, asset = pcall(getcustomasset, BG_FILE)
		if ok and type(asset) == string.char(115,116,114,105,110,103) and #asset > 0 then return asset end
	end
	return nil
end

local BG_ASSET = loadBgAsset()

local S = {
	aim = false,
	mode = string.char(72,111,108,100),
	targetMode = string.char(77,105,114,97,32,40,70,79,86,41),
	fovMode = string.char(67,101,110,116,114,111),
	fov = 135,
	smooth = 0.16,
	team = true,
	showFov = true,
	aimKey = string.char(77,66,50),

	esp = true,
	names = true,
	dist = true,
	hp = true,
	maxDist = 1800,
	espColor = Color3.fromRGB(255, 255, 255),
	box3d = true,
	skeleton = true,

	ignore = {},
	selectedIgnore = nil,

	aimOn = false,
	unloaded = false,
	conns = {},
	espObj = {},
}

local function keyMatches(input, name)
	if name == string.char(77,66,49) then return input.UserInputType == Enum.UserInputType.MouseButton1 end
	if name == string.char(77,66,50) then return input.UserInputType == Enum.UserInputType.MouseButton2 end
	if name == string.char(77,66,51) then return input.UserInputType == Enum.UserInputType.MouseButton3 end
	local kc = Enum.KeyCode[name]
	return kc and input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == kc
end

local function validTarget(plr)
	if not plr or plr == LP then return false end
	if S.ignore[plr.Name] then return false end
	if S.team and LP.Team and plr.Team and LP.Team == plr.Team then return false end
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass(string.char(72,117,109,97,110,111,105,100))
	local hrp = char and char:FindFirstChild(string.char(72,117,109,97,110,111,105,100,82,111,111,116,80,97,114,116))
	return hum and hum.Health > 0 and hrp ~= nil
end

local function getPart(plr)
	local char = plr and plr.Character
	if not char then return nil end
	return char:FindFirstChild(string.char(72,101,97,100)) or char:FindFirstChild(string.char(72,117,109,97,110,111,105,100,82,111,111,116,80,97,114,116))
end

local function worldToScreen(pos)
	local cam = getCamera()
	if not cam then return Vector2.new(-1000, -1000), false end
	local v3, on = cam:WorldToViewportPoint(pos)
	return Vector2.new(v3.X, v3.Y), on and v3.Z > 0
end

local function fovOrigin()
	local cam = getCamera()
	local vp = cam and cam.ViewportSize or Vector2.new(1920, 1080)
	if S.fovMode == string.char(77,111,117,115,101) then
		local m = UIS:GetMouseLocation()
		return Vector2.new(m.X, m.Y)
	end
	return Vector2.new(vp.X / 2, vp.Y / 2)
end

local function getTarget()
	local best, bestScore = nil, math.huge
	local origin = fovOrigin()
	local myChar = LP.Character
	local myRoot = myChar and myChar:FindFirstChild(string.char(72,117,109,97,110,111,105,100,82,111,111,116,80,97,114,116))
	for _, plr in ipairs(Players:GetPlayers()) do
		if validTarget(plr) then
			local part = getPart(plr)
			if part then
				local sp, on = worldToScreen(part.Position)
				if on then
					local dist = (sp - origin).Magnitude
					if S.targetMode == string.char(77,105,114,97,32,40,70,79,86,41) then
						if dist <= S.fov and dist < bestScore then
							best = plr
							bestScore = dist
						end
					else
						local worldDist = myRoot and (myRoot.Position - part.Position).Magnitude or dist
						if worldDist < bestScore then
							best = plr
							bestScore = worldDist
						end
					end
				end
			end
		end
	end
	return best
end

local Semesta = (function()

local Players = game:GetService(string.char(80,108,97,121,101,114,115))
local UIS = game:GetService(string.char(85,115,101,114,73,110,112,117,116,83,101,114,118,105,99,101))
local RunService = game:GetService(string.char(82,117,110,83,101,114,118,105,99,101))
local HttpService = game:GetService(string.char(72,116,116,112,83,101,114,118,105,99,101))
local TextService = game:GetService(string.char(84,101,120,116,83,101,114,118,105,99,101))

local LocalPlayer = Players.LocalPlayer
local floor, min, max, abs, sqrt, ceil = math.floor, math.min, math.max, math.abs, math.sqrt, math.ceil
local clamp = math.clamp
local atan2, rad, deg, cos, sin = math.atan2, math.rad, math.deg, math.cos, math.sin

local Semesta = { Version = string.char(51,46,53) }
local SIDE_W, SIDE_MINI, HEAD_H = 150, 54, 42
local LUARMOR_LIB = string.char(104,116,116,112,115,58,47,47,115,100,107,97,112,105,45,112,117,98,108,105,99,46,108,117,97,114,109,111,114,46,110,101,116,47,108,105,98,114,97,114,121,46,108,117,97)

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end

local function cornerOf(o, r)
	return new(string.char(85,73,67,111,114,110,101,114), { CornerRadius = typeof(r) == string.char(85,68,105,109) and r or UDim.new(0, r) }, o)
end

local function safeCall(fn, ...)
	if not fn then return end
	local ok, err = pcall(fn, ...)
	if not ok then warn(string.char(91,83,101,109,101,115,116,97,93,32) .. tostring(err)) end
end

local function hexOf(c)
	return string.format(string.char(35,37,48,50,88,37,48,50,88,37,48,50,88),
		floor(c.R * 255 + 0.5), floor(c.G * 255 + 0.5), floor(c.B * 255 + 0.5))
end

local Anim = { jobs = {}, springs = {}, cyclers = {}, byObj = setmetatable({}, { __mode = string.char(107) }) }
Anim.reduce = false
local loopConn

local EASE = {
	Linear = function(t) return t end,
	Out = function(t) local u = 1 - t; return 1 - u * u * u end,
	InOut = function(t)
		if t < 0.5 then return 4 * t * t * t end
		local u = -2 * t + 2
		return 1 - u * u * u / 2
	end,
	Back = function(t)
		local c = 1.70158
		local u = t - 1
		return 1 + (c + 1) * u * u * u + c * u * u
	end,
}

local function lerpAny(a, b, t)
	local ty = typeof(a)
	if ty == string.char(110,117,109,98,101,114) then return a + (b - a) * t end
	if ty == string.char(67,111,108,111,114,51) or ty == string.char(86,101,99,116,111,114,50) then return a:Lerp(b, t) end
	if ty == string.char(85,68,105,109,50) then
		return UDim2.new(
			a.X.Scale + (b.X.Scale - a.X.Scale) * t, a.X.Offset + (b.X.Offset - a.X.Offset) * t,
			a.Y.Scale + (b.Y.Scale - a.Y.Scale) * t, a.Y.Offset + (b.Y.Offset - a.Y.Offset) * t)
	end
	if t >= 1 then return b end
	return a
end

local function animBusy()
	return #Anim.jobs > 0 or next(Anim.springs) ~= nil or #Anim.cyclers > 0
end

local function ensureLoop()
	if loopConn then return end
	loopConn = RunService.Heartbeat:Connect(function(dt)
		dt = min(dt, 1 / 30)
		local now = os.clock()

		local list = Anim.jobs
		Anim.jobs = {}
		for i = 1, #list do
			local j = list[i]
			local alive = not j.cancelled and j.obj.Parent ~= nil
			if alive then
				local t = min(1, (now - j.t0) / j.dur)
				local e = j.ease(t)
				for p, a in pairs(j.from) do j.obj[p] = lerpAny(a, j.to[p], e) end
				if t >= 1 then
					alive = false
					if Anim.byObj[j.obj] == j then Anim.byObj[j.obj] = nil end
					if j.done then j.done() end
				end
			end
			if alive then Anim.jobs[#Anim.jobs + 1] = j end
		end

		for key, s in pairs(Anim.springs) do
			local a = -s.k * (s.x - s.target) - s.c * s.v
			s.v += a * dt
			s.x += s.v * dt
			if abs(s.x - s.target) < 0.0005 and abs(s.v) < 0.005 then
				s.x, s.v = s.target, 0
				Anim.springs[key] = nil
			end
			s.set(s.x)
		end

		local cy, n = Anim.cyclers, 0
		for i = 1, #cy do
			local c = cy[i]
			if not c.dead then
				n += 1; cy[n] = c
				c.acc += dt
				if c.acc >= c.every then c.acc = 0; c.fn(now) end
			end
		end
		for i = #cy, n + 1, -1 do cy[i] = nil end

		if not animBusy() then loopConn:Disconnect(); loopConn = nil end
	end)
end

function Anim.to(obj, props, dur, style, done)
	if Anim.reduce then dur = 0.001 end
	local prev = Anim.byObj[obj]
	local from = {}
	for p in pairs(props) do
		from[p] = obj[p]
		if prev then prev.from[p] = nil; prev.to[p] = nil end
	end
	if prev and next(prev.from) == nil then prev.cancelled = true end
	local j = {
		obj = obj, from = from, to = props, t0 = os.clock(), dur = max(dur or 0.25, 0.001),
		ease = EASE[style or string.char(79,117,116)] or EASE.Out, done = done,
	}
	Anim.byObj[obj] = j
	Anim.jobs[#Anim.jobs + 1] = j
	ensureLoop()
	return j
end

function Anim.spring(key, target, set, start)
	if Anim.reduce then Anim.springs[key] = nil; set(target); return end
	local s = Anim.springs[key]
	if not s then
		s = { x = start or target, v = 0 }
		Anim.springs[key] = s
	end
	s.target, s.set = target, set
	s.k, s.c = 280, 20
	set(s.x)
	ensureLoop()
end

function Anim.cycle(fn, hz)
	local h = { fn = fn, every = 1 / (hz or 30), acc = 0, dead = false }
	Anim.cyclers[#Anim.cyclers + 1] = h
	ensureLoop()
	return h
end

local PRESETS = {
	
	Midnight = { Bg = rgb(17, 17, 23), Panel = rgb(24, 24, 33), Item = rgb(33, 33, 44), Line = rgb(52, 52, 68), Accent = rgb(124, 111, 255), Text = rgb(240, 240, 245), Dim = rgb(150, 150, 166), On = rgb(255, 255, 255) },
	Ocean = { Bg = rgb(10, 22, 34), Panel = rgb(15, 32, 48), Item = rgb(23, 46, 66), Line = rgb(38, 68, 94), Accent = rgb(80, 170, 255), Text = rgb(230, 242, 255), Dim = rgb(130, 160, 186), On = rgb(255, 255, 255) },
	Forest = { Bg = rgb(14, 24, 18), Panel = rgb(20, 34, 26), Item = rgb(30, 50, 38), Line = rgb(46, 72, 56), Accent = rgb(90, 220, 140), Text = rgb(232, 245, 236), Dim = rgb(140, 170, 150), On = rgb(10, 30, 18) },
	Everforest = { Bg = rgb(42, 47, 44), Panel = rgb(51, 58, 53), Item = rgb(66, 74, 67), Line = rgb(85, 92, 82), Accent = rgb(167, 192, 128), Text = rgb(211, 198, 170), Dim = rgb(146, 153, 139), On = rgb(42, 47, 44) },
	Pine = { Bg = rgb(19, 31, 24), Panel = rgb(24, 39, 30), Item = rgb(32, 50, 39), Line = rgb(43, 66, 51), Accent = rgb(120, 200, 130), Text = rgb(196, 224, 200), Dim = rgb(130, 160, 138), On = rgb(12, 25, 16) },
	Sunset = { Bg = rgb(26, 16, 18), Panel = rgb(36, 23, 26), Item = rgb(52, 33, 37), Line = rgb(80, 52, 58), Accent = rgb(255, 140, 70), Text = rgb(255, 240, 235), Dim = rgb(180, 140, 135), On = rgb(255, 255, 255) },
	Rose = { Bg = rgb(24, 14, 22), Panel = rgb(34, 21, 32), Item = rgb(50, 31, 47), Line = rgb(78, 48, 72), Accent = rgb(255, 110, 160), Text = rgb(255, 238, 246), Dim = rgb(175, 135, 162), On = rgb(255, 255, 255) },
	Sakura = { Bg = rgb(253, 244, 248), Panel = rgb(248, 234, 240), Item = rgb(255, 255, 255), Line = rgb(232, 205, 218), Accent = rgb(220, 110, 165), Text = rgb(70, 45, 58), Dim = rgb(150, 120, 135), On = rgb(255, 255, 255) },

	
	Mocha = { Bg = rgb(30, 30, 46), Panel = rgb(24, 24, 37), Item = rgb(49, 50, 68), Line = rgb(69, 71, 90), Accent = rgb(203, 166, 247), Text = rgb(205, 214, 244), Dim = rgb(166, 173, 200), On = rgb(17, 17, 27) },
	Frappe = { Bg = rgb(48, 52, 70), Panel = rgb(41, 44, 60), Item = rgb(65, 69, 89), Line = rgb(81, 87, 109), Accent = rgb(202, 158, 230), Text = rgb(198, 208, 245), Dim = rgb(165, 173, 206), On = rgb(35, 38, 52) },
	Macchiato = { Bg = rgb(36, 39, 58), Panel = rgb(30, 32, 48), Item = rgb(54, 58, 79), Line = rgb(73, 77, 100), Accent = rgb(198, 160, 246), Text = rgb(202, 211, 245), Dim = rgb(165, 173, 203), On = rgb(24, 25, 38) },
	Latte = { Bg = rgb(239, 241, 245), Panel = rgb(230, 233, 239), Item = rgb(220, 224, 232), Line = rgb(188, 192, 204), Accent = rgb(136, 57, 239), Text = rgb(76, 79, 105), Dim = rgb(140, 143, 161), On = rgb(255, 255, 255) },

	
	Dracula = { Bg = rgb(40, 42, 54), Panel = rgb(45, 47, 62), Item = rgb(68, 71, 90), Line = rgb(85, 89, 112), Accent = rgb(189, 147, 249), Text = rgb(248, 248, 242), Dim = rgb(139, 143, 160), On = rgb(40, 42, 54) },
	Nord = { Bg = rgb(46, 52, 64), Panel = rgb(59, 66, 82), Item = rgb(67, 76, 94), Line = rgb(76, 86, 106), Accent = rgb(136, 192, 208), Text = rgb(236, 239, 244), Dim = rgb(216, 222, 233), On = rgb(46, 52, 64) },
	Tokyo = { Bg = rgb(26, 27, 38), Panel = rgb(36, 40, 59), Item = rgb(41, 46, 66), Line = rgb(61, 69, 100), Accent = rgb(187, 154, 247), Text = rgb(192, 202, 245), Dim = rgb(115, 122, 162), On = rgb(26, 27, 38) },
	Gruvbox = { Bg = rgb(40, 40, 40), Panel = rgb(60, 56, 54), Item = rgb(80, 73, 69), Line = rgb(102, 92, 84), Accent = rgb(254, 128, 25), Text = rgb(235, 219, 178), Dim = rgb(168, 153, 132), On = rgb(40, 40, 40) },

	
	Mono = { Bg = rgb(12, 12, 12), Panel = rgb(20, 20, 20), Item = rgb(30, 30, 30), Line = rgb(52, 52, 52), Accent = rgb(230, 230, 230), Text = rgb(245, 245, 245), Dim = rgb(150, 150, 150), On = rgb(10, 10, 10) },
	Light = { Bg = rgb(240, 242, 246), Panel = rgb(228, 231, 238), Item = rgb(255, 255, 255), Line = rgb(200, 205, 216), Accent = rgb(80, 110, 255), Text = rgb(30, 32, 40), Dim = rgb(110, 115, 130), On = rgb(255, 255, 255) },

	
	Cyber = { Bg = rgb(44, 52, 100), Panel = rgb(56, 66, 122), Item = rgb(72, 84, 146), Line = rgb(120, 136, 204), Accent = rgb(0, 230, 255), Text = rgb(244, 250, 255), Dim = rgb(184, 198, 232), On = rgb(10, 16, 40), Gradient = { A = rgb(84, 72, 170), B = rgb(24, 110, 164), Rotation = 45 } },
	Aurora = { Bg = rgb(56, 96, 104), Panel = rgb(68, 110, 118), Item = rgb(86, 132, 140), Line = rgb(132, 178, 184), Accent = rgb(120, 255, 200), Text = rgb(246, 255, 252), Dim = rgb(196, 226, 226), On = rgb(16, 40, 40), Gradient = { A = rgb(78, 150, 138), B = rgb(118, 96, 180), Rotation = 45 } },
	Ember = { Bg = rgb(128, 70, 52), Panel = rgb(144, 82, 62), Item = rgb(168, 102, 80), Line = rgb(208, 148, 124), Accent = rgb(255, 196, 110), Text = rgb(255, 248, 240), Dim = rgb(244, 206, 190), On = rgb(60, 20, 10), Gradient = { A = rgb(196, 98, 64), B = rgb(146, 66, 124), Rotation = 45 } },
	Nebula = { Bg = rgb(104, 74, 150), Panel = rgb(120, 88, 168), Item = rgb(140, 108, 190), Line = rgb(186, 156, 226), Accent = rgb(240, 166, 255), Text = rgb(252, 248, 255), Dim = rgb(224, 206, 244), On = rgb(40, 20, 60), Gradient = { A = rgb(136, 86, 196), B = rgb(76, 96, 186), Rotation = 45 } },
	Twilight = { Bg = rgb(88, 88, 138), Panel = rgb(102, 102, 154), Item = rgb(124, 124, 176), Line = rgb(168, 168, 212), Accent = rgb(214, 190, 255), Text = rgb(250, 250, 255), Dim = rgb(206, 206, 230), On = rgb(30, 28, 60), Gradient = { A = rgb(116, 86, 176), B = rgb(76, 102, 158), Rotation = 90 } },
}

local PRESET_ORDER = {
	string.char(77,105,100,110,105,103,104,116), string.char(79,99,101,97,110), string.char(70,111,114,101,115,116), string.char(69,118,101,114,102,111,114,101,115,116), string.char(80,105,110,101),
	string.char(83,117,110,115,101,116), string.char(82,111,115,101), string.char(83,97,107,117,114,97),
	string.char(77,111,99,104,97), string.char(70,114,97,112,112,101), string.char(77,97,99,99,104,105,97,116,111), string.char(76,97,116,116,101),
	string.char(68,114,97,99,117,108,97), string.char(78,111,114,100), string.char(84,111,107,121,111), string.char(71,114,117,118,98,111,120),
	string.char(77,111,110,111), string.char(76,105,103,104,116),
	string.char(67,121,98,101,114), string.char(65,117,114,111,114,97), string.char(69,109,98,101,114), string.char(78,101,98,117,108,97), string.char(84,119,105,108,105,103,104,116),
}
local THEME_KEYS = { string.char(66,103), string.char(80,97,110,101,108), string.char(73,116,101,109), string.char(76,105,110,101), string.char(65,99,99,101,110,116), string.char(84,101,120,116), string.char(68,105,109), string.char(79,110) }

local FONT_LIST = {
	string.char(76,101,103,97,99,121),
	string.char(65,114,105,97,108), string.char(65,114,105,97,108,66,111,108,100),
	string.char(83,111,117,114,99,101,83,97,110,115), string.char(83,111,117,114,99,101,83,97,110,115,66,111,108,100), string.char(83,111,117,114,99,101,83,97,110,115,76,105,103,104,116), string.char(83,111,117,114,99,101,83,97,110,115,73,116,97,108,105,99), string.char(83,111,117,114,99,101,83,97,110,115,83,101,109,105,98,111,108,100),
	string.char(66,111,100,111,110,105), string.char(71,97,114,97,109,111,110,100), string.char(77,101,114,114,105,119,101,97,116,104,101,114), string.char(65,110,116,105,113,117,101),
	string.char(67,111,100,101), string.char(82,111,98,111,116,111), string.char(82,111,98,111,116,111,67,111,110,100,101,110,115,101,100), string.char(82,111,98,111,116,111,77,111,110,111),
	string.char(85,98,117,110,116,117), string.char(78,117,110,105,116,111), string.char(74,111,115,101,102,105,110,83,97,110,115), string.char(74,117,114,97), string.char(79,115,119,97,108,100), string.char(84,105,116,105,108,108,105,117,109,87,101,98), string.char(83,97,114,112,97,110,99,104), string.char(77,105,99,104,114,111,109,97),
	string.char(65,114,105,109,111), string.char(65,114,105,109,111,66,111,108,100),
	string.char(66,117,105,108,100,101,114,83,97,110,115), string.char(66,117,105,108,100,101,114,83,97,110,115,77,101,100,105,117,109), string.char(66,117,105,108,100,101,114,83,97,110,115,66,111,108,100), string.char(66,117,105,108,100,101,114,83,97,110,115,69,120,116,114,97,66,111,108,100),
	string.char(71,111,116,104,97,109), string.char(71,111,116,104,97,109,77,101,100,105,117,109), string.char(71,111,116,104,97,109,66,111,108,100), string.char(71,111,116,104,97,109,66,108,97,99,107),
	string.char(67,97,114,116,111,111,110), string.char(72,105,103,104,119,97,121), string.char(83,99,105,70,105), string.char(65,114,99,97,100,101), string.char(70,97,110,116,97,115,121),
	string.char(65,109,97,116,105,99,83,67), string.char(66,97,110,103,101,114,115), string.char(67,114,101,101,112,115,116,101,114), string.char(68,101,110,107,79,110,101), string.char(70,111,110,100,97,109,101,110,116,111), string.char(70,114,101,100,111,107,97,79,110,101),
	string.char(71,114,101,110,122,101,71,111,116,105,115,99,104), string.char(73,110,100,105,101,70,108,111,119,101,114), string.char(75,97,108,97,109), string.char(76,117,99,107,105,101,115,116,71,117,121), string.char(80,97,116,114,105,99,107,72,97,110,100),
	string.char(80,101,114,109,97,110,101,110,116,77,97,114,107,101,114), string.char(83,112,101,99,105,97,108,69,108,105,116,101),
}

local function resolveTheme(v)
	local baseName = string.char(77,105,100,110,105,103,104,116)
	if type(v) == string.char(115,116,114,105,110,103) and PRESETS[v] then baseName = v
	elseif type(v) == string.char(116,97,98,108,101) and v.Base and PRESETS[v.Base] then baseName = v.Base end
	local t = {}
	for k, c in pairs(PRESETS[baseName]) do t[k] = c end
	if type(v) == string.char(116,97,98,108,101) then
		for k, c in pairs(v) do
			if k ~= string.char(66,97,115,101) and k ~= string.char(71,114,97,100,105,101,110,116) and t[k] ~= nil and typeof(c) == string.char(67,111,108,111,114,51) then
				t[k] = c
			end
		end
		if v.Gradient ~= nil then t.Gradient = v.Gradient end
	end
	return t
end

local Theme = resolveTheme(string.char(77,105,100,110,105,103,104,116))
local groups = {}
local fnGroup = {}
local fontList = {}
local fontScale = 1
local CurrentFont = Enum.Font.GothamMedium
local iconParts = setmetatable({}, { __mode = string.char(107) })

local function scaledFontSize(base)
	return max(8, floor(base * fontScale + 0.5))
end

local function regFont(obj, baseSize)
	obj.TextSize = scaledFontSize(baseSize)
	fontList[#fontList + 1] = { obj, baseSize }
end

local function prune(list)
	local n = 0
	for i = 1, #list do
		local e = list[i]
		if e[1].Parent ~= nil then n += 1; list[n] = e end
	end
	for i = #list, n + 1, -1 do list[i] = nil end
	return list
end

local function tintIcon(holder, color)
	local p = iconParts[holder]
	if not p then return end
	for _, f in ipairs(p.frames) do f.BackgroundColor3 = color end
	for _, s in ipairs(p.strokes) do s.Color = color end
end

local function applyValue(o, prop, v)
	if prop == string.char(95,95,105,99,111,110) then tintIcon(o, v) else o[prop] = v end
end

local function bind(obj, prop, key)
	if type(key) == string.char(102,117,110,99,116,105,111,110) then
		fnGroup[#fnGroup + 1] = { obj, prop, key }
		applyValue(obj, prop, key(Theme))
	else
		local g = groups[key]
		if not g then g = {}; groups[key] = g end
		g[#g + 1] = { obj, prop }
		applyValue(obj, prop, Theme[key])
	end
	return obj
end

local function repaint(keys, animate)
	local budget = 160
	for _, key in ipairs(keys) do
		local g = prune(groups[key] or {})
		groups[key] = g
		local v = Theme[key]
		for i = 1, #g do
			local e = g[i]
			if animate and budget > 0 and e[2] ~= string.char(95,95,105,99,111,110) then
				budget -= 1
				Anim.to(e[1], { [e[2]] = v }, 0.35)
			else
				applyValue(e[1], e[2], v)
			end
		end
	end
	prune(fnGroup)
	for i = 1, #fnGroup do
		local e = fnGroup[i]
		applyValue(e[1], e[2], e[3](Theme))
	end
end

local function setTheme(t)
	for _, k in ipairs(THEME_KEYS) do Theme[k] = t[k] end
	Theme.Gradient = t.Gradient
end

local function applyGradient(frame, theme)
	local g = frame:FindFirstChild(string.char(95,116,104,101,109,101,71,114,97,100))
	if theme.Gradient then
		if not g then
			g = new(string.char(85,73,71,114,97,100,105,101,110,116), { Name = string.char(95,116,104,101,109,101,71,114,97,100) }, frame)
		end
		g.Color = ColorSequence.new(theme.Gradient.A, theme.Gradient.B)
		g.Rotation = theme.Gradient.Rotation or 90
	elseif g then
		g:Destroy()
	end
end

local function text(parent, str, size, key, align)
	local base = size or 13
	local l = new(string.char(84,101,120,116,76,97,98,101,108), {
		BackgroundTransparency = 1, Text = str or "", Font = CurrentFont,
		TextXAlignment = align or Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, parent)
	regFont(l, base)
	bind(l, string.char(84,101,120,116,67,111,108,111,114,51), key or string.char(84,101,120,116))
	return l
end

local Icons = { cache = {}, dir = string.char(83,101,109,101,115,116,97,95,105,99,111,110,115) }
local ICON_URL = string.char(104,116,116,112,115,58,47,47,117,110,112,107,103,46,99,111,109,47,108,117,99,105,100,101,45,115,116,97,116,105,99,47,105,99,111,110,115,47,37,115,46,115,118,103)

local function bezier(pts, x0, y0, x1, y1, x2, y2, x3, y3)
	local l = sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2) + sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) + sqrt((x3 - x2) ^ 2 + (y3 - y2) ^ 2)
	local n = clamp(ceil(l / 4), 3, 10)
	for i = 1, n do
		local t, u = i / n, 1 - i / n
		pts[#pts + 1] = {
			u * u * u * x0 + 3 * u * u * t * x1 + 3 * u * t * t * x2 + t * t * t * x3,
			u * u * u * y0 + 3 * u * u * t * y1 + 3 * u * t * t * y2 + t * t * t * y3,
		}
	end
end

local function arc(pts, x1, y1, rx, ry, phi, fa, fs, x2, y2)
	if rx == 0 or ry == 0 or (x1 == x2 and y1 == y2) then pts[#pts + 1] = { x2, y2 }; return end
	rx, ry = abs(rx), abs(ry)
	local p = rad(phi)
	local c, s = cos(p), sin(p)
	local dx, dy = (x1 - x2) / 2, (y1 - y2) / 2
	local x1p, y1p = c * dx + s * dy, -s * dx + c * dy
	local lam = x1p ^ 2 / rx ^ 2 + y1p ^ 2 / ry ^ 2
	if lam > 1 then local k = sqrt(lam); rx, ry = rx * k, ry * k end
	local num = rx ^ 2 * ry ^ 2 - rx ^ 2 * y1p ^ 2 - ry ^ 2 * x1p ^ 2
	local den = rx ^ 2 * y1p ^ 2 + ry ^ 2 * x1p ^ 2
	local co = sqrt(max(0, num / den))
	if fa == fs then co = -co end
	local cxp, cyp = co * rx * y1p / ry, -co * ry * x1p / rx
	local cx = c * cxp - s * cyp + (x1 + x2) / 2
	local cy = s * cxp + c * cyp + (y1 + y2) / 2
	local function ang(ux, uy, vx, vy) return atan2(ux * vy - uy * vx, ux * vx + uy * vy) end
	local th1 = ang(1, 0, (x1p - cxp) / rx, (y1p - cyp) / ry)
	local dth = ang((x1p - cxp) / rx, (y1p - cyp) / ry, (-x1p - cxp) / rx, (-y1p - cyp) / ry)
	if fs == 0 and dth > 0 then dth -= 2 * math.pi
	elseif fs == 1 and dth < 0 then dth += 2 * math.pi end
	local n = clamp(ceil(abs(dth) * sqrt(max(rx, ry))), 4, 24)
	for i = 1, n do
		local t = th1 + dth * i / n
		pts[#pts + 1] = {
			c * rx * cos(t) - s * ry * sin(t) + cx,
			s * rx * cos(t) + c * ry * sin(t) + cy,
		}
	end
end

local function parsePath(d)
	local paths, cur = {}, nil
	local pos, cx, cy, sx, sy, lcx, lcy, prev, cmd = 1, 0, 0, 0, 0, 0, 0, nil, nil
	local function skip() pos = d:find(string.char(91,94,37,115,44,93), pos) or (#d + 1) end
	local function num()
		skip()
		local s, e = d:find(string.char(94,91,45,43,93,63,37,100,42,37,46,63,37,100,43), pos)
		if not s then error(string.char(110,117,109,98,101,114,32,101,120,112,101,99,116,101,100)) end
		pos = e + 1
		return tonumber(d:sub(s, e))
	end
	local function flag() skip(); local c = d:sub(pos, pos); pos += 1; return c == string.char(49) end
	local function ensure()
		if not cur then cur = { pts = { { cx, cy } }, closed = false }; paths[#paths + 1] = cur end
		return cur.pts
	end
	while true do
		skip()
		if pos > #d then break end
		local ch = d:sub(pos, pos)
		if ch:match(string.char(37,97)) then cmd = ch; pos += 1 end
		if not cmd then error(string.char(110,111,32,99,111,109,109,97,110,100)) end
		if cmd == string.char(90) or cmd == string.char(122) then
			if cur then cur.closed = true end
			cx, cy, cur, prev, cmd = sx, sy, nil, string.char(90), nil
		else
			local rel = cmd == cmd:lower()
			local C = cmd:upper()
			local ox, oy = rel and cx or 0, rel and cy or 0
			if C == string.char(77) then
				cx, cy = num() + ox, num() + oy
				sx, sy = cx, cy
				cur = nil; ensure(); prev = string.char(77)
				cmd = rel and string.char(108) or string.char(76)
			elseif C == string.char(76) then
				local p = ensure(); cx, cy = num() + ox, num() + oy
				p[#p + 1] = { cx, cy }; prev = string.char(76)
			elseif C == string.char(72) then
				local p = ensure(); cx = num() + ox
				p[#p + 1] = { cx, cy }; prev = string.char(72)
			elseif C == string.char(86) then
				local p = ensure(); cy = num() + oy
				p[#p + 1] = { cx, cy }; prev = string.char(86)
			elseif C == string.char(67) or C == string.char(83) then
				local p = ensure()
				local x1, y1
				if C == string.char(67) then x1, y1 = num() + ox, num() + oy
				elseif prev == string.char(67) or prev == string.char(83) then x1, y1 = 2 * cx - lcx, 2 * cy - lcy
				else x1, y1 = cx, cy end
				local x2, y2 = num() + ox, num() + oy
				local x, y = num() + ox, num() + oy
				bezier(p, cx, cy, x1, y1, x2, y2, x, y)
				lcx, lcy, cx, cy, prev = x2, y2, x, y, C
			elseif C == string.char(81) or C == string.char(84) then
				local p = ensure()
				local qx, qy
				if C == string.char(81) then qx, qy = num() + ox, num() + oy
				elseif prev == string.char(81) or prev == string.char(84) then qx, qy = 2 * cx - lcx, 2 * cy - lcy
				else qx, qy = cx, cy end
				local x, y = num() + ox, num() + oy
				bezier(p, cx, cy, cx + 2 / 3 * (qx - cx), cy + 2 / 3 * (qy - cy), x + 2 / 3 * (qx - x), y + 2 / 3 * (qy - y), x, y)
				lcx, lcy, cx, cy, prev = qx, qy, x, y, C
			elseif C == string.char(65) then
				local p = ensure()
				local rx, ry, phi = num(), num(), num()
				local fa, fs = flag(), flag()
				local x, y = num() + ox, num() + oy
				arc(p, cx, cy, rx, ry, phi, fa and 1 or 0, fs and 1 or 0, x, y)
				cx, cy, prev = x, y, string.char(65)
			else
				error(string.char(117,110,115,117,112,112,111,114,116,101,100,32,99,111,109,109,97,110,100,32) .. cmd)
			end
		end
	end
	return paths
end

local function simplify(pts, eps)
	local n = #pts
	if n < 3 then return pts end
	local keep = { [1] = true, [n] = true }
	local function rec(i, j)
		local ax, ay, bx, by = pts[i][1], pts[i][2], pts[j][1], pts[j][2]
		local dx, dy = bx - ax, by - ay
		local l2 = dx * dx + dy * dy
		local md, mi = 0, nil
		for k = i + 1, j - 1 do
			local px, py = pts[k][1], pts[k][2]
			local dist
			if l2 == 0 then dist = sqrt((px - ax) ^ 2 + (py - ay) ^ 2)
			else dist = abs(dx * (ay - py) - (ax - px) * dy) / sqrt(l2) end
			if dist > md then md, mi = dist, k end
		end
		if mi and md > eps then keep[mi] = true; rec(i, mi); rec(mi, j) end
	end
	rec(1, n)
	local out = {}
	for i = 1, n do if keep[i] then out[#out + 1] = pts[i] end end
	return out
end

local function buildTemplate(svg)
	local th = tonumber(svg:match(string.char(115,116,114,111,107,101,37,45,119,105,100,116,104,61,34,40,91,37,100,37,46,93,43,41,34))) or 2
	local root = new(string.char(70,114,97,109,101), { Name = string.char(73,99,111,110,84,112,108), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromOffset(24, 24) })
	local white = Color3.new(1, 1, 1)

	local function seg(ax, ay, bx, by)
		local dx, dy = bx - ax, by - ay
		local f = new(string.char(70,114,97,109,101), {
			AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(sqrt(dx * dx + dy * dy) + th, th),
			Position = UDim2.fromOffset((ax + bx) / 2, (ay + by) / 2), Rotation = deg(atan2(dy, dx)),
			BackgroundColor3 = white, BorderSizePixel = 0, Active = false,
		}, root)
		new(string.char(85,73,67,111,114,110,101,114), { CornerRadius = UDim.new(0.5, 0) }, f)
	end

	local function poly(pts, closed)
		pts = simplify(pts, 0.15)
		if closed and #pts > 2 then
			pts = table.clone(pts); pts[#pts + 1] = pts[1]
		end
		if #pts == 1 then pts = { pts[1], pts[1] } end
		for i = 1, #pts - 1 do seg(pts[i][1], pts[i][2], pts[i + 1][1], pts[i + 1][2]) end
	end

	local function native(cx, cy, w, h, cr, ellipse)
		local f = new(string.char(70,114,97,109,101), {
			AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, BorderSizePixel = 0, Active = false,
			Size = UDim2.fromOffset(max(w - th, 0), max(h - th, 0)), Position = UDim2.fromOffset(cx, cy),
		}, root)
		if ellipse then new(string.char(85,73,67,111,114,110,101,114), { CornerRadius = UDim.new(0.5, 0) }, f)
		elseif cr - th / 2 > 0.3 then new(string.char(85,73,67,111,114,110,101,114), { CornerRadius = UDim.new(0, cr - th / 2) }, f) end
		local s = new(string.char(85,73,83,116,114,111,107,101), { Color = white, Thickness = th, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
		s.LineJoinMode = Enum.LineJoinMode.Round
	end

	local function attrsOf(s)
		local t = {}
		for k, v in s:gmatch(string.char(40,91,37,119,37,45,93,43,41,61,34,40,91,94,34,93,42,41,34)) do t[k] = v end
		return t
	end
	local function nums(s)
		local out = {}
		for n in tostring(s):gmatch(string.char(91,45,43,93,63,37,100,42,37,46,63,37,100,43)) do out[#out + 1] = tonumber(n) end
		return out
	end

	for tag, a in svg:gmatch(string.char(60,40,37,97,43,41,37,115,40,91,94,62,93,45,41,47,63,62)) do
		local at = attrsOf(a)
		local function n(k, d) return tonumber(at[k]) or d or 0 end
		if tag == string.char(112,97,116,104) and at.d then
			local ok, subs = pcall(parsePath, at.d)
			if ok then for _, s in ipairs(subs) do poly(s.pts, s.closed) end end
		elseif tag == string.char(108,105,110,101) then
			poly({ { n(string.char(120,49)), n(string.char(121,49)) }, { n(string.char(120,50)), n(string.char(121,50)) } }, false)
		elseif (tag == string.char(112,111,108,121,108,105,110,101) or tag == string.char(112,111,108,121,103,111,110)) and at.points then
			local v, pts = nums(at.points), {}
			for i = 1, #v - 1, 2 do pts[#pts + 1] = { v[i], v[i + 1] } end
			poly(pts, tag == string.char(112,111,108,121,103,111,110))
		elseif tag == string.char(114,101,99,116) then
			local w, h = n(string.char(119,105,100,116,104)), n(string.char(104,101,105,103,104,116))
			native(n(string.char(120)) + w / 2, n(string.char(121)) + h / 2, w, h, min(n(string.char(114,120), n(string.char(114,121))), w / 2, h / 2), false)
		elseif tag == string.char(99,105,114,99,108,101) then
			local r = n(string.char(114)); native(n(string.char(99,120)), n(string.char(99,121)), r * 2, r * 2, 0, true)
		elseif tag == string.char(101,108,108,105,112,115,101) then
			native(n(string.char(99,120)), n(string.char(99,121)), n(string.char(114,120)) * 2, n(string.char(114,121)) * 2, 0, true)
		end
	end
	new(string.char(85,73,83,99,97,108,101), { Scale = 1 }, root)
	return root
end

function Icons.get(name)
	local c = Icons.cache[name]
	if c ~= nil then return c or nil end
	local safe = (name:gsub(string.char(91,94,37,119,37,45,95,93), string.char(95)))
	local path = Icons.dir .. string.char(47) .. safe .. string.char(46,115,118,103)
	local svg
	if isfile and readfile and isfile(path) then
		pcall(function() svg = readfile(path) end)
	end
	if not svg or not svg:find(string.char(60,115,118,103)) then
		local url = name:find(string.char(94,104,116,116,112,115,63,58,47,47)) and name or ICON_URL:format(name)
		local ok, res = pcall(game.HttpGet, game, url)
		if ok and type(res) == string.char(115,116,114,105,110,103) and res:find(string.char(60,115,118,103)) then
			svg = res
			if writefile then
				pcall(function()
					if makefolder and isfolder and not isfolder(Icons.dir) then makefolder(Icons.dir) end
					writefile(path, svg)
				end)
			end
		end
	end
	local tpl = false
	if svg then
		local ok, built = pcall(buildTemplate, svg)
		if ok then tpl = built end
	end
	Icons.cache[name] = tpl
	return tpl or nil
end

function Icons.make(parent, name, size, key)
	local holder = new(string.char(70,114,97,109,101), {
		Name = string.char(73,99,111,110,95) .. tostring(name), BackgroundTransparency = 1, BorderSizePixel = 0,
		Size = UDim2.fromOffset(size, size), Active = false,
	}, parent)
	bind(holder, string.char(95,95,105,99,111,110), key or string.char(68,105,109))
	task.spawn(function()
		local tpl = Icons.get(name)
		if not tpl or not holder.Parent then return end
		local c = tpl:Clone()
		c.UIScale.Scale = size / 24
		c.Parent = holder
		local frames, strokes = {}, {}
		for _, d in ipairs(c:GetDescendants()) do
			if d:IsA(string.char(70,114,97,109,101)) and d.BackgroundTransparency < 1 then frames[#frames + 1] = d
			elseif d:IsA(string.char(85,73,83,116,114,111,107,101)) then strokes[#strokes + 1] = d end
		end
		iconParts[holder] = { frames = frames, strokes = strokes }
		local k = key or string.char(68,105,109)
		tintIcon(holder, type(k) == string.char(102,117,110,99,116,105,111,110) and k(Theme) or Theme[k])
	end)
	return holder
end

local function checkKey(ks, key)
	if not key or key == "" then return false, string.char(69,110,116,101,114,32,97,32,107,101,121) end
	if ks.Provider == string.char(108,117,97,114,109,111,114) then
		if not ks.ScriptId then return false, string.char(77,105,115,115,105,110,103,32,83,99,114,105,112,116,73,100,32,105,110,32,75,101,121,83,121,115,116,101,109) end
		if not ks._lib then
			local ok, lib = pcall(function() return loadstring(game:HttpGet(LUARMOR_LIB))() end)
			if not ok or type(lib) ~= string.char(116,97,98,108,101) then return false, string.char(67,111,117,108,100,32,110,111,116,32,108,111,97,100,32,76,117,97,114,109,111,114,32,108,105,98,114,97,114,121) end
			lib.script_id = ks.ScriptId
			ks._lib = lib
		end
		local lib = ks._lib
		pcall(function() getgenv().script_key = key end)
		local ok, status = pcall(lib.check_key, key)
		if not ok or type(status) ~= string.char(116,97,98,108,101) then return false, string.char(76,117,97,114,109,111,114,32,99,104,101,99,107,32,102,97,105,108,101,100) end
		if status.code == string.char(75,69,89,95,86,65,76,73,68) then
			ks._status = status
			return true, string.char(75,101,121,32,97,99,99,101,112,116,101,100)
		end
		local map = {
			KEY_INCORRECT = string.char(73,110,118,97,108,105,100,32,107,101,121),
			KEY_HWID_LOCKED = string.char(75,101,121,32,105,115,32,108,111,99,107,101,100,32,116,111,32,97,110,111,116,104,101,114,32,100,101,118,105,99,101,46),
			KEY_EXPIRED = string.char(84,104,105,115,32,107,101,121,32,104,97,115,32,101,120,112,105,114,101,100),
			KEY_BANNED = string.char(84,104,105,115,32,107,101,121,32,105,115,32,98,97,110,110,101,100),
		}
		return false, map[status.code] or status.message or (string.char(69,114,114,111,114,58,32) .. tostring(status.code))
	end
	if ks.Validate then
		local ok, res, msg = pcall(ks.Validate, key)
		if not ok then return false, string.char(86,97,108,105,100,97,116,105,111,110,32,101,114,114,111,114) end
		return res == true, msg or (res and string.char(75,101,121,32,97,99,99,101,112,116,101,100) or string.char(73,110,118,97,108,105,100,32,107,101,121))
	end
	if ks.Keys then
		for _, k in ipairs(ks.Keys) do
			if k == key then return true, string.char(75,101,121,32,97,99,99,101,112,116,101,100) end
		end
		return false, string.char(73,110,118,97,108,105,100,32,107,101,121)
	end
	if ks.Url then
		local okReq, body = pcall(game.HttpGet, game, ks.Url:format(HttpService:UrlEncode(key)))
		if not okReq then return false, string.char(67,111,117,108,100,32,110,111,116,32,114,101,97,99,104,32,107,101,121,32,115,101,114,118,101,114) end
		if ks.Check then
			local ok, res = pcall(ks.Check, body)
			local good = ok and res == true
			return good, good and string.char(75,101,121,32,97,99,99,101,112,116,101,100) or string.char(73,110,118,97,108,105,100,32,107,101,121)
		end
		local ok, data = pcall(HttpService.JSONDecode, HttpService, body)
		if ok and type(data) == string.char(116,97,98,108,101) then
			local good = data.valid == true or data.success == true
			return good, data.message or (good and string.char(75,101,121,32,97,99,99,101,112,116,101,100) or string.char(73,110,118,97,108,105,100,32,107,101,121))
		end
		local good = body == string.char(118,97,108,105,100) or body == string.char(116,114,117,101)
		return good, good and string.char(75,101,121,32,97,99,99,101,112,116,101,100) or string.char(73,110,118,97,108,105,100,32,107,101,121)
	end
	return false, string.char(78,111,32,107,101,121,32,112,114,111,118,105,100,101,114,32,99,111,110,102,105,103,117,114,101,100)
end

local function makeRow(Tab, h, name, noBg)
	local Win = Tab.Win
	Tab.Count += 1
	local f = new(string.char(70,114,97,109,101), { Size = UDim2.new(1, 0, 0, h), BorderSizePixel = 0, LayoutOrder = Tab.Count }, Tab.page)
	if noBg then
		f.BackgroundTransparency = 1
	else
		bind(f, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(73,116,101,109))
		Win._corners[#Win._corners + 1] = cornerOf(f, Win.Radius)
		local s = new(string.char(85,73,83,116,114,111,107,101), { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Transparency = Win.Borders and 0.3 or 1 }, f)
		bind(s, string.char(67,111,108,111,114), string.char(76,105,110,101))
		Win._strokes[#Win._strokes + 1] = s
	end
	local item = { frame = f, name = (name or ""):lower(), tab = Tab }
	Win.Items[#Win.Items + 1] = item
	Tab.Items[#Tab.Items + 1] = item
	return f, item
end

local function rowIcon(f, name, size, yOff)
	size = size or 18
	if not name then return 12 end
	local ic = Icons.make(f, name, size, string.char(68,105,109))
	ic.AnchorPoint = Vector2.new(0, 0.5)
	ic.Position = yOff and UDim2.fromOffset(12, yOff) or UDim2.new(0, 12, 0.5, 0)
	return 12 + size + 10
end

local function thumb(f, image, x, y, size)
	local img = new(string.char(73,109,97,103,101,76,97,98,101,108), {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Active = false,
		Image = image, ScaleType = Enum.ScaleType.Crop,
	}, f)
	cornerOf(img, 5)
	bind(img, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(80,97,110,101,108))
	return img
end

local function pressable(f)
	local sc = new(string.char(85,73,83,99,97,108,101), {}, f)
	local hit = new(string.char(84,101,120,116,66,117,116,116,111,110), {
		Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Active = true,
		Size = UDim2.fromScale(1, 1), ZIndex = f.ZIndex,
	}, f)
	local function squish(target)
		Anim.spring(sc, target, function(v) sc.Scale = v end, sc.Scale)
	end
	hit.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then squish(0.97) end
	end)
	hit.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then squish(1) end
	end)
	return hit
end

local function dragTo(hitFrame, onX)
	hitFrame.InputBegan:Connect(function(i)
		local ut = i.UserInputType
		if ut ~= Enum.UserInputType.MouseButton1 and ut ~= Enum.UserInputType.Touch then return end
		onX(i.Position.X)
		local mv, up
		mv = UIS.InputChanged:Connect(function(m)
			if m.UserInputType == Enum.UserInputType.MouseMovement or m.UserInputType == Enum.UserInputType.Touch then
				onX(m.Position.X)
			end
		end)
		up = UIS.InputEnded:Connect(function(e)
			if e.UserInputType == ut then mv:Disconnect(); up:Disconnect() end
		end)
	end)
end

local function dragXY(hitFrame, onXY)
	hitFrame.InputBegan:Connect(function(i)
		local ut = i.UserInputType
		if ut ~= Enum.UserInputType.MouseButton1 and ut ~= Enum.UserInputType.Touch then return end
		onXY(i.Position.X, i.Position.Y)
		local mv, up
		mv = UIS.InputChanged:Connect(function(m)
			if m.UserInputType == Enum.UserInputType.MouseMovement or m.UserInputType == Enum.UserInputType.Touch then
				onXY(m.Position.X, m.Position.Y)
			end
		end)
		up = UIS.InputEnded:Connect(function(e)
			if e.UserInputType == ut then mv:Disconnect(); up:Disconnect() end
		end)
	end)
end

function Semesta:CreateWindow(cfg)
	cfg = cfg or {}
	local W, H = 580, 390
	if typeof(cfg.Size) == string.char(86,101,99,116,111,114,50) then W, H = cfg.Size.X, cfg.Size.Y end
	local title = cfg.Title or string.char(83,101,109,101,115,116,97)
	local saveName = cfg.SaveName or string.char(83,101,109,101,115,116,97)
	local guiName = cfg.GuiName or string.char(83,101,109,101,115,116,97)
	local conns = {}
	local function keep(c) conns[#conns + 1] = c; return c end

	local Win = {
		Tabs = {}, Items = {}, Flags = {}, ActiveTab = nil,
		Layout = cfg.Layout == string.char(84,111,112,98,97,114) and string.char(84,111,112,98,97,114) or string.char(83,105,100,101,98,97,114),
		Collapsed = false, Minimized = false, Visible = false, Unlocked = false,
		Radius = cfg.Radius or 20, Borders = cfg.Borders ~= false,
		W = W, H = H, _corners = {}, _strokes = {}, _closers = {},
		_bgOpacity = 1, _scale = 1,
	}

	if isfile and readfile then
		pcall(function()
			local p = saveName .. string.char(46,106,115,111,110)
			if isfile(p) then Win.Flags = HttpService:JSONDecode(readfile(p)) end
		end)
	end
	local function getFlag(name, default)
		if name and Win.Flags[name] ~= nil then return Win.Flags[name] end
		return default
	end
	local saveQueued = false
	local function queueSave()
		if not writefile or saveQueued then return end
		saveQueued = true
		task.delay(0.6, function()
			saveQueued = false
			pcall(writefile, saveName .. string.char(46,106,115,111,110), HttpService:JSONEncode(Win.Flags))
		end)
	end
	local function setFlag(name, v)
		if not name then return end
		Win.Flags[name] = v
		queueSave()
	end
	function Win:GetFlag(n, d) return getFlag(n, d) end
	function Win:SetFlag(n, v) setFlag(n, v) end
	function Win:AddCloser(fn) Win._closers[#Win._closers + 1] = fn end

	
	local regs = {}
	function Win:_reg(flag, default, setter)
		regs[#regs + 1] = { flag = flag, default = default, set = setter }
	end
	function Win:ResetConfig()
		Win.Flags = {}
		for _, r in ipairs(regs) do safeCall(r.set, r.default) end
		Win:SetLayout(string.char(83,105,100,101,98,97,114))
		queueSave()
	end

	local host
	local okH, hh = pcall(function() return gethui and gethui() end)
	if okH and hh then host = hh end
	if not host then
		local okC, cg = pcall(function() return game:GetService(string.char(67,111,114,101,71,117,105)) end)
		host = okC and cg or LocalPlayer:WaitForChild(string.char(80,108,97,121,101,114,71,117,105))
	end
	local oldGui = host:FindFirstChild(guiName)
	if oldGui then oldGui:Destroy() end
	local gui = new(string.char(83,99,114,101,101,110,71,117,105), {
		Name = guiName, ResetOnSpawn = false, IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
	})
	if not pcall(function() gui.Parent = host end) or not gui.Parent then
		gui.Parent = LocalPlayer:WaitForChild(string.char(80,108,97,121,101,114,71,117,105))
	end
	Win.Gui = gui

	local main = new(string.char(67,97,110,118,97,115,71,114,111,117,112), {
		Name = string.char(77,97,105,110), AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0.5, -W / 2, 0.5, -H / 2),
		Size = UDim2.fromOffset(W, H), BorderSizePixel = 0, Visible = false, GroupTransparency = 0,
	}, gui)
	bind(main, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(66,103))
	Win._corners[#Win._corners + 1] = cornerOf(main, Win.Radius)
	local mainStroke = new(string.char(85,73,83,116,114,111,107,101), { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Transparency = Win.Borders and 0 or 1 }, main)
	bind(mainStroke, string.char(67,111,108,111,114), string.char(76,105,110,101))
	Win._strokes[#Win._strokes + 1] = mainStroke
	local mainScale = new(string.char(85,73,83,99,97,108,101), { Scale = 1 }, main)
	Win.Main = main

	local header = new(string.char(70,114,97,109,101), { Name = string.char(72,101,97,100,101,114), Size = UDim2.new(1, 0, 0, HEAD_H), BackgroundTransparency = 1, Active = true }, main)
	local hdiv = new(string.char(70,114,97,109,101), { Position = UDim2.new(0, 0, 0, HEAD_H), Size = UDim2.new(1, 0, 0, 1), BorderSizePixel = 0 }, main)
	bind(hdiv, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(76,105,110,101))

	local hx = 14
	if cfg.Icon then
		local ic = Icons.make(header, cfg.Icon, 18, string.char(84,101,120,116))
		ic.AnchorPoint = Vector2.new(0, 0.5); ic.Position = UDim2.new(0, hx, 0.5, 0)
		hx += 26
	end
	local titleL = text(header, title, 14, string.char(84,101,120,116))
	titleL.Font = Enum.Font.GothamBold
	titleL.Position = UDim2.fromOffset(hx, 0)
	titleL.Size = UDim2.new(1, -hx - 135, 1, 0)

	local layout 
	local dragging, dragStart, startPos = false, nil, nil

	
	local function viewport()
		local cam = workspace.CurrentCamera
		return cam and cam.ViewportSize or Vector2.new(1920, 1080)
	end
	local function clampMain(pos, scale)
		local vp = viewport()
		local s = scale or (mainScale.Scale > 0 and mainScale.Scale or 1)
		local w = W * s
		local h = (Win.Minimized and HEAD_H or H) * s
		local x = pos.X.Scale * vp.X + pos.X.Offset
		local y = pos.Y.Scale * vp.Y + pos.Y.Offset
		x = min(max(x, 0), math.max(0, vp.X - w))
		y = min(max(y, 0), math.max(0, vp.Y - h))
		return UDim2.fromOffset(x, y)
	end
	local function leftTop()
		local vp = viewport()
		return Vector2.new(main.Position.X.Scale * vp.X + main.Position.X.Offset,
			main.Position.Y.Scale * vp.Y + main.Position.Y.Offset)
	end
	Win._clampMain = function() main.Position = clampMain(main.Position) end

	
	local MIN_W, MIN_H = 380, 240
	local DEF_W, DEF_H = W, H
	local resizeHandle = new(string.char(84,101,120,116,66,117,116,116,111,110), {
		Name = string.char(82,101,115,105,122,101,72,97,110,100,108,101), Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Active = true,
		AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 0, 1, 0), Size = UDim2.fromOffset(30, 30), ZIndex = 5,
	}, main)
	local gripDots = {}
	for _, p in ipairs({ { 10, 24 }, { 16, 24 }, { 22, 24 }, { 16, 18 }, { 22, 18 }, { 22, 12 } }) do
		local d = new(string.char(70,114,97,109,101), {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(p[1], p[2]),
			Size = UDim2.fromOffset(4, 4), BorderSizePixel = 0,
		}, resizeHandle)
		cornerOf(d, 2)
		bind(d, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(68,105,109))
		gripDots[#gripDots + 1] = d
	end
	resizeHandle.MouseEnter:Connect(function()
		for _, d in ipairs(gripDots) do d.BackgroundColor3 = Theme.Accent end
	end)
	resizeHandle.MouseLeave:Connect(function()
		for _, d in ipairs(gripDots) do d.BackgroundColor3 = Theme.Dim end
	end)

	
	function Win:SetSize(w, h)
		local vp = viewport()
		local s = mainScale.Scale > 0 and mainScale.Scale or 1
		local lt = leftTop()
		W = min(max(tonumber(w) or W, MIN_W), math.max(MIN_W, (vp.X - lt.X) / s))
		H = min(max(tonumber(h) or H, MIN_H), math.max(MIN_H, (vp.Y - lt.Y) / s))
		main.Size = UDim2.fromOffset(W, Win.Minimized and HEAD_H or H)
		main.Position = clampMain(main.Position)
		Win.W, Win.H = W, H
		if Win._sizeW then Win._sizeW.Set(nil, W, true) end
		if Win._sizeH then Win._sizeH.Set(nil, H, true) end
		setFlag(string.char(87,105,110,87,105,100,116,104), W)
		setFlag(string.char(87,105,110,72,101,105,103,104,116), H)
	end

	local resizing, rStart, rSize = false, nil, nil
	resizeHandle.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			resizing = true; rStart = i.Position; rSize = Vector2.new(W, H)
		end
	end)
	keep(UIS.InputChanged:Connect(function(i)
		if not resizing then return end
		if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
		local s = mainScale.Scale > 0 and mainScale.Scale or 1
		local d = (i.Position - rStart) / s
		Win:SetSize(rSize.X + d.X, rSize.Y + d.Y)
	end))
	keep(UIS.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			if resizing then resizing = false; layout(false) end
		end
	end))
	header.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging, dragStart, startPos = true, i.Position, main.Position
		end
	end)
	keep(UIS.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = (i.Position - dragStart) / mainScale.Scale
			main.Position = clampMain(startPos + UDim2.fromOffset(d.X, d.Y))
		end
	end))
	keep(UIS.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
	end))

	local function hbtn(offX, iconName, fn)
		local b = new(string.char(84,101,120,116,66,117,116,116,111,110), {
			Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Active = true,
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, offX, 0.5, 0), Size = UDim2.fromOffset(28, 28),
		}, header)
		local ic = Icons.make(b, iconName, 16, string.char(68,105,109))
		ic.AnchorPoint = Vector2.new(0.5, 0.5); ic.Position = UDim2.fromScale(0.5, 0.5)
		b.MouseButton1Click:Connect(fn)
		return b
	end
	hbtn(-10, string.char(120), function() Win:Toggle(false) end)

	
	local minBtn = new(string.char(84,101,120,116,66,117,116,116,111,110), {
		Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Active = true,
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -40, 0.5, 0), Size = UDim2.fromOffset(28, 28),
	}, header)
	local minIconMinus = Icons.make(minBtn, string.char(109,105,110,117,115), 16, string.char(68,105,109))
	minIconMinus.AnchorPoint = Vector2.new(0.5, 0.5); minIconMinus.Position = UDim2.fromScale(0.5, 0.5)
	local minIconMax = Icons.make(minBtn, string.char(115,113,117,97,114,101), 14, string.char(68,105,109))
	minIconMax.AnchorPoint = Vector2.new(0.5, 0.5); minIconMax.Position = UDim2.fromScale(0.5, 0.5)
	minIconMax.Visible = false
	minBtn.MouseButton1Click:Connect(function() Win:Minimize() end)

	
	local function navBtn(offX, iconName, mode)
		local b = new(string.char(84,101,120,116,66,117,116,116,111,110), {
			Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Active = true,
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, offX, 0.5, 0), Size = UDim2.fromOffset(28, 28),
		}, header)
		local ic = Icons.make(b, iconName, 16, function(T)
			return Win.Layout == mode and T.Accent or T.Dim
		end)
		ic.AnchorPoint = Vector2.new(0.5, 0.5); ic.Position = UDim2.fromScale(0.5, 0.5)
		b.MouseButton1Click:Connect(function() Win:SetLayout(mode) end)
		return b
	end
	navBtn(-70, string.char(112,97,110,101,108,45,108,101,102,116), string.char(83,105,100,101,98,97,114))
	navBtn(-100, string.char(112,97,110,101,108,45,116,111,112), string.char(84,111,112,98,97,114))

	local body = new(string.char(70,114,97,109,101), {
		Name = string.char(66,111,100,121), Position = UDim2.fromOffset(0, HEAD_H + 1), Size = UDim2.new(1, 0, 1, -(HEAD_H + 1)),
		BackgroundTransparency = 1, BorderSizePixel = 0,
	}, main)
	local sideBg = new(string.char(70,114,97,109,101), { Size = UDim2.new(0, SIDE_W, 1, 0), BorderSizePixel = 0 }, body)
	bind(sideBg, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(80,97,110,101,108))
	local indicator = new(string.char(70,114,97,109,101), { Size = UDim2.fromOffset(0, 0), BorderSizePixel = 0 }, body)
	bind(indicator, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(65,99,99,101,110,116))
	cornerOf(indicator, 8)
	local tabHolder = new(string.char(83,99,114,111,108,108,105,110,103,70,114,97,109,101), {
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.XY,
		ScrollingDirection = Enum.ScrollingDirection.XY,
	}, body)
	local tabList = new(string.char(85,73,76,105,115,116,76,97,121,111,117,116), { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, tabHolder)

	local collapseBtn = new(string.char(84,101,120,116,66,117,116,116,111,110), {
		Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Active = true, AnchorPoint = Vector2.new(0, 1),
	}, body)
	local colIcL = Icons.make(collapseBtn, string.char(99,104,101,118,114,111,110,45,108,101,102,116), 16, string.char(68,105,109))
	colIcL.AnchorPoint = Vector2.new(0.5, 0.5); colIcL.Position = UDim2.fromScale(0.5, 0.5)
	local colIcR = Icons.make(collapseBtn, string.char(99,104,101,118,114,111,110,45,114,105,103,104,116), 16, string.char(68,105,109))
	colIcR.AnchorPoint = Vector2.new(0.5, 0.5); colIcR.Position = UDim2.fromScale(0.5, 0.5); colIcR.Visible = false

	local sideLine = new(string.char(70,114,97,109,101), { Size = UDim2.new(0, 1, 1, 0), BorderSizePixel = 0 }, body)
	bind(sideLine, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(76,105,110,101))
	local content = new(string.char(70,114,97,109,101), { BackgroundTransparency = 1, BorderSizePixel = 0 }, body)

	local searchBox = new(string.char(70,114,97,109,101), { Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -24, 0, 30), BorderSizePixel = 0 }, content)
	bind(searchBox, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(73,116,101,109))
	cornerOf(searchBox, 8)
	local sStroke = new(string.char(85,73,83,116,114,111,107,101), { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Transparency = 0.3 }, searchBox)
	bind(sStroke, string.char(67,111,108,111,114), string.char(76,105,110,101))
	local sIc = Icons.make(searchBox, string.char(115,101,97,114,99,104), 15, string.char(68,105,109))
	sIc.AnchorPoint = Vector2.new(0, 0.5); sIc.Position = UDim2.new(0, 10, 0.5, 0)
	local search = new(string.char(84,101,120,116,66,111,120), {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(32, 0), Size = UDim2.new(1, -40, 1, 0),
		Text = "", PlaceholderText = string.char(83,101,97,114,99,104,32,116,104,105,115,32,116,97,98,46,46,46), TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false, Font = CurrentFont,
	}, searchBox)
	regFont(search, 13)
	bind(search, string.char(84,101,120,116,67,111,108,111,114,51), string.char(84,101,120,116))
	bind(search, string.char(80,108,97,99,101,104,111,108,100,101,114,67,111,108,111,114,51), string.char(68,105,109))

	local pages = new(string.char(70,114,97,109,101), { Position = UDim2.fromOffset(12, 48), Size = UDim2.new(1, -24, 1, -58), BackgroundTransparency = 1, BorderSizePixel = 0 }, content)

	
	local IK = { x = {}, y = {}, w = {}, h = {} }
	local function moveIndicator(tab, instant)
		local b = tab and tab.btn
		if not b or not b.Parent then return end
		local s = mainScale.Scale > 0 and mainScale.Scale or 1
		local o = body.AbsolutePosition
		local x = (b.AbsolutePosition.X - o.X) / s
		local y = (b.AbsolutePosition.Y - o.Y) / s
		local w = b.AbsoluteSize.X / s
		local h = b.AbsoluteSize.Y / s
		if instant then
			indicator.Position = UDim2.fromOffset(x, y)
			indicator.Size = UDim2.fromOffset(w, h)
			return
		end
		Anim.spring(IK.x, x, function(v) indicator.Position = UDim2.fromOffset(v, indicator.Position.Y.Offset) end, indicator.Position.X.Offset)
		Anim.spring(IK.y, y, function(v) indicator.Position = UDim2.fromOffset(indicator.Position.X.Offset, v) end, indicator.Position.Y.Offset)
		Anim.spring(IK.w, w, function(v) indicator.Size = UDim2.fromOffset(v, indicator.Size.Y.Offset) end, indicator.Size.X.Offset)
		Anim.spring(IK.h, h, function(v) indicator.Size = UDim2.fromOffset(indicator.Size.X.Offset, v) end, indicator.Size.Y.Offset)
	end

	function layout(instant)
		local top = Win.Layout == string.char(84,111,112,98,97,114)
		local mini = Win.Collapsed and not top
		local sw = mini and SIDE_MINI or SIDE_W
		local function go(o, props)
			if instant then
				for k, v in pairs(props) do o[k] = v end
			else
				Anim.to(o, props, 0.35, string.char(66,97,99,107))
			end
		end
		go(sideBg, { Size = top and UDim2.new(1, 0, 0, 46) or UDim2.new(0, sw, 1, 0) })
		go(sideLine, {
			Position = top and UDim2.new(0, 0, 0, 46) or UDim2.new(0, sw, 0, 0),
			Size = top and UDim2.new(1, 0, 0, 1) or UDim2.new(0, 1, 1, 0),
		})
		go(tabHolder, {
			Position = top and UDim2.fromOffset(8, 6) or UDim2.fromOffset(6, 6),
			Size = top and UDim2.new(1, -16, 0, 34) or UDim2.new(0, sw - 12, 1, -50),
		})
		go(collapseBtn, { Position = UDim2.new(0, 6, 1, -6), Size = UDim2.new(0, sw - 12, 0, 28) })
		go(content, {
			Position = top and UDim2.new(0, 0, 0, 46) or UDim2.new(0, sw + 1, 0, 0),
			Size = top and UDim2.new(1, 0, 1, -46) or UDim2.new(1, -(sw + 1), 1, 0),
		})
		tabList.FillDirection = top and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical
		tabList.VerticalAlignment = top and Enum.VerticalAlignment.Center or Enum.VerticalAlignment.Top
		collapseBtn.Visible = not top
		colIcL.Visible = not mini
		colIcR.Visible = mini
		for _, t in ipairs(Win.Tabs) do
			local b, lb, ic = t.btn, t.lbl, t.ic
			lb.Position = UDim2.fromOffset(34, 0)
			lb.Size = UDim2.new(1, -38, 1, 0)
			if top then
				local tw = TextService:GetTextSize(t.Name, scaledFontSize(13), CurrentFont, Vector2.new(1e4, 1e4)).X
				b.Size = UDim2.fromOffset(tw + 46, 30)
				ic.AnchorPoint = Vector2.new(0, 0.5); ic.Position = UDim2.new(0, 12, 0.5, 0)
				lb.Visible = true
			else
				b.Size = UDim2.new(1, 0, 0, 34)
				lb.Visible = not mini
				if mini then
					ic.AnchorPoint = Vector2.new(0.5, 0.5); ic.Position = UDim2.fromScale(0.5, 0.5)
				else
					ic.AnchorPoint = Vector2.new(0, 0.5); ic.Position = UDim2.new(0, 12, 0.5, 0)
				end
			end
		end
		local h = Anim.cycle(function() moveIndicator(Win.ActiveTab, false) end, 60)
		task.delay(0.5, function() h.dead = true end)
		task.defer(function() moveIndicator(Win.ActiveTab, instant) end)
	end

	local function applyFilter()
		local q = search.Text:lower()
		for _, it in ipairs(Win.Items) do
			if it.tab == Win.ActiveTab then
				it.frame.Visible = (q == "") or (it.name:find(q, 1, true) ~= nil)
			end
		end
	end
	search:GetPropertyChangedSignal(string.char(84,101,120,116)):Connect(applyFilter)

	function Win:SelectTab(tab, instant)
		Win.ActiveTab = tab
		for _, t in ipairs(Win.Tabs) do t.page.Visible = (t == tab) end
		repaint({}, false)
		moveIndicator(tab, instant)
		applyFilter()
	end

	function Win:SetCollapsed(v)
		Win.Collapsed = v and true or false
		layout(false)
	end

	function Win:SetLayout(v)
		Win.Layout = v == string.char(84,111,112,98,97,114) and string.char(84,111,112,98,97,114) or string.char(83,105,100,101,98,97,114)
		setFlag(string.char(76,97,121,111,117,116), Win.Layout)
		layout(false)
		repaint({}, false)
	end

	collapseBtn.MouseButton1Click:Connect(function() Win:SetCollapsed(not Win.Collapsed) end)

	
	
	
	function Win:AddTab(name, iconName)
		local Tab = { Name = name, Items = {}, Count = 0, Win = Win }
		local btn = new(string.char(84,101,120,116,66,117,116,116,111,110), {
			Text = "", AutoButtonColor = false, BackgroundTransparency = 1, BorderSizePixel = 0, Active = true,
			Size = UDim2.new(1, 0, 0, 34), LayoutOrder = #Win.Tabs + 1, ZIndex = 2,
		}, tabHolder)
		local ic = Icons.make(btn, iconName or string.char(99,105,114,99,108,101), 16, function(T) return Win.ActiveTab == Tab and T.On or T.Dim end)
		ic.ZIndex = 2
		local lbl = new(string.char(84,101,120,116,76,97,98,101,108), {
			BackgroundTransparency = 1, Text = name, Font = CurrentFont,
			TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 2,
		}, btn)
		regFont(lbl, 13)
		bind(lbl, string.char(84,101,120,116,67,111,108,111,114,51), function(T) return Win.ActiveTab == Tab and T.On or T.Dim end)

		local page = new(string.char(83,99,114,111,108,108,105,110,103,70,114,97,109,101), {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 3, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
			Visible = false, ScrollingDirection = Enum.ScrollingDirection.Y,
		}, pages)
		bind(page, string.char(83,99,114,111,108,108,66,97,114,73,109,97,103,101,67,111,108,111,114,51), string.char(76,105,110,101))
		new(string.char(85,73,80,97,100,100,105,110,103), {
			PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 6),
			PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 8),
		}, page)
		new(string.char(85,73,76,105,115,116,76,97,121,111,117,116), { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, page)
		Tab.page, Tab.btn, Tab.lbl, Tab.ic = page, btn, lbl, ic

		Win.Tabs[#Win.Tabs + 1] = Tab
		btn.MouseButton1Click:Connect(function() Win:SelectTab(Tab) end)
		layout(true)
		if not Win.ActiveTab then Win:SelectTab(Tab, true) end

		function Tab:AddSection(t)
			local f = makeRow(Tab, 26, t, true)
			local l = text(f, string.upper(t or ""), 11, string.char(65,99,99,101,110,116))
			l.Position = UDim2.fromOffset(4, 0); l.Size = UDim2.new(1, -8, 1, 0)
			return f
		end

		function Tab:AddLabel(str)
			local f = makeRow(Tab, 30, str)
			local l = text(f, str or "", 12, string.char(68,105,109))
			l.Position = UDim2.fromOffset(12, 0); l.Size = UDim2.new(1, -24, 1, 0)
			return { Set = function(_, v) l.Text = tostring(v) end }
		end

		function Tab:AddImage(o)
			o = o or {}
			local h = o.Height or 130
			local f = makeRow(Tab, h + 8, o.Title or string.char(105,109,97,103,101))
			local img = new(string.char(73,109,97,103,101,76,97,98,101,108), {
				Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8),
				BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Active = false,
				Image = o.Image or "", ScaleType = o.ScaleType or Enum.ScaleType.Crop,
			}, f)
			cornerOf(img, 8)
			bind(img, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(80,97,110,101,108))
			return {
				Set = function(_, url) img.Image = tostring(url) end,
				Get = function() return img.Image end,
			}
		end

		function Tab:AddParagraph(o)
			o = o or {}
			local f, item = makeRow(Tab, 0, o.Title)
			f.AutomaticSize = Enum.AutomaticSize.Y
			new(string.char(85,73,80,97,100,100,105,110,103), {
				PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10),
				PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12),
			}, f)
			new(string.char(85,73,76,105,115,116,76,97,121,111,117,116), { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, f)
			local order = 0
			if o.Image then
				order += 1
				local img = new(string.char(73,109,97,103,101,76,97,98,101,108), {
					Size = UDim2.new(1, 0, 0, o.ImageHeight or 130),
					BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Active = false,
					Image = o.Image, ScaleType = Enum.ScaleType.Crop, LayoutOrder = order,
				}, f)
				cornerOf(img, 8)
				bind(img, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(80,97,110,101,108))
			end
			if o.Title then
				order += 1
				local t = text(f, o.Title, 13, string.char(84,101,120,116))
				t.Size = UDim2.new(1, 0, 0, 0); t.AutomaticSize = Enum.AutomaticSize.Y
				t.TextWrapped = true; t.TextTruncate = Enum.TextTruncate.None; t.LayoutOrder = order
			end
			order += 1
			local c = text(f, o.Content or "", 12, string.char(68,105,109))
			c.Size = UDim2.new(1, 0, 0, 0); c.AutomaticSize = Enum.AutomaticSize.Y
			c.TextWrapped = true; c.TextTruncate = Enum.TextTruncate.None; c.LayoutOrder = order
			return {
				SetContent = function(_, v) c.Text = tostring(v) end,
				SetTitle = function(_, v) item.name = tostring(v):lower() end,
			}
		end

		function Tab:AddButton(o)
			o = o or {}
			local f, item = makeRow(Tab, 40, o.Title)
			local x = 12
			if o.Image then
				thumb(f, o.Image, 10, 6, 28)
				x = 48
			elseif o.Icon then
				x = rowIcon(f, o.Icon)
			end
			local l = text(f, o.Title or string.char(66,117,116,116,111,110), 13, string.char(84,101,120,116))
			l.Position = UDim2.fromOffset(x, 0); l.Size = UDim2.new(1, -x - 36, 1, 0)
			if o.Description then
				l.Size = UDim2.new(1, -x - 36, 0, 16)
				l.Position = UDim2.fromOffset(x, 4)
				local d = text(f, o.Description, 11, string.char(68,105,109))
				d.Position = UDim2.fromOffset(x, 22); d.Size = UDim2.new(1, -x - 36, 0, 14)
			end
			local arrow = Icons.make(f, string.char(99,104,101,118,114,111,110,45,114,105,103,104,116), 16, string.char(68,105,109))
			arrow.AnchorPoint = Vector2.new(1, 0.5); arrow.Position = UDim2.new(1, -12, 0.5, 0)
			local hit = pressable(f)
			hit.MouseButton1Click:Connect(function() safeCall(o.Callback) end)
			return {
				SetTitle = function(_, v) l.Text = tostring(v); item.name = tostring(v):lower() end,
			}
		end

		function Tab:AddToggle(o)
			o = o or {}
			local state = getFlag(o.Flag, o.Default == true) == true
			local f = makeRow(Tab, 40, o.Title)
			local x = rowIcon(f, o.Icon)
			local l = text(f, o.Title or string.char(84,111,103,103,108,101), 13, string.char(84,101,120,116))
			l.Position = UDim2.fromOffset(x, 0); l.Size = UDim2.new(1, -x - 70, 1, 0)

			local track = new(string.char(70,114,97,109,101), {
				AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(42, 22), BorderSizePixel = 0,
			}, f)
			cornerOf(track, 11)
			bind(track, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), function(T) return state and T.Accent or T.Line end)
			local knob = new(string.char(70,114,97,109,101), {
				AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, state and 23 or 3, 0.5, 0),
				Size = UDim2.fromOffset(16, 16), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
			}, track)
			cornerOf(knob, 8)

			local function setState(v, silent)
				state = v and true or false
				setFlag(o.Flag, state)
				Anim.to(track, { BackgroundColor3 = state and Theme.Accent or Theme.Line }, 0.25)
				Anim.spring(knob, state and 23 or 3, function(p) knob.Position = UDim2.new(0, p, 0.5, 0) end, knob.Position.X.Offset)
				repaint({}, false)
				if not silent then safeCall(o.Callback, state) end
			end

			local hit = pressable(f)
			hit.MouseButton1Click:Connect(function() setState(not state) end)
			return {
				Set = function(_, v, silent) setState(v, silent) end,
				Get = function() return state end,
			}
		end

		local function filterText(s, mode, maxLen, dec)
			if mode == string.char(78,117,109,98,101,114) then
				local neg = s:sub(1, 1) == string.char(45)
				s = (s:gsub(string.char(91,94,37,100,37,46,93), ""))
				if (dec or 0) == 0 then s = (s:gsub(string.char(37,46), "")) end
				local a = s:find(string.char(37,46))
				if a then s = s:sub(1, a) .. (s:sub(a + 1):gsub(string.char(37,46), "")) end
				if neg then s = string.char(45) .. s end
			elseif mode == string.char(76,101,116,116,101,114,115) then
				s = (s:gsub(string.char(91,94,37,97,93), ""))
			elseif mode == string.char(65,108,110,117,109) then
				s = (s:gsub(string.char(91,94,37,119,93), ""))
			end
			if maxLen and #s > maxLen then s = s:sub(1, maxLen) end
			return s
		end

		function Tab:AddSlider(o)
			o = o or {}
			local lo, hi = o.Min or 0, o.Max or 100
			local step = o.Step or 1
			local dec = o.Decimals or 0
			local fmtStr = string.char(37,46) .. dec .. string.char(102)
			local value = clamp(tonumber(getFlag(o.Flag, o.Default or lo)) or lo, lo, hi)
			local f = makeRow(Tab, 52, o.Title)
			local x = rowIcon(f, o.Icon, 18, 16)
			local l = text(f, o.Title or string.char(83,108,105,100,101,114), 13, string.char(84,101,120,116))
			l.Position = UDim2.fromOffset(x, 8); l.Size = UDim2.new(1, -x - 96, 0, 18)

			local wrap = new(string.char(70,114,97,109,101), {
				AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 6),
				Size = UDim2.fromOffset(76, 22), BorderSizePixel = 0,
			}, f)
			bind(wrap, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(80,97,110,101,108))
			cornerOf(wrap, 6)
			local box = new(string.char(84,101,120,116,66,111,120), {
				BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 0), Size = UDim2.new(1, -12, 1, 0),
				Text = "", ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Right, Font = CurrentFont,
			}, wrap)
			regFont(box, 12)
			bind(box, string.char(84,101,120,116,67,111,108,111,114,51), string.char(84,101,120,116))

			local track = new(string.char(70,114,97,109,101), { Position = UDim2.new(0, 12, 1, -16), Size = UDim2.new(1, -24, 0, 6), BorderSizePixel = 0 }, f)
			bind(track, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(66,103))
			cornerOf(track, 3)
			local fill = new(string.char(70,114,97,109,101), { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0 }, track)
			bind(fill, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(65,99,99,101,110,116))
			cornerOf(fill, 3)
			local knob = new(string.char(70,114,97,109,101), {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5),
				Size = UDim2.fromOffset(14, 14), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1),
			}, fill)
			cornerOf(knob, 7)

			local function fmt(v) return string.format(fmtStr, v) .. (o.Suffix or "") end

			local function show(v, animate)
				local frac = (v - lo) / max(hi - lo, 1e-6)
				if not box:IsFocused() then box.Text = fmt(v) end
				if animate then Anim.to(fill, { Size = UDim2.fromScale(frac, 1) }, 0.15)
				else fill.Size = UDim2.fromScale(frac, 1) end
			end
			show(value, false)

			local function setValue(v, silent)
				v = clamp(floor((v - lo) / step + 0.5) * step + lo, lo, hi)
				v = tonumber(string.format(fmtStr, v))
				if v == value then return end
				value = v
				show(v, false)
				setFlag(o.Flag, v)
				if not silent then safeCall(o.Callback, v) end
			end

			local function fromX(px)
				local a = clamp((px - track.AbsolutePosition.X) / max(track.AbsoluteSize.X, 1), 0, 1)
				setValue(lo + (hi - lo) * a)
			end
			local hit = new(string.char(84,101,120,116,66,117,116,116,111,110), {
				Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Active = true,
				Position = UDim2.new(0, 0, 1, -26), Size = UDim2.new(1, 0, 0, 22),
			}, f)
			dragTo(hit, fromX)

			box:GetPropertyChangedSignal(string.char(84,101,120,116)):Connect(function()
				local c = filterText(box.Text, string.char(78,117,109,98,101,114), nil, dec)
				if c ~= box.Text then box.Text = c end
			end)
			box.FocusLost:Connect(function()
				local n = tonumber(box.Text:match(string.char(37,45,63,37,100,42,37,46,63,37,100,43)) or "")
				if n then setValue(n) end
				box.Text = fmt(value)
			end)

			return {
				Set = function(_, v, silent)
					value = clamp(tonumber(v) or value, lo, hi)
					show(value, true)
					setFlag(o.Flag, value)
					if not silent then safeCall(o.Callback, value) end
				end,
				Get = function() return value end,
			}
		end

		function Tab:AddDropdown(o)
			o = o or {}
			local opts = o.Options or {}
			local value = getFlag(o.Flag, o.Default or opts[1])
			local open = false
			local BASE, ITEM_H = 40, 26
			local f = makeRow(Tab, BASE, o.Title)

			local hit = pressable(f)
			hit.Size = UDim2.new(1, 0, 0, BASE)

			local x = rowIcon(f, o.Icon, 18, BASE / 2)
			local l = text(f, o.Title or string.char(68,114,111,112,100,111,119,110), 13, string.char(84,101,120,116))
			l.Position = UDim2.fromOffset(x, 0); l.Size = UDim2.new(1, -x - 170, 0, BASE)

			local val = text(f, tostring(value or ""), 12, string.char(68,105,109), Enum.TextXAlignment.Right)
			val.AnchorPoint = Vector2.new(1, 0)
			val.Position = UDim2.new(1, -34, 0, 0)
			val.Size = UDim2.fromOffset(130, BASE)

			local chev = Icons.make(f, string.char(99,104,101,118,114,111,110,45,100,111,119,110), 16, string.char(68,105,109))
			chev.AnchorPoint = Vector2.new(1, 0); chev.Position = UDim2.new(1, -10, 0, 12)

			local list = new(string.char(70,114,97,109,101), {
				Position = UDim2.fromOffset(10, BASE + 4), Size = UDim2.new(1, -20, 0, #opts * (ITEM_H + 4)),
				BackgroundTransparency = 1, Visible = false,
			}, f)
			new(string.char(85,73,76,105,115,116,76,97,121,111,117,116), { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)

			local function setOpen(v)
				open = v
				if v then list.Visible = true end
				local h = v and (BASE + 8 + #opts * (ITEM_H + 4)) or BASE
				Anim.to(f, { Size = UDim2.new(1, 0, 0, h) }, 0.3, string.char(66,97,99,107))
				Anim.to(chev, { Rotation = v and 180 or 0 }, 0.25)
				if not v then task.delay(0.3, function() if not open then list.Visible = false end end) end
			end

			Win:AddCloser(function() if open then setOpen(false) end end)

			for i, opt in ipairs(opts) do
				local b = new(string.char(84,101,120,116,66,117,116,116,111,110), {
					Size = UDim2.new(1, 0, 0, ITEM_H), Text = tostring(opt), Font = CurrentFont,
					AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = i, Active = true, ZIndex = 3,
				}, list)
				regFont(b, 12)
				cornerOf(b, 6)
				bind(b, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(80,97,110,101,108))
				bind(b, string.char(84,101,120,116,67,111,108,111,114,51), function(T) return value == opt and T.Accent or T.Text end)
				b.MouseButton1Click:Connect(function()
					value = opt
					val.Text = tostring(opt)
					setFlag(o.Flag, opt)
					setOpen(false)
					repaint({}, false)
					safeCall(o.Callback, opt)
				end)
			end

			hit.MouseButton1Click:Connect(function() setOpen(not open) end)
			return {
				Set = function(_, v, silent)
					value = v; val.Text = tostring(v)
					setFlag(o.Flag, v)
					repaint({}, false)
					if not silent then safeCall(o.Callback, v) end
				end,
				Get = function() return value end,
			}
		end

		function Tab:AddTextBox(o)
			o = o or {}
			local mode = o.Mode or string.char(65,110,121)
			local dec = o.Decimals or 0
			local maxLen = o.MaxLength
			local minN, maxN = o.Min, o.Max

			local f = makeRow(Tab, 40, o.Title)
			local x = rowIcon(f, o.Icon)
			local l = text(f, o.Title or string.char(73,110,112,117,116), 13, string.char(84,101,120,116))
			l.Position = UDim2.fromOffset(x, 0); l.Size = UDim2.new(0.5, -x, 1, 0)

			local wrap = new(string.char(70,114,97,109,101), {
				AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
				Size = UDim2.new(0.5, -6, 0, 26), BorderSizePixel = 0,
			}, f)
			bind(wrap, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(80,97,110,101,108))
			cornerOf(wrap, 6)

			local start = getFlag(o.Flag, o.Default)
			local tb = new(string.char(84,101,120,116,66,111,120), {
				BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -16, 1, 0),
				Text = start ~= nil and tostring(start) or "", PlaceholderText = o.Placeholder or string.char(46,46,46),
				ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
				Font = CurrentFont, TextTruncate = Enum.TextTruncate.AtEnd,
			}, wrap)
			regFont(tb, 12)
			bind(tb, string.char(84,101,120,116,67,111,108,111,114,51), string.char(84,101,120,116))
			bind(tb, string.char(80,108,97,99,101,104,111,108,100,101,114,67,111,108,111,114,51), string.char(68,105,109))

			tb:GetPropertyChangedSignal(string.char(84,101,120,116)):Connect(function()
				local c = filterText(tb.Text, mode, maxLen, dec)
				if c ~= tb.Text then tb.Text = c end
			end)

			local last = tb.Text
			local function current()
				if mode == string.char(78,117,109,98,101,114) then return tonumber(tb.Text) end
				return tb.Text
			end

			tb.FocusLost:Connect(function()
				if mode == string.char(78,117,109,98,101,114) then
					local n = tonumber(tb.Text)
					if not n then tb.Text = last; return end
					if minN then n = max(n, minN) end
					if maxN then n = min(n, maxN) end
					tb.Text = string.format(string.char(37,46) .. dec .. string.char(102), n)
				end
				last = tb.Text
				setFlag(o.Flag, current())
				safeCall(o.Callback, current())
			end)

			return {
				Set = function(_, v)
					tb.Text = tostring(v)
					last = tb.Text
					setFlag(o.Flag, current())
				end,
				Get = function() return current() end,
			}
		end

		function Tab:AddKeybind(o)
			o = o or {}
			local key = nil
			local stored = getFlag(o.Flag, nil)
			if type(stored) == string.char(115,116,114,105,110,103) then key = Enum.KeyCode[stored] end
			key = key or o.Default
			local f = makeRow(Tab, 40, o.Title)
			local x = rowIcon(f, o.Icon)
			local l = text(f, o.Title or string.char(75,101,121,98,105,110,100), 13, string.char(84,101,120,116))
			l.Position = UDim2.fromOffset(x, 0); l.Size = UDim2.new(1, -x - 120, 1, 0)
			local btn = new(string.char(84,101,120,116,66,117,116,116,111,110), {
				AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(100, 26),
				AutoButtonColor = false, BorderSizePixel = 0, Font = CurrentFont, Active = true,
			}, f)
			regFont(btn, 12)
			cornerOf(btn, 6)
			bind(btn, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(80,97,110,101,108))
			bind(btn, string.char(84,101,120,116,67,111,108,111,114,51), string.char(65,99,99,101,110,116))
			local function showKey() btn.Text = key and key.Name or string.char(78,111,110,101) end
			showKey()

			local listening = false
			btn.MouseButton1Click:Connect(function() listening = true; btn.Text = string.char(46,46,46) end)
			keep(UIS.InputBegan:Connect(function(i, gpe)
				if listening and i.UserInputType == Enum.UserInputType.Keyboard then
					listening = false
					if i.KeyCode ~= Enum.KeyCode.Escape then
						key = i.KeyCode
						setFlag(o.Flag, key.Name)
					end
					showKey()
					return
				end
				if not gpe and key and i.KeyCode == key then safeCall(o.Callback, key) end
			end))
			return {
				Get = function() return key end,
				Set = function(_, kc) key = kc; setFlag(o.Flag, kc and kc.Name or nil); showKey() end,
			}
		end

		
		
		
		function Tab:AddColorPicker(o)
			o = o or {}
			local color = o.Default or rgb(124, 111, 255)
			local stored = getFlag(o.Flag, nil)
			if type(stored) == string.char(116,97,98,108,101) and #stored >= 3 then
				color = Color3.fromRGB(stored[1], stored[2], stored[3])
			end
			local h, s, v = color:ToHSV()
			local alpha = (type(stored) == string.char(116,97,98,108,101) and stored[4]) or o.Alpha or 1
			local BASE = 40
			local BODY_H = 200
			local open = false
			local f = makeRow(Tab, BASE, o.Title)

			local x = rowIcon(f, o.Icon, 18, BASE / 2)
			local l = text(f, o.Title or string.char(67,111,108,111,114), 13, string.char(84,101,120,116))
			l.Position = UDim2.fromOffset(x, 0); l.Size = UDim2.new(1, -x - 70, 0, BASE)

			local preview = new(string.char(84,101,120,116,66,117,116,116,111,110), {
				AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10),
				Size = UDim2.fromOffset(40, 20), Text = "", AutoButtonColor = false,
				BorderSizePixel = 0, BackgroundColor3 = color, Active = true,
			}, f)
			cornerOf(preview, 6)
			local pStroke = new(string.char(85,73,83,116,114,111,107,101), { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, preview)
			bind(pStroke, string.char(67,111,108,111,114), string.char(76,105,110,101))

			local bodyC = new(string.char(70,114,97,109,101), {
				Position = UDim2.fromOffset(10, BASE + 4),
				Size = UDim2.new(1, -20, 0, BODY_H),
				BackgroundTransparency = 1, Visible = false,
			}, f)

			local SV_W, SV_H = 130, 130

			local sv = new(string.char(70,114,97,109,101), { Size = UDim2.fromOffset(SV_W, SV_H), BorderSizePixel = 0 }, bodyC)
			cornerOf(sv, 6)

			local svWhite = new(string.char(70,114,97,109,101), {
				Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
			}, sv)
			cornerOf(svWhite, 6)
			local wGrad = new(string.char(85,73,71,114,97,100,105,101,110,116), { Rotation = 0 }, svWhite)

			local svBlack = new(string.char(70,114,97,109,101), {
				Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0,
			}, sv)
			cornerOf(svBlack, 6)
			local bGrad = new(string.char(85,73,71,114,97,100,105,101,110,116), { Rotation = 90 }, svBlack)
			bGrad.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(1, 0),
			})

			local svCursor = new(string.char(70,114,97,109,101), {
				AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(12, 12),
				BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 2, ZIndex = 4,
			}, sv)
			cornerOf(svCursor, 6)
			new(string.char(85,73,83,116,114,111,107,101), { Thickness = 2, Color = Color3.new(1, 1, 1) }, svCursor)

			local hueStrip = new(string.char(70,114,97,109,101), {
				Position = UDim2.fromOffset(SV_W + 10, 0),
				Size = UDim2.new(1, -(SV_W + 10), 0, SV_H), BorderSizePixel = 0,
			}, bodyC)
			cornerOf(hueStrip, 6)
			local hGrad = new(string.char(85,73,71,114,97,100,105,101,110,116), { Rotation = 90 }, hueStrip)
			hGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0 / 6, Color3.fromHSV(0 / 6, 1, 1)),
				ColorSequenceKeypoint.new(1 / 6, Color3.fromHSV(1 / 6, 1, 1)),
				ColorSequenceKeypoint.new(2 / 6, Color3.fromHSV(2 / 6, 1, 1)),
				ColorSequenceKeypoint.new(3 / 6, Color3.fromHSV(3 / 6, 1, 1)),
				ColorSequenceKeypoint.new(4 / 6, Color3.fromHSV(4 / 6, 1, 1)),
				ColorSequenceKeypoint.new(5 / 6, Color3.fromHSV(5 / 6, 1, 1)),
				ColorSequenceKeypoint.new(1.0, Color3.fromHSV(1.0, 1, 1)),
			})
			local hueCursor = new(string.char(70,114,97,109,101), {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, h, 0),
				Size = UDim2.new(1, 4, 0, 4), BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0, ZIndex = 4,
			}, hueStrip)
			cornerOf(hueCursor, 2)
			new(string.char(85,73,83,116,114,111,107,101), { Thickness = 2, Color = Color3.new(1, 1, 1) }, hueCursor)

			local alphaY = SV_H + 10
			local alphaWrap = new(string.char(70,114,97,109,101), {
				Position = UDim2.fromOffset(0, alphaY), Size = UDim2.new(1, 0, 0, 16),
				BackgroundColor3 = Color3.new(0.45, 0.45, 0.45), BorderSizePixel = 0,
			}, bodyC)
			cornerOf(alphaWrap, 4)
			local alphaFill = new(string.char(70,114,97,109,101), { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 }, alphaWrap)
			cornerOf(alphaFill, 4)
			local aGrad = new(string.char(85,73,71,114,97,100,105,101,110,116), { Rotation = 0 }, alphaFill)
			aGrad.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(1, 1),
			})
			local alphaCursor = new(string.char(70,114,97,109,101), {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(alpha, 0, 0.5, 0),
				Size = UDim2.fromOffset(4, 20), BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0, ZIndex = 4,
			}, alphaWrap)
			cornerOf(alphaCursor, 2)
			new(string.char(85,73,83,116,114,111,107,101), { Thickness = 2, Color = Color3.new(1, 1, 1) }, alphaCursor)

			local hexY = alphaY + 26
			local hexWrap = new(string.char(70,114,97,109,101), {
				Position = UDim2.fromOffset(0, hexY), Size = UDim2.fromOffset(120, 24), BorderSizePixel = 0,
			}, bodyC)
			bind(hexWrap, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(80,97,110,101,108))
			cornerOf(hexWrap, 6)
			local hexBox = new(string.char(84,101,120,116,66,111,120), {
				BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = string.char(35,70,70,70,70,70,70),
				ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Center,
				Font = CurrentFont,
			}, hexWrap)
			regFont(hexBox, 12)
			bind(hexBox, string.char(84,101,120,116,67,111,108,111,114,51), string.char(84,101,120,116))

			local swatchWrap = new(string.char(70,114,97,109,101), {
				Position = UDim2.fromOffset(130, hexY), Size = UDim2.new(1, -130, 0, 24),
				BackgroundTransparency = 1, BorderSizePixel = 0,
			}, bodyC)
			new(string.char(85,73,76,105,115,116,76,97,121,111,117,116), {
				FillDirection = Enum.FillDirection.Horizontal,
				Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder,
			}, swatchWrap)
			local palette = {
				rgb(255, 255, 255), rgb(124, 111, 255), rgb(80, 170, 255), rgb(90, 220, 160),
				rgb(255, 190, 70), rgb(255, 120, 100), rgb(255, 110, 170), rgb(60, 210, 210),
			}
			local refresh
			for i, c in ipairs(palette) do
				local sw = new(string.char(84,101,120,116,66,117,116,116,111,110), {
					Size = UDim2.fromOffset(22, 22), Text = "", AutoButtonColor = false,
					BorderSizePixel = 0, BackgroundColor3 = c, LayoutOrder = i, Active = true,
				}, swatchWrap)
				cornerOf(sw, 11)
				sw.MouseButton1Click:Connect(function()
					h, s, v = c:ToHSV()
					refresh()
				end)
			end

			refresh = function(silent)
				color = Color3.fromHSV(h, s, v)
				sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
				wGrad.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
					ColorSequenceKeypoint.new(1, Color3.fromHSV(h, 1, 1)),
				})
				svCursor.Position = UDim2.fromScale(s, 1 - v)
				hueCursor.Position = UDim2.new(0.5, 0, h, 0)
				alphaCursor.Position = UDim2.new(alpha, 0, 0.5, 0)
				alphaFill.BackgroundColor3 = color
				preview.BackgroundColor3 = color
				preview.BackgroundTransparency = 1 - alpha
				if not hexBox:IsFocused() then hexBox.Text = hexOf(color) end
				setFlag(o.Flag, {
					floor(color.R * 255 + 0.5), floor(color.G * 255 + 0.5),
					floor(color.B * 255 + 0.5), alpha,
				})
				if not silent then safeCall(o.Callback, color, alpha) end
			end

			dragXY(sv, function(px, py)
				local a = sv.AbsolutePosition; local sz = sv.AbsoluteSize
				s = clamp((px - a.X) / max(sz.X, 1), 0, 1)
				v = 1 - clamp((py - a.Y) / max(sz.Y, 1), 0, 1)
				refresh()
			end)
			dragXY(hueStrip, function(_, py)
				local a = hueStrip.AbsolutePosition; local sz = hueStrip.AbsoluteSize
				h = clamp((py - a.Y) / max(sz.Y, 1), 0, 1)
				refresh()
			end)
			dragXY(alphaWrap, function(px)
				local a = alphaWrap.AbsolutePosition; local sz = alphaWrap.AbsoluteSize
				alpha = clamp((px - a.X) / max(sz.X, 1), 0, 1)
				refresh()
			end)

			hexBox.FocusLost:Connect(function()
				local hex = hexBox.Text:gsub(string.char(91,94,37,120,93), "")
				if #hex >= 6 then
					local r = tonumber(hex:sub(1, 2), 16) or 0
					local g = tonumber(hex:sub(3, 4), 16) or 0
					local b = tonumber(hex:sub(5, 6), 16) or 0
					h, s, v = Color3.fromRGB(r, g, b):ToHSV()
				end
				refresh()
			end)

			local function setOpen(val2)
				open = val2
				bodyC.Visible = val2
				Anim.to(f, { Size = UDim2.new(1, 0, 0, val2 and (BASE + BODY_H + 8) or BASE) }, 0.3, string.char(66,97,99,107))
			end
			preview.MouseButton1Click:Connect(function() setOpen(not open) end)
			Win:AddCloser(function() if open then setOpen(false) end end)

			refresh(true)
			return {
				Set = function(_, c, a, silent)
					h, s, v = c:ToHSV()
					if a then alpha = a end
					refresh(silent)
				end,
				Get = function() return color, alpha end,
			}
		end

		
		
		
		function Tab:AddThemePreview(o)
			o = o or {}
			local current = getFlag(o.Flag, o.Default or string.char(77,105,100,110,105,103,104,116))
			local CARD_W, CARD_H = 96, 100
			local f = makeRow(Tab, CARD_H + 14, o.Title or string.char(84,104,101,109,101))
			local scroll = new(string.char(83,99,114,111,108,108,105,110,103,70,114,97,109,101), {
				Position = UDim2.fromOffset(8, 6),
				Size = UDim2.new(1, -16, 0, CARD_H + 4),
				BackgroundTransparency = 1, BorderSizePixel = 0,
				ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.X,
				CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.XY,
			}, f)
			new(string.char(85,73,76,105,115,116,76,97,121,111,117,116), {
				FillDirection = Enum.FillDirection.Horizontal,
				Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
			}, scroll)

			local cards = {}
			local function refreshSelection()
				for _, c in pairs(cards) do
					local sel = c.name == current
					Anim.to(c.stroke, { Transparency = sel and 0 or 1 }, 0.2)
				end
			end

			for i, name in ipairs(PRESET_ORDER) do
				local preset = PRESETS[name]
				if preset then
					local card = new(string.char(84,101,120,116,66,117,116,116,111,110), {
						Size = UDim2.fromOffset(CARD_W, CARD_H),
						Text = "", AutoButtonColor = false, BorderSizePixel = 0,
						BackgroundTransparency = 1, LayoutOrder = i, Active = true,
					}, scroll)

					local preview = new(string.char(70,114,97,109,101), {
						Size = UDim2.new(1, 0, 0, 66), BorderSizePixel = 0, BackgroundColor3 = preset.Bg,
					}, card)
					cornerOf(preview, 8)

					local baseStroke = new(string.char(85,73,83,116,114,111,107,101), {
						Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
						Color = preset.Line,
					}, preview)

					local selStroke = new(string.char(85,73,83,116,114,111,107,101), {
						Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
						Transparency = name == current and 0 or 1,
					}, preview)
					bind(selStroke, string.char(67,111,108,111,114), string.char(65,99,99,101,110,116))

					local side = new(string.char(70,114,97,109,101), {
						Size = UDim2.new(0, 22, 1, 0), BorderSizePixel = 0, BackgroundColor3 = preset.Panel,
					}, preview)
					cornerOf(side, 8)
					new(string.char(70,114,97,109,101), {
						Size = UDim2.new(0, 8, 1, 0), Position = UDim2.new(1, -8, 0, 0),
						BackgroundColor3 = preset.Panel, BorderSizePixel = 0,
					}, side)

					local acc = new(string.char(70,114,97,109,101), {
						Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(10, 10),
						BackgroundColor3 = preset.Accent, BorderSizePixel = 0,
					}, preview)
					cornerOf(acc, 5)

					for j = 1, 3 do
						local it = new(string.char(70,114,97,109,101), {
							Position = UDim2.fromOffset(28, 8 + (j - 1) * 14),
							Size = UDim2.new(1, -34, 0, 10),
							BackgroundColor3 = preset.Item, BorderSizePixel = 0,
						}, preview)
						cornerOf(it, 3)
						if j == 1 then
							local dot = new(string.char(70,114,97,109,101), {
								AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0),
								Size = UDim2.fromOffset(4, 4), BackgroundColor3 = preset.Accent, BorderSizePixel = 0,
							}, it)
							cornerOf(dot, 2)
						end
					end

					if preset.Gradient then
						local gradChip = new(string.char(70,114,97,109,101), {
							AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4),
							Size = UDim2.fromOffset(16, 8), BorderSizePixel = 0,
							BackgroundColor3 = preset.Gradient.A,
						}, preview)
						cornerOf(gradChip, 2)
						local gg = new(string.char(85,73,71,114,97,100,105,101,110,116), { Rotation = 0 }, gradChip)
						gg.Color = ColorSequence.new(preset.Gradient.A, preset.Gradient.B)
					end

					local lbl = new(string.char(84,101,120,116,76,97,98,101,108), {
						BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 70),
						Size = UDim2.new(1, 0, 0, 16), Text = name,
						Font = CurrentFont, TextTruncate = Enum.TextTruncate.AtEnd,
					}, card)
					regFont(lbl, 12)
					bind(lbl, string.char(84,101,120,116,67,111,108,111,114,51), string.char(68,105,109))

					card.MouseButton1Click:Connect(function()
						current = name
						refreshSelection()
						setFlag(o.Flag, name)
						Win:SetTheme(name)
						safeCall(o.Callback, name)
					end)

					cards[name] = { name = name, stroke = selStroke, base = baseStroke }
				end
			end

			return {
				Set = function(_, name, silent)
					if not cards[name] then return end
					current = name
					refreshSelection()
					setFlag(o.Flag, name)
					if not silent then safeCall(o.Callback, name) end
				end,
				Get = function() return current end,
			}
		end

		
		
		
		function Tab:AddFontPicker(o)
			o = o or {}
			local current = getFlag(o.Flag, o.Default or string.char(71,111,116,104,97,109,77,101,100,105,117,109))
			local CARD_W, CARD_H = 88, 100
			local f = makeRow(Tab, CARD_H + 14, o.Title or string.char(70,111,110,116))
			local scroll = new(string.char(83,99,114,111,108,108,105,110,103,70,114,97,109,101), {
				Position = UDim2.fromOffset(8, 6),
				Size = UDim2.new(1, -16, 0, CARD_H + 4),
				BackgroundTransparency = 1, BorderSizePixel = 0,
				ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.X,
				CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.XY,
			}, f)
			new(string.char(85,73,76,105,115,116,76,97,121,111,117,116), {
				FillDirection = Enum.FillDirection.Horizontal,
				Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
			}, scroll)

			local cards = {}
			local function refreshSelection()
				for _, c in pairs(cards) do
					Anim.to(c.stroke, { Transparency = c.name == current and 0 or 1 }, 0.2)
				end
			end

			for i, fname in ipairs(FONT_LIST) do
				local ef = Enum.Font[fname]
				if ef then
					local card = new(string.char(84,101,120,116,66,117,116,116,111,110), {
						Size = UDim2.fromOffset(CARD_W, CARD_H),
						Text = "", AutoButtonColor = false, BorderSizePixel = 0,
						BackgroundTransparency = 1, LayoutOrder = i, Active = true,
					}, scroll)

					local prev = new(string.char(70,114,97,109,101), { Size = UDim2.new(1, 0, 0, 66), BorderSizePixel = 0 }, card)
					bind(prev, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(73,116,101,109))
					cornerOf(prev, 8)
					local prevStroke = new(string.char(85,73,83,116,114,111,107,101), { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, prev)
					bind(prevStroke, string.char(67,111,108,111,114), string.char(76,105,110,101))

					local sample = new(string.char(84,101,120,116,76,97,98,101,108), {
						BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1),
						Text = string.char(65,97), TextSize = 28, Font = ef,
					}, prev)
					bind(sample, string.char(84,101,120,116,67,111,108,111,114,51), string.char(84,101,120,116))

					local selStroke = new(string.char(85,73,83,116,114,111,107,101), {
						Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
						Transparency = fname == current and 0 or 1,
					}, prev)
					bind(selStroke, string.char(67,111,108,111,114), string.char(65,99,99,101,110,116))

					local lbl = new(string.char(84,101,120,116,76,97,98,101,108), {
						BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 70),
						Size = UDim2.new(1, 0, 0, 16), Text = fname, TextSize = 11,
						Font = ef, TextTruncate = Enum.TextTruncate.AtEnd,
					}, card)
					bind(lbl, string.char(84,101,120,116,67,111,108,111,114,51), string.char(68,105,109))

					card.MouseButton1Click:Connect(function()
						current = fname
						refreshSelection()
						setFlag(o.Flag, fname)
						Win:SetFont(fname)
						safeCall(o.Callback, fname)
					end)

					cards[fname] = { name = fname, stroke = selStroke }
				end
			end

			return {
				Set = function(_, name, silent)
					if not cards[name] then return end
					current = name
					refreshSelection()
					setFlag(o.Flag, name)
					if not silent then safeCall(o.Callback, name) end
				end,
				Get = function() return current end,
			}
		end

		
		for _, name in ipairs({ string.char(65,100,100,84,111,103,103,108,101), string.char(65,100,100,83,108,105,100,101,114), string.char(65,100,100,68,114,111,112,100,111,119,110), string.char(65,100,100,84,101,120,116,66,111,120), string.char(65,100,100,75,101,121,98,105,110,100), string.char(65,100,100,67,111,108,111,114,80,105,99,107,101,114), string.char(65,100,100,84,104,101,109,101,80,114,101,118,105,101,119), string.char(65,100,100,70,111,110,116,80,105,99,107,101,114) }) do
			local orig = Tab[name]
			Tab[name] = function(self, o)
				local ctl = orig(self, o)
				if ctl and ctl.Set and o and o.Flag then
					local def = o.Default
					if name == string.char(65,100,100,84,111,103,103,108,101) then def = def == true
					elseif name == string.char(65,100,100,83,108,105,100,101,114) then def = def or o.Min or 0
					elseif name == string.char(65,100,100,68,114,111,112,100,111,119,110) then def = def or (o.Options and o.Options[1])
					elseif name == string.char(65,100,100,84,101,120,116,66,111,120) then def = def or ""
					elseif name == string.char(65,100,100,67,111,108,111,114,80,105,99,107,101,114) then def = def or rgb(124, 111, 255)
					elseif name == string.char(65,100,100,84,104,101,109,101,80,114,101,118,105,101,119) then def = def or string.char(76,105,103,104,116)
					elseif name == string.char(65,100,100,70,111,110,116,80,105,99,107,101,114) then def = def or string.char(68,101,110,107,79,110,101)
					end
					Win:_reg(o.Flag, def, function(v)
						if name == string.char(65,100,100,67,111,108,111,114,80,105,99,107,101,114) then ctl.Set(nil, v, o.Alpha or 1) else ctl.Set(nil, v) end
					end)
				end
				return ctl
			end
		end
		return Tab
	end

	
	
	
	local function setAllRadius(r)
		Win.Radius = r
		local n = 0
		for i = 1, #Win._corners do
			local c = Win._corners[i]
			if c.Parent then
				n += 1; Win._corners[n] = c
				c.CornerRadius = UDim.new(0, r)
			end
		end
		for i = #Win._corners, n + 1, -1 do Win._corners[i] = nil end
	end

	local function setAllBorders(on)
		Win.Borders = on
		local n = 0
		for i = 1, #Win._strokes do
			local s = Win._strokes[i]
			if s.Parent then
				n += 1; Win._strokes[n] = s
				Anim.to(s, { Transparency = on and 0.3 or 1 }, 0.25)
			end
		end
		for i = #Win._strokes, n + 1, -1 do Win._strokes[i] = nil end
		mainStroke.Transparency = on and 0 or 1
	end

	function Win:SetTheme(v, animate)
		setTheme(resolveTheme(v))
		repaint(THEME_KEYS, animate ~= false)
		applyGradient(main, Theme)
		if type(v) == string.char(115,116,114,105,110,103) then setFlag(string.char(84,104,101,109,101), v) end
	end

	local cyc
	function Win:SetAccentCycle(on, speed)
		if cyc then cyc.dead = true; cyc = nil end
		setFlag(string.char(65,99,99,101,110,116,67,121,99,108,101), on and true or false)
		if on then
			cyc = Anim.cycle(function(now)
				Theme.Accent = Color3.fromHSV((now * (speed or 0.08)) % 1, 0.65, 1)
				repaint({ string.char(65,99,99,101,110,116) }, false)
			end, 30)
		end
	end

	function Win:SetBorders(on)
		setAllBorders(on and true or false)
		setFlag(string.char(66,111,114,100,101,114,115), on and true or false)
	end

	function Win:SetRadius(r)
		setAllRadius(clamp(tonumber(r) or 12, 0, 20))
		setFlag(string.char(82,97,100,105,117,115), Win.Radius)
	end

	function Win:SetScale(p)
		local s = clamp((tonumber(p) or 100) / 100, 0.7, 1.4)
		Win._scale = s
		Anim.to(mainScale, { Scale = s }, 0.25, nil, function()
			moveIndicator(Win.ActiveTab, true)
		end)
		Anim.to(main, { Position = clampMain(main.Position, s) }, 0.25, string.char(79,117,116))
		setFlag(string.char(83,99,97,108,101), s * 100)
	end

	function Win:SetBgOpacity(p)
		local o = clamp((tonumber(p) or 100) / 100, 0, 1)
		Win._bgOpacity = o
		main.BackgroundTransparency = 1 - o
		setFlag(string.char(66,103,79,112,97,99,105,116,121), p)
	end

	function Win:SetFontSize(p)
		fontScale = clamp((tonumber(p) or 100) / 100, 0.7, 1.6)
		local n = 0
		for i = 1, #fontList do
			local e = fontList[i]
			if e[1].Parent then
				n += 1; fontList[n] = e
				e[1].TextSize = scaledFontSize(e[2])
			end
		end
		for i = #fontList, n + 1, -1 do fontList[i] = nil end
		layout(true)
		setFlag(string.char(70,111,110,116,83,105,122,101), p)
	end

	function Win:SetFont(name)
		local f = Enum.Font[name]
		if not f then return end
		CurrentFont = f
		local n = 0
		for i = 1, #fontList do
			local e = fontList[i]
			if e[1].Parent then n += 1; fontList[n] = e; e[1].Font = f end
		end
		for i = #fontList, n + 1, -1 do fontList[i] = nil end
		layout(true)
		setFlag(string.char(70,111,110,116), name)
	end

	local bubble
	function Win:Toggle(v)
		if not Win.Unlocked then return end
		if v == nil then v = not Win.Visible end
		if v == Win.Visible then return end
		Win.Visible = v
		if bubble then bubble.Visible = (not v) and cfg.Bubble == true end
		if v then
			main.Visible = true
			main.GroupTransparency = 1
			mainScale.Scale = 0.85
			Anim.to(main, { GroupTransparency = 0 }, 0.25)
			Anim.to(mainScale, { Scale = Win._scale or 1 }, 0.45, string.char(66,97,99,107))
			if not Win.ActiveTab and Win.Tabs[1] then Win:SelectTab(Win.Tabs[1], true) end
		else
			Anim.to(main, { GroupTransparency = 1 }, 0.2)
			Anim.to(mainScale, { Scale = 0.85 }, 0.2, string.char(73,110,79,117,116), function()
				if not Win.Visible then main.Visible = false end
			end)
		end
	end

	function Win:Minimize(v)
		if v == nil then v = not Win.Minimized end
		if v then
			for _, fn in ipairs(Win._closers) do safeCall(fn) end
		end
		Win.Minimized = v
		body.Visible = not v
		if resizeHandle then resizeHandle.Visible = not v end
		
		minIconMinus.Visible = not v
		minIconMax.Visible = v
		Anim.to(main, { Size = UDim2.fromOffset(W, v and HEAD_H or H) }, 0.3, string.char(66,97,99,107))
		Anim.to(main, { Position = clampMain(main.Position) }, 0.3, string.char(66,97,99,107))
	end

	function Win:SetTitle(t) titleL.Text = tostring(t) end

	function Win:Destroy()
		for _, c in ipairs(conns) do c:Disconnect() end
		table.clear(conns)
		gui:Destroy()
	end

	
	
	
	function Win:Confirm(o)
		o = o or {}
		local need = math.max(1, tonumber(o.Clicks) or 3)
		local clicks, closed = 0, false

		local dim = new(string.char(84,101,120,116,66,117,116,116,111,110), {
			Name = string.char(67,111,110,102,105,114,109), Text = "", AutoButtonColor = false, Active = true,
			Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 50,
		}, gui)
		Anim.to(dim, { BackgroundTransparency = 0.45 }, 0.25)

		local card = new(string.char(70,114,97,109,101), {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45),
			Size = UDim2.fromOffset(330, 190), BorderSizePixel = 0,
		}, dim)
		bind(card, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(66,103))
		cornerOf(card, Win.Radius)
		local cst = new(string.char(85,73,83,116,114,111,107,101), { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
		bind(cst, string.char(67,111,108,111,114), string.char(76,105,110,101))
		Anim.to(card, { Position = UDim2.fromScale(0.5, 0.5) }, 0.3, string.char(66,97,99,107))

		local t = text(card, o.Title or string.char(65,114,101,32,121,111,117,32,115,117,114,101,63), 16, string.char(84,101,120,116))
		t.Font = Enum.Font.GothamBold
		t.Position = UDim2.fromOffset(20, 16); t.Size = UDim2.new(1, -40, 0, 22)

		local note = text(card, o.Content or "", 12, string.char(68,105,109))
		note.Position = UDim2.fromOffset(20, 44); note.Size = UDim2.new(1, -40, 0, 56)
		note.TextWrapped = true; note.TextYAlignment = Enum.TextYAlignment.Top

		local status = text(card, "", 12, string.char(68,105,109))
		status.Position = UDim2.fromOffset(20, 104); status.Size = UDim2.new(1, -40, 0, 16)

		local bar = new(string.char(70,114,97,109,101), { Position = UDim2.fromOffset(20, 124), Size = UDim2.new(1, -40, 0, 4), BorderSizePixel = 0 }, card)
		bind(bar, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(73,116,101,109))
		cornerOf(bar, 2)
		local fill = new(string.char(70,114,97,109,101), { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0 }, bar)
		bind(fill, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(65,99,99,101,110,116))
		cornerOf(fill, 2)

		local function mkBtn(px, w, label)
			local b = new(string.char(84,101,120,116,66,117,116,116,111,110), {
				Position = UDim2.fromOffset(px, 142), Size = UDim2.fromOffset(w, 34), Text = label,
				Font = CurrentFont, AutoButtonColor = false, BorderSizePixel = 0, Active = true,
			}, card)
			regFont(b, 13)
			cornerOf(b, 8)
			return b
		end
		local cancel = mkBtn(20, 130, o.CancelText or string.char(67,97,110,99,101,108))
		bind(cancel, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(73,116,101,109))
		bind(cancel, string.char(84,101,120,116,67,111,108,111,114,51), string.char(84,101,120,116))
		local yes = mkBtn(160, 150, "")
		bind(yes, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(65,99,99,101,110,116))
		bind(yes, string.char(84,101,120,116,67,111,108,111,114,51), string.char(79,110))

		local function refresh()
			local left = need - clicks
			yes.Text = string.format(string.char(37,115,32,40,37,100,47,37,100,41), o.ConfirmText or string.char(89,101,115), clicks, need)
			status.Text = left > 0 and string.format(string.char(67,108,105,99,107,32,37,100,32,109,111,114,101,32,116,105,109,101,37,115,32,116,111,32,99,111,110,102,105,114,109), left, left == 1 and "" or string.char(115)) or string.char(67,111,110,102,105,114,109,101,100)
			Anim.to(fill, { Size = UDim2.fromScale(clicks / need, 1) }, 0.2)
		end

		local function close(cb)
			if closed then return end
			closed = true
			Anim.to(dim, { BackgroundTransparency = 1 }, 0.2)
			Anim.to(card, { Position = UDim2.fromScale(0.5, 0.42) }, 0.2)
			task.delay(0.25, function() if dim.Parent then dim:Destroy() end end)
			if cb then safeCall(cb) end
		end

		yes.MouseButton1Click:Connect(function()
			if closed then return end
			clicks += 1
			refresh()
			if clicks >= need then close(o.OnConfirm) end
		end)
		cancel.MouseButton1Click:Connect(function() close(o.OnCancel) end)
		refresh()
		return dim
	end

	local notifHolder = new(string.char(70,114,97,109,101), {
		Name = string.char(78,111,116,105,102,105,99,97,116,105,111,110,115), BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 14), Size = UDim2.fromOffset(300, 0),
		AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 20,
	}, gui)
	new(string.char(85,73,76,105,115,116,76,97,121,111,117,116), {
		Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
	}, notifHolder)
	local notifOrder = 0
	local liveNotifs = {}

	function Win:Notify(o)
		o = o or {}
		notifOrder += 1
		local hasImg = o.Image ~= nil
		local notifH = hasImg and 82 or 62
		local wrap = new(string.char(70,114,97,109,101), {
			Size = UDim2.new(1, 0, 0, notifH), BackgroundTransparency = 1, ClipsDescendants = true, LayoutOrder = notifOrder,
		}, notifHolder)
		local card = new(string.char(70,114,97,109,101), { Size = UDim2.new(1, 0, 1, 0), Position = UDim2.new(1, 40, 0, 0), BorderSizePixel = 0 }, wrap)
		bind(card, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(80,97,110,101,108))
		cornerOf(card, Win.Radius)
		local cs = new(string.char(85,73,83,116,114,111,107,101), { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
		bind(cs, string.char(67,111,108,111,114), string.char(76,105,110,101))
		local bar = new(string.char(70,114,97,109,101), { Size = UDim2.new(0, 3, 1, -16), Position = UDim2.fromOffset(8, 8), BorderSizePixel = 0 }, card)
		bind(bar, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(65,99,99,101,110,116))
		cornerOf(bar, 2)

		local x = 18
		if hasImg then
			thumb(card, o.Image, 18, (notifH - 46) / 2, 46)
			x = 74
		elseif o.Icon then
			local ic = Icons.make(card, o.Icon, 18, string.char(65,99,99,101,110,116))
			ic.Position = UDim2.fromOffset(18, 12)
			x = 46
		end
		local ty = hasImg and 14 or 10
		local t = text(card, o.Title or string.char(78,111,116,105,102,105,99,97,116,105,111,110), 13, string.char(84,101,120,116))
		t.Position = UDim2.fromOffset(x, ty); t.Size = UDim2.new(1, -x - 12, 0, 18)
		local c = text(card, o.Content or "", 12, string.char(68,105,109))
		c.Position = UDim2.fromOffset(x, ty + 20); c.Size = UDim2.new(1, -x - 12, 0, 20)
		local timer = new(string.char(70,114,97,109,101), { Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 2), BorderSizePixel = 0 }, card)
		bind(timer, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(65,99,99,101,110,116))

		local function dismiss()
			if not wrap.Parent then return end
			Anim.to(card, { Position = UDim2.new(1, 40, 0, 0) }, 0.25, string.char(73,110,79,117,116), function()
				Anim.to(wrap, { Size = UDim2.new(1, 0, 0, 0) }, 0.2, string.char(73,110,79,117,116), function()
					if wrap.Parent then wrap:Destroy() end
				end)
			end)
		end

		Anim.to(card, { Position = UDim2.new(0, 0, 0, 0) }, 0.4, string.char(66,97,99,107))
		local dur = o.Duration or 3
		Anim.to(timer, { Size = UDim2.new(0, 0, 0, 2) }, dur, string.char(76,105,110,101,97,114))
		task.delay(dur, dismiss)

		liveNotifs[#liveNotifs + 1] = wrap
		if #liveNotifs > 5 then
			local old = table.remove(liveNotifs, 1)
			if old and old.Parent then old:Destroy() end
		end
		return wrap
	end

	
	
	
	bubble = new(string.char(84,101,120,116,66,117,116,116,111,110), {
		Text = "", AutoButtonColor = false, BorderSizePixel = 0, Active = true, Visible = false,
		Size = UDim2.fromOffset(44, 44), Position = UDim2.new(0, 16, 0.5, -22),
	}, gui)
	bind(bubble, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(65,99,99,101,110,116))
	cornerOf(bubble, 22)
	local bi = Icons.make(bubble, cfg.ToggleIcon or string.char(109,101,110,117), 22, string.char(79,110))
	local function clampBubble(x, y)
		local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1920, 1080)
		local sz = bubble.AbsoluteSize
		x = min(max(x, 0), vp.X - sz.X)
		y = min(max(y, 0), vp.Y - sz.Y)
		return UDim2.fromOffset(x, y)
	end
	bi.AnchorPoint = Vector2.new(0.5, 0.5); bi.Position = UDim2.fromScale(0.5, 0.5)
	do
		local down, moved = nil, 0
		bubble.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				down = i.Position; moved = 0
			end
		end)
		keep(UIS.InputChanged:Connect(function(i)
			if down and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
				local d = i.Position - down
				moved = max(moved, d.Magnitude)
				local np = bubble.AbsolutePosition + Vector2.new(d.X, d.Y)
				bubble.Position = clampBubble(np.X, np.Y)
				down = i.Position
			end
		end))
		bubble.InputEnded:Connect(function(i)
			if down and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
				if moved < 6 then Win:Toggle() end
				down = nil
			end
		end)
	end

	local defaultToggle = cfg.ToggleKey or Enum.KeyCode.RightShift

	local cam = workspace.CurrentCamera
	if cam then
		keep(cam:GetPropertyChangedSignal(string.char(86,105,101,119,112,111,114,116,83,105,122,101)):Connect(function()
			Win._clampMain()
			bubble.Position = clampBubble(bubble.AbsolutePosition.X, bubble.AbsolutePosition.Y)
		end))
	end
	keep(UIS.InputBegan:Connect(function(i, gpe)
		if gpe then return end
		local saved = getFlag(string.char(84,111,103,103,108,101,75,101,121), nil)
		local k = (type(saved) == string.char(115,116,114,105,110,103) and Enum.KeyCode[saved]) or defaultToggle
		if i.KeyCode == k then Win:Toggle() end
	end))

	
	
	
	local function showGate(ks)
		local g = new(string.char(83,99,114,101,101,110,71,117,105), { Name = guiName .. string.char(95,75,101,121), ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 1000 })
		if not pcall(function() g.Parent = host end) or not g.Parent then g.Parent = LocalPlayer:WaitForChild(string.char(80,108,97,121,101,114,71,117,105)) end
		local dim = new(string.char(70,114,97,109,101), {
			Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 1, BorderSizePixel = 0, Active = true,
		}, g)
		Anim.to(dim, { BackgroundTransparency = 0.45 }, 0.3)

		local card = new(string.char(70,114,97,109,101), {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(340, 240), BorderSizePixel = 0,
		}, g)
		bind(card, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(66,103))
		cornerOf(card, Win.Radius)
		local cst = new(string.char(85,73,83,116,114,111,107,101), { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
		bind(cst, string.char(67,111,108,111,114), string.char(76,105,110,101))

		local t = text(card, ks.Title or string.char(75,101,121,32,114,101,113,117,105,114,101,100), 16, string.char(84,101,120,116))
		t.Font = Enum.Font.GothamBold
		t.Position = UDim2.fromOffset(20, 18); t.Size = UDim2.new(1, -40, 0, 22)
		local note = text(card, ks.Note or string.char(69,110,116,101,114,32,121,111,117,114,32,107,101,121,32,116,111,32,99,111,110,116,105,110,117,101,46), 12, string.char(68,105,109))
		note.Position = UDim2.fromOffset(20, 46); note.Size = UDim2.new(1, -40, 0, 40)
		note.TextWrapped = true; note.TextYAlignment = Enum.TextYAlignment.Top

		local boxF = new(string.char(70,114,97,109,101), { Position = UDim2.fromOffset(20, 96), Size = UDim2.new(1, -40, 0, 32), BorderSizePixel = 0 }, card)
		bind(boxF, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(80,97,110,101,108))
		cornerOf(boxF, 8)
		local box = new(string.char(84,101,120,116,66,111,120), {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -20, 1, 0),
			Text = "", PlaceholderText = string.char(80,97,115,116,101,32,121,111,117,114,32,107,101,121), ClearTextOnFocus = false,
			TextXAlignment = Enum.TextXAlignment.Left, Font = CurrentFont,
		}, boxF)
		regFont(box, 13)
		bind(box, string.char(84,101,120,116,67,111,108,111,114,51), string.char(84,101,120,116))
		bind(box, string.char(80,108,97,99,101,104,111,108,100,101,114,67,111,108,111,114,51), string.char(68,105,109))

		local status = text(card, "", 12, string.char(68,105,109))
		status.Position = UDim2.fromOffset(20, 136); status.Size = UDim2.new(1, -40, 0, 18)
		local function setStatus(msg, ok)
			status.Text = msg or ""
			Anim.to(status, { TextColor3 = ok and rgb(90, 220, 160) or rgb(255, 95, 95) }, 0.2)
		end

		local verify = new(string.char(84,101,120,116,66,117,116,116,111,110), {
			Position = UDim2.fromOffset(20, 170),
			Size = UDim2.new(ks.GetKeyUrl and 0.5 or 1, ks.GetKeyUrl and -26 or -40, 0, 38),
			Text = string.char(86,101,114,105,102,121), Font = Enum.Font.GothamBold, AutoButtonColor = false,
			BorderSizePixel = 0, Active = true,
		}, card)
		regFont(verify, 14)
		cornerOf(verify, 8)
		bind(verify, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(65,99,99,101,110,116))
		bind(verify, string.char(84,101,120,116,67,111,108,111,114,51), string.char(79,110))

		if ks.GetKeyUrl then
			local getk = new(string.char(84,101,120,116,66,117,116,116,111,110), {
				Position = UDim2.new(0.5, 6, 0, 170), Size = UDim2.new(0.5, -26, 0, 38),
				Text = string.char(71,101,116,32,107,101,121), Font = CurrentFont, AutoButtonColor = false,
				BorderSizePixel = 0, Active = true,
			}, card)
			regFont(getk, 14)
			cornerOf(getk, 8)
			bind(getk, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(73,116,101,109))
			bind(getk, string.char(84,101,120,116,67,111,108,111,114,51), string.char(84,101,120,116))
			getk.MouseButton1Click:Connect(function()
				if setclipboard then pcall(setclipboard, ks.GetKeyUrl) end
				setStatus(string.char(75,101,121,32,108,105,110,107,32,99,111,112,105,101,100,32,116,111,32,99,108,105,112,98,111,97,114,100), true)
			end)
		end

		local busy = false
		verify.MouseButton1Click:Connect(function()
			if busy then return end
			busy = true
			setStatus(string.char(67,104,101,99,107,105,110,103,46,46,46), true)
			task.spawn(function()
				local ok, msg = checkKey(ks, box.Text)
				busy = false
				setStatus(msg, ok)
				if not ok then return end
				if ks.Remember ~= false and writefile then
					pcall(writefile, saveName .. string.char(95,107,101,121,46,116,120,116), box.Text)
				end
				Win.Unlocked = true
				Win:Toggle(true)
				safeCall(ks.OnPass, Win)
				task.delay(0.5, function()
					Anim.to(card, { Position = UDim2.fromScale(0.5, 0.42) }, 0.25)
					Anim.to(dim, { BackgroundTransparency = 1 }, 0.3)
					task.delay(0.35, function() g:Destroy() end)
				end)
			end)
		end)
	end

	if cfg.KeySystem and cfg.KeySystem.Enabled then
		local ks = cfg.KeySystem
		task.spawn(function()
			local remembered
			if isfile and readfile and isfile(saveName .. string.char(95,107,101,121,46,116,120,116)) then
				pcall(function() remembered = readfile(saveName .. string.char(95,107,101,121,46,116,120,116)) end)
			end
			if remembered and remembered ~= "" then
				local ok = checkKey(ks, remembered)
				if ok then
					Win.Unlocked = true
					if cfg.StartOpen ~= false then Win:Toggle(true) end
					safeCall(ks.OnPass, Win)
					return
				end
			end
			showGate(ks)
		end)
	else
		Win.Unlocked = true
	end

	
	
	
	if cfg.LayoutTab ~= false then
		local L = Win:AddTab(string.char(76,97,121,111,117,116), string.char(108,97,121,111,117,116,45,116,101,109,112,108,97,116,101))

		L:AddSection(string.char(84,104,101,109,101))
		L:AddThemePreview({
			Title = string.char(84,104,101,109,101), Flag = string.char(84,104,101,109,101),
			Default = type(cfg.Theme) == string.char(115,116,114,105,110,103) and cfg.Theme or string.char(76,105,103,104,116),
			Callback = function(v) Win:SetTheme(v) end,
		})
		L:AddToggle({
			Title = string.char(65,110,105,109,97,116,101,100,32,97,99,99,101,110,116,32,99,111,108,111,117,114), Icon = string.char(115,112,97,114,107,108,101,115), Flag = string.char(65,99,99,101,110,116,67,121,99,108,101), Default = false,
			Callback = function(v) Win:SetAccentCycle(v) end,
		})

		L:AddSection(string.char(65,112,112,101,97,114,97,110,99,101))
		L:AddToggle({
			Title = string.char(66,111,114,100,101,114,115), Icon = string.char(115,113,117,97,114,101), Flag = string.char(66,111,114,100,101,114,115), Default = Win.Borders,
			Callback = function(v) Win:SetBorders(v) end,
		})
		L:AddSlider({
			Title = string.char(67,111,114,110,101,114,32,114,97,100,105,117,115), Icon = string.char(99,105,114,99,108,101,45,100,97,115,104,101,100), Min = 0, Max = 20, Step = 1, Flag = string.char(82,97,100,105,117,115),
			Default = Win.Radius, Callback = function(v) Win:SetRadius(v) end,
		})
		L:AddSlider({
			Title = string.char(66,97,99,107,103,114,111,117,110,100,32,111,112,97,99,105,116,121), Icon = string.char(100,114,111,112,108,101,116), Min = 0, Max = 100, Step = 5, Suffix = string.char(37),
			Flag = string.char(66,103,79,112,97,99,105,116,121), Default = 100, Callback = function(v) Win:SetBgOpacity(v) end,
		})
		L:AddSlider({
			Title = string.char(85,73,32,115,99,97,108,101), Icon = string.char(109,97,120,105,109,105,122,101,45,50), Min = 70, Max = 140, Step = 5, Suffix = string.char(37), Flag = string.char(83,99,97,108,101),
			Default = 100, Callback = function(v) Win:SetScale(v) end,
		})

		L:AddSection(string.char(84,121,112,111,103,114,97,112,104,121))
		L:AddFontPicker({
			Title = string.char(70,111,110,116), Flag = string.char(70,111,110,116), Default = string.char(68,101,110,107,79,110,101),
			Callback = function(v) Win:SetFont(v) end,
		})
		L:AddSlider({
			Title = string.char(70,111,110,116,32,115,105,122,101), Icon = string.char(116,121,112,101), Min = 70, Max = 160, Step = 5, Suffix = string.char(37), Flag = string.char(70,111,110,116,83,105,122,101),
			Default = 150, Callback = function(v) Win:SetFontSize(v) end,
		})
	end

	
	
	
	if cfg.Settings then
		local S = Win:AddTab(string.char(83,101,116,116,105,110,103,115), string.char(115,101,116,116,105,110,103,115))

		S:AddSection(string.char(77,111,116,105,111,110))
		S:AddToggle({
			Title = string.char(82,101,100,117,99,101,32,109,111,116,105,111,110), Icon = string.char(122,97,112,45,111,102,102), Flag = string.char(82,101,100,117,99,101,77,111,116,105,111,110), Default = false,
			Callback = function(v) Anim.reduce = v and true or false end,
		})

		S:AddSection(string.char(87,105,110,100,111,119,32,115,105,122,101))
		Win._sizeW = S:AddSlider({
			Title = string.char(87,105,100,116,104), Icon = string.char(109,111,118,101,45,104,111,114,105,122,111,110,116,97,108), Min = MIN_W, Max = 1600, Step = 10, Flag = string.char(87,105,110,87,105,100,116,104),
			Default = DEF_W, Callback = function(v) Win:SetSize(v, H) end,
		})
		Win._sizeH = S:AddSlider({
			Title = string.char(72,101,105,103,104,116), Icon = string.char(109,111,118,101,45,118,101,114,116,105,99,97,108), Min = MIN_H, Max = 1200, Step = 10, Flag = string.char(87,105,110,72,101,105,103,104,116),
			Default = DEF_H, Callback = function(v) Win:SetSize(W, v) end,
		})

		S:AddSection(string.char(67,111,110,116,114,111,108,115))
		S:AddKeybind({
			Title = string.char(84,111,103,103,108,101,32,107,101,121), Icon = string.char(107,101,121,98,111,97,114,100), Flag = string.char(84,111,103,103,108,101,75,101,121), Default = defaultToggle,
		})

		S:AddSection(string.char(67,111,110,102,105,103))
		S:AddButton({
			Title = string.char(67,111,112,121,32,99,111,110,102,105,103), Icon = string.char(99,111,112,121), Description = string.char(67,111,112,121,32,97,108,108,32,115,97,118,101,100,32,115,101,116,116,105,110,103,115,32,97,115,32,74,83,79,78),
			Callback = function()
				if setclipboard then pcall(setclipboard, HttpService:JSONEncode(Win.Flags)) end
			end,
		})
		S:AddButton({
			Title = string.char(82,101,115,101,116,32,116,111,32,100,101,102,97,117,108,116,115), Icon = string.char(114,111,116,97,116,101,45,99,99,119), Description = string.char(82,101,115,116,111,114,101,32,101,118,101,114,121,32,99,111,110,116,114,111,108,32,40,97,115,107,115,32,116,111,32,99,111,110,102,105,114,109,41),
			Callback = function()
				Win:Confirm({
					Title = string.char(82,101,115,101,116,32,97,108,108,32,115,101,116,116,105,110,103,115,63),
					Content = string.char(84,104,105,115,32,114,101,115,116,111,114,101,115,32,116,104,101,32,116,104,101,109,101,44,32,108,97,121,111,117,116,44,32,116,121,112,111,103,114,97,112,104,121,32,97,110,100,32,101,118,101,114,121,32,99,111,110,116,114,111,108,32,116,111,32,105,116,115,32,100,101,102,97,117,108,116,46,32,73,116,32,99,97,110,110,111,116,32,98,101,32,117,110,100,111,110,101,46),
					ConfirmText = string.char(89,101,115), CancelText = string.char(67,97,110,99,101,108), Clicks = 3,
					OnConfirm = function() Win:ResetConfig() end,
				})
			end,
		})

		S:AddSection(string.char(65,98,111,117,116))
		S:AddLabel(string.char(83,101,109,101,115,116,97,32,118) .. Semesta.Version)
	end

	
	keep(tabHolder:GetPropertyChangedSignal(string.char(67,97,110,118,97,115,80,111,115,105,116,105,111,110)):Connect(function()
		task.defer(function() moveIndicator(Win.ActiveTab, false) end)
	end))

	
	Win:SetTheme(getFlag(string.char(84,104,101,109,101), cfg.Theme or string.char(76,105,103,104,116)), false)
	if getFlag(string.char(65,99,99,101,110,116,67,121,99,108,101), false) then Win:SetAccentCycle(true) end
	if getFlag(string.char(66,111,114,100,101,114,115), nil) ~= nil then setAllBorders(getFlag(string.char(66,111,114,100,101,114,115), true) == true) end
	if getFlag(string.char(82,97,100,105,117,115), nil) then setAllRadius(getFlag(string.char(82,97,100,105,117,115), Win.Radius)) end

	local savedFont = getFlag(string.char(70,111,110,116), nil) or cfg.Font or string.char(68,101,110,107,79,110,101)
	if savedFont and Enum.Font[savedFont] then Win:SetFont(savedFont) end

	local savedFontSize = getFlag(string.char(70,111,110,116,83,105,122,101), nil) or cfg.FontSize or 150
	if savedFontSize then Win:SetFontSize(savedFontSize) end

	local savedBgOp = getFlag(string.char(66,103,79,112,97,99,105,116,121), nil)
	if savedBgOp ~= nil then Win:SetBgOpacity(savedBgOp) end

	Anim.reduce = getFlag(string.char(82,101,100,117,99,101,77,111,116,105,111,110), false) == true
	Win.Layout = getFlag(string.char(76,97,121,111,117,116), Win.Layout) == string.char(84,111,112,98,97,114) and string.char(84,111,112,98,97,114) or string.char(83,105,100,101,98,97,114)
	layout(true)

	local sw, sh = getFlag(string.char(87,105,110,87,105,100,116,104), nil), getFlag(string.char(87,105,110,72,101,105,103,104,116), nil)
	if sw and sh then Win:SetSize(sw, sh) end

	local savedScale = getFlag(string.char(83,99,97,108,101), nil)
	if savedScale then
		Win._scale = clamp(savedScale / 100, 0.7, 1.4)
		mainScale.Scale = Win._scale
	end

	task.defer(function() moveIndicator(Win.ActiveTab, true) end)

	if cfg.StartOpen ~= false and Win.Unlocked then Win:Toggle(true) end
	
	function Win:_loading(o)
		o = o or {}
		local dur = tonumber(o.Duration) or 1.2
		local ov = new(string.char(70,114,97,109,101), {
			Name = string.char(76,111,97,100,105,110,103), Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, ZIndex = 100, Active = true,
		}, main)
		bind(ov, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(66,103))
		cornerOf(ov, Win.Radius)

		local logo = Icons.make(ov, o.Icon or string.char(115,112,97,114,107,108,101,115), 44, string.char(65,99,99,101,110,116))
		logo.AnchorPoint = Vector2.new(0.5, 0.5); logo.Position = UDim2.new(0.5, 0, 0.5, -44)

		local title = text(ov, o.Title or string.char(76,111,97,100,105,110,103), 18, string.char(84,101,120,116))
		title.Size = UDim2.new(1, 0, 0, 22); title.Position = UDim2.new(0, 0, 0.5, -10)
		title.TextXAlignment = Enum.TextXAlignment.Center

		local sub = text(ov, o.Subtitle or string.char(80,108,101,97,115,101,32,119,97,105,116,46,46,46), 12, string.char(68,105,109))
		sub.Size = UDim2.new(1, 0, 0, 16); sub.Position = UDim2.new(0, 0, 0.5, 14)
		sub.TextXAlignment = Enum.TextXAlignment.Center

		local track = new(string.char(70,114,97,109,101), {
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 42),
			Size = UDim2.fromOffset(220, 4), BorderSizePixel = 0,
		}, ov)
		bind(track, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(73,116,101,109))
		cornerOf(track, 2)
		local fill = new(string.char(70,114,97,109,101), { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0 }, track)
		bind(fill, string.char(66,97,99,107,103,114,111,117,110,100,67,111,108,111,114,51), string.char(65,99,99,101,110,116))
		cornerOf(fill, 2)

		local finished = false
		function Win:SetLoading(label, pct)
			if finished then return end
			if label then sub.Text = tostring(label) end
			if pct then Anim.to(fill, { Size = UDim2.fromScale(min(max(pct / 100, 0), 1), 1) }, 0.3) end
		end

		function Win:FinishLoading()
			if finished then return end
			finished = true
			Anim.to(fill, { Size = UDim2.fromScale(1, 1) }, 0.2)
			task.delay(0.2, function()
				Anim.to(ov, { BackgroundTransparency = 1 }, 0.3)
				Anim.to(title, { TextTransparency = 1 }, 0.3)
				Anim.to(sub, { TextTransparency = 1 }, 0.3)
				Anim.to(track, { BackgroundTransparency = 1 }, 0.3)
				Anim.to(fill, { BackgroundTransparency = 1 }, 0.3)
				if logo:IsA(string.char(73,109,97,103,101,76,97,98,101,108)) or logo:IsA(string.char(73,109,97,103,101,66,117,116,116,111,110)) then
					Anim.to(logo, { ImageTransparency = 1 }, 0.3)
				end
				task.delay(0.35, function() if ov.Parent then ov:Destroy() end end)
			end)
		end

		if o.Manual then
			Anim.to(fill, { Size = UDim2.fromScale(0.85, 1) }, dur)
		else
			Anim.to(fill, { Size = UDim2.fromScale(1, 1) }, dur)
			task.delay(dur, function() Win:FinishLoading() end)
		end
	end

	if cfg.Loading ~= false then
		local lo = type(cfg.Loading) == string.char(116,97,98,108,101) and cfg.Loading or {}
		lo.Title = lo.Title or cfg.Title or string.char(76,111,97,100,105,110,103)
		Win:_loading(lo)
	end

	return Win
end

return Semesta

end)()

local DSETE_THEME = {
	Bg = Color3.fromRGB(16, 16, 16),
	Panel = Color3.fromRGB(16, 16, 16),
	Item = Color3.fromRGB(16, 16, 16),
	Line = Color3.fromRGB(30, 30, 30),
	Accent = Color3.fromRGB(255, 255, 255),
	Text = Color3.fromRGB(235, 235, 235),
	Dim = Color3.fromRGB(160, 160, 160),
	On = Color3.fromRGB(16, 16, 16),
}

local Win = Semesta:CreateWindow({
	Title = string.char(68,83,69,84,69,32,32,72,85,66),
	Size = Vector2.new(620, 440),
	Layout = string.char(83,105,100,101,98,97,114),
	Theme = DSETE_THEME,
	SaveName = string.char(68,83,69,84,69,95,72,85,66,95,82,73,79,50),
	GuiName = string.char(68,83,69,84,69,95,72,85,66),
	ToggleKey = Enum.KeyCode.RightShift,
	ToggleIcon = string.char(109,101,110,117),
	Icon = string.char(99,114,111,115,115,104,97,105,114),
	Borders = true,
	StartOpen = true,
	Settings = false,
	LayoutTab = false,
	Bubble = true,
})

local function isOurImageName(n)
	return n == string.char(68,83,69,84,69,66,103) or n == string.char(68,83,69,84,69,83,104,97,100,101) or n == string.char(68,83,69,84,69,66,117,98,98,108,101,73,109,103)
end

local function isOldOrangeAccent(c)
	if not c then return false end
	local r, g, b = c.R * 255, c.G * 255, c.B * 255
	return r > 170 and g > 70 and g < 195 and b < 150 and r > (g + 8)
end

local function isAccentColor(c)
	if not c then return false end
	local r, g, b = c.R * 255, c.G * 255, c.B * 255
	
	if r > 235 and g > 235 and b > 235 then return true end
	local maxc = math.max(r, g, b)
	local minc = math.min(r, g, b)
	
	return (maxc - minc) > 35 and maxc > 55
end

local function paintObj(d)
	local n = tostring(d.Name):lower()
	if isOurImageName(d.Name) then return end

	local isKnob = n:find(string.char(107,110,111,98)) or n:find(string.char(100,111,116)) or n:find(string.char(116,104,117,109,98)) or n:find(string.char(104,97,110,100,108,101))
		or n:find(string.char(99,104,101,99,107,109,97,114,107)) or n:find(string.char(116,105,99,107)) or n:find(string.char(99,105,114,99,108,101)) or n:find(string.char(109,97,114,107,101,114))
		or n:find(string.char(116,111,103,103,108,101)) and n:find(string.char(98,116,110))
	local isIcon = n:find(string.char(105,99,111,110)) or n:find(string.char(99,104,101,118)) or n:find(string.char(97,114,114,111,119)) or n == string.char(108,111,103,111)

	if d:IsA(string.char(70,114,97,109,101)) or d:IsA(string.char(83,99,114,111,108,108,105,110,103,70,114,97,109,101)) or d:IsA(string.char(84,101,120,116,66,117,116,116,111,110)) or d:IsA(string.char(84,101,120,116,66,111,120))
		or d:IsA(string.char(67,97,110,118,97,115,71,114,111,117,112)) or d:IsA(string.char(84,101,120,116,76,97,98,101,108)) or d:IsA(string.char(73,109,97,103,101,66,117,116,116,111,110)) or d:IsA(string.char(73,109,97,103,101,76,97,98,101,108)) then

		if d:IsA(string.char(73,109,97,103,101,76,97,98,101,108)) or d:IsA(string.char(73,109,97,103,101,66,117,116,116,111,110)) then
			
			if isOurImageName(d.Name) then return end
			
			if d.BackgroundTransparency < 1 then
				local bg = d.BackgroundColor3
				if isOldOrangeAccent(bg) then
					d.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
				elseif isAccentColor(bg) then
					
				elseif not isKnob then
					d.BackgroundColor3 = Color3.fromRGB(16, 16, 16)
				end
			end
		else
			if d.BackgroundTransparency < 1 then
				local bg = d.BackgroundColor3
				if not isAccentColor(bg) and not isKnob then
					d.BackgroundColor3 = Color3.fromRGB(16, 16, 16)
				end
			else
				
				if d:IsA(string.char(70,114,97,109,101)) or d:IsA(string.char(83,99,114,111,108,108,105,110,103,70,114,97,109,101)) or d:IsA(string.char(67,97,110,118,97,115,71,114,111,117,112)) or d:IsA(string.char(84,101,120,116,66,117,116,116,111,110)) then
					d.BackgroundColor3 = Color3.fromRGB(16, 16, 16)
				end
			end
		end

		local st = d:FindFirstChildOfClass(string.char(85,73,83,116,114,111,107,101))
		if st then
			if isOldOrangeAccent(st.Color) then
				st.Color = Color3.fromRGB(255, 255, 255)
				st.Transparency = 0.2
			elseif not isAccentColor(st.Color) then
				st.Color = Color3.fromRGB(30, 30, 30)
				st.Transparency = 0.35
			end
		end
	end

	if d:IsA(string.char(84,101,120,116,76,97,98,101,108)) or d:IsA(string.char(84,101,120,116,66,117,116,116,111,110)) or d:IsA(string.char(84,101,120,116,66,111,120)) then
		local tc = d.TextColor3
		if isOldOrangeAccent(tc) then
			d.TextColor3 = Color3.fromRGB(255, 255, 255)
		elseif isAccentColor(tc) then
			
		else
			local bright = (tc.R + tc.G + tc.B) / 3
			if bright < 0.2 then
				d.TextColor3 = Color3.fromRGB(235, 235, 235)
			elseif bright > 0.85 then
				d.TextColor3 = Color3.fromRGB(235, 235, 235)
			end
		end
		
		if d:IsA(string.char(84,101,120,116,66,111,120)) then
			pcall(function() d.PlaceholderColor3 = Color3.fromRGB(130, 130, 130) end)
		end
	end

	if d:IsA(string.char(73,109,97,103,101,76,97,98,101,108)) or d:IsA(string.char(73,109,97,103,101,66,117,116,116,111,110)) then
		if (not isOurImageName(d.Name)) and (isIcon or n:find(string.char(105,99,111,110))) then
			local ic = d.ImageColor3
			if isOldOrangeAccent(ic) then
				d.ImageColor3 = Color3.fromRGB(255, 255, 255)
			elseif not isAccentColor(ic) then
				local bright = (ic.R + ic.G + ic.B) / 3
				if bright < 0.25 or bright > 0.8 then
					d.ImageColor3 = Color3.fromRGB(220, 220, 220)
				end
			end
		end
	end
end

local function keepBubbleVisible()
	local gui = Win.Gui
	if not gui then return end
	for _, d in ipairs(gui:GetDescendants()) do
		if not (d:IsA(string.char(84,101,120,116,66,117,116,116,111,110)) or d:IsA(string.char(73,109,97,103,101,66,117,116,116,111,110))) then continue end
		local isOur = (d.Name == string.char(68,83,69,84,69,66,117,98,98,108,101)) or (d:FindFirstChild(string.char(68,83,69,84,69,66,117,98,98,108,101,73,109,103)) ~= nil)
		if not isOur then continue end
		pcall(function()
			d.Visible = true
			d.Active = true
			d.ZIndex = 50
		end)
	end
end

local function forceDark()
	pcall(function()
		if Win.Main then
			Win.Main.BackgroundColor3 = Color3.fromRGB(16, 16, 16)
		end
	end)
	pcall(function()
		local gui = Win.Gui
		if not gui then return end
		for _, d in ipairs(gui:GetDescendants()) do
			pcall(paintObj, d)
		end
	end)
	
	pcall(function()
		local gui = Win.Gui
		if not gui then return end
		for _, d in ipairs(gui:GetDescendants()) do
			if d:IsA(string.char(70,114,97,109,101)) or d:IsA(string.char(83,99,114,111,108,108,105,110,103,70,114,97,109,101)) or d:IsA(string.char(67,97,110,118,97,115,71,114,111,117,112)) then
				local n = tostring(d.Name):lower()
				if n:find(string.char(115,105,100,101)) or n:find(string.char(108,101,102,116)) or n:find(string.char(116,97,98)) or n:find(string.char(99,111,110,116,101,110,116)) or n:find(string.char(112,97,103,101))
					or n:find(string.char(98,111,100,121)) or n:find(string.char(109,97,105,110)) or n:find(string.char(99,111,110,116,97,105,110,101,114)) or n:find(string.char(104,111,108,100,101,114))
					or n:find(string.char(108,105,115,116)) or n:find(string.char(115,101,99,116,105,111,110)) or n:find(string.char(112,97,110,101,108)) or n:find(string.char(115,99,114,111,108,108))
					or n:find(string.char(99,97,110,118,97,115)) or n:find(string.char(116,111,112,98,97,114)) or n:find(string.char(104,101,97,100,101,114)) then
					if d.BackgroundTransparency < 1 and not isAccentColor(d.BackgroundColor3) then
						d.BackgroundColor3 = Color3.fromRGB(16, 16, 16)
					elseif d.BackgroundTransparency >= 1 then
						d.BackgroundColor3 = Color3.fromRGB(16, 16, 16)
					end
				end
			end
		end
	end)
	pcall(hideWindowControls)
	pcall(keepBubbleVisible)
end

pcall(function() Win:SetTheme(DSETE_THEME, false) end)
pcall(function() Win:SetFlag(string.char(84,104,101,109,101), string.char(68,83,69,84,69)) end)

local _origSetTheme = Win.SetTheme
Win.SetTheme = function(self, v, animate)
	local r = _origSetTheme(self, DSETE_THEME, animate)
	pcall(function() Win:SetFlag(string.char(84,104,101,109,101), string.char(68,83,69,84,69)) end)
	task.defer(forceDark)
	return r
end

forceDark()
task.defer(forceDark)
task.delay(0.05, forceDark)
task.delay(0.15, forceDark)
task.delay(0.4, forceDark)
task.delay(1.0, forceDark)
task.delay(2.0, forceDark)

pcall(function()
	if Win.Gui then
		Win.Gui.DescendantAdded:Connect(function(d)
			task.defer(function()
				pcall(paintObj, d)
				if d:IsA(string.char(71,117,105,79,98,106,101,99,116)) then
					for _, c in ipairs(d:GetDescendants()) do pcall(paintObj, c) end
				end
			end)
		end)
	end
end)

task.spawn(function()
	local _gui = Win.Gui
	while _gui and _gui.Parent do
		pcall(forceDark)
		task.wait(0.4)
	end
end)

task.spawn(function()
	while Win.Gui and Win.Gui.Parent do
		pcall(keepBubbleVisible)
		task.wait(0.25)
	end
end)

do
	local gui = Win.Gui
	local main = Win.Main
	if main and BG_ASSET then
		local bg = Instance.new(string.char(73,109,97,103,101,76,97,98,101,108))
		bg.Name = string.char(68,83,69,84,69,66,103)
		bg.BackgroundTransparency = 1
		bg.Size = UDim2.fromScale(1, 1)
		bg.Position = UDim2.fromScale(0, 0)
		bg.Image = BG_ASSET
		bg.ScaleType = Enum.ScaleType.Crop
		bg.ImageTransparency = 0.20
		bg.ZIndex = 0
		bg.Parent = main

		local shade = Instance.new(string.char(70,114,97,109,101))
		shade.Name = string.char(68,83,69,84,69,83,104,97,100,101)
		shade.BackgroundColor3 = Color3.fromRGB(8, 8, 10)
		shade.BackgroundTransparency = 0.30
		shade.BorderSizePixel = 0
		shade.Size = UDim2.fromScale(1, 1)
		shade.ZIndex = 0
		shade.Parent = main
	end

	pcall(function() Win:SetFont(string.char(71,111,116,104,97,109)) end)
	pcall(function() Win:SetBgOpacity(100) end)
	pcall(function() Win.Main.BackgroundColor3 = Color3.fromRGB(16, 16, 16) end)
	pcall(function()
		for _, obj in ipairs(Win.Main:GetDescendants()) do
			if obj:IsA(string.char(70,114,97,109,101)) and (obj.Name == string.char(83,105,100,101) or obj.Name == string.char(84,111,112,98,97,114) or obj.Name == string.char(67,111,110,116,101,110,116)) then
				obj.BackgroundColor3 = Color3.fromRGB(16, 16, 16)
			end
		end
	end)

	local function isBubble(d)
		if not (d:IsA(string.char(84,101,120,116,66,117,116,116,111,110)) or d:IsA(string.char(73,109,97,103,101,66,117,116,116,111,110))) then return false end
		if d.Name == string.char(68,83,69,84,69,66,117,98,98,108,101) or d:FindFirstChild(string.char(68,83,69,84,69,66,117,98,98,108,101,73,109,103)) then return true end
		local nl = tostring(d.Name):lower()
		return nl:find(string.char(98,117,98,98,108,101)) or nl:find(string.char(102,108,111,97,116)) or nl:find(string.char(102,97,98)) or nl:find(string.char(116,111,103,103,108,101))
	end

	local function makeDraggable(obj)
		if obj:GetAttribute(string.char(68,83,69,84,69,95,68,114,97,103)) then return end
		obj:SetAttribute(string.char(68,83,69,84,69,95,68,114,97,103), true)
		local dragging, dragInput, startPos, startUd
		obj.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				startPos = input.Position
				startUd = obj.Position
				input.Changed:Connect(function()
					if input.UserInputState == Enum.UserInputState.End then dragging = false end
				end)
			end
		end)
		obj.InputChanged:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
				dragInput = input
			end
		end)
		UIS.InputChanged:Connect(function(input)
			if input == dragInput and dragging and startUd then
				local delta = input.Position - startPos
				obj.Position = UDim2.new(startUd.X.Scale, startUd.X.Offset + delta.X, startUd.Y.Scale, startUd.Y.Offset + delta.Y)
			end
		end)
	end

	local function styleBubble(d)
		pcall(function()
			d.Visible = true
			d.Active = true
			d.Draggable = false
			d.ZIndex = 50
			d.Size = UDim2.fromOffset(72, 72)
			d.AutoButtonColor = false
		end)
		if BG_ASSET then
			pcall(function() d.BackgroundTransparency = 1 end)
			local stroke = d:FindFirstChildOfClass(string.char(85,73,83,116,114,111,107,101))
			if stroke then stroke:Destroy() end
			for _, c in ipairs(d:GetChildren()) do
				if (c:IsA(string.char(73,109,97,103,101,76,97,98,101,108)) or c:IsA(string.char(73,109,97,103,101,66,117,116,116,111,110))) and c.Name ~= string.char(68,83,69,84,69,66,117,98,98,108,101,73,109,103) then
					c.Visible = false
				end
				if c:IsA(string.char(84,101,120,116,76,97,98,101,108)) then c.Visible = false end
				if c:IsA(string.char(70,114,97,109,101)) and tostring(c.Name):match(string.char(94,73,99,111,110,95)) then c.Visible = false end
			end
			local img = d:FindFirstChild(string.char(68,83,69,84,69,66,117,98,98,108,101,73,109,103))
			if not img then
				img = Instance.new(string.char(73,109,97,103,101,76,97,98,101,108))
				img.Name = string.char(68,83,69,84,69,66,117,98,98,108,101,73,109,103)
				img.BackgroundTransparency = 1
				img.Size = UDim2.fromScale(1, 1)
				img.ScaleType = Enum.ScaleType.Crop
				img.ZIndex = 51
				img.Parent = d
				local corner = Instance.new(string.char(85,73,67,111,114,110,101,114))
				corner.CornerRadius = UDim.new(1, 0)
				corner.Parent = img
			end
			img.Image = BG_ASSET
			img.Visible = true
			img.ImageTransparency = 0
			if d:IsA(string.char(84,101,120,116,66,117,116,116,111,110)) then d.Text = "" end
		else
			pcall(function()
				d.BackgroundColor3 = Color3.fromRGB(16, 16, 16)
				d.BackgroundTransparency = 0
				if d:IsA(string.char(84,101,120,116,66,117,116,116,111,110)) then
					d.Text = string.char(68)
					d.TextColor3 = Color3.fromRGB(235, 235, 235)
					d.Font = Enum.Font.GothamBold
					d.TextSize = 28
				end
			end)
			local corner = d:FindFirstChildOfClass(string.char(85,73,67,111,114,110,101,114)) or Instance.new(string.char(85,73,67,111,114,110,101,114))
			corner.CornerRadius = UDim.new(1, 0)
			corner.Parent = d
			local stroke = d:FindFirstChildOfClass(string.char(85,73,83,116,114,111,107,101)) or Instance.new(string.char(85,73,83,116,114,111,107,101))
			stroke.Color = Color3.fromRGB(45, 45, 45)
			stroke.Thickness = 1
			stroke.Parent = d
		end
		makeDraggable(d)
	end

	local function ensureBubble()
		if not gui then return end
		local found = nil
		for _, d in ipairs(gui:GetDescendants()) do
			if isBubble(d) then found = d break end
		end
		if not found then
			local bub = Instance.new(string.char(73,109,97,103,101,66,117,116,116,111,110))
			bub.Name = string.char(68,83,69,84,69,66,117,98,98,108,101)
			bub.Size = UDim2.fromOffset(72, 72)
			bub.Position = UDim2.new(0.08, 0, 0.35, 0)
			bub.BackgroundColor3 = Color3.fromRGB(16, 16, 16)
			bub.BackgroundTransparency = BG_ASSET and 1 or 0
			bub.AutoButtonColor = false
			bub.ZIndex = 50
			bub.Parent = gui
			found = bub
		end
		if found and not found:GetAttribute(string.char(68,83,69,84,69,95,67,108,105,99,107)) then
			found:SetAttribute(string.char(68,83,69,84,69,95,67,108,105,99,107), true)
			found.MouseButton1Click:Connect(function()
				pcall(function() Win:Toggle() end)
			end)
		end
		if found then styleBubble(found) end
	end

	local function hideWindowControls()
		local gui0 = Win.Gui
		local main0 = Win.Main
		if not gui0 then return end
		for _, d in ipairs(gui0:GetDescendants()) do
			if d:IsA(string.char(84,101,120,116,66,117,116,116,111,110)) or d:IsA(string.char(73,109,97,103,101,66,117,116,116,111,110)) then
				local isOurBubble = d.Name == string.char(68,83,69,84,69,66,117,98,98,108,101) or d:FindFirstChild(string.char(68,83,69,84,69,66,117,98,98,108,101,73,109,103)) ~= nil
				if not isOurBubble then
					local nl = tostring(d.Name):lower()
					local txt = ""
					pcall(function() if d:IsA(string.char(84,101,120,116,66,117,116,116,111,110)) then txt = tostring(d.Text):lower() end end)
					local inMain = main0 and d:IsDescendantOf(main0)
					local isClose = nl:find(string.char(99,108,111,115,101)) or txt == string.char(120) or txt == string.char(226,156,149) or txt == string.char(195,151) or txt == string.char(226,156,150)
					local isMin = nl:find(string.char(109,105,110,105,109,105)) or nl:find(string.char(109,105,110,105,109,105,122,101)) or nl:find(string.char(109,105,110,117,115)) or txt == string.char(45) or txt == string.char(95) or txt == string.char(226,128,148) or txt == string.char(226,128,147)
					local isHamburger = nl:find(string.char(99,111,108,108,97,112,115,101)) or nl:find(string.char(104,97,109,98,117,114,103,101,114)) or nl:find(string.char(98,117,114,103,101,114)) or nl == string.char(108,105,110,101,115) or nl == string.char(108,105,110,101) or nl == string.char(109,101,110,117) or nl:find(string.char(116,111,103,103,108,101))
					if not isHamburger then
						local lineFrames = 0
						for _, c in ipairs(d:GetChildren()) do
							if c:IsA(string.char(70,114,97,109,101)) then
								local okS, sz = pcall(function() return c.AbsoluteSize end)
								if okS and sz and sz.X >= 6 and sz.Y <= 5 and sz.Y > 0 then
									lineFrames = lineFrames + 1
								end
							end
						end
						if lineFrames >= 3 then isHamburger = true end
					end
					local shouldHide = (inMain and (isClose or isMin)) or isHamburger
					if shouldHide then
						pcall(function()
							d.Visible = false
							d.Active = false
							d.AutoButtonColor = false
							d.Size = UDim2.fromOffset(0, 0)
							d.Position = UDim2.new(2, 0, 2, 0)
						end)
					end
				end
			end
		end
	end

	ensureBubble()
	hideWindowControls()
	task.spawn(function()
		while Win and Win.Gui and Win.Gui.Parent do
			pcall(ensureBubble)
			pcall(hideWindowControls)
			task.wait(0.5)
		end
	end)
end

local AimTab = Win:AddTab(string.char(65,105,109,98,111,116), string.char(99,114,111,115,115,104,97,105,114))
local VisTab = Win:AddTab(string.char(86,105,115,117,97,108), string.char(101,121,101))
local IgnTab = Win:AddTab(string.char(73,103,110,111,114,101), string.char(117,115,101,114,45,109,105,110,117,115))
local CfgTab = Win:AddTab(string.char(65,106,117,115,116,101,115), string.char(115,101,116,116,105,110,103,115))

AimTab:AddSection(string.char(77,105,114,97))
AimTab:AddToggle({ Title = string.char(65,116,105,118,97,114,32,97,105,109,98,111,116), Flag = string.char(65,105,109,79,110), Default = false, Callback = function(v)
	S.aim = v
	if not v then S.aimOn = false end
end })
AimTab:AddDropdown({ Title = string.char(77,111,100,111,32,100,101,32,97,116,105,118,97,195,167,195,163,111), Flag = string.char(65,105,109,77,111,100,101), Options = {string.char(72,111,108,100), string.char(84,111,103,103,108,101), string.char(65,108,119,97,121,115)}, Default = string.char(72,111,108,100), Callback = function(v) S.mode = v S.aimOn = false end })
AimTab:AddDropdown({ Title = string.char(65,108,118,111), Flag = string.char(65,105,109,84,97,114,103,101,116), Options = {string.char(77,105,114,97,32,40,70,79,86,41), string.char(77,97,105,115,32,112,101,114,116,111)}, Default = string.char(77,105,114,97,32,40,70,79,86,41), Callback = function(v) S.targetMode = v end })
AimTab:AddDropdown({ Title = string.char(79,114,105,103,101,109,32,100,111,32,70,79,86), Flag = string.char(65,105,109,79,114,105,103,105,110), Options = {string.char(67,101,110,116,114,111), string.char(77,111,117,115,101)}, Default = string.char(67,101,110,116,114,111), Callback = function(v) S.fovMode = v end })
AimTab:AddSlider({ Title = string.char(82,97,105,111,32,100,111,32,70,79,86), Flag = string.char(65,105,109,70,111,118), Min = 40, Max = 500, Step = 1, Default = 135, Callback = function(v) S.fov = v end })
AimTab:AddSlider({ Title = string.char(83,117,97,118,105,100,97,100,101), Flag = string.char(65,105,109,83,109,111,111,116,104), Min = 0, Max = 100, Step = 1, Default = 16, Callback = function(v) S.smooth = v / 100 end })
AimTab:AddToggle({ Title = string.char(73,103,110,111,114,97,114,32,116,105,109,101), Flag = string.char(65,105,109,84,101,97,109), Default = true, Callback = function(v) S.team = v end })
AimTab:AddToggle({ Title = string.char(77,111,115,116,114,97,114,32,99,195,173,114,99,117,108,111,32,70,79,86), Flag = string.char(65,105,109,83,104,111,119,70,111,118), Default = true, Callback = function(v) S.showFov = v end })
AimTab:AddDropdown({ Title = string.char(84,101,99,108,97,32,100,97,32,109,105,114,97), Flag = string.char(65,105,109,75,101,121), Options = {string.char(77,66,49), string.char(77,66,50), string.char(77,66,51), string.char(81), string.char(69), string.char(70), string.char(67), string.char(90), string.char(88), string.char(76,101,102,116,65,108,116), string.char(76,101,102,116,67,111,110,116,114,111,108)}, Default = string.char(77,66,50), Callback = function(v) S.aimKey = v end })

VisTab:AddSection(string.char(69,83,80))
VisTab:AddToggle({ Title = string.char(65,116,105,118,97,114,32,69,83,80), Flag = string.char(69,115,112,79,110), Default = true, Callback = function(v) S.esp = v end })
VisTab:AddToggle({ Title = string.char(66,111,120,32,51,68), Flag = string.char(69,115,112,66,111,120,51,68), Default = true, Callback = function(v) S.box3d = v end })
VisTab:AddToggle({ Title = string.char(83,107,101,108,101,116,111,110), Flag = string.char(69,115,112,83,107,101,108), Default = true, Callback = function(v) S.skeleton = v end })
VisTab:AddToggle({ Title = string.char(78,111,109,101), Flag = string.char(69,115,112,78,97,109,101), Default = true, Callback = function(v) S.names = v end })
VisTab:AddToggle({ Title = string.char(68,105,115,116,195,162,110,99,105,97), Flag = string.char(69,115,112,68,105,115,116), Default = true, Callback = function(v) S.dist = v end })
VisTab:AddToggle({ Title = string.char(86,105,100,97), Flag = string.char(69,115,112,72,112), Default = true, Callback = function(v) S.hp = v end })
VisTab:AddSlider({ Title = string.char(65,108,99,97,110,99,101,32,100,111,32,69,83,80), Flag = string.char(69,115,112,82,97,110,103,101), Min = 100, Max = 5000, Step = 50, Default = 1800, Callback = function(v) S.maxDist = v end })
VisTab:AddDropdown({ Title = string.char(67,111,114,32,100,111,32,69,83,80), Flag = string.char(69,115,112,67,111,108,111,114), Options = {string.char(66,114,97,110,99,111), string.char(76,97,114,97,110,106,97), string.char(82,111,120,111), string.char(67,105,97,110,111), string.char(86,101,114,100,101)}, Default = string.char(66,114,97,110,99,111), Callback = function(v)
	if v == string.char(66,114,97,110,99,111) then S.espColor = Color3.fromRGB(255, 255, 255)
	elseif v == string.char(82,111,120,111) then S.espColor = Color3.fromRGB(170, 120, 255)
	elseif v == string.char(67,105,97,110,111) then S.espColor = Color3.fromRGB(90, 220, 255)
	elseif v == string.char(86,101,114,100,101) then S.espColor = Color3.fromRGB(120, 220, 160)
	else S.espColor = Color3.fromRGB(255, 132, 92) end
end })

IgnTab:AddSection(string.char(74,111,103,97,100,111,114,101,115))
local ignoreLabel = IgnTab:AddLabel(string.char(73,103,110,111,114,97,100,111,115,58,32,110,101,110,104,117,109))
local function refreshIgnoreList()
	local names = {}
	for name, on in pairs(S.ignore) do if on then table.insert(names, name) end end
	table.sort(names)
	if #names == 0 then ignoreLabel:Set(string.char(73,103,110,111,114,97,100,111,115,58,32,110,101,110,104,117,109)) else ignoreLabel:Set(string.char(73,103,110,111,114,97,100,111,115,58,32) .. table.concat(names, string.char(44,32))) end
end
local function getPlayerNames()
	local t = {string.char(78,101,110,104,117,109)}
	for _, p in ipairs(Players:GetPlayers()) do if p ~= LP then table.insert(t, p.Name) end end
	table.sort(t)
	return t
end
local selectedName = string.char(78,101,110,104,117,109)
local ignoreDropdown = IgnTab:AddDropdown({ Title = string.char(83,101,108,101,99,105,111,110,97,114,32,106,111,103,97,100,111,114), Flag = string.char(73,103,110,83,101,108), Options = getPlayerNames(), Default = string.char(78,101,110,104,117,109), Callback = function(v)
	selectedName = v
	S.selectedIgnore = (v ~= string.char(78,101,110,104,117,109)) and v or nil
end })
IgnTab:AddButton({ Title = string.char(65,116,117,97,108,105,122,97,114,32,108,105,115,116,97), Callback = function()
	pcall(function() ignoreDropdown:Refresh(getPlayerNames(), selectedName or string.char(78,101,110,104,117,109)) end)
	Win:Notify({ Title = string.char(68,83,69,84,69,32,72,85,66), Content = string.char(76,105,115,116,97,32,97,116,117,97,108,105,122,97,100,97,46), Duration = 2 })
end })
IgnTab:AddButton({ Title = string.char(73,103,110,111,114,97,114,32,115,101,108,101,99,105,111,110,97,100,111), Callback = function()
	if S.selectedIgnore then S.ignore[S.selectedIgnore] = true refreshIgnoreList() end
end })
IgnTab:AddButton({ Title = string.char(82,101,109,111,118,101,114,32,115,101,108,101,99,105,111,110,97,100,111), Callback = function()
	if S.selectedIgnore then S.ignore[S.selectedIgnore] = nil refreshIgnoreList() end
end })
IgnTab:AddButton({ Title = string.char(76,105,109,112,97,114,32,108,105,115,116,97), Callback = function()
	S.ignore = {}
	refreshIgnoreList()
end })

CfgTab:AddSection(string.char(73,110,116,101,114,102,97,99,101))
CfgTab:AddDropdown({ Title = string.char(84,101,109,97), Flag = string.char(85,73,84,104,101,109,101), Options = {string.char(68,83,69,84,69), string.char(77,105,100,110,105,103,104,116), string.char(79,98,115,105,100,105,97,110), string.char(71,114,97,112,104,105,116,101), string.char(78,111,114,100), string.char(68,114,97,99,117,108,97), string.char(67,97,116,112,112,117,99,99,105,110), string.char(84,111,107,121,111,32,78,105,103,104,116)}, Default = string.char(68,83,69,84,69), Callback = function(v)
	if v == string.char(68,83,69,84,69) then
		Win:SetTheme({
			Name = string.char(68,83,69,84,69),
			Bg = Color3.fromRGB(16, 16, 16),
			Panel = Color3.fromRGB(16, 16, 16),
			Card = Color3.fromRGB(20, 20, 20),
			Item = Color3.fromRGB(22, 22, 22),
			ItemHover = Color3.fromRGB(30, 30, 30),
			Stroke = Color3.fromRGB(40, 40, 40),
			StrokeSoft = Color3.fromRGB(32, 32, 32),
			Text = Color3.fromRGB(235, 235, 235),
			Dim = Color3.fromRGB(150, 150, 150),
			Muted = Color3.fromRGB(110, 110, 110),
			Accent = Color3.fromRGB(255, 132, 92),
			AccentSoft = Color3.fromRGB(60, 34, 28),
			On = Color3.fromRGB(255, 255, 255),
			Badge = Color3.fromRGB(28, 28, 28),
			BadgeText = Color3.fromRGB(200, 200, 200),
			Scroll = Color3.fromRGB(60, 60, 60),
			Shadow = Color3.fromRGB(0, 0, 0),
			Notification = Color3.fromRGB(20, 20, 20),
		})
		pcall(function() Win.Main.BackgroundColor3 = Color3.fromRGB(16, 16, 16) end)
	else
		pcall(function() Win:SetTheme(v) end)
	end
end })
CfgTab:AddDropdown({ Title = string.char(70,111,110,116,101), Flag = string.char(85,73,70,111,110,116), Options = {string.char(71,111,116,104,97,109), string.char(71,111,116,104,97,109,77,101,100,105,117,109), string.char(71,111,116,104,97,109,66,111,108,100), string.char(65,114,105,97,108), string.char(67,111,100,101)}, Default = string.char(71,111,116,104,97,109), Callback = function(v)
	pcall(function() Win:SetFont(v) end)
end })
CfgTab:AddSlider({ Title = string.char(79,112,97,99,105,100,97,100,101,32,100,111,32,102,117,110,100,111), Flag = string.char(85,73,66,103,79,112,97,99,105,116,121), Min = 0, Max = 100, Step = 1, Default = 100, Callback = function(v)
	pcall(function() Win:SetBgOpacity(v) end)
end })
CfgTab:AddSlider({ Title = string.char(69,115,99,97,108,97,32,100,97,32,85,73), Flag = string.char(85,73,83,99,97,108,101), Min = 70, Max = 130, Step = 1, Default = 100, Callback = function(v)
	pcall(function() Win:SetScale(v) end)
end })
CfgTab:AddSlider({ Title = string.char(82,97,105,111,32,100,111,115,32,99,97,110,116,111,115), Flag = string.char(85,73,82,97,100,105,117,115), Min = 0, Max = 24, Step = 1, Default = 12, Callback = function(v)
	pcall(function() Win:SetRadius(v) end)
end })
CfgTab:AddToggle({ Title = string.char(66,111,114,100,97,115), Flag = string.char(85,73,66,111,114,100,101,114,115), Default = true, Callback = function(v)
	pcall(function() Win:SetBorders(v) end)
end })

CfgTab:AddSection(string.char(72,117,98))
CfgTab:AddParagraph({ Title = string.char(68,83,69,84,69,32,72,85,66), Content = string.char(82,105,103,104,116,83,104,105,102,116,32,97,98,114,101,47,102,101,99,104,97,46,32,66,111,116,195,163,111,32,102,108,117,116,117,97,110,116,101,32,110,111,32,116,111,112,111,32,40,105,109,97,103,101,109,41,46,32,68,101,108,101,116,101,32,100,101,115,99,97,114,114,101,103,97,46) })
CfgTab:AddButton({ Title = string.char(70,101,99,104,97,114,32,47,32,97,98,114,105,114,32,109,101,110,117), Callback = function() Win:Toggle() end })
CfgTab:AddButton({ Title = string.char(82,101,115,101,116,97,114,32,99,111,110,102,105,103,117,114,97,195,167,195,181,101,115), Callback = function()
	pcall(function() Win:ResetConfig() end)
	S.aim = false; S.aimOn = false; S.mode = string.char(72,111,108,100); S.targetMode = string.char(77,105,114,97,32,40,70,79,86,41); S.fovMode = string.char(67,101,110,116,114,111)
	S.fov = 135; S.smooth = 0.16; S.team = true; S.showFov = true; S.aimKey = string.char(77,66,50)
	S.esp = true; S.names = true; S.dist = true; S.hp = true; S.maxDist = 1800
	S.espColor = Color3.fromRGB(255, 255, 255)
	Win:Notify({ Title = string.char(68,83,69,84,69,32,72,85,66), Content = string.char(67,111,110,102,105,103,117,114,97,195,167,195,181,101,115,32,114,101,115,101,116,97,100,97,115,46), Duration = 2 })
end })
CfgTab:AddButton({ Title = string.char(68,101,115,99,97,114,114,101,103,97,114,32,104,117,98), Callback = function()
	if S.unloaded then return end
	S.unloaded = true
	for _, c in ipairs(S.conns) do pcall(function() c:Disconnect() end) end
	S.conns = {}
	for _, pack in pairs(S.espObj) do
		if type(pack) == string.char(116,97,98,108,101) then
			if pack.box then pcall(function() pack.box:Remove() end) end
			if pack.name then pcall(function() pack.name:Remove() end) end
			if pack.info then pcall(function() pack.info:Remove() end) end
		elseif pack and pack.Remove then
			pcall(function() pack:Remove() end)
		end
	end
	S.espObj = {}
	pcall(function() fovCircle:Remove() end)
	pcall(function() Win:Destroy() end)
end })

local fovCircle = Drawing.new(string.char(67,105,114,99,108,101))
fovCircle.Thickness = 1.5
fovCircle.NumSides = 64
fovCircle.Filled = false
fovCircle.Color = Color3.fromRGB(255, 255, 255)
fovCircle.Visible = false

local function newLine()
	local l = Drawing.new(string.char(76,105,110,101))
	l.Thickness = 1
	l.Visible = false
	l.Transparency = 1
	l.Color = Color3.fromRGB(255,255,255)
	return l
end

local function newText(size)
	local t = Drawing.new(string.char(84,101,120,116))
	t.Size = size
	t.Center = true
	t.Outline = true
	t.Font = 2
	t.Visible = false
	t.Color = Color3.fromRGB(255,255,255)
	return t
end

local function getEspObj(plr)
	if S.espObj[plr] then return S.espObj[plr] end
	local pack = {
		name = newText(13),
		info = newText(12),
		box3d = {},
		skeleton = {},
	}
	for i = 1, 12 do pack.box3d[i] = newLine() end
	for i = 1, 16 do pack.skeleton[i] = newLine() end
	S.espObj[plr] = pack
	return pack
end

local function hidePack(pack)
	if not pack then return end
	if pack.name then pack.name.Visible = false end
	if pack.info then pack.info.Visible = false end
	if pack.box3d then for _, l in ipairs(pack.box3d) do l.Visible = false end end
	if pack.skeleton then for _, l in ipairs(pack.skeleton) do l.Visible = false end end
end

local function removeEsp(plr)
	local pack = S.espObj[plr]
	if not pack then return end
	pcall(function() if pack.name then pack.name:Remove() end end)
	pcall(function() if pack.info then pack.info:Remove() end end)
	if pack.box3d then for _, l in ipairs(pack.box3d) do pcall(function() l:Remove() end) end end
	if pack.skeleton then for _, l in ipairs(pack.skeleton) do pcall(function() l:Remove() end) end end
	S.espObj[plr] = nil
end

local function w2s(v3)
	local v, on = workspace.CurrentCamera:WorldToViewportPoint(v3)
	return Vector2.new(v.X, v.Y), on and v.Z > 0
end

local function drawLine(line, a, b, color)
	local pa, ona = w2s(a)
	local pb, onb = w2s(b)
	if ona and onb then
		line.From = pa
		line.To = pb
		line.Color = color
		line.Visible = true
	else
		line.Visible = false
	end
end

local function drawBox3D(pack, cf, size, color)
	
	local sx, sy, sz = size.X/2, size.Y/2, size.Z/2
	local corners = {
		(cf * CFrame.new(-sx,  sy, -sz)).Position, 
		(cf * CFrame.new( sx,  sy, -sz)).Position, 
		(cf * CFrame.new( sx,  sy,  sz)).Position, 
		(cf * CFrame.new(-sx,  sy,  sz)).Position, 
		(cf * CFrame.new(-sx, -sy, -sz)).Position, 
		(cf * CFrame.new( sx, -sy, -sz)).Position, 
		(cf * CFrame.new( sx, -sy,  sz)).Position, 
		(cf * CFrame.new(-sx, -sy,  sz)).Position, 
	}
	local edges = {
		{1,2},{2,3},{3,4},{4,1}, 
		{5,6},{6,7},{7,8},{8,5}, 
		{1,5},{2,6},{3,7},{4,8}, 
	}
	for i, e in ipairs(edges) do
		local line = pack.box3d[i]
		if line then drawLine(line, corners[e[1]], corners[e[2]], color) end
	end
end

local function getBone(char, name)
	local p = char:FindFirstChild(name)
	if p and p:IsA(string.char(66,97,115,101,80,97,114,116)) then return p end
	return nil
end

local function drawSkeleton(pack, char, color)
	local lines = pack.skeleton
	for _, l in ipairs(lines) do l.Visible = false end

	local function bone(name) return getBone(char, name) end
	local function P(part) return part and part.Position or nil end

	local conns = {}
	
	local head = bone(string.char(72,101,97,100))
	local upperTorso = bone(string.char(85,112,112,101,114,84,111,114,115,111))
	local lowerTorso = bone(string.char(76,111,119,101,114,84,111,114,115,111))
	if upperTorso and lowerTorso then
		local function add(a,b) if a and b then table.insert(conns,{P(a),P(b)}) end end
		add(head, upperTorso)
		add(upperTorso, lowerTorso)
		add(upperTorso, bone(string.char(76,101,102,116,85,112,112,101,114,65,114,109))); add(bone(string.char(76,101,102,116,85,112,112,101,114,65,114,109)), bone(string.char(76,101,102,116,76,111,119,101,114,65,114,109))); add(bone(string.char(76,101,102,116,76,111,119,101,114,65,114,109)), bone(string.char(76,101,102,116,72,97,110,100)))
		add(upperTorso, bone(string.char(82,105,103,104,116,85,112,112,101,114,65,114,109))); add(bone(string.char(82,105,103,104,116,85,112,112,101,114,65,114,109)), bone(string.char(82,105,103,104,116,76,111,119,101,114,65,114,109))); add(bone(string.char(82,105,103,104,116,76,111,119,101,114,65,114,109)), bone(string.char(82,105,103,104,116,72,97,110,100)))
		add(lowerTorso, bone(string.char(76,101,102,116,85,112,112,101,114,76,101,103))); add(bone(string.char(76,101,102,116,85,112,112,101,114,76,101,103)), bone(string.char(76,101,102,116,76,111,119,101,114,76,101,103))); add(bone(string.char(76,101,102,116,76,111,119,101,114,76,101,103)), bone(string.char(76,101,102,116,70,111,111,116)))
		add(lowerTorso, bone(string.char(82,105,103,104,116,85,112,112,101,114,76,101,103))); add(bone(string.char(82,105,103,104,116,85,112,112,101,114,76,101,103)), bone(string.char(82,105,103,104,116,76,111,119,101,114,76,101,103))); add(bone(string.char(82,105,103,104,116,76,111,119,101,114,76,101,103)), bone(string.char(82,105,103,104,116,70,111,111,116)))
	else
		
		local torso = bone(string.char(84,111,114,115,111))
		local function add(a,b) if a and b then table.insert(conns,{P(a),P(b)}) end end
		add(head, torso)
		add(torso, bone(string.char(76,101,102,116,32,65,114,109)))
		add(torso, bone(string.char(82,105,103,104,116,32,65,114,109)))
		add(torso, bone(string.char(76,101,102,116,32,76,101,103)))
		add(torso, bone(string.char(82,105,103,104,116,32,76,101,103)))
	end

	for i, line in ipairs(lines) do
		local c = conns[i]
		if c and c[1] and c[2] then
			drawLine(line, c[1], c[2], color)
		else
			line.Visible = false
		end
	end
end

table.insert(S.conns, UIS.InputBegan:Connect(function(input, gp)
	if S.unloaded then return end
	if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.Delete then
		S.unloaded = true
		for _, c in ipairs(S.conns) do pcall(function() c:Disconnect() end) end
		for _, pack in pairs(S.espObj) do
			if type(pack) == string.char(116,97,98,108,101) then
				if pack.name then pcall(function() pack.name:Remove() end) end
				if pack.info then pcall(function() pack.info:Remove() end) end
				if pack.box3d then for _, l in ipairs(pack.box3d) do pcall(function() l:Remove() end) end end
				if pack.skeleton then for _, l in ipairs(pack.skeleton) do pcall(function() l:Remove() end) end end
				if pack.box then for _, l in ipairs(pack.box) do pcall(function() l:Remove() end) end end
			elseif pack and pack.Remove then
				pcall(function() pack:Remove() end)
			end
		end
		pcall(function() fovCircle:Remove() end)
		pcall(function() Win:Destroy() end)
		return
	end
	if keyMatches(input, S.aimKey) then
		if S.mode == string.char(84,111,103,103,108,101) then S.aimOn = not S.aimOn else S.aimOn = true end
	end
end))

table.insert(S.conns, UIS.InputEnded:Connect(function(input)
	if S.unloaded then return end
	if keyMatches(input, S.aimKey) and S.mode ~= string.char(84,111,103,103,108,101) then
		S.aimOn = false
	end
end))

table.insert(S.conns, RS.RenderStepped:Connect(function()
	if S.unloaded then return end
	local origin = fovOrigin()
	fovCircle.Position = origin
	fovCircle.Radius = S.fov
	fovCircle.Color = S.espColor
	fovCircle.Visible = S.showFov and S.aim

	if S.aim and (S.mode == string.char(65,108,119,97,121,115) or S.aimOn) then
		local target = getTarget()
		if target then
			local part = getPart(target)
			if part then
				local sp, on = worldToScreen(part.Position)
				if on then
					local mousePos = UIS:GetMouseLocation()
					local dx = (sp.X - mousePos.X) * math.clamp(S.smooth, 0, 1)
					local dy = (sp.Y - mousePos.Y) * math.clamp(S.smooth, 0, 1)
					if mousemoverel then mousemoverel(dx, dy) end
				end
			end
		end
	end

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LP then
			local pack = getEspObj(plr)
			if S.esp and validTarget(plr) then
				local char = plr.Character
				local hum = char and char:FindFirstChildOfClass(string.char(72,117,109,97,110,111,105,100))
				local root = char and (char:FindFirstChild(string.char(72,117,109,97,110,111,105,100,82,111,111,116,80,97,114,116)) or char:FindFirstChild(string.char(85,112,112,101,114,84,111,114,115,111)) or char:FindFirstChild(string.char(84,111,114,115,111)))
				local head = char and char:FindFirstChild(string.char(72,101,97,100))
				if root and hum and hum.Health > 0 then
					local myRoot = LP.Character and LP.Character:FindFirstChild(string.char(72,117,109,97,110,111,105,100,82,111,111,116,80,97,114,116))
					local distVal = myRoot and (myRoot.Position - root.Position).Magnitude or 0
					local headPos = (head and head.Position + Vector3.new(0, 5, 0)) or (root.Position + Vector3.new(0, 3, 0))
					local legPos = root.Position - Vector3.new(0, 3.5, 0)
					local top, topOn = worldToScreen(headPos)
					local bot, botOn = worldToScreen(legPos)
					local rootSp, rootOn = worldToScreen(root.Position)
					local onScreen = topOn or botOn or rootOn
					if onScreen and distVal <= S.maxDist then
						local h = math.abs(bot.Y - top.Y)
						if h < 8 then h = 8 end
						local y = top.Y
						local color = S.espColor

						
						if S.box3d ~= false then
							local cf = root.CFrame
							
							local isR15 = char:FindFirstChild(string.char(85,112,112,101,114,84,111,114,115,111)) ~= nil
							local size = isR15 and Vector3.new(4, 6.2, 2.2) or Vector3.new(3.2, 6.0, 2.0)
							
							local center = cf.Position + Vector3.new(0, isR15 and 0.2 or 0, 0)
							drawBox3D(pack, CFrame.new(center) * (cf - cf.Position), size, color)
						else
							if pack.box3d then for _, l in ipairs(pack.box3d) do l.Visible = false end end
						end

						
						if S.skeleton then
							drawSkeleton(pack, char, color)
						else
							if pack.skeleton then for _, l in ipairs(pack.skeleton) do l.Visible = false end end
						end

						
						if S.names then
							pack.name.Text = plr.DisplayName or plr.Name
							pack.name.Position = Vector2.new(rootSp.X, y - 16)
							pack.name.Color = color
							pack.name.Visible = true
						else
							pack.name.Visible = false
						end

						local infoParts = {}
						if S.dist then table.insert(infoParts, string.format(string.char(37,100,109), math.floor(distVal))) end
						if S.hp then table.insert(infoParts, string.format(string.char(72,80,32,37,100), math.floor(hum.Health))) end
						if #infoParts > 0 then
							pack.info.Text = table.concat(infoParts, string.char(32,32,124,32,32))
							pack.info.Position = Vector2.new(rootSp.X, math.max(bot.Y, y + h) + 2)
							pack.info.Color = Color3.fromRGB(220, 220, 220)
							pack.info.Visible = true
						else
							pack.info.Visible = false
						end
					else
						hidePack(pack)
					end
				else
					hidePack(pack)
				end
			else
				hidePack(pack)
			end
		end
	end
end))

table.insert(S.conns, Players.PlayerRemoving:Connect(function(plr)
	removeEsp(plr)
	S.ignore[plr.Name] = nil
	refreshIgnoreList()
end))

refreshIgnoreList()
Win:Notify({ Title = string.char(68,83,69,84,69,32,72,85,66), Content = string.char(67,97,114,114,101,103,97,100,111,46,32,82,105,103,104,116,83,104,105,102,116,32,97,98,114,101,47,102,101,99,104,97,46), Icon = string.char(99,104,101,99,107), Duration = 3 })
