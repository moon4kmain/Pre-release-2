local __ok, __err = xpcall(function()
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

------------------------------------------------------------
-- Контейнер
------------------------------------------------------------
local parentContainer = playerGui
do
	local ok, cg = pcall(function()
		return gethui and gethui() or CoreGui
	end)
	if ok and cg then
		local testOk = pcall(function()
			local probe = Instance.new("Folder")
			probe.Name = "__Probe"
			probe.Parent = cg
			probe:Destroy()
		end)
		if testOk then
			parentContainer = cg
		end
	end
end

if parentContainer:FindFirstChild("TTD_TradeFreezerUI_Only") then
	parentContainer.TTD_TradeFreezerUI_Only:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "TTD_TradeFreezerUI_Only"
gui.DisplayOrder = 999999
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = parentContainer

------------------------------------------------------------
-- Темы и хелперы
------------------------------------------------------------
local THEMES = {
	Violet = {accent = Color3.fromRGB(142, 84, 255), light = Color3.fromRGB(196, 148, 255), dark = Color3.fromRGB(94, 52, 190)},
	Orchid = {accent = Color3.fromRGB(200, 80, 255), light = Color3.fromRGB(235, 160, 255), dark = Color3.fromRGB(130, 40, 190)},
	Indigo = {accent = Color3.fromRGB(98, 90, 255), light = Color3.fromRGB(160, 150, 255), dark = Color3.fromRGB(60, 52, 190)},
	Magenta = {accent = Color3.fromRGB(235, 70, 200), light = Color3.fromRGB(255, 150, 230), dark = Color3.fromRGB(160, 30, 130)},
	Green = {accent = Color3.fromRGB(52, 200, 110), light = Color3.fromRGB(140, 255, 185), dark = Color3.fromRGB(22, 128, 68)},
	Yellow = {accent = Color3.fromRGB(250, 200, 40), light = Color3.fromRGB(255, 236, 130), dark = Color3.fromRGB(190, 140, 10)},
	Red = {accent = Color3.fromRGB(235, 60, 72), light = Color3.fromRGB(255, 140, 150), dark = Color3.fromRGB(160, 24, 40)},
	-- темы рамки для VIP-фонов
	Aurora = {accent = Color3.fromRGB(40, 210, 170), light = Color3.fromRGB(140, 255, 220), dark = Color3.fromRGB(20, 130, 110)},
	Sunset = {accent = Color3.fromRGB(255, 110, 90), light = Color3.fromRGB(255, 175, 150), dark = Color3.fromRGB(190, 60, 60)},
	Ocean = {accent = Color3.fromRGB(40, 150, 255), light = Color3.fromRGB(130, 200, 255), dark = Color3.fromRGB(20, 90, 190)},
	Slate = {accent = Color3.fromRGB(150, 156, 178), light = Color3.fromRGB(214, 218, 232), dark = Color3.fromRGB(90, 94, 112)},
	-- новогодняя: красная рамка/зелёные акценты, красно-зелёный фон, падающий снег
	Christmas = {
		accent = Color3.fromRGB(214, 40, 57),
		light = Color3.fromRGB(110, 230, 140),
		dark = Color3.fromRGB(22, 120, 60),
		pcolor = Color3.new(1, 1, 1),
		bg = {Color3.fromRGB(120, 20, 34), Color3.fromRGB(8, 40, 26)},
	},
}
local THEME_ORDER = {"Violet", "Orchid", "Indigo", "Magenta", "Christmas", "Green", "Yellow", "Red", "Custom", "RGB"}
local PREMIUM = {Green = true, Yellow = true, Red = true, Custom = true, RGB = true}

-- !!! Вставь сюда свою ссылку-приглашение в Discord
local DISCORD_LINK = "https://discord.gg/GaprHb2xUZ"
-- Ключ для dev menu (виден в коде скрипта любому, кто его откроет)
local DEV_KEY = "MOON4KSIGMA"
-- Сервер ключей (Cloudflare Worker): вставь сюда адрес своего воркера, без слэша в конце
local SERVER_URL = "https://floral-boat-e3ac.moon4kmain.workers.dev"
local SAVE_FILE = "untitled_hub_vip.json" -- сохранение VIP между запусками

local C = {
	bg = Color3.fromRGB(14, 10, 24),
	panel = Color3.fromRGB(28, 20, 48),
	panel2 = Color3.fromRGB(36, 26, 62),
	text = Color3.fromRGB(246, 240, 255),
	muted = Color3.fromRGB(160, 148, 192),
	off = Color3.fromRGB(78, 68, 104),
	white = Color3.new(1, 1, 1),
}

local theme = {accent = THEMES.Violet.accent, light = THEMES.Violet.light, dark = THEMES.Violet.dark, pcolor = THEMES.Violet.light}
local themed, grads, themeHooks = {}, {}, {}

local function tween(obj, t, props, style, dir)
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function kp(t, c)
	return ColorSequenceKeypoint.new(t, c)
end

local function gradFor(mode)
	if mode == "border" then
		return ColorSequence.new({kp(0, theme.light), kp(0.5, theme.accent), kp(1, theme.dark)})
	end
	return ColorSequence.new({kp(0, theme.light), kp(1, theme.dark)})
end

local function reg(inst, prop, key)
	table.insert(themed, {inst, prop, key})
	inst[prop] = theme[key]
end

local function regGrad(g, mode)
	table.insert(grads, {g, mode})
	g.Color = gradFor(mode)
end

local currentTheme = "Violet"
local rgbMode = false

local function applyColors(direct)
	for _, e in ipairs(themed) do
		if direct then
			e[1][e[2]] = theme[e[3]]
		else
			tween(e[1], 0.3, {[e[2]] = theme[e[3]]})
		end
	end
	for _, g in ipairs(grads) do
		g[1].Color = gradFor(g[2])
	end
	for _, fn in ipairs(themeHooks) do
		fn()
	end
end

local function setTheme(name)
	if name == "RGB" then
		rgbMode = true
		currentTheme = "RGB"
		return
	end
	local t = THEMES[name]
	if not t then return end
	rgbMode = false
	currentTheme = name
	theme.accent, theme.light, theme.dark = t.accent, t.light, t.dark
	theme.pcolor = t.pcolor or t.light
	applyColors(false)
end

local function new(class, props)
	local i = Instance.new(class)
	for k, v in pairs(props) do
		if k ~= "Parent" then
			i[k] = v
		end
	end
	if props.Parent then
		i.Parent = props.Parent
	end
	return i
end

local function corner(p, r)
	return new("UICorner", {CornerRadius = UDim.new(0, r), Parent = p})
end

local function label(parent, text, pos, size, textSize, color, font, align)
	return new("TextLabel", {
		BackgroundTransparency = 1,
		Text = text,
		Position = pos,
		Size = size,
		TextSize = textSize,
		TextColor3 = color,
		Font = font or Enum.Font.GothamMedium,
		TextXAlignment = align or Enum.TextXAlignment.Left,
		Parent = parent,
	})
end

local function ripple(btn)
	local rel = Vector2.new(btn.AbsoluteSize.X / 2, btn.AbsoluteSize.Y / 2)
	pcall(function()
		local m = UserInputService:GetMouseLocation()
		local r = m - btn.AbsolutePosition
		if r.X >= 0 and r.Y >= 0 and r.X <= btn.AbsoluteSize.X and r.Y <= btn.AbsoluteSize.Y then
			rel = r
		end
	end)
	local r = new("Frame", {
		BackgroundColor3 = C.white,
		BackgroundTransparency = 0.65,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, rel.X, 0, rel.Y),
		Size = UDim2.new(0, 0, 0, 0),
		ZIndex = btn.ZIndex + 1,
		Parent = btn,
	})
	corner(r, 999)
	local s = math.max(btn.AbsoluteSize.X, btn.AbsoluteSize.Y) * 2.2
	tween(r, 0.55, {Size = UDim2.new(0, s, 0, s), BackgroundTransparency = 1}).Completed:Connect(function()
		r:Destroy()
	end)
end

------------------------------------------------------------
-- Уведомления
------------------------------------------------------------
local notifHolder = new("Frame", {
	Name = "NotifHolder",
	Size = UDim2.new(0, 260, 1, -20),
	Position = UDim2.new(1, -270, 0, 10),
	BackgroundTransparency = 1,
	Parent = gui,
})
new("UIListLayout", {
	SortOrder = Enum.SortOrder.LayoutOrder,
	VerticalAlignment = Enum.VerticalAlignment.Bottom,
	Padding = UDim.new(0, 8),
	Parent = notifHolder,
})

local notifEnabled = true
local function sendNotif(titleText, descText)
	if not notifEnabled then return end
	local DURATION = 2.8
	local outer = new("Frame", {Size = UDim2.new(1, 0, 0, 58), BackgroundTransparency = 1, Parent = notifHolder})
	local card = new("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		Position = UDim2.new(1, 30, 0, 0),
		BackgroundColor3 = C.panel,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = outer,
	})
	corner(card, 12)
	local st = new("UIStroke", {Thickness = 1.3, Transparency = 0.2, Parent = card})
	st.Color = theme.accent
	local bar = new("Frame", {Size = UDim2.new(0, 3, 1, 0), BorderSizePixel = 0, BackgroundColor3 = theme.light, Parent = card})
	label(card, titleText, UDim2.new(0, 14, 0, 8), UDim2.new(1, -24, 0, 18), 13, C.text, Enum.Font.GothamBold)
	label(card, descText, UDim2.new(0, 14, 0, 27), UDim2.new(1, -24, 0, 16), 11, theme.light)
	local prog = new("Frame", {
		Size = UDim2.new(1, 0, 0, 2),
		Position = UDim2.new(0, 0, 1, -2),
		BorderSizePixel = 0,
		BackgroundColor3 = theme.accent,
		Parent = card,
	})
	tween(card, 0.35, {Position = UDim2.new(0, 0, 0, 0)}, Enum.EasingStyle.Back)
	tween(prog, DURATION, {Size = UDim2.new(0, 0, 0, 2)}, Enum.EasingStyle.Linear)
	task.delay(DURATION, function()
		if outer and outer.Parent then
			tween(card, 0.3, {Position = UDim2.new(1, 30, 0, 0)}).Completed:Connect(function()
				outer:Destroy()
			end)
		end
	end)
end

------------------------------------------------------------
-- Окно
------------------------------------------------------------
local FULL = UDim2.new(0, 470, 0, 320)
local MINI = UDim2.new(0, 260, 0, 42)

local root = new("Frame", {
	Name = "Root",
	Size = FULL,
	Position = UDim2.new(0.5, -235, 0.5, -150),
	BackgroundTransparency = 1,
	Parent = gui,
})
local rootScale = new("UIScale", {Scale = 0.8, Parent = root})

local shadow = new("ImageLabel", {
	BackgroundTransparency = 1,
	Size = UDim2.new(1, 50, 1, 50),
	Position = UDim2.new(0, -25, 0, -25),
	Image = "rbxassetid://6014261993",
	ImageTransparency = 0.45,
	ScaleType = Enum.ScaleType.Slice,
	SliceCenter = Rect.new(49, 49, 450, 450),
	Parent = root,
})
reg(shadow, "ImageColor3", "accent")

local mainFrame = new("Frame", {
	Name = "MainFrame",
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundColor3 = C.white,
	BorderSizePixel = 0,
	Active = true,
	ClipsDescendants = true,
	Parent = root,
})
corner(mainFrame, 16)
local bgGradient = new("UIGradient", {
	Color = ColorSequence.new({kp(0, Color3.fromRGB(38, 24, 68)), kp(1, Color3.fromRGB(12, 9, 22))}),
	Rotation = 70,
	Parent = mainFrame,
})

local mainStroke = new("UIStroke", {Thickness = 2, Transparency = 0, Color = C.white, Parent = mainFrame})
local borderGrad = new("UIGradient", {Parent = mainStroke})
regGrad(borderGrad, "border")

-- Фон темы (Christmas меняет фон, остальные темы возвращают стандартный)
local DEFAULT_BG = ColorSequence.new({kp(0, Color3.fromRGB(38, 24, 68)), kp(1, Color3.fromRGB(12, 9, 22))})
local lastHadBg = false
table.insert(themeHooks, function()
	local t = THEMES[currentTheme]
	if t and t.bg then
		bgGradient.Color = ColorSequence.new({kp(0, t.bg[1]), kp(1, t.bg[2])})
		lastHadBg = true
	elseif lastHadBg then
		bgGradient.Color = DEFAULT_BG
		lastHadBg = false
	end
end)

-- Фоновая картинка (VIP)
local bgImage = new("ImageLabel", {
	Name = "BgImage",
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundTransparency = 1,
	Image = "",
	ImageTransparency = 0.45,
	ScaleType = Enum.ScaleType.Crop,
	Visible = false,
	Parent = mainFrame,
})
corner(bgImage, 16)

-- Частицы (самый нижний слой)
local fx = new("Frame", {Name = "FX", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Parent = mainFrame})
local particles = {}
for i = 1, 18 do
	local size = math.random(2, 5)
	local f = new("Frame", {
		Size = UDim2.new(0, size, 0, size),
		BorderSizePixel = 0,
		BackgroundTransparency = 0.45 + math.random() * 0.4,
		Parent = fx,
	})
	corner(f, 99)
	reg(f, "BackgroundColor3", "pcolor")
	table.insert(particles, {f = f, x = math.random(), y = math.random(), s = 0.02 + math.random() * 0.05})
end

------------------------------------------------------------
-- Заголовок
------------------------------------------------------------
local titleBar = new("Frame", {Name = "TitleBar", Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1, Active = true, Parent = mainFrame})

local titleDot = new("Frame", {Size = UDim2.new(0, 9, 0, 9), Position = UDim2.new(0, 16, 0.5, -4), BorderSizePixel = 0, Parent = titleBar})
corner(titleDot, 9)
reg(titleDot, "BackgroundColor3", "light")

label(titleBar, "untitled hub", UDim2.new(0, 34, 0, 0), UDim2.new(0, 160, 1, 0), 13, C.text, Enum.Font.GothamBold)
local verLbl = label(titleBar, "ultra · purple edition", UDim2.new(0, 168, 0, 0), UDim2.new(0, 150, 1, 0), 10, C.muted)

local function topButton(text, xOffset)
	local b = new("TextButton", {
		Size = UDim2.new(0, 26, 0, 26),
		Position = UDim2.new(1, xOffset, 0.5, -13),
		BackgroundColor3 = C.panel2,
		Text = text,
		TextColor3 = C.text,
		TextSize = 15,
		Font = Enum.Font.GothamBold,
		AutoButtonColor = false,
		Parent = titleBar,
	})
	corner(b, 8)
	b.MouseEnter:Connect(function() tween(b, 0.15, {BackgroundColor3 = theme.dark}) end)
	b.MouseLeave:Connect(function() tween(b, 0.15, {BackgroundColor3 = C.panel2}) end)
	return b
end
local minBtn = topButton("–", -70)
local closeBtn = topButton("×", -38)

local divider = new("Frame", {Size = UDim2.new(1, -28, 0, 1), Position = UDim2.new(0, 14, 0, 42), BorderSizePixel = 0, BackgroundTransparency = 0.7, Parent = mainFrame})
reg(divider, "BackgroundColor3", "accent")

------------------------------------------------------------
-- Сайдбар
------------------------------------------------------------
local sidebar = new("Frame", {
	Size = UDim2.new(0, 116, 1, -58),
	Position = UDim2.new(0, 10, 0, 50),
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.25,
	BorderSizePixel = 0,
	Parent = mainFrame,
})
corner(sidebar, 12)

local pagesHolder = new("Frame", {
	Size = UDim2.new(1, -144, 1, -58),
	Position = UDim2.new(0, 134, 0, 50),
	BackgroundTransparency = 1,
	Parent = mainFrame,
})

local pages, tabs = {}, {}
local activePage

local function showPage(name)
	if activePage == name then return end
	activePage = name
	for n, p in pairs(pages) do
		if n == name then
			p.Visible = true
			p.Position = UDim2.new(0, 0, 0, 14)
			tween(p, 0.28, {Position = UDim2.new(0, 0, 0, 0)}, Enum.EasingStyle.Quint)
		else
			p.Visible = false
		end
	end
	for n, t in pairs(tabs) do
		local on = n == name
		tween(t.btn, 0.2, {BackgroundTransparency = on and 0.75 or 1, TextColor3 = on and C.text or C.muted})
		tween(t.bar, 0.2, {BackgroundTransparency = on and 0 or 1})
	end
end

local function makePage(name)
	local p = new("Frame", {Name = name, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = false, Parent = pagesHolder})
	pages[name] = p
	return p
end

local function makeTab(name, order)
	local b = new("TextButton", {
		Size = UDim2.new(1, -16, 0, 34),
		Position = UDim2.new(0, 8, 0, 10 + (order - 1) * 40),
		BackgroundTransparency = 1,
		Text = name,
		TextColor3 = C.muted,
		TextSize = 12,
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		AutoButtonColor = false,
		ClipsDescendants = true,
		Parent = sidebar,
	})
	reg(b, "BackgroundColor3", "accent")
	b.BackgroundTransparency = 1
	new("UIPadding", {PaddingLeft = UDim.new(0, 16), Parent = b})
	corner(b, 9)
	local bar = new("Frame", {Size = UDim2.new(0, 3, 0, 16), Position = UDim2.new(0, -12, 0.5, -8), BorderSizePixel = 0, BackgroundTransparency = 1, Parent = b})
	reg(bar, "BackgroundColor3", "light")
	corner(bar, 3)
	tabs[name] = {btn = b, bar = bar}
	b.MouseButton1Click:Connect(function()
		ripple(b)
		showPage(name)
	end)
end

local uptimeLbl = label(sidebar, "uptime 00:00", UDim2.new(0, 0, 1, -26), UDim2.new(1, 0, 0, 16), 10, C.muted, Enum.Font.GothamMedium, Enum.TextXAlignment.Center)
label(sidebar, "RightShift = hide", UDim2.new(0, 0, 1, -42), UDim2.new(1, 0, 0, 14), 9, C.off, Enum.Font.GothamMedium, Enum.TextXAlignment.Center)

------------------------------------------------------------
-- Компоненты
------------------------------------------------------------
local function makeButton(parent, text, pos, size, primary)
	local b = new("TextButton", {
		Size = size,
		Position = pos,
		BackgroundColor3 = C.panel2,
		BackgroundTransparency = primary and 1 or 0,
		Text = primary and "" or text,
		TextColor3 = C.white,
		TextSize = 13,
		Font = Enum.Font.GothamBold,
		AutoButtonColor = false,
		ClipsDescendants = true,
		Parent = parent,
	})
	corner(b, 11)
	local textLabel
	if primary then
		-- градиент на отдельном фоне, чтобы он не красил текст
		local bgf = new("Frame", {Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = C.white, BorderSizePixel = 0, ZIndex = 1, Parent = b})
		corner(bgf, 11)
		regGrad(new("UIGradient", {Rotation = 15, Parent = bgf}), "grad")
		textLabel = new("TextLabel", {
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1,
			Text = text,
			TextColor3 = C.white,
			TextSize = 13,
			Font = Enum.Font.GothamBold,
			ZIndex = 3,
			Parent = b,
		})
	end
	local st = new("UIStroke", {Thickness = 1.2, Transparency = 0.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = b})
	reg(st, "Color", "light")
	local sc = new("UIScale", {Parent = b})
	b.MouseEnter:Connect(function() tween(st, 0.15, {Transparency = 0}) end)
	b.MouseLeave:Connect(function() tween(st, 0.15, {Transparency = 0.5}) tween(sc, 0.12, {Scale = 1}) end)
	b.MouseButton1Down:Connect(function() tween(sc, 0.08, {Scale = 0.96}) ripple(b) end)
	b.MouseButton1Up:Connect(function() tween(sc, 0.15, {Scale = 1}, Enum.EasingStyle.Back) end)
	return b, textLabel
end

local function makeToggle(parent, y, text, default, callback)
	local row = new("Frame", {Size = UDim2.new(1, 0, 0, 40), Position = UDim2.new(0, 0, 0, y), BackgroundColor3 = C.panel, BorderSizePixel = 0, Parent = parent})
	corner(row, 11)
	label(row, text, UDim2.new(0, 14, 0, 0), UDim2.new(1, -80, 1, 0), 12, C.text, Enum.Font.GothamBold)
	local pill = new("TextButton", {
		Size = UDim2.new(0, 44, 0, 22),
		Position = UDim2.new(1, -56, 0.5, -11),
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = C.off,
		Parent = row,
	})
	corner(pill, 11)
	local knob = new("Frame", {Size = UDim2.new(0, 16, 0, 16), Position = UDim2.new(0, 3, 0.5, -8), BackgroundColor3 = C.white, BorderSizePixel = 0, Parent = pill})
	corner(knob, 8)
	local state = default
	local api = {}
	local function render()
		tween(pill, 0.22, {BackgroundColor3 = state and theme.accent or C.off})
		tween(knob, 0.22, {Position = state and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)}, Enum.EasingStyle.Back)
	end
	function api.Set(v, silent)
		state = v
		render()
		if not silent then callback(state) end
	end
	function api.Get() return state end
	pill.MouseButton1Click:Connect(function()
		state = not state
		render()
		callback(state)
	end)
	table.insert(themeHooks, render)
	render()
	return api
end

------------------------------------------------------------
-- Лог
------------------------------------------------------------
local logPage = makePage("Log")
local logScroll = new("ScrollingFrame", {
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.25,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	Parent = logPage,
})
reg(logScroll, "ScrollBarImageColor3", "accent")
corner(logScroll, 12)
new("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingTop = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), Parent = logScroll})
new("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4), Parent = logScroll})

local logCount = 0
local function addLog(text)
	logCount = logCount + 1
	local l = new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 16),
		BackgroundTransparency = 1,
		Text = "[" .. os.date("%H:%M:%S") .. "]  " .. text,
		TextColor3 = C.muted,
		TextSize = 11,
		Font = Enum.Font.Code,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTransparency = 1,
		LayoutOrder = logCount,
		Parent = logScroll,
	})
	tween(l, 0.3, {TextTransparency = 0})
	if logCount > 60 then
		local first = logScroll:FindFirstChildWhichIsA("TextLabel")
		if first then first:Destroy() end
	end
	logScroll.CanvasPosition = Vector2.new(0, 99999)
end

------------------------------------------------------------
-- Главная
------------------------------------------------------------
local mainPage = makePage("Main")

-- 3 подстраницы внутри Main
local subPages, dots = {}, {}
local currentSub = 0
for i = 1, 3 do
	subPages[i] = new("Frame", {Name = "SubPage" .. i, Size = UDim2.new(1, 0, 1, -34), BackgroundTransparency = 1, Visible = false, Parent = mainPage})
end
local sub2 = subPages[2] -- trade freezer живёт на второй странице

local pager = new("Frame", {Name = "Pager", Size = UDim2.new(1, 0, 0, 26), Position = UDim2.new(0, 0, 1, -28), BackgroundTransparency = 1, Parent = mainPage})

local function refreshDots()
	for i, d in ipairs(dots) do
		local on = i == currentSub
		tween(d, 0.2, {Size = on and UDim2.new(0, 22, 0, 8) or UDim2.new(0, 8, 0, 8), BackgroundColor3 = on and theme.light or C.off})
	end
end
table.insert(themeHooks, refreshDots)

local function showSub(i)
	i = math.clamp(i, 1, 3)
	if i == currentSub then return end
	local dir = i > currentSub and 1 or -1
	currentSub = i
	for n, f in ipairs(subPages) do
		if n == i then
			f.Visible = true
			f.Position = UDim2.new(0, 28 * dir, 0, 0)
			tween(f, 0.28, {Position = UDim2.new(0, 0, 0, 0)}, Enum.EasingStyle.Quint)
		else
			f.Visible = false
		end
	end
	refreshDots()
end

for i = 1, 3 do
	local d = new("TextButton", {
		Size = UDim2.new(0, 8, 0, 8),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, (i - 2) * 26, 0.5, 0),
		BackgroundColor3 = C.off,
		Text = "",
		AutoButtonColor = false,
		Parent = pager,
	})
	corner(d, 4)
	d.MouseButton1Click:Connect(function()
		showSub(i)
	end)
	dots[i] = d
end

local prevBtn = makeButton(pager, "<", UDim2.new(0, 0, 0, 0), UDim2.new(0, 44, 0, 26), false)
local nextBtn = makeButton(pager, ">", UDim2.new(1, -44, 0, 0), UDim2.new(0, 44, 0, 26), false)
prevBtn.MouseButton1Click:Connect(function() showSub(currentSub - 1) end)
nextBtn.MouseButton1Click:Connect(function() showSub(currentSub + 1) end)
showSub(1)

local card = new("Frame", {Size = UDim2.new(1, 0, 0, 78), BackgroundColor3 = C.panel, BorderSizePixel = 0, Parent = sub2})
corner(card, 12)
local cardStroke = new("UIStroke", {Thickness = 1.2, Transparency = 0.6, Parent = card})
reg(cardStroke, "Color", "accent")
local statusDot = new("Frame", {Size = UDim2.new(0, 10, 0, 10), Position = UDim2.new(0, 16, 0, 18), BackgroundColor3 = C.off, BorderSizePixel = 0, Parent = card})
corner(statusDot, 10)
local statusLbl = label(card, "Status: Ready", UDim2.new(0, 34, 0, 10), UDim2.new(1, -46, 0, 24), 14, C.text, Enum.Font.GothamBold)
statusLbl.Name = "StatusLabel"
local subLbl = label(card, "units added: 0  ·  freeze: OFF", UDim2.new(0, 16, 0, 44), UDim2.new(1, -30, 0, 18), 11, C.muted)

local frozenState = false
local clicksCount = 0

local function refreshSub()
	subLbl.Text = "units added: " .. clicksCount .. "  ·  freeze: " .. (frozenState and "ON" or "OFF")
end

local function act(msg)
	addLog(msg)
	sendNotif("untitled hub", msg)
end

local freezeToggle = makeToggle(sub2, 88, "freeze trade", false, function(on)
	frozenState = on
	statusLbl.Text = on and "Status: freeze trade ON" or "Status: freeze trade OFF"
	tween(statusLbl, 0.2, {TextColor3 = on and theme.light or C.text})
	tween(statusDot, 0.2, {BackgroundColor3 = on and theme.light or C.off, BackgroundTransparency = 0})
	refreshSub()
	act(on and "freeze trade clicked (ON)" or "freeze trade clicked (OFF)")
end)

local addAllBtn, addAllLabel = makeButton(sub2, "add all units", UDim2.new(0, 0, 0, 138), UDim2.new(1, 0, 0, 48), true)
addAllBtn.Name = "AddAllUnitsButton"
addAllBtn.MouseButton1Click:Connect(function()
	clicksCount = clicksCount + 1
	addAllLabel.Text = "add all units (" .. clicksCount .. ")"
	statusLbl.Text = "Status: add all units pressed #" .. clicksCount
	refreshSub()
	act("add all units clicked")
end)

------------------------------------------------------------
-- Настройки
------------------------------------------------------------
local setPage = makePage("Settings")
local borderAnim, particlesOn = true, true

makeToggle(setPage, 0, "notifications", true, function(v)
	notifEnabled = v
	addLog("notifications " .. (v and "on" or "off"))
end)
makeToggle(setPage, 46, "particles", true, function(v)
	particlesOn = v
	fx.Visible = v
	addLog("particles " .. (v and "on" or "off"))
end)
makeToggle(setPage, 92, "animated border", true, function(v)
	borderAnim = v
	addLog("animated border " .. (v and "on" or "off"))
end)

local unlocked = false
local overlayOpen = false
local gateMode = false -- true: без ключа меню закрыто
local blurFx
local showPremium
local openPicker
local playUnlockEffect
local onUnlock
local onLock
local onBasic
local saveVip
local XMAS_TRIAL = 24 * 3600 -- триал новогодней темы для обычных игроков
local xmasStart = 0 -- 0 = триал ещё не начат
local xmasExpiredHandled = false
local function xmasLeft()
	if xmasStart == 0 then
		return XMAS_TRIAL
	end
	return xmasStart + XMAS_TRIAL - os.time()
end

label(setPage, "accent color", UDim2.new(0, 2, 0, 144), UDim2.new(1, 0, 0, 16), 11, C.muted, Enum.Font.GothamBold)
local chips = {}
local function refreshChips()
	for n, c in pairs(chips) do
		tween(c.stroke, 0.2, {Transparency = n == currentTheme and 0 or 1})
		local locked = (PREMIUM[n] and not unlocked) or (n == "Christmas" and not unlocked and xmasLeft() <= 0)
		tween(c.btn, 0.2, {BackgroundTransparency = locked and 0.55 or 0})
	end
end

local rainbow = ColorSequence.new({
	kp(0, Color3.fromRGB(255, 60, 60)),
	kp(0.2, Color3.fromRGB(255, 220, 60)),
	kp(0.4, Color3.fromRGB(60, 255, 100)),
	kp(0.6, Color3.fromRGB(60, 220, 255)),
	kp(0.8, Color3.fromRGB(120, 80, 255)),
	kp(1, Color3.fromRGB(255, 60, 200)),
})

for i, name in ipairs(THEME_ORDER) do
	local chip = new("TextButton", {
		Size = UDim2.new(0, 26, 0, 26),
		Position = UDim2.new(0, (i - 1) * 32 + 2, 0, 168),
		BackgroundColor3 = ((name == "RGB" or name == "Christmas") and C.white) or (name == "Custom" and C.panel2) or THEMES[name].accent,
		BackgroundTransparency = PREMIUM[name] and 0.55 or 0,
		Text = name == "Custom" and "+" or "",
		TextColor3 = C.white,
		TextSize = 18,
		Font = Enum.Font.GothamBold,
		AutoButtonColor = false,
		Parent = setPage,
	})
	corner(chip, 13)
	if name == "RGB" then
		new("UIGradient", {Color = rainbow, Rotation = 45, Parent = chip})
	elseif name == "Christmas" then
		new("UIGradient", {Color = ColorSequence.new({kp(0, Color3.fromRGB(214, 40, 57)), kp(0.5, Color3.fromRGB(214, 40, 57)), kp(0.5, Color3.fromRGB(22, 140, 70)), kp(1, Color3.fromRGB(22, 140, 70))}), Rotation = 45, Parent = chip})
	end
	local st = new("UIStroke", {Color = C.white, Thickness = 2, Transparency = name == currentTheme and 0 or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = chip})
	chips[name] = {stroke = st, btn = chip}
	chip.MouseButton1Click:Connect(function()
		if PREMIUM[name] and not unlocked then
			showPremium()
			return
		end
		if name == "Christmas" and not unlocked then
			if xmasLeft() <= 0 then
				sendNotif("christmas", "24h trial ended - VIP keeps it forever")
				showPremium()
				return
			end
			if xmasStart == 0 then
				xmasStart = os.time()
				saveVip()
				sendNotif("christmas", "24h free trial started")
			end
		end
		if name == "Custom" then
			openPicker()
			return
		end
		setTheme(name)
		refreshChips()
		addLog("theme: " .. name)
	end)
end

local subTimeLbl = label(setPage, "subscription: none", UDim2.new(0, 2, 0, 199), UDim2.new(1, 0, 0, 14), 10, C.muted, Enum.Font.GothamBold)

-- Dev menu
local devRow = new("Frame", {Size = UDim2.new(1, 0, 0, 34), Position = UDim2.new(0, 0, 0, 220), BackgroundColor3 = C.panel, BorderSizePixel = 0, Parent = setPage})
corner(devRow, 10)
label(devRow, "dev menu:", UDim2.new(0, 12, 0, 0), UDim2.new(0, 80, 1, 0), 12, C.text, Enum.Font.GothamBold)
local devBox = new("TextBox", {
	Size = UDim2.new(1, -108, 0, 24),
	Position = UDim2.new(0, 96, 0.5, -12),
	BackgroundColor3 = C.panel2,
	Text = "",
	PlaceholderText = "enter key...",
	PlaceholderColor3 = C.muted,
	TextColor3 = C.text,
	TextSize = 12,
	Font = Enum.Font.GothamMedium,
	ClearTextOnFocus = false,
	Parent = devRow,
})
corner(devBox, 8)
local devStroke = new("UIStroke", {Color = Color3.fromRGB(120, 90, 200), Thickness = 1.2, Transparency = 0.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = devBox})

-- Состояние VIP / подписка
local vipExpires = 0 -- 0 = нет, -1 = навсегда, иначе unix-время окончания
local vipSource = "vip"
local usedKeys = {}
local pbKey = nil -- ключ Platoboost (KEY_...)
local pbActive = false
local HttpService = game:GetService("HttpService")

saveVip = function()
	if type(writefile) ~= "function" then return end
	pcall(function()
		writefile(SAVE_FILE, HttpService:JSONEncode({expires = vipExpires, used = usedKeys, src = vipSource, xmas = xmasStart, pb = pbKey}))
	end)
end

local function loadVip()
	if type(isfile) ~= "function" or type(readfile) ~= "function" then return end
	pcall(function()
		if isfile(SAVE_FILE) then
			local data = HttpService:JSONDecode(readfile(SAVE_FILE))
			vipExpires = tonumber(data.expires) or 0
			xmasStart = tonumber(data.xmas) or 0
			pbKey = type(data.pb) == "string" and data.pb or nil
			vipSource = data.src == "dev" and "dev" or "vip"
			usedKeys = type(data.used) == "table" and data.used or {}
		end
	end)
end

local function formatLeft(secs)
	local d = math.floor(secs / 86400)
	local h = math.floor(secs % 86400 / 3600)
	local m = math.floor(secs % 3600 / 60)
	local sec = math.floor(secs % 60)
	if d > 0 then
		return string.format("%dd %02dh %02dm", d, h, m)
	end
	return string.format("%02dh %02dm %02ds", h, m, sec)
end

local function isVip()
	return vipExpires == -1 or vipExpires > os.time()
end

-- доступ в скрипт: VIP-ключ ИЛИ обычный (бесплатный) ключ
local function hasAccess()
	return isVip() or pbActive
end

local function refreshSubLabel()
	if vipExpires == -1 then
		subTimeLbl.Text = "subscription: infinite"
		subTimeLbl.TextColor3 = theme.light
	elseif vipExpires > os.time() then
		subTimeLbl.Text = "subscription: " .. formatLeft(vipExpires - os.time()) .. " left"
		subTimeLbl.TextColor3 = theme.light
	elseif pbActive then
		subTimeLbl.Text = "subscription: none  ·  free key active"
		subTimeLbl.TextColor3 = theme.light
	else
		if xmasStart ~= 0 and xmasLeft() > 0 then
			subTimeLbl.Text = "subscription: none  ·  christmas " .. formatLeft(xmasLeft())
			subTimeLbl.TextColor3 = theme.light
		else
			subTimeLbl.Text = "subscription: none  ·  VIP colors locked"
			subTimeLbl.TextColor3 = C.muted
		end
	end
end

local function shakeBox(box, stroke, rest)
	tween(stroke, 0.15, {Color = Color3.fromRGB(255, 80, 90), Transparency = 0})
	task.spawn(function()
		local p = box.Position
		for _, dx in ipairs({6, -6, 4, -4, 0}) do
			tween(box, 0.04, {Position = UDim2.new(p.X.Scale, p.X.Offset + dx, p.Y.Scale, p.Y.Offset)}).Completed:Wait()
		end
		task.wait(0.4)
		tween(stroke, 0.3, {Color = Color3.fromRGB(120, 90, 200), Transparency = rest})
	end)
end

local function setUnlocked(source, silent)
	unlocked = true
	tween(devStroke, 0.2, {Color = Color3.fromRGB(80, 220, 140), Transparency = 0})
	task.delay(1.5, function()
		tween(devStroke, 0.3, {Color = Color3.fromRGB(120, 90, 200), Transparency = 0.6})
	end)
	verLbl.Text = "ultra · purple edition · " .. (source == "dev" and "dev" or source == "pb" and "key" or "vip")
	refreshChips()
	if onUnlock then
		onUnlock()
	end
	if not silent and playUnlockEffect then
		playUnlockEffect()
	end
	refreshSubLabel()
end

-- Обычный (бесплатный) ключ: пускает в скрипт, VIP-функции остаются закрыты
local function grantBasic(silent)
	if onBasic then
		onBasic()
	end
	if not silent and playUnlockEffect then
		playUnlockEffect()
	end
	refreshSubLabel()
end

local function lockVip(silent)
	unlocked = false
	vipExpires = 0
	saveVip()
	verLbl.Text = "ultra · purple edition"
	if onLock then
		onLock()
	end
	refreshChips()
	refreshSubLabel()
	if not silent then
		sendNotif("vip", "subscription expired")
		addLog("vip subscription expired")
	end
end

local httpRequest = (type(syn) == "table" and syn.request) or http_request or request
local redeeming = false

-- POST на воркер. Возвращает таблицу ответа или nil + причина
local function workerPost(path, tbl)
	if type(httpRequest) ~= "function" then
		return nil, "executor has no http support"
	end
	local ok, res = pcall(httpRequest, {
		Url = SERVER_URL .. path,
		Method = "POST",
		Headers = {["Content-Type"] = "application/json"},
		Body = HttpService:JSONEncode(tbl),
	})
	if not ok or type(res) ~= "table" or not res.Body then
		return nil, "server unreachable"
	end
	local okj, data = pcall(function()
		return HttpService:JSONDecode(res.Body)
	end)
	if not okj or type(data) ~= "table" then
		return nil, "bad server reply"
	end
	return data
end

local function serverRedeem(key)
	return workerPost("/redeem", {key = key, user = tostring(player.UserId)})
end

-- Проверка ключа Platoboost через воркер. true | false, причина, окончательно_ли
local function pbVerify(key)
	local data, err = workerPost("/pb/verify", {key = key, user = tostring(player.UserId)})
	if not data then
		return false, err, false
	end
	if data.ok and data.valid then
		return true
	end
	if data.ok then
		return false, "key is invalid", true
	end
	return false, tostring(data.error or "error"), false
end

-- Возвращает nil (пусто), true (ок) или false + причина
local function redeemKey(raw)
	local txt = string.upper(string.match(raw or "", "^%s*(.-)%s*$") or "")
	if txt == "" then return nil end

	if txt == DEV_KEY then
		vipExpires = -1
		vipSource = "dev"
		saveVip()
		setUnlocked("dev")
		act("dev access: all functions unlocked")
		return true
	end

	if vipExpires == -1 then
		return false, "you already have lifetime vip"
	end
	if redeeming then
		return false, "please wait..."
	end

	local rawKey = string.match(raw or "", "^%s*(.-)%s*$") or ""
	if string.upper(string.sub(rawKey, 1, 4)) == "KEY_" then
		redeeming = true
		local okp, msgp = pbVerify(rawKey)
		redeeming = false
		if not okp then
			return false, msgp
		end
		pbKey = rawKey
		pbActive = true
		saveVip()
		grantBasic()
		act("free key accepted: access active")
		return true
	end

	redeeming = true
	local data, err = serverRedeem(txt)
	redeeming = false

	if not data then
		return false, err
	end
	if not data.ok and tostring(data.error) == "invalid key" and #rawKey >= 8 then
		-- не VIP-ключ: возможно, это ключ Platoboost без префикса KEY_
		redeeming = true
		local okp, msgp = pbVerify(rawKey)
		redeeming = false
		if okp then
			pbKey = rawKey
			pbActive = true
			saveVip()
			grantBasic()
			act("free key accepted: access active")
			return true
		end
		return false, msgp or "invalid key"
	end
	if not data.ok then
		return false, tostring(data.error or "invalid key")
	end

	if data.days == nil then
		vipExpires = -1
	elseif data.recovered then
		vipExpires = math.max(vipExpires, tonumber(data.expires) or 0)
	else
		local base = math.max(os.time(), vipExpires > 0 and vipExpires or 0)
		vipExpires = base + data.days * 86400
	end

	if vipExpires ~= -1 and vipExpires <= os.time() then
		vipExpires = 0
		return false, "key expired"
	end

	vipSource = "vip"
	saveVip()
	setUnlocked("vip")
	if data.days == nil then
		act("key redeemed: vip forever")
	else
		act("key redeemed: vip for " .. data.days .. " days")
	end
	return true
end

devBox.FocusLost:Connect(function()
	local ok, msg = redeemKey(devBox.Text)
	if ok == nil then return end
	devBox.Text = ""
	if not ok then
		shakeBox(devBox, devStroke, 0.6)
		sendNotif("dev menu", msg)
		addLog("dev menu: " .. msg)
	end
end)

-- Premium overlay (затемнение + blur мира за окном)
local Lighting = game:GetService("Lighting")

local function setBlur(on)
	pcall(function()
		if on then
			if not blurFx then
				blurFx = Instance.new("BlurEffect")
				blurFx.Size = 0
				blurFx.Parent = Lighting
			end
			tween(blurFx, 0.35, {Size = 24})
		elseif blurFx then
			tween(blurFx, 0.3, {Size = 0}).Completed:Connect(function()
				if not overlayOpen and blurFx then
					blurFx:Destroy()
					blurFx = nil
				end
			end)
		end
	end)
end

local overlay = new("Frame", {
	Name = "PremiumOverlay",
	Size = UDim2.new(1, 0, 1, -43),
	Position = UDim2.new(0, 0, 0, 43),
	BackgroundColor3 = Color3.fromRGB(8, 5, 16),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Active = true,
	Visible = false,
	ZIndex = 20,
	Parent = mainFrame,
})
corner(overlay, 14)

local ocard = new("Frame", {
	Size = UDim2.new(0, 300, 0, 206),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	BackgroundColor3 = C.panel,
	BorderSizePixel = 0,
	Parent = overlay,
})
corner(ocard, 14)
local ocardStroke = new("UIStroke", {Thickness = 1.6, Transparency = 0.1, Parent = ocard})
reg(ocardStroke, "Color", "light")

local otitle = label(ocard, "premium function", UDim2.new(0, 0, 0, 14), UDim2.new(1, 0, 0, 22), 16, C.text, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
local obody = label(ocard, "This is a premium function.\nJoin the Discord server to purchase the VIP version.", UDim2.new(0, 16, 0, 42), UDim2.new(1, -32, 0, 40), 12, C.muted, Enum.Font.GothamMedium, Enum.TextXAlignment.Center)
obody.TextWrapped = true
local olink = label(ocard, DISCORD_LINK, UDim2.new(0, 16, 0, 86), UDim2.new(1, -32, 0, 14), 10, C.text, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
reg(olink, "TextColor3", "light")

local joinBtn = makeButton(ocard, "discord", UDim2.new(0, 16, 0, 154), UDim2.new(0, 84, 0, 38), true)
local freeKeyBtn = makeButton(ocard, "free key", UDim2.new(0, 106, 0, 154), UDim2.new(0, 96, 0, 38), true)
local closeOverlayBtn = makeButton(ocard, "close", UDim2.new(0, 208, 0, 154), UDim2.new(0, 76, 0, 38), false)

showPremium = function()
	overlayOpen = true
	overlay.Visible = true
	overlay.BackgroundTransparency = gateMode and 0 or 1
	if gateMode then
		otitle.Text = "enter your key"
		obody.Text = "A key is required to use this script.\nGet a free key or buy VIP on Discord."
		closeOverlayBtn.Text = "exit"
	else
		otitle.Text = "premium function"
		obody.Text = "This is a VIP function.\nEnter a VIP key or buy it on Discord."
		closeOverlayBtn.Text = "close"
	end
	freeKeyBtn.Visible = gateMode
	ocard.Position = UDim2.new(0.5, 0, 0.5, 24)
	tween(ocard, 0.35, {Position = UDim2.new(0.5, 0, 0.5, 0)}, Enum.EasingStyle.Back)
	setBlur(not gateMode)
end

local function hidePremium()
	overlayOpen = false
	tween(overlay, 0.2, {BackgroundTransparency = 1}).Completed:Connect(function()
		if not overlayOpen then
			overlay.Visible = false
		end
	end)
	setBlur(false)
end

closeOverlayBtn.MouseButton1Click:Connect(function()
	if gateMode then
		gui:Destroy()
	else
		hidePremium()
	end
end)

-- Поле для VIP-ключа
local vipBox = new("TextBox", {
	Size = UDim2.new(0, 190, 0, 30),
	Position = UDim2.new(0, 16, 0, 108),
	BackgroundColor3 = C.panel2,
	Text = "",
	PlaceholderText = "enter VIP key...",
	PlaceholderColor3 = C.muted,
	TextColor3 = C.text,
	TextSize = 12,
	Font = Enum.Font.GothamMedium,
	ClearTextOnFocus = false,
	Parent = ocard,
})
corner(vipBox, 9)
local vipStroke = new("UIStroke", {Color = Color3.fromRGB(120, 90, 200), Thickness = 1.2, Transparency = 0.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = vipBox})
do
	local baseShow = showPremium
	showPremium = function()
		baseShow()
		vipBox.PlaceholderText = gateMode and "enter key (free or VIP)..." or "enter VIP key..."
	end
end
local redeemBtn = makeButton(ocard, "redeem", UDim2.new(0, 214, 0, 108), UDim2.new(0, 70, 0, 30), true)

local function tryRedeemVip()
	local ok, msg = redeemKey(vipBox.Text)
	if ok == nil then return end
	if ok then
		tween(vipStroke, 0.2, {Color = Color3.fromRGB(80, 220, 140), Transparency = 0})
		if unlocked then
			vipBox.Text = "key accepted"
			vipBox.TextEditable = false
			vipBox.TextColor3 = Color3.fromRGB(120, 255, 170)
			otitle.Text = "vip unlocked"
			obody.Text = vipExpires == -1 and "Thank you! VIP is yours forever." or "Thank you! VIP is now active."
		else
			vipBox.Text = ""
			otitle.Text = "access granted"
			obody.Text = "Key accepted. VIP features need a VIP key."
			task.delay(1.6, function()
				tween(vipStroke, 0.3, {Color = Color3.fromRGB(120, 90, 200), Transparency = 0.5})
			end)
		end
		task.delay(1.3, hidePremium)
	else
		shakeBox(vipBox, vipStroke, 0.5)
		vipBox.Text = ""
		sendNotif("vip", msg)
		addLog("vip: " .. msg)
	end
end
redeemBtn.MouseButton1Click:Connect(tryRedeemVip)

-- "free key": ссылка Platoboost -> в буфер обмена
local freeKeyBusy = false
freeKeyBtn.MouseButton1Click:Connect(function()
	if freeKeyBusy then return end
	freeKeyBusy = true
	local data, err = workerPost("/pb/start", {user = tostring(player.UserId)})
	freeKeyBusy = false
	if data and data.ok and data.url then
		local copied = type(setclipboard) == "function" and pcall(setclipboard, data.url)
		sendNotif("free key", copied and "link copied - open it in your browser" or data.url)
		addLog("free key link " .. (copied and "copied" or "shown"))
	else
		local why = tostring((data and data.error) or err or "failed")
		sendNotif("free key", string.sub(why, 1, 40))
		addLog("free key error: " .. why)
	end
end)
vipBox.FocusLost:Connect(function(enter)
	if enter then
		tryRedeemVip()
	end
end)

-- Эффект при вводе ключа: размытие мира + круги
playUnlockEffect = function()
	local layer = new("Frame", {Name = "UnlockFX", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 50, Parent = gui})

	pcall(function()
		local b = Instance.new("BlurEffect")
		b.Size = 0
		b.Parent = game:GetService("Lighting")
		tween(b, 0.35, {Size = 32}).Completed:Connect(function()
			task.wait(0.3)
			tween(b, 0.9, {Size = 0}).Completed:Connect(function()
				b:Destroy()
			end)
		end)
	end)

	local ctr = root.AbsolutePosition + root.AbsoluteSize / 2

	-- расходящиеся кольца от центра меню
	for i = 1, 3 do
		local ring = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, ctr.X, 0, ctr.Y),
			Size = UDim2.new(0, 20, 0, 20),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Parent = layer,
		})
		corner(ring, 999)
		local st = new("UIStroke", {Thickness = 3, Color = theme.light, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = ring})
		task.delay((i - 1) * 0.18, function()
			local s = 420 + i * 140
			tween(ring, 1.1, {Size = UDim2.new(0, s, 0, s)})
			tween(st, 1.1, {Transparency = 1, Thickness = 0.5})
		end)
	end

	-- круги-боке по всему экрану
	for i = 1, 26 do
		local size = math.random(36, 150)
		local c = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(math.random(), 0, math.random(), 0),
			Size = UDim2.new(0, 0, 0, 0),
			BackgroundColor3 = i % 2 == 0 and theme.light or theme.accent,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Parent = layer,
		})
		corner(c, 999)
		local st = new("UIStroke", {Thickness = 1.5, Color = theme.light, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = c})
		task.delay(math.random() * 0.5, function()
			tween(c, 0.45, {Size = UDim2.new(0, size, 0, size), BackgroundTransparency = 0.72}, Enum.EasingStyle.Back)
			tween(st, 0.45, {Transparency = 0.4})
			task.delay(0.9 + math.random() * 0.5, function()
				tween(c, 0.8, {BackgroundTransparency = 1, Position = UDim2.new(c.Position.X.Scale, 0, c.Position.Y.Scale - 0.08, 0)})
				tween(st, 0.8, {Transparency = 1})
			end)
		end)
	end

	task.delay(3.2, function()
		layer:Destroy()
	end)
end
joinBtn.MouseButton1Click:Connect(function()
	local ok = false
	if type(setclipboard) == "function" then
		ok = pcall(setclipboard, DISCORD_LINK)
	end
	sendNotif("VIP", ok and "discord link copied" or "link shown in the window")
	addLog("vip: discord link " .. (ok and "copied" or "shown"))
end)


-- Custom RGB picker (VIP)
local customR, customG, customB = 142, 84, 255

local pickOverlay = new("Frame", {
	Name = "PickerOverlay",
	Size = UDim2.new(1, 0, 1, -43),
	Position = UDim2.new(0, 0, 0, 43),
	BackgroundColor3 = Color3.fromRGB(8, 5, 16),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Active = true,
	Visible = false,
	ZIndex = 20,
	Parent = mainFrame,
})
corner(pickOverlay, 14)

local pcard = new("Frame", {
	Size = UDim2.new(0, 300, 0, 236),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	BackgroundColor3 = C.panel,
	BorderSizePixel = 0,
	Parent = pickOverlay,
})
corner(pcard, 14)
local pcardStroke = new("UIStroke", {Thickness = 1.6, Transparency = 0.1, Parent = pcard})
reg(pcardStroke, "Color", "light")
label(pcard, "custom color", UDim2.new(0, 0, 0, 12), UDim2.new(1, 0, 0, 22), 15, C.text, Enum.Font.GothamBold, Enum.TextXAlignment.Center)

local preview = new("Frame", {Size = UDim2.new(0, 268, 0, 30), Position = UDim2.new(0, 16, 0, 150), BackgroundColor3 = Color3.fromRGB(customR, customG, customB), BorderSizePixel = 0, Parent = pcard})
corner(preview, 9)
local hexLbl = label(preview, "#8E54FF", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), 12, C.white, Enum.Font.GothamBold, Enum.TextXAlignment.Center)

local function applyCustom()
	local wasCustom = currentTheme == "Custom"
	rgbMode = false
	currentTheme = "Custom"
	local c = Color3.fromRGB(customR, customG, customB)
	theme.accent = c
	theme.light = c:Lerp(C.white, 0.45)
	theme.dark = c:Lerp(Color3.new(0, 0, 0), 0.4)
	theme.pcolor = theme.light
	applyColors(true)
	preview.BackgroundColor3 = c
	hexLbl.Text = string.format("#%02X%02X%02X", customR, customG, customB)
	if not wasCustom then
		refreshChips()
	end
end

local function makeSlider(parent, y, name, init, color, onChange)
	label(parent, name, UDim2.new(0, 16, 0, y), UDim2.new(0, 20, 0, 24), 12, C.text, Enum.Font.GothamBold)
	local hit = new("Frame", {Size = UDim2.new(0, 190, 0, 24), Position = UDim2.new(0, 42, 0, y), BackgroundTransparency = 1, Active = true, Parent = parent})
	local track = new("Frame", {Size = UDim2.new(1, 0, 0, 8), Position = UDim2.new(0, 0, 0.5, -4), BackgroundColor3 = C.panel2, BorderSizePixel = 0, Parent = hit})
	corner(track, 4)
	local fill = new("Frame", {Size = UDim2.new(init / 255, 0, 1, 0), BackgroundColor3 = color, BorderSizePixel = 0, Parent = track})
	corner(fill, 4)
	local knob = new("Frame", {Size = UDim2.new(0, 16, 0, 16), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(init / 255, 0, 0.5, 0), BackgroundColor3 = C.white, BorderSizePixel = 0, Parent = track})
	corner(knob, 8)
	local valLbl = label(parent, tostring(init), UDim2.new(0, 240, 0, y), UDim2.new(0, 44, 0, 24), 11, C.muted, Enum.Font.GothamMedium, Enum.TextXAlignment.Right)

	local function setFrac(f)
		f = math.clamp(f, 0, 1)
		local v = math.floor(f * 255 + 0.5)
		fill.Size = UDim2.new(f, 0, 1, 0)
		knob.Position = UDim2.new(f, 0, 0.5, 0)
		valLbl.Text = tostring(v)
		onChange(v)
	end
	local function fromInput(input)
		setFrac((input.Position.X - hit.AbsolutePosition.X) / math.max(hit.AbsoluteSize.X, 1))
	end

	local dragging = false
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			fromInput(input)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			fromInput(input)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

makeSlider(pcard, 46, "R", customR, Color3.fromRGB(255, 80, 90), function(v) customR = v applyCustom() end)
makeSlider(pcard, 80, "G", customG, Color3.fromRGB(80, 220, 120), function(v) customG = v applyCustom() end)
makeSlider(pcard, 114, "B", customB, Color3.fromRGB(90, 140, 255), function(v) customB = v applyCustom() end)

local pickDone = makeButton(pcard, "done", UDim2.new(0, 16, 0, 188), UDim2.new(0, 268, 0, 36), true)

local pickerOpen = false
openPicker = function()
	pickerOpen = true
	pickOverlay.Visible = true
	pickOverlay.BackgroundTransparency = 1
	pcard.Position = UDim2.new(0.5, 0, 0.5, 24)
	tween(pcard, 0.35, {Position = UDim2.new(0.5, 0, 0.5, 0)}, Enum.EasingStyle.Back)
	applyCustom()
	addLog("theme: Custom")
end

pickDone.MouseButton1Click:Connect(function()
	pickerOpen = false
	tween(pickOverlay, 0.2, {BackgroundTransparency = 1}).Completed:Connect(function()
		if not pickerOpen then
			pickOverlay.Visible = false
		end
	end)
end)


-- VIP: custom background
local vipPage = makePage("VIP")
label(vipPage, "custom background", UDim2.new(0, 2, 0, 0), UDim2.new(1, 0, 0, 18), 12, C.text, Enum.Font.GothamBold)
label(vipPage, "gradient style", UDim2.new(0, 2, 0, 22), UDim2.new(1, 0, 0, 14), 10, C.muted)

local BG_PRESETS = {
	{"Default", Color3.fromRGB(38, 24, 68), Color3.fromRGB(12, 9, 22), "Violet"},
	{"Midnight", Color3.fromRGB(24, 36, 110), Color3.fromRGB(6, 8, 26), "Indigo"},
	{"Aurora", Color3.fromRGB(20, 110, 100), Color3.fromRGB(60, 24, 110), "Aurora"},
	{"Sunset", Color3.fromRGB(150, 52, 90), Color3.fromRGB(30, 14, 48), "Sunset"},
	{"Ocean", Color3.fromRGB(16, 80, 150), Color3.fromRGB(6, 16, 44), "Ocean"},
	{"Slate", Color3.fromRGB(64, 66, 82), Color3.fromRGB(14, 14, 20), "Slate"},
}
local bgChipStrokes = {}
local function setBg(i)
	local p = BG_PRESETS[i]
	setTheme(p[4]) -- рамка и акценты подстраиваются под фон
	refreshChips()
	bgGradient.Color = ColorSequence.new({kp(0, p[2]), kp(1, p[3])})
	for n, st in pairs(bgChipStrokes) do
		tween(st, 0.2, {Transparency = n == i and 0 or 1})
	end
	addLog("background: " .. p[1])
end
for i, p in ipairs(BG_PRESETS) do
	local chip = new("TextButton", {
		Size = UDim2.new(0, 34, 0, 34),
		Position = UDim2.new(0, (i - 1) * 42 + 2, 0, 40),
		BackgroundColor3 = C.white,
		Text = "",
		AutoButtonColor = false,
		Parent = vipPage,
	})
	corner(chip, 10)
	new("UIGradient", {Color = ColorSequence.new({kp(0, p[2]), kp(1, p[3])}), Rotation = 70, Parent = chip})
	bgChipStrokes[i] = new("UIStroke", {Color = C.white, Thickness = 2, Transparency = i == 1 and 0 or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = chip})
	chip.MouseButton1Click:Connect(function()
		setBg(i)
	end)
end

label(vipPage, "background image (image asset id)", UDim2.new(0, 2, 0, 84), UDim2.new(1, 0, 0, 14), 10, C.muted)
local imgBox = new("TextBox", {
	Size = UDim2.new(0, 214, 0, 30),
	Position = UDim2.new(0, 0, 0, 102),
	BackgroundColor3 = C.panel2,
	Text = "",
	PlaceholderText = "e.g. 1234567890",
	PlaceholderColor3 = C.muted,
	TextColor3 = C.text,
	TextSize = 12,
	Font = Enum.Font.GothamMedium,
	ClearTextOnFocus = false,
	Parent = vipPage,
})
corner(imgBox, 9)
new("UIStroke", {Color = Color3.fromRGB(120, 90, 200), Thickness = 1.2, Transparency = 0.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = imgBox})
local applyImgBtn = makeButton(vipPage, "apply", UDim2.new(0, 222, 0, 102), UDim2.new(0, 104, 0, 30), true)

local function applyImage(txt)
	local id = string.match(txt or "", "%d+")
	if not id then
		bgImage.Visible = false
		bgImage.Image = ""
		return false
	end
	bgImage.Image = "rbxassetid://" .. id
	bgImage.Visible = true
	return true
end

applyImgBtn.MouseButton1Click:Connect(function()
	if applyImage(imgBox.Text) then
		sendNotif("background", "image applied")
		addLog("background image set")
	else
		sendNotif("background", "enter an image asset id")
	end
end)

makeSlider(vipPage, 142, "img", 140, Color3.fromRGB(196, 148, 255), function(v)
	bgImage.ImageTransparency = 1 - math.clamp(v / 255, 0.05, 1)
end)

local resetBgBtn = makeButton(vipPage, "reset background", UDim2.new(0, 0, 0, 184), UDim2.new(1, 0, 0, 34), false)
resetBgBtn.MouseButton1Click:Connect(function()
	setBg(1)
	applyImage("")
	imgBox.Text = ""
	addLog("background reset")
end)

-- Замок для не-VIP
local vipCover = new("TextButton", {
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundColor3 = Color3.fromRGB(8, 5, 16),
	BackgroundTransparency = 0.6,
	Text = "VIP only  -  tap to unlock",
	TextColor3 = C.text,
	TextSize = 13,
	Font = Enum.Font.GothamBold,
	AutoButtonColor = false,
	ZIndex = 10,
	Visible = not unlocked,
	Parent = vipPage,
})
corner(vipCover, 12)
vipCover.MouseButton1Click:Connect(function()
	if not unlocked then
		showPremium()
	end
end)

-- Замок на странице 2 (trade freezer)
local freezerCover = new("TextButton", {
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundColor3 = Color3.fromRGB(8, 5, 16),
	BackgroundTransparency = 0.6,
	Text = "VIP only  -  tap to unlock",
	TextColor3 = C.text,
	TextSize = 13,
	Font = Enum.Font.GothamBold,
	AutoButtonColor = false,
	ZIndex = 10,
	Visible = not unlocked,
	Parent = sub2,
})
corner(freezerCover, 12)
freezerCover.MouseButton1Click:Connect(function()
	if not unlocked then
		showPremium()
	end
end)


-- Ворота: пока нет действующего ключа, всё меню закрыто окном ввода ключа
local function enterGate()
	gateMode = true
	showPremium()
end

onUnlock = function()
	vipCover.Visible = false
	freezerCover.Visible = false
	gateMode = false
	closeOverlayBtn.Text = "close"
end

onBasic = function()
	gateMode = false
	closeOverlayBtn.Text = "close"
end

onLock = function()
	vipCover.Visible = true
	freezerCover.Visible = true
	setBg(1)
	applyImage("")
	imgBox.Text = ""
	vipBox.Text = ""
	vipBox.TextEditable = true
	vipBox.TextColor3 = C.text
	vipStroke.Color = Color3.fromRGB(120, 90, 200)
	vipStroke.Transparency = 0.5
	if not hasAccess() then
		enterGate()
	end
end

-- Кнопка "sign out": стереть сохранённый ключ и вернуть экран ввода ключа
do
	local signOutBtn = new("TextButton", {
		Size = UDim2.new(0, 70, 0, 16),
		Position = UDim2.new(1, -70, 0, 198),
		BackgroundColor3 = C.panel2,
		Text = "sign out",
		TextColor3 = C.muted,
		TextSize = 10,
		Font = Enum.Font.GothamBold,
		AutoButtonColor = false,
		Parent = setPage,
	})
	corner(signOutBtn, 6)
	signOutBtn.MouseEnter:Connect(function() tween(signOutBtn, 0.15, {TextColor3 = C.text}) end)
	signOutBtn.MouseLeave:Connect(function() tween(signOutBtn, 0.15, {TextColor3 = C.muted}) end)
	signOutBtn.MouseButton1Click:Connect(function()
		pbKey = nil
		pbActive = false
		vipSource = "vip"
		if unlocked then
			lockVip(true)
		else
			vipExpires = 0
			saveVip()
			refreshSubLabel()
			enterGate()
		end
		addLog("signed out")
	end)
end

------------------------------------------------------------
-- Старт
------------------------------------------------------------
makeTab("Main", 1)
makeTab("Log", 2)
makeTab("Settings", 3)
makeTab("VIP", 4)
showPage("Main")
addLog("ui loaded")

-- Автовход: если VIP уже активирован ключом, повторно вводить не нужно
loadVip()
if xmasStart ~= 0 and xmasLeft() <= 0 then
	xmasExpiredHandled = true
end
if vipExpires == -1 or vipExpires > os.time() then
	setUnlocked(vipSource, true)
	sendNotif("vip", vipExpires == -1 and "vip active (infinite)" or "vip active")
	addLog("vip restored from save")
elseif vipExpires ~= 0 then
	vipExpires = 0
	saveVip()
end
refreshSubLabel()
refreshChips()

if not hasAccess() then
	enterGate()
end

if pbKey then
	task.spawn(function()
		local ok, _, definitive = pbVerify(pbKey)
		if ok then
			pbActive = true
			grantBasic(true)
			hidePremium()
			sendNotif("free key", "access restored")
		elseif definitive then
			pbKey = nil
			saveVip()
		else
			sendNotif("free key", "could not verify saved key")
		end
	end)
end

-- каждые 5 минут проверяем, что ключ Platoboost ещё действует
task.spawn(function()
	while gui and gui.Parent do
		task.wait(300)
		if pbKey and pbActive then
			local ok, _, definitive = pbVerify(pbKey)
			if not ok and definitive then
				pbActive = false
				pbKey = nil
				saveVip()
			end
		end
	end
end)

-- Анимации
local startClock = os.clock()
local rgbAcc = 0
local vipAcc = 0
local conn = RunService.Heartbeat:Connect(function(dt)
	local t = os.clock() - startClock
	if borderAnim then
		borderGrad.Rotation = (t * 60) % 360
	end
	if rgbMode then
		rgbAcc = rgbAcc + dt
		if rgbAcc >= 0.06 then
			rgbAcc = 0
			local h = (t * 0.12) % 1
			theme.accent = Color3.fromHSV(h, 0.72, 1)
			theme.light = Color3.fromHSV(h, 0.42, 1)
			theme.dark = Color3.fromHSV(h, 0.85, 0.7)
			theme.pcolor = theme.light
			applyColors(true)
		end
	end
	if frozenState then
		statusDot.BackgroundTransparency = 0.5 * (0.5 + 0.5 * math.sin(t * 5))
	end
	if particlesOn then
		local snow = currentTheme == "Christmas"
		for _, p in ipairs(particles) do
			if snow then
				-- снег: падает вниз и покачивается
				p.y = p.y + p.s * dt * 1.8
				p.x = p.x + math.sin(t * 1.5 + p.s * 100) * 0.02 * dt
				if p.y > 1.05 then
					p.y = -0.05
					p.x = math.random()
				end
			else
				p.y = p.y - p.s * dt
				if p.y < -0.05 then
					p.y = 1.05
					p.x = math.random()
				end
			end
			p.f.Position = UDim2.new(p.x, 0, p.y, 0)
		end
	end
	vipAcc = vipAcc + dt
	if vipAcc >= 1 then
		vipAcc = 0
		refreshSubLabel()
		if unlocked and not isVip() then
			lockVip()
		end
		if not hasAccess() and not gateMode then
			enterGate()
		end
		if not unlocked and xmasStart ~= 0 and not xmasExpiredHandled and xmasLeft() <= 0 then
			xmasExpiredHandled = true
			if currentTheme == "Christmas" then
				setTheme("Violet")
			end
			refreshChips()
			sendNotif("christmas", "24h trial ended - VIP keeps it forever")
		end
	end
	local secs = math.floor(t)
	uptimeLbl.Text = string.format("uptime %02d:%02d", math.floor(secs / 60) % 100, secs % 60)
end)
gui.Destroying:Connect(function()
	conn:Disconnect()
	if blurFx then
		pcall(function() blurFx:Destroy() end)
	end
end)

tween(rootScale, 0.5, {Scale = 1}, Enum.EasingStyle.Back)

-- Свернуть / закрыть / скрыть
local minimized = false
minBtn.MouseButton1Click:Connect(function()
	minimized = not minimized
	minBtn.Text = minimized and "+" or "–"
	if minimized then
		if overlayOpen and not gateMode then
			hidePremium()
		end
		pickerOpen = false
		pickOverlay.Visible = false
		sidebar.Visible = false
		pagesHolder.Visible = false
		divider.Visible = false
		fx.Visible = false
		verLbl.Visible = false
	else
		sidebar.Visible = true
		pagesHolder.Visible = true
		divider.Visible = true
		fx.Visible = particlesOn
		verLbl.Visible = true
	end
	tween(root, 0.3, {Size = minimized and MINI or FULL}, Enum.EasingStyle.Quint)
end)

closeBtn.MouseButton1Click:Connect(function()
	tween(rootScale, 0.25, {Scale = 0}, Enum.EasingStyle.Back, Enum.EasingDirection.In).Completed:Connect(function()
		gui:Destroy()
	end)
end)

local menuOpen = true
local function toggleMenu()
	menuOpen = not menuOpen
	if menuOpen then
		rootScale.Scale = 0.85
		root.Visible = true
		tween(rootScale, 0.3, {Scale = 1}, Enum.EasingStyle.Back)
	else
		tween(rootScale, 0.2, {Scale = 0.85}).Completed:Connect(function()
			if not menuOpen then
				root.Visible = false
			end
		end)
	end
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.RightShift then
		toggleMenu()
	end
end)

-- Маленькая кнопка показать / скрыть меню (можно перетаскивать)
local floatBtn = new("TextButton", {
	Name = "ShowMenuButton",
	Size = UDim2.new(0, 44, 0, 44),
	Position = UDim2.new(0, 16, 0.5, -22),
	BackgroundColor3 = C.white,
	Text = "",
	AutoButtonColor = false,
	Parent = gui,
})
corner(floatBtn, 22)
regGrad(new("UIGradient", {Rotation = 45, Parent = floatBtn}), "grad")
local floatStroke = new("UIStroke", {Thickness = 1.6, Transparency = 0.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = floatBtn})
reg(floatStroke, "Color", "light")
local floatScale = new("UIScale", {Parent = floatBtn})
-- иконка из трёх полосок (отдельные кадры, чтобы градиент их не красил)
for i = 0, 2 do
	local line = new("Frame", {
		Size = UDim2.new(0, 18, 0, 2),
		Position = UDim2.new(0.5, -9, 0.5, -7 + i * 6),
		BackgroundColor3 = C.white,
		BorderSizePixel = 0,
		Parent = floatBtn,
	})
	corner(line, 2)
end

local fDragging, fMoved, fStart, fStartPos = false, false, nil, nil
floatBtn.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		fDragging, fMoved = true, false
		fStart = input.Position
		fStartPos = floatBtn.Position
		tween(floatScale, 0.08, {Scale = 0.92})
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				fDragging = false
				tween(floatScale, 0.15, {Scale = 1}, Enum.EasingStyle.Back)
				if not fMoved then
					toggleMenu()
				end
			end
		end)
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if fDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local delta = input.Position - fStart
		if delta.Magnitude > 6 then
			fMoved = true
		end
		if fMoved then
			floatBtn.Position = UDim2.new(fStartPos.X.Scale, fStartPos.X.Offset + delta.X, fStartPos.Y.Scale, fStartPos.Y.Offset + delta.Y)
		end
	end
end)

-- Перетаскивание
local dragging = false
local dragStart, startPos

titleBar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPos = root.Position
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
			end
		end)
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local delta = input.Position - dragStart
		root.Position = UDim2.new(
			startPos.X.Scale,
			startPos.X.Offset + delta.X,
			startPos.Y.Scale,
			startPos.Y.Offset + delta.Y
		)
	end
end)

end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
if not __ok then
	pcall(function()
		local sg = Instance.new("ScreenGui")
		sg.Name = "HubDebug"
		sg.ResetOnSpawn = false
		sg.DisplayOrder = 999999
		sg.IgnoreGuiInset = true
		local okp = pcall(function() sg.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
		if not okp or not sg.Parent then
			sg.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
		end
		local tb = Instance.new("TextBox")
		tb.Size = UDim2.new(0.94, 0, 0.5, 0)
		tb.Position = UDim2.new(0.03, 0, 0.25, 0)
		tb.BackgroundColor3 = Color3.fromRGB(30, 10, 20)
		tb.TextColor3 = Color3.fromRGB(255, 190, 200)
		tb.TextSize = 14
		tb.Font = Enum.Font.Code
		tb.MultiLine = true
		tb.TextWrapped = true
		tb.TextXAlignment = Enum.TextXAlignment.Left
		tb.TextYAlignment = Enum.TextYAlignment.Top
		tb.ClearTextOnFocus = false
		tb.TextEditable = false
		tb.Text = "SCRIPT ERROR (screenshot this):\n" .. tostring(__err)
		tb.Parent = sg
	end)
	if type(setclipboard) == "function" then pcall(setclipboard, tostring(__err)) end
	warn(__err)
end
