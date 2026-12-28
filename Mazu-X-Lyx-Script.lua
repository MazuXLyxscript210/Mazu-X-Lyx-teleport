-- Mazu X Lyx Script | WindUI

local Players = game:GetService("Players")
local Me = Players.LocalPlayer

local Config = {
    BEHIND = 3,
    ImageId = "",
    ImageUrl = "https://i.pinimg.com/236x/13/27/55/1327555c23462eba648bc054ca546391.jpg",
}

local S = {
    Query = "",
    Target = nil,
    Auto = true,
    Delay = 2.5,
    Accent = Color3.fromRGB(0, 255, 200),
    Token = 0,
    Flip = false
}

-- Load WindUI
local ok, WindUI = pcall(function()
    return loadstring(game:HttpGet(
        "https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua"
    ))()
end)

if not ok or type(WindUI) ~= "table" then
    warn("[Mazu X Lyx] Không tải được WindUI: " .. tostring(WindUI))
    return
end

-- Notification
local function note(title, content)
    pcall(function()
        WindUI:Notify({
            Title = title,
            Content = content,
            Duration = 3
        })
    end)
end

-- Find player
local function find(query)
    query = (query or ""):lower():match("^%s*(.-)%s*$")

    if query == "" then
        return nil
    end

    local prefix, contains

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= Me then
            local username = player.Name:lower()
            local display = player.DisplayName:lower()

            if username == query or display == query then
                return player
            end

            prefix = prefix or (
                username:sub(1, #query) == query
                or display:sub(1, #query) == query
            ) and player

            contains = contains or (
                username:find(query, 1, true)
                or display:find(query, 1, true)
            ) and player
        end
    end

    return prefix or contains
end

-- Teleport
local function tp()
    local target = S.Target and Players:FindFirstChild(S.Target)

    if not (target and target:IsA("Player")) then
        return false, "Người chơi không còn trong server"
    end

    local myRoot = Me.Character
        and Me.Character:FindFirstChild("HumanoidRootPart")

    local targetRoot = target.Character
        and target.Character:FindFirstChild("HumanoidRootPart")

    if not (myRoot and targetRoot) then
        return false, "Không tìm thấy nhân vật"
    end

    myRoot.CFrame = targetRoot.CFrame
        * CFrame.new(0, 0, Config.BEHIND)

    return true, target.Name
end

-- Theme
local function applyTheme()
    S.Flip = not S.Flip

    local themeName = S.Flip and "MazuThemeA" or "MazuThemeB"
    local color = S.Accent

    WindUI:AddTheme({
        Name = themeName,
        Accent = color,
        Button = color,
        Icon = color,
        Toggle = color,
        Slider = color,
        Checkbox = color,
        Background = Color3.fromRGB(18, 18, 24),
        Text = Color3.fromRGB(255, 255, 255),
    })

    WindUI:SetTheme(themeName)
end

-- Image loader
local function resolveImage()
    if Config.ImageId ~= "" then
        return "rbxassetid://" .. Config.ImageId
    end

    if Config.ImageUrl ~= ""
        and type(writefile) == "function"
        and type(getcustomasset) == "function" then

        local success, data = pcall(function()
            return game:HttpGet(Config.ImageUrl)
        end)

        if success and type(data) == "string" and #data > 0 then
            local wrote = pcall(function()
                writefile("mazu_logo.png", data)
            end)

            if wrote then
                local got, asset = pcall(function()
                    return getcustomasset("mazu_logo.png")
                end)

                if got then
                    return asset
                end
            end
        end
    end

    return nil
end

-- Player list
local function playerList()
    local values = {}
    local map = {}

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= Me then
            local label = player.DisplayName == player.Name
                and player.Name
                or (player.DisplayName .. " (@" .. player.Name .. ")")

            table.insert(values, label)
            map[label] = player.Name
        end
    end

    table.sort(values)

    return values, map
end

-- Create window
local Window = WindUI:CreateWindow({
    Title = "Mazu X Lyx Script",
    Icon = "map-pin",
    Theme = "Dark",
})

pcall(function()
    Window:EditOpenButton({
        Title = "Mazu",
        Icon = "map-pin",
        Draggable = true
    })
end)

applyTheme()

-- Teleport tab
local T = Window:Tab({
    Title = "Teleport",
    Icon = "map-pin"
})

local image = resolveImage()

T:Paragraph({
    Title = "Mazu X Lyx Script",
    Desc = "Teleport tới người chơi chỉ định",
    Image = image,
    ImageSize = image and 64 or nil,
})

-- Username input
T:Input({
    Title = "Username người chơi",
    Value = "",
    Placeholder = "Nhập username...",
    Callback = function(value)
        S.Query = value
    end,
})

-- TP button
T:Button({
    Title = "Teleport",
    Callback = function()
        local player = find(S.Query)

        if not player then
            return note("Teleport", "Không tìm thấy người chơi")
        end

        S.Target = player.Name

        local success, info = tp()

        note("Mazu X Lyx", success
            and ("Đã tới " .. info)
            or info)
    end,
})

-- Player dropdown
local values, labelMap = playerList()
local Dropdown

Dropdown = T:Dropdown({
    Title = "Người trong server",
    Values = values,

    Callback = function(label)
        if type(label) ~= "string" then
            return
        end

        local name = labelMap[label]

        if not name then
            return
        end

        S.Target = name

        local success, info = tp()

        note("Teleport", success
            and ("Đã tới " .. info)
            or info)
    end,
})

-- Refresh player list
local function refreshList(announce)
    local newValues, newMap = playerList()

    labelMap = newMap

    local success = Dropdown and pcall(
        Dropdown.Refresh,
        Dropdown,
        newValues
    )

    if announce and not success then
        note(
            "Danh sách",
            "Hãy chạy lại script để cập nhật danh sách"
        )
    end
end

T:Button({
    Title = "Làm mới danh sách",
    Callback = function()
        refreshList(true)
    end,
})

Players.PlayerAdded:Connect(function()
    task.defer(refreshList)
end)

Players.PlayerRemoving:Connect(function()
    task.defer(refreshList)
end)

-- Auto TP toggle
T:Toggle({
    Title = "Tự TP khi hồi sinh",
    Value = S.Auto,

    Callback = function(value)
        S.Auto = value
    end,
})

-- Respawn delay
T:Slider({
    Title = "Thời gian chờ hồi sinh",
    Value = {
        Min = 1,
        Max = 10,
        Default = S.Delay
    },
    Step = 0.1,

    Callback = function(value)
        S.Delay = value
    end,
})

-- Hide UI
T:Button({
    Title = "Đóng giao diện",
    Callback = function()
        pcall(function()
            Window:Close()
        end)
    end,
})

-- Color tab
local C = Window:Tab({
    Title = "Màu giao diện",
    Icon = "palette"
})

C:Colorpicker({
    Title = "Màu chủ đạo",
    Default = S.Accent,

    Callback = function(color)
        S.Accent = color
        applyTheme()
    end,
})

-- Auto TP after respawn
Me.CharacterAdded:Connect(function(character)
    S.Token += 1

    local token = S.Token

    if not (S.Auto and S.Target) then
        return
    end

    if not character:WaitForChild("HumanoidRootPart", 10) then
        return
    end

    task.wait(S.Delay)

    if token ~= S.Token or not S.Auto then
        return
    end

    local success, info = tp()

    note("Mazu Auto TP", success
        and ("Đã tới " .. info)
        or info)
end)

note("Mazu X Lyx Script", "Script đã khởi tạo")
