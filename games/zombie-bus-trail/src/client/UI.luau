--!strict
-- All of the player's screen UI, built in code. Sizes are scale-based so it works on phones.
-- The client entry script calls UI.init(handlers) once, then UI.update(state) on every snapshot.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)

local player = Players.LocalPlayer

local UI = {}

export type Handlers = {
	buy: (pieceId: string) -> (),
	toggleBuild: () -> (),
	selectPiece: (pieceId: string) -> (),
	depart: () -> (),
	choose: (index: number) -> (),
	leaveStop: () -> (),
	repair: () -> (),
	daily: () -> (),
	redeem: (code: string) -> (),
	dialogAction: (action: string) -> (),
}

local PANEL = Color3.fromRGB(28, 28, 34)
local PANEL2 = Color3.fromRGB(45, 45, 55)
local YELLOW = Color3.fromRGB(245, 190, 40)
local GREEN = Color3.fromRGB(90, 200, 90)
local RED = Color3.fromRGB(220, 70, 60)
local BLUE = Color3.fromRGB(70, 150, 230)
local WHITE = Color3.new(1, 1, 1)
local TITLE_FONT = Enum.Font.FredokaOne
local BODY_FONT = Enum.Font.GothamBold

local handlers: Handlers
local gui: ScreenGui
local state: { [string]: any } = {}

-- Builders ---------------------------------------------------------------------------------------

local function corner(parent: Instance, radius: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 12)
	c.Parent = parent
end

local function stroke(parent: Instance, color: Color3?, thickness: number?)
	local s = Instance.new("UIStroke")
	s.Color = color or Color3.fromRGB(10, 10, 12)
	s.Thickness = thickness or 2
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
end

local function frame(name: string, parent: Instance, size: UDim2, position: UDim2, color: Color3?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = size
	f.Position = position
	f.BackgroundColor3 = color or PANEL
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function label(name: string, parent: Instance, text: string, size: UDim2, position: UDim2, font: Enum.Font?, color: Color3?): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.Size = size
	l.Position = position
	l.BackgroundTransparency = 1
	l.Font = font or BODY_FONT
	l.Text = text
	l.TextColor3 = color or WHITE
	l.TextScaled = true
	l.TextWrapped = true
	l.Parent = parent
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 28
	limit.Parent = l
	return l
end

local function button(name: string, parent: Instance, text: string, size: UDim2, position: UDim2, color: Color3, onClick: () -> ()): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Size = size
	b.Position = position
	b.BackgroundColor3 = color
	b.BorderSizePixel = 0
	b.Font = TITLE_FONT
	b.Text = text
	b.TextColor3 = WHITE
	b.TextScaled = true
	b.TextStrokeTransparency = 0.6
	b.AutoButtonColor = true
	b.Parent = parent
	corner(b, 10)
	stroke(b)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 6)
	pad.PaddingRight = UDim.new(0, 6)
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingBottom = UDim.new(0, 4)
	pad.Parent = b
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 26
	limit.Parent = b
	b.Activated:Connect(onClick)
	return b
end

-- Elements ---------------------------------------------------------------------------------------

local cashLabel: TextLabel
local scrapLabel: TextLabel
local routePanel: Frame
local routeLabel: TextLabel
local routeFill: Frame
local stopLabel: TextLabel
local hpFill: Frame
local hpLabel: TextLabel
local infoLabel: TextLabel
local sideButtons: Frame
local shopButton: TextButton
local buildButton: TextButton
local departButton: TextButton
local dailyButton: TextButton
local tutorialPanel: Frame
local tutorialList: Frame
local eventPanel: Frame
local eventTitle: TextLabel
local eventText: TextLabel
local eventButtons: Frame
local dialogPanel: Frame
local dialogSpeaker: TextLabel
local dialogText: TextLabel
local dialogButton: TextButton
local shopPanel: Frame
local shopList: ScrollingFrame
local buildBar: Frame
local buildList: ScrollingFrame
local buildHint: TextLabel
local codesPanel: Frame
local bannerFrame: Frame
local bannerTitle: TextLabel
local bannerSub: TextLabel
local toastStack: Frame

local buildOn = false
local selectedPiece: string? = nil
local lastEventKey = ""
local lastBuildKey = ""

local function buildTopBar()
	local bar = frame("TopBar", gui, UDim2.fromScale(0.34, 0.06), UDim2.fromScale(0.33, 0.015), PANEL)
	bar.BackgroundTransparency = 0.15
	corner(bar, 14)
	stroke(bar)
	local cashIcon = frame("CashIcon", bar, UDim2.fromScale(0.07, 0.7), UDim2.fromScale(0.04, 0.15), GREEN)
	corner(cashIcon, 6)
	label("CashIconText", cashIcon, "$", UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), TITLE_FONT)
	cashLabel = label("Cash", bar, "0", UDim2.fromScale(0.36, 0.8), UDim2.fromScale(0.13, 0.1), TITLE_FONT, Color3.fromRGB(170, 255, 170))
	cashLabel.TextXAlignment = Enum.TextXAlignment.Left
	local scrapIcon = frame("ScrapIcon", bar, UDim2.fromScale(0.07, 0.7), UDim2.fromScale(0.52, 0.15), Color3.fromRGB(170, 110, 70))
	corner(scrapIcon, 6)
	label("ScrapIconText", scrapIcon, "S", UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), TITLE_FONT)
	scrapLabel = label("Scrap", bar, "0", UDim2.fromScale(0.36, 0.8), UDim2.fromScale(0.61, 0.1), TITLE_FONT, Color3.fromRGB(255, 200, 150))
	scrapLabel.TextXAlignment = Enum.TextXAlignment.Left
end

local function buildRoutePanel()
	routePanel = frame("Route", gui, UDim2.fromScale(0.4, 0.13), UDim2.fromScale(0.3, 0.085), PANEL)
	routePanel.BackgroundTransparency = 0.15
	corner(routePanel, 12)
	stroke(routePanel)
	routeLabel = label("RouteText", routePanel, "", UDim2.fromScale(0.94, 0.26), UDim2.fromScale(0.03, 0.04), TITLE_FONT, YELLOW)
	local track = frame("Track", routePanel, UDim2.fromScale(0.94, 0.14), UDim2.fromScale(0.03, 0.33), PANEL2)
	corner(track, 6)
	routeFill = frame("Fill", track, UDim2.fromScale(0, 1), UDim2.fromScale(0, 0), YELLOW)
	corner(routeFill, 6)
	stopLabel = label("Stops", routePanel, "", UDim2.fromScale(0.94, 0.16), UDim2.fromScale(0.03, 0.48), BODY_FONT, Color3.fromRGB(220, 220, 220))
	local hpTrack = frame("HpTrack", routePanel, UDim2.fromScale(0.94, 0.2), UDim2.fromScale(0.03, 0.7), PANEL2)
	corner(hpTrack, 6)
	hpFill = frame("HpFill", hpTrack, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), GREEN)
	corner(hpFill, 6)
	hpLabel = label("HpText", hpTrack, "BUS", UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), TITLE_FONT)
	infoLabel = label("Info", gui, "", UDim2.fromScale(0.4, 0.04), UDim2.fromScale(0.3, 0.22), TITLE_FONT, WHITE)
	infoLabel.TextStrokeTransparency = 0.3
end

local function buildSideButtons()
	sideButtons = frame("SideButtons", gui, UDim2.fromScale(0.13, 0.5), UDim2.fromScale(0.01, 0.25), PANEL)
	sideButtons.BackgroundTransparency = 1
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0.025, 0)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = sideButtons
	local h = UDim2.fromScale(1, 0.17)
	shopButton = button("Shop", sideButtons, "SHOP", h, UDim2.new(), Color3.fromRGB(60, 170, 80), function()
		UI.toggleShop()
	end)
	shopButton.LayoutOrder = 1
	buildButton = button("Build", sideButtons, "BUILD", h, UDim2.new(), BLUE, function()
		handlers.toggleBuild()
	end)
	buildButton.LayoutOrder = 2
	departButton = button("Depart", sideButtons, "HIT THE ROAD", h, UDim2.new(), Color3.fromRGB(220, 120, 40), function()
		handlers.depart()
	end)
	departButton.LayoutOrder = 3
	dailyButton = button("Daily", sideButtons, "DAILY", h, UDim2.new(), Color3.fromRGB(170, 90, 200), function()
		handlers.daily()
	end)
	dailyButton.LayoutOrder = 4
	local codes = button("Codes", sideButtons, "CODES", h, UDim2.new(), Color3.fromRGB(90, 90, 110), function()
		codesPanel.Visible = not codesPanel.Visible
	end)
	codes.LayoutOrder = 5
end

local function buildTutorial()
	tutorialPanel = frame("Tutorial", gui, UDim2.fromScale(0.24, 0.3), UDim2.fromScale(0.75, 0.22), PANEL)
	tutorialPanel.BackgroundTransparency = 0.15
	corner(tutorialPanel, 12)
	stroke(tutorialPanel, YELLOW, 2)
	label("Title", tutorialPanel, "GETTING READY", UDim2.fromScale(0.9, 0.13), UDim2.fromScale(0.05, 0.03), TITLE_FONT, YELLOW)
	tutorialList = frame("List", tutorialPanel, UDim2.fromScale(0.9, 0.8), UDim2.fromScale(0.05, 0.17), PANEL)
	tutorialList.BackgroundTransparency = 1
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0.02, 0)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = tutorialList
	for i, text in Config.Tutorial do
		local l = label(`Step{i}`, tutorialList, text, UDim2.fromScale(1, 0.18), UDim2.new(), BODY_FONT)
		l.LayoutOrder = i
		l.TextXAlignment = Enum.TextXAlignment.Left
	end
end

local function buildEventPanel()
	eventPanel = frame("Event", gui, UDim2.fromScale(0.5, 0.32), UDim2.fromScale(0.25, 0.6), PANEL)
	eventPanel.BackgroundTransparency = 0.08
	corner(eventPanel, 14)
	stroke(eventPanel, YELLOW, 3)
	eventPanel.Visible = false
	eventTitle = label("Title", eventPanel, "", UDim2.fromScale(0.92, 0.17), UDim2.fromScale(0.04, 0.04), TITLE_FONT, YELLOW)
	eventText = label("Text", eventPanel, "", UDim2.fromScale(0.92, 0.3), UDim2.fromScale(0.04, 0.22), BODY_FONT)
	eventButtons = frame("Buttons", eventPanel, UDim2.fromScale(0.92, 0.4), UDim2.fromScale(0.04, 0.55), PANEL)
	eventButtons.BackgroundTransparency = 1
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromScale(0.49, 0.46)
	grid.CellPadding = UDim2.fromScale(0.02, 0.06)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.Parent = eventButtons
end

local function buildDialog()
	dialogPanel = frame("Dialog", gui, UDim2.fromScale(0.56, 0.22), UDim2.fromScale(0.22, 0.72), PANEL)
	dialogPanel.BackgroundTransparency = 0.05
	corner(dialogPanel, 14)
	stroke(dialogPanel, YELLOW, 3)
	dialogPanel.Visible = false
	dialogPanel.ZIndex = 5
	dialogSpeaker = label("Speaker", dialogPanel, "", UDim2.fromScale(0.5, 0.22), UDim2.fromScale(0.03, 0.05), TITLE_FONT, YELLOW)
	dialogSpeaker.TextXAlignment = Enum.TextXAlignment.Left
	dialogText = label("Text", dialogPanel, "", UDim2.fromScale(0.94, 0.42), UDim2.fromScale(0.03, 0.29), BODY_FONT)
	dialogText.TextXAlignment = Enum.TextXAlignment.Left
	dialogButton = button("Next", dialogPanel, "NEXT", UDim2.fromScale(0.3, 0.22), UDim2.fromScale(0.67, 0.74), GREEN, function() end)
end

local shopRows: { [string]: { frame: Frame, buy: TextButton, owned: TextLabel, cost: TextLabel } } = {}

local function buildShop()
	shopPanel = frame("Shop", gui, UDim2.fromScale(0.6, 0.72), UDim2.fromScale(0.2, 0.14), PANEL)
	corner(shopPanel, 16)
	stroke(shopPanel, Color3.fromRGB(60, 170, 80), 3)
	shopPanel.Visible = false
	shopPanel.ZIndex = 4
	label("Title", shopPanel, "POPS' TRADING POST", UDim2.fromScale(0.7, 0.08), UDim2.fromScale(0.03, 0.02), TITLE_FONT, YELLOW)
	button("Close", shopPanel, "X", UDim2.fromScale(0.08, 0.08), UDim2.fromScale(0.9, 0.02), RED, function()
		shopPanel.Visible = false
	end)
	shopList = Instance.new("ScrollingFrame")
	shopList.Name = "List"
	shopList.Size = UDim2.fromScale(0.94, 0.86)
	shopList.Position = UDim2.fromScale(0.03, 0.12)
	shopList.BackgroundTransparency = 1
	shopList.BorderSizePixel = 0
	shopList.ScrollBarThickness = 8
	shopList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	shopList.CanvasSize = UDim2.new()
	shopList.ScrollingDirection = Enum.ScrollingDirection.Y
	shopList.Parent = shopPanel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = shopList

	local function row(order: number, title: string, description: string, color: Color3): (Frame, TextLabel, TextLabel)
		local f = frame(`Row{order}`, shopList, UDim2.new(1, -10, 0, 86), UDim2.new(), PANEL2)
		f.LayoutOrder = order
		corner(f, 10)
		local swatch = frame("Swatch", f, UDim2.new(0, 60, 0, 60), UDim2.new(0, 12, 0.5, -30), color)
		corner(swatch, 8)
		stroke(swatch)
		local t = label("Name", f, title, UDim2.new(0.5, -84, 0, 30), UDim2.new(0, 84, 0, 6), TITLE_FONT)
		t.TextXAlignment = Enum.TextXAlignment.Left
		local d = label("Desc", f, description, UDim2.new(0.5, -84, 0, 42), UDim2.new(0, 84, 0, 38), BODY_FONT, Color3.fromRGB(210, 210, 210))
		d.TextXAlignment = Enum.TextXAlignment.Left
		local cost = label("Cost", f, "", UDim2.new(0.25, 0, 0, 36), UDim2.new(0.5, 0, 0, 6), TITLE_FONT, Color3.fromRGB(170, 255, 170))
		local owned = label("Owned", f, "", UDim2.new(0.25, 0, 0, 30), UDim2.new(0.5, 0, 0, 46), BODY_FONT, Color3.fromRGB(200, 200, 255))
		return f, cost, owned
	end

	for i, piece in Config.Pieces do
		local stats = if piece.kind == "roof"
			then `{piece.description} Damage {piece.damage}, range {piece.range}. ROOF.`
			else `{piece.description} {piece.hp} HP{if piece.thorns then `, spikes {piece.thorns}` else ""}. SIDES.`
		local f, cost, owned = row(i, piece.name, stats, piece.color)
		local buy = button("Buy", f, "BUY", UDim2.new(0.2, 0, 0, 56), UDim2.new(0.78, 0, 0.5, -28), Color3.fromRGB(60, 170, 80), function()
			handlers.buy(piece.id)
		end)
		shopRows[piece.id] = { frame = f, buy = buy, owned = owned, cost = cost }
	end

	-- Robux items. Items without an ID yet show SOON.
	local order = 100
	local function robuxRow(name: string, description: string, price: number, id: number, isPass: boolean)
		order += 1
		local f, cost, owned = row(order, name, description, Color3.fromRGB(60, 200, 120))
		cost.Text = `R$ {price}`
		owned.Text = if isPass then "Game pass" else "Product"
		local text = if id == 0 then "SOON" else "BUY"
		button("BuyRobux", f, text, UDim2.new(0.2, 0, 0, 56), UDim2.new(0.78, 0, 0.5, -28), if id == 0 then Color3.fromRGB(90, 90, 100) else Color3.fromRGB(60, 200, 120), function()
			if id == 0 then
				return
			end
			if isPass then
				MarketplaceService:PromptGamePassPurchase(player, id)
			else
				MarketplaceService:PromptProductPurchase(player, id)
			end
		end)
	end
	for _, pass in Config.GamePasses do
		robuxRow(pass.name, pass.description, pass.price, pass.id, true)
	end
	for _, product in Config.Products do
		robuxRow(product.name, product.description, product.price, product.id, false)
	end
end

local function buildBuildBar()
	buildBar = frame("BuildBar", gui, UDim2.fromScale(0.7, 0.2), UDim2.fromScale(0.15, 0.78), PANEL)
	buildBar.BackgroundTransparency = 0.1
	corner(buildBar, 14)
	stroke(buildBar, BLUE, 3)
	buildBar.Visible = false
	buildHint = label("Hint", buildBar, "", UDim2.fromScale(0.74, 0.26), UDim2.fromScale(0.02, 0.03), BODY_FONT)
	buildHint.TextXAlignment = Enum.TextXAlignment.Left
	button("Done", buildBar, "DONE", UDim2.fromScale(0.2, 0.26), UDim2.fromScale(0.78, 0.03), GREEN, function()
		handlers.toggleBuild()
	end)
	buildList = Instance.new("ScrollingFrame")
	buildList.Name = "Pieces"
	buildList.Size = UDim2.fromScale(0.96, 0.62)
	buildList.Position = UDim2.fromScale(0.02, 0.34)
	buildList.BackgroundTransparency = 1
	buildList.BorderSizePixel = 0
	buildList.ScrollBarThickness = 6
	buildList.ScrollingDirection = Enum.ScrollingDirection.X
	buildList.AutomaticCanvasSize = Enum.AutomaticSize.X
	buildList.CanvasSize = UDim2.new()
	buildList.Parent = buildBar
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = buildList
end

local function buildCodes()
	codesPanel = frame("Codes", gui, UDim2.fromScale(0.3, 0.16), UDim2.fromScale(0.35, 0.4), PANEL)
	corner(codesPanel, 14)
	stroke(codesPanel, YELLOW, 3)
	codesPanel.Visible = false
	codesPanel.ZIndex = 4
	local box = Instance.new("TextBox")
	box.Name = "CodeBox"
	box.Size = UDim2.fromScale(0.9, 0.4)
	box.Position = UDim2.fromScale(0.05, 0.08)
	box.BackgroundColor3 = PANEL2
	box.TextColor3 = WHITE
	box.PlaceholderText = "Enter a code"
	box.Text = ""
	box.Font = BODY_FONT
	box.TextScaled = true
	box.ClearTextOnFocus = false
	box.Parent = codesPanel
	corner(box, 8)
	button("Redeem", codesPanel, "REDEEM", UDim2.fromScale(0.43, 0.36), UDim2.fromScale(0.05, 0.56), GREEN, function()
		if box.Text ~= "" then
			handlers.redeem(box.Text)
			box.Text = ""
		end
	end)
	button("Close", codesPanel, "CLOSE", UDim2.fromScale(0.43, 0.36), UDim2.fromScale(0.52, 0.56), RED, function()
		codesPanel.Visible = false
	end)
end

local function buildBanner()
	bannerFrame = frame("Banner", gui, UDim2.fromScale(0.6, 0.14), UDim2.fromScale(0.2, 0.26), PANEL)
	bannerFrame.BackgroundTransparency = 1
	bannerFrame.Visible = false
	bannerTitle = label("Title", bannerFrame, "", UDim2.fromScale(1, 0.6), UDim2.fromScale(0, 0), TITLE_FONT, YELLOW)
	bannerTitle.TextStrokeTransparency = 0
	local limit = bannerTitle:FindFirstChildOfClass("UITextSizeConstraint")
	if limit then
		limit.MaxTextSize = 60
	end
	bannerSub = label("Sub", bannerFrame, "", UDim2.fromScale(1, 0.36), UDim2.fromScale(0, 0.62), TITLE_FONT, WHITE)
	bannerSub.TextStrokeTransparency = 0.2
end

local function buildToasts()
	toastStack = frame("Toasts", gui, UDim2.fromScale(0.3, 0.4), UDim2.fromScale(0.69, 0.55), PANEL)
	toastStack.BackgroundTransparency = 1
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = toastStack
end

-- Public -----------------------------------------------------------------------------------------

function UI.init(h: Handlers)
	handlers = h
	gui = Instance.new("ScreenGui")
	gui.Name = "ZombieBusTrailUI"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")
	buildTopBar()
	buildRoutePanel()
	buildSideButtons()
	buildTutorial()
	buildEventPanel()
	buildShop()
	buildBuildBar()
	buildCodes()
	buildBanner()
	buildToasts()
	buildDialog()
end

local toastOrder = 0
function UI.notify(text: string, kind: string?)
	toastOrder += 1
	local color = if kind == "good" then Color3.fromRGB(40, 110, 50) elseif kind == "bad" then Color3.fromRGB(130, 40, 35) else PANEL2
	local f = frame("Toast", toastStack, UDim2.new(1, 0, 0, 44), UDim2.new(), color)
	f.LayoutOrder = toastOrder
	corner(f, 10)
	stroke(f)
	local l = label("Text", f, text, UDim2.new(1, -16, 1, -8), UDim2.fromOffset(8, 4), BODY_FONT)
	local limit = l:FindFirstChildOfClass("UITextSizeConstraint")
	if limit then
		limit.MaxTextSize = 20
	end
	task.delay(4, function()
		local tween = TweenService:Create(f, TweenInfo.new(0.4), { BackgroundTransparency = 1 })
		tween:Play()
		TweenService:Create(l, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		tween.Completed:Wait()
		f:Destroy()
	end)
end

local bannerToken = 0
function UI.banner(title: string, subtitle: string)
	bannerToken += 1
	local token = bannerToken
	bannerTitle.Text = title
	bannerSub.Text = subtitle
	bannerFrame.Visible = true
	task.delay(3.2, function()
		if token == bannerToken then
			bannerFrame.Visible = false
		end
	end)
end

function UI.dialog(speaker: string, lines: { string }, action: string?)
	local index = 1
	dialogPanel.Visible = true
	shopPanel.Visible = false
	local function show()
		dialogSpeaker.Text = speaker
		dialogText.Text = lines[index] or ""
		if index < #lines then
			dialogButton.Text = "NEXT"
			dialogButton.BackgroundColor3 = GREEN
		elseif action == "Depart" then
			dialogButton.Text = "HIT THE ROAD!"
			dialogButton.BackgroundColor3 = Color3.fromRGB(220, 120, 40)
		elseif action == "Shop" then
			dialogButton.Text = "OPEN SHOP"
			dialogButton.BackgroundColor3 = Color3.fromRGB(60, 170, 80)
		else
			dialogButton.Text = "OK"
			dialogButton.BackgroundColor3 = GREEN
		end
	end
	-- Replace the button so old dialogs' click handlers go away.
	local old = dialogButton
	dialogButton = button("Next", dialogPanel, "NEXT", old.Size, old.Position, GREEN, function()
		if index < #lines then
			index += 1
			show()
			return
		end
		dialogPanel.Visible = false
		if action then
			handlers.dialogAction(action)
		end
	end)
	old:Destroy()
	show()
end

function UI.toggleShop(force: boolean?)
	local open = if force ~= nil then force else not shopPanel.Visible
	shopPanel.Visible = open
	if open then
		codesPanel.Visible = false
	end
end

function UI.setBuild(on: boolean, selected: string?)
	buildOn = on
	selectedPiece = selected
	lastBuildKey = ""
	lastEventKey = ""
	buildBar.Visible = on
	buildButton.Text = if on then "DONE" else "BUILD"
	if on then
		shopPanel.Visible = false
	end
	UI.refreshBuildBar()
end

function UI.refreshBuildBar()
	if not buildOn then
		lastBuildKey = ""
		return
	end
	-- Only rebuild when something changed, so taps aren't lost to a rebuild.
	local parts = { state.phase or "", selectedPiece or "" }
	for _, piece in Config.Pieces do
		table.insert(parts, tostring((state.inventory or {})[piece.id] or 0))
	end
	local key = table.concat(parts, "|")
	if key == lastBuildKey then
		return
	end
	lastBuildKey = key
	for _, child in buildList:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local inventory = state.inventory or {}
	local any = false
	for i, piece in Config.Pieces do
		local count = inventory[piece.id] or 0
		if count > 0 then
			any = true
			local selected = selectedPiece == piece.id
			local b = button(piece.id, buildList, `{piece.name} x{count}`, UDim2.new(0, 170, 1, -8), UDim2.new(), if selected then YELLOW else piece.color, function()
				handlers.selectPiece(piece.id)
			end)
			b.LayoutOrder = i
			if selected then
				b.TextColor3 = Color3.fromRGB(30, 30, 30)
			end
		end
	end
	local canRemove = state.phase == "Town"
	if not any then
		buildHint.Text = if canRemove then "No pieces to place. Buy some in the SHOP! Tap a piece on the bus to take it off." else "No pieces to place. Buy some in the SHOP!"
	elseif selectedPiece then
		local piece = Config.PieceById[selectedPiece]
		buildHint.Text = if piece and piece.kind == "roof" then "Tap a BLUE spot on the roof to place it." else "Tap a GREEN spot on the bus to place it."
	else
		buildHint.Text = if canRemove then "Pick a piece below, then tap a glowing spot. Tap a placed piece to take it off." else "Pick a piece below, then tap a glowing spot."
	end
end

local function setVisible(instance: GuiObject, visible: boolean)
	if instance.Visible ~= visible then
		instance.Visible = visible
	end
end

local function updateEvent()
	local event = state.event
	local phase = state.phase
	local show = event ~= nil and (event.options ~= nil or event.result ~= nil or phase == "Scavenge" or phase == "City")
	if phase == "Horde" or phase == "Traveling" or phase == "Overrun" or buildOn then
		show = false
	end
	setVisible(eventPanel, show)
	if not show or not event then
		lastEventKey = ""
		return
	end
	eventTitle.Text = event.title
	eventText.Text = if event.result then event.result else event.text
	-- Only rebuild the buttons when the event changes.
	local key = `{phase}|{event.title}|{event.result or ""}|{table.concat(event.options or {}, ";")}`
	if key == lastEventKey then
		return
	end
	lastEventKey = key
	for _, child in eventButtons:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	if event.result then
		return
	end
	if event.options then
		for i, option in event.options do
			local color = if i == 1 then Color3.fromRGB(60, 170, 80) elseif i == 2 then BLUE else Color3.fromRGB(110, 110, 120)
			local b = button(`Option{i}`, eventButtons, option, UDim2.new(), UDim2.new(), color, function()
				handlers.choose(i)
			end)
			b.LayoutOrder = i
		end
	end
	if phase == "City" then
		local b = button("Repair", eventButtons, `Repair bus +{Config.CityRepair.hp} HP ({Config.CityRepair.cash} cash)`, UDim2.new(), UDim2.new(), Color3.fromRGB(170, 120, 60), function()
			handlers.repair()
		end)
		b.LayoutOrder = 10
	elseif phase == "Scavenge" then
		local b = button("Leave", eventButtons, "Back on the road!", UDim2.new(), UDim2.new(), Color3.fromRGB(220, 120, 40), function()
			handlers.leaveStop()
		end)
		b.LayoutOrder = 10
	end
end

function UI.update(newState: { [string]: any })
	state = newState
	cashLabel.Text = tostring(state.cash or 0)
	scrapLabel.Text = tostring(state.scrap or 0)
	local phase = state.phase or "Town"
	local inTown = phase == "Town"
	local canShop = inTown or phase == "City"

	-- Route + bus HP.
	setVisible(routePanel, not inTown)
	if not inTown then
		local legMiles = math.max(state.legMiles or 1, 1)
		routeLabel.Text = `{state.current or "?"}  to  {state.destination or "?"}`
		routeFill.Size = UDim2.fromScale(math.clamp((state.milesDone or 0) / legMiles, 0, 1), 1)
		stopLabel.Text = `{state.milesDone or 0} / {legMiles} mi   |   Stop {math.min(state.stopIndex or 0, state.stops or 0)} of {state.stops or 0}   |   Trip: {state.tripMiles or 0} mi`
		local hp = state.busHp or 0
		local max = math.max(state.busMax or 1, 1)
		local ratio = math.clamp(hp / max, 0, 1)
		hpFill.Size = UDim2.fromScale(ratio, 1)
		hpFill.BackgroundColor3 = if ratio > 0.5 then GREEN elseif ratio > 0.25 then YELLOW else RED
		hpLabel.Text = `BUS {hp} / {max}`
	end

	-- Info line under the route.
	local event = state.event
	local info = ""
	if phase == "Horde" then
		info = `Zombies left: {state.zombies or 0}  |  Equip your Scrap Blaster (1) and shoot!`
	elseif phase == "Scavenge" and event and event.timeLeft then
		info = `Time left: {event.timeLeft}s`
	elseif phase == "Choice" and event and event.timeLeft and not event.result then
		info = `Decide in {event.timeLeft}s`
	elseif phase == "Traveling" then
		info = "On the road..."
	elseif inTown then
		info = `Fort Hope  |  Best trip: {state.bestTripCities or 0} cities, {state.bestTripMiles or 0} mi`
	end
	infoLabel.Text = info

	-- Side buttons.
	setVisible(shopButton, canShop)
	setVisible(buildButton, canShop)
	local step = state.tutorialStep or 1
	setVisible(departButton, inTown and step >= 5)
	setVisible(dailyButton, true)
	dailyButton.Text = if state.dailyReady then "DAILY!" else "DAILY"
	if not canShop then
		shopPanel.Visible = false
	end

	-- Tutorial checklist.
	local inTutorial = step <= #Config.Tutorial
	setVisible(tutorialPanel, inTutorial and inTown)
	if inTutorial then
		for i, text in Config.Tutorial do
			local l = tutorialList:FindFirstChild(`Step{i}`) :: TextLabel?
			if l then
				local extra = if i == 2 and step == 2 then ` ({state.tutorialScrap or 0}/{Config.TutorialScrapPiles})` else ""
				if i < step then
					l.Text = `DONE  {text}`
					l.TextColor3 = Color3.fromRGB(120, 200, 120)
				elseif i == step then
					l.Text = `> {text}{extra}`
					l.TextColor3 = YELLOW
				else
					l.Text = `   {text}`
					l.TextColor3 = Color3.fromRGB(170, 170, 170)
				end
			end
		end
	end

	-- Shop rows.
	for id, row in shopRows do
		local piece = Config.PieceById[id]
		local locked = (state.citiesReached or 0) < piece.unlockCities
		row.cost.Text = if piece.scrap > 0 then `${piece.cash} + {piece.scrap} scrap` else `${piece.cash}`
		row.owned.Text = if locked then `Reach {piece.unlockCities} cities` else `Have: {(state.inventory or {})[id] or 0}`
		row.buy.Text = if locked then "LOCKED" else "BUY"
		local affordable = (state.cash or 0) >= piece.cash and (state.scrap or 0) >= piece.scrap
		row.buy.BackgroundColor3 = if locked or not affordable then Color3.fromRGB(90, 90, 100) else Color3.fromRGB(60, 170, 80)
	end

	updateEvent()
	UI.refreshBuildBar()
end

function UI.state(): { [string]: any }
	return state
end

return UI
