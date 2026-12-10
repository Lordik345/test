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
	local aimStrength = 0.45
	local baseFov = Camera and Camera.FieldOfView or 70
	local isFiringOrTouching = false
	local cachedNpcs = {}

	local aimPartModes = { "Head", "Body", "Upper" }
	local aimPartIndex = 1
	local lockedTargetPart = nil
	local lockedTargetModel = nil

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

	local function getAimPartForModel(model)
		if not model then return nil end
		local mode = aimPartModes[aimPartIndex] or "Head"

		if mode == "Head" then
			return model:FindFirstChild("Head")
				or model:FindFirstChild("HumanoidRootPart")
				or model:FindFirstChildWhichIsA("BasePart")
		elseif mode == "Body" then
			return model:FindFirstChild("HumanoidRootPart")
				or model:FindFirstChild("UpperTorso")
				or model:FindFirstChild("Torso")
				or model:FindFirstChild("Head")
		else
			return model:FindFirstChild("UpperTorso")
				or model:FindFirstChild("Torso")
				or model:FindFirstChild("Head")
				or model:FindFirstChild("HumanoidRootPart")
		end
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
	Title.Text = "ROB RUSH | Full Hub"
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
	Body.CanvasSize = UDim2.new(0, 0, 0, 660)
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

	addSection("Aimbot & Trigger")

	addToggle("Aimbot", false, function(v)
		state.aimbot = v
		TriggerBtn.Visible = v
		if not v then
			lockedTargetPart = nil
			lockedTargetModel = nil
		end
		updateFovVisual()
	end)

	local AimPartBtn = Instance.new("TextButton")
	AimPartBtn.Size = UDim2.new(1, -20, 0, 32)
	AimPartBtn.BackgroundColor3 = Color3.fromRGB(52, 52, 68)
	AimPartBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	AimPartBtn.Text = "Aim Part: " .. aimPartModes[aimPartIndex]
	AimPartBtn.Font = Enum.Font.GothamSemibold
	AimPartBtn.TextSize = 12
	AimPartBtn.Parent = Body

	AimPartBtn.MouseButton1Click:Connect(function()
		aimPartIndex = (aimPartIndex % #aimPartModes) + 1
		AimPartBtn.Text = "Aim Part: " .. aimPartModes[aimPartIndex]
		if lockedTargetModel then
			lockedTargetPart = getAimPartForModel(lockedTargetModel)
		end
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

	local function isValidLockedTarget(part, model)
		if not part or not part.Parent or not model or not model.Parent then
			return false
		end
		if not isAlive(model) then
			return false
		end
		local plr = Players:GetPlayerFromCharacter(model)
		if plr and isSameTeam(plr) then
			return false
		end
		if not isTargetVisible(Camera.CFrame.Position, part, model) then
			return false
		end
		local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
		if not onScreen or screenPos.Z <= 0 then
			return false
		end
		local center = Vector2.new(Camera.ViewportSize.X * 0.5, Camera.ViewportSize.Y * 0.5)
		local dist2D = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
		return dist2D <= (fovRadius + 25)
	end

	local function findNewTargetInFov()
		if not Camera then return nil, nil end
		local viewport = Camera.ViewportSize
		local center = Vector2.new(viewport.X * 0.5, viewport.Y * 0.5)
		local bestPart, bestModel = nil, nil
		local bestDist = fovRadius

		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer and not isSameTeam(plr) and plr.Character and isAlive(plr.Character) then
				local part = getAimPartForModel(plr.Character)
				if part then
					local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
					if onScreen and screenPos.Z > 0 then
						local dist2D = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
						if dist2D <= bestDist and isTargetVisible(Camera.CFrame.Position, part, plr.Character) then
							bestDist = dist2D
							bestPart = part
							bestModel = plr.Character
						end
					end
				end
			end
		end

		if state.targetNpc then
			for _, npc in ipairs(cachedNpcs) do
				if npc and npc.Parent and isAlive(npc) then
					local part = getAimPartForModel(npc)
					if part then
						local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
						if onScreen and screenPos.Z > 0 then
							local dist2D = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
							if dist2D <= bestDist and isTargetVisible(Camera.CFrame.Position, part, npc) then
								bestDist = dist2D
								bestPart = part
								bestModel = npc
							end
						end
					end
				end
			end
		end

		return bestPart, bestModel
	end

	RunService.RenderStepped:Connect(function()
		if state.noclip and LocalPlayer.Character then
			for _, part in ipairs(LocalPlayer.Character:GetDescendants()) do
				if part:IsA("BasePart") and part.CanCollide then
					part.CanCollide = false
				end
			end
		end

		if state.aimbot and Camera and shouldAimNow() then
			if not isValidLockedTarget(lockedTargetPart, lockedTargetModel) then
				lockedTargetPart, lockedTargetModel = findNewTargetInFov()
			else
				lockedTargetPart = getAimPartForModel(lockedTargetModel) or lockedTargetPart
			end

			if lockedTargetPart and lockedTargetPart.Parent then
				local currentCf = Camera.CFrame
				local targetCf = CFrame.lookAt(currentCf.Position, lockedTargetPart.Position)
				Camera.CFrame = currentCf:Lerp(targetCf, math.clamp(aimStrength, 0.05, 1))
			end
		else
			lockedTargetPart = nil
			lockedTargetModel = nil
		end
	end)
end

local function createKeyGui()
	local pg = LocalPlayer:WaitForChild("PlayerGui")
	local KeyGui = Instance.new("ScreenGui")
	KeyGui.Name = "RobRushKeyGui"
	KeyGui.ResetOnSpawn = false
	KeyGui.Parent = pg

	local Frame = Instance.new("Frame")
	Frame.Size = UDim2.new(0, 260, 0, 145)
	Frame.Position = UDim2.new(0.5, -130, 0.5, -72)
	Frame.BackgroundColor3 = Color3.fromRGB(22, 22, 28)
	Frame.BorderSizePixel = 0
	Frame.Parent = KeyGui

	local Box = Instance.new("TextBox")
	Box.Size = UDim2.new(1, -24, 0, 34)
	Box.Position = UDim2.new(0, 12, 0, 38)
	Box.BackgroundColor3 = Color3.fromRGB(36, 36, 46)
	Box.TextColor3 = Color3.fromRGB(255, 255, 255)
	Box.PlaceholderText = "Enter key..."
	Box.Text = ""
	Box.Font = Enum.Font.Gotham
	Box.TextSize = 13
	Box.Parent = Frame

	local Btn = Instance.new("TextButton")
	Btn.Size = UDim2.new(1, -24, 0, 34)
	Btn.Position = UDim2.new(0, 12, 0, 84)
	Btn.BackgroundColor3 = Color3.fromRGB(46, 139, 87)
	Btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	Btn.Text = "Unlock"
	Btn.Font = Enum.Font.GothamBold
	Btn.TextSize = 13
	Btn.Parent = Frame

	Btn.MouseButton1Click:Connect(function()
		if Box.Text == REQUIRED_KEY then
			KeyGui:Destroy()
			startHub()
		else
			Btn.Text = "Wrong key"
			task.wait(1)
			Btn.Text = "Unlock"
		end
	end)
end

createKeyGui()
