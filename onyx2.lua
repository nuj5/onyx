--[[
    Onyx UI Library  (juju edition)  v1.0.0
    Roblox executor UI library. Flat dark juju look: sectioned sidebar, bordered cards with the title
    sitting on the border, checkbox toggles, thin sliders, dropdowns. Built-in Settings + Credits pages.
    The hub name ("Onyx Hub") and credits ("by fallenhzro") are hard coded below and cannot be overridden.

    local Onyx = loadstring(game:HttpGet("https://raw.githubusercontent.com/YOUR_USER/YOUR_REPO/main/onyx_juju.lua"))()
    local Window = Onyx:CreateWindow({ Theme = "juju", ToggleKey = Enum.KeyCode.RightAlt })

    local Aim  = Window:AddTab("legitbot", "main")       -- AddTab(name, section)  section defaults to "main"
    local Card = Aim:AddCard({ Title = "redirection", Column = "Right" })  -- Left | Right | Wide | omitted = shorter column
    Card:AddToggle({ Label = "silent aim", Default = true, Flag = "silent", Gear = function() end, Callback = function(on) end })
    Card:AddDropdown({ Label = "hitbox", Options = { "head", "torso", "arms", "legs" }, Multi = false, Default = "head" })
    Card:AddSlider({ Label = "fov", Min = 0, Max = 180, Default = 30, Suffix = "°", Callback = function(v) end })

    Window:AddTab("players", "visuals")
    Window:RemoveTab("players")        -- or: tab:Remove()
    Window:SetTheme("midnight")
]]

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local lp = Players.LocalPlayer

local Onyx = { Version = "1.0.0" }

-- hard coded branding
local HUB_NAME   = "Onyx Hub"
local HUB_CREDIT = "fallenhzro"

local C = Color3.fromRGB
local WHITE = C(255, 255, 255)
local FONT, FONT_B = Enum.Font.GothamMedium, Enum.Font.GothamBold

Onyx.Colors = { Ok = C(110, 230, 140), Warn = C(255, 200, 60), Bad = C(255, 90, 90) }

-- ═══════════════════════════════════════
-- THEMES  (every theme must define every token)
-- ═══════════════════════════════════════
local THEME_TOKENS = { "bg", "side", "card", "line", "ink", "dim", "accent", "input", "stroke" }

Onyx.Themes = {
    juju = {
        bg = C(14, 16, 20);  side = C(11, 13, 16);  card = C(17, 19, 23); line = C(46, 50, 57);
        ink = C(226, 229, 233); dim = C(132, 138, 146); accent = C(104, 136, 150);
        input = C(21, 24, 28); stroke = C(40, 44, 50);
    };
    midnight = {
        bg = C(12, 15, 28);  side = C(9, 12, 23);   card = C(15, 19, 35); line = C(42, 52, 88);
        ink = C(224, 232, 255); dim = C(124, 138, 180); accent = C(88, 120, 230);
        input = C(18, 23, 42); stroke = C(36, 46, 80);
    };
    crimson = {
        bg = C(20, 12, 14);  side = C(16, 9, 11);   card = C(25, 15, 17); line = C(68, 40, 44);
        ink = C(240, 226, 228); dim = C(156, 124, 128); accent = C(200, 64, 78);
        input = C(29, 17, 19); stroke = C(60, 36, 40);
    };
    violet = {
        bg = C(17, 13, 24);  side = C(13, 10, 19);  card = C(21, 16, 30); line = C(58, 46, 84);
        ink = C(236, 230, 250); dim = C(140, 128, 170); accent = C(150, 104, 232);
        input = C(25, 19, 36); stroke = C(52, 42, 76);
    };
    forest = {
        bg = C(12, 19, 16);  side = C(9, 15, 12);   card = C(15, 24, 20); line = C(40, 66, 54);
        ink = C(226, 242, 232); dim = C(120, 150, 134); accent = C(72, 176, 118);
        input = C(18, 29, 24); stroke = C(36, 60, 49);
    };
    mono = {
        bg = C(16, 16, 17);  side = C(12, 12, 13);  card = C(20, 20, 21); line = C(56, 56, 59);
        ink = C(240, 240, 241); dim = C(140, 140, 144); accent = C(160, 160, 166);
        input = C(25, 25, 26); stroke = C(50, 50, 53);
    };
    light = {
        bg = C(238, 241, 246); side = C(226, 231, 239); card = C(247, 249, 252); line = C(196, 204, 216);
        ink = C(28, 34, 46); dim = C(104, 114, 132); accent = C(72, 112, 176);
        input = C(255, 255, 255); stroke = C(200, 208, 220);
    };
}

Onyx.ThemeOrder = {
    { "juju", "juju" }, { "midnight", "midnight" }, { "crimson", "crimson" }, { "violet", "violet" },
    { "forest", "forest" }, { "mono", "black & white" }, { "light", "light" },
}

-- Register a custom theme (needs every token in THEME_TOKENS). Use Window:AddTheme to do it on a live window.
function Onyx.RegisterTheme(key, displayName, theme)
    for _, token in ipairs(THEME_TOKENS) do
        if theme[token] == nil then
            error("Onyx.RegisterTheme: theme '" .. tostring(key) .. "' is missing token '" .. token .. "'", 2)
        end
    end
    Onyx.Themes[key] = theme
    for _, entry in ipairs(Onyx.ThemeOrder) do
        if entry[1] == key then entry[2] = displayName; return end
    end
    table.insert(Onyx.ThemeOrder, { key, displayName })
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

local function lerpColor(a, b, t) return a:Lerp(b, t) end

-- juju is all lowercase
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

-- layout constants
local W, H, SIDE, TOP, RAD = 640, 430, 126, 22, 4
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
        Theme        = Onyx.Themes[opts.Theme or "juju"] and (opts.Theme or "juju") or "juju",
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

    -- ── theme engine ───────────────────────
    local cur = {}
    for k, v in pairs(Onyx.Themes[cfg.Theme]) do cur[k] = v end
    local bindings, refreshers = {}, {}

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
    local function tweenTheme(name)
        themeGen += 1
        local gen = themeGen
        local from = {}
        for k, v in pairs(cur) do from[k] = v end
        local to = Onyx.Themes[name]
        local t0 = tick()
        task.spawn(function()
            while isCurrent() and gen == themeGen do
                local a = math.clamp((tick() - t0) / 0.3, 0, 1)
                local e = a * a * (3 - 2 * a)
                for k, tv in pairs(to) do cur[k] = lerpColor(from[k], tv, e) end
                applyCur()
                if a >= 1 then break end
                RunService.Heartbeat:Wait()
            end
        end)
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
        connect(btn.MouseButton1Click, function() safe(callback) end)
        return btn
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
    local winStroke = stroke(MainFrame, cur.stroke, 1)
    bind(winStroke, "Color", "stroke")

    local uiScale = make("UIScale", { Scale = 1 }, MainFrame)

    local shown, showGen, introDone = true, 0, false
    local function setShown(show)
        if show == shown then return end
        shown = show
        showGen += 1
        local gen = showGen
        if show then MainFrame.Visible = true end
        local info = TweenInfo.new(0.18, Enum.EasingStyle.Quad)
        TweenService:Create(MainFrame, info, { GroupTransparency = show and 0 or 1 }):Play()
        TweenService:Create(uiScale, info, { Scale = show and 1 or 0.96 }):Play()
        if not show then
            task.delay(0.2, function()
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
    local logo = make("TextLabel", {
        Size = UDim2.fromOffset(24, 34); Position = UDim2.fromOffset(14, 14); BackgroundTransparency = 1;
        Text = string.sub(HUB_NAME, 1, 1); Font = Enum.Font.GothamBlack; TextSize = 30; TextXAlignment = Enum.TextXAlignment.Left;
    }, Side)
    bind(logo, "TextColor3", "ink")
    local logoA = make("TextLabel", {
        Size = UDim2.fromOffset(70, 16); Position = UDim2.fromOffset(46, 16); BackgroundTransparency = 1;
        Text = nameA or HUB_NAME; Font = FONT_B; TextSize = 14; TextXAlignment = Enum.TextXAlignment.Left;
    }, Side)
    bind(logoA, "TextColor3", "ink")
    local logoB = make("TextLabel", {
        Size = UDim2.fromOffset(70, 14); Position = UDim2.fromOffset(46, 31); BackgroundTransparency = 1;
        Text = nameB or ""; Font = FONT; TextSize = 12; TextXAlignment = Enum.TextXAlignment.Left;
    }, Side)
    bind(logoB, "TextColor3", "accent")

    local statusLbl = make("TextLabel", {
        Size = UDim2.fromOffset(SIDE - 24, 14); Position = UDim2.fromOffset(14, H - 46); BackgroundTransparency = 1;
        Text = "ready"; TextColor3 = Onyx.Colors.Ok; Font = FONT; TextSize = 11; TextXAlignment = Enum.TextXAlignment.Left;
    }, Side)
    local creditLbl = make("TextLabel", {
        Size = UDim2.fromOffset(SIDE - 24, 14); Position = UDim2.fromOffset(14, H - 28); BackgroundTransparency = 1;
        Text = "by " .. HUB_CREDIT; Font = FONT; TextSize = 11; TextXAlignment = Enum.TextXAlignment.Left;
    }, Side)
    bind(creditLbl, "TextColor3", "dim")

    local NAV_TOP = 62
    local NavScroll = make("ScrollingFrame", {
        Name = "Nav"; Size = UDim2.fromOffset(SIDE - 1, H - NAV_TOP - 54); Position = UDim2.fromOffset(0, NAV_TOP);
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
    connect(CloseBtn.MouseEnter, function() CloseBtn.TextColor3 = Onyx.Colors.Bad end)
    connect(CloseBtn.MouseLeave, function() CloseBtn.TextColor3 = cur.dim end)

    -- ── toast ──────────────────────────────
    local TOAST_HIDDEN = UDim2.new(0.5, 0, 0, -60)
    local TOAST_SHOWN  = UDim2.new(0.5, 0, 0, 18)
    local Toast = make("Frame", {
        Name = "Toast"; AnchorPoint = Vector2.new(0.5, 0); Size = UDim2.fromOffset(250, 42);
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

    local toastGen = 0
    function Window:Notify(title, body, duration)
        if not isCurrent() then return end
        toastGen += 1
        local gen = toastGen
        toastTitle.Text = T(title)
        toastBody.Text = T(body)
        TweenService:Create(Toast, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = TOAST_SHOWN }):Play()
        task.delay(duration or 2, function()
            if gen ~= toastGen or not isCurrent() then return end
            TweenService:Create(Toast, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = TOAST_HIDDEN }):Play()
        end)
    end

    -- ═══════════════════════════════════════
    -- TABS + CARDS
    -- ═══════════════════════════════════════
    local Tab, Card = {}, {}
    Tab.__index, Card.__index = Tab, Card

    local Pages = make("Frame", {
        Size = UDim2.new(1, -SIDE, 1, -TOP); Position = UDim2.fromOffset(SIDE, TOP);
        BackgroundTransparency = 1; BorderSizePixel = 0;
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
        activeTab = tab
        for _, t in ipairs(allTabs) do t.Page.Visible = (t == tab) end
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
        bind(u, "BackgroundColor3", "ink")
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
        local page = make("ScrollingFrame", {
            Size = UDim2.fromScale(1, 1); BackgroundTransparency = 1; BorderSizePixel = 0; Visible = false;
            ScrollBarThickness = 2; CanvasSize = UDim2.new(); ScrollingDirection = Enum.ScrollingDirection.Y;
        }, Pages)
        bind(page, "ScrollBarImageColor3", "accent")

        local nav = make("TextButton", {
            Size = UDim2.new(1, 0, 0, 22); BackgroundTransparency = 1; BorderSizePixel = 0; Text = T(name);
            Font = FONT; TextSize = 12; TextXAlignment = Enum.TextXAlignment.Left; AutoButtonColor = false;
        }, NavScroll)
        padding(nav, 8, 0, 0, 0)
        local bar = make("Frame", {
            Size = UDim2.fromOffset(2, 12); Position = UDim2.new(0, 0, 0.5, -6); BorderSizePixel = 0; Visible = false;
        }, nav)
        bind(bar, "BackgroundColor3", "accent")

        local tab = setmetatable({
            Name = tostring(name), Section = tostring(section or "main"), Page = page, Nav = nav, Bar = bar,
            Cards = {}, Builtin = builtin == true,
        }, Tab)
        table.insert(allTabs, tab)
        connect(nav.MouseButton1Click, function() selectTab(tab) end)
        connect(nav.MouseEnter, function() if activeTab ~= tab then nav.TextColor3 = cur.ink end end)
        connect(nav.MouseLeave, function() paintNav() end)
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

    -- AddCard({ Title, Column = "Left" | "Right" | "Wide" })  (Column omitted = shorter column)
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
        bind(title, "TextColor3", "dim")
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
        local row = make("Frame", {
            Size = UDim2.new(1, 0, 0, height); BackgroundTransparency = 1; BorderSizePixel = 0; LayoutOrder = self.Count;
        }, self.Body)
        return row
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

    -- AddToggle({ Label, Default = false, Flag, Gear = function() end, Callback = function(value) end }) -> { Get, Set(value, silent) }
    function Card:AddToggle(o)
        o = o or {}
        local row = self:_row(18)
        local box = make("Frame", { Size = UDim2.fromOffset(12, 12); Position = UDim2.fromOffset(0, 3); BorderSizePixel = 0 }, row)
        bind(box, "BackgroundColor3", "input")
        corner(box, 2)
        bind(stroke(box, cur.line, 1), "Color", "line")
        local mark = make("TextLabel", {
            Size = UDim2.fromScale(1, 1); BackgroundTransparency = 1; Text = "✓"; Font = FONT_B; TextSize = 11; Visible = false;
        }, box)
        bind(mark, "TextColor3", "ink")
        local label = rowLabel(row, o.Label, o.Gear and 38 or 22, 0, 18)
        label.Position = UDim2.fromOffset(20, 0)

        local state = o.Default == true
        if o.Flag then Window.Flags[o.Flag] = state end
        mark.Visible = state
        local ctl = {}
        function ctl:Get() return state end
        function ctl:Set(value, silent)
            value = value and true or false
            if value == state then return end
            state = value
            mark.Visible = state
            if o.Flag then Window.Flags[o.Flag] = state end
            if not silent then safe(o.Callback, state) end
        end

        local btn = make("TextButton", {
            Size = UDim2.new(1, o.Gear and -22 or 0, 1, 0); BackgroundTransparency = 1; Text = ""; ZIndex = 2;
        }, row)
        connect(btn.MouseButton1Click, function() ctl:Set(not state) end)
        if o.Gear then gearIcon(row, o.Gear) end
        return ctl
    end

    -- AddSlider({ Label, Min, Max, Default, Increment = 1, Suffix, Format = function(v) -> string, Flag, Callback }) -> { Get, Set(value, silent) }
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
        bind(bar, "BackgroundColor3", "input")
        corner(bar, 3)
        bind(stroke(bar, cur.line, 1), "Color", "line")
        local fill = make("Frame", { Size = UDim2.fromScale(0, 1); BorderSizePixel = 0 }, bar)
        bind(fill, "BackgroundColor3", "accent")
        corner(fill, 3)

        local ctl = {}
        local function paint()
            local alpha = (hi > lo) and (value - lo) / (hi - lo) or 0
            fill.Size = UDim2.fromScale(alpha, 1)
            label.Text = T(o.Label) .. " | " .. T(fmt(value))
        end
        paint()
        function ctl:Get() return value end
        function ctl:Set(v, silent)
            v = tonumber(v)
            if not v or v ~= v then return end
            v = fix(v)
            if v == value then return end
            value = v
            paint()
            if o.Flag then Window.Flags[o.Flag] = value end
            if not silent then safe(o.Callback, value) end
        end

        local hit = make("TextButton", {
            Size = UDim2.new(1, 0, 0, 16); Position = UDim2.fromOffset(0, 13); BackgroundTransparency = 1; Text = ""; ZIndex = 2;
        }, row)
        local dragging = false
        local function fromX(x)
            local w = bar.AbsoluteSize.X
            if w <= 0 then return end
            ctl:Set(lo + (hi - lo) * math.clamp((x - bar.AbsolutePosition.X) / w, 0, 1))
        end
        connect(hit.InputBegan, function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                fromX(input.Position.X)
            end
        end)
        connect(UserInputService.InputChanged, function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                fromX(input.Position.X)
            end
        end)
        connect(UserInputService.InputEnded, function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end)
        return ctl
    end

    -- AddDropdown({ Label, Options = {...}, Multi = false, Default (string | index | table for Multi), Flag, Callback(value) })
    --   -> { Get, Set(value, silent), SetOptions(list) }.  Single returns a string, Multi returns an array of strings.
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
        bind(stroke(box, cur.line, 1), "Color", "line")
        local valLbl = make("TextLabel", {
            Size = UDim2.new(1, -28, 1, 0); Position = UDim2.fromOffset(7, 0); BackgroundTransparency = 1;
            Font = FONT; TextSize = 11; TextXAlignment = Enum.TextXAlignment.Left; TextTruncate = Enum.TextTruncate.AtEnd;
        }, box)
        bind(valLbl, "TextColor3", "ink")
        hamburger(box)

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
            list.Visible = v
            if v then
                local h = math.min(#options, MAXV) * ITEM
                list.Size = UDim2.new(1, 0, 0, h)
                row.Size = UDim2.new(1, 0, 0, CLOSED + h + 2)
            else
                row.Size = UDim2.new(1, 0, 0, CLOSED)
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
                padding(b, 7, 0, 0, 0)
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

    -- AddInput({ Label, Default, Placeholder, Numeric = false, Flag, Callback(text | number) }) -> { Get, Set(value, silent) }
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
        connect(box.Focused, function() st.Color = cur.accent end)
        connect(box.FocusLost, function() st.Color = cur.line; ctl:Set(box.Text) end)
        return ctl
    end

    -- AddColor({ Label, Default = Color3, Flag, Callback(color) }) -> { Get, Set(Color3 | "RRGGBB", silent) }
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
            swatch.BackgroundColor3 = v
            box.Text = toHex(v)
            if o.Flag then Window.Flags[o.Flag] = v end
            if not silent then safe(o.Callback, v) end
        end
        connect(box.Focused, function() st.Color = cur.accent end)
        connect(box.FocusLost, function() st.Color = cur.line; ctl:Set(box.Text) end)
        return ctl
    end

    -- AddButton({ Label, Danger = false, Callback }) -> TextButton
    function Card:AddButton(o)
        o = o or {}
        local row = self:_row(22)
        local btn = make("TextButton", {
            Size = UDim2.fromScale(1, 1); BorderSizePixel = 0; Text = T(o.Label or "button"); Font = FONT; TextSize = 11;
            AutoButtonColor = false;
        }, row)
        bind(btn, "BackgroundColor3", "input")
        corner(btn, 3)
        local st = stroke(btn, cur.line, 1)
        bind(st, "Color", "line")
        local function recolor() btn.TextColor3 = o.Danger and Onyx.Colors.Bad or cur.ink end
        recolor()
        table.insert(refreshers, recolor)
        connect(btn.MouseEnter, function() st.Color = cur.accent end)
        connect(btn.MouseLeave, function() st.Color = cur.line end)
        connect(btn.MouseButton1Click, function() safe(o.Callback) end)
        return btn
    end

    -- AddLabel({ Text, Height = 16 }) -> { SetText }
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

    -- AddCustom(height, build(frame)) gives a blank transparent row to build anything in.
    function Card:AddCustom(height, build)
        local row = self:_row(height)
        if build then safe(build, row) end
        return row
    end

    -- AddKeybind({ Label, Default = Enum.KeyCode, Pressed = function() end, Changed = function(keyCode) end }) -> { Get, Set(keyCode, silent) }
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

    -- ── tab API: add / remove ──────────────
    -- AddTab(name, section = "main") -> Tab.  Sections are created on first use and vanish when empty.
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
        self.Page:Destroy()
        self.Nav:Destroy()
        if activeTab == self then selectTab(userTabs[1] or builtins[1]) end
        layoutNav()
        return true
    end

    function Tab:Select() if not self.Removed then selectTab(self) end end

    -- RemoveTab(tab | name) -> bool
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

    local currentTheme = cfg.Theme
    local themeDD
    local function displayOf(key)
        for _, d in ipairs(Onyx.ThemeOrder) do if d[1] == key then return d[2] end end
        return key
    end
    local function themeNames()
        local t = {}
        for _, d in ipairs(Onyx.ThemeOrder) do if Onyx.Themes[d[1]] then t[#t + 1] = d[2] end end
        return t
    end
    local function setThemeByName(name)
        if not Onyx.Themes[name] then return false end
        currentTheme = name
        tweenTheme(name)
        if themeDD then themeDD:Set(displayOf(name), true) end
        return true
    end

    local uiCard = builtinSettings:AddCard({ Title = "interface", Column = "Left" })
    local hideKeyCtl = uiCard:AddKeybind({
        Label = "hide / show key", Default = cfg.ToggleKey,
        Changed = function(key) if key then cfg.ToggleKey = key end end,
    })
    themeDD = uiCard:AddDropdown({
        Label = "theme", Options = themeNames(), Default = displayOf(cfg.Theme),
        Callback = function(display)
            for _, d in ipairs(Onyx.ThemeOrder) do
                if d[2] == display then setThemeByName(d[1]); return end
            end
        end,
    })

    local sessCard = builtinSettings:AddCard({ Title = "session", Column = "Right" })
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
        local cw, ch = 260, 168
        local credCard = make("Frame", {
            Size = UDim2.fromOffset(cw, ch); Position = UDim2.fromOffset((W - SIDE - cw) / 2, 56); BorderSizePixel = 0;
        }, builtinCredits.Page)
        bind(credCard, "BackgroundColor3", "card")
        corner(credCard, 3)
        bind(stroke(credCard, cur.line, 1), "Color", "line")

        local big = make("TextLabel", {
            Size = UDim2.new(1, 0, 0, 40); Position = UDim2.fromOffset(0, 18); BackgroundTransparency = 1;
            Text = string.sub(HUB_NAME, 1, 1); Font = Enum.Font.GothamBlack; TextSize = 36;
        }, credCard)
        bind(big, "TextColor3", "ink")
        local t1 = make("TextLabel", {
            Size = UDim2.new(1, 0, 0, 22); Position = UDim2.fromOffset(0, 64); BackgroundTransparency = 1;
            Text = HUB_NAME; Font = FONT_B; TextSize = 18;
        }, credCard)
        bind(t1, "TextColor3", "ink")
        local ln = make("Frame", { Size = UDim2.fromOffset(64, 1); Position = UDim2.new(0.5, -32, 0, 96); BorderSizePixel = 0 }, credCard)
        bind(ln, "BackgroundColor3", "ink")
        local by = make("TextLabel", {
            Size = UDim2.new(1, 0, 0, 14); Position = UDim2.fromOffset(0, 108); BackgroundTransparency = 1;
            Text = "credits"; Font = FONT; TextSize = 11;
        }, credCard)
        bind(by, "TextColor3", "dim")
        local nm = make("TextLabel", {
            Size = UDim2.new(1, 0, 0, 24); Position = UDim2.fromOffset(0, 124); BackgroundTransparency = 1;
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
        statusLbl.TextColor3 = color or Onyx.Colors.Ok
    end
    function Window:SetTheme(name) return setThemeByName(name) end
    function Window:GetTheme() return currentTheme end
    -- Window:AddTheme(key, displayName, themeTable) registers a custom theme on the live window.
    function Window:AddTheme(key, displayName, theme)
        Onyx.RegisterTheme(key, displayName, theme)
        themeDD:SetOptions(themeNames())
        themeDD:Set(displayOf(currentTheme), true)
    end
    function Window:SetToggleKey(key)
        cfg.ToggleKey = key
        hideKeyCtl:Set(key, true)
    end
    function Window:Toggle() if introDone then setShown(not shown) end end
    function Window:Destroy()
        if not Window.Alive then return end
        Window.Alive = false
        for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
        table.clear(conns)
        pcall(function() ScreenGui:Destroy() end)
        if env.__OnyxWindows and env.__OnyxWindows[cfg.Id] == Window then env.__OnyxWindows[cfg.Id] = nil end
        safe(cfg.OnUnload)
    end

    -- ═══════════════════════════════════════
    -- OPENING
    -- ═══════════════════════════════════════
    applyCur()

    if cfg.Intro then
        MainFrame.GroupTransparency = 1
        uiScale.Scale = 0.94
        local info = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        TweenService:Create(MainFrame, info, { GroupTransparency = 0 }):Play()
        TweenService:Create(uiScale, info, { Scale = 1 }):Play()
        task.delay(0.4, function()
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
