--[[
    HOANGANH MRCHEES | Quantum Chess v0.3
    Roblox client-side chessboard and local move suggestion tool.

    Features:
      * 8x8 chessboard with tap-to-move controls.
      * Legal move validation for normal moves, check, castling,
        en passant and automatic queen promotion.
      * Board orientation toggle, undo and reset.
      * Small local alpha-beta search for a suggested move.

    Notes:
      * Moves must be entered manually by tapping the matching squares.
      * Analysis is a lightweight local search, not a grandmaster-strength engine.
      * This script does not interact with or control another game's chess pieces.
]]

local Players = game:GetService("Players")
local player = Players.LocalPlayer
if not player then return end
local playerGui = player:WaitForChild("PlayerGui")

pcall(function()
    local old = playerGui:FindFirstChild("HoanganhMrchees")
    if old then old:Destroy() end
end)

local function newInstance(className, properties, parent)
    local object = Instance.new(className)
    for key, value in pairs(properties) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local gui = newInstance("ScreenGui", {
    Name = "HoanganhMrchees",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 999,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

local root = newInstance("Frame", {
    Name = "Main",
    Size = UDim2.fromOffset(350, 540),
    Position = UDim2.new(0.5, -175, 0.5, -270),
    BackgroundColor3 = Color3.fromRGB(22, 25, 32),
    BorderSizePixel = 0,
}, gui)

Instance.new("UICorner", root).CornerRadius = UDim.new(0, 12)

newInstance("UIStroke", {
    Color = Color3.fromRGB(75, 85, 102),
    Thickness = 1,
    Transparency = 0.2,
}, root)

local title = newInstance("TextLabel", {
    Name = "Title",
    Size = UDim2.new(1, -55, 0, 28),
    Position = UDim2.fromOffset(12, 4),
    BackgroundTransparency = 1,
    Text = "HOANGANH MRCHEES",
    TextColor3 = Color3.fromRGB(245, 247, 252),
    TextSize = 16,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
}, root)

local closeButton = newInstance("TextButton", {
    Name = "Close",
    Size = UDim2.fromOffset(29, 25),
    Position = UDim2.new(1, -39, 0, 5),
    BackgroundColor3 = Color3.fromRGB(145, 57, 66),
    BorderSizePixel = 0,
    Text = "X",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 14,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = true,
}, root)

Instance.new("UICorner", closeButton).CornerRadius = UDim.new(0, 6)

closeButton.MouseButton1Click:Connect(function()
    gui:Destroy()
end)

local tabs = newInstance("Frame", {
    Name = "Tabs",
    Size = UDim2.new(1, -24, 0, 29),
    Position = UDim2.fromOffset(12, 36),
    BackgroundTransparency = 1,
}, root)

local playTab = newInstance("TextButton", {
    Name = "PlayMode",
    Size = UDim2.new(0.5, -3, 1, 0),
    Position = UDim2.fromOffset(0, 0),
    BackgroundColor3 = Color3.fromRGB(57, 111, 161),
    BorderSizePixel = 0,
    Text = "PLAY MODE",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 12,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = true,
}, tabs)

Instance.new("UICorner", playTab).CornerRadius = UDim.new(0, 6)

local analysisTab = newInstance("TextButton", {
    Name = "AnalysisMode",
    Size = UDim2.new(0.5, -3, 1, 0),
    Position = UDim2.new(0.5, 3, 0, 0),
    BackgroundColor3 = Color3.fromRGB(43, 48, 59),
    BorderSizePixel = 0,
    Text = "AI ANALYSIS",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 12,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = true,
}, tabs)

Instance.new("UICorner", analysisTab).CornerRadius = UDim.new(0, 6)

local boardFrame = newInstance("Frame", {
    Name = "Board",
    Size = UDim2.fromOffset(304, 304),
    Position = UDim2.fromOffset(23, 72),
    BackgroundColor3 = Color3.fromRGB(34, 38, 47),
    BorderSizePixel = 0,
    ClipsDescendants = true,
}, root)

Instance.new("UICorner", boardFrame).CornerRadius = UDim.new(0, 4)

local grid = newInstance("UIGridLayout", {
    CellSize = UDim2.fromOffset(38, 38),
    CellPadding = UDim2.fromOffset(0, 0),
    FillDirection = Enum.FillDirection.Horizontal,
    FillDirectionMaxCells = 8,
    SortOrder = Enum.SortOrder.LayoutOrder,
    StartCorner = Enum.StartCorner.TopLeft,
}, boardFrame)

local statusLabel = newInstance("TextLabel", {
    Name = "Status",
    Size = UDim2.new(1, -24, 0, 34),
    Position = UDim2.fromOffset(12, 382),
    BackgroundTransparency = 1,
    Text = "Lượt Trắng. Chạm quân rồi chạm ô đích.",
    TextColor3 = Color3.fromRGB(218, 225, 236),
    TextSize = 11,
    Font = Enum.Font.Gotham,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Center,
}, root)

local controls = newInstance("Frame", {
    Name = "Controls",
    Size = UDim2.new(1, -24, 0, 32),
    Position = UDim2.fromOffset(12, 419),
    BackgroundTransparency = 1,
}, root)

local function makeControl(name, text, x, width)
    local button = newInstance("TextButton", {
        Name = name,
        Size = UDim2.fromOffset(width, 30),
        Position = UDim2.fromOffset(x, 1),
        BackgroundColor3 = Color3.fromRGB(58, 69, 85),
        BorderSizePixel = 0,
        Text = text,
        TextColor3 = Color3.new(1, 1, 1),
        TextSize = 10,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = true,
    }, controls)

    Instance.new("UICorner", button).CornerRadius = UDim.new(0, 6)
    return button
end

local flipButton = makeControl("Flip", "XOAY", 0, 61)
local turnButton = makeControl("Turn", "ĐỔI LƯỢT", 65, 61)
local undoButton = makeControl("Undo", "UNDO", 130, 61)
local resetButton = makeControl("Reset", "RESET", 195, 61)
local analyzeButton = makeControl("Analyze", "GỢI Ý", 260, 66)

local analysisLabel = newInstance("TextLabel", {
    Name = "AnalysisResult",
    Size = UDim2.new(1, -24, 0, 75),
    Position = UDim2.fromOffset(12, 458),
    BackgroundColor3 = Color3.fromRGB(31, 36, 46),
    BorderSizePixel = 0,
    Text = "AI ANALYSIS\nNhấn GỢI Ý để tìm nước đi hợp lệ.",
    TextColor3 = Color3.fromRGB(205, 216, 232),
    TextSize = 11,
    Font = Enum.Font.Gotham,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Center,
}, root)

Instance.new("UICorner", analysisLabel).CornerRadius = UDim.new(0, 7)

-- Uppercase = White; lowercase = Black.
local function initialBoard()
    return {
        {"r", "n", "b", "q", "k", "b", "n", "r"},
        {"p", "p", "p", "p", "p", "p", "p", "p"},
        {"", "", "", "", "", "", "", ""},
        {"", "", "", "", "", "", "", ""},
        {"", "", "", "", "", "", "", ""},
        {"", "", "", "", "", "", "", ""},
        {"P", "P", "P", "P", "P", "P", "P", "P"},
        {"R", "N", "B", "Q", "K", "B", "N", "R"},
    }
end

local function newState()
    return {
        board = initialBoard(),
        turn = true,
        castling = {K = true, Q = true, k = true, q = true},
        ep = nil,
    }
end

local state = newState()
local history = {}
local selected = nil
local selectedMoves = {}
local flipped = false
local currentTab = "PLAY"
local squareButtons = {}
local files = {"a", "b", "c", "d", "e", "f", "g", "h"}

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
    local names = {
        P = "Tốt",
        N = "Mã",
        B = "Tượng",
        R = "Xe",
        Q = "Hậu",
        K = "Vua"
    }

    return names[string.upper(piece)] or "Quân"
end

local function squareName(r, c)
    return files[c] .. tostring(9 - r)
end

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
    local pawnSourceR = byWhite and (targetR + 1) or (targetR - 1)

    for _, dc in ipairs({-1, 1}) do
        local sourceC = targetC + dc

        if inside(pawnSourceR, sourceC)
            and board[pawnSourceR][sourceC] == pawn then
            return true
        end
    end

    -- Knight attacks.
    local knight = byWhite and "N" or "n"
    local knightOffsets = {
        {-2,-1}, {-2,1}, {-1,-2}, {-1,2},
        {1,-2}, {1,2}, {2,-1}, {2,1}
    }

    for _, offset in ipairs(knightOffsets) do
        local r = targetR + offset[1]
        local c = targetC + offset[2]

        if inside(r, c) and board[r][c] == knight then
            return true
        end
    end

    -- Adjacent king attacks.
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

    -- Sliding bishop/rook/queen attacks.
    local rays = {
        {-1,-1,"B"}, {-1,1,"B"}, {1,-1,"B"}, {1,1,"B"},
        {-1,0,"R"}, {1,0,"R"}, {0,-1,"R"}, {0,1,"R"},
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

            r = r + ray[1]
            c = c + ray[2]
        end
    end

    return false
end

local function inCheck(board, white)
    local r, c = findKing(board, white)

    if not r then
        return false
    end

    return squareAttacked(board, r, c, not white)
end

local function applyMove(source, move)
    local result = cloneState(source)
    local board = result.board
    local piece = board[move.fr][move.fc]
    local captured = board[move.tr][move.tc]

    board[move.fr][move.fc] = ""

    if move.enPassant then
        board[move.fr][move.tc] = ""
    end

    if move.castle then
        if move.castle == "K" then
            board[move.fr][6] = board[move.fr][8]
            board[move.fr][8] = ""
        else
            board[move.fr][4] = board[move.fr][1]
            board[move.fr][1] = ""
        end
    end

    if move.promotion then
        piece = isWhite(piece) and "Q" or "q"
    end

    board[move.tr][move.tc] = piece

    -- Update castling rights when a king or rook moves.
    if piece == "K" then
        result.castling.K = false
        result.castling.Q = false
    end

    if piece == "k" then
        result.castling.k = false
        result.castling.q = false
    end

    if move.fr == 8 and move.fc == 1 then
        result.castling.Q = false
    end

    if move.fr == 8 and move.fc == 8 then
        result.castling.K = false
    end

    if move.fr == 1 and move.fc == 1 then
        result.castling.q = false
    end

    if move.fr == 1 and move.fc == 8 then
        result.castling.k = false
    end

    -- Remove rights if a rook is captured on its original square.
    if captured == "R" and move.tr == 8 and move.tc == 1 then
        result.castling.Q = false
    end

    if captured == "R" and move.tr == 8 and move.tc == 8 then
        result.castling.K = false
    end

    if captured == "r" and move.tr == 1 and move.tc == 1 then
        result.castling.q = false
    end

    if captured == "r" and move.tr == 1 and move.tc == 8 then
        result.castling.k = false
    end

    result.ep = nil

    if string.upper(piece) == "P" and math.abs(move.tr - move.fr) == 2 then
        result.ep = {
            r = (move.tr + move.fr) / 2,
            c = move.fc
        }
    end

    result.turn = not source.turn
    return result
end

local function addMove(list, board, fr, fc, tr, tc, extra)
    if not inside(tr, tc) then
        return
    end

    local target = board[tr][tc]
    local moving = board[fr][fc]

    if target ~= ""
        and (sameSide(moving, target) or string.upper(target) == "K") then
        return
    end

    local move = {
        fr = fr,
        fc = fc,
        tr = tr,
        tc = tc
    }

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
        {-2,-1}, {-2,1}, {-1,-2}, {-1,2},
        {1,-2}, {1,2}, {2,-1}, {2,1}
    }

    local kingOffsets = {
        {-1,-1}, {-1,0}, {-1,1},
        {0,-1}, {0,1},
        {1,-1}, {1,0}, {1,1}
    }

    local bishopDirs = {
        {-1,-1}, {-1,1}, {1,-1}, {1,1}
    }

    local rookDirs = {
        {-1,0}, {1,0}, {0,-1}, {0,1}
    }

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
                        addMove(
                            moves,
                            board,
                            r,
                            c,
                            oneR,
                            c,
                            {promotion = oneR == promoteRow}
                        )

                        local twoR = r + 2 * dir

                        if r == startRow and board[twoR][c] == "" then
                            addMove(moves, board, r, c, twoR, c)
                        end
                    end

                    for _, dc in ipairs({-1, 1}) do
                        local tr = r + dir
                        local tc = c + dc

                        if inside(tr, tc) then
                            local target = board[tr][tc]

                            if target ~= ""
                                and not sameSide(piece, target)
                                and string.upper(target) ~= "K" then

                                addMove(
                                    moves,
                                    board,
                                    r,
                                    c,
                                    tr,
                                    tc,
                                    {promotion = tr == promoteRow}
                                )

                            elseif source.ep
                                and source.ep.r == tr
                                and source.ep.c == tc then

                                addMove(
                                    moves,
                                    board,
                                    r,
                                    c,
                                    tr,
                                    tc,
                                    {enPassant = true}
                                )
                            end
                        end
                    end

                elseif kind == "N" then
                    for _, offset in ipairs(knightOffsets) do
                        addMove(
                            moves,
                            board,
                            r,
                            c,
                            r + offset[1],
                            c + offset[2]
                        )
                    end

                elseif kind == "B" or kind == "R" or kind == "Q" then
                    local dirs = {}

                    if kind == "B" or kind == "Q" then
                        for _, d in ipairs(bishopDirs) do
                            table.insert(dirs, d)
                        end
                    end

                    if kind == "R" or kind == "Q" then
                        for _, d in ipairs(rookDirs) do
                            table.insert(dirs, d)
                        end
                    end

                    for _, d in ipairs(dirs) do
                        local tr = r + d[1]
                        local tc = c + d[2]

                        while inside(tr, tc) do
                            local target = board[tr][tc]

                            if target == "" then
                                addMove(moves, board, r, c, tr, tc)
                            else
                                if not sameSide(piece, target)
                                    and string.upper(target) ~= "K" then
                                    addMove(moves, board, r, c, tr, tc)
                                end

                                break
                            end

                            tr = tr + d[1]
                            tc = tc + d[2]
                        end
                    end

                elseif kind == "K" then
                    for _, offset in ipairs(kingOffsets) do
                        addMove(
                            moves,
                            board,
                            r,
                            c,
                            r + offset[1],
                            c + offset[2]
                        )
                    end

                    local homeRow = white and 8 or 1
                    local kingRight = white and "K" or "k"
                    local queenRight = white and "Q" or "q"
                    local rook = white and "R" or "r"

                    if r == homeRow and c == 5 and not inCheck(board, white) then
                        if source.castling[kingRight]
                            and board[homeRow][8] == rook
                            and board[homeRow][6] == ""
                            and board[homeRow][7] == ""
                            and not squareAttacked(board, homeRow, 6, not white)
                            and not squareAttacked(board, homeRow, 7, not white) then

                            addMove(
                                moves,
                                board,
                                r,
                                c,
                                homeRow,
                                7,
                                {castle = "K"}
                            )
                        end

                        if source.castling[queenRight]
                            and board[homeRow][1] == rook
                            and board[homeRow][2] == ""
                            and board[homeRow][3] == ""
                            and board[homeRow][4] == ""
                            and not squareAttacked(board, homeRow, 4, not white)
                            and not squareAttacked(board, homeRow, 3, not white) then

                            addMove(
                                moves,
                                board,
                                r,
                                c,
                                homeRow,
                                3,
                                {castle = "Q"}
                            )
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

local function materialValue(piece)
    local values = {
        P = 100,
        N = 320,
        B = 330,
        R = 500,
        Q = 900,
        K = 20000
    }

    return values[string.upper(piece)] or 0
end

local function evaluate(source)
    local score = 0

    for r = 1, 8 do
        for c = 1, 8 do
            local piece = source.board[r][c]

            if piece ~= "" then
                local white = isWhite(piece)
                local kind = string.upper(piece)
                local value = materialValue(piece)
                local centerDistance = math.abs(4.5 - r) + math.abs(4.5 - c)
                local centerBonus = math.floor((7 - centerDistance) * 3)

                if kind == "P" then
                    local advance = white and (7 - r) or (r - 2)
                    value = value + advance * 8 + centerBonus

                elseif kind == "N" or kind == "B" then
                    value = value + centerBonus * 2

                elseif kind == "Q" then
                    value = value + centerBonus
                end

                score = score + (white and value or -value)
            end
        end
    end

    return score
end

local function search(source, depth, alpha, beta)
    local moves = legalMoves(source, source.turn)

    if #moves == 0 then
        if inCheck(source.board, source.turn) then
            return source.turn and -100000 or 100000
        end

        return 0
    end

    if depth <= 0 then
        return evaluate(source)
    end

    if source.turn then
        local best = -math.huge

        for _, move in ipairs(moves) do
            local score = search(
                applyMove(source, move),
                depth - 1,
                alpha,
                beta
            )

            if score > best then
                best = score
            end

            if best > alpha then
                alpha = best
            end

            if beta <= alpha then
                break
            end
        end

        return best
    else
        local best = math.huge

        for _, move in ipairs(moves) do
            local score = search(
                applyMove(source, move),
                depth - 1,
                alpha,
                beta
            )

            if score < best then
                best = score
            end

            if best < beta then
                beta = best
            end

            if beta <= alpha then
                break
            end
        end

        return best
    end
end

local function moveDescription(source, move)
    local piece = source.board[move.fr][move.fc]
    local target = source.board[move.tr][move.tc]

    local text = pieceName(piece)
        .. " "
        .. squareName(move.fr, move.fc)
        .. " → "
        .. squareName(move.tr, move.tc)

    if move.castle == "K" then
        text = "Nhập thành cánh vua (O-O)"
    end

    if move.castle == "Q" then
        text = "Nhập thành cánh hậu (O-O-O)"
    end

    if move.enPassant then
        text = text .. " (bắt tốt qua đường)"
    elseif target ~= "" then
        text = text .. " (ăn " .. pieceName(target) .. ")"
    end

    if move.promotion then
        text = text .. " = Hậu"
    end

    return text
end

local function reasonForMove(source, move)
    local target = source.board[move.tr][move.tc]

    if move.castle then
        return "Đưa vua vào vị trí an toàn hơn."
    end

    if move.enPassant or target ~= "" then
        return "Nước đi này bắt được quân đối phương."
    end

    if move.tr >= 3 and move.tr <= 6
        and move.tc >= 3 and move.tc <= 6 then
        return "Nước đi góp phần kiểm soát trung tâm."
    end

    local piece = string.upper(source.board[move.fr][move.fc])

    if piece == "N" or piece == "B" then
        return "Nước đi phát triển quân nhẹ."
    end

    if move.promotion then
        return "Tốt tiến đến cuối bàn và được phong Hậu."
    end

    return "Nước đi cải thiện vị trí quân và thế cờ."
end

local function analyzePosition()
    analysisLabel.Text = "Đang phân tích vị trí..."

    local moves = legalMoves(state, state.turn)

    if #moves == 0 then
        if inCheck(state.board, state.turn) then
            analysisLabel.Text = "KẾT QUẢ\nChiếu hết! Không còn nước đi hợp lệ."
        else
            analysisLabel.Text = "KẾT QUẢ\nHòa cờ (stalemate). Không còn nước đi hợp lệ."
        end

        return
    end

    local bestMove = nil
    local bestScore = state.turn and -math.huge or math.huge
    local alpha = -math.huge
    local beta = math.huge

    for _, move in ipairs(moves) do
        local nextState = applyMove(state, move)
        local score = search(nextState, 1, alpha, beta)

        if (state.turn and score > bestScore)
            or ((not state.turn) and score < bestScore) then

            bestScore = score
            bestMove = move
        end

        if state.turn then
            if bestScore > alpha then
                alpha = bestScore
            end
        else
            if bestScore < beta then
                beta = bestScore
            end
        end
    end

    if not bestMove then
        analysisLabel.Text = "Không tìm được nước đi trong vị trí này."
        return
    end

    local advantage = "Cân bằng"

    if bestScore > 120 then
        advantage = "Trắng đang nhỉnh hơn"
    elseif bestScore < -120 then
        advantage = "Đen đang nhỉnh hơn"
    end

    local scoreText = string.format("%.2f", bestScore / 100)

    analysisLabel.Text = "GỢI Ý: "
        .. (state.turn and "Trắng" or "Đen")
        .. "\n"
        .. moveDescription(state, bestMove)
        .. "\n"
        .. reasonForMove(state, bestMove)
        .. "\n"
        .. advantage
        .. " | Đánh giá: "
        .. scoreText
end

local function updateStatus(message)
    if message then
        statusLabel.Text = message
        return
    end

    local side = state.turn and "Trắng" or "Đen"
    local checkText = inCheck(state.board, state.turn)
        and " — ĐANG BỊ CHIẾU"
        or ""

    statusLabel.Text = "Lượt "
        .. side
        .. checkText
        .. ". Chọn quân rồi chọn ô đích."
end

local function isLegalDestination(moveList, r, c)
    for _, move in ipairs(moveList) do
        if move.tr == r and move.tc == c then
            return true
        end
    end

    return false
end

local function refreshBoard()
    for _, square in ipairs(squareButtons) do
        local r = square.r
        local c = square.c
        local piece = state.board[r][c]
        local light = ((r + c) % 2 == 0)

        local bg = light
            and Color3.fromRGB(224, 216, 196)
            or Color3.fromRGB(105, 129, 112)

        if selected and selected.r == r and selected.c == c then
            bg = Color3.fromRGB(210, 170, 72)

        elseif selected and isLegalDestination(selectedMoves, r, c) then
            bg = light
                and Color3.fromRGB(180, 205, 145)
                or Color3.fromRGB(83, 157, 112)
        end

        square.button.BackgroundColor3 = bg
        square.button.Text = piece == "" and "" or string.upper(piece)

        if piece == "" then
            square.button.TextColor3 = Color3.fromRGB(30, 35, 42)
        elseif isWhite(piece) then
            square.button.TextColor3 = Color3.fromRGB(255, 255, 245)
        else
            square.button.TextColor3 = Color3.fromRGB(34, 39, 47)
        end

        square.button.TextStrokeColor3 = isWhite(piece)
            and Color3.fromRGB(36, 41, 49)
            or Color3.fromRGB(245, 245, 232)

        square.button.TextStrokeTransparency = piece == "" and 1 or 0.25
    end
end

local function clearSelection()
    selected = nil
    selectedMoves = {}
end

local function trySelectOrMove(r, c)
    local piece = state.board[r][c]

    if not selected then
        if piece == "" or isWhite(piece) ~= state.turn then
            updateStatus("Hãy chọn quân của bên đang tới lượt.")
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
            updateStatus(
                "Đã chọn "
                .. pieceName(piece)
                .. " ở "
                .. squareName(r, c)
                .. ". Chọn ô đích."
            )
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
        updateStatus("Nước đi không hợp lệ. Hãy chọn ô được tô sáng.")
        return
    end

    table.insert(history, cloneState(state))
    state = applyMove(state, chosenMove)

    clearSelection()

    analysisLabel.Text = "AI ANALYSIS\nNhấn GỢI Ý để phân tích vị trí mới."

    updateStatus()
    refreshBoard()
end

local function createSquares()
    for visualR = 1, 8 do
        for visualC = 1, 8 do
            local realR = visualR
            local realC = visualC

            if flipped then
                realR = 9 - visualR
                realC = 9 - visualC
            end

            local button = newInstance("TextButton", {
                Name = "Square_" .. visualR .. "_" .. visualC,
                LayoutOrder = (visualR - 1) * 8 + visualC,
                BackgroundColor3 = Color3.fromRGB(224, 216, 196),
                BorderSizePixel = 0,
                Text = "",
                TextColor3 = Color3.new(1, 1, 1),
                TextSize = 22,
                Font = Enum.Font.GothamBold,
                TextScaled = false,
                AutoButtonColor = false,
            }, boardFrame)

            local record = {
                button = button,
                r = realR,
                c = realC
            }

            table.insert(squareButtons, record)

            button.MouseButton1Click:Connect(function()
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
    refreshBoard()
end

local function setTab(tab)
    currentTab = tab

    if tab == "PLAY" then
        playTab.BackgroundColor3 = Color3.fromRGB(57, 111, 161)
        analysisTab.BackgroundColor3 = Color3.fromRGB(43, 48, 59)

        analysisLabel.Text = "PLAY MODE\nNhập nước đi bằng cách chạm quân và ô đích."
    else
        playTab.BackgroundColor3 = Color3.fromRGB(43, 48, 59)
        analysisTab.BackgroundColor3 = Color3.fromRGB(57, 111, 161)

        if not string.find(analysisLabel.Text, "GỢI Ý") then
            analysisLabel.Text = "AI ANALYSIS\nNhấn GỢI Ý để phân tích vị trí hiện tại."
        end
    end
end

playTab.MouseButton1Click:Connect(function()
    setTab("PLAY")
end)

analysisTab.MouseButton1Click:Connect(function()
    setTab("ANALYSIS")
end)

flipButton.MouseButton1Click:Connect(function()
    flipped = not flipped
    clearSelection()
    rebuildSquareMapping()
    updateStatus("Đã xoay bàn cờ.")
end)

turnButton.MouseButton1Click:Connect(function()
    state.turn = not state.turn
    clearSelection()

    updateStatus(
        "Đã đổi lượt sang "
        .. (state.turn and "Trắng" or "Đen")
        .. "."
    )

    refreshBoard()
end)

undoButton.MouseButton1Click:Connect(function()
    local previous = table.remove(history)

    if not previous then
        updateStatus("Chưa có nước đi để hoàn tác.")
        return
    end

    state = previous
    clearSelection()

    analysisLabel.Text = "AI ANALYSIS\nNhấn GỢI Ý để phân tích vị trí."

    updateStatus("Đã hoàn tác một nước.")
    refreshBoard()
end)

resetButton.MouseButton1Click:Connect(function()
    state = newState()
    table.clear(history)
    clearSelection()

    flipped = false
    rebuildSquareMapping()

    analysisLabel.Text = "AI ANALYSIS\nBàn cờ đã được đặt lại."

    updateStatus("Đã đặt lại bàn cờ. Lượt Trắng.")
end)

analyzeButton.MouseButton1Click:Connect(function()
    setTab("ANALYSIS")

    local ok, err = pcall(analyzePosition)

    if not ok then
        analysisLabel.Text = "Có lỗi khi phân tích.\n" .. tostring(err)
    end
end)

createSquares()
refreshBoard()
updateStatus()
setTab("PLAY")
