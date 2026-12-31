-- TPPlayer (WindUI) | made by dang cuto
local P = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local TS = game:GetService("TeleportService")
local HS = game:GetService("HttpService")
local RS = game:GetService("RunService")
local Stats = game:GetService("Stats")
local Me = P.LocalPlayer

local Config = {
    BEHIND = 3,
    ImageId = "",
    ImageUrl = "https://i.pinimg.com/236x/13/27/55/1327555c23462eba648bc054ca546391.jpg",
    SettingsFile = "TPPlayer_Settings.json",
}

local S = {
    Query = "", Target = nil, Auto = true, Delay = 2.5,
    Accent = Color3.fromRGB(0, 255, 200), Token = 0, Flip = false,
    FixLag = false, ShowStats = false, JoinId = "",
}

local function hasFileIO()
    return type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
end

local function saveSettings()
    if not hasFileIO() then return false, "Executor không hỗ trợ writefile/readfile" end
    local data = {
        Auto = S.Auto, Delay = S.Delay,
        FixLag = S.FixLag, ShowStats = S.ShowStats,
        Accent = { R = S.Accent.R, G = S.Accent.G, B = S.Accent.B },
        ImageId = Config.ImageId, ImageUrl = Config.ImageUrl,
    }
    local good, encoded = pcall(HS.JSONEncode, HS, data)
    if not good then return false, "Lỗi encode: " .. tostring(encoded) end
    local wrote = pcall(writefile, Config.SettingsFile, encoded)
    if not wrote then return false, "Lỗi ghi file" end
    return true
end

local function loadSettings()
    if not hasFileIO() then return false end
    if not pcall(isfile, Config.SettingsFile) or not isfile(Config.SettingsFile) then return false end
    local ok1, raw = pcall(readfile, Config.SettingsFile)
    if not ok1 then return false end
    local ok2, data = pcall(HS.JSONDecode, HS, raw)
    if not ok2 or type(data) ~= "table" then return false end
    if type(data.Auto) == "boolean" then S.Auto = data.Auto end
    if type(data.Delay) == "number" then S.Delay = data.Delay end
    if type(data.FixLag) == "boolean" then S.FixLag = data.FixLag end
    if type(data.ShowStats) == "boolean" then S.ShowStats = data.ShowStats end
    if type(data.ImageId) == "string" then Config.ImageId = data.ImageId end
    if type(data.ImageUrl) == "string" then Config.ImageUrl = data.ImageUrl end
    if type(data.Accent) == "table" and data.Accent.R then
        S.Accent = Color3.new(data.Accent.R, data.Accent.G, data.Accent.B)
    end
    return true
end

-- ===== Key System =====
local KeyConfig = {
    PermanentKey = "dangcotuvkl",
    WeeklyKeyUrl = "https://layma.net/LxcJgtDjk",
}

local function norm(s)
    return (tostring(s or ""):lower():gsub("%s+", ""))
end

local function extractKey(raw)
    if type(raw) ~= "string" then return nil end
    local best
    for line in raw:gmatch("[^\r\n]+") do
        local trimmed = line:match("^%s*(.-)%s*$")
        if trimmed:match("^[%w_%-]+$") and #trimmed >= 4 and #trimmed <= 64 then
            if not best or #trimmed < #best then best = trimmed end
        end
    end
    return best
end

local function fetchWeeklyKey()
    local good, raw = pcall(function() return game:HttpGet(KeyConfig.WeeklyKeyUrl) end)
    if not good then return nil, "Không tải được trang key: " .. tostring(raw) end
    local key = extractKey(raw)
    if not key then return nil, "Không tìm thấy key trong trang" end
    return key
end

local function checkKey(input)
    local n = norm(input)
    if n == norm(KeyConfig.PermanentKey) then return true end
    local weekly, err = fetchWeeklyKey()
    if not weekly then return false, err end
    if n == norm(weekly) then return true end
    return false, "Key sai"
end

loadSettings()

local KeyOk, KeyWin = pcall(function()
    return loadstring(game:HttpGet("https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua"))()
end)
if not KeyOk or type(KeyWin) ~= "table" then
    return warn("[TPPlayer] Không tải được WindUI (màn key): " .. tostring(KeyWin))
end

local KeyWindow = KeyWin:CreateWindow({ Title = "TP Player | made by dang cuto", Icon = "key", Theme = "Dark" })
local KeyTab = KeyWindow:Tab({ Title = "Nhập Key", Icon = "key" })
local keyInput = ""
KeyTab:Paragraph({ Title = "Nhập key để dùng script", Desc = "Key vĩnh viễn hoặc key tuần" })
KeyTab:Input({ Title = "Key", Value = "", Placeholder = "nhập key...", Callback = function(v) keyInput = v end })
KeyTab:Button({
    Title = "Xác nhận",
    Callback = function()
        local ok, err = checkKey(keyInput)
        if ok then
            pcall(KeyWin.Notify, KeyWin, { Title = "Key", Content = "Đúng key, đang mở script...", Duration = 2 })
            task.wait(0.5)
            pcall(KeyWindow.Destroy, KeyWindow)
            _G.TPPlayer_KeyVerified = true
        else
            pcall(KeyWin.Notify, KeyWin, { Title = "Key", Content = err or "Key sai", Duration = 3 })
        end
    end,
})

repeat task.wait(0.2) until _G.TPPlayer_KeyVerified

local ok, WindUI = pcall(function()
    return loadstring(game:HttpGet("https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua"))()
end)
if not ok or type(WindUI) ~= "table" then
    return warn("[TPPlayer] Không tải được WindUI: " .. tostring(WindUI))
end

local function note(t, c)
    pcall(WindUI.Notify, WindUI, { Title = t, Content = c, Duration = 3 })
end

local function find(q)
    q = (q or ""):lower():match("^%s*(.-)%s*$")
    if q == "" then return end
    local pre, con
    for _, p in ipairs(P:GetPlayers()) do
        if p ~= Me then
            local n, d = p.Name:lower(), p.DisplayName:lower()
            if n == q or d == q then return p end
            pre = pre or ((n:sub(1, #q) == q or d:sub(1, #q) == q) and p or nil)
            con = con or ((n:find(q, 1, true) or d:find(q, 1, true)) and p or nil)
        end
    end
    return pre or con
end

local function tp()
    local t = S.Target and P:FindFirstChild(S.Target)
    if not (t and t:IsA("Player")) then return false, "Người chơi không còn trong server" end
    local a = Me.Character and Me.Character:FindFirstChild("HumanoidRootPart")
    local b = t.Character and t.Character:FindFirstChild("HumanoidRootPart")
    if not (a and b) then return false, "Thiếu nhân vật (bạn hoặc " .. t.Name .. ")" end
    a.CFrame = b.CFrame * CFrame.new(0, 0, Config.BEHIND)
    return true, t.Name
end

local function applyTheme()
    S.Flip = not S.Flip
    local name = S.Flip and "TPCustomA" or "TPCustomB"
    local c = S.Accent
    WindUI:AddTheme({
        Name = name, Accent = c, Button = c, Icon = c, Toggle = c, Slider = c, Checkbox = c,
        Background = Color3.fromRGB(18, 18, 24), Text = Color3.fromRGB(255, 255, 255),
    })
    WindUI:SetTheme(name)
end

local function resolveImage()
    if Config.ImageId ~= "" then return "rbxassetid://" .. Config.ImageId end
    if Config.ImageUrl ~= "" and writefile and getcustomasset then
        local good, data = pcall(function() return game:HttpGet(Config.ImageUrl) end)
        if good and type(data) == "string" and #data > 0 then
            local wrote = pcall(writefile, "tp_logo.png", data)
            if wrote then
                local got, asset = pcall(getcustomasset, "tp_logo.png")
                if got then return asset end
            end
        end
    end
    return nil
end

local function playerList()
    local values, map = {}, {}
    for _, p in ipairs(P:GetPlayers()) do
        if p ~= Me then
            local label = (p.DisplayName == p.Name) and p.Name or (p.DisplayName .. " (@" .. p.Name .. ")")
            values[#values + 1] = label
            map[label] = p.Name
        end
    end
    table.sort(values)
    return values, map
end

local Original = setmetatable({}, { __mode = "k" })

local function saveProp(obj, prop)
    Original[obj] = Original[obj] or {}
    if Original[obj][prop] == nil then
        local good, v = pcall(function() return obj[prop] end)
        if good then Original[obj][prop] = v end
    end
end

local function setProp(obj, prop, value)
    saveProp(obj, prop)
    pcall(function() obj[prop] = value end)
end

local function restoreProp(obj, prop)
    local t = Original[obj]
    if not t or t[prop] == nil then return end
    pcall(function() obj[prop] = t[prop] end)
    t[prop] = nil
end

local EFFECT_CLASSES = { "ParticleEmitter", "Trail", "Beam", "Smoke", "Fire", "Sparkles" }
local POST_CLASSES = { "BloomEffect", "BlurEffect", "ColorCorrectionEffect", "SunRaysEffect", "DepthOfFieldEffect" }

local function isEffect(obj)
    for _, c in ipairs(EFFECT_CLASSES) do if obj:IsA(c) then return true end end
    return false
end

local function applyToObject(obj, on)
    if obj:IsA("BasePart") then
        if on then
            setProp(obj, "Material", Enum.Material.Plastic)
            setProp(obj, "Reflectance", 0)
            setProp(obj, "CastShadow", false)
        else
            restoreProp(obj, "Material")
            restoreProp(obj, "Reflectance")
            restoreProp(obj, "CastShadow")
        end
    end
    if obj:IsA("MeshPart") then
        if on then setProp(obj, "RenderFidelity", Enum.RenderFidelity.Performance)
        else restoreProp(obj, "RenderFidelity") end
    end
    if isEffect(obj) then
        if on then setProp(obj, "Enabled", false) else restoreProp(obj, "Enabled") end
    end
    if obj:IsA("Decal") or obj:IsA("Texture") then
        if on then setProp(obj, "Transparency", 1) else restoreProp(obj, "Transparency") end
    end
    if obj:IsA("Sky") or obj:IsA("Clouds") then
        if on then setProp(obj, "Parent", nil) else restoreProp(obj, "Parent") end
    end
end

local watchConn = nil
local function setWatch(on)
    if watchConn then watchConn:Disconnect() watchConn = nil end
    if on then
        watchConn = workspace.DescendantAdded:Connect(function(obj)
            task.defer(function() if obj.Parent then applyToObject(obj, true) end end)
        end)
    end
end

local function applyFixLag(on)
    for _, obj in ipairs(workspace:GetDescendants()) do
        applyToObject(obj, on)
    end

    for _, obj in ipairs(Lighting:GetChildren()) do
        for _, c in ipairs(POST_CLASSES) do
            if obj:IsA(c) then
                if on then setProp(obj, "Enabled", false) else restoreProp(obj, "Enabled") end
            end
        end
    end

    pcall(function()
        local gs = UserSettings():GetService("UserGameSettings")
        if on then setProp(gs, "SavedQualityLevel", Enum.SavedQualitySetting.QualityLevel1)
        else restoreProp(gs, "SavedQualityLevel") end
    end)

    pcall(function()
        local t = workspace.Terrain
        if on then
            setProp(t, "WaterWaveSize", 0)
            setProp(t, "WaterWaveSpeed", 0)
        else
            restoreProp(t, "WaterWaveSize")
            restoreProp(t, "WaterWaveSpeed")
        end
    end)

    pcall(function()
        if workspace.StreamingEnabled then
            if on then setProp(workspace, "StreamingTargetRadius", 128)
            else restoreProp(workspace, "StreamingTargetRadius") end
        end
    end)

    setWatch(on)
    note("Fix Lag", on and "Đã bật tối ưu" or "Đã trả lại như cũ")
end

local statGui = Instance.new("ScreenGui")
statGui.Name = "TPStats" statGui.ResetOnSpawn = false
local statLabel = Instance.new("TextLabel", statGui)
statLabel.Size = UDim2.fromOffset(160, 28)
statLabel.Position = UDim2.new(0, 10, 0, 10)
statLabel.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
statLabel.BackgroundTransparency = 0.2
statLabel.TextColor3 = Color3.fromRGB(100, 220, 160)
statLabel.Font = Enum.Font.GothamBold
statLabel.TextSize = 13
statLabel.Text = "FPS: -- | Ping: --"
statLabel.Visible = false
Instance.new("UICorner", statLabel).CornerRadius = UDim.new(0, 6)
if not pcall(function() statGui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end) then
    statGui.Parent = Me:WaitForChild("PlayerGui")
end

local frameCount, lastUpdate = 0, os.clock()
RS.RenderStepped:Connect(function()
    if not S.ShowStats then return end
    frameCount += 1
    local now = os.clock()
    if now - lastUpdate < 0.5 then return end
    local fps = math.floor(frameCount / (now - lastUpdate) + 0.5)
    frameCount, lastUpdate = 0, now
    local pingOk, ping = pcall(function()
        return Stats.Network.ServerStatsItem["Data Ping"]:GetValueString()
    end)
    statLabel.Text = "FPS: " .. fps .. " | Ping: " .. (pingOk and ping or "N/A")
end)

local function copyJoinId()
    if type(setclipboard) ~= "function" then return note("Join ID", "Executor không hỗ trợ setclipboard") end
    pcall(setclipboard, game.JobId)
    note("Join ID", "Đã copy: " .. game.JobId)
end

local function joinServer(jobId)
    jobId = (jobId or ""):match("^%s*(.-)%s*$")
    if jobId == "" then return note("Join Server", "Chưa nhập Job ID") end
    local good, err = pcall(function() TS:TeleportToPlaceInstance(game.PlaceId, jobId, Me) end)
    if not good then note("Join Server", "Lỗi: " .. tostring(err)) end
end

local Window = WindUI:CreateWindow({
    Title = "TP Player | made by dang cuto", Icon = "map-pin", Theme = "Dark",
})
pcall(Window.EditOpenButton, Window, { Title = "TP", Icon = "map-pin", Draggable = true })
applyTheme()

local T = Window:Tab({ Title = "Teleport", Icon = "map-pin" })
local img = resolveImage()
T:Paragraph({ Title = "made by dang cuto", Desc = "Teleport tới người chơi chỉ định", Image = img, ImageSize = img and 64 or nil })
T:Input({ Title = "Username người chơi", Value = "", Placeholder = "nhập username...", Callback = function(v) S.Query = v end })
T:Button({
    Title = "TP",
    Callback = function()
        local p = find(S.Query)
        if not p then return note("TP", "Không tìm thấy: " .. tostring(S.Query)) end
        S.Target = p.Name
        local good, info = tp()
        note("TP", good and ("Đã tới " .. info) or info)
    end,
})
local values, labelMap = playerList()
local Dd
Dd = T:Dropdown({
    Title = "Người trong server (bấm để TP)", Values = values,
    Callback = function(label)
        if type(label) ~= "string" then return end
        local name = labelMap[label]
        if not name then return end
        S.Target = name
        local good, info = tp()
        note("TP", good and ("Đã tới " .. info) or info)
    end,
})
local function refreshList(announce)
    local v, m = playerList()
    labelMap = m
    local refreshed = Dd and pcall(Dd.Refresh, Dd, v)
    if announce and not refreshed then
        note("Danh sách", "Bản WindUI này không hỗ trợ Refresh, chạy lại script để cập nhật")
    end
end
T:Button({ Title = "Làm mới danh sách", Callback = function() refreshList(true) end })
P.PlayerAdded:Connect(function() task.defer(refreshList) end)
P.PlayerRemoving:Connect(function() task.defer(refreshList) end)
T:Toggle({ Title = "Tự TP lại khi chết / reset", Value = S.Auto, Callback = function(v) S.Auto = v end })
T:Slider({
    Title = "Chờ sau khi hồi sinh (giây)", Value = { Min = 1, Max = 10, Default = S.Delay }, Step = 0.1,
    Callback = function(v) S.Delay = v end,
})
T:Button({ Title = "Ẩn UI (bấm nút TP để hiện lại)", Callback = function() pcall(Window.Close, Window) end })

local L = Window:Tab({ Title = "Fix Lag", Icon = "zap" })
L:Toggle({
    Title = "Fix Lag (tất cả trong một)", Value = S.FixLag,
    Callback = function(v) S.FixLag = v applyFixLag(v) end,
})
L:Toggle({
    Title = "Hiện FPS & Ping", Value = S.ShowStats,
    Callback = function(v) S.ShowStats = v statLabel.Visible = v end,
})
if S.FixLag then applyFixLag(true) end
statLabel.Visible = S.ShowStats

local J = Window:Tab({ Title = "Server", Icon = "server" })
J:Paragraph({ Title = "Job ID hiện tại", Desc = game.JobId })
J:Button({ Title = "Copy Join ID", Callback = copyJoinId })
J:Input({ Title = "Job ID muốn vào", Value = "", Placeholder = "dán Job ID vào đây...", Callback = function(v) S.JoinId = v end })
J:Button({ Title = "Join server đó", Callback = function() joinServer(S.JoinId) end })

local C = Window:Tab({ Title = "Màu UI", Icon = "palette" })
C:Colorpicker({ Title = "Màu UI", Default = S.Accent, Callback = function(c) S.Accent = c applyTheme() end })

local Save = Window:Tab({ Title = "Cài đặt", Icon = "save" })
Save:Button({
    Title = "Lưu cài đặt",
    Callback = function()
        local good, err = saveSettings()
        note("Cài đặt", good and "Đã lưu" or ("Không lưu được: " .. tostring(err)))
    end,
})
Save:Button({
    Title = "Tải lại cài đặt đã lưu (cần chạy lại script)",
    Callback = function() note("Cài đặt", "Thoát và chạy lại script để áp dụng cài đặt đã lưu nha") end,
})

Me.CharacterAdded:Connect(function(char)
    S.Token += 1
    local mine = S.Token
    if not (S.Auto and S.Target) then return end
    if not char:WaitForChild("HumanoidRootPart", 10) then return end
    task.wait(S.Delay)
    if mine ~= S.Token or not S.Auto then return end
    local good, info = tp()
    note("Auto TP", good and ("Đã tới " .. info) or info)
end)