local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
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
		ignoreWalls = true,
		targetNpc = true,
		minimized = false
	}

	local normalSpeed = 16
	local boostedSpeed = 28
	local fovRadius = 175
	local smoothness = 0.24

	local function getRoot(char)
		return char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChildWhichIsA("BasePart"))
	end

	local function getHumanoid(char)
		return char and char:FindFirstChildOfClass("Humanoid")
	end

	local function isAlive(model)
		local hum = getHumanoid(model)
		return hum and hum.Health > 0
	end

	local ScreenGui = Instance.new("ScreenGui")
	ScreenGui.Name = "RobRushAllInOneGui"
	ScreenGui.ResetOnSpawn = false
	ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

	local Main = Instance.new("Frame")
	Main.Size = UDim2.new(0, 248, 0, 396)
	Main.Position = UDim2.new(0.04, 0, 0.14, 0)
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
	Title.Text = "ROB RUSH | Delta Hub"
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
	Body.CanvasSize = UDim2.new(0, 0, 0, 410)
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
		Main.Size = state.minimized and UDim2.new(0, 248, 0, 34) or UDim2.new(0, 248, 0, 396)
	end)

	local function addSection(labelText)
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -20, 0, 20)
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
		btn.Size = UDim2.new(1, -20, 0, 33)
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
			callback(current)
		end)
	end

	addSection("Movement & Heist")

	addToggle("Noclip", false, function(v)
		state.noclip = v
	end)

	addToggle("Instant Prompt", false, function(v)
		state.instantPrompt = v
	end)

	addToggle("Speed (" .. boostedSpeed .. ")", false, function(v)
		state.speed = v
		local hum = getHumanoid(LocalPlayer.Character)
		if hum then
			pcall(function()
				hum.WalkSpeed = v and boostedSpeed or normalSpeed
			end)
		end
	end)

	addSection("ESP")

	local function applyHighlight(model, enabled, color, tag)
		local old = model:FindFirstChild(tag)
		if old then old:Destroy() end
		if not enabled then return end

		local hl = Instance.new("Highlight")
		hl.Name = tag
		hl.FillColor = color
		hl.OutlineColor = Color3.fromRGB(255, 255, 255)
		hl.FillTransparency = 0.5
		hl.OutlineTransparency = 0
		hl.Adornee = model
		hl.Parent = model
	end

	local function refreshPlayerEsp()
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer and plr.Character then
				applyHighlight(plr.Character, state.playerEsp, Color3.fromRGB(255, 75, 75), "DeltaPlayerESP")
			end
		end
	end

	local function refreshNpcEsp()
		for _, desc in ipairs(Workspace:GetDescendants()) do
			if desc:IsA("Model") and desc ~= LocalPlayer.Character and desc:FindFirstChildOfClass("Humanoid") then
				if not Players:GetPlayerFromCharacter(desc) then
					applyHighlight(desc, state.npcEsp, Color3.fromRGB(255, 175, 0), "DeltaNpcESP")
				end
			end
		end
	end

	addToggle("Player ESP", false, function(v)
		state.playerEsp = v
		refreshPlayerEsp()
	end)

	addToggle("NPC / Guard ESP", false, function(v)
		state.npcEsp = v
		refreshNpcEsp()
	end)

	addSection("Aim")

	addToggle("Soft Aimbot", false, function(v)
		state.aimbot = v
	end)

	addToggle("Ignore Walls", true, function(v)
		state.ignoreWalls = v
	end)

	addToggle("Target NPCs", true, function(v)
		state.targetNpc = v
	end)

	addSection("Tools")

	local ScanBtn = Instance.new("TextButton")
	ScanBtn.Size = UDim2.new(1, -20, 0, 32)
	ScanBtn.BackgroundColor3 = Color3.fromRGB(65, 105, 225)
	ScanBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	ScanBtn.Text = "Scan Nearby Prompts"
	ScanBtn.Font = Enum.Font.GothamSemibold
	ScanBtn.TextSize = 12
	ScanBtn.Parent = Body

	ScanBtn.MouseButton1Click:Connect(function()
		local root = getRoot(LocalPlayer.Character)
		if not root then return end
		print("=== ROB RUSH NEARBY PROMPTS ===")
		for _, obj in ipairs(Workspace:GetDescendants()) do
			if obj:IsA("ProximityPrompt") then
				local part = obj.Parent and (obj.Parent:IsA("BasePart") and obj.Parent or obj.Parent:FindFirstChildWhichIsA("BasePart", true))
				if part then
					local dist = (part.Position - root.Position).Magnitude
					if dist <= 65 then
						print(string.format("[%.1fm] %s | Parent: %s", dist, obj.ActionText, obj.Parent.Name))
					end
				end
			end
		end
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
			pcall(function()
				hum.WalkSpeed = boostedSpeed
			end)
		end
	end)

	Players.PlayerAdded:Connect(function(plr)
		plr.CharacterAdded:Connect(function(char)
			task.wait(0.2)
			if state.playerEsp and plr ~= LocalPlayer then
				applyHighlight(char, true, Color3.fromRGB(255, 75, 75), "DeltaPlayerESP")
			end
		end)
	end)

	local function getAimPart(model)
		if not model then return nil end
		return model:FindFirstChild("Head")
			or model:FindFirstChild("HumanoidRootPart")
			or model:FindFirstChildWhichIsA("BasePart")
	end

	local function canSeeTarget(originPos, targetPart, targetModel)
		if state.ignoreWalls then
			return true
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local filter = {}
		if LocalPlayer.Character then table.insert(filter, LocalPlayer.Character) end
		if targetModel then table.insert(filter, targetModel) end
		params.FilterDescendantsInstances = filter

		local hit = Workspace:Raycast(originPos, targetPart.Position - originPos, params)
		return hit == nil
	end

	local function findBestTarget()
		if not Camera then return nil end
		local center = Vector2.new(Camera.ViewportSize.X * 0.5, Camera.ViewportSize.Y * 0.5)
		local bestPart = nil
		local bestDist = fovRadius

		local candidates = {}
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer and plr.Character and isAlive(plr.Character) then
				table.insert(candidates, plr.Character)
			end
		end

		if state.targetNpc then
			for _, desc in ipairs(Workspace:GetDescendants()) do
				if desc:IsA("Model") and desc ~= LocalPlayer.Character and isAlive(desc) then
					if not Players:GetPlayerFromCharacter(desc) then
						table.insert(candidates, desc)
					end
				end
			end
		end

		for _, model in ipairs(candidates) do
			local part = getAimPart(model)
			if part then
				local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
				if onScreen and screenPos.Z > 0 then
					local dist2D = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
					if dist2D <= bestDist and canSeeTarget(Camera.CFrame.Position, part, model) then
						bestDist = dist2D
						bestPart = part
					end
				end
			end
		end

		return bestPart
	end

	RunService.Stepped:Connect(function()
		if not state.noclip then return end
		local char = LocalPlayer.Character
		if not char then return end
		for _, obj in ipairs(char:GetDescendants()) do
			if obj:IsA("BasePart") and obj.CanCollide then
				pcall(function()
					obj.CanCollide = false
				end)
			end
		end
	end)

	RunService.Heartbeat:Connect(function()
		if not state.speed then return end
		local hum = getHumanoid(LocalPlayer.Character)
		if hum and hum.WalkSpeed ~= boostedSpeed then
			pcall(function()
				hum.WalkSpeed = boostedSpeed
			end)
		end
	end)

	RunService.RenderStepped:Connect(function()
		if not state.aimbot or not Camera then return end
		local targetPart = findBestTarget()
		if targetPart then
			local cf = Camera.CFrame
			local goal = CFrame.lookAt(cf.Position, targetPart.Position)
			Camera.CFrame = cf:Lerp(goal, math.clamp(smoothness, 0.05, 1))
		end
	end)
end

-- Окно ввода ключа
local KeyGui = Instance.new("ScreenGui")
KeyGui.Name = "RobRushKeyGui"
KeyGui.ResetOnSpawn = false
KeyGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local KeyFrame = Instance.new("Frame")
KeyFrame.Size = UDim2.new(0, 250, 0, 155)
KeyFrame.Position = UDim2.new(0.5, -125, 0.5, -77)
KeyFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
KeyFrame.BorderSizePixel = 0
KeyFrame.Active = true
KeyFrame.Draggable = true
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
