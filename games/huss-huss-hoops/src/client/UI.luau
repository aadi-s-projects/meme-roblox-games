--!strict
-- Huss Huss Hoops UI, built in code. Mobile first: sizes are scale-based (fractions of the
-- screen), buttons are big, and the DRIBBLE button sits bottom-center between the thumbstick and
-- the jump button. Images come from Assets; while an ID is 0 a plain colored shape + text is used.

local ContextActionService = game:GetService("ContextActionService")
local Debris = game:GetService("Debris")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Assets = require(ReplicatedStorage.Shared.Assets)
local Config = require(ReplicatedStorage.Shared.Config)

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local UI = {}

-- Theme ------------------------------------------------------------------------------------------

local FONT = Enum.Font.FredokaOne
local PANEL = Color3.fromRGB(34, 22, 58)
local PANEL_LIGHT = Color3.fromRGB(58, 40, 92)
local PINK = Color3.fromRGB(255, 70, 170)
local YELLOW = Color3.fromRGB(255, 205, 50)
local GREEN = Color3.fromRGB(60, 210, 110)
local GREY = Color3.fromRGB(110, 105, 125)
local ORANGE = Color3.fromRGB(255, 130, 40)
local WHITE = Color3.new(1, 1, 1)

-- Remotes ----------------------------------------------------------------------------------------

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local function rf(name: string): RemoteFunction
	return remotes:WaitForChild(name) :: RemoteFunction
end
local function re(name: string): RemoteEvent
	return remotes:WaitForChild(name) :: RemoteEvent
end
local DribbleEvent = re("Dribble")
local SetAutoEvent = re("SetAutoDribble")

-- Small helpers -----------------------------------------------------------------------------------

local function make(className: string, props: { [string]: any }, children: { Instance }?): any
	local instance = Instance.new(className)
	for key, value in props do
		if key ~= "Parent" then
			(instance :: any)[key] = value
		end
	end
	if children then
		for _, child in children do
			child.Parent = instance
		end
	end
	if props.Parent then
		instance.Parent = props.Parent
	end
	return instance
end

local function corner(scale: number?): UICorner
	return make("UICorner", { CornerRadius = UDim.new(scale or 0.2, 0) })
end

local function stroke(color: Color3?, thickness: number?): UIStroke
	return make("UIStroke", {
		Color = color or Color3.fromRGB(15, 10, 25),
		Thickness = thickness or 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local function textStroke(): UIStroke
	return make("UIStroke", { Color = Color3.fromRGB(15, 10, 25), Thickness = 1.5 })
end

local function maxText(size: number): UITextSizeConstraint
	return make("UITextSizeConstraint", { MaxTextSize = size, MinTextSize = 8 })
end

local function label(props: { [string]: any }): TextLabel
	local defaults: { [string]: any } = {
		BackgroundTransparency = 1,
		Font = FONT,
		TextScaled = true,
		TextColor3 = WHITE,
	}
	for k, v in props do
		defaults[k] = v
	end
	return make("TextLabel", defaults, { textStroke() })
end

local function button(props: { [string]: any }): TextButton
	local defaults: { [string]: any } = {
		AutoButtonColor = true,
		Font = FONT,
		TextScaled = true,
		TextColor3 = WHITE,
		BackgroundColor3 = PINK,
	}
	for k, v in props do
		defaults[k] = v
	end
	return make("TextButton", defaults, { corner(0.25), stroke(), textStroke(), maxText(30) })
end

-- An icon from Assets, or a colored circle with a short text when the image isn't uploaded yet.
local function icon(assetName: string, fallbackText: string, fallbackColor: Color3, tint: Color3?): GuiObject
	local image = Assets.image(assetName)
	if image ~= "" then
		return make("ImageLabel", {
			BackgroundTransparency = 1,
			Image = image,
			ImageColor3 = tint or WHITE,
			ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.fromScale(1, 1),
		})
	end
	return make("Frame", {
		BackgroundColor3 = tint or fallbackColor,
		Size = UDim2.fromScale(1, 1),
	}, {
		corner(0.5),
		stroke(),
		label({ Text = fallbackText, Size = UDim2.fromScale(1, 1) }),
	})
end

local function abbreviate(n: number): string
	n = math.floor(n)
	local units = { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }
	for _, unit in units do
		if n >= unit[1] then
			local value = n / unit[1]
			local text = if value >= 100 then tostring(math.floor(value)) else string.format("%.1f", value)
			return (text:gsub("%.0$", "")) .. unit[2]
		end
	end
	return tostring(n)
end

local function commas(n: number): string
	local s = tostring(math.floor(n))
	local formatted = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (formatted:gsub("^,", ""))
end

-- State --------------------------------------------------------------------------------------------

local state: { [string]: any }? = nil
local currentHuss = 0

local gui = make("ScreenGui", {
	Name = "HussUI",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

-- HUD: Huss counter, location, invite progress -----------------------------------------------

local top = make("Frame", {
	Name = "Top",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.015),
	Size = UDim2.fromScale(0.36, 0.2),
	BackgroundTransparency = 1,
	Parent = gui,
}, {
	make("UIListLayout", {
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0.03, 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
	make("UISizeConstraint", { MinSize = Vector2.new(220, 70), MaxSize = Vector2.new(520, 170) }),
})

local counter = make("Frame", {
	Name = "Counter",
	LayoutOrder = 1,
	Size = UDim2.fromScale(0.8, 0.42),
	BackgroundColor3 = PANEL,
	BackgroundTransparency = 0.1,
	Parent = top,
}, { corner(0.5), stroke(YELLOW, 3) })
local counterIcon = make("Frame", {
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.fromScale(0.03, 0.5),
	Size = UDim2.fromScale(0.85, 0.85),
	SizeConstraint = Enum.SizeConstraint.RelativeYY,
	Parent = counter,
})
icon("HussIcon", "H", YELLOW).Parent = counterIcon
local hussText = label({
	Text = "0 Huss",
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.fromScale(0.25, 0.5),
	Size = UDim2.fromScale(0.7, 0.75),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = YELLOW,
	Parent = counter,
})

local locationText = label({
	Name = "Location",
	LayoutOrder = 2,
	Text = "Driveway",
	Size = UDim2.fromScale(1, 0.18),
	Parent = top,
})

local inviteBar = make("Frame", {
	Name = "InviteBar",
	LayoutOrder = 3,
	Size = UDim2.fromScale(1, 0.24),
	BackgroundColor3 = PANEL,
	BackgroundTransparency = 0.15,
	Visible = false,
	Parent = top,
}, { corner(0.5), stroke(PINK, 2) })
local inviteFill = make("Frame", {
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = PINK,
	Parent = inviteBar,
}, { corner(0.5) })
local inviteText = label({
	Text = "",
	Size = UDim2.fromScale(0.96, 0.85),
	Position = UDim2.fromScale(0.02, 0.075),
	ZIndex = 2,
	Parent = inviteBar,
})

-- Toasts ------------------------------------------------------------------------------------------

local toastHolder = make("Frame", {
	Name = "Toasts",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.25),
	Size = UDim2.fromScale(0.5, 0.25),
	BackgroundTransparency = 1,
	ZIndex = 20, -- above open windows, so shop/code feedback is visible
	Parent = gui,
}, {
	make("UIListLayout", {
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0.04, 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})

local toastColors: { [string]: Color3 } = {
	info = PANEL_LIGHT,
	invite = PINK,
	unlock = GREEN,
	swish = ORANGE,
	error = Color3.fromRGB(200, 50, 60),
}

local toastOrder = 0
function UI.toast(text: string, kind: string?)
	toastOrder += 1
	local holder = make("Frame", {
		LayoutOrder = toastOrder,
		Size = UDim2.fromScale(1, 0.3),
		BackgroundColor3 = toastColors[kind or "info"] or PANEL_LIGHT,
		BackgroundTransparency = 0.05,
		Parent = toastHolder,
	}, { corner(0.4), stroke() })
	label({ Text = text, Size = UDim2.fromScale(0.94, 0.8), Position = UDim2.fromScale(0.03, 0.1), Parent = holder })
	local children = toastHolder:GetChildren()
	local frames = 0
	for _, child in children do
		if child:IsA("Frame") then
			frames += 1
		end
	end
	if frames > 3 then
		for _, child in children do
			if child:IsA("Frame") and child ~= holder then
				child:Destroy()
				break
			end
		end
	end
	Debris:AddItem(holder, 3.5)
end

-- Dribble button ---------------------------------------------------------------------------------

local dribbleButton = make("TextButton", {
	Name = "Dribble",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.fromScale(0.5, 0.96),
	Size = UDim2.fromScale(0.2, 0.2),
	SizeConstraint = Enum.SizeConstraint.RelativeYY,
	BackgroundColor3 = ORANGE,
	AutoButtonColor = true,
	Text = "",
	Parent = gui,
}, {
	corner(0.5),
	stroke(Color3.fromRGB(90, 30, 0), 4),
	make("UISizeConstraint", { MinSize = Vector2.new(84, 84), MaxSize = Vector2.new(190, 190) }),
})
-- Basketball seams on the fallback button.
make("Frame", { BackgroundColor3 = Color3.fromRGB(90, 30, 0), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 3), Parent = dribbleButton })
make("Frame", { BackgroundColor3 = Color3.fromRGB(90, 30, 0), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 3, 1, 0), Parent = dribbleButton })
label({ Text = "DRIBBLE", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.85, 0.3), Parent = dribbleButton })
local holdHint = label({ Text = "hold", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.68), Size = UDim2.fromScale(0.5, 0.16), Parent = dribbleButton })

local holding = false
local lastSent = 0

local function cooldown(): number
	local shoe = if state then Config.Shoes[state.shoe] else Config.Shoes[1]
	return shoe.cooldown
end

local function tryDribble()
	local now = os.clock()
	if now - lastSent >= cooldown() then
		lastSent = now
		DribbleEvent:FireServer()
	end
end

-- Track the exact finger holding the button, so lifting the thumbstick finger doesn't stop it.
local holdInput: InputObject? = nil
dribbleButton.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		holdInput = input
		holding = true
		tryDribble()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	local mouseUp = input.UserInputType == Enum.UserInputType.MouseButton1
		and holdInput ~= nil
		and holdInput.UserInputType == Enum.UserInputType.MouseButton1
	if input == holdInput or mouseUp then
		holdInput = nil
		holding = false
	end
end)

ContextActionService:BindAction("HussDribble", function(_, inputState)
	if inputState == Enum.UserInputState.Begin then
		holding = true
		tryDribble()
	elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
		holding = false
	end
	return Enum.ContextActionResult.Sink
end, false, Enum.KeyCode.E, Enum.KeyCode.ButtonX)

task.spawn(function()
	while true do
		task.wait(0.03)
		if holding then
			tryDribble()
		end
	end
end)

-- "huss!" popups each time a dribble lands.
function UI.onProgress(progress: { [string]: any })
	local popup = label({
		Text = `huss! +{abbreviate(progress.rate or 0)}`,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5 + (math.random() - 0.5) * 0.25, 0.7),
		Size = UDim2.fromScale(0.2, 0.06),
		TextColor3 = YELLOW,
		Rotation = (math.random() - 0.5) * 16,
		ZIndex = 20,
		Parent = gui,
	})
	TweenService:Create(popup, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = popup.Position - UDim2.fromScale(0, 0.12),
		TextTransparency = 1,
	}):Play()
	Debris:AddItem(popup, 0.85)

	locationText.Text = `{progress.label} | +{abbreviate(progress.rate or 0)} per dribble`
	if progress.court and not progress.invited then
		local court = nil
		for _, c in Config.Courts do
			if c.id == progress.court then
				court = c
			end
		end
		inviteBar.Visible = true
		local fraction = math.clamp((progress.count or 0) / (progress.needed or 1), 0, 1)
		inviteFill.Size = UDim2.fromScale(fraction, 1)
		inviteText.Text = `Invite to {court and court.party or "the party"}: {progress.count}/{progress.needed}`
	else
		inviteBar.Visible = false
	end
end

-- Modal windows -----------------------------------------------------------------------------------

local openWindow: GuiObject? = nil

local function closeWindow()
	if openWindow then
		openWindow.Visible = false
		openWindow = nil
	end
end

local function window(name: string, title: string, size: UDim2): (Frame, Frame)
	local frame = make("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = size,
		BackgroundColor3 = PANEL,
		Visible = false,
		ZIndex = 10,
		Parent = gui,
	}, { corner(0.06), stroke(YELLOW, 3) })
	label({
		Text = title,
		Position = UDim2.fromScale(0.04, 0.02),
		Size = UDim2.fromScale(0.75, 0.11),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = YELLOW,
		Parent = frame,
	})
	local close = button({
		Text = "X",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(0.98, 0.02),
		Size = UDim2.fromScale(0.12, 0.12),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundColor3 = Color3.fromRGB(200, 50, 60),
		Parent = frame,
	})
	close.Activated:Connect(closeWindow)
	local body = make("Frame", {
		Name = "Body",
		Position = UDim2.fromScale(0.03, 0.16),
		Size = UDim2.fromScale(0.94, 0.8),
		BackgroundTransparency = 1,
		Parent = frame,
	})
	return frame, body
end

local function open(frame: GuiObject)
	closeWindow()
	frame.Visible = true
	openWindow = frame
end

-- Shop --------------------------------------------------------------------------------------------

local shopFrame, shopBody = window("Shop", "SHOP", UDim2.fromScale(0.72, 0.78))
make("UISizeConstraint", { MaxSize = Vector2.new(900, 620) }).Parent = shopFrame

local tabs = { "Balls", "Shoes", "Courts", "Trails", "Robux" }
local currentTab = "Balls"
local tabBar = make("Frame", {
	Size = UDim2.fromScale(1, 0.14),
	BackgroundTransparency = 1,
	Parent = shopBody,
}, {
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0.015, 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})
local list = make("ScrollingFrame", {
	Position = UDim2.fromScale(0, 0.17),
	Size = UDim2.fromScale(1, 0.83),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollBarThickness = 8,
	ScrollingDirection = Enum.ScrollingDirection.Y,
	Parent = shopBody,
}, {
	make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
})

local renderShop: () -> ()

local tabButtons: { [string]: TextButton } = {}
for i, tab in tabs do
	local b = button({
		Text = tab,
		LayoutOrder = i,
		Size = UDim2.fromScale(0.188, 1),
		BackgroundColor3 = PANEL_LIGHT,
		Parent = tabBar,
	})
	b.Activated:Connect(function()
		currentTab = tab
		renderShop()
	end)
	tabButtons[tab] = b
end

local function rowHeight(): number
	return math.clamp(math.floor(camera.ViewportSize.Y * 0.12), 52, 96)
end

type RowSpec = {
	order: number,
	iconName: string,
	iconText: string,
	iconColor: Color3,
	iconTint: Color3?,
	title: string,
	subtitle: string,
	actionText: string,
	actionColor: Color3,
	onAction: (() -> ())?,
	secondText: string?,
	onSecond: (() -> ())?,
}

local function row(spec: RowSpec)
	local h = rowHeight()
	local frame = make("Frame", {
		LayoutOrder = spec.order,
		Size = UDim2.new(1, -10, 0, h),
		BackgroundColor3 = PANEL_LIGHT,
		Parent = list,
	}, { corner(0.2) })
	local iconHolder = make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 8, 0.5, 0),
		Size = UDim2.fromScale(0.8, 0.8),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		Parent = frame,
	})
	icon(spec.iconName, spec.iconText, spec.iconColor, spec.iconTint).Parent = iconHolder
	local textLeft = h * 0.8 + 16
	label({
		Text = spec.title,
		Position = UDim2.new(0, textLeft, 0.08, 0),
		Size = UDim2.new(0.55, -textLeft, 0.46, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = frame,
	})
	label({
		Text = spec.subtitle,
		Position = UDim2.new(0, textLeft, 0.54, 0),
		Size = UDim2.new(0.55, -textLeft, 0.36, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(215, 200, 240),
		Parent = frame,
	})
	local hasSecond = spec.secondText ~= nil
	local action = button({
		Text = spec.actionText,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.new(if hasSecond then 0.2 else 0.3, 0, 0.72, 0),
		BackgroundColor3 = spec.actionColor,
		AutoButtonColor = spec.onAction ~= nil,
		Parent = frame,
	})
	if spec.onAction then
		action.Activated:Connect(spec.onAction)
	end
	if hasSecond then
		local second = button({
			Text = spec.secondText,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(0.78, -12, 0.5, 0),
			Size = UDim2.new(0.18, 0, 0.72, 0),
			BackgroundColor3 = PINK,
			Parent = frame,
		})
		if spec.onSecond then
			second.Activated:Connect(spec.onSecond)
		end
	end
end

local function infoRow(order: number, text: string)
	local frame = make("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, -10, 0, math.floor(rowHeight() * 0.55)),
		BackgroundTransparency = 1,
		Parent = list,
	})
	label({ Text = text, Size = UDim2.fromScale(1, 0.8), TextColor3 = YELLOW, Parent = frame })
end

local function runAction(remote: string, ...: any)
	local result = rf(remote):InvokeServer(...)
	if type(result) == "table" then
		UI.toast(result.message, if result.ok then "unlock" else "error")
	end
end

local function priceButton(price: number): (string, Color3)
	if currentHuss >= price then
		return `BUY {abbreviate(price)}`, GREEN
	end
	return abbreviate(price), GREY
end

local function renderTiers(kind: string)
	assert(state)
	local items: { any } = if kind == "ball" then Config.Balls :: any else Config.Shoes :: any
	local current = if kind == "ball" then state.ball else state.shoe
	for i, item in items do
		local subtitle = if kind == "ball"
			then `{abbreviate(item.power)} Huss per dribble`
			else `{string.format("%.1f", 1 / item.cooldown)} dribbles per second`
		local actionText, actionColor = "", GREY
		local onAction: (() -> ())? = nil
		if i <= current then
			actionText, actionColor = if i == current then "USING" else "OWNED", PANEL
		elseif i == current + 1 then
			actionText, actionColor = priceButton(item.price)
			onAction = function()
				runAction("Buy", kind, i)
			end
		else
			actionText = `LOCKED {abbreviate(item.price)}`
		end
		row({
			order = i,
			iconName = if kind == "ball" then "BallIcon" else "ShoeIcon",
			iconText = if kind == "ball" then "B" else "S",
			iconColor = ORANGE,
			iconTint = if kind == "ball" then item.color else nil,
			title = item.name,
			subtitle = subtitle,
			actionText = actionText,
			actionColor = actionColor,
			onAction = onAction,
		})
	end
end

local function renderCourts()
	assert(state)
	for i, court in Config.Courts do
		local owned = state.courts[court.id] == true
		local previousOwned = i == 1 or state.courts[Config.Courts[i - 1].id] == true
		local invited = state.invites[court.id] == true
		local dribbles = state.courtDribbles[court.id] or 0
		local inviteInfo = if invited
			then `Invited to the {court.party}!`
			else `Invite: {math.min(dribbles, court.inviteDribbles)}/{court.inviteDribbles} dribbles here`
		local actionText, actionColor = "", GREY
		local onAction: (() -> ())? = nil
		if owned then
			actionText, actionColor = "GO", PINK
			onAction = function()
				closeWindow()
				runAction("GoToCourt", court.id)
			end
		elseif previousOwned then
			actionText, actionColor = priceButton(court.price)
			onAction = function()
				runAction("Buy", "court", court.id)
			end
		else
			actionText = `LOCKED {abbreviate(court.price)}`
		end
		row({
			order = i,
			iconName = "CourtIcon",
			iconText = tostring(i),
			iconColor = if owned then GREEN else GREY,
			title = `{court.name} (x{court.multiplier})`,
			subtitle = inviteInfo,
			actionText = actionText,
			actionColor = actionColor,
			onAction = onAction,
		})
	end
end

local function renderTrails()
	assert(state)
	row({
		order = 0,
		iconName = "TrailIcon",
		iconText = "-",
		iconColor = GREY,
		title = "No trail",
		subtitle = "Just you and the ball",
		actionText = if state.equippedTrail == "" then "USING" else "USE",
		actionColor = if state.equippedTrail == "" then PANEL else PINK,
		onAction = function()
			runAction("EquipTrail", "")
		end,
	})
	for i, trail in Config.Trails do
		local owned = state.trails[trail.name] == true
		local equipped = state.equippedTrail == trail.name
		local actionText, actionColor = "", GREY
		if equipped then
			actionText, actionColor = "USING", PANEL
		elseif owned then
			actionText, actionColor = "USE", PINK
		else
			actionText, actionColor = priceButton(trail.price)
		end
		row({
			order = i,
			iconName = "TrailIcon",
			iconText = "T",
			iconColor = trail.colors[1],
			iconTint = trail.colors[1],
			title = trail.name,
			subtitle = "Cosmetic: shows off where you've been",
			actionText = actionText,
			actionColor = actionColor,
			onAction = if equipped then nil else function()
				runAction("Buy", "trail", trail.name)
			end,
		})
	end
end

local function renderRobux()
	assert(state)
	infoRow(0, "No random items: you always know exactly what you get.")
	local order = 1
	local passNames = { "DoubleHuss", "AutoDribble", "VIP" }
	for _, name in passNames do
		local pass = (Config.GamePasses :: any)[name]
		local owned = state.passes[name] == true
		local actionText, actionColor = `{pass.price} R$`, GREEN
		local onAction: (() -> ())? = nil
		if owned then
			actionText, actionColor = "OWNED", PANEL
		elseif pass.id == 0 then
			actionText, actionColor = "SOON", GREY
		else
			onAction = function()
				MarketplaceService:PromptGamePassPurchase(player, pass.id)
			end
		end
		row({
			order = order,
			iconName = "RobuxShopIcon",
			iconText = "R$",
			iconColor = YELLOW,
			title = `{pass.name} (game pass)`,
			subtitle = pass.description,
			actionText = actionText,
			actionColor = actionColor,
			onAction = onAction,
		})
		order += 1
	end
	for _, name in { "HussSmall", "HussMedium", "HussLarge", "RebirthToken" } do
		local product = (Config.Products :: any)[name]
		local subtitle = if product.dribbles
			then `{product.description} = {commas(state.packHuss[name] or 0)} Huss right now`
			else product.description
		local actionText, actionColor = `{product.price} R$`, GREEN
		local onAction: (() -> ())? = nil
		if product.id == 0 then
			actionText, actionColor = "SOON", GREY
		else
			onAction = function()
				MarketplaceService:PromptProductPurchase(player, product.id)
			end
		end
		row({
			order = order,
			iconName = if product.rebirth then "RebirthIcon" else "HussIcon",
			iconText = if product.rebirth then "R" else "H",
			iconColor = if product.rebirth then PINK else YELLOW,
			title = if product.rebirth then "Rebirth Token" else "Huss Pack",
			subtitle = subtitle,
			actionText = actionText,
			actionColor = actionColor,
			onAction = onAction,
		})
		order += 1
	end
end

renderShop = function()
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	for tab, b in tabButtons do
		b.BackgroundColor3 = if tab == currentTab then PINK else PANEL_LIGHT
	end
	if not state then
		infoRow(1, "Loading...")
		return
	end
	if currentTab == "Balls" then
		renderTiers("ball")
	elseif currentTab == "Shoes" then
		renderTiers("shoe")
	elseif currentTab == "Courts" then
		renderCourts()
	elseif currentTab == "Trails" then
		renderTrails()
	else
		renderRobux()
	end
end

function UI.openShop(tab: string?)
	if tab then
		currentTab = tab
	end
	renderShop()
	open(shopFrame)
end

-- Codes -------------------------------------------------------------------------------------------

local codesFrame, codesBody = window("Codes", "CODES", UDim2.fromScale(0.42, 0.42))
make("UISizeConstraint", { MinSize = Vector2.new(260, 180), MaxSize = Vector2.new(520, 320) }).Parent = codesFrame
local codeBox = make("TextBox", {
	PlaceholderText = "Type a code",
	Text = "",
	Font = FONT,
	TextScaled = true,
	ClearTextOnFocus = false,
	BackgroundColor3 = WHITE,
	TextColor3 = PANEL,
	Size = UDim2.fromScale(1, 0.34),
	Parent = codesBody,
}, { corner(0.3), maxText(30) })
local redeem = button({
	Text = "REDEEM",
	Position = UDim2.fromScale(0.2, 0.44),
	Size = UDim2.fromScale(0.6, 0.3),
	BackgroundColor3 = GREEN,
	Parent = codesBody,
})
label({
	Text = "New codes are posted on the game page.",
	Position = UDim2.fromScale(0, 0.8),
	Size = UDim2.fromScale(1, 0.18),
	TextColor3 = Color3.fromRGB(215, 200, 240),
	Parent = codesBody,
})
redeem.Activated:Connect(function()
	if codeBox.Text ~= "" then
		runAction("RedeemCode", codeBox.Text)
		codeBox.Text = ""
	end
end)

-- Rebirth -----------------------------------------------------------------------------------------

local rebirthFrame, rebirthBody = window("Rebirth", "REBIRTH", UDim2.fromScale(0.5, 0.55))
make("UISizeConstraint", { MinSize = Vector2.new(280, 200), MaxSize = Vector2.new(600, 380) }).Parent = rebirthFrame
local rebirthText = label({
	Text = "",
	Size = UDim2.fromScale(1, 0.62),
	TextWrapped = true,
	Parent = rebirthBody,
}) :: TextLabel
local rebirthButton = button({
	Text = "REBIRTH",
	Position = UDim2.fromScale(0.05, 0.7),
	Size = UDim2.fromScale(0.42, 0.26),
	BackgroundColor3 = GREEN,
	Parent = rebirthBody,
})
local rebirthCancel = button({
	Text = "NOT YET",
	Position = UDim2.fromScale(0.53, 0.7),
	Size = UDim2.fromScale(0.42, 0.26),
	BackgroundColor3 = GREY,
	Parent = rebirthBody,
})
rebirthCancel.Activated:Connect(closeWindow)
rebirthButton.Activated:Connect(function()
	closeWindow()
	runAction("Rebirth")
end)

local function renderRebirth()
	if not state then
		return
	end
	local nextMultiplier = state.rebirthMultiplier + Config.RebirthMultiplier
	rebirthText.Text = `The party's over... back home alone.\n`
		.. `Resets Huss, balls, shoes, courts and invites. Keeps trails and titles.\n`
		.. `You get x{nextMultiplier} Huss forever.\nCost: {commas(state.rebirthCost)} Huss`
	local canAfford = currentHuss >= state.rebirthCost
	rebirthButton.BackgroundColor3 = if canAfford then GREEN else GREY
	rebirthButton.Text = if canAfford then "REBIRTH" else `NEED {abbreviate(state.rebirthCost)}`
end

-- Side menu ---------------------------------------------------------------------------------------

local menu = make("Frame", {
	Name = "Menu",
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.fromScale(0.012, 0.45),
	Size = UDim2.fromScale(0.11, 0.62),
	SizeConstraint = Enum.SizeConstraint.RelativeYY,
	BackgroundTransparency = 1,
	Parent = gui,
}, {
	make("UIListLayout", { Padding = UDim.new(0.025, 0), SortOrder = Enum.SortOrder.LayoutOrder }),
})

local function menuButton(order: number, iconName: string, fallback: string, color: Color3, caption: string, onClick: () -> ()): TextButton
	local b = make("TextButton", {
		LayoutOrder = order,
		Size = UDim2.fromScale(1, 0.18),
		BackgroundColor3 = color,
		Text = "",
		AutoButtonColor = true,
	}, { corner(0.25), stroke(Color3.fromRGB(15, 10, 25), 3) })
	b.Parent = menu
	local iconHolder = make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.06),
		Size = UDim2.fromScale(0.62, 0.62),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		Parent = b,
	})
	icon(iconName, fallback, color).Parent = iconHolder
	label({ Text = caption, Position = UDim2.fromScale(0.04, 0.68), Size = UDim2.fromScale(0.92, 0.3), Parent = b })
	b.Activated:Connect(onClick)
	return b
end

menuButton(1, "ShopButton", "$", PINK, "SHOP", function()
	if openWindow == shopFrame then
		closeWindow()
	else
		UI.openShop()
	end
end)
local dailyButton = menuButton(2, "DailyIcon", "D", GREEN, "DAILY", function()
	runAction("ClaimDaily")
end)
local dailyDot = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.92, 0.08),
	Size = UDim2.fromScale(0.3, 0.3),
	BackgroundColor3 = Color3.fromRGB(255, 50, 60),
	Visible = false,
	Parent = dailyButton,
}, { corner(0.5), label({ Text = "!", Size = UDim2.fromScale(1, 1) }) })
menuButton(3, "CodesIcon", "C", Color3.fromRGB(80, 140, 255), "CODES", function()
	if openWindow == codesFrame then
		closeWindow()
	else
		open(codesFrame)
	end
end)
menuButton(4, "RebirthIcon", "R", Color3.fromRGB(150, 80, 255), "REBIRTH", function()
	if openWindow == rebirthFrame then
		closeWindow()
	else
		renderRebirth()
		open(rebirthFrame)
	end
end)
local autoButton = menuButton(5, "BallIcon", "A", ORANGE, "AUTO: OFF", function()
	if state then
		SetAutoEvent:FireServer(not state.autoDribble)
	end
end)
autoButton.Visible = false
local autoCaption = autoButton:FindFirstChildOfClass("TextLabel") :: TextLabel

-- Updates -------------------------------------------------------------------------------------------

local function refreshHuss()
	hussText.Text = `{abbreviate(currentHuss)} Huss`
end

function UI.setHuss(value: number)
	currentHuss = value
	refreshHuss()
end

local shopDirty = false
function UI.setState(newState: { [string]: any })
	state = newState
	currentHuss = newState.huss
	refreshHuss()
	dailyDot.Visible = newState.dailySecondsLeft <= 0
	autoButton.Visible = newState.passes.AutoDribble == true
	autoCaption.Text = if newState.autoDribble then "AUTO: ON" else "AUTO: OFF"
	holdHint.Text = if newState.autoDribble then "auto" else "hold"
	if openWindow == shopFrame then
		renderShop()
	elseif openWindow == rebirthFrame then
		renderRebirth()
	end
end

-- How many shop prices you can afford: the shop only rebuilds when this changes, so buttons
-- don't flicker under your finger while Huss ticks up.
local function affordableCount(): number
	local count = 0
	local prices = {}
	for _, list in { Config.Balls :: { any }, Config.Shoes :: { any }, Config.Courts :: { any }, Config.Trails :: { any } } do
		for _, item in list do
			table.insert(prices, item.price)
		end
	end
	for _, price in prices do
		if currentHuss >= price then
			count += 1
		end
	end
	return count
end

-- Keep shop prices green/grey as Huss changes, without rebuilding on every single dribble.
task.spawn(function()
	local lastCount = -1
	while true do
		task.wait(0.6)
		local count = affordableCount()
		if openWindow == shopFrame and count ~= lastCount then
			shopDirty = true
		end
		lastCount = count
		if shopDirty and openWindow == shopFrame then
			shopDirty = false
			renderShop()
		elseif openWindow == rebirthFrame then
			renderRebirth()
		end
		if state and state.dailySecondsLeft > 0 then
			state.dailySecondsLeft -= 0.6
			dailyDot.Visible = state.dailySecondsLeft <= 0
		end
	end
end)

return UI
