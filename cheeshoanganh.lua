
--[[
    HOANGANH MRCHEES | v0.8
    Local chessboard UI for a Roblox client.

    v0.8 changes:
    - Classic Staunton-inspired vector pieces with clearer silhouettes.
    - Vietnamese UI labels and messages.
    - Dedicated castling menu: kingside, queenside, cancel.
    - Revalidated moves at commit time; strict side-to-move guard.
    - Safer castling, en-passant, promotion, undo and board flipping.
    - Improved AI move ordering/evaluation and shared alpha-beta bounds.

    Note: This is a local chessboard UI. It does not control or modify a Roblox game.
]]

--==============================================================
-- SERVICES AND CLEANUP
--==============================================================
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
if not player then
    return
end

local playerGui = player:WaitForChild("PlayerGui")
local oldGui = playerGui:FindFirstChild("HoanganhMrchees")
if oldGui then
    oldGui:Destroy()
end

local destroyed = false
local cameraConnection = nil
local globalConnections = {}
local function trackConnection(connection)
    table.insert(globalConnections, connection)
    return connection
end

local scaleFactor = 1
local isPortrait = false
local previousPortrait = nil
local squareTextSize = 44

--==============================================================
-- UI HELPERS
--==============================================================
local function make(className, properties, parent)
    local object = Instance.new(className)
    for key, value in pairs(properties) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local function round(parent, radius)
    return make("UICorner", {
        CornerRadius = UDim.new(0, radius or 10)
    }, parent)
end

local function stroke(parent, color, thickness, transparency)
    return make("UIStroke", {
        Color = color,
        Thickness = thickness or 1,
        Transparency = transparency or 0
    }, parent)
end

local function makeTextButton(parent, name, caption, size, position, color, textSize, zIndex)
    local button = make("TextButton", {
        Name = name,
        Size = size,
        Position = position,
        BackgroundColor3 = color or Color3.fromRGB(42, 52, 71),
        BorderSizePixel = 0,
        Text = caption,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = textSize or 14,
        Font = Enum.Font.GothamBold,
        TextWrapped = true,
        AutoButtonColor = true,
        ZIndex = zIndex or 2
    }, parent)
    round(button, 9)
    return button
end

local gui = make("ScreenGui", {
    Name = "HoanganhMrchees",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 999,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling
}, playerGui)

--==============================================================
-- MAIN WINDOW
--==============================================================
local root = make("Frame", {
    Name = "Main",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(760, 610),
    BackgroundColor3 = Color3.fromRGB(17, 23, 36),
    BorderSizePixel = 0,
    ClipsDescendants = false
}, gui)
round(root, 16)
stroke(root, Color3.fromRGB(73, 91, 117), 1.5, 0.12)

local rootScale = make("UIScale", {Scale = 1}, root)
local logo = make("TextLabel", {
    Name = "Logo",
    Size = UDim2.fromOffset(34, 34),
    Position = UDim2.fromOffset(10, 7),
    BackgroundTransparency = 1,
    Text = "♛",
    TextColor3 = Color3.fromRGB(255, 194, 72),
    TextSize = 28,
    Font = Enum.Font.SourceSansBold
}, root)

local title = make("TextButton", {
    Name = "TitleDragArea",
    Size = UDim2.fromOffset(520, 34),
    Position = UDim2.fromOffset(47, 7),
    BackgroundTransparency = 1,
    Text = "HOANGANH MRCHEES  |  v0.8",
    TextColor3 = Color3.fromRGB(245, 247, 252),
    TextSize = 20,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
    AutoButtonColor = false,
    Active = true
}, root)

local function headerButton(name, caption, color)
    local button = make("TextButton", {
        Name = name,
        Size = UDim2.fromOffset(25, 25),
        BackgroundColor3 = color or Color3.fromRGB(48, 60, 80),
        BorderSizePixel = 0,
        Text = caption,
        TextColor3 = Color3.new(1, 1, 1),
        TextSize = 15,
        Font = Enum.Font.GothamBold
    }, root)
    round(button, 7)
    return button
end

local smallerButton = headerButton("Smaller", "−")
local largerButton = headerButton("Larger", "+")
local minimizeButton = headerButton("Minimize", "_ ")
local closeButton = headerButton("Close", "×", Color3.fromRGB(145, 57, 66))

local miniLauncher = make("TextButton", {
    Name = "MiniLauncher",
    Size = UDim2.fromOffset(54, 48),
    AnchorPoint = Vector2.new(0, 0.5),
    Position = UDim2.new(0, 12, 0.48, 0),
    BackgroundColor3 = Color3.fromRGB(30, 112, 190),
    BorderSizePixel = 0,
    Text = "MR",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 20,
    Font = Enum.Font.GothamBold,
    Visible = false
}, gui)
round(miniLauncher, 11)
stroke(miniLauncher, Color3.fromRGB(91, 164, 232), 1.5)

--==============================================================
-- TABS
--==============================================================
local tabs = make("Frame", {
    Name = "Tabs",
    Size = UDim2.fromOffset(468, 38),
    Position = UDim2.fromOffset(14, 51),
    BackgroundColor3 = Color3.fromRGB(34, 42, 58),
    BorderSizePixel = 0
}, root)
round(tabs, 10)

local playTab = makeTextButton(
    tabs, "PlayMode", "♟  CHƠI CỜ",
    UDim2.new(0.5, -3, 1, -4), UDim2.fromOffset(2, 2),
    Color3.fromRGB(29, 132, 245), 15, 2
)
local analysisTab = makeTextButton(
    tabs, "AnalysisMode", "▥  PHÂN TÍCH AI",
    UDim2.new(0.5, -3, 1, -4), UDim2.new(0.5, 1, 0, 2),
    Color3.fromRGB(43, 51, 68), 15, 2
)

--==============================================================
-- CHESSBOARD
--==============================================================
local boardFrame = make("Frame", {
    Name = "Board",
    Size = UDim2.fromOffset(448, 448),
    Position = UDim2.fromOffset(36, 108),
    BackgroundColor3 = Color3.fromRGB(34, 38, 47),
    BorderSizePixel = 0,
    ClipsDescendants = true
}, root)
round(boardFrame, 5)
stroke(boardFrame, Color3.fromRGB(212, 190, 163), 1, 0.25)

local boardGrid = make("UIGridLayout", {
    CellSize = UDim2.fromOffset(56, 56),
    CellPadding = UDim2.fromOffset(0, 0),
    FillDirection = Enum.FillDirection.Horizontal,
    FillDirectionMaxCells = 8,
    SortOrder = Enum.SortOrder.LayoutOrder,
    StartCorner = Enum.StartCorner.TopLeft
}, boardFrame)

local rankLabels = {}
local fileLabels = {}
for i = 1, 8 do
    rankLabels[i] = make("TextLabel", {
        Name = "Rank_" .. i,
        Size = UDim2.fromOffset(25, 56),
        Position = UDim2.fromOffset(5, 108 + (i - 1) * 56),
        BackgroundTransparency = 1,
        Text = tostring(9 - i),
        TextColor3 = Color3.fromRGB(237, 239, 245),
        TextSize = 15,
        Font = Enum.Font.GothamMedium
    }, root)

    fileLabels[i] = make("TextLabel", {
        Name = "File_" .. i,
        Size = UDim2.fromOffset(56, 22),
        Position = UDim2.fromOffset(36 + (i - 1) * 56, 560),
        BackgroundTransparency = 1,
        Text = string.char(96 + i):upper(),
        TextColor3 = Color3.fromRGB(237, 239, 245),
        TextSize = 14,
        Font = Enum.Font.GothamMedium
    }, root)
end

--==============================================================
-- SIDE PANEL AND CONTROLS
--==============================================================
local sidePanel = make("Frame", {
    Name = "SidePanel",
    Size = UDim2.fromOffset(248, 480),
    Position = UDim2.fromOffset(500, 104),
    BackgroundColor3 = Color3.fromRGB(21, 28, 43),
    BorderSizePixel = 0
}, root)
round(sidePanel, 15)
stroke(sidePanel, Color3.fromRGB(66, 80, 105), 1, 0.25)

local controls = make("Frame", {
    Name = "Controls",
    Size = UDim2.fromOffset(228, 228),
    Position = UDim2.fromOffset(10, 12),
    BackgroundTransparency = 1
}, sidePanel)

local function makeControl(name, caption, x, y, width, height, primary)
    local button = makeTextButton(
        controls,
        name,
        caption,
        UDim2.fromOffset(width, height),
        UDim2.fromOffset(x, y),
        primary and Color3.fromRGB(27, 132, 246) or Color3.fromRGB(42, 52, 71),
        primary and 16 or 13,
        2
    )
    if primary then
        stroke(button, Color3.fromRGB(91, 176, 255), 1)
    end
    return button
end

local analyzeButton = makeControl("Analyze", "💡  GỢI Ý NƯỚC ĐI", 4, 0, 220, 58, true)
local flipButton = makeControl("Flip", "⟳  ĐỔI GÓC NHÌN", 4, 68, 220, 44, false)
local castleButton = makeControl("Castle", "♔  NHẬP THÀNH", 4, 122, 220, 44, false)
local undoButton = makeControl("Undo", "↶  HOÀN TÁC", 4, 180, 106, 38, false)
local resetButton = makeControl("Reset", "⟳  ĐẶT LẠI", 118, 180, 106, 38, false)

local statusLabel = make("TextLabel", {
    Name = "Status",
    Size = UDim2.fromOffset(228, 52),
    Position = UDim2.fromOffset(10, 244),
    BackgroundColor3 = Color3.fromRGB(34, 43, 60),
    BorderSizePixel = 0,
    Text = "Lượt đi: Trắng",
    TextColor3 = Color3.fromRGB(232, 237, 246),
    TextSize = 13,
    Font = Enum.Font.GothamMedium,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Center,
    TextYAlignment = Enum.TextYAlignment.Center
}, sidePanel)
round(statusLabel, 10)

local analysisLabel = make("TextLabel", {
    Name = "AnalysisResult",
    Size = UDim2.fromOffset(228, 156),
    Position = UDim2.fromOffset(10, 306),
    BackgroundColor3 = Color3.fromRGB(29, 36, 51),
    BorderSizePixel = 0,
    Text = "PHÂN TÍCH AI\nNhấn GỢI Ý để tìm nước đi.",
    TextColor3 = Color3.fromRGB(205, 216, 232),
    TextSize = 12,
    Font = Enum.Font.Gotham,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Center
}, sidePanel)
round(analysisLabel, 10)

-- Castling choice modal. A choice is committed only after the user taps it.
local castleOverlay = make("Frame", {
    Name = "CastlingOverlay",
    Size = UDim2.fromScale(1, 1),
    Position = UDim2.fromScale(0, 0),
    BackgroundColor3 = Color3.fromRGB(0, 0, 0),
    BackgroundTransparency = 0.38,
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 30
}, root)
local castleDialog = make("Frame", {
    Name = "CastlingDialog",
    Size = UDim2.fromOffset(300, 190),
    Position = UDim2.fromOffset(30, 235),
    BackgroundColor3 = Color3.fromRGB(23, 32, 49),
    BorderSizePixel = 0,
    ZIndex = 31
}, castleOverlay)
round(castleDialog, 14)
stroke(castleDialog, Color3.fromRGB(105, 132, 169), 1.5)
local castleTitle = make("TextLabel", {
    Name = "CastlingTitle",
    Size = UDim2.new(1, -20, 0, 36),
    Position = UDim2.fromOffset(10, 8),
    BackgroundTransparency = 1,
    Text = "CHỌN KIỂU NHẬP THÀNH",
    TextColor3 = Color3.fromRGB(245, 247, 252),
    TextSize = 15,
    Font = Enum.Font.GothamBold,
    ZIndex = 32
}, castleDialog)
local castleShortButton = makeTextButton(
    castleDialog, "CastleShort", "NHẬP THÀNH GẦN  (O-O)",
    UDim2.new(1, -24, 0, 38), UDim2.fromOffset(12, 50),
    Color3.fromRGB(38, 111, 82), 13, 32
)
local castleLongButton = makeTextButton(
    castleDialog, "CastleLong", "NHẬP THÀNH XA  (O-O-O)",
    UDim2.new(1, -24, 0, 38), UDim2.fromOffset(12, 96),
    Color3.fromRGB(38, 92, 139), 13, 32
)
local castleCancelButton = makeTextButton(
    castleDialog, "CastleCancel", "HỦY",
    UDim2.new(1, -24, 0, 30), UDim2.fromOffset(12, 144),
    Color3.fromRGB(75, 81, 94), 12, 32
)

--==============================================================
-- RESPONSIVE LAYOUT
--==============================================================
local function fitScale(viewport, portrait)
    local width = portrait and 360 or 780
    local height = portrait and 700 or 630
    local fit = math.min(
        0.94,
        (viewport.X - 18) / width,
        (viewport.Y - 28) / height
    )
    return math.clamp(fit, 0.36, 0.94)
end

local function layoutUI()
    local camera = Workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize or Vector2.new(844, 390)
    local nextPortrait = viewport.X < viewport.Y

    if previousPortrait ~= nil and previousPortrait ~= nextPortrait then
        root.Position = UDim2.fromScale(0.5, 0.5)
    end

    isPortrait = nextPortrait
    previousPortrait = nextPortrait
    rootScale.Scale = math.clamp(fitScale(viewport, isPortrait) * scaleFactor, 0.36, 1.08)

    if isPortrait then
        root.Size = UDim2.fromOffset(360, 680)
        logo.Position = UDim2.fromOffset(8, 6)
        logo.Size = UDim2.fromOffset(30, 32)
        logo.TextSize = 24
        title.Position = UDim2.fromOffset(39, 7)
        title.Size = UDim2.fromOffset(180, 30)
        title.TextSize = 14
        smallerButton.Position = UDim2.fromOffset(226, 9)
        largerButton.Position = UDim2.fromOffset(252, 9)
        minimizeButton.Position = UDim2.fromOffset(278, 9)
        closeButton.Position = UDim2.fromOffset(310, 9)

        tabs.Position = UDim2.fromOffset(12, 46)
        tabs.Size = UDim2.fromOffset(336, 32)
        playTab.TextSize = 12
        analysisTab.TextSize = 12

        boardFrame.Position = UDim2.fromOffset(28, 88)
        boardFrame.Size = UDim2.fromOffset(304, 304)
        boardGrid.CellSize = UDim2.fromOffset(38, 38)
        squareTextSize = 31

        for i = 1, 8 do
            rankLabels[i].Position = UDim2.fromOffset(3, 88 + (i - 1) * 38)
            rankLabels[i].Size = UDim2.fromOffset(22, 38)
            rankLabels[i].TextSize = 12
            fileLabels[i].Position = UDim2.fromOffset(28 + (i - 1) * 38, 393)
            fileLabels[i].Size = UDim2.fromOffset(38, 18)
            fileLabels[i].TextSize = 11
        end

        sidePanel.Position = UDim2.fromOffset(12, 416)
        sidePanel.Size = UDim2.fromOffset(336, 256)
        controls.Position = UDim2.fromOffset(6, 7)
        controls.Size = UDim2.fromOffset(324, 150)
        analyzeButton.Position = UDim2.fromOffset(4, 0)
        analyzeButton.Size = UDim2.fromOffset(316, 38)
        analyzeButton.TextSize = 14
        flipButton.Position = UDim2.fromOffset(4, 44)
        flipButton.Size = UDim2.fromOffset(316, 28)
        flipButton.TextSize = 11

        castleButton.Position = UDim2.fromOffset(4, 77)
        castleButton.Size = UDim2.fromOffset(316, 28)
        castleButton.TextSize = 11
        undoButton.Position = UDim2.fromOffset(4, 112)
        undoButton.Size = UDim2.fromOffset(150, 28)
        undoButton.TextSize = 11
        resetButton.Position = UDim2.fromOffset(170, 112)
        resetButton.Size = UDim2.fromOffset(150, 28)
        resetButton.TextSize = 11

        statusLabel.Position = UDim2.fromOffset(10, 160)
        statusLabel.Size = UDim2.fromOffset(316, 37)
        statusLabel.TextSize = 11
        analysisLabel.Position = UDim2.fromOffset(10, 203)
        analysisLabel.Size = UDim2.fromOffset(316, 45)
        analysisLabel.TextSize = 10
        castleDialog.Position = UDim2.fromOffset(30, 245)
    else
        root.Size = UDim2.fromOffset(760, 610)
        logo.Position = UDim2.fromOffset(10, 7)
        logo.Size = UDim2.fromOffset(34, 34)
        logo.TextSize = 28
        title.Position = UDim2.fromOffset(47, 7)
        title.Size = UDim2.fromOffset(520, 34)
        title.TextSize = 20
        smallerButton.Position = UDim2.fromOffset(647, 10)
        largerButton.Position = UDim2.fromOffset(676, 10)
        minimizeButton.Position = UDim2.fromOffset(705, 10)
        closeButton.Position = UDim2.fromOffset(734, 10)

        tabs.Position = UDim2.fromOffset(14, 51)
        tabs.Size = UDim2.fromOffset(468, 38)
        playTab.TextSize = 15
        analysisTab.TextSize = 15
        boardFrame.Position = UDim2.fromOffset(36, 108)
        boardFrame.Size = UDim2.fromOffset(448, 448)
        boardGrid.CellSize = UDim2.fromOffset(56, 56)
        squareTextSize = 46

        for i = 1, 8 do
            rankLabels[i].Position = UDim2.fromOffset(5, 108 + (i - 1) * 56)
            rankLabels[i].Size = UDim2.fromOffset(25, 56)
            rankLabels[i].TextSize = 15
            fileLabels[i].Position = UDim2.fromOffset(36 + (i - 1) * 56, 560)
            fileLabels[i].Size = UDim2.fromOffset(56, 22)
            fileLabels[i].TextSize = 14
        end

        sidePanel.Position = UDim2.fromOffset(500, 104)
        sidePanel.Size = UDim2.fromOffset(248, 480)
        controls.Position = UDim2.fromOffset(10, 12)
        controls.Size = UDim2.fromOffset(228, 228)
        analyzeButton.Position = UDim2.fromOffset(4, 0)
        analyzeButton.Size = UDim2.fromOffset(220, 58)
        analyzeButton.TextSize = 16
        flipButton.Position = UDim2.fromOffset(4, 68)
        flipButton.Size = UDim2.fromOffset(220, 44)
        flipButton.TextSize = 13
        castleButton.Position = UDim2.fromOffset(4, 122)
        castleButton.Size = UDim2.fromOffset(220, 44)
        castleButton.TextSize = 13
        undoButton.Position = UDim2.fromOffset(4, 180)
        undoButton.Size = UDim2.fromOffset(106, 38)
        undoButton.TextSize = 12
        resetButton.Position = UDim2.fromOffset(118, 180)
        resetButton.Size = UDim2.fromOffset(106, 38)
        resetButton.TextSize = 12
        statusLabel.Position = UDim2.fromOffset(10, 244)
        statusLabel.Size = UDim2.fromOffset(228, 52)
        statusLabel.TextSize = 13
        analysisLabel.Position = UDim2.fromOffset(10, 306)
        analysisLabel.Size = UDim2.fromOffset(228, 156)
        analysisLabel.TextSize = 12
        castleDialog.Position = UDim2.fromOffset(230, 205)
    end
end

local function setPanelScale(direction)
    scaleFactor = math.clamp(scaleFactor + direction * 0.08, 0.72, 1.25)
    layoutUI()
end

smallerButton.Activated:Connect(function() setPanelScale(-1) end)
largerButton.Activated:Connect(function() setPanelScale(1) end)
minimizeButton.Activated:Connect(function()
    root.Visible = false
    miniLauncher.Visible = true
end)
miniLauncher.Activated:Connect(function()
    root.Visible = true
    miniLauncher.Visible = false
end)
closeButton.Activated:Connect(function()
    destroyed = true
    if cameraConnection then
        cameraConnection:Disconnect()
        cameraConnection = nil
    end
    for _, connection in ipairs(globalConnections) do
        pcall(function() connection:Disconnect() end)
    end
    gui:Destroy()
end)

-- Window dragging.
local dragging = false
local dragStart = nil
local panelStart = nil
title.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        panelStart = root.Position
    end
end)
trackConnection(UserInputService.InputChanged:Connect(function(input)
    if not dragging or not dragStart or not panelStart then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then
        local delta = input.Position - dragStart
        root.Position = UDim2.new(
            panelStart.X.Scale, panelStart.X.Offset + delta.X,
            panelStart.Y.Scale, panelStart.Y.Offset + delta.Y
        )
    end
end))
trackConnection(UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
        dragStart = nil
        panelStart = nil
    end
end))

local function watchCamera()
    if cameraConnection then
        cameraConnection:Disconnect()
        cameraConnection = nil
    end
    local camera = Workspace.CurrentCamera
    if camera then
        cameraConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutUI)
    end
    layoutUI()
end
trackConnection(Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera))
watchCamera()

--==============================================================
-- CHESS STATE
--==============================================================
local files = {"a", "b", "c", "d", "e", "f", "g", "h"}

local function initialBoard()
    return {
        {"r", "n", "b", "q", "k", "b", "n", "r"},
        {"p", "p", "p", "p", "p", "p", "p", "p"},
        {"", "", "", "", "", "", "", ""},
        {"", "", "", "", "", "", "", ""},
        {"", "", "", "", "", "", "", ""},
        {"", "", "", "", "", "", "", ""},
        {"P", "P", "P", "P", "P", "P", "P", "P"},
        {"R", "N", "B", "Q", "K", "B", "N", "R"}
    }
end

local function newState()
    return {
        board = initialBoard(),
        turn = true,
        castling = {K = true, Q = true, k = true, q = true},
        ep = nil
    }
end

local state = newState()
local history = {}
local selected = nil
local selectedMoves = {}
local flipped = false
local currentTab = "PLAY"
local squareButtons = {}
local suggestedMove = nil
local analyzing = false
local gameOver = false
local positionVersion = 0

--==============================================================
-- STATE HELPERS
--==============================================================
local function cloneState(source)
    local boardCopy = {}
    for r = 1, 8 do
        boardCopy[r] = {}
        for c = 1, 8 do
            boardCopy[r][c] = source.board[r][c]
        end
    end

    local rights = {}
    for key, value in pairs(source.castling) do
        rights[key] = value
    end

    local epCopy = nil
    if source.ep then
        epCopy = {r = source.ep.r, c = source.ep.c}
    end

    return {
        board = boardCopy,
        turn = source.turn,
        castling = rights,
        ep = epCopy
    }
end

local function inside(r, c)
    return r >= 1 and r <= 8 and c >= 1 and c <= 8
end

local function isWhite(piece)
    return piece ~= "" and piece == string.upper(piece)
end

local function sameSide(a, b)
    return a ~= "" and b ~= "" and isWhite(a) == isWhite(b)
end

local function pieceName(piece)
    local names = {P = "Tốt", N = "Mã", B = "Tượng", R = "Xe", Q = "Hậu", K = "Vua"}
    if not piece or piece == "" then return "Quân" end
    return names[string.upper(piece)] or "Quân"
end

local function squareName(r, c)
    return files[c] .. tostring(9 - r)
end

local function invalidateSuggestion()
    positionVersion += 1
    suggestedMove = nil
end

--==============================================================
-- STAUNTON-INSPIRED VECTOR PIECES
--==============================================================
local function piecePart(parent, name, x, y, width, height, fillColor, outlineColor, radius, rotation)
    local part = make("Frame", {
        Name = name,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(x, y),
        Size = UDim2.fromScale(width, height),
        BackgroundColor3 = fillColor,
        BorderSizePixel = 0,
        Rotation = rotation or 0,
        ZIndex = parent.ZIndex + 1,
        Active = false,
        Selectable = false
    }, parent)
    round(part, math.floor((radius or 0.18) * 30))
    stroke(part, outlineColor, 1.15, 0)
    return part
end

local function drawChessPiece(parent, piece)
    local white = isWhite(piece)
    local fill = white and Color3.fromRGB(250, 247, 238) or Color3.fromRGB(43, 48, 57)
    local outline = white and Color3.fromRGB(74, 68, 61) or Color3.fromRGB(224, 215, 198)
    local accent = white and Color3.fromRGB(222, 211, 191) or Color3.fromRGB(83, 91, 103)

    local function part(name, x, y, w, h, radius, rotation, color)
        return piecePart(parent, name, x, y, w, h, color or fill, outline, radius, rotation)
    end

    -- Shared turned base and highlight.
    part("BaseFoot", 0.50, 0.91, 0.76, 0.085, 0.28)
    part("BaseStep", 0.50, 0.81, 0.59, 0.085, 0.22)
    part("BaseHighlight", 0.50, 0.865, 0.48, 0.025, 0.3, 0, accent)

    local kind = string.upper(piece)
    if kind == "P" then
        -- Pawn: round head, narrow collar and broad tapered-looking body.
        part("PawnBody", 0.50, 0.65, 0.39, 0.28, 0.38)
        part("PawnShoulder", 0.50, 0.54, 0.48, 0.105, 0.28)
        part("PawnNeck", 0.50, 0.43, 0.20, 0.18, 0.25)
        part("PawnHead", 0.50, 0.245, 0.285, 0.285, 1)
        part("PawnCollar", 0.50, 0.405, 0.30, 0.055, 0.4, 0, accent)

    elseif kind == "R" then
        -- Rook: unmistakable tower body and crenellated top.
        part("RookTower", 0.50, 0.59, 0.48, 0.42, 0.09)
        part("RookShoulder", 0.50, 0.39, 0.60, 0.11, 0.08)
        part("RookTopBand", 0.50, 0.285, 0.60, 0.075, 0.06)
        for i, x in ipairs({0.30, 0.50, 0.70}) do
            part("RookMerlon" .. i, x, 0.17, 0.15, 0.18, 0.035)
        end
        part("RookCenterLine", 0.50, 0.58, 0.045, 0.30, 0.2, 0, accent)

    elseif kind == "N" then
        -- Knight: horse profile with neck, muzzle, ear, mane and eye.
        part("KnightChest", 0.45, 0.66, 0.43, 0.31, 0.20, -7)
        part("KnightNeck", 0.43, 0.49, 0.30, 0.43, 0.16, -18)
        part("KnightHead", 0.55, 0.30, 0.36, 0.27, 0.24, -8)
        part("KnightMuzzle", 0.70, 0.38, 0.25, 0.12, 0.18, 8)
        part("KnightEar", 0.44, 0.135, 0.105, 0.22, 0.10, -17)
        part("KnightMane", 0.31, 0.37, 0.10, 0.32, 0.12, -23, accent)
        part("KnightEye", 0.61, 0.285, 0.055, 0.055, 1, 0, outline)

    elseif kind == "B" then
        -- Bishop: mitre-shaped head with diagonal slit.
        part("BishopBody", 0.50, 0.65, 0.40, 0.31, 0.34)
        part("BishopShoulder", 0.50, 0.50, 0.47, 0.12, 0.25)
        part("BishopNeck", 0.50, 0.405, 0.22, 0.18, 0.20)
        part("BishopMitre", 0.50, 0.235, 0.27, 0.29, 0.42)
        part("BishopSlit", 0.52, 0.235, 0.055, 0.22, 0.2, 36, accent)
        part("BishopTip", 0.50, 0.075, 0.07, 0.07, 1)

    elseif kind == "Q" then
        -- Queen: rounded crown with five distinct points.
        part("QueenBody", 0.50, 0.65, 0.44, 0.30, 0.32)
        part("QueenNeck", 0.50, 0.45, 0.24, 0.18, 0.22)
        part("QueenCollar", 0.50, 0.37, 0.55, 0.09, 0.18)
        part("QueenCrownBand", 0.50, 0.285, 0.59, 0.10, 0.12)
        for i, x in ipairs({0.25, 0.375, 0.50, 0.625, 0.75}) do
            local y = (i == 3) and 0.125 or 0.17
            part("QueenPoint" .. i, x, y, 0.115, 0.16, 1)
        end

    elseif kind == "K" then
        -- King: tall crown and unmistakable cross.
        part("KingBody", 0.50, 0.65, 0.44, 0.30, 0.32)
        part("KingNeck", 0.50, 0.44, 0.24, 0.19, 0.22)
        part("KingCollar", 0.50, 0.355, 0.55, 0.08, 0.16)
        part("KingHead", 0.50, 0.245, 0.19, 0.18, 0.9)
        part("KingCrossVertical", 0.50, 0.105, 0.075, 0.25, 0.06)
        part("KingCrossHorizontal", 0.50, 0.105, 0.29, 0.075, 0.06)
    end
end

--==============================================================
-- CHESS RULES: ATTACKS AND CHECK
--==============================================================
local function findKing(board, white)
    local king = white and "K" or "k"
    for r = 1, 8 do
        for c = 1, 8 do
            if board[r][c] == king then
                return r, c
            end
        end
    end
    return nil, nil
end

local function squareAttacked(board, targetR, targetC, byWhite)
    -- Pawn attacks.
    local pawn = byWhite and "P" or "p"
    local pawnSourceR = byWhite and targetR + 1 or targetR - 1
    for _, dc in ipairs({-1, 1}) do
        local sourceC = targetC + dc
        if inside(pawnSourceR, sourceC) and board[pawnSourceR][sourceC] == pawn then
            return true
        end
    end

    -- Knight attacks.
    local knight = byWhite and "N" or "n"
    local knightOffsets = {
        {-2, -1}, {-2, 1}, {-1, -2}, {-1, 2},
        {1, -2}, {1, 2}, {2, -1}, {2, 1}
    }
    for _, offset in ipairs(knightOffsets) do
        local r = targetR + offset[1]
        local c = targetC + offset[2]
        if inside(r, c) and board[r][c] == knight then
            return true
        end
    end

    -- Adjacent enemy king.
    local enemyKing = byWhite and "K" or "k"
    for dr = -1, 1 do
        for dc = -1, 1 do
            if dr ~= 0 or dc ~= 0 then
                local r = targetR + dr
                local c = targetC + dc
                if inside(r, c) and board[r][c] == enemyKing then
                    return true
                end
            end
        end
    end

    -- Bishop, rook and queen sliding attacks.
    local rays = {
        {-1, -1, "B"}, {-1, 1, "B"}, {1, -1, "B"}, {1, 1, "B"},
        {-1, 0, "R"}, {1, 0, "R"}, {0, -1, "R"}, {0, 1, "R"}
    }
    for _, ray in ipairs(rays) do
        local r = targetR + ray[1]
        local c = targetC + ray[2]
        while inside(r, c) do
            local piece = board[r][c]
            if piece ~= "" then
                if isWhite(piece) == byWhite then
                    local kind = string.upper(piece)
                    if kind == "Q" or kind == ray[3] then
                        return true
                    end
                end
                break
            end
            r += ray[1]
            c += ray[2]
        end
    end
    return false
end

local function inCheck(board, white)
    local r, c = findKing(board, white)
    if not r then return false end
    return squareAttacked(board, r, c, not white)
end

--==============================================================
-- APPLY A MOVE TO A COPIED STATE
--==============================================================
local function applyMove(source, move)
    local result = cloneState(source)
    local board = result.board
    local piece = board[move.fr][move.fc]
    local originalPiece = piece
    local captured = board[move.tr][move.tc]

    board[move.fr][move.fc] = ""

    if move.enPassant then
        board[move.fr][move.tc] = ""
    end

    if move.castle == "K" then
        board[move.fr][6] = board[move.fr][8]
        board[move.fr][8] = ""
    elseif move.castle == "Q" then
        board[move.fr][4] = board[move.fr][1]
        board[move.fr][1] = ""
    end

    -- Moving a king removes both castling rights for that side.
    if originalPiece == "K" then
        result.castling.K = false
        result.castling.Q = false
    elseif originalPiece == "k" then
        result.castling.k = false
        result.castling.q = false
    end

    -- Moving a rook from its original square removes that wing's right.
    if originalPiece == "R" then
        if move.fr == 8 and move.fc == 1 then
            result.castling.Q = false
        elseif move.fr == 8 and move.fc == 8 then
            result.castling.K = false
        end
    elseif originalPiece == "r" then
        if move.fr == 1 and move.fc == 1 then
            result.castling.q = false
        elseif move.fr == 1 and move.fc == 8 then
            result.castling.k = false
        end
    end

    -- Capturing a rook on its original square also removes that right.
    if captured == "R" and move.tr == 8 and move.tc == 1 then
        result.castling.Q = false
    elseif captured == "R" and move.tr == 8 and move.tc == 8 then
        result.castling.K = false
    elseif captured == "r" and move.tr == 1 and move.tc == 1 then
        result.castling.q = false
    elseif captured == "r" and move.tr == 1 and move.tc == 8 then
        result.castling.k = false
    end

    if move.promotion then
        piece = isWhite(piece) and "Q" or "q"
    end
    board[move.tr][move.tc] = piece

    result.ep = nil
    if string.upper(originalPiece) == "P" and math.abs(move.tr - move.fr) == 2 then
        result.ep = {r = (move.tr + move.fr) / 2, c = move.fc}
    end

    result.turn = not source.turn
    return result
end

--==============================================================
-- PSEUDO-LEGAL AND LEGAL MOVE GENERATION
--==============================================================
local function addMove(list, board, fr, fc, tr, tc, extra)
    if not inside(tr, tc) then return end
    local target = board[tr][tc]
    local moving = board[fr][fc]

    if target ~= "" then
        if sameSide(moving, target) or string.upper(target) == "K" then
            return
        end
    end

    local move = {fr = fr, fc = fc, tr = tr, tc = tc}
    if extra then
        for key, value in pairs(extra) do
            move[key] = value
        end
    end
    table.insert(list, move)
end

local function pseudoMoves(source, white)
    local board = source.board
    local moves = {}
    local knightOffsets = {
        {-2, -1}, {-2, 1}, {-1, -2}, {-1, 2},
        {1, -2}, {1, 2}, {2, -1}, {2, 1}
    }
    local kingOffsets = {
        {-1, -1}, {-1, 0}, {-1, 1}, {0, -1},
        {0, 1}, {1, -1}, {1, 0}, {1, 1}
    }
    local bishopDirs = {{-1, -1}, {-1, 1}, {1, -1}, {1, 1}}
    local rookDirs = {{-1, 0}, {1, 0}, {0, -1}, {0, 1}}

    for r = 1, 8 do
        for c = 1, 8 do
            local piece = board[r][c]
            if piece ~= "" and isWhite(piece) == white then
                local kind = string.upper(piece)

                if kind == "P" then
                    local dir = white and -1 or 1
                    local startRow = white and 7 or 2
                    local promoteRow = white and 1 or 8
                    local oneR = r + dir

                    if inside(oneR, c) and board[oneR][c] == "" then
                        addMove(moves, board, r, c, oneR, c, {promotion = oneR == promoteRow})
                        local twoR = r + 2 * dir
                        if r == startRow and inside(twoR, c) and board[twoR][c] == "" then
                            addMove(moves, board, r, c, twoR, c)
                        end
                    end

                    for _, dc in ipairs({-1, 1}) do
                        local tr = r + dir
                        local tc = c + dc
                        if inside(tr, tc) then
                            local target = board[tr][tc]
                            if target ~= "" and not sameSide(piece, target) and string.upper(target) ~= "K" then
                                addMove(moves, board, r, c, tr, tc, {promotion = tr == promoteRow})
                            elseif source.ep and source.ep.r == tr and source.ep.c == tc then
                                local capturedPawn = board[r][tc]
                                local expectedPawn = white and "p" or "P"
                                if capturedPawn == expectedPawn then
                                    addMove(moves, board, r, c, tr, tc, {enPassant = true})
                                end
                            end
                        end
                    end

                elseif kind == "N" then
                    for _, offset in ipairs(knightOffsets) do
                        addMove(moves, board, r, c, r + offset[1], c + offset[2])
                    end

                elseif kind == "B" or kind == "R" or kind == "Q" then
                    local dirs = {}
                    if kind == "B" or kind == "Q" then
                        for _, direction in ipairs(bishopDirs) do table.insert(dirs, direction) end
                    end
                    if kind == "R" or kind == "Q" then
                        for _, direction in ipairs(rookDirs) do table.insert(dirs, direction) end
                    end

                    for _, direction in ipairs(dirs) do
                        local tr = r + direction[1]
                        local tc = c + direction[2]
                        while inside(tr, tc) do
                            local target = board[tr][tc]
                            if target == "" then
                                addMove(moves, board, r, c, tr, tc)
                            else
                                if not sameSide(piece, target) and string.upper(target) ~= "K" then
                                    addMove(moves, board, r, c, tr, tc)
                                end
                                break
                            end
                            tr += direction[1]
                            tc += direction[2]
                        end
                    end

                elseif kind == "K" then
                    for _, offset in ipairs(kingOffsets) do
                        addMove(moves, board, r, c, r + offset[1], c + offset[2])
                    end

                    local homeRow = white and 8 or 1
                    local kingRight = white and "K" or "k"
                    local queenRight = white and "Q" or "q"
                    local rook = white and "R" or "r"

                    if r == homeRow and c == 5 and not inCheck(board, white) then
                        -- Kingside: f-file and g-file must be empty and safe.
                        if source.castling[kingRight]
                            and board[homeRow][8] == rook
                            and board[homeRow][6] == ""
                            and board[homeRow][7] == ""
                            and not squareAttacked(board, homeRow, 6, not white)
                            and not squareAttacked(board, homeRow, 7, not white) then
                            addMove(moves, board, r, c, homeRow, 7, {castle = "K"})
                        end

                        -- Queenside: b-file, c-file and d-file must be empty;
                        -- the king crosses d-file and lands on c-file safely.
                        if source.castling[queenRight]
                            and board[homeRow][1] == rook
                            and board[homeRow][2] == ""
                            and board[homeRow][3] == ""
                            and board[homeRow][4] == ""
                            and not squareAttacked(board, homeRow, 4, not white)
                            and not squareAttacked(board, homeRow, 3, not white) then
                            addMove(moves, board, r, c, homeRow, 3, {castle = "Q"})
                        end
                    end
                end
            end
        end
    end
    return moves
end

local function legalMoves(source, white)
    local result = {}
    for _, move in ipairs(pseudoMoves(source, white)) do
        local nextState = applyMove(source, move)
        if not inCheck(nextState.board, white) then
            table.insert(result, move)
        end
    end
    return result
end

--==============================================================
-- AI ANALYSIS
--==============================================================
local pieceValues = {P = 100, N = 320, B = 330, R = 500, Q = 900, K = 20000}
local nodeCount = 0
local MAX_NODES_PER_CANDIDATE = 900

local function evaluate(source)
    local score = 0
    local nonPawnMaterial = 0

    for r = 1, 8 do
        for c = 1, 8 do
            local piece = source.board[r][c]
            if piece ~= "" then
                local white = isWhite(piece)
                local kind = string.upper(piece)
                local value = pieceValues[kind] or 0
                local centerDistance = math.abs(4.5 - r) + math.abs(4.5 - c)
                local centerBonus = math.floor((7 - centerDistance) * 3)

                if kind == "P" then
                    local advance = white and (7 - r) or (r - 2)
                    value += advance * 8 + centerBonus
                elseif kind == "N" then
                    value += centerBonus * 3
                elseif kind == "B" then
                    value += centerBonus * 2
                elseif kind == "Q" then
                    value += centerBonus
                elseif kind == "R" then
                    local seventhRank = (white and r == 2) or ((not white) and r == 7)
                    if seventhRank then value += 18 end
                end

                if kind ~= "P" and kind ~= "K" then
                    nonPawnMaterial += value
                end
                if white then score += value else score -= value end
            end
        end
    end

    -- A small opening bonus for a castled king; it does not alter legal moves.
    if nonPawnMaterial > 2600 then
        local wkR, wkC = findKing(source.board, true)
        local bkR, bkC = findKing(source.board, false)
        if wkR == 8 and (wkC == 3 or wkC == 7) then score += 18 end
        if bkR == 1 and (bkC == 3 or bkC == 7) then score -= 18 end
    end

    return score
end

local function moveOrderScore(source, move)
    local target = source.board[move.tr][move.tc]
    local moving = source.board[move.fr][move.fc]
    local score = 0

    if target ~= "" then
        score += (pieceValues[string.upper(target)] or 0) * 10
            - (pieceValues[string.upper(moving)] or 0)
    end
    if move.enPassant then score += 900 end
    if move.promotion then score += 800 end
    if move.castle then score += 50 end
    return score
end

local function search(source, depth, alpha, beta, token, ply, budget)
    nodeCount += 1
    budget.count += 1
    if nodeCount % 250 == 0 then
        task.wait()
    end

    if token ~= positionVersion or destroyed then
        return evaluate(source)
    end
    if budget.count >= budget.limit or depth <= 0 then
        return evaluate(source)
    end

    local moves = legalMoves(source, source.turn)
    if #moves == 0 then
        if inCheck(source.board, source.turn) then
            return source.turn and (-100000 + ply) or (100000 - ply)
        end
        return 0
    end

    table.sort(moves, function(a, b)
        return moveOrderScore(source, a) > moveOrderScore(source, b)
    end)

    if source.turn then
        local best = -math.huge
        for _, move in ipairs(moves) do
            local value = search(applyMove(source, move), depth - 1, alpha, beta, token, ply + 1, budget)
            if value > best then best = value end
            if best > alpha then alpha = best end
            if beta <= alpha or token ~= positionVersion or budget.count >= budget.limit then
                break
            end
        end
        return best
    else
        local best = math.huge
        for _, move in ipairs(moves) do
            local value = search(applyMove(source, move), depth - 1, alpha, beta, token, ply + 1, budget)
            if value < best then best = value end
            if best < beta then beta = best end
            if beta <= alpha or token ~= positionVersion or budget.count >= budget.limit then
                break
            end
        end
        return best
    end
end

local function moveDescription(source, move)
    local piece = source.board[move.fr][move.fc]
    local target = source.board[move.tr][move.tc]
    local text = pieceName(piece) .. " " .. squareName(move.fr, move.fc)
        .. " → " .. squareName(move.tr, move.tc)

    if move.castle == "K" then
        text = "Nhập thành gần (O-O)"
    elseif move.castle == "Q" then
        text = "Nhập thành xa (O-O-O)"
    end
    if move.enPassant then
        text ..= " (bắt tốt qua đường)"
    elseif target ~= "" then
        text ..= " (ăn " .. pieceName(target) .. ")"
    end
    if move.promotion then
        text ..= " = Hậu"
    end
    return text
end

local function reasonForMove(source, move)
    local target = source.board[move.tr][move.tc]
    if move.castle then return "Đưa vua vào vị trí an toàn hơn." end
    if move.enPassant or target ~= "" then return "Nước đi này bắt được quân đối phương." end
    if move.promotion then return "Tốt tiến đến cuối bàn và được phong Hậu." end

    if move.tr >= 3 and move.tr <= 6 and move.tc >= 3 and move.tc <= 6 then
        return "Nước đi góp phần kiểm soát trung tâm."
    end
    local kind = string.upper(source.board[move.fr][move.fc])
    if kind == "N" or kind == "B" then
        return "Nước đi phát triển quân nhẹ."
    end
    return "Nước đi cải thiện vị trí quân và thế cờ."
end

--==============================================================
-- BOARD RENDERING
--==============================================================
local function refreshCoordinates()
    for i = 1, 8 do
        rankLabels[i].Text = flipped and tostring(i) or tostring(9 - i)
        local fileIndex = flipped and (9 - i) or i
        fileLabels[i].Text = string.upper(files[fileIndex])
    end
end

local function isLegalDestination(moveList, r, c)
    for _, move in ipairs(moveList) do
        if move.tr == r and move.tc == c then return true end
    end
    return false
end

local function refreshBoard()
    for _, square in ipairs(squareButtons) do
        local r = square.r
        local c = square.c
        local piece = state.board[r][c]
        local light = ((r + c) % 2 == 0)
        local bg = light and Color3.fromRGB(239, 216, 187) or Color3.fromRGB(166, 123, 96)

        if selected and selected.r == r and selected.c == c then
            bg = Color3.fromRGB(210, 170, 72)
        elseif suggestedMove and suggestedMove.fr == r and suggestedMove.fc == c then
            bg = Color3.fromRGB(174, 37, 51)
        elseif suggestedMove and suggestedMove.tr == r and suggestedMove.tc == c then
            bg = Color3.fromRGB(255, 83, 94)
        elseif selected and isLegalDestination(selectedMoves, r, c) then
            bg = light and Color3.fromRGB(190, 216, 164) or Color3.fromRGB(100, 151, 111)
        end

        square.button.BackgroundColor3 = bg
        if square.renderedPiece ~= piece then
            for _, child in ipairs(square.visual:GetChildren()) do
                child:Destroy()
            end
            if piece ~= "" then
                drawChessPiece(square.visual, piece)
            end
            square.renderedPiece = piece
        end
    end
end

--==============================================================
-- STATUS AND GAME RESULT
--==============================================================
local function updateStatus(message)
    if message then
        statusLabel.Text = message
        return
    end

    local side = state.turn and "Trắng" or "Đen"
    local checkText = inCheck(state.board, state.turn) and " — ĐANG BỊ CHIẾU" or ""
    statusLabel.Text = "Lượt đi: " .. side .. checkText .. "\nChạm quân rồi chọn ô đích."
end

local function updateGameResult()
    local moves = legalMoves(state, state.turn)
    if #moves == 0 then
        gameOver = true
        if inCheck(state.board, state.turn) then
            statusLabel.Text = "CHIẾU HẾT! " .. (state.turn and "Đen" or "Trắng") .. " thắng."
        else
            statusLabel.Text = "HÒA CỜ — không còn nước đi hợp lệ."
        end
    else
        gameOver = false
        updateStatus()
    end
end

--==============================================================
-- MOVE INPUT AND CASTLING BUTTON
--==============================================================
local function clearSelection()
    selected = nil
    selectedMoves = {}
end

local function commitMove(requestedMove)
    -- Revalidate both whose turn it is and the exact coordinates.
    local movingPiece = state.board[requestedMove.fr][requestedMove.fc]
    if movingPiece == "" or isWhite(movingPiece) ~= state.turn then
        clearSelection()
        updateStatus("Sai lượt! Chỉ bên đang tới lượt mới được đi.")
        refreshBoard()
        return false
    end

    local freshMove = nil
    for _, move in ipairs(legalMoves(state, state.turn)) do
        if move.fr == requestedMove.fr and move.fc == requestedMove.fc
            and move.tr == requestedMove.tr and move.tc == requestedMove.tc then
            freshMove = move
            break
        end
    end

    if not freshMove then
        updateStatus("Nước đi không hợp lệ.")
        return false
    end

    table.insert(history, cloneState(state))
    state = applyMove(state, freshMove)
    invalidateSuggestion()
    clearSelection()
    analysisLabel.Text = "PHÂN TÍCH AI\nNhấn GỢI Ý để phân tích vị trí mới."
    updateGameResult()
    refreshBoard()
    return true
end

local function trySelectOrMove(r, c)
    if analyzing then
        updateStatus("Đang phân tích, vui lòng đợi một chút.")
        return
    end
    if gameOver then
        updateStatus("Ván cờ đã kết thúc. Nhấn ĐẶT LẠI để chơi lại.")
        return
    end
    if not inside(r, c) then return end

    local piece = state.board[r][c]
    if not selected then
        if piece == "" or isWhite(piece) ~= state.turn then
            updateStatus("Sai lượt! Hiện tại là lượt " .. (state.turn and "Trắng." or "Đen."))
            return
        end

        selected = {r = r, c = c}
        selectedMoves = {}
        for _, move in ipairs(legalMoves(state, state.turn)) do
            if move.fr == r and move.fc == c then
                table.insert(selectedMoves, move)
            end
        end

        if #selectedMoves == 0 then
            clearSelection()
            updateStatus("Quân này hiện không có nước đi hợp lệ.")
        else
            updateStatus("Đã chọn " .. pieceName(piece) .. " ở " .. squareName(r, c) .. ". Chọn ô đích.")
        end
        refreshBoard()
        return
    end

    if selected.r == r and selected.c == c then
        clearSelection()
        updateStatus()
        refreshBoard()
        return
    end

    if piece ~= "" and isWhite(piece) == state.turn then
        clearSelection()
        trySelectOrMove(r, c)
        return
    end

    local chosenMove = nil
    for _, move in ipairs(selectedMoves) do
        if move.tr == r and move.tc == c then
            chosenMove = move
            break
        end
    end

    if not chosenMove then
        updateStatus("Nước đi không hợp lệ. Chọn ô được tô sáng.")
        return
    end
    commitMove(chosenMove)
end

local function closeCastleMenu()
    castleOverlay.Visible = false
end

local function openCastleMenu()
    if analyzing then
        updateStatus("Đang phân tích, vui lòng đợi kết quả.")
        return
    end
    if gameOver then
        updateStatus("Ván cờ đã kết thúc. Hãy đặt lại bàn cờ.")
        return
    end
    clearSelection()
    refreshBoard()
    castleOverlay.Visible = true
end

local function performCastling(castleSide)
    if not castleOverlay.Visible then return end
    closeCastleMenu()

    if analyzing or gameOver then return end
    local chosen = nil
    for _, move in ipairs(legalMoves(state, state.turn)) do
        if move.castle == castleSide then
            chosen = move
            break
        end
    end

    if not chosen then
        updateStatus(castleSide == "K"
            and "Không thể nhập thành gần: chưa đủ điều kiện hợp lệ."
            or "Không thể nhập thành xa: chưa đủ điều kiện hợp lệ.")
        return
    end
    commitMove(chosen)
end

castleButton.Activated:Connect(openCastleMenu)
castleShortButton.Activated:Connect(function() performCastling("K") end)
castleLongButton.Activated:Connect(function() performCastling("Q") end)
castleCancelButton.Activated:Connect(closeCastleMenu)

--==============================================================
-- CREATE BOARD SQUARES AND FLIP MAPPING
--==============================================================
local function createSquares()
    table.clear(squareButtons)
    for visualR = 1, 8 do
        for visualC = 1, 8 do
            local realR = flipped and (9 - visualR) or visualR
            local realC = flipped and (9 - visualC) or visualC

            local button = make("TextButton", {
                Name = "Square_" .. visualR .. "_" .. visualC,
                LayoutOrder = (visualR - 1) * 8 + visualC,
                BackgroundColor3 = Color3.fromRGB(224, 216, 196),
                BorderSizePixel = 0,
                Text = "",
                TextTransparency = 1,
                AutoButtonColor = false,
                ZIndex = 1
            }, boardFrame)

            local visual = make("Frame", {
                Name = "PieceVisual",
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromScale(0, 0),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                ClipsDescendants = true,
                Active = false,
                Selectable = false,
                ZIndex = 2
            }, button)

            local record = {
                button = button,
                visual = visual,
                renderedPiece = nil,
                r = realR,
                c = realC
            }
            table.insert(squareButtons, record)
            button.Activated:Connect(function()
                trySelectOrMove(record.r, record.c)
            end)
        end
    end
end

local function rebuildSquareMapping()
    for _, square in ipairs(squareButtons) do
        square.button:Destroy()
    end
    table.clear(squareButtons)
    createSquares()
    refreshCoordinates()
    refreshBoard()
end

--==============================================================
-- AI SUGGESTION
--==============================================================
local function analyzePosition()
    local snapshot = cloneState(state)
    local thisVersion = positionVersion
    analysisLabel.Text = "Đang phân tích..."
    suggestedMove = nil
    refreshBoard()

    local moves = legalMoves(snapshot, snapshot.turn)
    if #moves == 0 then
        if thisVersion ~= positionVersion or destroyed then return end
        if inCheck(snapshot.board, snapshot.turn) then
            analysisLabel.Text = "KẾT QUẢ\nChiếu hết! Không còn nước đi hợp lệ."
        else
            analysisLabel.Text = "KẾT QUẢ\nHòa cờ. Không còn nước đi hợp lệ."
        end
        return
    end

    table.sort(moves, function(a, b)
        return moveOrderScore(snapshot, a) > moveOrderScore(snapshot, b)
    end)

    nodeCount = 0
    local bestMove = nil
    local bestScore = snapshot.turn and -math.huge or math.huge
    local alpha = -math.huge
    local beta = math.huge

    for _, move in ipairs(moves) do
        if thisVersion ~= positionVersion or destroyed then return end
        local nextState = applyMove(snapshot, move)
        -- Two additional plies after the candidate move; node cap protects mobile performance.
        local candidateBudget = {count = 0, limit = MAX_NODES_PER_CANDIDATE}
        local score = search(nextState, 2, alpha, beta, thisVersion, 1, candidateBudget)

        if (snapshot.turn and score > bestScore) or ((not snapshot.turn) and score < bestScore) then
            bestScore = score
            bestMove = move
        end
        if snapshot.turn then
            alpha = math.max(alpha, bestScore)
        else
            beta = math.min(beta, bestScore)
        end
    end

    if thisVersion ~= positionVersion or destroyed then return end
    if not bestMove then
        analysisLabel.Text = "Không tìm được nước đi hợp lệ."
        return
    end

    suggestedMove = bestMove
    local advantage = "Thế cờ cân bằng"
    if bestScore > 120 then
        advantage = "Trắng đang nhỉnh hơn"
    elseif bestScore < -120 then
        advantage = "Đen đang nhỉnh hơn"
    end

    analysisLabel.Text = "GỢI Ý: " .. (snapshot.turn and "Trắng" or "Đen")
        .. "\n" .. moveDescription(snapshot, bestMove)
        .. "\n" .. reasonForMove(snapshot, bestMove)
        .. "\n" .. advantage .. " | Đánh giá: " .. string.format("%.2f", bestScore / 100)
    refreshBoard()
end

--==============================================================
-- TAB EVENTS
--==============================================================
local function setTab(tab)
    currentTab = tab
    if tab == "PLAY" then
        playTab.BackgroundColor3 = Color3.fromRGB(57, 111, 161)
        analysisTab.BackgroundColor3 = Color3.fromRGB(43, 48, 59)
        if not analyzing then
            analysisLabel.Text = "CHẾ ĐỘ CHƠI\nChạm quân rồi chọn ô đích để đi."
        end
    else
        playTab.BackgroundColor3 = Color3.fromRGB(43, 48, 59)
        analysisTab.BackgroundColor3 = Color3.fromRGB(57, 111, 161)
        if not analyzing and not suggestedMove then
            analysisLabel.Text = "PHÂN TÍCH AI\nNhấn GỢI Ý để phân tích vị trí hiện tại."
        end
    end
end

playTab.Activated:Connect(function() setTab("PLAY") end)
analysisTab.Activated:Connect(function() setTab("ANALYSIS") end)

--==============================================================
-- BOARD PERSPECTIVE
--==============================================================
flipButton.Activated:Connect(function()
    if analyzing then return end
    flipped = not flipped
    clearSelection()
    rebuildSquareMapping()
    updateStatus(flipped and "Đã đổi góc nhìn sang phía Đen." or "Đã đổi góc nhìn sang phía Trắng.")
end)

--==============================================================
-- UNDO
--==============================================================
undoButton.Activated:Connect(function()
    if analyzing then return end
    closeCastleMenu()
    local previous = table.remove(history)
    if not previous then
        updateStatus("Chưa có nước đi để hoàn tác.")
        return
    end
    state = previous
    invalidateSuggestion()
    clearSelection()
    analysisLabel.Text = "PHÂN TÍCH AI\nĐã hoàn tác. Nhấn GỢI Ý để phân tích lại."
    updateGameResult()
    refreshBoard()
end)

--==============================================================
-- RESET
--==============================================================
resetButton.Activated:Connect(function()
    if analyzing then return end
    closeCastleMenu()
    state = newState()
    table.clear(history)
    invalidateSuggestion()
    clearSelection()
    flipped = false
    gameOver = false
    rebuildSquareMapping()
    analysisLabel.Text = "PHÂN TÍCH AI\nBàn cờ đã được đặt lại."
    updateStatus("Đã đặt lại bàn cờ. Trắng đi trước.")
end)

--==============================================================
-- AI BUTTON
--==============================================================
analyzeButton.Activated:Connect(function()
    if analyzing then
        updateStatus("Đang phân tích, vui lòng đợi kết quả.")
        return
    end
    closeCastleMenu()
    setTab("ANALYSIS")
    analyzing = true
    analyzeButton.Text = "ĐANG PHÂN TÍCH..."

    task.spawn(function()
        local ok, err = pcall(analyzePosition)
        if destroyed then return end
        analyzing = false
        analyzeButton.Text = "💡  GỢI Ý NƯỚC ĐI"
        if not ok then
            suggestedMove = nil
            analysisLabel.Text = "Lỗi phân tích:\n" .. tostring(err)
            refreshBoard()
        end
    end)
end)

--==============================================================
-- START
--==============================================================
createSquares()
refreshCoordinates()
refreshBoard()
updateGameResult()
setTab("PLAY")

print("[HOANGANH MRCHEES v0.8] Chessboard loaded.")
