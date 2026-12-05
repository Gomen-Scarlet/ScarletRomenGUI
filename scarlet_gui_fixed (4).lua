--[[
  Scarlet GUI  V6.4.12  -  Roblox (Luau)
  Dùng như LocalScript (StarterPlayerScripts / StarterGui) hoặc chạy bằng executor.
  - Bấm logo (hoặc RightShift) để mở/đóng, kéo logo / thanh tiêu đề để di chuyển.
  - Viết logic cho skill tại hàm onSkillToggle bên dưới.
  - Logo: dán asset id vào LOGO_IMAGE (Roblox không đọc được ảnh base64).
  - Tự động lưu chỉ hoạt động khi môi trường có writefile/readfile (executor).
  - Mỗi skill có ô script Lua riêng (Setting > Chỉnh sửa > Script). Bật skill = chạy script, tắt = dừng.
  - Script cần loadstring (executor) hoặc SCRIPT_COMPILER (Fiu/Rerubi) khi chạy trong game thật.
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")

------------------------------------------------------------------ CẤU HÌNH
local LOGO_IMAGE = ""                       -- vd: "rbxassetid://123456789"
local SAVE_FILE = "scarlet_gui_v1.json"
local TOGGLE_KEY = Enum.KeyCode.RightShift
local MAX_CODE = 8000                       -- số byte tối đa cho script của mỗi skill
-- Trình biên dịch Lua. nil = dùng loadstring (executor / LoadStringEnabled).
-- Trong game thật, thay bằng hàm của Fiu/Rerubi: function(code, chunk, env) ... return fn end
local SCRIPT_COMPILER = nil
local FONT, FONT_B = Enum.Font.SourceSans, Enum.Font.SourceSansSemibold

-- Được gọi mỗi khi bật/tắt một skill
local function onSkillToggle(itemName, skillName, on)
	-- TODO: viết logic skill ở đây
	-- print(itemName, skillName, on)
end

------------------------------------------------------------------ DỮ LIỆU
local DEF = { autosave = false, go = 1, lo = 0.8, ls = 1, gs = 1, theme = "light", scheme = "", loop = "" }

local function copy(t)
	local r = {}
	for k, v in pairs(t) do r[k] = v end
	return r
end

local function fresh()
	local list = {}
	for i = 1, 10 do
		local sk = {}
		for j = 1, 5 do sk[j] = { name = "Skill " .. j, on = false, code = "" } end
		list[i] = { name = tostring(i), skills = sk }
	end
	return list
end

local items = fresh()
local set = copy(DEF)
local lpos, gpos = nil, nil
local logoHome = true   -- true = logo ở vị trí mặc định (giữa trên cùng), tự canh lại khi đổi kích thước
-- cur: 0 = ô "Chỉnh sửa", 1..#items = các ô, #items+1 = Setting
local cur = 1
local esub, eitem, sub = "items", 1, "gen"
local escr = 1   -- skill đang chọn trong tab Script
local open = false

------------------------------------------------------------------ MÀU
local function C(r, g, b) return Color3.fromRGB(r, g, b) end
local W, K = C(255, 255, 255), C(0, 0, 0)

local THEMES = {
	light = { bg = W, ink = C(26, 18, 22), mute = C(122, 106, 112), accent = C(232, 51, 74), on = W,
		line = C(26, 18, 22), lineT = 0.88, panelC = W, panelT = 0.45, panel2C = W, panel2T = 0.2, off = C(216, 208, 211) },
	dark = { bg = C(15, 11, 13), ink = C(243, 236, 238), mute = C(164, 149, 155), accent = C(255, 69, 96), on = W,
		line = W, lineT = 0.86, panelC = W, panelT = 0.95, panel2C = W, panel2T = 0.92, off = C(59, 50, 54) },
}

local SCHEME_ORDER = { "bw", "wr", "rb", "wb" }
local SCHEMES = {
	bw = { label = "Trắng đen", sw = { W, K }, v = { bg = W, ink = K, mute = C(102, 102, 102), accent = K, on = W,
		line = K, lineT = 0.84, panelC = K, panelT = 0.97, panel2C = K, panel2T = 0.95, off = C(212, 212, 212) } },
	wr = { label = "Trắng đỏ", sw = { W, C(232, 51, 74) }, v = THEMES.light },
	rb = { label = "Đỏ đen", sw = { C(232, 51, 74), K }, v = { bg = C(232, 51, 74), ink = K, mute = C(61, 10, 18), accent = K, on = W,
		line = K, lineT = 0.72, panelC = W, panelT = 0.86, panel2C = W, panel2T = 0.78, off = C(168, 34, 50) } },
	wb = { label = "Đen trắng", sw = { K, W }, v = { bg = K, ink = W, mute = C(170, 170, 170), accent = W, on = K,
		line = W, lineT = 0.8, panelC = W, panelT = 0.94, panel2C = W, panel2T = 0.9, off = C(58, 58, 58) } },
}

local LOOP_ORDER = { "red", "black", "white", "rainbow" }
local LOOPS = {
	red = { label = "Loop red", a = C(125, 0, 22), b = C(255, 69, 96), on = W, colors = { C(125, 0, 22), C(255, 69, 96) } },
	black = { label = "Loop black", a = K, b = C(107, 96, 100), on = W, colors = { K, C(107, 96, 100) } },
	white = { label = "Loop white", a = W, b = C(169, 159, 163), on = K, colors = { W, C(169, 159, 163) } },
	rainbow = { label = "Loop rainbow", a = C(224, 32, 63), b = C(224, 32, 63), on = W,
		colors = { C(224, 32, 63), C(232, 106, 0), C(184, 138, 0), C(20, 160, 76), C(10, 111, 224), C(142, 63, 208) } },
}

-- palette hiện tại
local P = {}
local function computePalette()
	for k, v in pairs(THEMES[set.theme] or THEMES.light) do P[k] = v end
	local sc = SCHEMES[set.scheme]
	if sc then for k, v in pairs(sc.v) do P[k] = v end end
	P.knobOff = W
	local lp = LOOPS[set.loop]
	if lp then
		P.accent, P.on = lp.a, lp.on
		P.border, P.borderT = lp.a, 0.2
	else
		P.border, P.borderT = P.line, P.lineT
	end
end
computePalette()

------------------------------------------------------------------ BIND THEME
local binds = { static = {}, list = {}, skills = {} }
local scope = "static"

local function applyB(e)
	pcall(function() e.i[e.p] = P[e.k] end)
end
local function bind(inst, prop, key)
	local e = { i = inst, p = prop, k = key }
	table.insert(binds[scope], e)
	applyB(e)
	return e
end
local function rebind(e, key)
	e.k = key
	applyB(e)
end
local function bindBg(o, c, t)
	bind(o, "BackgroundColor3", c)
	bind(o, "BackgroundTransparency", t)
end
local function applyAll()
	for _, l in pairs(binds) do
		for _, e in ipairs(l) do applyB(e) end
	end
end

------------------------------------------------------------------ TIỆN ÍCH UI
local function new(class, props, parent)
	local o = Instance.new(class)
	if o:IsA("GuiObject") then o.BorderSizePixel = 0 end
	if o:IsA("TextButton") then o.AutoButtonColor = false end
	for k, v in pairs(props or {}) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function corner(p, r) new("UICorner", { CornerRadius = UDim.new(0, r) }, p) end
local function stroke(p)
	local s = new("UIStroke", { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, p)
	bind(s, "Color", "line")
	bind(s, "Transparency", "lineT")
	return s
end
local function textLabel(parent, text, key, size, font, align)
	local l = new("TextLabel", {
		BackgroundTransparency = 1, Text = text, Font = font or FONT, TextSize = size or 15,
		TextXAlignment = align or Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	}, parent)
	bind(l, "TextColor3", key)
	return l
end
local function grad(colors)
	local n, kp = #colors, {}
	for i, c in ipairs(colors) do kp[i] = ColorSequenceKeypoint.new((i - 1) / (n - 1), c) end
	return ColorSequence.new(kp)
end
local function hard(a, b)
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(0.5, a),
		ColorSequenceKeypoint.new(0.501, b), ColorSequenceKeypoint.new(1, b),
	})
end
local function put(container, obj)
	local n = (container:GetAttribute("n") or 0) + 1
	container:SetAttribute("n", n)
	obj.LayoutOrder = n
	obj.Parent = container
end
-- Dựng 1 dòng giao diện an toàn: nếu dòng đó lỗi thì hiện dòng báo lỗi, các dòng khác vẫn hiện
local function putSafe(container, build)
	local ok, obj = pcall(build)
	if not ok or typeof(obj) ~= "Instance" then
		warn("[Scarlet] Lỗi dựng giao diện: " .. tostring(obj))
		obj = textLabel(nil, "⚠ " .. tostring(obj), "accent", 14)
		obj.Size = UDim2.new(1, 0, 0, 44)
		obj.TextWrapped = true
		obj.TextTruncate = Enum.TextTruncate.None
		obj.TextYAlignment = Enum.TextYAlignment.Top
	end
	put(container, obj)
	return obj
end
local function clear(c)
	for _, ch in ipairs(c:GetChildren()) do
		if not ch:IsA("UIListLayout") and not ch:IsA("UIPadding") then ch:Destroy() end
	end
	c:SetAttribute("n", 0)
end
local function isPress(i)
	return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end

------------------------------------------------------------------ LƯU / TẢI
local canFS = type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
local function save()
	if not set.autosave or not canFS then return end
	pcall(function()
		writefile(SAVE_FILE, HttpService:JSONEncode({ items = items, set = set, lpos = (not logoHome) and lpos or nil, gpos = gpos }))
	end)
end
local function deleteSave()
	if canFS and type(delfile) == "function" then pcall(delfile, SAVE_FILE) end
end
local function load()
	if not canFS then return nil end
	local ok, d = pcall(function()
		if isfile(SAVE_FILE) then return HttpService:JSONDecode(readfile(SAVE_FILE)) end
	end)
	if ok and type(d) == "table" and type(d.set) == "table" and d.set.autosave then
		set = copy(DEF)
		for k, v in pairs(d.set) do set[k] = v end
		if type(d.items) == "table" and #d.items > 0 then
			items = {}
			for i, it in ipairs(d.items) do
				local sk = {}
				for j, k in ipairs(it.skills or {}) do
					sk[j] = { name = tostring(k.name or ""), on = k.on == true, code = tostring(k.code or ""):sub(1, MAX_CODE) }
				end
				items[i] = { name = tostring(it.name or ""), skills = sk }
			end
		end
		return d
	end
	return nil
end
local saved = load()
computePalette()

------------------------------------------------------------------ SCRIPT RUNNER
-- Chạy script Lua của người chơi trong môi trường hạn chế (phía client).
-- Đây là sandbox "mềm": KHÔNG thay thế việc kiểm tra ở server.
local BLOCKED = {
	HttpService = true, MarketplaceService = true, DataStoreService = true, MessagingService = true,
	TeleportService = true, ScriptContext = true, CoreGui = true, LogService = true, AssetService = true,
}
local running, lastErr = {}, {}

local compile   -- khai báo trước (định nghĩa bên dưới) để loadstring trong sandbox dùng được

local function makeEnv(st, skillName)
	local function guard(name)
		if BLOCKED[name] then error("Không được dùng " .. tostring(name), 3) end
	end
	local gp = setmetatable({}, {
		__index = function(_, k)
			guard(k)
			local v = game[k]
			if type(v) == "function" then return function(_, ...) return v(game, ...) end end
			return v
		end,
		__tostring = function() return "Game" end,
	})
	gp.GetService = function(_, n) guard(n) return game:GetService(n) end
	gp.service = gp.GetService
	gp.FindService = function(_, n) guard(n) return game:FindService(n) end

	local function tracked(fn)
		return function(...)
			local th = fn(...)
			table.insert(st.threads, th)
			return th
		end
	end
	local tk = {
		wait = task.wait, cancel = task.cancel,
		spawn = tracked(task.spawn), defer = tracked(task.defer),
		delay = function(t, f, ...) local th = task.delay(t, f, ...) table.insert(st.threads, th) return th end,
	}
	local tag = "[Scarlet · " .. skillName .. "]"
	local privG = {}
	local env
	env = {
		game = gp, workspace = gp:GetService("Workspace"), task = tk, wait = task.wait,
		player = Players.LocalPlayer, skillName = skillName,
		print = function(...) print(tag, ...) end,
		warn = function(...) warn(tag, ...) end,
		connect = function(sig, fn)
			local c = sig:Connect(fn)
			if st.dead then c:Disconnect() return c end
			table.insert(st.stops, function() c:Disconnect() end)
			return c
		end,
		onStop = function(fn) table.insert(st.stops, fn) end,
		-- Đổi thuộc tính và tự khôi phục giá trị cũ khi tắt skill
		setProp = function(inst, prop, value)
			local old = inst[prop]
			inst[prop] = value
			if st.dead then pcall(function() inst[prop] = old end) return end
			table.insert(st.stops, function() inst[prop] = old end)
		end,
		math = math, string = string, table = table, utf8 = utf8,
		os = { time = os.time, clock = os.clock, date = os.date },
		pairs = pairs, ipairs = ipairs, next = next, select = select, type = type, typeof = typeof,
		tostring = tostring, tonumber = tonumber, pcall = pcall, xpcall = xpcall, error = error,
		assert = assert, unpack = table.unpack, rawget = rawget, rawset = rawset, rawequal = rawequal,
		setmetatable = setmetatable, getmetatable = getmetatable,
		Vector2 = Vector2, Vector3 = Vector3, CFrame = CFrame, Color3 = Color3, UDim = UDim, UDim2 = UDim2,
		-- Instance.new: vật thể do script tạo ra sẽ tự bị xoá khi tắt skill
		Instance = {
			new = function(...)
				local o = Instance.new(...)
				if st.dead then pcall(function() o:Destroy() end) return o end
				table.insert(st.created, o)
				return o
			end,
		},
		Enum = Enum, TweenInfo = TweenInfo, Random = Random, Ray = Ray, Rect = Rect,
		NumberRange = NumberRange, NumberSequence = NumberSequence, ColorSequence = ColorSequence,
		BrickColor = BrickColor,
		tick = tick, time = time, bit32 = bit32,
		spawn = tk.spawn, delay = tk.delay,
		RaycastParams = RaycastParams, OverlapParams = OverlapParams, Region3 = Region3,
		NumberSequenceKeypoint = NumberSequenceKeypoint, ColorSequenceKeypoint = ColorSequenceKeypoint,
		DateTime = DateTime, Font = Font, PhysicalProperties = PhysicalProperties, Axes = Axes, Faces = Faces,
		_G = privG, shared = privG,
		-- getgenv/getrenv/getfenv trả về chính môi trường sandbox của skill (không phải môi trường thật)
		getgenv = function() return env end, getrenv = function() return env end, getfenv = function() return env end,
	}
	-- loadstring chạy NGAY TRONG sandbox: code nạp vào dùng chung môi trường, connect/Instance.new
	-- của nó cũng được theo dõi và tự dọn khi tắt skill. Dùng được kiểu loadstring(game:HttpGet(url))()
	env.loadstring = function(code, chunk)
		if type(code) ~= "string" then return nil, "loadstring cần một chuỗi" end
		local fn, err = compile(code, chunk or "=loadstring", env)
		if not fn then return nil, tostring(err) end
		return fn
	end
	return env
end

function compile(code, chunk, env)
	if SCRIPT_COMPILER then return SCRIPT_COMPILER(code, chunk, env) end
	if type(loadstring) ~= "function" then
		return nil, "Không có loadstring. Dùng executor hoặc đặt SCRIPT_COMPILER (Fiu/Rerubi)."
	end
	local fn, err = loadstring(code, chunk)
	if not fn then return nil, err end
	if type(setfenv) ~= "function" or not pcall(setfenv, fn, env) then
		return nil, "Không thể cô lập môi trường (setfenv), đã chặn chạy."
	end
	return fn
end

local function stopSkill(k)
	lastErr[k] = nil
	local st = running[k]
	if not st then return end
	running[k] = nil
	st.dead = true
	for _, th in ipairs(st.threads) do pcall(task.cancel, th) end
	for i = #st.stops, 1, -1 do pcall(st.stops[i]) end
	for i = #st.created, 1, -1 do
		local o = st.created[i]
		pcall(function() o:Destroy() end)
	end
	st.stops, st.threads, st.created = {}, {}, {}
end

local function startSkill(k, itemName)
	stopSkill(k)
	local code = tostring(k.code or "")
	if code:match("^%s*$") then return true end
	local st = { stops = {}, threads = {}, created = {}, dead = false }
	local chunk = "=" .. (k.name ~= "" and k.name or "skill")
	local fn, err = compile(code, chunk, makeEnv(st, k.name))
	if not fn then
		lastErr[k] = tostring(err)
		return false, err
	end
	running[k] = st
	local th = task.spawn(function()
		local ok, e = pcall(fn)
		if not ok then
			lastErr[k] = tostring(e)
			warn("[Scarlet] " .. tostring(e))
		end
	end)
	table.insert(st.threads, th)
	return true
end

------------------------------------------------------------------ SCREENGUI
local screen = new("ScreenGui", {
	Name = "ScarletGUI", ResetOnSpawn = false, IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
})

local function removeOld()
	local places = {}
	pcall(function() if gethui then table.insert(places, gethui()) end end)
	pcall(function() table.insert(places, game:GetService("CoreGui")) end)
	pcall(function() table.insert(places, Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")) end)
	for _, p in ipairs(places) do
		pcall(function()
			local o = p:FindFirstChild("ScarletGUI")
			if o then o:Destroy() end
		end)
	end
end
removeOld()
do
	local ok = pcall(function()
		if not gethui then error("no gethui") end
		screen.Parent = gethui()
	end)
	if not (ok and screen.Parent) then
		ok = pcall(function() screen.Parent = game:GetService("CoreGui") end)
	end
	if not (ok and screen.Parent) then
		screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	end
end
do
	local t = 0
	while screen.AbsoluteSize.X <= 0 and t < 60 do task.wait(0.03) t = t + 1 end
end

local allConns = {}
local function track(c) table.insert(allConns, c) return c end
screen.Destroying:Connect(function()
	for _, c in ipairs(allConns) do pcall(function() c:Disconnect() end) end
end)

-- Cửa sổ chính
local gui = new("CanvasGroup", { Name = "Main", Visible = false, GroupTransparency = 1 }, screen)
bind(gui, "BackgroundColor3", "bg")
corner(gui, 14)
do
	local s = new("UIStroke", { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, gui)
	bind(s, "Color", "border")
	bind(s, "Transparency", "borderT")
end

local bar = new("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Active = true }, gui)
do
	local t = textLabel(bar, "by Scarlet Romen V6.4.12", "mute", 14, FONT_B)
	t.Position = UDim2.fromOffset(14, 0)
	t.Size = UDim2.new(1, -28, 1, 0)
end

local body = new("Frame", { Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 1, -34), BackgroundTransparency = 1 }, gui)

local function makeScroll(pos, size)
	local s = new("ScrollingFrame", {
		Position = pos, Size = size, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 3,
	}, body)
	bindBg(s, "panelC", "panelT")
	bind(s, "ScrollBarImageColor3", "mute")
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, s)
	new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8),
		PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, s)
	return s
end
local list = makeScroll(UDim2.new(0, 0, 0, 0), UDim2.new(0.28, 0, 1, 0))
local sk = makeScroll(UDim2.new(0.28, 0, 0, 0), UDim2.new(0.72, 0, 1, 0))

-- Logo
local logo = new("ImageButton", {
	Name = "Logo", Image = LOGO_IMAGE, ScaleType = Enum.ScaleType.Crop, ZIndex = 10,
}, screen)
corner(logo, 1000)
bind(logo, "BackgroundColor3", "accent")   -- đổi theo Màu + Loop
local logoText
if LOGO_IMAGE == "" then
	logoText = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "S",
		Font = FONT_B, TextScaled = true, ZIndex = 11 }, logo)
	bind(logoText, "TextColor3", "on")
	new("UIPadding", { PaddingTop = UDim.new(0.22, 0), PaddingBottom = UDim.new(0.22, 0) }, logoText)
end

------------------------------------------------------------------ VỊ TRÍ / KÍCH THƯỚC
local function clamp(v, a, b) return math.min(math.max(v, a), math.max(a, b)) end

local function placeLogo(x, y)
	local vp, w = screen.AbsoluteSize, logo.Size.X.Offset
	x, y = clamp(x, 4, vp.X - w - 4), clamp(y, 4, vp.Y - w - 4)
	logo.Position = UDim2.fromOffset(x, y)
	lpos = { x, y }
end
local function placeGui(x, y)
	local vp, s = screen.AbsoluteSize, gui.AbsoluteSize
	x, y = clamp(x, 0, vp.X - s.X), clamp(y, 0, vp.Y - s.Y)
	gui.Position = UDim2.fromOffset(x, y)
	gpos = { x, y }
end
local function homeLogo()
	local vp, w = screen.AbsoluteSize, logo.Size.X.Offset
	placeLogo((vp.X - w) / 2, 12)
	logoHome = true
end
local function homeGui()
	local vp, s = screen.AbsoluteSize, gui.AbsoluteSize
	placeGui((vp.X - s.X) / 2, (vp.Y - s.Y) / 2)
end

local function logoLook(animate)
	local tr = 1 - (open and set.lo or set.lo * 0.75)
	local col = open and W or C(150, 150, 150)
	local goal = { ImageTransparency = tr, BackgroundTransparency = tr, ImageColor3 = col }
	if animate then
		TweenService:Create(logo, TweenInfo.new(0.3), goal):Play()
	else
		for k, v in pairs(goal) do logo[k] = v end
	end
	if logoText then logoText.TextTransparency = tr end
end

local function applyLayout()
	local vp = screen.AbsoluteSize
	local ls = math.clamp(vp.X * 0.09, 64, 96) * set.ls
	logo.Size = UDim2.fromOffset(ls, ls)
	local w = math.min(vp.X * 0.92, 960 * set.gs, vp.Y * 0.88 * 16 / 9)
	gui.Size = UDim2.fromOffset(w, w * 9 / 16)
	if logoHome then homeLogo() elseif lpos then placeLogo(lpos[1], lpos[2]) end
	if gpos then placeGui(gpos[1], gpos[2]) end
	gui.GroupTransparency = open and (1 - set.go) or 1
	logoLook(false)
end

local function draggable(handle, getPos, setPos, onTap, onDone)
	local down, moved, sx, sy, ox, oy, trackInput = false, false, 0, 0, 0, 0, nil
	handle.InputBegan:Connect(function(i)
		if isPress(i) then
			down, moved = true, false
			sx, sy = i.Position.X, i.Position.Y
			ox, oy = getPos()
			trackInput = i
		end
	end)
	track(UIS.InputChanged:Connect(function(i)
		if not down then return end
		if i.UserInputType == Enum.UserInputType.MouseMovement or i == trackInput then
			local dx, dy = i.Position.X - sx, i.Position.Y - sy
			if not moved and math.sqrt(dx * dx + dy * dy) > 5 then moved = true end
			if moved then setPos(ox + dx, oy + dy) end
		end
	end))
	track(UIS.InputEnded:Connect(function(i)
		if not down then return end
		if i == trackInput or i.UserInputType == Enum.UserInputType.MouseButton1 then
			down = false
			if moved then
				if onDone then onDone() end
			elseif onTap then
				onTap()
			end
		end
	end))
end

local function setOpen(o)
	open = o
	if o then
		gui.Visible = true
		gui.GroupTransparency = 1
	end
	TweenService:Create(gui, TweenInfo.new(0.3), { GroupTransparency = o and (1 - set.go) or 1 }):Play()
	if not o then
		task.delay(0.3, function() if not open then gui.Visible = false end end)
	end
	logoLook(true)
end

------------------------------------------------------------------ THEME
local function applyTheme()
	computePalette()
	applyAll()
end

local function tickLoop(t)
	local lp = LOOPS[set.loop]
	if not lp then return end
	local c
	if set.loop == "rainbow" then
		c = Color3.fromHSV((t / 6) % 1, 0.85, 0.85)
	else
		local a = (math.sin(t * math.pi * 2 / 2.4 - math.pi / 2) + 1) / 2
		c = lp.a:Lerp(lp.b, a)
	end
	P.accent, P.border = c, c
	for _, l in pairs(binds) do
		for _, e in ipairs(l) do
			if e.k == "accent" or e.k == "border" then applyB(e) end
		end
	end
end
track(RunService.RenderStepped:Connect(function()
	if set.loop ~= "" then tickLoop(os.clock()) end
end))

local function applyAllSettings()
	applyTheme()
	applyLayout()
end

------------------------------------------------------------------ WIDGET
local rconns = {}
local function rconn(sig, fn) table.insert(rconns, sig:Connect(fn)) end
local lastBox, settingHeading
local dots = {}
local renderList, renderSkills

local function heading(text)
	local l = textLabel(nil, text, "mute", 14, FONT_B)
	l.Size = UDim2.new(1, 0, 0, 22)
	return l
end
local function hint(text)
	local l = textLabel(nil, text, "mute", 14)
	l.Size = UDim2.new(1, 0, 0, 22)
	return l
end

local function baseRow(height, isButton)
	local row = new(isButton and "TextButton" or "Frame", { Size = UDim2.new(1, 0, 0, height) })
	if isButton then row.Text = "" end
	corner(row, 10)
	stroke(row)
	bindBg(row, "panel2C", "panel2T")
	return row
end

local function toggleRow(text, on, fn)
	local row = baseRow(36, true)
	local lb = textLabel(row, text, "ink", 16)
	lb.Position, lb.Size = UDim2.fromOffset(14, 0), UDim2.new(1, -70, 1, 0)
	local track_ = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(34, 18) }, row)
	corner(track_, 9)
	local knob = new("Frame", { Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(2, 2) }, track_)
	corner(knob, 7)
	local tb, kb = bind(track_, "BackgroundColor3", "off"), bind(knob, "BackgroundColor3", "knobOff")
	local function paint(instant)
		rebind(tb, on and "accent" or "off")
		rebind(kb, on and "on" or "knobOff")
		local pos = UDim2.fromOffset(on and 18 or 2, 2)
		if instant then knob.Position = pos
		else TweenService:Create(knob, TweenInfo.new(0.2), { Position = pos }):Play() end
	end
	paint(true)
	row.MouseButton1Click:Connect(function()
		on = not on
		paint(false)
		fn(on)
	end)
	return row
end

local function buttonRow(text, hintText, fn)
	local row = baseRow(36, true)
	local lb = textLabel(row, text, "ink", 16)
	lb.Position, lb.Size = UDim2.fromOffset(14, 0), UDim2.new(0.5, -14, 1, 0)
	if hintText then
		local h = textLabel(row, hintText, "mute", 14, FONT, Enum.TextXAlignment.Right)
		h.Position, h.Size = UDim2.new(0.5, 0, 0, 0), UDim2.new(0.5, -14, 1, 0)
	end
	row.MouseButton1Click:Connect(fn)
	return row
end

local function chipBar(opts, val, fn)
	local barF = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder }, barF)
	for i, o in ipairs(opts) do
		local selected = (o[1] == val)
		local b = new("TextButton", { Size = UDim2.new(0, 0, 0, 26), AutomaticSize = Enum.AutomaticSize.X, Text = o[2],
			Font = FONT, TextSize = 15, LayoutOrder = i }, barF)
		new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, b)
		corner(b, 13)
		if selected then
			bind(b, "BackgroundColor3", "accent")
			b.BackgroundTransparency = 0
			bind(b, "TextColor3", "on")
		else
			bind(b, "BackgroundColor3", "accent")
			b.BackgroundTransparency = 1
			bind(b, "TextColor3", "ink")
			stroke(b)
		end
		b.MouseButton1Click:Connect(function() fn(o[1]) end)
	end
	return barF
end

local function radioGroup(key, opts)
	local rows = {}
	for _, o in ipairs(opts) do
		local row = baseRow(36, true)
		local circle = new("Frame", { Position = UDim2.fromOffset(14, 10), Size = UDim2.fromOffset(16, 16), BackgroundTransparency = 1 }, row)
		corner(circle, 8)
		local cs = new("UIStroke", { Thickness = 2 }, circle)
		local sb = bind(cs, "Color", "off")
		local dot = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(8, 8) }, circle)
		corner(dot, 4)
		bind(dot, "BackgroundColor3", "accent")
		local lb = textLabel(row, o[2], "ink", 16)
		lb.Position, lb.Size = UDim2.fromOffset(40, 0), UDim2.new(1, -90, 1, 0)
		if o[3] then
			local sw = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0),
				Size = UDim2.fromOffset(34, 18), BackgroundColor3 = W }, row)
			corner(sw, 9)
			new("UIGradient", { Color = o[3] }, sw)
			stroke(sw)
		end
		local function paint(checked)
			rebind(sb, checked and "accent" or "off")
			dot.Visible = checked
		end
		paint(set[key] == o[1])
		table.insert(rows, { row = row, paint = paint, val = o[1] })
		row.MouseButton1Click:Connect(function()
			set[key] = o[1]
			for _, r in ipairs(rows) do r.paint(r.val == o[1]) end
			applyAllSettings()
			save()
		end)
		put(sk, row)
	end
end

local function sliderRow(text, key, min, max)
	local row = baseRow(56, false)
	local lb = textLabel(row, text, "ink", 16)
	lb.Position, lb.Size = UDim2.fromOffset(14, 6), UDim2.new(1, -90, 0, 20)
	local val = textLabel(row, "", "mute", 15, FONT, Enum.TextXAlignment.Right)
	val.AnchorPoint, val.Position, val.Size = Vector2.new(1, 0), UDim2.new(1, -14, 0, 6), UDim2.fromOffset(60, 20)
	local barF = new("Frame", { Position = UDim2.new(0, 14, 0, 40), Size = UDim2.new(1, -28, 0, 4) }, row)
	corner(barF, 2)
	bind(barF, "BackgroundColor3", "off")
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1) }, barF)
	corner(fill, 2)
	bind(fill, "BackgroundColor3", "accent")
	local knob = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(14, 14) }, barF)
	corner(knob, 7)
	bind(knob, "BackgroundColor3", "accent")
	local hit = new("TextButton", { Text = "", BackgroundTransparency = 1, Position = UDim2.new(0, 8, 0, 28), Size = UDim2.new(1, -16, 0, 26) }, row)

	local function show()
		local a = (set[key] - min) / (max - min)
		fill.Size = UDim2.new(a, 0, 1, 0)
		knob.Position = UDim2.new(a, 0, 0.5, 0)
		val.Text = math.floor(set[key] * 100 + 0.5) .. "%"
	end
	show()
	local dragging = false
	local function setFrom(x)
		local a = math.clamp((x - barF.AbsolutePosition.X) / math.max(1, barF.AbsoluteSize.X), 0, 1)
		local v = math.floor((min + a * (max - min)) / 0.05 + 0.5) * 0.05
		set[key] = math.clamp(v, min, max)
		show()
		applyLayout()
		save()
	end
	hit.InputBegan:Connect(function(i)
		if isPress(i) then
			dragging = true
			sk.ScrollingEnabled = false
			setFrom(i.Position.X)
		end
	end)
	rconn(UIS.InputChanged, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			setFrom(i.Position.X)
		end
	end)
	rconn(UIS.InputEnded, function(i)
		if dragging and isPress(i) then
			dragging = false
			sk.ScrollingEnabled = true
		end
	end)
	return row
end

local function textRow(val, ph, onChange, onDel, delOff)
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1 })
	local tb = new("TextBox", { Size = UDim2.new(1, -60, 1, 0), Text = val, PlaceholderText = ph, ClearTextOnFocus = false,
		Font = FONT, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left }, row)
	new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, tb)
	corner(tb, 10)
	stroke(tb)
	bindBg(tb, "panel2C", "panel2T")
	bind(tb, "TextColor3", "ink")
	bind(tb, "PlaceholderColor3", "mute")
	tb:GetPropertyChangedSignal("Text"):Connect(function()
		local t = tb.Text
		local n = utf8.len(t)
		if n and n > 24 then
			tb.Text = t:sub(1, utf8.offset(t, 25) - 1)
			return
		end
		onChange(t)
	end)
	lastBox = tb

	local del = new("TextButton", { Position = UDim2.new(1, -52, 0, 5), Size = UDim2.fromOffset(52, 26), Text = "×",
		Font = FONT_B, TextSize = 17, BackgroundTransparency = 1 }, row)
	corner(del, 13)
	stroke(del)
	local bgE = bind(del, "BackgroundColor3", "ink")
	local fgE = bind(del, "TextColor3", "ink")
	if delOff then del.TextTransparency = 0.65 end
	local armed = false
	del.MouseButton1Click:Connect(function()
		if delOff then return end
		if armed then onDel() return end
		armed = true
		del.Text = "Xoá?"
		del.BackgroundTransparency = 0
		rebind(fgE, "bg")
		task.delay(2.5, function()
			if armed and del.Parent then
				armed = false
				del.Text = "×"
				del.BackgroundTransparency = 1
				rebind(fgE, "ink")
			end
		end)
	end)
	return row
end

local function updateDot(i)
	local d, it = dots[i], items[i]
	if not (d and it) then return end
	local has = false
	for _, k in ipairs(it.skills) do if k.on then has = true break end end
	d.BackgroundTransparency = has and 0 or 1
end

local function scrollBottom()
	task.defer(function()
		sk.CanvasPosition = Vector2.new(0, math.max(0, sk.AbsoluteCanvasSize.Y - sk.AbsoluteSize.Y))
	end)
end

------------------------------------------------------------------ PANEL
local function listButton(text, selected, onClick, hasDot)
	local b = new("TextButton", { Size = UDim2.new(1, 0, 0, 36), Text = "" })
	corner(b, 10)
	bind(b, "BackgroundColor3", "accent")
	b.BackgroundTransparency = selected and 0 or 1
	local lb = textLabel(b, text, selected and "on" or "ink", 16)
	lb.Position, lb.Size = UDim2.fromOffset(14, 0), UDim2.new(1, -34, 1, 0)
	local dot = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(7, 7) }, b)
	corner(dot, 4)
	bind(dot, "BackgroundColor3", selected and "on" or "accent")
	dot.BackgroundTransparency = hasDot and 0 or 1
	if not selected then
		b.MouseEnter:Connect(function() b.BackgroundTransparency = 0.9 end)
		b.MouseLeave:Connect(function() b.BackgroundTransparency = 1 end)
	end
	b.MouseButton1Click:Connect(onClick)
	return b, dot
end

function renderList()
	local prev = scope
	scope = "list"
	binds.list = {}
	clear(list)
	dots = {}
	local function go(i) cur = i renderList() renderSkills() end
	put(list, (listButton("Chỉnh sửa", cur == 0, function() go(0) end, false)))
	for i, it in ipairs(items) do
		local has = false
		for _, k in ipairs(it.skills) do if k.on then has = true break end end
		local b, dot = listButton(it.name ~= "" and it.name or tostring(i), cur == i, function() go(i) end, has)
		dots[i] = dot
		put(list, b)
	end
	put(list, (listButton("Setting", cur == #items + 1, function() go(#items + 1) end, false)))
	scope = prev
end

local function addRow(text, fn)
	local row = baseRow(36, true)
	local lb = textLabel(row, text, "ink", 16)
	lb.Position, lb.Size = UDim2.fromOffset(14, 0), UDim2.new(1, -28, 1, 0)
	row.MouseButton1Click:Connect(fn)
	return row
end

local function scriptEditor()
	local opts = {}
	for i, it in ipairs(items) do opts[i] = { i, it.name ~= "" and it.name or tostring(i) } end
	put(sk, chipBar(opts, eitem, function(v) eitem = v escr = 1 renderSkills() end))
	local it = items[eitem]
	if #it.skills == 0 then put(sk, hint("Ô này chưa có skill.")) return end
	if escr > #it.skills then escr = #it.skills end
	if escr < 1 then escr = 1 end
	local sopts = {}
	for j, k in ipairs(it.skills) do sopts[j] = { j, k.name ~= "" and k.name or ("Skill " .. j) } end
	put(sk, chipBar(sopts, escr, function(v) escr = v renderSkills() end))
	local k = it.skills[escr]

	local box = new("TextBox", {
		Size = UDim2.new(1, 0, 0, 220), Text = tostring(k.code or ""), PlaceholderText = "-- Viết Lua ở đây",
		ClearTextOnFocus = false, MultiLine = true, TextWrapped = true, Font = Enum.Font.Code, TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
	})
	new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10),
		PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, box)
	corner(box, 10)
	stroke(box)
	bindBg(box, "panel2C", "panel2T")
	bind(box, "TextColor3", "ink")
	bind(box, "PlaceholderColor3", "mute")
	put(sk, box)

	local status = hint("")
	status.Size = UDim2.new(1, 0, 0, 40)
	status.TextWrapped = true
	status.TextYAlignment = Enum.TextYAlignment.Top
	local function stat(t) status.Text = t end
	stat(#box.Text .. "/" .. MAX_CODE .. " ký tự")
	put(sk, status)

	box:GetPropertyChangedSignal("Text"):Connect(function()
		local t = box.Text
		if #t > MAX_CODE then
			t = t:sub(1, MAX_CODE)
			while #t > 0 and not utf8.len(t) do t = t:sub(1, #t - 1) end
			box.Text = t
			return
		end
		k.code = t
		stat("Đã nhận " .. #t .. "/" .. MAX_CODE .. " ký tự · bấm Lưu để kiểm tra")
	end)
	box.FocusLost:Connect(function()
		k.code = box.Text
		save()
	end)

	local function commit()
		k.code = box.Text
		save()
	end
	local function fail(err)
		k.on = false
		updateDot(eitem)
		save()
		stat("Lỗi: " .. tostring(err))
	end

	local function check()
		local c = box.Text
		if c:match("^%s*$") then return true end
		local fn, err = compile(c, "=check", {})
		if fn then return true end
		return false, err
	end
	put(sk, buttonRow("Lưu", "Lưu script", function()
		commit()
		local ok, err = check()
		if not ok then
			if k.on then
				fail(err)
			else
				stat("Đã lưu script nhưng chưa chạy được: " .. tostring(err))
			end
			return
		end
		if k.on then
			local ok2, err2 = startSkill(k, it.name)
			if ok2 then stat("Đã lưu · đã chạy lại ✓") else fail(err2) end
		elseif set.autosave and canFS then
			stat("Đã lưu, cú pháp OK ✓")
		else
			stat("Đã lưu, cú pháp OK ✓ (chỉ trong phiên này, bật Tự động lưu để ghi file)")
		end
	end))
	put(sk, buttonRow("Chạy thử", "Lưu và bật skill", function()
		commit()
		k.on = true
		local ok, err = startSkill(k, it.name)
		if ok then
			updateDot(eitem)
			save()
			onSkillToggle(it.name, k.name, true)
			stat("Đang chạy ✓")
		else
			fail(err)
		end
	end))
	put(sk, buttonRow("Dừng", "Tắt skill", function()
		stopSkill(k)
		k.on = false
		updateDot(eitem)
		save()
		onSkillToggle(it.name, k.name, false)
		stat("Đã dừng")
	end))
	local help = hint("Có sẵn: connect(sig, fn), setProp(obj, tên, giá trị), onStop(fn), task.*, player. Instance.new, connect và setProp tự dọn khi tắt skill.")
	help.Size = UDim2.new(1, 0, 0, 60)
	help.TextWrapped = true
	help.TextTruncate = Enum.TextTruncate.None
	help.TextYAlignment = Enum.TextYAlignment.Top
	put(sk, help)
end

local function renderEditor()
	if eitem > #items then eitem = #items end
	if eitem < 1 then eitem = 1 end
	put(sk, chipBar({ { "items", "Mục" }, { "skills", "Skill" }, { "script", "Script" } }, esub, function(k) esub = k renderSkills() end))

	if esub == "items" then
		-- Nút thêm ô đặt ở TRÊN: luôn thấy, không bị đẩy xuống cuối danh sách dài
		putSafe(sk, function()
			return addRow("+ Thêm ô", function()
				table.insert(items, { name = tostring(#items + 1), skills = {} })
				eitem = #items
				renderList() renderSkills() save()
				if lastBox then lastBox:CaptureFocus() end
				scrollBottom()
			end)
		end)
		for i, it in ipairs(items) do
			putSafe(sk, function()
				return textRow(it.name, "Tên ô " .. i,
					function(v) it.name = v renderList() save() end,
					function()
						for _, sk_ in ipairs(items[i].skills) do stopSkill(sk_) end
						table.remove(items, i)
						if eitem > #items then eitem = #items end
						if cur > #items + 1 then cur = #items + 1 end
						renderList() renderSkills() save()
					end,
					#items < 2)
			end)
		end
		return
	end

	if esub == "script" then scriptEditor() return end

	local opts = {}
	for i, it in ipairs(items) do opts[i] = { i, it.name ~= "" and it.name or tostring(i) } end
	put(sk, chipBar(opts, eitem, function(k) eitem = k renderSkills() end))
	local it = items[eitem]
	-- Nút thêm skill đặt ở TRÊN
	putSafe(sk, function()
		return addRow("+ Thêm skill", function()
			table.insert(it.skills, { name = "Skill " .. (#it.skills + 1), on = false, code = "" })
			renderList() renderSkills() save()
			if lastBox then lastBox:CaptureFocus() end
			scrollBottom()
		end)
	end)
	for j, k in ipairs(it.skills) do
		putSafe(sk, function()
			return textRow(k.name, "Tên skill " .. j,
				function(v) k.name = v save() end,
				function()
					stopSkill(k)
					table.remove(it.skills, j)
					renderList() renderSkills() save()
				end)
		end)
	end
	if #it.skills == 0 then put(sk, hint("Ô này chưa có skill.")) end
end

local function resetAll()
	for k_ in pairs(running) do stopSkill(k_) end
	items, set = fresh(), copy(DEF)
	deleteSave()
	for k_ in pairs(running) do stopSkill(k_) end
	esub, eitem, sub, escr = "items", 1, "gen", 1
	cur = #items + 1
	applyAllSettings()
	homeLogo()
	homeGui()
	renderList()
	renderSkills()
	if settingHeading then settingHeading.Text = "Setting · đã reset" end
end

local function renderSetting()
	settingHeading = heading("Setting")
	put(sk, settingHeading)
	put(sk, chipBar({ { "gen", "Chung" }, { "ui", "Giao diện" }, { "color", "Màu" }, { "loop", "Loop" } }, sub,
		function(k) sub = k renderSkills() end))

	if sub == "ui" then
		radioGroup("theme", {
			{ "light", "Sáng (Light)", grad({ W, C(243, 236, 238) }) },
			{ "dark", "Tối (Dark)", grad({ C(15, 11, 13), C(59, 50, 54) }) },
		})
	elseif sub == "color" then
		local opts = { { "", "Mặc định (theo Sáng/Tối)" } }
		for _, k in ipairs(SCHEME_ORDER) do
			local o = SCHEMES[k]
			table.insert(opts, { k, o.label, hard(o.sw[1], o.sw[2]) })
		end
		radioGroup("scheme", opts)
	elseif sub == "loop" then
		local opts = { { "", "Tắt" } }
		for _, k in ipairs(LOOP_ORDER) do
			table.insert(opts, { k, LOOPS[k].label, grad(LOOPS[k].colors) })
		end
		radioGroup("loop", opts)
	else
		putSafe(sk, function()
			return toggleRow("Tự động lưu", set.autosave, function(v)
				set.autosave = v
				if v then save() else deleteSave() end
			end)
		end)
		putSafe(sk, function() return buttonRow("Reset", "Đặt lại mặc định", resetAll) end)
		putSafe(sk, function() return sliderRow("Độ mờ GUI", "go", 0.3, 1) end)
		putSafe(sk, function() return sliderRow("Độ mờ logo", "lo", 0.2, 1) end)
		putSafe(sk, function() return sliderRow("Độ to logo", "ls", 0.6, 1.8) end)
		putSafe(sk, function() return sliderRow("Độ to GUI", "gs", 0.5, 1.2) end)
	end
end

local function buildSkills()
	if cur == 0 then
		put(sk, heading("Chế độ chỉnh sửa"))
		renderEditor()
	elseif cur == #items + 1 then
		renderSetting()
	else
		local ci = cur
		local it = items[ci]
		put(sk, heading(it.name ~= "" and it.name or ("Mục " .. ci)))
		if #it.skills == 0 then put(sk, hint("Chưa có skill nào. Vào Chỉnh sửa > Skill để thêm.")) end
		for _, k in ipairs(it.skills) do
			putSafe(sk, function()
				return toggleRow(k.name ~= "" and k.name or "(chưa đặt tên)", k.on, function(v)
					k.on = v
					updateDot(ci)
					save()
					onSkillToggle(it.name, k.name, v)
					if v then
						local ok = startSkill(k, it.name)
						if not ok then
							k.on = false
							updateDot(ci)
							save()
							task.defer(renderSkills)
						end
					else
						stopSkill(k)
					end
				end)
			end)
			if lastErr[k] then
				local e = hint("Lỗi: " .. lastErr[k])
				e.Size = UDim2.new(1, 0, 0, 44)
				e.TextWrapped = true
				e.TextYAlignment = Enum.TextYAlignment.Top
				put(sk, e)
			end
		end
	end
end

function renderSkills()
	for _, c in ipairs(rconns) do c:Disconnect() end
	rconns = {}
	local prev = scope
	scope = "skills"
	binds.skills = {}
	clear(sk)
	sk.ScrollingEnabled = true
	lastBox, settingHeading = nil, nil
	if cur < 0 or cur > #items + 1 then cur = 1 end
	local ok, err = pcall(buildSkills)
	if not ok then
		warn("[Scarlet] Lỗi render: " .. tostring(err))
		putSafe(sk, function() error(err, 0) end)
	end
	scope = prev
end

------------------------------------------------------------------ KHỞI TẠO
applyTheme()
applyLayout()
if saved and saved.lpos then logoHome = false placeLogo(saved.lpos[1], saved.lpos[2]) else homeLogo() end
if saved and saved.gpos then placeGui(saved.gpos[1], saved.gpos[2]) else homeGui() end
track(screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyLayout))

draggable(logo,
	function() return logo.Position.X.Offset, logo.Position.Y.Offset end,
	function(x, y) logoHome = false placeLogo(x, y) end,
	function() setOpen(not open) end,
	save)
draggable(bar,
	function() return gui.Position.X.Offset, gui.Position.Y.Offset end,
	placeGui,
	nil,
	save)

track(UIS.InputBegan:Connect(function(i, processed)
	if not processed and i.KeyCode == TOGGLE_KEY then setOpen(not open) end
end))

renderList()
renderSkills()

-- Skill đã bật từ lần lưu trước thì chạy lại script
for _, it in ipairs(items) do
	for _, k in ipairs(it.skills) do
		if k.on and not startSkill(k, it.name) then k.on = false end
	end
end
renderList()
renderSkills()
