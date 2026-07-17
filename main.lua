local library = loadstring(game:HttpGet("https://raw.githubusercontent.com/Turtle-Brand/Turtle-Lib/main/source.lua"))()

local run = game:GetService("RunService")
local uis = game:GetService("UserInputService")
local ts = game:GetService("TweenService")
local Ores = require(game:GetService("ReplicatedStorage").Modules.Ores)

local oresFolder = workspace:WaitForChild("Mine")

local player = game.Players.LocalPlayer
local camera = workspace.CurrentCamera
local character = player.Character or player.CharacterAdded:Wait()
local rootPart = character:WaitForChild("HumanoidRootPart")
local humanoid = character:WaitForChild("Humanoid")

-- Make sure character updates on respawn
player.CharacterAdded:Connect(function(char)
	character = char
	rootPart = char:WaitForChild("HumanoidRootPart")
	humanoid = char:WaitForChild("Humanoid")
end)

local RARITY_TO_GET = 10000
local RARITY_COMPARISON = ">="
local TARGET_ANGLE = CFrame.Angles(math.rad(5), math.rad(0), 0)

local stopped = true
local conn1
local walkConnection

local function moveToClosestCenter()
	local currentPos = rootPart.Position
	local targetX = math.round(currentPos.X / 6) * 6
	local targetZ = math.round(currentPos.Z / 6) * 6
	humanoid:MoveTo(Vector3.new(targetX, currentPos.Y, targetZ))
end

local function resetCamera()
	local targetAngle = TARGET_ANGLE
	local connection

	connection = run.RenderStepped:Connect(function()
		local currentAngle = camera.CFrame - camera.CFrame.Position
		camera.CFrame = CFrame.new(camera.CFrame.Position) * currentAngle:Lerp(targetAngle, 0.25)

		-- Disconnect once we are close enough to the target angle
		if (currentAngle.LookVector - targetAngle.LookVector).Magnitude < 0.01 then
			connection:Disconnect()
		end
	end)
end

local function getRarityFromOreName(name)
	local ore = Ores[name]
	if ore then
		return ore.spawnInfo.rarityRepresentation
	else
		warn("ore not found")
	end
end

local function checkIfOreIsApproved(rarity)
	if not rarity then return false end
	if RARITY_COMPARISON == "==" then
		return rarity == RARITY_TO_GET
	elseif RARITY_COMPARISON == "<=" then
		return rarity <= RARITY_TO_GET
	else
		return rarity >= RARITY_TO_GET
	end
end

local function mineBlock(block)
	-- Stop walking while mining
	if walkConnection then
		walkConnection:Disconnect()
		walkConnection = nil
	end

	if humanoid and rootPart then
		humanoid:MoveTo(rootPart.Position + Vector3.new(0, 0, -8)) -- Force stop current movement instantly
	end

	local t = tick()
	local distance = (block.Position - rootPart.Position).Magnitude

	-- Check 'not stopped' so it breaks out instantly if you toggle off mid-mine
	
	local targetGoal = CFrame.lookAt(camera.CFrame.Position, block.Position + Vector3.new(math.random(-1000, 1000)/1000, math.random(-1000, 1000)/1000, math.random(-1000, 1000)/1000))
	while not stopped and block and block.Parent and (tick() - t <= distance / 6 * 0.18) do
		task.wait()
		camera.CFrame = camera.CFrame:Lerp(targetGoal, 0.1)
	end

	return true
end

-- This handles the actual walking loops safely
local function resumeWalking()
	if stopped then return end

	if walkConnection then walkConnection:Disconnect() end
	
	moveToClosestCenter()
	resetCamera()

	walkConnection = run.Heartbeat:Connect(function()
		if not stopped and humanoid and humanoid.Parent and rootPart then
			humanoid:MoveTo(rootPart.Position + Vector3.new(0, 0, -50))
			if math.random(1, 10000) == 1 then
				humanoid:MoveTo(rootPart.Position)
			end
		end
	end)
end

local function startAutoMining()
	player.CameraMaxZoomDistance = 128

	moveToClosestCenter()
	resetCamera()

	-- DISCONNECT OLD LISTENER BEFORE MAKING A NEW ONE (Crucial fix for stacking)
	if conn1 then conn1:Disconnect() end

	conn1 = oresFolder.ChildAdded:Connect(function(c)
		if stopped then return end

		local approved = checkIfOreIsApproved(getRarityFromOreName(c.Name))
		if approved then
			mineBlock(c)
			-- Resume walking if we didn't toggle off during mining
			if not stopped then 
				resumeWalking()
			end
		end
	end)

	resumeWalking()
end

local function stopLoop()
	stopped = true

	-- Clean up ALL connections completely
	if conn1 then 
		conn1:Disconnect() 
		conn1 = nil
	end
	if walkConnection then 
		walkConnection:Disconnect() 
		walkConnection = nil
	end

	player.CameraMaxZoomDistance = 128

	if humanoid and rootPart then
		humanoid:MoveTo(rootPart.Position) -- Halt player physically
	end
	print("AutoMine successfully deactivated.")
end

local function startLoop()
	stopped = false
	startAutoMining()
end

-- Keybind toggle support
uis.InputBegan:Connect(function(i, gp)
	if gp then return end
	if i.KeyCode == Enum.KeyCode.R then
		stopLoop()
	end
end)

-- UI Setup
local window = library:Window("YameteKudasaiWare")

window:Toggle("Toggle AutoMine", false, function(bool)
	if bool then
		startLoop()
	else
		stopLoop()
	end
end)

window:Box("Ore Rarity", function(text, focuslost)
	if focuslost then
		if tonumber(text) then
			RARITY_TO_GET = tonumber(text)
		end
	end
end)

local dropdown = window:Dropdown("comparison (>=)", {"<=", "==", ">="}, function(name)
	RARITY_COMPARISON = name
end)

local dropdown = window:Dropdown("mining method (str upper)", {"straight upper", "straight lower", "diagonal upper", "diagonal lower"}, function(name)
	if name == "straight lower" then
		TARGET_ANGLE = CFrame.Angles(math.rad(-5), math.rad(0), 0)
	elseif name == "diagonal upper" then
		TARGET_ANGLE = CFrame.Angles(math.rad(5), math.rad(45), 0)
	elseif name == "diagonal lower" then
		TARGET_ANGLE = CFrame.Angles(math.rad(-5), math.rad(45), 0)
	else
		TARGET_ANGLE = CFrame.Angles(math.rad(5), math.rad(0), 0)
	end
end)

window:Button("Destroy UI", function()
	stopLoop()
	library:Destroy()
end)

-- Name of slider, minimum value, maximum value, default value, callback

window:Slider("set FOV",30,120,70, function(value)
	camera.FieldOfView = value
end)

window:Slider("set FPS cap",5,240,60, function(value)
	setfpscap(value)
end)

window:Label("Toggle in a cave", Color3.fromRGB(127, 143, 166))
window:Label("By lilopsec >3<", true)
