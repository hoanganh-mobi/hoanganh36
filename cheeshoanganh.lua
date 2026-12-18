--[[
HOANGANH MRCHEES | v0.9
Local chessboard UI for a Roblox client.
v0.9 changes:
- Classic Staunton-inspired vector pieces with clearer silhouettes.
- Vietnamese UI labels and messages.
- Dedicated castling menu: kingside, queenside, cancel.
- Revalidated moves at commit time; strict side-to-move guard.
- Safer castling, en-passant, promotion, undo and board flipping.
- Iterative-deepening AI with alpha-beta, transposition table and quiescence search.
Note: This is a local chessboard UI. It does not control or modify a Roblox
game.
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
local function makeTextButton(parent, name, caption, size, position, color,
textSize, zIndex)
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
Text = "Q",
TextColor3 = Color3.fromRGB(255, 194, 72),
TextSize = 28,
Font = Enum.Font.SourceSansBold
}, root)
local title = make("TextButton", {
Name = "TitleDragArea",
Size = UDim2.fromOffset(520, 34),
Position = UDim2.fromOffset(47, 7),
BackgroundTransparency = 1,
Text = "HOANGANH MRCHEES | v0.9",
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
local smallerButton = headerButton("Smaller", "-")
local largerButton = headerButton("Larger", "+")
local minimizeButton = headerButton("Minimize", "_ ")
local closeButton = headerButton("Close", "X", Color3.fromRGB(145, 57, 66))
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
tabs, "PlayMode", "CH\198\160I C\225\187\156",
UDim2.new(0.5, -3, 1, -4), UDim2.fromOffset(2, 2),
Color3.fromRGB(29, 132, 245), 15, 2
)
local analysisTab = makeTextButton(
tabs, "AnalysisMode", "PH\195\130N T\195\141CH AI",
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
local analyzeButton = makeControl("Analyze", " G\225\187\162I \195\157 N\198\175\225\187\154C \196\144I", 4, 0, 220, 58,
true)
local flipButton = makeControl("Flip", "\196\144\225\187\148I G\195\147C NH\195\140N", 4, 68, 220, 44, false)
local castleButton = makeControl("Castle", "NH\225\186\172P TH\195\128NH", 4, 122, 220, 44,
false)
local undoButton = makeControl("Undo", "HO\195\128N T\195\129C", 4, 180, 106, 38, false)
local resetButton = makeControl("Reset", "\196\144\225\186\182T L\225\186\160I", 118, 180, 106, 38, false)
local statusLabel = make("TextLabel", {
Name = "Status",
Size = UDim2.fromOffset(228, 52),
Position = UDim2.fromOffset(10, 244),
BackgroundColor3 = Color3.fromRGB(34, 43, 60),
BorderSizePixel = 0,
Text = "L\198\176\225\187\163t \196\145i: Tr\225\186\175ng",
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
Text = "PH\195\130N T\195\141CH AI\nNh\225\186\165n G\225\187\162I \195\157 \196\145\225\187\131 t\195\172m n\198\176\225\187\155c \196\145i.",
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
Text = "CH\225\187\140N KI\225\187\130U NH\225\186\172P TH\195\128NH",
TextColor3 = Color3.fromRGB(245, 247, 252),
TextSize = 15,
Font = Enum.Font.GothamBold,
ZIndex = 32
}, castleDialog)
local castleShortButton = makeTextButton(
castleDialog, "CastleShort", "NH\225\186\172P TH\195\128NH G\225\186\166N (O-O)",
UDim2.new(1, -24, 0, 38), UDim2.fromOffset(12, 50),
Color3.fromRGB(38, 111, 82), 13, 32
)
local castleLongButton = makeTextButton(
castleDialog, "CastleLong", "NH\225\186\172P TH\195\128NH XA (O-O-O)",
UDim2.new(1, -24, 0, 38), UDim2.fromOffset(12, 96),
Color3.fromRGB(38, 92, 139), 13, 32
)
local castleCancelButton = makeTextButton(
castleDialog, "CastleCancel", "H\225\187\166Y",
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
rootScale.Scale = math.clamp(fitScale(viewport, isPortrait) * scaleFactor,
0.36, 1.08)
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
cameraConnection =
camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutUI)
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
local names = {P = "T\225\187\145t", N = "M\195\163", B = "T\198\176\225\187\163ng", R = "Xe", Q = "H\225\186\173u", K =
"Vua"}
if not piece or piece == "" then return "Qu\195\162n" end
return names[string.upper(piece)] or "Qu\195\162n"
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
local function piecePart(parent, name, x, y, width, height, fillColor,
outlineColor, radius, rotation)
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
local fill = white and Color3.fromRGB(250, 247, 238) or Color3.fromRGB(43,
48, 57)
local outline = white and Color3.fromRGB(74, 68, 61) or Color3.fromRGB(224,
215, 198)
local accent = white and Color3.fromRGB(222, 211, 191) or Color3.fromRGB(83,
91, 103)
local function part(name, x, y, w, h, radius, rotation, color)
return piecePart(parent, name, x, y, w, h, color or fill, outline,
radius, rotation)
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
if inside(pawnSourceR, sourceC) and board[pawnSourceR][sourceC] == pawn
then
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
if string.upper(originalPiece) == "P" and math.abs(move.tr - move.fr) == 2
then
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
addMove(moves, board, r, c, oneR, c, {promotion = oneR ==
promoteRow})
local twoR = r + 2 * dir
if r == startRow and inside(twoR, c) and board[twoR][c]
== "" then
addMove(moves, board, r, c, twoR, c)
end
end
for _, dc in ipairs({-1, 1}) do
local tr = r + dir
local tc = c + dc
if inside(tr, tc) then
local target = board[tr][tc]
if target ~= "" and not sameSide(piece, target) and
string.upper(target) ~= "K" then
addMove(moves, board, r, c, tr, tc, {promotion =
tr == promoteRow})
elseif source.ep and source.ep.r == tr and
source.ep.c == tc then
local capturedPawn = board[r][tc]
local expectedPawn = white and "p" or "P"
if capturedPawn == expectedPawn then
addMove(moves, board, r, c, tr, tc,
{enPassant = true})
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
for _, direction in ipairs(bishopDirs) do
table.insert(dirs, direction) end
end
if kind == "R" or kind == "Q" then
for _, direction in ipairs(rookDirs) do
table.insert(dirs, direction) end
end
for _, direction in ipairs(dirs) do
local tr = r + direction[1]
local tc = c + direction[2]
while inside(tr, tc) do
local target = board[tr][tc]
if target == "" then
addMove(moves, board, r, c, tr, tc)
else
if not sameSide(piece, target) and
string.upper(target) ~= "K" then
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
and not squareAttacked(board, homeRow, 7, not white)
then
addMove(moves, board, r, c, homeRow, 7, {castle =
"K"})
end
-- Queenside: b-file, c-file and d-file must be empty;
-- the king crosses d-file and lands on c-file safely.
if source.castling[queenRight]
and board[homeRow][1] == rook
and board[homeRow][2] == ""
and board[homeRow][3] == ""
and board[homeRow][4] == ""
and not squareAttacked(board, homeRow, 4, not white)
and not squareAttacked(board, homeRow, 3, not white)
then
addMove(moves, board, r, c, homeRow, 3, {castle =
"Q"})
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
-- AI ENGINE: ITERATIVE DEEPENING, NEGAMAX, TT AND QUIESCENCE
--==============================================================
local pieceValues = {P = 100, N = 320, B = 335, R = 500, Q = 900, K = 20000}
local nodeCount = 0
local MAX_SEARCH_NODES = 14000
local MAX_SEARCH_DEPTH = 5
local QUIESCENCE_DEPTH = 4
local MATE_SCORE = 100000
local MATE_THRESHOLD = 99000

local transpositionTable = {}
local historyHeuristic = {}
local killerMoves = {}
local searchAborted = false

local function evaluate(source)
    local board = source.board
    local score = 0
    local nonPawnMaterial = 0
    local bishopCount = {0, 0}
    local pawnFiles = {{0, 0, 0, 0, 0, 0, 0, 0}, {0, 0, 0, 0, 0, 0, 0, 0}}

    for r = 1, 8 do
        for c = 1, 8 do
            local piece = board[r][c]
            if piece ~= "" then
                local white = isWhite(piece)
                local side = white and 1 or 2
                local sign = white and 1 or -1
                local kind = string.upper(piece)
                local value = pieceValues[kind] or 0
                local centerDistance = math.abs(4.5 - r) + math.abs(4.5 - c)
                local center = math.max(0, 7 - centerDistance)

                if kind == "P" then
                    pawnFiles[side][c] += 1
                    local advance = white and (7 - r) or (r - 2)
                    value += advance * 9 + center * 2

                    -- Passed-pawn bonus: no enemy pawn can stop or challenge it
                    -- on the same or an adjacent file in front of the pawn.
                    local passed = true
                    for enemyR = 1, 8 do
                        local enemyPawn = white and "p" or "P"
                        if enemyR ~= r then
                            for enemyC = math.max(1, c - 1), math.min(8, c + 1) do
                                if board[enemyR][enemyC] == enemyPawn then
                                    if (white and enemyR < r) or ((not white) and enemyR > r) then
                                        passed = false
                                        break
                                    end
                                end
                            end
                        end
                        if not passed then break end
                    end
                    if passed then
                        value += 12 + advance * 5
                    end
                elseif kind == "N" then
                    value += center * 11
                elseif kind == "B" then
                    value += center * 6
                    bishopCount[side] += 1
                elseif kind == "R" then
                    local hasOwnPawn = false
                    local hasEnemyPawn = false
                    for rr = 1, 8 do
                        local onFile = board[rr][c]
                        if onFile == (white and "P" or "p") then
                            hasOwnPawn = true
                        elseif onFile == (white and "p" or "P") then
                            hasEnemyPawn = true
                        end
                    end
                    if not hasOwnPawn then value += hasEnemyPawn and 8 or 18 end
                    local seventhRank = (white and r == 2) or ((not white) and r == 7)
                    if seventhRank then value += 20 end
                elseif kind == "Q" then
                    value += center * 2
                elseif kind == "K" then
                    -- King activity is scored after material phase is known.
                end

                if kind ~= "P" and kind ~= "K" then
                    nonPawnMaterial += pieceValues[kind] or 0
                end
                if white then
                    score += value
                else
                    score -= value
                end
            end
        end
    end

    -- Pawn structure: doubled and isolated pawns are small, lasting weaknesses.
    for file = 1, 8 do
        for side = 1, 2 do
            local count = pawnFiles[side][file]
            if count > 1 then
                local penalty = (count - 1) * 14
                score += side == 1 and -penalty or penalty
            end
            if count > 0 then
                local isolated = (file == 1 or pawnFiles[side][file - 1] == 0)
                    and (file == 8 or pawnFiles[side][file + 1] == 0)
                if isolated then
                    score += side == 1 and -12 * count or 12 * count
                end
            end
        end
    end

    if bishopCount[1] >= 2 then score += 28 end
    if bishopCount[2] >= 2 then score -= 28 end

    local whiteKingR, whiteKingC = findKing(board, true)
    local blackKingR, blackKingC = findKing(board, false)
    if nonPawnMaterial > 2500 then
        -- Keep kings sheltered while queens and rooks remain on the board.
        if whiteKingR then
            if whiteKingR == 8 and (whiteKingC == 3 or whiteKingC == 7) then
                score += 38
            elseif whiteKingC >= 4 and whiteKingC <= 5 then
                score -= 22
            end
            for dc = -1, 1 do
                local c = whiteKingC + dc
                if c >= 1 and c <= 8 and whiteKingR > 1 then
                    if board[whiteKingR - 1][c] == "P" then score += 5 end
                end
            end
        end
        if blackKingR then
            if blackKingR == 1 and (blackKingC == 3 or blackKingC == 7) then
                score -= 38
            elseif blackKingC >= 4 and blackKingC <= 5 then
                score += 22
            end
            for dc = -1, 1 do
                local c = blackKingC + dc
                if c >= 1 and c <= 8 and blackKingR < 8 then
                    if board[blackKingR + 1][c] == "p" then score -= 5 end
                end
            end
        end
    else
        -- In simplified endings, an active king helps support passed pawns.
        if whiteKingR then
            local center = math.max(0, 7 - math.abs(4.5 - whiteKingR) - math.abs(4.5 - whiteKingC))
            score += center * 7
        end
        if blackKingR then
            local center = math.max(0, 7 - math.abs(4.5 - blackKingR) - math.abs(4.5 - blackKingC))
            score -= center * 7
        end
    end

    if inCheck(board, true) then score -= 24 end
    if inCheck(board, false) then score += 24 end
    -- A tiny tempo bonus discourages passivity when otherwise equal.
    score += source.turn and 8 or -8
    return score
end

local function evaluateForSide(source)
    local score = evaluate(source)
    return source.turn and score or -score
end

local function sameMove(a, b)
    return a ~= nil and b ~= nil
        and a.fr == b.fr and a.fc == b.fc
        and a.tr == b.tr and a.tc == b.tc
        and a.castle == b.castle
end

local function isCaptureMove(source, move)
    return move.enPassant == true or source.board[move.tr][move.tc] ~= ""
end

local function historyKey(source, move)
    return (source.turn and "w" or "b") .. source.board[move.fr][move.fc]
        .. ":" .. tostring(move.tr) .. ":" .. tostring(move.tc)
end

local function moveOrderScore(source, move, ttMove, ply)
    if sameMove(move, ttMove) then return 2000000 end

    local moving = source.board[move.fr][move.fc]
    local target = source.board[move.tr][move.tc]
    local score = 0
    if move.enPassant then
        score += 105000
    elseif target ~= "" then
        local victimValue = pieceValues[string.upper(target)] or 0
        local attackerValue = pieceValues[string.upper(moving)] or 0
        score += 100000 + victimValue * 10 - attackerValue
    end
    if move.promotion then score += 95000 end
    if move.castle then score += 250 end

    if not isCaptureMove(source, move) and not move.promotion then
        local killers = killerMoves[ply]
        if killers then
            if sameMove(move, killers[1]) then
                score += 9000
            elseif sameMove(move, killers[2]) then
                score += 7000
            end
        end
        score += historyHeuristic[historyKey(source, move)] or 0
    end
    return score
end

local function positionKey(source)
    local parts = table.create(72)
    for r = 1, 8 do
        for c = 1, 8 do
            local piece = source.board[r][c]
            parts[#parts + 1] = piece == "" and "." or piece
        end
    end
    parts[#parts + 1] = source.turn and "w" or "b"
    parts[#parts + 1] = source.castling.K and "K" or "-"
    parts[#parts + 1] = source.castling.Q and "Q" or "-"
    parts[#parts + 1] = source.castling.k and "k" or "-"
    parts[#parts + 1] = source.castling.q and "q" or "-"
    if source.ep then
        parts[#parts + 1] = tostring(source.ep.r)
        parts[#parts + 1] = tostring(source.ep.c)
    else
        parts[#parts + 1] = "-"
    end
    return table.concat(parts)
end

local function scoreToTable(score, ply)
    if score > MATE_THRESHOLD then return score + ply end
    if score < -MATE_THRESHOLD then return score - ply end
    return score
end

local function scoreFromTable(score, ply)
    if score > MATE_THRESHOLD then return score - ply end
    if score < -MATE_THRESHOLD then return score + ply end
    return score
end

local function rememberQuietCutoff(source, move, ply, depth)
    if isCaptureMove(source, move) or move.promotion then return end
    local old = killerMoves[ply]
    if not old or not sameMove(move, old[1]) then
        killerMoves[ply] = {move, old and old[1] or nil}
    end
    local key = historyKey(source, move)
    historyHeuristic[key] = math.min(12000, (historyHeuristic[key] or 0) + depth * depth * 12)
end

local function quiescence(source, alpha, beta, ply, qDepth, token)
    if searchAborted then return evaluateForSide(source) end
    nodeCount += 1
    if nodeCount >= MAX_SEARCH_NODES then
        searchAborted = true
        return evaluateForSide(source)
    end
    if nodeCount % 350 == 0 then
        task.wait()
        if token ~= positionVersion or destroyed then
            searchAborted = true
            return evaluateForSide(source)
        end
    end

    local checked = inCheck(source.board, source.turn)
    local standPat = evaluateForSide(source)
    local moves = legalMoves(source, source.turn)
    if #moves == 0 then
        return checked and (-MATE_SCORE + ply) or 0
    end

    if not checked then
        if standPat >= beta then return standPat end
        if standPat > alpha then alpha = standPat end
    end
    if qDepth <= 0 then
        -- Do not follow an endless checking sequence beyond the safety limit.
        return checked and (standPat - 180) or standPat
    end

    local tactical = {}
    for _, move in ipairs(moves) do
        if checked or isCaptureMove(source, move) or move.promotion then
            table.insert(tactical, move)
        end
    end
    if #tactical == 0 then return alpha end

    table.sort(tactical, function(a, b)
        return moveOrderScore(source, a, nil, ply) > moveOrderScore(source, b, nil, ply)
    end)

    local best = checked and -math.huge or standPat
    for _, move in ipairs(tactical) do
        local child = applyMove(source, move)
        local score = -quiescence(child, -beta, -alpha, ply + 1, qDepth - 1, token)
        if searchAborted then return best end
        if score > best then best = score end
        if score > alpha then alpha = score end
        if alpha >= beta then break end
    end
    return best
end

local function search(source, depth, alpha, beta, ply, token)
    if searchAborted then return evaluateForSide(source) end
    nodeCount += 1
    if nodeCount >= MAX_SEARCH_NODES then
        searchAborted = true
        return evaluateForSide(source)
    end
    if nodeCount % 350 == 0 then
        task.wait()
        if token ~= positionVersion or destroyed then
            searchAborted = true
            return evaluateForSide(source)
        end
    end
    if token ~= positionVersion or destroyed then
        searchAborted = true
        return evaluateForSide(source)
    end

    if depth <= 0 then
        return quiescence(source, alpha, beta, ply, QUIESCENCE_DEPTH, token)
    end

    local key = positionKey(source)
    local alphaOriginal = alpha
    local betaOriginal = beta
    local entry = transpositionTable[key]
    local ttMove = entry and entry.bestMove or nil
    if entry and entry.depth >= depth then
        local cachedScore = scoreFromTable(entry.score, ply)
        if entry.flag == "EXACT" then return cachedScore end
        if entry.flag == "LOWER" and cachedScore > alpha then alpha = cachedScore end
        if entry.flag == "UPPER" and cachedScore < beta then beta = cachedScore end
        if alpha >= beta then return cachedScore end
    end

    local moves = legalMoves(source, source.turn)
    if #moves == 0 then
        if inCheck(source.board, source.turn) then
            return -MATE_SCORE + ply
        end
        return 0
    end

    table.sort(moves, function(a, b)
        return moveOrderScore(source, a, ttMove, ply) > moveOrderScore(source, b, ttMove, ply)
    end)

    local bestScore = -math.huge
    local bestMove = nil
    for _, move in ipairs(moves) do
        local child = applyMove(source, move)
        local score = -search(child, depth - 1, -beta, -alpha, ply + 1, token)
        if searchAborted then return bestScore == -math.huge and evaluateForSide(source) or bestScore end

        if score > bestScore then
            bestScore = score
            bestMove = move
        end
        if score > alpha then alpha = score end
        if alpha >= beta then
            rememberQuietCutoff(source, move, ply, depth)
            break
        end
    end

    local flag = "EXACT"
    if bestScore <= alphaOriginal then
        flag = "UPPER"
    elseif bestScore >= betaOriginal then
        flag = "LOWER"
    end
    transpositionTable[key] = {
        depth = depth,
        score = scoreToTable(bestScore, ply),
        flag = flag,
        bestMove = bestMove
    }
    return bestScore
end

local function moveDescription(source, move)

local piece = source.board[move.fr][move.fc]
local target = source.board[move.tr][move.tc]
local text = pieceName(piece) .. " " .. squareName(move.fr, move.fc)
.. " -> " .. squareName(move.tr, move.tc)
if move.castle == "K" then
text = "Nh\225\186\173p th\195\160nh g\225\186\167n (O-O)"
elseif move.castle == "Q" then
text = "Nh\225\186\173p th\195\160nh xa (O-O-O)"
end
if move.enPassant then
text ..= " (b\225\186\175t t\225\187\145t qua \196\145\198\176\225\187\157ng)"
elseif target ~= "" then
text ..= " (\196\131n " .. pieceName(target) .. ")"
end
if move.promotion then
text ..= " = H\225\186\173u"
end
return text
end
local function reasonForMove(source, move)
local target = source.board[move.tr][move.tc]
if move.castle then return "\196\144\198\176a vua v\195\160o v\225\187\139 tr\195\173 an to\195\160n h\198\161n." end
if move.enPassant or target ~= "" then return "N\198\176\225\187\155c \196\145i n\195\160y b\225\186\175t \196\145\198\176\225\187\163c qu\195\162n \196\145\225\187\145i ph\198\176\198\161ng." end
if move.promotion then return "T\225\187\145t ti\225\186\191n \196\145\225\186\191n cu\225\187\145i b\195\160n v\195\160 \196\145\198\176\225\187\163c phong H\225\186\173u." end
if move.tr >= 3 and move.tr <= 6 and move.tc >= 3 and move.tc <= 6 then
return "N\198\176\225\187\155c \196\145i g\195\179p ph\225\186\167n ki\225\187\131m so\195\161t trung t\195\162m."
end
local kind = string.upper(source.board[move.fr][move.fc])
if kind == "N" or kind == "B" then
return "N\198\176\225\187\155c \196\145i ph\195\161t tri\225\187\131n qu\195\162n nh\225\186\185."
end
return "N\198\176\225\187\155c \196\145i c\225\186\163i thi\225\187\135n v\225\187\139 tr\195\173 qu\195\162n v\195\160 th\225\186\191 c\225\187\157."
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
local bg = light and Color3.fromRGB(239, 216, 187) or Color3.fromRGB(166,
123, 96)
if selected and selected.r == r and selected.c == c then
bg = Color3.fromRGB(210, 170, 72)
elseif suggestedMove and suggestedMove.fr == r and suggestedMove.fc == c
then
bg = Color3.fromRGB(174, 37, 51)
elseif suggestedMove and suggestedMove.tr == r and suggestedMove.tc == c
then
bg = Color3.fromRGB(255, 83, 94)
elseif selected and isLegalDestination(selectedMoves, r, c) then
bg = light and Color3.fromRGB(190, 216, 164) or Color3.fromRGB(100,
151, 111)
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
local side = state.turn and "Tr\225\186\175ng" or "\196\144en"
local checkText = inCheck(state.board, state.turn) and " - \196\144ANG B\225\187\138 CHI\225\186\190U" or
""
statusLabel.Text = "L\198\176\225\187\163t \196\145i: " .. side .. checkText .. "\nCh\225\186\161m qu\195\162n r\225\187\147i ch\225\187\141n \195\180 \196\145\195\173ch."
end
local function updateGameResult()
local moves = legalMoves(state, state.turn)
if #moves == 0 then
gameOver = true
if inCheck(state.board, state.turn) then
statusLabel.Text = "CHI\225\186\190U H\225\186\190T! " .. (state.turn and "\196\144en" or "Tr\225\186\175ng")
.. " th\225\186\175ng."
else
statusLabel.Text = "H\195\146A C\225\187\156 \226\128\148 kh\195\180ng c\195\178n n\198\176\225\187\155c \196\145i h\225\187\163p l\225\187\135."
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
updateStatus("Sai l\198\176\225\187\163t! Ch\225\187\137 b\195\170n \196\145ang t\225\187\155i l\198\176\225\187\163t m\225\187\155i \196\145\198\176\225\187\163c \196\145i.")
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
updateStatus("N\198\176\225\187\155c \196\145i kh\195\180ng h\225\187\163p l\225\187\135.")
return false
end
table.insert(history, cloneState(state))
state = applyMove(state, freshMove)
invalidateSuggestion()
clearSelection()
analysisLabel.Text = "PH\195\130N T\195\141CH AI\nNh\225\186\165n G\225\187\162I \195\157 \196\145\225\187\131 ph\195\162n t\195\173ch v\225\187\139 tr\195\173 m\225\187\155i."
updateGameResult()
refreshBoard()
return true
end
local function trySelectOrMove(r, c)
if analyzing then
updateStatus("\196\144ang ph\195\162n t\195\173ch, vui l\195\178ng \196\145\225\187\163i m\225\187\153t ch\195\186t.")
return
end
if gameOver then
updateStatus("V\195\161n c\225\187\157 \196\145\195\163 k\225\186\191t th\195\186c. Nh\225\186\165n \196\144\225\186\182T L\225\186\160I \196\145\225\187\131 ch\198\161i l\225\186\161i.")
return
end
if not inside(r, c) then return end
local piece = state.board[r][c]
if not selected then
if piece == "" or isWhite(piece) ~= state.turn then
updateStatus("Sai l\198\176\225\187\163t! Hi\225\187\135n t\225\186\161i l\195\160 l\198\176\225\187\163t " .. (state.turn and
"Tr\225\186\175ng." or "\196\144en."))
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
updateStatus("Qu\195\162n n\195\160y hi\225\187\135n kh\195\180ng c\195\179 n\198\176\225\187\155c \196\145i h\225\187\163p l\225\187\135.")
else
updateStatus("\196\144\195\163 ch\225\187\141n " .. pieceName(piece) .. " \225\187\159 " .. squareName(r,
c) .. ". Ch\225\187\141n \195\180 \196\145\195\173ch.")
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
updateStatus("N\198\176\225\187\155c \196\145i kh\195\180ng h\225\187\163p l\225\187\135. Ch\225\187\141n \195\180 \196\145\198\176\225\187\163c t\195\180 s\195\161ng.")
return
end
commitMove(chosenMove)
end
local function closeCastleMenu()
castleOverlay.Visible = false
end
local function openCastleMenu()
if analyzing then
updateStatus("\196\144ang ph\195\162n t\195\173ch, vui l\195\178ng \196\145\225\187\163i k\225\186\191t qu\225\186\163.")
return
end
if gameOver then
updateStatus("V\195\161n c\225\187\157 \196\145\195\163 k\225\186\191t th\195\186c. H\195\163y \196\145\225\186\183t l\225\186\161i b\195\160n c\225\187\157.")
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
and "Kh\195\180ng th\225\187\131 nh\225\186\173p th\195\160nh g\225\186\167n: ch\198\176a \196\145\225\187\167 \196\145i\225\187\129u ki\225\187\135n h\225\187\163p l\225\187\135."
or "Kh\195\180ng th\225\187\131 nh\225\186\173p th\195\160nh xa: ch\198\176a \196\145\225\187\167 \196\145i\225\187\129u ki\225\187\135n h\225\187\163p l\225\187\135.")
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
    analysisLabel.Text = "\196\144ang ph\195\162n t\195\173ch..."
    suggestedMove = nil
    refreshBoard()

    local moves = legalMoves(snapshot, snapshot.turn)
    if #moves == 0 then
        if thisVersion ~= positionVersion or destroyed then return end
        if inCheck(snapshot.board, snapshot.turn) then
            analysisLabel.Text = "K\225\186\190T QU\225\186\162\nChi\225\186\191u h\225\186\191t! Kh\195\180ng c\195\178n n\198\176\225\187\155c \196\145i h\225\187\163p l\225\187\135."
        else
            analysisLabel.Text = "K\225\186\190T QU\225\186\162\nH\195\178a c\225\187\157. Kh\195\180ng c\195\178n n\198\176\225\187\155c \196\145i h\225\187\163p l\225\187\135."
        end
        return
    end

    nodeCount = 0
    searchAborted = false
    table.clear(transpositionTable)
    table.clear(historyHeuristic)
    table.clear(killerMoves)

    table.sort(moves, function(a, b)
        return moveOrderScore(snapshot, a, nil, 0) > moveOrderScore(snapshot, b, nil, 0)
    end)

    -- Always retain a legal fallback, even if a mobile device reaches the node cap.
    local bestMove = moves[1]
    local bestScore = -evaluateForSide(applyMove(snapshot, bestMove))
    local completedDepth = 0

    for depth = 1, MAX_SEARCH_DEPTH do
        if thisVersion ~= positionVersion or destroyed then return end
        searchAborted = false

        table.sort(moves, function(a, b)
            if sameMove(a, bestMove) then return true end
            if sameMove(b, bestMove) then return false end
            return moveOrderScore(snapshot, a, nil, 0) > moveOrderScore(snapshot, b, nil, 0)
        end)

        local iterationBestMove = nil
        local iterationBestScore = -math.huge
        local alpha = -math.huge
        local beta = math.huge

        for _, move in ipairs(moves) do
            if nodeCount >= MAX_SEARCH_NODES then
                searchAborted = true
                break
            end
            nodeCount += 1
            local child = applyMove(snapshot, move)
            local score = -search(child, depth - 1, -beta, -alpha, 1, thisVersion)
            if searchAborted then break end

            if score > iterationBestScore then
                iterationBestScore = score
                iterationBestMove = move
            end
            if score > alpha then alpha = score end
        end

        -- Only publish a fully completed depth; discard partial iterations.
        if not searchAborted and iterationBestMove then
            bestMove = iterationBestMove
            bestScore = iterationBestScore
            completedDepth = depth
        else
            break
        end
    end

    if thisVersion ~= positionVersion or destroyed then return end
    if not bestMove then
        analysisLabel.Text = "Kh\195\180ng t\195\172m \196\145\198\176\225\187\163c n\198\176\225\187\155c \196\145i h\225\187\163p l\225\187\135."
        return
    end

    suggestedMove = bestMove
    local whiteScore = snapshot.turn and bestScore or -bestScore
    local advantage = "Th\225\186\191 c\225\187\157 c\195\162n b\225\186\177ng"
    if whiteScore > 120 then
        advantage = "Tr\225\186\175ng \196\145ang nh\225\187\137nh h\198\161n"
    elseif whiteScore < -120 then
        advantage = "\196\144en \196\145ang nh\225\187\137nh h\198\161n"
    end

    local depthText = completedDepth > 0 and tostring(completedDepth) or "nhanh"
    local evaluationText = advantage .. " | \196\144\195\161nh gi\195\161: " .. string.format("%.2f", whiteScore / 100)
    analysisLabel.Text = "G\225\187\162I \195\157: " .. (snapshot.turn and "Tr\225\186\175ng" or "\196\144en")
        .. "\n" .. moveDescription(snapshot, bestMove)
    if isPortrait then
        -- The compact phone layout keeps the result within its shorter panel.
        analysisLabel.Text ..= "\n" .. evaluationText .. " | S\195\162u: " .. depthText
    else
        analysisLabel.Text ..= "\n" .. reasonForMove(snapshot, bestMove)
            .. "\n" .. evaluationText
            .. "\n\196\144\225\187\153 s\195\162u: " .. depthText .. " | N\195\186t: " .. tostring(nodeCount)
    end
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
analysisLabel.Text = "CH\225\186\190 \196\144\225\187\152 CH\198\160I\nCh\225\186\161m qu\195\162n r\225\187\147i ch\225\187\141n \195\180 \196\145\195\173ch \196\145\225\187\131 \196\145i."
end
else
playTab.BackgroundColor3 = Color3.fromRGB(43, 48, 59)
analysisTab.BackgroundColor3 = Color3.fromRGB(57, 111, 161)
if not analyzing and not suggestedMove then
analysisLabel.Text = "PH\195\130N T\195\141CH AI\nNh\225\186\165n G\225\187\162I \195\157 \196\145\225\187\131 ph\195\162n t\195\173ch v\225\187\139 tr\195\173 hi\225\187\135n t\225\186\161i."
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
updateStatus(flipped and "\196\144\195\163 \196\145\225\187\149i g\195\179c nh\195\172n sang ph\195\173a \196\144en." or "\196\144\195\163 \196\145\225\187\149i g\195\179c nh\195\172n sang ph\195\173a Tr\225\186\175ng.")
end)
--==============================================================
-- UNDO
--==============================================================
undoButton.Activated:Connect(function()
if analyzing then return end
closeCastleMenu()
local previous = table.remove(history)
if not previous then
updateStatus("Ch\198\176a c\195\179 n\198\176\225\187\155c \196\145i \196\145\225\187\131 ho\195\160n t\195\161c.")
return
end
state = previous
invalidateSuggestion()
clearSelection()
analysisLabel.Text = "PH\195\130N T\195\141CH AI\n\196\144\195\163 ho\195\160n t\195\161c. Nh\225\186\165n G\225\187\162I \195\157 \196\145\225\187\131 ph\195\162n t\195\173ch l\225\186\161i."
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
analysisLabel.Text = "PH\195\130N T\195\141CH AI\nB\195\160n c\225\187\157 \196\145\195\163 \196\145\198\176\225\187\163c \196\145\225\186\183t l\225\186\161i."
updateStatus("\196\144\195\163 \196\145\225\186\183t l\225\186\161i b\195\160n c\225\187\157. Tr\225\186\175ng \196\145i tr\198\176\225\187\155c.")
end)
--==============================================================
-- AI BUTTON
--==============================================================
analyzeButton.Activated:Connect(function()
if analyzing then
updateStatus("\196\144ang ph\195\162n t\195\173ch, vui l\195\178ng \196\145\225\187\163i k\225\186\191t qu\225\186\163.")
return
end
closeCastleMenu()
setTab("ANALYSIS")
analyzing = true
analyzeButton.Text = "\196\144ANG PH\195\130N T\195\141CH..."
task.spawn(function()
local ok, err = pcall(analyzePosition)
if destroyed then return end
analyzing = false
analyzeButton.Text = " G\225\187\162I \195\157 N\198\175\225\187\154C \196\144I"
if not ok then
suggestedMove = nil
analysisLabel.Text = "L\225\187\151i ph\195\162n t\195\173ch:\n" .. tostring(err)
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
print("[HOANGANH MRCHEES v0.9] Chessboard loaded.")
