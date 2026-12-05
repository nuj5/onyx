--[[
    Onyx UI Library  v1.1.0
    Roblox executor UI library. Flat black window, blue + white accents, drawn logo, animated controls,
    built-in Settings page with live color customization + saved theme configs, and a Credits page.

    local Onyx = loadstring(game:HttpGet("https://raw.githubusercontent.com/YOUR_USER/YOUR_REPO/main/onyx2.lua"))()
    local Window = Onyx:CreateWindow({ Id = "MyHub", ToggleKey = Enum.KeyCode.RightAlt, OnUnload = function() end })

    local Tab  = Window:AddTab("legitbot", "main")                  -- AddTab(name, section = "main")
    local Card = Tab:AddCard({ Title = "general", Column = "Left" }) -- Left | Right | Wide | omitted = shorter column
    Card:AddToggle({ Label, Default, Flag, Gear = fn, Callback(on) })
    Card:AddSlider({ Label, Min, Max, Default, Increment, Suffix, Format, Flag, Callback(v) })
    Card:AddDropdown({ Label, Options, Multi, Default, Flag, Callback(value) })
    Card:AddInput({ Label, Default, Placeholder, Numeric, Flag, Callback(value) })
    Card:AddColor({ Label, Default = Color3, Flag, Callback(color) })
    Card:AddKeybind({ Label, Default = Enum.KeyCode, Pressed(), Changed(key) })
    Card:AddButton({ Label, Danger, Callback() })   Card:AddLabel({ Text, Height })   Card:AddCustom(height, build(frame))

    Window methods: Notify, SetStatus, SetTheme, GetTheme, SetColor, GetColors, OnThemeChanged, SetToggleKey, Toggle,
    AddTab, RemoveTab, SelectTab, Destroy.  Window.Flags / Window.Alive.

    Themes: "default" (onyx default) is built in. Every color is editable live in Settings and saved per Id under
    <Id>/theme_current.json (auto loaded). Named theme configs live in <Id>/themes/<name>.json.
    Onyx.Themes.custom always holds the live colors, Onyx.Themes.default the stock ones.
    Window size can be changed live in Settings > interface (width / height sliders).
]]

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService      = game:GetService("HttpService")

local lp = Players.LocalPlayer

local Onyx = { Version = "1.1.0" }

local HUB_NAME   = "Onyx Hub"
local HUB_CREDIT = "fallenhzro"

local C = Color3.fromRGB
local WHITE = C(255, 255, 255)
local FONT, FONT_B = Enum.Font.GothamMedium, Enum.Font.GothamBold
local QUINT, BACK = Enum.EasingStyle.Quint, Enum.EasingStyle.Back

Onyx.Colors = { Ok = C(110, 230, 140), Warn = C(255, 200, 60), Bad = C(255, 90, 90) }

-- ═══════════════════════════════════════
-- THEMES
-- ═══════════════════════════════════════
local THEME_TOKENS = {
    "bg", "side", "card", "line", "stroke", "ink", "dim", "accent", "input",
    "button", "buttonText", "slider", "sliderBg", "check", "logo",
}
local CORE_TOKENS = { "bg", "side", "card", "line", "ink", "dim", "accent", "input" }
local FALLBACK = {
    stroke = "line", button = "input", buttonText = "ink", slider = "accent", sliderBg = "input", check = "accent", logo = "accent",
}

local DEFAULT = {
    bg = C(5, 6, 9);        side = C(3, 4, 7);       card = C(9, 11, 16);     line = C(30, 40, 64);   stroke = C(24, 32, 52);
    ink = C(246, 248, 252); dim = C(128, 144, 176);  accent = C(170, 243, 243); input = C(13, 17, 27);
    button = C(15, 22, 40); buttonText = C(246, 248, 252);
    slider = C(73, 159, 169); sliderBg = C(13, 17, 27); check = C(73, 159, 169); logo = C(152, 218, 226),
}

local function copyTheme(t)
    local out = {}
    for k, v in pairs(t) do out[k] = v end
    return out
end

Onyx.DefaultTheme = DEFAULT
Onyx.Themes = { default = DEFAULT, custom = copyTheme(DEFAULT) }
Onyx.ThemeTokens = THEME_TOKENS

-- Register an extra theme table; apply it with Window:SetTheme(key). Optional tokens fall back to related ones.
function Onyx.RegisterTheme(key, displayName, theme)
    for _, token in ipairs(CORE_TOKENS) do
        if theme[token] == nil then
            error("Onyx.RegisterTheme: theme '" .. tostring(key) .. "' is missing token '" .. token .. "'", 2)
        end
    end
    for token, from in pairs(FALLBACK) do
        if theme[token] == nil then theme[token] = theme[from] end
    end
    Onyx.Themes[key] = theme
end

-- ═══════════════════════════════════════
-- HELPERS
-- ═══════════════════════════════════════
local function make(class, props, parent)
    local inst = Instance.new(class)
    for k, v in pairs(props) do inst[k] = v end
    if parent then inst.Parent = parent end
    return inst
end

local function corner(inst, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r)
    c.Parent = inst
    return c
end

local function stroke(inst, col, th, tr)
    local s = Instance.new("UIStroke")
    s.Color = col
    s.Thickness = th or 1
    s.Transparency = tr or 0
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = inst
    return s
end

local function padding(inst, l, r, t, b)
    local p = Instance.new("UIPadding")
    p.PaddingLeft, p.PaddingRight = UDim.new(0, l or 0), UDim.new(0, r or 0)
    p.PaddingTop, p.PaddingBottom = UDim.new(0, t or 0), UDim.new(0, b or 0)
    p.Parent = inst
    return p
end

local function tw(inst, time, props, style, dir)
    local t = TweenService:Create(inst, TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
    t:Play()
    return t
end

local function guiParent()
    if gethui then
        local ok, container = pcall(gethui)
        if ok and container then return container end
    end
    local ok, coreGui = pcall(function() return game:GetService("CoreGui") end)
    if ok and coreGui then return coreGui end
    return lp:WaitForChild("PlayerGui")
end

local function safe(callback, ...)
    if type(callback) ~= "function" then return end
    local ok, err = pcall(callback, ...)
    if not ok then warn("[Onyx] callback error: " .. tostring(err)) end
end

local function T(s) return string.lower(tostring(s == nil and "" or s)) end

local function toHex(color)
    return string.format("%02X%02X%02X",
        math.floor(color.R * 255 + 0.5), math.floor(color.G * 255 + 0.5), math.floor(color.B * 255 + 0.5))
end
local function fromHex(text)
    if type(text) ~= "string" then return nil end
    local r, g, b = string.match(text, "^%s*#?(%x%x)(%x%x)(%x%x)%s*$")
    if not r then return nil end
    return C(tonumber(r, 16), tonumber(g, 16), tonumber(b, 16))
end
Onyx.ColorToHex, Onyx.HexToColor = toHex, fromHex

local fsOk = type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
    and type(isfolder) == "function" and type(makefolder) == "function"

-- layout constants (W / H / COL_W / WIDE_W are reassigned by the size sliders in Settings)
local W, H, SIDE, TOP, RAD = 760, 500, 126, 22, 4
local PAD, COL_GAP = 10, 10
local COL_W = (W - SIDE - PAD * 2 - COL_GAP) // 2
local WIDE_W = COL_W * 2 + COL_GAP
local ROW_GAP, CARD_HEAD, CARD_FOOT = 7, 16, 12

-- ═══════════════════════════════════════
-- WINDOW
-- ═══════════════════════════════════════
function Onyx:CreateWindow(opts)
    opts = opts or {}
    local cfg = {
        Id           = opts.Id or "OnyxHub",
        Intro        = opts.Intro ~= false,
        ToggleKey    = opts.ToggleKey or Enum.KeyCode.RightAlt,
        LoadedNotice = opts.LoadedNotice ~= false,
        OnUnload     = opts.OnUnload,
    }

    local Window = { Flags = {}, Alive = true, Tabs = {} }
    local function isCurrent() return Window.Alive end

    -- one live window per Id: re-running the script replaces the old one
    local env = (getgenv and getgenv()) or _G
    env.__OnyxWindows = env.__OnyxWindows or {}
    local previous = env.__OnyxWindows[cfg.Id]
    if previous and previous.Destroy then pcall(previous.Destroy, previous) end
    env.__OnyxWindows[cfg.Id] = Window

    local conns = {}
    local function connect(signal, callback)
        local c = signal:Connect(callback)
        table.insert(conns, c)
        return c
    end

    -- ── theme state ────────────────────────
    local live = Onyx.Themes.custom             -- the colors the user wants (edited in Settings)
    for k, v in pairs(DEFAULT) do live[k] = v end
    local cur = copyTheme(DEFAULT)              -- the colors currently drawn (tweens toward live)
    local currentTheme = "default"
    local bindings, refreshers, themeCallbacks = {}, {}, {}

    local function bind(inst, prop, token)
        inst[prop] = cur[token]
        table.insert(bindings, { inst, prop, token })
    end

    local function applyCur()
        for i = #bindings, 1, -1 do
            local b = bindings[i]
            if b[1].Parent == nil and not b[1]:IsDescendantOf(game) then
                table.remove(bindings, i)
            else
                b[1][b[2]] = cur[b[3]]
            end
        end
        for _, r in ipairs(refreshers) do r() end
    end

    local themeGen = 0
    local function tweenTheme()
        themeGen += 1
        local gen = themeGen
        local from = copyTheme(cur)
        local t0 = tick()
        task.spawn(function()
            while isCurrent() and gen == themeGen do
                local a = math.clamp((tick() - t0) / 0.3, 0, 1)
                local e = a * a * (3 - 2 * a)
                for k, tv in pairs(live) do cur[k] = from[k] and from[k]:Lerp(tv, e) or tv end
                applyCur()
                if a >= 1 then break end
                RunService.Heartbeat:Wait()
            end
        end)
    end

    local function notifyTheme()
        for _, f in ipairs(themeCallbacks) do safe(f, currentTheme) end
    end

    -- ── theme files ────────────────────────
    local ROOT = cfg.Id
    local TDIR = ROOT .. "/themes"
    local CURRENT = ROOT .. "/theme_current.json"

    local function ensureDirs()
        if not fsOk then return false end
        pcall(function()
            if not isfolder(ROOT) then makefolder(ROOT) end
            if not isfolder(TDIR) then makefolder(TDIR) end
        end)
        return true
    end
    local function encodeColors()
        local colors = {}
        for _, tk in ipairs(THEME_TOKENS) do colors[tk] = toHex(live[tk]) end
        return colors
    end
    local function decodeColors(t)
        if type(t) ~= "table" then return nil end
        local out, n = {}, 0
        for _, tk in ipairs(THEME_TOKENS) do
            local c = fromHex(t[tk])
            if c then out[tk] = c; n += 1 end
        end
        return n > 0 and out or nil
    end
    local function writeJson(path, data)
        if not ensureDirs() then return false end
        return (pcall(function() writefile(path, HttpService:JSONEncode(data)) end))
    end
    local function readJson(path)
        if not fsOk then return nil end
        local ok, raw = pcall(function() if isfile(path) then return readfile(path) end end)
        if not ok or type(raw) ~= "string" then return nil end
        local ok2, data = pcall(function() return HttpService:JSONDecode(raw) end)
        return (ok2 and type(data) == "table") and data or nil
    end
    local function cleanName(s)
        s = string.gsub(tostring(s or ""), "[^%w _%-]", "")
        s = string.match(s, "^%s*(.-)%s*$") or ""
        return string.sub(s, 1, 32)
    end
    local function themePath(name) return TDIR .. "/" .. name .. ".json" end
    local function listThemes()
        local names = {}
        if not (fsOk and type(listfiles) == "function") then return names end
        ensureDirs()
        local ok, files = pcall(listfiles, TDIR)
        if ok and type(files) == "table" then
            for _, f in ipairs(files) do
                local n = string.match(tostring(f), "([^/\\]+)%.json$")
                if n then names[#names + 1] = n end
            end
        end
        table.sort(names, function(a, b) return string.lower(a) < string.lower(b) end)
        return names
    end

    local autoload = true
    local saveQueued = false
    local function writeCurrent()
        saveQueued = false
        writeJson(CURRENT, { version = 1, auto = autoload, colors = encodeColors() })
    end
    local function queueCurrentSave()
        if saveQueued or not fsOk then return end
        saveQueued = true
        task.delay(0.6, function()
            if saveQueued then writeCurrent() end
        end)
    end

    -- autoload the last colors before any widget exists
    do
        local saved = readJson(CURRENT)
        if saved then
            autoload = saved.auto ~= false
            local colors = autoload and decodeColors(saved.colors)
            if colors then
                for tk, col in pairs(colors) do live[tk] = col; cur[tk] = col end
                currentTheme = "custom"
            end
        end
    end

    local pickers = {}
    local function setColors(colors, silent)
        for tk, col in pairs(colors) do
            if typeof(col) == "Color3" and DEFAULT[tk] ~= nil then live[tk] = col end
        end
        currentTheme = "custom"
        tweenTheme()
        for tk, ctl in pairs(pickers) do ctl:Set(live[tk], true) end
        if not silent then queueCurrentSave() end
        notifyTheme()
    end
    local function resetDefault()
        setColors(copyTheme(DEFAULT))
        currentTheme = "default"
        notifyTheme()
    end

    local function makeDraggable(handle, frame)
        local dragging, dragStart, startPos = false, nil, nil
        connect(handle.InputBegan, function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
                dragging, dragStart, startPos = true, input.Position, frame.Position
                local c; c = input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End then
                        dragging = false
                        c:Disconnect()
                    end
                end)
            end
        end)
        connect(UserInputService.InputChanged, function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
                local d = input.Position - dragStart
                frame.Position = UDim2.new(
                    startPos.X.Scale, startPos.X.Offset + d.X,
                    startPos.Y.Scale, startPos.Y.Offset + d.Y
                )
            end
        end)
    end

    -- small drawn icons (no assets needed)
    local function hamburger(parent)
        for i = 0, 2 do
            local l = make("Frame", {
                Size = UDim2.fromOffset(9, 1); Position = UDim2.new(1, -16, 0.5, -4 + i * 3.5); BorderSizePixel = 0;
            }, parent)
            bind(l, "BackgroundColor3", "dim")
        end
    end

    local function gearIcon(parent, callback)
        local btn = make("TextButton", {
            Size = UDim2.fromOffset(16, 16); Position = UDim2.new(1, -16, 0.5, -8);
            BackgroundTransparency = 1; Text = ""; AutoButtonColor = false; ZIndex = 3;
        }, parent)
        local ring = make("Frame", {
            Size = UDim2.fromOffset(10, 10); Position = UDim2.fromOffset(3, 3); BackgroundTransparency = 1; BorderSizePixel = 0; ZIndex = 3;
        }, btn)
        corner(ring, 5)
        local st = stroke(ring, cur.dim, 2)
        bind(st, "Color", "dim")
        local hub = make("Frame", {
            Size = UDim2.fromOffset(4, 4); Position = UDim2.fromOffset(6, 6); BorderSizePixel = 0; ZIndex = 3;
        }, btn)
        corner(hub, 2)
        bind(hub, "BackgroundColor3", "dim")
        connect(btn.MouseEnter, function() tw(btn, 0.25, { Rotation = 90 }) end)
        connect(btn.MouseLeave, function() tw(btn, 0.25, { Rotation = 0 }) end)
        connect(btn.MouseButton1Click, function() safe(callback) end)
        return btn
    end

    -- ── drawn logo: two counter-rotating squares around a pulsing dot ──
    local logos = {}
    local function buildLogo(parent, size, pos)
        local holder = make("Frame", {
            Size = UDim2.fromOffset(size, size); Position = pos; BackgroundTransparency = 1; BorderSizePixel = 0;
        }, parent)
        local outer = make("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5); Position = UDim2.fromScale(0.5, 0.5); Size = UDim2.fromScale(0.7, 0.7);
            BackgroundTransparency = 1; BorderSizePixel = 0; Rotation = 45;
        }, holder)
        corner(outer, math.max(2, size * 0.1))
        bind(stroke(outer, cur.logo, math.max(1.5, size / 15)), "Color", "logo")
        local inner = make("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5); Position = UDim2.fromScale(0.5, 0.5); Size = UDim2.fromScale(0.42, 0.42);
            BackgroundColor3 = WHITE; BorderSizePixel = 0; Rotation = 45;
        }, holder)
        corner(inner, math.max(2, size * 0.07))
        local grad = make("UIGradient", { Rotation = 45 }, inner)
        local function paintGrad() grad.Color = ColorSequence.new(cur.logo, cur.ink) end
        paintGrad()
        table.insert(refreshers, paintGrad)
        local dot = make("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5); Position = UDim2.fromScale(0.5, 0.5); Size = UDim2.fromScale(0.12, 0.12); BorderSizePixel = 0;
        }, holder)
        corner(dot, 99)
        bind(dot, "BackgroundColor3", "bg")
        logos[#logos + 1] = { outer = outer, inner = inner, dot = dot }
        return holder
    end

    -- ═══════════════════════════════════════
    -- SCREEN GUI + MAIN FRAME
    -- ═══════════════════════════════════════
    local ScreenGui = make("ScreenGui", {
        Name = "OnyxGui"; ResetOnSpawn = false; ZIndexBehavior = Enum.ZIndexBehavior.Sibling; IgnoreGuiInset = true;
    }, guiParent())

    local MainFrame = make("CanvasGroup", {
        Name = "Window"; AnchorPoint = Vector2.new(0.5, 0.5); Size = UDim2.fromOffset(W, H);
        Position = UDim2.fromScale(0.5, 0.5); BorderSizePixel = 0; Active = true;
    }, ScreenGui)
    bind(MainFrame, "BackgroundColor3", "bg")
    corner(MainFrame, RAD)
    bind(stroke(MainFrame, cur.stroke, 1), "Color", "stroke")

    local uiScale = make("UIScale", { Scale = 1 }, MainFrame)

    local shown, showGen, introDone = true, 0, false
    local function setShown(show)
        if show == shown then return end
        shown = show
        showGen += 1
        local gen = showGen
        if show then MainFrame.Visible = true end
        local info = TweenInfo.new(0.2, Enum.EasingStyle.Quad)
        TweenService:Create(MainFrame, info, { GroupTransparency = show and 0 or 1 }):Play()
        TweenService:Create(uiScale, TweenInfo.new(0.25, show and BACK or Enum.EasingStyle.Quad), { Scale = show and 1 or 0.94 }):Play()
        if not show then
            task.delay(0.22, function()
                if gen == showGen and isCurrent() then MainFrame.Visible = false end
            end)
        end
    end

    -- ── sidebar ────────────────────────────
    local Side = make("Frame", { Name = "Sidebar"; Size = UDim2.new(0, SIDE, 1, 0); BorderSizePixel = 0 }, MainFrame)
    bind(Side, "BackgroundColor3", "side")
    local SideLine = make("Frame", { Size = UDim2.new(0, 1, 1, 0); Position = UDim2.new(1, -1, 0, 0); BorderSizePixel = 0 }, Side)
    bind(SideLine, "BackgroundColor3", "stroke")

    local nameA, nameB = string.match(HUB_NAME, "^(%S+)%s*(.*)$")
    local mainLogo = buildLogo(Side, 38, UDim2.fromOffset(10, 11))
    local logoA = make("TextLabel", {
        Size = UDim2.fromOffset(70, 16); Position = UDim2.fromOffset(52, 15); BackgroundTransparency = 1;
        Text = T(nameA or HUB_NAME); Font = FONT_B; TextSize = 14; TextXAlignment = Enum.TextXAlignment.Left;
    }, Side)
    bind(logoA, "TextColor3", "ink")
    local logoB = make("TextLabel", {
        Size = UDim2.fromOffset(70, 14); Position = UDim2.fromOffset(52, 30); BackgroundTransparency = 1;
        Text = T(nameB or ""); Font = FONT; TextSize = 12; TextXAlignment = Enum.TextXAlignment.Left;
    }, Side)
    bind(logoB, "TextColor3", "accent")

    local statusLbl = make("TextLabel", {
        Size = UDim2.fromOffset(SIDE - 24, 14); Position = UDim2.new(0, 14, 1, -46); BackgroundTransparency = 1;
        Text = "ready"; TextColor3 = Onyx.Colors.Ok; Font = FONT; TextSize = 11; TextXAlignment = Enum.TextXAlignment.Left;
    }, Side)
    local creditLbl = make("TextLabel", {
        Size = UDim2.fromOffset(SIDE - 24, 14); Position = UDim2.new(0, 14, 1, -28); BackgroundTransparency = 1;
        Text = "by " .. HUB_CREDIT; Font = FONT; TextSize = 11; TextXAlignment = Enum.TextXAlignment.Left;
    }, Side)
    bind(creditLbl, "TextColor3", "dim")

    local NAV_TOP = 62
    local NavScroll = make("ScrollingFrame", {
        Name = "Nav"; Size = UDim2.new(0, SIDE - 1, 1, -(NAV_TOP + 54)); Position = UDim2.fromOffset(0, NAV_TOP);
        BackgroundTransparency = 1; BorderSizePixel = 0; ScrollBarThickness = 2; CanvasSize = UDim2.new();
        AutomaticCanvasSize = Enum.AutomaticSize.Y; ScrollingDirection = Enum.ScrollingDirection.Y;
        ElasticBehavior = Enum.ElasticBehavior.Never;
    }, Side)
    bind(NavScroll, "ScrollBarImageColor3", "accent")
    padding(NavScroll, 14, 6, 0, 4)
    do
        local l = Instance.new("UIListLayout")
        l.Padding = UDim.new(0, 2)
        l.SortOrder = Enum.SortOrder.LayoutOrder
        l.Parent = NavScroll
    end

    -- logo animation
    connect(RunService.Heartbeat, function()
        if not shown then return end
        local t = os.clock()
        for _, l in ipairs(logos) do
            if l.outer.Parent then
                l.outer.Rotation = 45 + (t * 18) % 360
                l.inner.Rotation = 45 - (t * 30) % 360
                local s = 0.12 + 0.025 * math.sin(t * 2.4)
                l.dot.Size = UDim2.fromScale(s, s)
            end
        end
    end)

    -- ── top strip (drag + close) ───────────
    local TopBar = make("Frame", {
        Name = "TopBar"; Size = UDim2.new(1, -SIDE, 0, TOP); Position = UDim2.fromOffset(SIDE, 0);
        BackgroundTransparency = 1; BorderSizePixel = 0;
    }, MainFrame)
    local CloseBtn = make("TextButton", {
        Size = UDim2.fromOffset(22, 18); Position = UDim2.new(1, -26, 0, 4); BackgroundTransparency = 1;
        Text = "x"; Font = FONT_B; TextSize = 12; AutoButtonColor = false;
    }, TopBar)
    bind(CloseBtn, "TextColor3", "dim")
    connect(CloseBtn.MouseEnter, function() tw(CloseBtn, 0.12, { TextColor3 = Onyx.Colors.Bad }) end)
    connect(CloseBtn.MouseLeave, function() tw(CloseBtn, 0.12, { TextColor3 = cur.dim }) end)

    -- ── toast ──────────────────────────────
    local TOAST_HIDDEN = UDim2.new(0.5, 0, 0, -60)
    local TOAST_SHOWN  = UDim2.new(0.5, 0, 0, 18)
    local Toast = make("Frame", {
        Name = "Toast"; AnchorPoint = Vector2.new(0.5, 0); Size = UDim2.fromOffset(250, 44);
        Position = TOAST_HIDDEN; BorderSizePixel = 0;
    }, ScreenGui)
    bind(Toast, "BackgroundColor3", "card")
    corner(Toast, 3)
    bind(stroke(Toast, cur.line, 1), "Color", "line")
    local toastBar = make("Frame", { Size = UDim2.fromOffset(2, 24); Position = UDim2.fromOffset(9, 9); BorderSizePixel = 0 }, Toast)
    bind(toastBar, "BackgroundColor3", "accent")
    local toastTitle = make("TextLabel", {
        Size = UDim2.fromOffset(222, 16); Position = UDim2.fromOffset(20, 6); BackgroundTransparency = 1; Text = "";
        Font = FONT_B; TextSize = 12; TextXAlignment = Enum.TextXAlignment.Left; TextTruncate = Enum.TextTruncate.AtEnd;
    }, Toast)
    bind(toastTitle, "TextColor3", "ink")
    local toastBody = make("TextLabel", {
        Size = UDim2.fromOffset(222, 14); Position = UDim2.fromOffset(20, 22); BackgroundTransparency = 1; Text = "";
        Font = FONT; TextSize = 11; TextXAlignment = Enum.TextXAlignment.Left; TextTruncate = Enum.TextTruncate.AtEnd;
    }, Toast)
    bind(toastBody, "TextColor3", "dim")
    local toastProg = make("Frame", { Size = UDim2.fromOffset(0, 2); Position = UDim2.new(0, 0, 1, -2); BorderSizePixel = 0 }, Toast)
    bind(toastProg, "BackgroundColor3", "accent")

    local toastGen = 0
    function Window:Notify(title, body, duration)
        if not isCurrent() then return end
        duration = duration or 2
        toastGen += 1
        local gen = toastGen
        toastTitle.Text = T(title)
        toastBody.Text = T(body)
        toastProg.Size = UDim2.new(1, 0, 0, 2)
        tw(Toast, 0.35, { Position = TOAST_SHOWN }, BACK)
        tw(toastProg, duration, { Size = UDim2.new(0, 0, 0, 2) }, Enum.EasingStyle.Linear)
        task.delay(duration, function()
            if gen ~= toastGen or not isCurrent() then return end
            tw(Toast, 0.25, { Position = TOAST_HIDDEN }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        end)
    end

    -- ═══════════════════════════════════════
    -- TABS + CARDS
    -- ═══════════════════════════════════════
    local Tab, Card = {}, {}
    Tab.__index, Card.__index = Tab, Card

    local Pages = make("Frame", {
        Size = UDim2.new(1, -SIDE, 1, -TOP); Position = UDim2.fromOffset(SIDE, TOP);
        BackgroundTransparency = 1; BorderSizePixel = 0; ClipsDescendants = true;
    }, MainFrame)

    local allTabs, userTabs, builtins = {}, {}, {}
    local headers = {}
    local activeTab
    local layoutNav

    local function paintNav()
        for _, t in ipairs(allTabs) do
            local on = (t == activeTab)
            t.Nav.TextColor3 = on and cur.ink or cur.dim
            t.Nav.Font = on and FONT_B or FONT
            t.Bar.Visible = on
        end
    end
    table.insert(refreshers, paintNav)

    local function revealNav(tab)
        local view = NavScroll.AbsoluteWindowSize.Y
        if view <= 0 or not tab.Nav.Parent then return end
        local top = tab.Nav.AbsolutePosition.Y - NavScroll.AbsolutePosition.Y + NavScroll.CanvasPosition.Y
        local bottom = top + tab.Nav.AbsoluteSize.Y
        local y = NavScroll.CanvasPosition.Y
        if top < y then y = top - 2 elseif bottom > y + view then y = bottom - view + 2 end
        NavScroll.CanvasPosition = Vector2.new(0, math.max(y, 0))
    end

    local function selectTab(tab)
        if activeTab == tab then paintNav(); return end
        activeTab = tab
        for _, t in ipairs(allTabs) do
            if t ~= tab then t.Group.Visible = false end
        end
        tab.Group.Visible = true
        if introDone then
            tab.Group.GroupTransparency = 1
            tab.Group.Position = UDim2.fromOffset(0, 12)
            tw(tab.Group, 0.28, { GroupTransparency = 0, Position = UDim2.new() }, QUINT)
            tab.Bar.Size = UDim2.fromOffset(2, 0)
            tw(tab.Bar, 0.22, { Size = UDim2.fromOffset(2, 12) }, BACK)
        else
            tab.Group.GroupTransparency = 0
            tab.Group.Position = UDim2.new()
            tab.Bar.Size = UDim2.fromOffset(2, 12)
        end
        paintNav()
        revealNav(tab)
    end

    local function getHeader(name)
        if headers[name] then return headers[name] end
        local h = make("Frame", { Size = UDim2.new(1, 0, 0, 28); BackgroundTransparency = 1; BorderSizePixel = 0 }, NavScroll)
        local l = make("TextLabel", {
            Size = UDim2.new(1, 0, 0, 16); Position = UDim2.fromOffset(4, 8); BackgroundTransparency = 1;
            Text = T(name); Font = FONT_B; TextSize = 12; TextXAlignment = Enum.TextXAlignment.Left;
        }, h)
        bind(l, "TextColor3", "ink")
        local u = make("Frame", { Size = UDim2.fromOffset(66, 1); Position = UDim2.fromOffset(4, 25); BorderSizePixel = 0 }, h)
        bind(u, "BackgroundColor3", "accent")
        headers[name] = h
        return h
    end

    -- sections appear in the order their first tab was added; Settings/Credits sit in "config" at the bottom
    layoutNav = function()
        local order, groups = {}, {}
        local function put(tab)
            if not groups[tab.Section] then groups[tab.Section] = {}; table.insert(order, tab.Section) end
            table.insert(groups[tab.Section], tab)
        end
        for _, t in ipairs(userTabs) do put(t) end
        for _, t in ipairs(builtins) do put(t) end

        local used, n = {}, 0
        for _, section in ipairs(order) do
            used[section] = true
            n += 1
            getHeader(section).LayoutOrder = n
            for _, t in ipairs(groups[section]) do
                n += 1
                t.Nav.LayoutOrder = n
            end
        end
        for name, h in pairs(headers) do
            if not used[name] then h:Destroy(); headers[name] = nil end
        end
    end

    local function createTab(name, section, builtin)
        local group = make("CanvasGroup", {
            Size = UDim2.fromScale(1, 1); BackgroundTransparency = 1; BorderSizePixel = 0; Visible = false;
        }, Pages)
        local page = make("ScrollingFrame", {
            Size = UDim2.fromScale(1, 1); BackgroundTransparency = 1; BorderSizePixel = 0;
            ScrollBarThickness = 2; CanvasSize = UDim2.new(); ScrollingDirection = Enum.ScrollingDirection.Y;
        }, group)
        bind(page, "ScrollBarImageColor3", "accent")

        local nav = make("TextButton", {
            Size = UDim2.new(1, 0, 0, 22); BackgroundTransparency = 1; BorderSizePixel = 0; Text = T(name);
            Font = FONT; TextSize = 12; TextXAlignment = Enum.TextXAlignment.Left; AutoButtonColor = false;
        }, NavScroll)
        local navPad = padding(nav, 8, 0, 0, 0)
        local bar = make("Frame", {
            Size = UDim2.fromOffset(2, 12); Position = UDim2.new(0, 0, 0.5, -6); AnchorPoint = Vector2.new(0, 0);
            BorderSizePixel = 0; Visible = false;
        }, nav)
        bind(bar, "BackgroundColor3", "accent")

        local tab = setmetatable({
            Name = tostring(name), Section = tostring(section or "main"), Group = group, Page = page, Nav = nav, Bar = bar,
            Cards = {}, Builtin = builtin == true,
        }, Tab)
        table.insert(allTabs, tab)
        connect(nav.MouseButton1Click, function() selectTab(tab) end)
        connect(nav.MouseEnter, function()
            if activeTab ~= tab then
                nav.TextColor3 = cur.ink
                tw(navPad, 0.15, { PaddingLeft = UDim.new(0, 12) })
            end
        end)
        connect(nav.MouseLeave, function()
            paintNav()
            tw(navPad, 0.15, { PaddingLeft = UDim.new(0, 8) })
        end)
        return tab
    end

    function Card:_height() return CARD_HEAD + self.BodyH + CARD_FOOT end

    function Tab:_relayout()
        if not Window.Alive or self.Removed then return end
        local colY = { Left = PAD, Right = PAD }
        for _, c in ipairs(self.Cards) do
            if c.Column ~= "Wide" then
                local x = (c.Column == "Left") and PAD or (PAD + COL_W + COL_GAP)
                local h = c:_height()
                c.Frame.Position = UDim2.fromOffset(x, colY[c.Column])
                c.Frame.Size = UDim2.fromOffset(COL_W, h)
                c.Body.Size = UDim2.new(1, -20, 0, c.BodyH)
                colY[c.Column] += h + COL_GAP
            end
        end
        local y = math.max(colY.Left, colY.Right)
        for _, c in ipairs(self.Cards) do
            if c.Column == "Wide" then
                local h = c:_height()
                c.Frame.Position = UDim2.fromOffset(PAD, y)
                c.Frame.Size = UDim2.fromOffset(WIDE_W, h)
                c.Body.Size = UDim2.new(1, -20, 0, c.BodyH)
                y += h + COL_GAP
            end
        end
        self.Page.CanvasSize = UDim2.fromOffset(0, y + 2)
    end

    local function columnHeight(tab, col)
        local total = 0
        for _, c in ipairs(tab.Cards) do
            if c.Column == col then total += c:_height() + COL_GAP end
        end
        return total
    end

    function Tab:AddCard(o)
        o = o or {}
        local col = o.Column
        if col ~= "Left" and col ~= "Right" and col ~= "Wide" then
            col = (columnHeight(self, "Left") <= columnHeight(self, "Right")) and "Left" or "Right"
        end

        local frame = make("Frame", { Size = UDim2.fromOffset(COL_W, 40); BorderSizePixel = 0 }, self.Page)
        bind(frame, "BackgroundColor3", "card")
        corner(frame, 3)
        bind(stroke(frame, cur.line, 1), "Color", "line")

        -- title sits on the border, background matches the card so the line is cut behind it
        local title = make("TextLabel", {
            Size = UDim2.fromOffset(0, 14); Position = UDim2.fromOffset(8, -8); AutomaticSize = Enum.AutomaticSize.X;
            BorderSizePixel = 0; Text = T(o.Title); Font = FONT; TextSize = 11; ZIndex = 2;
        }, frame)
        bind(title, "BackgroundColor3", "card")
        bind(title, "TextColor3", "accent")
        padding(title, 4, 4, 0, 0)

        local body = make("Frame", {
            Size = UDim2.new(1, -20, 0, 0); Position = UDim2.fromOffset(10, CARD_HEAD);
            BackgroundTransparency = 1; BorderSizePixel = 0;
        }, frame)
        local lay = Instance.new("UIListLayout")
        lay.Padding = UDim.new(0, ROW_GAP)
        lay.SortOrder = Enum.SortOrder.LayoutOrder
        lay.Parent = body

        local card = setmetatable({ Tab = self, Frame = frame, Body = body, Column = col, Count = 0, BodyH = 0 }, Card)
        table.insert(self.Cards, card)
        connect(lay:GetPropertyChangedSignal("AbsoluteContentSize"), function()
            card.BodyH = lay.AbsoluteContentSize.Y
            self:_relayout()
        end)
        self:_relayout()
        return card
    end

    function Card:Remove()
        local idx = table.find(self.Tab.Cards, self)
        if idx then table.remove(self.Tab.Cards, idx) end
        self.Frame:Destroy()
        self.Tab:_relayout()
    end

    function Card:_row(height)
        self.Count += 1
        return make("Frame", {
            Size = UDim2.new(1, 0, 0, height); BackgroundTransparency = 1; BorderSizePixel = 0; LayoutOrder = self.Count;
        }, self.Body)
    end

    local function rowLabel(row, text, rightGap, y, h)
        local l = make("TextLabel", {
            Size = UDim2.new(1, -(rightGap or 0), 0, h or 18); Position = UDim2.fromOffset(0, y or 0); BackgroundTransparency = 1;
            Text = T(text); Font = FONT; TextSize = 11; TextXAlignment = Enum.TextXAlignment.Left; TextTruncate = Enum.TextTruncate.AtEnd;
        }, row)
        bind(l, "TextColor3", "ink")
        return l
    end

    local function inputBox(parent, class, props)
        props.BorderSizePixel = 0
        local b = make(class, props, parent)
        bind(b, "BackgroundColor3", "input")
        bind(b, "TextColor3", "ink")
        local st = stroke(b, cur.line, 1)
        bind(st, "Color", "line")
        return b, st
    end

    function Card:AddToggle(o)
        o = o or {}
        local row = self:_row(18)
        local box = make("Frame", { Size = UDim2.fromOffset(12, 12); Position = UDim2.fromOffset(0, 3); BorderSizePixel = 0 }, row)
        corner(box, 3)
        local bst = stroke(box, cur.line, 1)
        bind(bst, "Color", "line")
        local mark = make("TextLabel", {
            Size = UDim2.fromScale(1, 1); BackgroundTransparency = 1; Text = "✓"; Font = FONT_B; TextSize = 11; TextTransparency = 1;
        }, box)
        bind(mark, "TextColor3", "buttonText")
        local mscale = make("UIScale", { Scale = 0.4 }, mark)
        local label = rowLabel(row, o.Label, o.Gear and 38 or 22, 0, 18)
        label.Position = UDim2.fromOffset(20, 0)

        local state = o.Default == true
        if o.Flag then Window.Flags[o.Flag] = state end
        local function paint(animate)
            local bg = state and cur.check or cur.input
            if animate then
                tw(box, 0.16, { BackgroundColor3 = bg })
                tw(mark, 0.16, { TextTransparency = state and 0 or 1 })
                tw(mscale, 0.22, { Scale = state and 1 or 0.4 }, BACK)
            else
                box.BackgroundColor3 = bg
                mark.TextTransparency = state and 0 or 1
                mscale.Scale = state and 1 or 0.4
            end
        end
        paint(false)
        table.insert(refreshers, function() paint(false) end)

        local ctl = {}
        function ctl:Get() return state end
        function ctl:Set(value, silent)
            value = value and true or false
            if value == state then return end
            state = value
            paint(true)
            if o.Flag then Window.Flags[o.Flag] = state end
            if not silent then safe(o.Callback, state) end
        end

        local btn = make("TextButton", {
            Size = UDim2.new(1, o.Gear and -22 or 0, 1, 0); BackgroundTransparency = 1; Text = ""; ZIndex = 2;
        }, row)
        connect(btn.MouseButton1Click, function() ctl:Set(not state) end)
        connect(btn.MouseEnter, function() tw(bst, 0.12, { Color = cur.accent }) end)
        connect(btn.MouseLeave, function() tw(bst, 0.12, { Color = cur.line }) end)
        if o.Gear then gearIcon(row, o.Gear) end
        return ctl
    end

    function Card:AddSlider(o)
        o = o or {}
        local lo, hi = o.Min or 0, o.Max or 100
        local inc = (o.Increment and o.Increment > 0) and o.Increment or 1
        local function fix(v)
            v = math.clamp(v, lo, hi)
            v = math.floor((v - lo) / inc + 0.5) * inc + lo
            return tonumber(string.format("%.6g", math.clamp(v, lo, hi)))
        end
        local value = fix(tonumber(o.Default) or lo)
        local function fmt(v)
            if o.Format then return tostring(o.Format(v)) end
            return tostring(v) .. (o.Suffix or "")
        end
        if o.Flag then Window.Flags[o.Flag] = value end

        local row = self:_row(28)
        local label = rowLabel(row, "", 0, 0, 14)
        local bar = make("Frame", { Size = UDim2.new(1, 0, 0, 8); Position = UDim2.fromOffset(0, 18); BorderSizePixel = 0 }, row)
        bind(bar, "BackgroundColor3", "sliderBg")
        corner(bar, 4)
        bind(stroke(bar, cur.line, 1), "Color", "line")
        local fill = make("Frame", { Size = UDim2.fromScale(0, 1); BorderSizePixel = 0 }, bar)
        bind(fill, "BackgroundColor3", "slider")
        corner(fill, 4)
        local knob = make("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5); Size = UDim2.fromOffset(8, 8); Position = UDim2.fromScale(0, 0.5);
            BorderSizePixel = 0; ZIndex = 2;
        }, bar)
        bind(knob, "BackgroundColor3", "ink")
        corner(knob, 6)

        local ctl = {}
        local function paint(animate)
            local alpha = (hi > lo) and (value - lo) / (hi - lo) or 0
            if animate then
                tw(fill, 0.08, { Size = UDim2.fromScale(alpha, 1) })
                tw(knob, 0.08, { Position = UDim2.fromScale(alpha, 0.5) })
            else
                fill.Size = UDim2.fromScale(alpha, 1)
                knob.Position = UDim2.fromScale(alpha, 0.5)
            end
            label.Text = T(o.Label) .. " | " .. T(fmt(value))
        end
        paint(false)
        function ctl:Get() return value end
        function ctl:Set(v, silent)
            v = tonumber(v)
            if not v or v ~= v then return end
            v = fix(v)
            if v == value then return end
            value = v
            paint(true)
            if o.Flag then Window.Flags[o.Flag] = value end
            if not silent then safe(o.Callback, value) end
        end

        local hit = make("TextButton", {
            Size = UDim2.new(1, 0, 0, 16); Position = UDim2.fromOffset(0, 13); BackgroundTransparency = 1; Text = ""; ZIndex = 3;
        }, row)
        local dragging, hovering = false, false
        local function knobSize()
            local s = (dragging or hovering) and 11 or 8
            tw(knob, 0.12, { Size = UDim2.fromOffset(s, s) })
        end
        local function fromX(x)
            local w = bar.AbsoluteSize.X
            if w <= 0 then return end
            ctl:Set(lo + (hi - lo) * math.clamp((x - bar.AbsolutePosition.X) / w, 0, 1))
        end
        connect(hit.MouseEnter, function() hovering = true; knobSize() end)
        connect(hit.MouseLeave, function() hovering = false; knobSize() end)
        connect(hit.InputBegan, function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                knobSize()
                fromX(input.Position.X)
            end
        end)
        connect(UserInputService.InputChanged, function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                fromX(input.Position.X)
            end
        end)
        connect(UserInputService.InputEnded, function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
                dragging = false
                knobSize()
            end
        end)
        return ctl
    end

    function Card:AddDropdown(o)
        o = o or {}
        local options = o.Options or {}
        local multi = o.Multi == true
        local ITEM, MAXV, CLOSED = 20, 6, 40

        local row = self:_row(CLOSED)
        rowLabel(row, o.Label, 0, 0, 14).TextColor3 = cur.dim
        local box = make("TextButton", {
            Size = UDim2.new(1, 0, 0, 22); Position = UDim2.fromOffset(0, 16); Text = ""; AutoButtonColor = false;
        }, row)
        bind(box, "BackgroundColor3", "input")
        corner(box, 3)
        local boxStroke = stroke(box, cur.line, 1)
        bind(boxStroke, "Color", "line")
        local valLbl = make("TextLabel", {
            Size = UDim2.new(1, -28, 1, 0); Position = UDim2.fromOffset(7, 0); BackgroundTransparency = 1;
            Font = FONT; TextSize = 11; TextXAlignment = Enum.TextXAlignment.Left; TextTruncate = Enum.TextTruncate.AtEnd;
        }, box)
        bind(valLbl, "TextColor3", "ink")
        hamburger(box)
        connect(box.MouseEnter, function() tw(boxStroke, 0.12, { Color = cur.accent }) end)
        connect(box.MouseLeave, function() tw(boxStroke, 0.12, { Color = cur.line }) end)

        local list = make("ScrollingFrame", {
            Position = UDim2.fromOffset(0, CLOSED); Size = UDim2.new(1, 0, 0, 0); BorderSizePixel = 0; Visible = false;
            ScrollBarThickness = 2; CanvasSize = UDim2.new(); AutomaticCanvasSize = Enum.AutomaticSize.Y; ZIndex = 5;
        }, row)
        bind(list, "BackgroundColor3", "input")
        bind(list, "ScrollBarImageColor3", "accent")
        bind(stroke(list, cur.line, 1), "Color", "line")
        do
            local l = Instance.new("UIListLayout")
            l.SortOrder = Enum.SortOrder.LayoutOrder
            l.Parent = list
        end

        local selected, single = {}, nil
        local items = {}

        local function has(v) if multi then return selected[v] == true end return single == v end
        local function display()
            if multi then
                local t = {}
                for _, op in ipairs(options) do if selected[op] then t[#t + 1] = T(op) end end
                return #t > 0 and table.concat(t, ", ") or "none"
            end
            return single and T(single) or "none"
        end
        local function value()
            if multi then
                local t = {}
                for _, op in ipairs(options) do if selected[op] then t[#t + 1] = op end end
                return t
            end
            return single
        end
        local function paintItems()
            for _, it in ipairs(items) do it.TextColor3 = has(it:GetAttribute("op")) and cur.accent or cur.ink end
            valLbl.Text = display()
        end
        table.insert(refreshers, paintItems)

        local isOpen = false
        local function setOpen(v)
            isOpen = v
            local h = math.min(#options, MAXV) * ITEM
            if v then
                list.Visible = true
                list.Size = UDim2.new(1, 0, 0, 0)
                tw(list, 0.18, { Size = UDim2.new(1, 0, 0, h) }, QUINT)
                tw(row, 0.18, { Size = UDim2.new(1, 0, 0, CLOSED + h + 2) }, QUINT)
            else
                tw(list, 0.12, { Size = UDim2.new(1, 0, 0, 0) })
                tw(row, 0.12, { Size = UDim2.new(1, 0, 0, CLOSED) })
                task.delay(0.13, function() if not isOpen then list.Visible = false end end)
            end
        end

        local ctl = {}
        local function commit(silent)
            paintItems()
            if o.Flag then Window.Flags[o.Flag] = value() end
            if not silent then safe(o.Callback, value()) end
        end

        local function build()
            for _, it in ipairs(items) do it:Destroy() end
            items = {}
            for i, op in ipairs(options) do
                local b = make("TextButton", {
                    Size = UDim2.new(1, 0, 0, ITEM); BackgroundTransparency = 1; BorderSizePixel = 0; Text = T(op);
                    Font = FONT; TextSize = 11; TextXAlignment = Enum.TextXAlignment.Left; AutoButtonColor = false;
                    LayoutOrder = i; ZIndex = 6;
                }, list)
                b:SetAttribute("op", op)
                local bp = padding(b, 7, 0, 0, 0)
                connect(b.MouseEnter, function() tw(bp, 0.12, { PaddingLeft = UDim.new(0, 11) }) end)
                connect(b.MouseLeave, function() tw(bp, 0.12, { PaddingLeft = UDim.new(0, 7) }) end)
                connect(b.MouseButton1Click, function()
                    if multi then
                        selected[op] = (not selected[op]) or nil
                    else
                        single = op
                        setOpen(false)
                    end
                    commit(false)
                end)
                items[#items + 1] = b
            end
            if isOpen then setOpen(true) end
            paintItems()
        end

        if multi then
            if type(o.Default) == "table" then
                for _, v in ipairs(o.Default) do selected[v] = true end
            end
        else
            local d = o.Default
            if type(d) == "number" then d = options[d] end
            single = (d ~= nil and table.find(options, d)) and d or options[1]
        end
        build()
        if o.Flag then Window.Flags[o.Flag] = value() end

        function ctl:Get() return value() end
        function ctl:Set(v, silent)
            if multi then
                selected = {}
                for _, x in ipairs(type(v) == "table" and v or { v }) do
                    if table.find(options, x) then selected[x] = true end
                end
            else
                if type(v) == "number" then v = options[v] end
                if v == nil or not table.find(options, v) then return end
                single = v
            end
            commit(silent)
        end
        function ctl:SetOptions(list2)
            options = list2 or {}
            if multi then
                for k in pairs(selected) do if not table.find(options, k) then selected[k] = nil end end
            elseif not (single and table.find(options, single)) then
                single = options[1]
            end
            build()
            commit(true)
        end
        connect(box.MouseButton1Click, function() setOpen(not isOpen) end)
        return ctl
    end

    function Card:AddInput(o)
        o = o or {}
        local row = self:_row(40)
        rowLabel(row, o.Label, 0, 0, 14).TextColor3 = cur.dim
        local value = o.Default ~= nil and o.Default or (o.Numeric and 0 or "")
        local box, st = inputBox(row, "TextBox", {
            Size = UDim2.new(1, 0, 0, 22); Position = UDim2.fromOffset(0, 16); Text = tostring(value);
            PlaceholderText = T(o.Placeholder); Font = FONT; TextSize = 11; ClearTextOnFocus = false;
            TextXAlignment = Enum.TextXAlignment.Left;
        })
        corner(box, 3)
        padding(box, 7, 7, 0, 0)
        if o.Flag then Window.Flags[o.Flag] = value end

        local ctl = {}
        function ctl:Get() return value end
        function ctl:Set(v, silent)
            if o.Numeric then
                v = tonumber(v)
                if not v then box.Text = tostring(value); return end
            else
                v = tostring(v)
            end
            value = v
            box.Text = tostring(v)
            if o.Flag then Window.Flags[o.Flag] = v end
            if not silent then safe(o.Callback, v) end
        end
        connect(box.Focused, function() tw(st, 0.12, { Color = cur.accent }) end)
        connect(box.FocusLost, function() tw(st, 0.12, { Color = cur.line }); ctl:Set(box.Text) end)
        return ctl
    end

    function Card:AddColor(o)
        o = o or {}
        local color = typeof(o.Default) == "Color3" and o.Default or WHITE
        if o.Flag then Window.Flags[o.Flag] = color end
        local row = self:_row(22)
        rowLabel(row, o.Label, 110, 0, 22)
        local swatch = make("Frame", {
            Size = UDim2.fromOffset(16, 16); Position = UDim2.new(1, -92, 0.5, -8); BackgroundColor3 = color; BorderSizePixel = 0;
        }, row)
        corner(swatch, 3)
        bind(stroke(swatch, cur.line, 1), "Color", "line")
        local box, st = inputBox(row, "TextBox", {
            Size = UDim2.fromOffset(68, 20); Position = UDim2.new(1, -68, 0.5, -10); Text = toHex(color);
            PlaceholderText = "RRGGBB"; Font = FONT; TextSize = 11; ClearTextOnFocus = false;
        })
        corner(box, 3)

        local ctl = {}
        function ctl:Get() return color end
        function ctl:Set(v, silent)
            if type(v) == "string" then v = fromHex(v) end
            if typeof(v) ~= "Color3" then box.Text = toHex(color); return end
            color = v
            tw(swatch, 0.2, { BackgroundColor3 = v })
            box.Text = toHex(v)
            if o.Flag then Window.Flags[o.Flag] = v end
            if not silent then safe(o.Callback, v) end
        end
        connect(box.Focused, function() tw(st, 0.12, { Color = cur.accent }) end)
        connect(box.FocusLost, function() tw(st, 0.12, { Color = cur.line }); ctl:Set(box.Text) end)
        return ctl
    end

    function Card:AddButton(o)
        o = o or {}
        local row = self:_row(22)
        local btn = make("TextButton", {
            Size = UDim2.fromScale(1, 1); BorderSizePixel = 0; Text = T(o.Label or "button"); Font = FONT; TextSize = 11;
            AutoButtonColor = false;
        }, row)
        bind(btn, "BackgroundColor3", "button")
        corner(btn, 3)
        local st = stroke(btn, cur.line, 1)
        bind(st, "Color", "line")
        local function recolor() btn.TextColor3 = o.Danger and Onyx.Colors.Bad or cur.buttonText end
        recolor()
        table.insert(refreshers, recolor)
        connect(btn.MouseEnter, function() tw(st, 0.12, { Color = cur.accent }) end)
        connect(btn.MouseLeave, function()
            tw(st, 0.12, { Color = cur.line })
            tw(btn, 0.15, { BackgroundColor3 = cur.button })
        end)
        connect(btn.MouseButton1Down, function() tw(btn, 0.06, { BackgroundColor3 = cur.accent }) end)
        connect(btn.MouseButton1Up, function() tw(btn, 0.2, { BackgroundColor3 = cur.button }) end)
        connect(btn.MouseButton1Click, function() safe(o.Callback) end)
        return btn
    end

    function Card:AddLabel(o)
        o = o or {}
        local row = self:_row(o.Height or 16)
        local l = make("TextLabel", {
            Size = UDim2.fromScale(1, 1); BackgroundTransparency = 1; Text = T(o.Text); Font = FONT; TextSize = 11;
            TextWrapped = true; TextXAlignment = Enum.TextXAlignment.Left; TextYAlignment = Enum.TextYAlignment.Top;
        }, row)
        bind(l, "TextColor3", "dim")
        local ctl = {}
        function ctl:SetText(text) l.Text = T(text) end
        return ctl
    end

    function Card:AddCustom(height, build)
        local row = self:_row(height)
        if build then safe(build, row) end
        return row
    end

    local keybinds = {}
    local listeningCtl = nil
    function Card:AddKeybind(o)
        o = o or {}
        local row = self:_row(22)
        rowLabel(row, o.Label, 108, 0, 22)
        local btn, st = inputBox(row, "TextButton", {
            Size = UDim2.fromOffset(100, 20); Position = UDim2.new(1, -100, 0.5, -10); Text = "";
            Font = FONT; TextSize = 11; AutoButtonColor = false;
        })
        corner(btn, 3)

        local key = o.Default
        local ctl = { Pressed = o.Pressed }
        function ctl:Get() return key end
        function ctl:_paint()
            local listening = (listeningCtl == ctl)
            btn.Text = listening and "press a key..." or ("[ " .. (key and T(key.Name) or "none") .. " ]")
            st.Color = listening and cur.accent or cur.line
        end
        function ctl:Set(newKey, silent)
            key = newKey
            ctl:_paint()
            if not silent then safe(o.Changed, key) end
        end
        ctl:_paint()
        table.insert(refreshers, function() ctl:_paint() end)
        table.insert(keybinds, ctl)
        connect(btn.MouseButton1Click, function()
            listeningCtl = ctl
            ctl:_paint()
        end)
        return ctl
    end

    -- ── tab API ────────────────────────────
    function Window:AddTab(name, section)
        local tab = createTab(tostring(name), section or "main", false)
        table.insert(userTabs, tab)
        table.insert(Window.Tabs, tab)
        layoutNav()
        if #userTabs == 1 then selectTab(tab) else paintNav() end
        return tab
    end

    function Tab:Remove()
        if self.Removed or self.Builtin then return false end
        self.Removed = true
        for _, list in ipairs({ allTabs, userTabs, Window.Tabs }) do
            local i = table.find(list, self)
            if i then table.remove(list, i) end
        end
        self.Group:Destroy()
        self.Nav:Destroy()
        if activeTab == self then activeTab = nil; selectTab(userTabs[1] or builtins[1]) end
        layoutNav()
        return true
    end

    function Tab:Select() if not self.Removed then selectTab(self) end end

    function Window:RemoveTab(target)
        if type(target) == "string" then
            local found
            for _, t in ipairs(userTabs) do
                if t.Name == target then found = t; break end
            end
            target = found
        end
        if target and target.Remove then return target:Remove() end
        return false
    end

    function Window:SelectTab(tab) if tab and tab.Page and not tab.Removed then selectTab(tab) end end

    -- ═══════════════════════════════════════
    -- BUILT-IN PAGE: SETTINGS
    -- ═══════════════════════════════════════
    local builtinSettings = createTab("settings", "config", true)
    table.insert(builtins, builtinSettings)
    Window.SettingsTab = builtinSettings

    -- live window resize
    local function resize(w, h)
        W, H = w, h
        COL_W = (W - SIDE - PAD * 2 - COL_GAP) // 2
        WIDE_W = COL_W * 2 + COL_GAP
        MainFrame.Size = UDim2.fromOffset(W, H)
        for _, t in ipairs(allTabs) do t:_relayout() end
    end

    -- interface
    local uiCard = builtinSettings:AddCard({ Title = "interface", Column = "Left" })
    local hideKeyCtl = uiCard:AddKeybind({
        Label = "hide / show key", Default = cfg.ToggleKey,
        Changed = function(key) if key then cfg.ToggleKey = key end end,
    })
    local wIn, hIn
    wIn = uiCard:AddInput({ Label = "window width (560-1200)", Numeric = true, Default = W, Callback = function(v)
        local w = math.clamp(math.floor(v + 0.5), 560, 1200)
        wIn:Set(w, true)
        resize(w, H)
    end })
    hIn = uiCard:AddInput({ Label = "window height (360-800)", Numeric = true, Default = H, Callback = function(v)
        local h = math.clamp(math.floor(v + 0.5), 360, 800)
        hIn:Set(h, true)
        resize(W, h)
    end })

    -- theme configs
    local cfgCard = builtinSettings:AddCard({ Title = "theme configs", Column = "Left" })
    local cfgStatus
    local function say(text) if cfgStatus then cfgStatus:SetText(text) end end

    local nameIn = cfgCard:AddInput({ Label = "theme name", Default = "my theme" })
    local savedDD = cfgCard:AddDropdown({ Label = "saved themes", Options = listThemes() })
    local function refreshList(select)
        local names = listThemes()
        savedDD:SetOptions(names)
        if select and table.find(names, select) then savedDD:Set(select, true) end
        return names
    end

    cfgCard:AddButton({ Label = "save theme", Callback = function()
        if not fsOk then say("file functions not found: can't save themes."); return end
        local name = cleanName(nameIn:Get())
        if name == "" then say("type a theme name first."); return end
        if writeJson(themePath(name), { version = 1, name = name, colors = encodeColors() }) then
            refreshList(name)
            say("saved theme '" .. name .. "'.")
        else
            say("could not write the theme file.")
        end
    end })
    cfgCard:AddButton({ Label = "new theme (starts from default)", Callback = function()
        if not fsOk then say("file functions not found: can't save themes."); return end
        local base = cleanName(nameIn:Get())
        if base == "" then base = "new theme" end
        local existing, name, n = listThemes(), base, 1
        while table.find(existing, name) do n += 1; name = base .. " " .. n end
        resetDefault()
        if writeJson(themePath(name), { version = 1, name = name, colors = encodeColors() }) then
            nameIn:Set(name, true)
            refreshList(name)
            say("created '" .. name .. "' from the default colors.")
        else
            say("could not write the theme file.")
        end
    end })
    cfgCard:AddButton({ Label = "load selected theme", Callback = function()
        local name = savedDD:Get()
        if not name then say("no saved theme selected."); return end
        local data = readJson(themePath(name))
        local colors = data and decodeColors(data.colors)
        if not colors then say("could not read '" .. tostring(name) .. "'."); return end
        setColors(colors)
        nameIn:Set(name, true)
        say("loaded '" .. name .. "'.")
    end })
    local armedDelete = false
    local deleteBtn
    deleteBtn = cfgCard:AddButton({ Label = "delete selected theme", Danger = true, Callback = function()
        local name = savedDD:Get()
        if not name then say("no saved theme selected."); return end
        if not armedDelete then
            armedDelete = true
            deleteBtn.Text = "click again to confirm"
            task.delay(3, function()
                if armedDelete and isCurrent() then armedDelete = false; deleteBtn.Text = "delete selected theme" end
            end)
            return
        end
        armedDelete = false
        deleteBtn.Text = "delete selected theme"
        if type(delfile) ~= "function" then say("delfile not found in this executor."); return end
        local ok = pcall(delfile, themePath(name))
        refreshList()
        say(ok and ("deleted '" .. name .. "'.") or "could not delete the file.")
    end })
    cfgCard:AddButton({ Label = "refresh list", Callback = function()
        local names = refreshList()
        say(#names .. " saved theme(s).")
    end })
    cfgCard:AddButton({ Label = "reset to onyx default", Callback = function()
        resetDefault()
        say("back to the onyx default colors.")
    end })
    cfgCard:AddToggle({ Label = "autoload colors on start", Default = autoload, Callback = function(on)
        autoload = on
        queueCurrentSave()
    end })
    cfgCard:AddButton({ Label = "copy theme code", Callback = function()
        local parts = {}
        for _, tk in ipairs(THEME_TOKENS) do parts[#parts + 1] = tk .. "=" .. toHex(live[tk]) end
        local code = table.concat(parts, ";")
        if type(setclipboard) == "function" then
            pcall(setclipboard, code)
            say("theme code copied to the clipboard.")
        else
            say("setclipboard not found in this executor.")
        end
    end })
    cfgCard:AddInput({ Label = "paste theme code", Placeholder = "bg=050609;ink=F6F8FC;...", Callback = function(text)
        local colors, n = {}, 0
        for tk, hex in string.gmatch(tostring(text), "(%w+)=(%x%x%x%x%x%x)") do
            local c = fromHex(hex)
            if c and DEFAULT[tk] ~= nil then colors[tk] = c; n += 1 end
        end
        if n == 0 then say("that code had no valid colors."); return end
        setColors(colors)
        say("imported " .. n .. " color(s).")
    end })
    cfgStatus = cfgCard:AddLabel({
        Text = fsOk and "every color edit autosaves. save a name to keep it as a theme."
            or "file functions not found: colors can't be saved this session.",
        Height = 28,
    })

    -- color editors (live)
    local function colorCard(title, column, list)
        local card = builtinSettings:AddCard({ Title = title, Column = column })
        for _, e in ipairs(list) do
            local token = e[2]
            pickers[token] = card:AddColor({
                Label = e[1], Default = live[token],
                Callback = function(col)
                    live[token] = col
                    currentTheme = "custom"
                    tweenTheme()
                    queueCurrentSave()
                    notifyTheme()
                end,
            })
        end
    end
    colorCard("surfaces", "Right", {
        { "backdrop", "bg" }, { "sidebar", "side" }, { "cards", "card" }, { "borders", "line" },
        { "window border", "stroke" }, { "inputs", "input" },
    })
    colorCard("text & accent", "Right", {
        { "text", "ink" }, { "dim text", "dim" }, { "accent", "accent" }, { "logo", "logo" },
    })
    colorCard("elements", "Right", {
        { "buttons", "button" }, { "button text", "buttonText" }, { "slider fill", "slider" },
        { "slider track", "sliderBg" }, { "checkboxes", "check" },
    })

    local sessCard = builtinSettings:AddCard({ Title = "session", Column = "Left" })
    sessCard:AddLabel({ Text = HUB_NAME .. "  ·  v" .. Onyx.Version, Height = 16 })
    local armed = false
    local unloadText = "unload " .. string.lower(HUB_NAME)
    local unloadBtn
    unloadBtn = sessCard:AddButton({
        Label = unloadText, Danger = true,
        Callback = function()
            if armed then Window:Destroy(); return end
            armed = true
            unloadBtn.Text = "click again to confirm"
            task.delay(3, function()
                if armed and isCurrent() then
                    armed = false
                    unloadBtn.Text = unloadText
                end
            end)
        end,
    })

    -- ═══════════════════════════════════════
    -- BUILT-IN PAGE: CREDITS
    -- ═══════════════════════════════════════
    local builtinCredits = createTab("credits", "config", true)
    table.insert(builtins, builtinCredits)
    Window.CreditsTab = builtinCredits
    do
        local cw, ch = 260, 190
        local credCard = make("Frame", {
            Size = UDim2.fromOffset(cw, ch); AnchorPoint = Vector2.new(0.5, 0); Position = UDim2.new(0.5, 0, 0, 70); BorderSizePixel = 0;
        }, builtinCredits.Page)
        bind(credCard, "BackgroundColor3", "card")
        corner(credCard, 3)
        bind(stroke(credCard, cur.line, 1), "Color", "line")

        buildLogo(credCard, 74, UDim2.new(0.5, -37, 0, 16))
        local t1 = make("TextLabel", {
            Size = UDim2.new(1, 0, 0, 22); Position = UDim2.fromOffset(0, 96); BackgroundTransparency = 1;
            Text = T(HUB_NAME); Font = FONT_B; TextSize = 18;
        }, credCard)
        bind(t1, "TextColor3", "ink")
        local ln = make("Frame", { Size = UDim2.fromOffset(64, 1); Position = UDim2.new(0.5, -32, 0, 126); BorderSizePixel = 0 }, credCard)
        bind(ln, "BackgroundColor3", "accent")
        local by = make("TextLabel", {
            Size = UDim2.new(1, 0, 0, 14); Position = UDim2.fromOffset(0, 138); BackgroundTransparency = 1;
            Text = "credits"; Font = FONT; TextSize = 11;
        }, credCard)
        bind(by, "TextColor3", "dim")
        local nm = make("TextLabel", {
            Size = UDim2.new(1, 0, 0, 24); Position = UDim2.fromOffset(0, 154); BackgroundTransparency = 1;
            Text = "by " .. HUB_CREDIT; Font = FONT_B; TextSize = 17;
        }, credCard)
        bind(nm, "TextColor3", "accent")
    end

    layoutNav()
    selectTab(builtinSettings)   -- replaced by the first user tab once one is added

    -- ═══════════════════════════════════════
    -- WINDOW CONTROLS + INPUT
    -- ═══════════════════════════════════════
    connect(CloseBtn.MouseButton1Click, function() Window:Destroy() end)
    makeDraggable(TopBar, MainFrame)
    makeDraggable(Side, MainFrame)

    connect(UserInputService.InputBegan, function(input)
        if not isCurrent() then return end
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end

        if listeningCtl then
            local ctl = listeningCtl
            listeningCtl = nil
            if input.KeyCode ~= Enum.KeyCode.Escape and input.KeyCode ~= Enum.KeyCode.Unknown then
                ctl:Set(input.KeyCode)
            end
            ctl:_paint()
            return
        end

        if UserInputService:GetFocusedTextBox() then return end
        if input.KeyCode == cfg.ToggleKey then
            if introDone then setShown(not shown) end
            return
        end
        for _, kb in ipairs(keybinds) do
            if kb.Pressed and kb:Get() == input.KeyCode then safe(kb.Pressed) end
        end
    end)

    -- ═══════════════════════════════════════
    -- PUBLIC WINDOW API
    -- ═══════════════════════════════════════
    function Window:SetStatus(text, color)
        statusLbl.Text = T(text)
        tw(statusLbl, 0.2, { TextColor3 = color or Onyx.Colors.Ok })
    end
    -- "default" resets to onyx default, "custom" keeps the live colors, any registered theme key applies it.
    function Window:SetTheme(name)
        if name == "default" then resetDefault(); return true end
        if name == "custom" then currentTheme = "custom"; tweenTheme(); notifyTheme(); return true end
        local t = Onyx.Themes[name]
        if type(t) == "table" then setColors(t); return true end
        return false
    end
    function Window:GetTheme() return currentTheme end
    function Window:GetColors() return copyTheme(live) end
    -- SetColor("accent", Color3 | "RRGGBB")
    function Window:SetColor(token, color)
        local ctl = pickers[token]
        if ctl then ctl:Set(color) return true end
        return false
    end
    -- fn(themeName) runs after any theme change (colors are final; the fade itself takes 0.3 s)
    function Window:OnThemeChanged(fn) table.insert(themeCallbacks, fn) end
    function Window:SetToggleKey(key)
        cfg.ToggleKey = key
        hideKeyCtl:Set(key, true)
    end
    function Window:Toggle() if introDone then setShown(not shown) end end
    function Window:Destroy()
        if not Window.Alive then return end
        Window.Alive = false
        if saveQueued then writeCurrent() end
        for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
        table.clear(conns)
        pcall(function()
            tw(MainFrame, 0.18, { GroupTransparency = 1 })
            tw(uiScale, 0.18, { Scale = 0.92 })
        end)
        task.delay(0.22, function() pcall(function() ScreenGui:Destroy() end) end)
        if env.__OnyxWindows and env.__OnyxWindows[cfg.Id] == Window then env.__OnyxWindows[cfg.Id] = nil end
        safe(cfg.OnUnload)
    end

    -- ═══════════════════════════════════════
    -- OPENING
    -- ═══════════════════════════════════════
    applyCur()

    if cfg.Intro then
        MainFrame.GroupTransparency = 1
        uiScale.Scale = 0.92
        mainLogo.Rotation = -140
        tw(MainFrame, 0.4, { GroupTransparency = 0 }, QUINT)
        tw(uiScale, 0.5, { Scale = 1 }, BACK)
        tw(mainLogo, 0.8, { Rotation = 0 }, QUINT)
        task.delay(0.45, function()
            if not isCurrent() then return end
            introDone = true
            if cfg.LoadedNotice then
                Window:Notify(HUB_NAME .. " loaded", "press " .. cfg.ToggleKey.Name .. " to hide / show")
            end
        end)
    else
        introDone = true
    end

    return Window
end

return Onyx
