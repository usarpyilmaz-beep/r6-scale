-- R6 Boyut GUI (Tek Parça - Animasyonsuz)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local MIN_SCALE, MAX_SCALE = 0.35, 3.00
local currentScale = 1.0

local env = (type(getgenv) == "function" and pcall(getgenv) and getgenv()) or _G
if env.__R6_SCALE_GUI_CLEANUP then
	pcall(env.__R6_SCALE_GUI_CLEANUP)
end

local baseSizes, baseMeshes, baseJoints, baseWelds = {}, {}, {}, {}
local baseHipHeight = nil
local trackedChar = nil
local connections = {}

local function getGuiParent()
	local ok, res = pcall(function() return gethui and gethui() end)
	if ok and res then return res end
	local testOk = pcall(function()
		local f = Instance.new("Frame")
		f.Parent = CoreGui
		f:Destroy()
	end)
	if testOk then return CoreGui end
	return LocalPlayer:WaitForChild("PlayerGui")
end

local function scaleCFramePos(cf, s)
	return CFrame.fromMatrix(cf.Position * s, cf.XVector, cf.YVector, cf.ZVector)
end

local function captureRig(character)
	table.clear(baseSizes)
	table.clear(baseMeshes)
	table.clear(baseJoints)
	table.clear(baseWelds)
	baseHipHeight = nil

	local hum = character:FindFirstChildOfClass("Humanoid")
	if hum then baseHipHeight = hum.HipHeight end

	for _, obj in ipairs(character:GetDescendants()) do
		if obj:IsA("BasePart") then
			baseSizes[obj] = obj.Size
		elseif obj:IsA("SpecialMesh") then
			baseMeshes[obj] = obj.Scale
		elseif obj:IsA("Motor6D") then
			baseJoints[obj] = { C0 = obj.C0, C1 = obj.C1 }
		elseif obj:IsA("Weld") and obj.Part0 and obj.Part1 then
			if obj.Part0:IsDescendantOf(character) and obj.Part1:IsDescendantOf(character) then
				baseWelds[obj] = { C0 = obj.C0, C1 = obj.C1 }
			end
		end
	end
end

local function applyScale(character, scale)
	for part, origSize in pairs(baseSizes) do
		if part and part.Parent then
			pcall(function() part.Size = origSize * scale end)
		end
	end
	for mesh, origScale in pairs(baseMeshes) do
		if mesh and mesh.Parent then
			pcall(function() mesh.Scale = origScale * scale end)
		end
	end
	for joint, d in pairs(baseJoints) do
		if joint and joint.Parent then
			pcall(function()
				joint.C0 = scaleCFramePos(d.C0, scale)
				joint.C1 = scaleCFramePos(d.C1, scale)
			end)
		end
	end
	for weld, d in pairs(baseWelds) do
		if weld and weld.Parent then
			pcall(function()
				weld.C0 = scaleCFramePos(d.C0, scale)
				weld.C1 = scaleCFramePos(d.C1, scale)
			end)
		end
	end
	local hum = character:FindFirstChildOfClass("Humanoid")
	if hum and baseHipHeight and baseHipHeight > 0.05 then
		pcall(function() hum.HipHeight = baseHipHeight * scale end)
	end
end

local function setScale(val)
	currentScale = math.clamp(math.floor(val * 100 + 0.5) / 100, MIN_SCALE, MAX_SCALE)
	local char = LocalPlayer.Character
	if not char then return end
	if char ~= trackedChar or next(baseSizes) == nil then
		trackedChar = char
		captureRig(char)
	end
	applyScale(char, currentScale)
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "R6ScaleGui"
screenGui.ResetOnSpawn = false
pcall(function() screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling end)
screenGui.Parent = getGuiParent()

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(256, 154)
frame.Position = UDim2.fromScale(0.03, 0.34)
frame.BackgroundColor3 = Color3.fromRGB(24, 26, 32)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = screenGui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -16, 0, 26)
title.Position = UDim2.fromOffset(8, 6)
title.BackgroundTransparency = 1
title.Text = "R6 Boyut: 1.00x"
title.TextColor3 = Color3.fromRGB(240, 244, 248)
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = frame

local trackBg = Instance.new("Frame")
trackBg.Size = UDim2.new(1, -24, 0, 12)
trackBg.Position = UDim2.fromOffset(12, 44)
trackBg.BackgroundColor3 = Color3.fromRGB(52, 57, 70)
trackBg.BorderSizePixel = 0
trackBg.Parent = frame
Instance.new("UICorner", trackBg).CornerRadius = UDim.new(1, 0)

local fill = Instance.new("Frame")
fill.Size = UDim2.fromScale(0.25, 1)
fill.BackgroundColor3 = Color3.fromRGB(88, 166, 255)
fill.BorderSizePixel = 0
fill.Parent = trackBg
Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

local function makeBtn(text, xPos, yPos, w)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromOffset(w, 32)
	btn.Position = UDim2.fromOffset(xPos, yPos)
	btn.BackgroundColor3 = Color3.fromRGB(39, 43, 54)
	btn.TextColor3 = Color3.fromRGB(240, 244, 248)
	btn.Font = Enum.Font.GothamMedium
	btn.TextSize = 13
	btn.Text = text
	btn.BorderSizePixel = 0
	btn.Parent = frame
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
	return btn
end

local shrinkBtn = makeBtn("-0.25", 12, 72, 73)
local resetBtn  = makeBtn("1.00x", 91, 72, 74)
local growBtn   = makeBtn("+0.25", 171, 72, 73)
local offBtn    = makeBtn("Kapat ve Sıfırla", 12, 112, 232)

local function syncGui()
	local alpha = (currentScale - MIN_SCALE) / (MAX_SCALE - MIN_SCALE)
	fill.Size = UDim2.fromScale(math.clamp(alpha, 0, 1), 1)
	title.Text = string.format("R6 Boyut: %.2fx", currentScale)
end

local dragging = false
local function updateFromInput(input)
	local relX = (input.Position.X - trackBg.AbsolutePosition.X) / math.max(1, trackBg.AbsoluteSize.X)
	setScale(MIN_SCALE + math.clamp(relX, 0, 1) * (MAX_SCALE - MIN_SCALE))
	syncGui()
end

table.insert(connections, trackBg.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		updateFromInput(input)
	end
end))
table.insert(connections, UserInputService.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		updateFromInput(input)
	end
end))
table.insert(connections, UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = false
	end
end))

table.insert(connections, shrinkBtn.MouseButton1Click:Connect(function() setScale(currentScale - 0.25); syncGui() end))
table.insert(connections, resetBtn.MouseButton1Click:Connect(function() setScale(1.00); syncGui() end))
table.insert(connections, growBtn.MouseButton1Click:Connect(function() setScale(currentScale + 0.25); syncGui() end))

local cleanup
cleanup = function()
	currentScale = 1.0
	for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
	table.clear(connections)
	if LocalPlayer.Character then applyScale(LocalPlayer.Character, 1.0) end
	pcall(function() screenGui:Destroy() end)
end

table.insert(connections, offBtn.MouseButton1Click:Connect(cleanup))
env.__R6_SCALE_GUI_CLEANUP = cleanup

table.insert(connections, RunService.Heartbeat:Connect(function()
	if currentScale == 1.0 then return end
	local char = LocalPlayer.Character
	if not char then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end

	if char ~= trackedChar then
		trackedChar = char
		task.wait(0.15)
		if LocalPlayer.Character == char then
			captureRig(char)
			applyScale(char, currentScale)
		end
	else
		applyScale(char, currentScale)
	end
end))

syncGui()
