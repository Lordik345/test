local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
	Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
	LocalPlayer = Players.LocalPlayer
end

local Camera = Workspace.CurrentCamera
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	Camera = Workspace.CurrentCamera
end)

local REQUIRED_KEY = "rob"

if LocalPlayer:FindFirstChild("PlayerGui") then
	for _, name in ipairs({ "RobRushKeyGui", "RobRushAllInOneGui" }) do
		local old = LocalPlayer.PlayerGui:FindFirstChild(name)
		if old then old:Destroy() end
	end
end

local function startHub()
	local state = {
		noclip = false,
		instantPrompt = false,
		speed = false,
		playerEsp = false,
		npcEsp = false,
		aimbot = false,
		aimOnFire = true,
		aimOnAds = true,
		manualTriggerHeld = false,
		showFov = true,
		teamCheck = true,
		ignoreWalls = false,
		targetNpc = false,
		minimized = false
	}

	local normalSpeed = 16
	local boostedSpeed = 26
	local fovRadius = 110
	local smoothness = 0.28
	local baseFov = Camera and Camera.FieldOfView or 70
	local isFiringOrTouching = false
	local cachedNpcs = {}

	local function getHumanoid(char)
		return char and char:FindFirstChildOfClass("Humanoid")
	end

	local function applySpeed(hum, value)
		if not hum then return end
		pcall(function()
			hum.WalkSpeed = value
		end)
	end

	local function isAlive(model)
		local hum = getHumanoid(model)
		return hum and hum.Health > 0
	end

	local function isSameTeam(plr)
		if not state.teamCheck then return false end
		if LocalPlayer.Team ~= nil and plr.Team ~= nil then
			return LocalPlayer.Team == plr.Team
		end
		if LocalPlayer.TeamColor ~= nil and plr.TeamColor ~= nil and not LocalPlayer.Neutral and not plr.Neutral then
			return LocalPlayer.TeamColor == plr.TeamColor
		end
		return false
	end

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			isFiringOrTouching = true
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			isFiringOrTouching = false
		end
	end)

	local function isAimingDownSights()
		if not state.aimOnAds or not Camera then return false end
		if Camera.FieldOfView < (baseFov - 4) then
			return true
		end
		return false
	end

	task.spawn(function()
		while task.wait(1.5) do
			if not LocalPlayer or not LocalPlayer.Parent then break end
			if Camera and Camera.FieldOfView >= 65 and Camera.FieldOfView <= 95 then
				baseFov = Camera.FieldOfView
			end
		end
	end)

	task.spawn(function()
		while task.wait(2) do
			if not LocalPlayer or not LocalPlayer.Parent then break end
			local list = {}
			if state.targetNpc or state.npcEsp then
				for _, desc in ipairs(Workspace:GetDescendants()) do
					if desc:IsA("Model") and desc ~= LocalPlayer.Character then
						local hum = desc:FindFirstChildOfClass("Humanoid")
						local hrp = desc:FindFirstChild("HumanoidRootPart")
						if hum and hrp and hum.Health > 0 and not Players:GetPlayerFromCharacter(desc) then
							table.insert(list, desc)
						end
					end
				end
			end
			cachedNpcs = list
		end
	end)

	local ScreenGui = Instance.new("ScreenGui")
	ScreenGui.Name = "RobRushAllInOneGui"
	ScreenGui.ResetOnSpawn = false
	ScreenGui.IgnoreGuiInset = true
	ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

	local FovCircle = Instance.new("Frame")
	FovCircle.Name = "AimFovCircle"
	FovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
	FovCircle.Position = UDim2.new(0.5, 0, 0.5, 0)
	FovCircle.Size = UDim2.new(0, fovRadius * 2, 0, fovRadius * 2)
	FovCircle.BackgroundTransparency = 1
	FovCircle.Visible = false
	FovCircle.Parent = ScreenGui

	local FovCorner = Instance.new("UICorner")
	FovCorner.CornerRadius = UDim.new(1, 0)
	FovCorner.Parent = FovCircle

	local FovStroke = Instance.new("UIStroke")
	FovStroke.Color = Color3.fromRGB(0, 220, 255)
	FovStroke.Thickness = 1.5
	FovStroke.Transparency = 0.25
	FovStroke.Parent = FovCircle

	local function updateFovVisual()
		FovCircle.Size = UDim2.new(0, fovRadius * 2, 0, fovRadius * 2)
		FovCircle.Visible = state.aimbot and state.showFov
	end

	local TriggerBtn = Instance.new("TextButton")
	TriggerBtn.Name = "AimTriggerBtn"
	TriggerBtn.Size = UDim2.new(0, 84, 0, 84)
	TriggerBtn.Position = UDim2.new(0.78, 0, 0.55, 0)
	TriggerBtn.BackgroundColor3 = Color3.fromRGB(35, 35, 46)
	TriggerBtn.BackgroundTransparency = 0.2
	TriggerBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	TriggerBtn.Text = "AIM\nHOLD"
	TriggerBtn.Font = Enum.Font.GothamBold
	TriggerBtn.TextSize = 13
	TriggerBtn.Active = true
	TriggerBtn.Draggable = true
	TriggerBtn.Visible = false
	TriggerBtn.Parent = ScreenGui

	local TriggerCorner = Instance.new("UICorner")
	TriggerCorner.CornerRadius = UDim.new(1, 0)
	TriggerCorner.Parent = TriggerBtn

	TriggerBtn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			state.manualTriggerHeld = true
			TriggerBtn.BackgroundColor3 = Color3.fromRGB(46, 139, 87)
		end
	end)

	TriggerBtn.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			state.manualTriggerHeld = false
			TriggerBtn.BackgroundColor3 = Color3.fromRGB(35, 35, 46)
		end
	end)

	local Main = Instance.new("Frame")
	Main.Size = UDim2.new(0, 252, 0, 430)
	Main.Position = UDim2.new(0.03, 0, 0.12, 0)
	Main.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
	Main.BorderSizePixel = 0
	Main.Active = true
	Main.Draggable = true
	Main.Parent = ScreenGui

	local Header = Instance.new("Frame")
	Header.Size = UDim2.new(1, 0, 0, 34)
	Header.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
	Header.BorderSizePixel = 0
	Header.Parent = Main

	local Title = Instance.new("TextLabel")
	Title.Size = UDim2.new(1, -40, 1, 0)
	Title.Position = UDim2.new(0, 10, 0, 0)
	Title.BackgroundTransparency = 1
	Title.TextColor3 = Color3.fromRGB(255, 255, 255)
	Title.TextXAlignment = Enum.TextXAlignment.Left
	Title.Text = "ROB RUSH | Aim Trigger"
	Title.Font = Enum.Font.GothamBold
	Title.TextSize = 13
	Title.Parent = Header

	local MinBtn = Instance.new("TextButton")
	MinBtn.Size = UDim2.new(0, 28, 0, 24)
	MinBtn.Position = UDim2.new(1, -34, 0.5, -12)
	MinBtn.BackgroundColor3 = Color3.fromRGB(52, 52, 64)
	MinBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	MinBtn.Text = "-"
	MinBtn.Font = Enum.Font.GothamBold
	MinBtn.TextSize = 15
	MinBtn.Parent = Header

	local Body = Instance.new("ScrollingFrame")
	Body.Size = UDim2.new(1, 0, 1, -34)
	Body.Position = UDim2.new(0, 0, 0, 34)
	Body.BackgroundTransparency = 1
	Body.BorderSizePixel = 0
	Body.ScrollBarThickness = 4
	Body.CanvasSize = UDim2.new(0, 0, 0, 620)
	Body.Parent = Main

	local Layout = Instance.new("UIListLayout")
	Layout.Padding = UDim.new(0, 6)
	Layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	Layout.Parent = Body

	local Padding = Instance.new("UIPadding")
	Padding.PaddingTop = UDim.new(0, 8)
	Padding.PaddingBottom = UDim.new(0, 8)
	Padding.Parent = Body

	MinBtn.MouseButton1Click:Connect(function()
		state.minimized = not state.minimized
		Body.Visible = not state.minimized
		MinBtn.Text = state.minimized and "+" or "-"
		Main.Size = state.minimized and UDim2.new(0, 252, 0, 34) or UDim2.new(0, 252, 0, 430)
	end)

	local function addSection(labelText)
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -20, 0, 18)
		lbl.BackgroundTransparency = 1
		lbl.TextColor3 = Color3.fromRGB(150, 160, 185)
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Text = string.upper(labelText)
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 10
		lbl.Parent = Body
	end

	local function addToggle(baseText, initial, callback)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, -20, 0, 32)
		btn.BackgroundColor3 = initial and Color3.fromRGB(46, 139, 87) or Color3.fromRGB(38, 38, 48)
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		btn.Text = baseText .. ": " .. (initial and "ON" or "OFF")
		btn.Font = Enum.Font.GothamSemibold
		btn.TextSize = 12
		btn.Parent = Body

		local current = initial
		btn.MouseButton1Click:Connect(function()
			current = not current
			btn.BackgroundColor3 = current and Color3.fromRGB(46, 139, 87) or Color3.fromRGB(38, 38, 48)
			btn.Text = baseText .. ": " .. (current and "ON" or "OFF")
			callback(current, btn)
		end)
		return btn
	end

	-- AIMBOT
	addSection("Aimbot & Trigger")

	addToggle("Aimbot", false, function(v)
		state.aimbot = v
		TriggerBtn.Visible = v
		updateFovVisual()
	end)

	addToggle("On Fire / Touch", true, function(v)
		state.aimOnFire = v
	end)

	addToggle("On Aim / Scope (FOV)", true, function(v)
		state.aimOnAds = v
	end)

	addToggle("Show FOV Circle", true, function(v)
		state.showFov = v
		updateFovVisual()
	end)

	local FovRow = Instance.new("Frame")
	FovRow.Size = UDim2.new(1, -20, 0, 32)
	FovRow.BackgroundTransparency = 1
	FovRow.Parent = Body

	local FovMinus = Instance.new("TextButton")
	FovMinus.Size = UDim2.new(0.25, -2, 1, 0)
	FovMinus.BackgroundColor3 = Color3.fromRGB(45, 45, 58)
	FovMinus.TextColor3 = Color3.fromRGB(255, 255, 255)
	FovMinus.Text = "-20"
	FovMinus.Font = Enum.Font.GothamBold
	FovMinus.TextSize = 12
	FovMinus.Parent = FovRow

	local FovLabel = Instance.new("TextLabel")
	FovLabel.Size = UDim2.new(0.5, 0, 1, 0)
	FovLabel.Position = UDim2.new(0.25, 0, 0, 0)
	FovLabel.BackgroundColor3 = Color3.fromRGB(28, 28, 36)
	FovLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	FovLabel.Text = "FOV: " .. fovRadius
	FovLabel.Font = Enum.Font.GothamSemibold
	FovLabel.TextSize = 12
	FovLabel.Parent = FovRow

	local FovPlus = Instance.new("TextButton")
	FovPlus.Size = UDim2.new(0.25, -2, 1, 0)
	FovPlus.Position = UDim2.new(0.75, 2, 0, 0)
	FovPlus.BackgroundColor3 = Color3.fromRGB(45, 45, 58)
	FovPlus.TextColor3 = Color3.fromRGB(255, 255, 255)
	FovPlus.Text = "+20"
	FovPlus.Font = Enum.Font.GothamBold
	FovPlus.TextSize = 12
	FovPlus.Parent = FovRow

	FovMinus.MouseButton1Click:Connect(function()
		fovRadius = math.max(30, fovRadius - 20)
		FovLabel.Text = "FOV: " .. fovRadius
		updateFovVisual()
	end)

	FovPlus.MouseButton1Click:Connect(function()
		fovRadius = math.min(360, fovRadius + 20)
		FovLabel.Text = "FOV: " .. fovRadius
		updateFovVisual()
	end)

	addToggle("Team Check", true, function(v)
		state.teamCheck = v
	end)

	addToggle("Ignore Walls", false, function(v)
		state.ignoreWalls = v
	end)

	addToggle("Target NPCs", false, function(v)
		state.targetNpc = v
	end)

	-- ESP
	addSection("ESP")

	local function clearEsp(model, tag)
		if not model then return end
		local hl = model:FindFirstChild(tag)
		if hl then hl:Destroy() end
		local bb = model:FindFirstChild(tag .. "_Name")
		if bb then bb:Destroy() end
	end

	local function applyEsp(model, enabled, fillColor, outlineColor, displayName, tag)
		clearEsp(model, tag)
		if not enabled or not model then return end

		local hl = Instance.new("Highlight")
		hl.Name = tag
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.FillColor = fillColor
		hl.OutlineColor = outlineColor
		hl.FillTransparency = 0.65
		hl.OutlineTransparency = 0
		hl.Adornee = model
		hl.Parent = model

		local head = model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart")
		if head then
			local bb = Instance.new("BillboardGui")
			bb.Name = tag .. "_Name"
			bb.Size = UDim2.new(0, 140, 0, 24)
			bb.StudsOffset = Vector3.new(0, 2.5, 0)
			bb.AlwaysOnTop = true
			bb.Adornee = head
			bb.Parent = model

			local txt = Instance.new("TextLabel")
			txt.Size = UDim2.new(1, 0, 1, 0)
			txt.BackgroundTransparency = 1
			txt.Text = displayName
			txt.TextColor3 = outlineColor
			txt.TextStrokeTransparency = 0.2
			txt.Font = Enum.Font.GothamBold
			txt.TextSize = 11
			txt.Parent = bb
		end
	end

	local function refreshPlayerEsp()
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer and plr.Character then
				local ally = isSameTeam(plr)
				local fill = ally and Color3.fromRGB(40, 200, 120) or Color3.fromRGB(255, 45, 45)
				local outline = ally and Color3.fromRGB(120, 255, 170) or Color3.fromRGB(255, 220, 0)
				applyEsp(plr.Character, state.playerEsp, fill, outline, plr.Name, "DeltaPlayerESP")
			end
		end
	end

	local function refreshNpcEsp()
		for _, npc in ipairs(cachedNpcs) do
			if npc and npc.Parent then
				applyEsp(npc, state.npcEsp, Color3.fromRGB(255, 130, 0), Color3.fromRGB(255, 255, 255), npc.Name, "DeltaNpcESP")
			end
		end
	end

	addToggle("Player ESP (Bright)", false, function(v)
		state.playerEsp = v
		refreshPlayerEsp()
	end)

	addToggle("NPC / Guard ESP", false, function(v)
		state.npcEsp = v
		refreshNpcEsp()
	end)

	-- MOVEMENT
	addSection("Movement")

	addToggle("Noclip (Client)", false, function(v)
		state.noclip = v
	end)

	addToggle("Instant Prompt", false, function(v)
		state.instantPrompt = v
	end)

	local speedBtn
	speedBtn = addToggle("Speed (" .. boostedSpeed .. ")", false, function(v)
		state.speed = v
		local hum = getHumanoid(LocalPlayer.Character)
		applySpeed(hum, v and boostedSpeed or normalSpeed)
	end)

	local SpeedRow = Instance.new("Frame")
	SpeedRow.Size = UDim2.new(1, -20, 0, 32)
	SpeedRow.BackgroundTransparency = 1
	SpeedRow.Parent = Body

	local SpeedMinus = Instance.new("TextButton")
	SpeedMinus.Size = UDim2.new(0.25, -2, 1, 0)
	SpeedMinus.BackgroundColor3 = Color3.fromRGB(45, 45, 58)
	SpeedMinus.TextColor3 = Color3.fromRGB(255, 255, 255)
	SpeedMinus.Text = "-4"
	SpeedMinus.Font = Enum.Font.GothamBold
	SpeedMinus.TextSize = 12
	SpeedMinus.Parent = SpeedRow

	local SpeedValLabel = Instance.new("TextLabel")
	SpeedValLabel.Size = UDim2.new(0.5, 0, 1, 0)
	SpeedValLabel.Position = UDim2.new(0.25, 0, 0, 0)
	SpeedValLabel.BackgroundColor3 = Color3.fromRGB(28, 28, 36)
	SpeedValLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	SpeedValLabel.Text = "WalkSpeed: " .. boostedSpeed
	SpeedValLabel.Font = Enum.Font.GothamSemibold
	SpeedValLabel.TextSize = 11
	SpeedValLabel.Parent = SpeedRow

	local SpeedPlus = Instance.new("TextButton")
	SpeedPlus.Size = UDim2.new(0.25, -2, 1, 0)
	SpeedPlus.Position = UDim2.new(0.75, 2, 0, 0)
	SpeedPlus.BackgroundColor3 = Color3.fromRGB(45, 45, 58)
	SpeedPlus.TextColor3 = Color3.fromRGB(255, 255, 255)
	SpeedPlus.Text = "+4"
	SpeedPlus.Font = Enum.Font.GothamBold
	SpeedPlus.TextSize = 12
	SpeedPlus.Parent = SpeedRow

	local function refreshSpeedUi()
		SpeedValLabel.Text = "WalkSpeed: " .. boostedSpeed
		speedBtn.Text = "Speed (" .. boostedSpeed .. "): " .. (state.speed and "ON" or "OFF")
		if state.speed then
			applySpeed(getHumanoid(LocalPlayer.Character), boostedSpeed)
		end
	end

	SpeedMinus.MouseButton1Click:Connect(function()
		boostedSpeed = math.max(16, boostedSpeed - 4)
		refreshSpeedUi()
	end)

	SpeedPlus.MouseButton1Click:Connect(function()
		boostedSpeed = math.min(80, boostedSpeed + 4)
		refreshSpeedUi()
	end)

	ProximityPromptService.PromptShown:Connect(function(prompt)
		if state.instantPrompt then
			pcall(function()
				prompt.HoldDuration = 0
			end)
		end
	end)

	LocalPlayer.CharacterAdded:Connect(function(char)
		local hum = char:WaitForChild("Humanoid", 5)
		if hum and state.speed then
			applySpeed(hum, boostedSpeed)
		end
	end)

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			plr.CharacterAdded:Connect(function()
				task.wait(0.3)
				if state.playerEsp then refreshPlayerEsp() end
			end)
		end
	end

	Players.PlayerAdded:Connect(function(plr)
		plr.CharacterAdded:Connect(function()
			task.wait(0.3)
			if state.playerEsp then refreshPlayerEsp() end
		end)
	end)

	local function shouldAimNow()
		if not state.aimbot then return false end
		if state.manualTriggerHeld then return true end
		if state.aimOnFire and isFiringOrTouching then return true end
		if state.aimOnAds and isAimingDownSights() then return true end
		return false
	end

	local function isTargetVisible(originPos, targetPart, targetModel)
		if state.ignoreWalls then
			return true
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local filter = {}
		if LocalPlayer.Character then table.insert(filter, LocalPlayer.Character) end
		if targetModel then table.insert(filter, targetModel) end
		params.FilterDescendantsInstances = filter

		local result = Workspace:Raycast(originPos, targetPart.Position - originPos, params)
		return result == nil
	end

	local function getClosestTargetInFov()
		if not Camera then return nil end
		local viewport = Camera.ViewportSize
		local center = Vector2.new(viewport.X * 0.5, viewport.Y * 0.5)
		local bestPart = nil
		local bestDist = fovRadius

		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer and not isSameTeam(plr) and plr.Character and isAlive(plr.Character) then
				local targetPart = plr.Character:FindFirstChild("Head") or plr.Character:FindFirstChild("HumanoidRootPart")
				if targetPart then
					local screenPos, onScreen = Camera:WorldToViewportPoint(targetPart.Position)
					if onScreen and screenPos.Z > 0 then
						local dist2D = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
						if dist2D <= bestDist and isTargetVisible(Camera.CFrame.Position, targetPart, plr.Character) then
							bestDist = dist2D
							bestPart = targetPart
						end
					end
				end
			end
		end

		if state.targetNpc then
			for _, npc in ipairs(cachedNpcs) do
				if npc and npc.Parent and isAlive(npc) then
					local targetPart = npc:FindFirstChild("Head") or npc:FindFirstChild("HumanoidRootPart")
					if targetPart then
						local screenPos, onScreen = Camera:WorldToViewportPoint(targetPart.Position)
						if onScreen and screenPos.Z > 0 then
							local dist2D = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
							if dist2D <= bestDist and isTargetVisible(Camera.CFrame.Position, targetPart, npc) then
								bestDist = dist2D
								bestPart = targetPart
							end
						end
					end
				end
			end
		end

		return bestPart
	end

	local cachedCharParts = {}
	local function cacheCharacterParts(char)
		cachedCharParts = {}
		if not char then return end
		for _, p in ipairs(char:GetDescendants()) do
			if p:IsA("BasePart") then
				table.insert(cachedCharParts, p)
			end
		end
	end

	if LocalPlayer.Character then
		cacheCharacterParts(LocalPlayer.Character)
	end
	LocalPlayer.CharacterAdded:Connect(cacheCharacterParts)

	RunService.Stepped:Connect(function()
		if not state.noclip then return end
		for _, part in ipairs(cachedCharParts) do
			if part and part.Parent and part.CanCollide then
				part.CanCollide = false
			end
		end
	end)

	RunService.Heartbeat:Connect(function()
		if not state.speed then return end
		local hum = getHumanoid(LocalPlayer.Character)
		if hum and hum.WalkSpeed ~= boostedSpeed then
			applySpeed(hum, boostedSpeed)
		end
	end)

	RunService.RenderStepped:Connect(function()
		if not shouldAimNow() or not Camera then
			FovStroke.Color = Color3.fromRGB(0, 220, 255)
			return
		end

		local target = getClosestTargetInFov()
		if target then
			FovStroke.Color = Color3.fromRGB(80, 255, 130)
			local current = Camera.CFrame
			local desired = CFrame.lookAt(current.Position, target.Position)
			Camera.CFrame = current:Lerp(desired, smoothness)
		else
			FovStroke.Color = Color3.fromRGB(0, 220, 255)
		end
	end)
end

-- Окно ключа (ключ: rob)
local KeyGui = Instance.new("ScreenGui")
KeyGui.Name = "RobRushKeyGui"
KeyGui.ResetOnSpawn = false
KeyGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local KeyFrame = Instance.new("Frame")
KeyFrame.Size = UDim2.new(0, 250, 0, 155)
KeyFrame.Parent = KeyGui

local KeyTitle = Instance.new("TextLabel")
KeyTitle.Size = UDim2.new(1, 0, 0, 34)
KeyTitle.BackgroundColor3 = Color3.fromRGB(32, 32, 42)
KeyTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
KeyTitle.Text = "ROB RUSH | Key System"
KeyTitle.Font = Enum.Font.GothamBold
KeyTitle.TextSize = 13
KeyTitle.Parent = KeyFrame

local StatusLabel = Instance.new("TextLabel")
StatusLabel.Size = UDim2.new(1, -20, 0, 22)
StatusLabel.Position = UDim2.new(0, 10, 0, 40)
StatusLabel.BackgroundTransparency = 1
StatusLabel.TextColor3 = Color3.fromRGB(180, 185, 200)
StatusLabel.Text = "Введите ключ доступа"
StatusLabel.Font = Enum.Font.Gotham
StatusLabel.TextSize = 12
StatusLabel.Parent = KeyFrame

local KeyBox = Instance.new("TextBox")
KeyBox.Size = UDim2.new(1, -20, 0, 34)
KeyBox.Position = UDim2.new(0, 10, 0, 66)
KeyBox.BackgroundColor3 = Color3.fromRGB(36, 36, 46)
KeyBox.TextColor3 = Color3.fromRGB(255, 255, 255)
KeyBox.PlaceholderText = "Ключ..."
KeyBox.PlaceholderColor3 = Color3.fromRGB(125, 130, 145)
KeyBox.Text = ""
KeyBox.ClearTextOnFocus = false
KeyBox.Font = Enum.Font.GothamSemibold
KeyBox.TextSize = 13
KeyBox.Parent = KeyFrame

local SubmitBtn = Instance.new("TextButton")
SubmitBtn.Size = UDim2.new(1, -20, 0, 34)
SubmitBtn.Position = UDim2.new(0, 10, 0, 108)
SubmitBtn.BackgroundColor3 = Color3.fromRGB(65, 105, 225)
SubmitBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
SubmitBtn.Text = "Проверить ключ"
SubmitBtn.Font = Enum.Font.GothamBold
SubmitBtn.TextSize = 12
SubmitBtn.Parent = KeyFrame

SubmitBtn.MouseButton1Click:Connect(function()
	local entered = string.lower((KeyBox.Text:gsub("^%s+", ""):gsub("%s+$", "")))
	if entered == REQUIRED_KEY then
		StatusLabel.TextColor3 = Color3.fromRGB(80, 220, 120)
		StatusLabel.Text = "Ключ принят!"
		task.wait(0.2)
		KeyGui:Destroy()
		startHub()
	else
		StatusLabel.TextColor3 = Color3.fromRGB(255, 90, 90)
		StatusLabel.Text = "Неверный ключ"
	end
end)
