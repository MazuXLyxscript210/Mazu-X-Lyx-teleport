-- TPPlayer (WindUI) | made by dang cuto
local P = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local TS = game:GetService("TeleportService")
local HS = game:GetService("HttpService")
local Me = P.LocalPlayer

local Config = {
    BEHIND = 3,
    ImageId = "",
    ImageUrl = "https://i.pinimg.com/236x/13/27/55/1327555c23462eba648bc054ca546391.jpg",
    SettingsFile = "TPPlayer_Settings.json",
}

local S = {
    Query = "",
    Target = nil,
    Auto = true,
    Delay = 2.5,
    Accent = Color3.fromRGB(0, 255, 200),
    Token = 0,
    Flip = false,
    AutoClean = false,
    JoinId = "",
}

-- ===== lưu / tải cài đặt (cần executor có writefile/readfile/isfile) =====
local function hasFileIO()
    return type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
end

local function saveSettings()
    if not hasFileIO() then return false, "Executor không hỗ trợ writefile/readfile" end
    local data = {
        Auto = S.Auto, Delay = S.Delay, AutoClean = S.AutoClean,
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
    if type(data.AutoClean) == "boolean" then S.AutoClean = data.AutoClean end
    if type(data.ImageId) == "string" then Config.ImageId = data.ImageId end
    if type(data.ImageUrl) == "string" then Config.ImageUrl = data.ImageUrl end
    if type(data.Accent) == "table" and data.Accent.R then
        S.Accent = Color3.new(data.Accent.R, data.Accent.G, data.Accent.B)
    end
    return true
end

loadSettings()

-- Load WindUI
local ok, WindUI = pcall(function()
    return loadstring(game:HttpGet(
        "https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua"
    ))()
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

-- ===== fix lag =====
local EFFECT_CLASSES = { "ParticleEmitter", "Trail", "Beam", "Smoke", "Fire", "Sparkles" }

local function fixLagOnce()
    local n = 0

    pcall(function()
        local clouds = Lighting:FindFirstChildWhichIsA("Clouds")
        if clouds then clouds:Destroy() n += 1 end
    end)
    pcall(function()
        local sky = Lighting:FindFirstChildWhichIsA("Sky")
        if sky then sky:Destroy() n += 1 end
    end)

    for _, v in ipairs(Lighting:GetChildren()) do
        if v:IsA("PostEffect") then pcall(v.Destroy, v) n += 1 end
    end

    pcall(function() Lighting.GlobalShadows = false end)
    pcall(function() Lighting.Technology = Enum.Technology.Compatibility end)

    pcall(function()
        local gs = UserSettings():GetService("UserGameSettings")
        gs.SavedQualityLevel = Enum.SavedQualitySetting.QualityLevel1
    end)

    pcall(function() workspace.Terrain.Decoration = false end)

    for _, d in ipairs(workspace:GetDescendants()) do
        if table.find(EFFECT_CLASSES, d.ClassName) then
            pcall(d.Destroy, d)
            n += 1
        end
    end

    note("Fix Lag", "Đã dọn " .. n .. " thứ, tắt bóng đổ + hạ chất lượng đồ hoạ")
end

local function stripDecals()
    local n = 0
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("Decal") or d:IsA("Texture") then
            pcall(d.Destroy, d)
            n += 1
        end
    end
    note("Fix Lag", "Đã xoá " .. n .. " decal/texture")
end

local cleanConn = nil
local function setAutoClean(v)
    S.AutoClean = v
    if cleanConn then cleanConn:Disconnect() cleanConn = nil end
    if v then
        cleanConn = workspace.DescendantAdded:Connect(function(d)
            if table.find(EFFECT_CLASSES, d.ClassName) then pcall(d.Destroy, d) end
        end)
    end
end

-- ===== join server =====
local function copyJoinId()
    if type(setclipboard) ~= "function" then
        return note("Join ID", "Executor không hỗ trợ setclipboard")
    end
    pcall(setclipboard, game.JobId)
    note("Join ID", "Đã copy: " .. game.JobId)
end

local function joinServer(jobId)
    jobId = (jobId or ""):match("^%s*(.-)%s*$")
    if jobId == "" then return note("Join Server", "Chưa nhập Job ID") end
    local good, err = pcall(function()
        TS:TeleportToPlaceInstance(game.PlaceId, jobId, Me)
    end)
    if not good then note("Join Server", "Lỗi: " .. tostring(err)) end
end

-- ===== UI =====
local Window = WindUI:CreateWindow({
    Title = "TP Player | made by dang cuto",
    Icon = "map-pin",
    Theme = "Dark",
})
pcall(Window.EditOpenButton, Window, { Title = "TP", Icon = "map-pin", Draggable = true })
applyTheme()

local T = Window:Tab({ Title = "Teleport", Icon = "map-pin" })
local img = resolveImage()
T:Paragraph({
    Title = "made by dang cuto",
    Desc = "Teleport tới người chơi chỉ định",
    Image = img, ImageSize = img and 64 or nil,
})
T:Input({
    Title = "Username người chơi", Value = "", Placeholder = "nhập username...",
    Callback = function(v) S.Query = v end,
})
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
    Title = "Chờ sau khi hồi sinh (giây)",
    Value = { Min = 1, Max = 10, Default = S.Delay }, Step = 0.1,
    Callback = function(v) S.Delay = v end,
})
T:Button({ Title = "Ẩn UI (bấm nút TP để hiện lại)", Callback = function() pcall(Window.Close, Window) end })

local L = Window:Tab({ Title = "Fix Lag", Icon = "zap" })
L:Button({ Title = "Fix Lag ngay", Callback = fixLagOnce })
L:Toggle({
    Title = "Tự động dọn hiệu ứng mới (particle/trail/beam...)",
    Value = S.AutoClean, Callback = setAutoClean,
})
L:Button({ Title = "Xoá decal/texture (đỡ load hình, UI có thể mất icon)", Callback = stripDecals })
if S.AutoClean then setAutoClean(true) end

local J = Window:Tab({ Title = "Server", Icon = "server" })
J:Paragraph({ Title = "Job ID hiện tại", Desc = game.JobId })
J:Button({ Title = "Copy Join ID", Callback = copyJoinId })
J:Input({
    Title = "Job ID muốn vào", Value = "", Placeholder = "dán Job ID vào đây...",
    Callback = function(v) S.JoinId = v end,
})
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
    Callback = function()
        note("Cài đặt", "Thoát và chạy lại script để áp dụng cài đặt đã lưu nha")
    end,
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