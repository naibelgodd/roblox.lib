-- init
local player = game.Players.LocalPlayer
local mouse = player:GetMouse()

-- services
local input = game:GetService("UserInputService")
local run = game:GetService("RunService")
local tween = game:GetService("TweenService")
local tweeninfo = TweenInfo.new

-- additional
local utility = {}

-- themes
local objects = {}
local themes = {
	Background = Color3.fromRGB(24, 24, 24), 
	Glow = Color3.fromRGB(0, 0, 0), 
	Accent = Color3.fromRGB(10, 10, 10), 
	LightContrast = Color3.fromRGB(20, 20, 20), 
	DarkContrast = Color3.fromRGB(14, 14, 14),  
	TextColor = Color3.fromRGB(255, 255, 255)
}

do
	function utility:Create(instance, properties, children)
		local object = Instance.new(instance)
		
		for i, v in pairs(properties or {}) do
			object[i] = v
			
			if typeof(v) == "Color3" then
				local theme = utility:Find(themes, v)
				
				if theme then
					objects[theme] = objects[theme] or {}
					objects[theme][i] = objects[theme][i] or setmetatable({}, {_mode = "k"})
					
					table.insert(objects[theme][i], object)
				end
			end
		end
		
		for i, module in pairs(children or {}) do
			module.Parent = object
		end

        -- Liquid Glass: round every visible UI surface consistently.
        if object:IsA("Frame") or object:IsA("ImageButton") or object:IsA("ImageLabel")
            or object:IsA("TextButton") or object:IsA("TextBox") then
            local hasSurface = (object.BackgroundTransparency < 1)
                or ((object:IsA("ImageButton") or object:IsA("ImageLabel")) and object.Image ~= "")
            if hasSurface and not object:FindFirstChildOfClass("UICorner") then
                local corner = Instance.new("UICorner")
                corner.CornerRadius = UDim.new(0, object.Name == "Main" and 18 or 9)
                corner.Parent = object
            end
        end

		return object
	end
	
	function utility:Tween(instance, properties, duration, ...)
		tween:Create(instance, tweeninfo(duration, ...), properties):Play()
	end
	
	function utility:Wait()
		run.RenderStepped:Wait()
		return true
	end
	
	function utility:Find(table, value)
		for i, v in  pairs(table) do
			if v == value then
				return i
			end
		end
	end
	
	function utility:Sort(pattern, values)
		local new = {}
		pattern = pattern:lower()
		
		if pattern == "" then
			return values
		end
		
		for i, value in pairs(values) do
			if tostring(value):lower():find(pattern) then
				table.insert(new, value)
			end
		end
		
		return new
	end
	
	function utility:Pop(object, shrink)
		local clone = object:Clone()
		
		clone.AnchorPoint = Vector2.new(0.5, 0.5)
		clone.Size = clone.Size - UDim2.new(0, shrink, 0, shrink)
		clone.Position = UDim2.new(0.5, 0, 0.5, 0)
		
		clone.Parent = object
		clone:ClearAllChildren()
		
		object.ImageTransparency = 1
		utility:Tween(clone, {Size = object.Size}, 0.2)
		
		spawn(function()
			wait(0.2)
		
			object.ImageTransparency = 0
			clone:Destroy()
		end)
		
		return clone
	end
	
	function utility:InitializeKeybind()
		self.keybinds, self.keybindsEnded = {}, {}
		self.ended = self.ended or {}
		local function dispatch(bucket, key)
            local list = bucket[key]
            -- Keep began/ended ordering deterministic; spawning both can race and
            -- make Hold bindings appear to release before the physical input ends.
            if list then
                for _, fn in ipairs(list) do
                    local ok, err = pcall(fn)
                    if not ok then warn("[Venyx] Keybind callback error: " .. tostring(err)) end
                end
            end
        end
		input.InputBegan:Connect(function(obj, processed)
			if processed and obj.UserInputType == Enum.UserInputType.Keyboard then return end
			local key = obj.UserInputType == Enum.UserInputType.Keyboard and obj.KeyCode or obj.UserInputType
			dispatch(self.keybinds, key)
		end)
		input.InputEnded:Connect(function(obj)
			local key = obj.UserInputType == Enum.UserInputType.Keyboard and obj.KeyCode or obj.UserInputType
			dispatch(self.keybindsEnded, key)
			if obj.UserInputType == Enum.UserInputType.MouseButton1
				or obj.UserInputType == Enum.UserInputType.Touch then
				for _, callback in ipairs(self.ended) do
					local ok, err = pcall(callback, obj)
					if not ok then warn("[Venyx] Drag-end callback error: " .. tostring(err)) end
				end
			end
		end)
	end

	function utility:BindToKey(key, callback, endedCallback)
		self.keybinds[key] = self.keybinds[key] or {}
		table.insert(self.keybinds[key], callback)
		if endedCallback then
			self.keybindsEnded[key] = self.keybindsEnded[key] or {}
			table.insert(self.keybindsEnded[key], endedCallback)
		end
		local active = true
		return { UnBind = function()
			if not active then return end; active = false
			for _, bucket in ipairs({self.keybinds, self.keybindsEnded}) do
				local list = bucket[key]
				if list then
					for i = #list, 1, -1 do if list[i] == callback or list[i] == endedCallback then table.remove(list, i) end end
					if #list == 0 then bucket[key] = nil end
				end
			end
		end }
	end
	
	function utility:KeyPressed()
		while true do
			local key = input.InputBegan:Wait()
			if key.UserInputType == Enum.UserInputType.Keyboard
				or key.UserInputType == Enum.UserInputType.MouseButton1
				or key.UserInputType == Enum.UserInputType.MouseButton2 then
				task.wait()
				return key
			end
		end
	end

	function utility:InputName(key)
		if typeof(key) ~= "EnumItem" then return "None" end
		return key.Name
	end
	
	function utility:DraggingEnabled(frame, parent)
	
		parent = parent or frame
		
		local dragging = false
		local dragInput, mousePos, framePos

		frame.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				dragging = true
				mousePos = input.Position
				framePos = parent.Position
				
				input.Changed:Connect(function()
					if input.UserInputState == Enum.UserInputState.End then
						dragging = false
					end
				end)
			end
		end)

		frame.InputChanged:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseMovement then
				dragInput = input
			end
		end)

		input.InputChanged:Connect(function(input)
			if input == dragInput and dragging then
				local delta = input.Position - mousePos
				parent.Position  = UDim2.new(framePos.X.Scale, framePos.X.Offset + delta.X, framePos.Y.Scale, framePos.Y.Offset + delta.Y)
			end
		end)

	end
	
	function utility:DraggingEnded(callback)
		table.insert(self.ended, callback)
	end
	
end

-- classes

local library = {} -- main
local page = {}
local section = {}

do
	library.__index = library
	page.__index = page
	section.__index = section
	
	-- new classes
	
	function library.new(title)
		local container = utility:Create("ScreenGui", {
			Name = title,
			Parent = game.CoreGui
		}, {
			utility:Create("Frame", { -- Unified Liquid Glass Window
				Name = "Main",
				BackgroundTransparency = 0.16,
				BackgroundColor3 = Color3.fromRGB(24, 27, 35),
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 0.95, 0), 
				Size = UDim2.new(0, 460, 0, 300),
			}, {

				-- Floating Tab Bar at the bottom
				utility:Create("Frame", {
					Name = "Tabs",
					BackgroundTransparency = 1,
					ClipsDescendants = true,
					AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.new(0.5, 0, 1, -8),
					Size = UDim2.new(0, 400, 0, 34),
					ZIndex = 3,
					BackgroundColor3 = Color3.fromRGB(38, 42, 53),
					BackgroundTransparency = 0.22,
					BorderSizePixel = 0
				}, {
					utility:Create("Frame", {
						Name = "Pages_Container",
						Active = true,
						BackgroundTransparency = 1,
						Position = UDim2.new(0, 5, 0, 5),
						Size = UDim2.new(1, -10, 1, -10)
					}, {
						utility:Create("UIListLayout", {
							SortOrder = Enum.SortOrder.LayoutOrder,
							FillDirection = Enum.FillDirection.Horizontal,
							HorizontalAlignment = Enum.HorizontalAlignment.Center,
							VerticalAlignment = Enum.VerticalAlignment.Center,
							Padding = UDim.new(0, 10)
						})
					})
				}),
				utility:Create("Frame", {
					Name = "TopBar",
					BackgroundTransparency = 1,
					ClipsDescendants = true,
					Position = UDim2.new(0, 0, 0, 36),
					Size = UDim2.new(1, 0, 0, 34),
					ZIndex = 5,
					BackgroundColor3 = Color3.fromRGB(34, 38, 48),
					BackgroundTransparency = 0.18,
					BorderSizePixel = 0
				}, {
					utility:Create("TextLabel", { 
						Name = "Title",
						AnchorPoint = Vector2.new(0, 0.5),
						BackgroundTransparency = 1,
						Position = UDim2.new(0, 12, 0, 19),
						Size = UDim2.new(1, -46, 0, 16),
						ZIndex = 5,
						Font = Enum.Font.GothamBold,
						Text = title,
						TextColor3 = themes.TextColor,
						TextSize = 14,
						TextXAlignment = Enum.TextXAlignment.Left
					})
				})
			})
		})
		
		utility:InitializeKeybind()
		utility:DraggingEnabled(container.Main.TopBar, container.Main)

		local main = container.Main
		local instance
		local round = function(object, radius)
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0, radius or 12)
			corner.Parent = object
			return corner
		end
		local stroke = function(object, color, transparency)
			local line = Instance.new("UIStroke")
			line.Color = color or Color3.fromRGB(70, 70, 80)
			line.Transparency = transparency or 0.35
			line.Thickness = 1
			line.Parent = object
			return line
		end
		round(main, 20)
		stroke(main, Color3.fromRGB(160, 175, 205), 0.62)
		round(main.TopBar, 0)
		round(main.Tabs, 13)


		-- Rounded floating status bar, kept separate from the main window.
		local floating = utility:Create("Frame", {
			Name = "FloatingBar", Parent = main, AnchorPoint = Vector2.new(0, 0),
			Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(1, 0, 0, 36),
			BackgroundColor3 = Color3.fromRGB(43, 48, 61), BackgroundTransparency = 0.12,
			BorderSizePixel = 0, ZIndex = 20, Active = true
		})
		round(floating, 18)
		utility:Create("TextLabel", {
			Name = "Account", Parent = floating, BackgroundTransparency = 1,
			Position = UDim2.new(0, 132, 0, 0), Size = UDim2.new(0, 142, 1, 0),
			Font = Enum.Font.GothamSemibold, Text = player.DisplayName .. "  (@" .. player.Name .. ")",
			TextColor3 = Color3.fromRGB(245, 245, 250), TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 21
		})
		local status = utility:Create("TextLabel", {
			Name = "Status", Parent = floating, BackgroundTransparency = 1,
			Position = UDim2.new(0, 278, 0, 0), Size = UDim2.new(0, 118, 1, 0),
			Font = Enum.Font.Gotham, Text = "FPS: --  |  --:--:--",
			TextColor3 = Color3.fromRGB(185, 190, 205), TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 21
		})
		local function circleButton(name, color, x, label)
			local b = utility:Create("TextButton", {
				Name = name, Parent = floating, Position = UDim2.new(0, x, 0.5, -11),
				Size = UDim2.new(0, 22, 0, 22), BackgroundColor3 = color,
				BorderSizePixel = 0, Text = label, TextColor3 = Color3.fromRGB(25, 25, 30),
				Font = Enum.Font.GothamBold, TextSize = 11, AutoButtonColor = true, ZIndex = 22
			})
			round(b, 99)
			return b
		end
		local closeButton = circleButton("Close", Color3.fromRGB(245, 95, 105), 10, "◉")
		local hideButton = circleButton("Hide", Color3.fromRGB(235, 185, 80), 38, "−")
		local expandButton = circleButton("Expand", Color3.fromRGB(90, 190, 145), 66, "□")
		local bindsButton = circleButton("BindsToggle", Color3.fromRGB(115, 165, 235), 94, "⌄")
		local bindsPanel = utility:Create("Frame", {
			Name = "BoundKeysPanel", Parent = main, BackgroundColor3 = Color3.fromRGB(38, 42, 53), BackgroundTransparency = 0.08,
			BorderSizePixel = 0, Position = UDim2.new(0.5, -195, 0, 42), Size = UDim2.new(0, 390, 0, 0),
			ClipsDescendants = true, Visible = false, ZIndex = 19
		})
		round(bindsPanel, 14); stroke(bindsPanel, Color3.fromRGB(150, 165, 190), 0.55)
		local bindsLayout = Instance.new("UIListLayout")
		bindsLayout.Padding = UDim.new(0, 4); bindsLayout.SortOrder = Enum.SortOrder.LayoutOrder
		bindsLayout.Parent = bindsPanel
		local bindRows = {}
		local function refreshBinds()
			for _, row in ipairs(bindsPanel:GetChildren()) do
				if row:IsA("TextLabel") then row:Destroy() end
			end
			local count = 0
			for _, item in ipairs(bindRows) do
				if item.key and item.key ~= "None" then
					count += 1
					local row = utility:Create("TextLabel", {
						Parent = bindsPanel, BackgroundTransparency = 1, Size = UDim2.new(1, -16, 0, 22),
						Position = UDim2.new(0, 8, 0, 0), Font = Enum.Font.Gotham,
						Text = item.title .. "     [" .. item.key .. "]",
						TextColor3 = Color3.fromRGB(225, 228, 238), TextSize = 11,
						TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 20
					})
				end
			end
			bindsPanel.Size = UDim2.new(0, 390, 0, math.min(count, 5) * 26 + 8)
		end
		local showBinds = false
		bindsButton.MouseButton1Click:Connect(function()
			showBinds = not showBinds
			bindsButton.Text = showBinds and "↓" or "↑"
			bindsPanel.Visible = true
			local count = 0
			for _, item in ipairs(bindRows) do if item.key and item.key ~= "None" then count += 1 end end
			utility:Tween(bindsPanel, {Size = UDim2.new(0, 390, 0, showBinds and (math.min(count, 5) * 26 + 8) or 0)}, 0.2)
			if not showBinds then task.delay(0.22, function() if bindsPanel.Parent and not showBinds then bindsPanel.Visible = false end end) end
		end)

		local savedSize, savedPosition
		local maximized = false
		local resizing = false
		closeButton.MouseButton1Click:Connect(function()
			container.Enabled = false
		end)
		hideButton.MouseButton1Click:Connect(function()
			if maximized then
				maximized = false
				main.AnchorPoint = Vector2.new(0.5, 1)
				main.Position = savedPosition or UDim2.new(0.5, 0, 0.95, 0)
				main.Size = savedSize or UDim2.new(0, 460, 0, 300)
				expandButton.Text = "□"
			end
			if not instance._collapsed then
                instance._normalSize = maximized and (savedSize or UDim2.new(0, 460, 0, 300)) or main.Size
                instance._normalPosition = maximized and (savedPosition or UDim2.new(0.5, 0, 0.95, 0)) or main.Position
            end
            maximized = false
            instance._collapsed = true
			main.ClipsDescendants = true
			utility:Tween(main, {Size = UDim2.new(0, main.AbsoluteSize.X, 0, 36)}, 0.2)
		end)
		expandButton.MouseButton1Click:Connect(function()
            -- If collapsed, the green button restores the previous size and position.
            if instance._collapsed then
                instance._collapsed = false
                maximized = false
                main.ClipsDescendants = false
                main.AnchorPoint = Vector2.new(0.5, 1)
                main.Position = instance._normalPosition or UDim2.new(0.5, 0, 0.95, 0)
                utility:Tween(main, {Size = instance._normalSize or UDim2.new(0, 460, 0, 300)}, 0.2)
                expandButton.Text = "□"
                return
            end
            if not maximized then
                savedSize = main.Size
                savedPosition = main.Position
                local camera = workspace.CurrentCamera
                local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
                local targetW = math.max(280, viewport.X - 16)
                local targetH = math.max(180, viewport.Y - 20)
                main.AnchorPoint = Vector2.new(0, 0)
                main.Position = UDim2.new(0, 8, 0, 8)
                utility:Tween(main, {Size = UDim2.new(0, targetW, 0, targetH)}, 0.22)
                expandButton.Text = "▣"
                maximized = true
            else
                maximized = false
                main.AnchorPoint = Vector2.new(0.5, 1)
                main.Position = savedPosition or UDim2.new(0.5, 0, 0.95, 0)
                utility:Tween(main, {Size = savedSize or instance._normalSize or UDim2.new(0, 460, 0, 300)}, 0.22)
                expandButton.Text = "□"
            end
        end)
		local restoreConnection
		restoreConnection = input.InputBegan:Connect(function(key, processed)
			if key.KeyCode == Enum.KeyCode.RightShift and not processed and container.Parent then
				container.Enabled = true
			end
		end)
		container.Destroying:Connect(function()
			if restoreConnection then restoreConnection:Disconnect() end
		end)

		expandButton.Visible = true

		local resizeGrip = utility:Create("TextButton", {
			Name = "ResizeGrip", Parent = main,
			AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -5, 1, -5),
			Size = UDim2.new(0, 18, 0, 18), BackgroundColor3 = Color3.fromRGB(185, 198, 220),
			BackgroundTransparency = 0.58, BorderSizePixel = 0,
			Text = "◢", TextColor3 = Color3.fromRGB(245, 248, 255),
			TextSize = 11, Font = Enum.Font.GothamBold, ZIndex = 60,
			AutoButtonColor = false
		})
		round(resizeGrip, 5)
		resizeGrip.InputBegan:Connect(function(inputObject)
			if inputObject.UserInputType ~= Enum.UserInputType.MouseButton1
				and inputObject.UserInputType ~= Enum.UserInputType.Touch then return end
			resizing = true
			local startPoint = inputObject.Position
			local startSize = main.AbsoluteSize
			local moveConnection, endConnection
			moveConnection = input.InputChanged:Connect(function(changed)
				if resizing and (changed.UserInputType == Enum.UserInputType.MouseMovement
					or changed.UserInputType == Enum.UserInputType.Touch) then
					local delta = changed.Position - startPoint
					local camera = workspace.CurrentCamera
					local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
					local maxW = math.max(280, viewport.X - 16)
					local maxH = math.max(180, viewport.Y - 24)
					local width = math.clamp(startSize.X + delta.X, 280, maxW)
					local height = math.clamp(startSize.Y + delta.Y, 180, maxH)
					main.Size = UDim2.new(0, width, 0, height)
				end
			end)
			endConnection = input.InputEnded:Connect(function(ended)
				if ended.UserInputType == Enum.UserInputType.MouseButton1
					or ended.UserInputType == Enum.UserInputType.Touch then
					resizing = false
					if moveConnection then moveConnection:Disconnect() end
					if endConnection then endConnection:Disconnect() end
				end
			end)
		end)

		utility:DraggingEnabled(main.TopBar, main)
		utility:DraggingEnabled(floating, main)
		local frames, elapsed = 0, 0
		run.RenderStepped:Connect(function(dt)
			frames += 1; elapsed += dt
			if elapsed >= 0.5 and status.Parent then
				local fps = math.floor(frames / elapsed + 0.5)
				local vn = os.date("!*t", os.time() + 7 * 60 * 60)
				status.Text = string.format("FPS: %d  |  %02d:%02d:%02d", fps, vn.hour, vn.min, vn.sec)
				frames, elapsed = 0, 0
			end
		end)

		-- Welcome splash with Vietnam-time greeting.
		local vn = os.date("!*t", os.time() + 7 * 60 * 60)
		local greeting = (vn.hour >= 0 and vn.hour < 1) and "Good morning"
			or (vn.hour >= 1 and vn.hour < 6) and "Good afternoon" or "Good night"
		local welcome = utility:Create("Frame", {
			Name = "Welcome", Parent = container, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, 300, 0, 100),
			BackgroundColor3 = Color3.fromRGB(22, 23, 29), BorderSizePixel = 0, ZIndex = 50
		}, {
			utility:Create("TextLabel", {
				Name = "Message", BackgroundTransparency = 1, Position = UDim2.new(0, 12, 0, 12),
				Size = UDim2.new(1, -24, 1, -24), Font = Enum.Font.GothamBold,
				Text = greeting .. ", " .. player.Name .. "!", TextColor3 = Color3.fromRGB(245, 245, 250),
				TextSize = 17, TextWrapped = true, ZIndex = 51
			})
		})
		round(welcome, 18); stroke(welcome, Color3.fromRGB(100, 105, 125), 0.2)
		task.delay(2.2, function()
			if welcome.Parent then
				utility:Tween(welcome, {BackgroundTransparency = 1, Size = UDim2.new(0, 270, 0, 80)}, 0.25)
				task.wait(0.28)
				if welcome.Parent then welcome:Destroy() end
			end
		end)

		instance = setmetatable({
			container = container,
			pagesContainer = container.Main.Tabs.Pages_Container,
			pages = {},
			floatingBar = floating,
			boundKeys = bindRows,
			refreshBoundKeys = refreshBinds
		}, library)
		return instance
	end
	
	function page.new(library, title, icon)
		-- Page buttons are now horizontal tabs
		local button = utility:Create("TextButton", {
			Name = title,
			Parent = library.pagesContainer,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(0, 80, 1, 0), 
			ZIndex = 3,
			AutoButtonColor = false,
			Font = Enum.Font.Gotham,
			Text = "",
			TextSize = 14
		}, {
			utility:Create("TextLabel", {
				Name = "Title",
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 1, 0),
				ZIndex = 3,
				Font = Enum.Font.GothamSemibold,
				Text = title,
				TextColor3 = themes.TextColor,
				TextSize = 12,
				TextTransparency = 0.65,
			})
		})
		
		local container = utility:Create("ScrollingFrame", {
			Name = title,
			Parent = library.container.Main,
			Active = true,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.new(0, 10, 0, 78),
			Size = UDim2.new(1, -20, 1, -124), -- Compact content below unified glass header
			CanvasSize = UDim2.new(0, 0, 0, 466),
			ScrollBarThickness = 3,
			ScrollBarImageColor3 = themes.DarkContrast,
			Visible = false
		}, {
			utility:Create("UIListLayout", {
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 10)
			})
		})
		
		return setmetatable({
			library = library,
			container = container,
			button = button,
			sections = {}
		}, page)
	end
	
	function section.new(page, title)
		local container = utility:Create("Frame", {
			Name = title,
			Parent = page.container,
			BackgroundTransparency = 0.30,
			BackgroundColor3 = Color3.fromRGB(38, 42, 53),
			BorderSizePixel = 0,
			Size = UDim2.new(1, -10, 0, 28),
			ZIndex = 2,
			ClipsDescendants = true
		}, {
			utility:Create("Frame", {
				Name = "Container",
				Active = true,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Position = UDim2.new(0, 8, 0, 8),
				Size = UDim2.new(1, -16, 1, -16)
			}, {
				utility:Create("TextLabel", {
					Name = "Title",
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 0, 20),
					ZIndex = 2,
					Font = Enum.Font.GothamSemibold,
					Text = title,
					TextColor3 = themes.TextColor,
					TextSize = 12,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTransparency = 1
				}),
				utility:Create("UIListLayout", {
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, 4)
				})
			})
		})
		
		local sectionCorner = Instance.new("UICorner"); sectionCorner.CornerRadius = UDim.new(0, 14); sectionCorner.Parent = container
		local sectionStroke = Instance.new("UIStroke"); sectionStroke.Color = Color3.fromRGB(150, 165, 190); sectionStroke.Transparency = 0.76; sectionStroke.Parent = container
		return setmetatable({
			page = page,
			container = container.Container,
			colorpickers = {},
			modules = {},
			binds = {},
			lists = {},
		}, section) 
	end
	
	function library:addPage(...)
	
		local page = page.new(self, ...)
		local button = page.button
		
		table.insert(self.pages, page)
		if #self.pages == 1 then self:SelectPage(page, true) end

		button.MouseButton1Click:Connect(function()
			self:SelectPage(page, true)
		end)
		
		return page
	end
	
	function page:addSection(...)
		local section = section.new(self, ...)
		
		table.insert(self.sections, section)
		
		return section
	end
	
	-- functions
	
	function library:setTheme(theme, color3)
		themes[theme] = color3
		
		for property, objects in pairs(objects[theme] or {}) do
			for i, object in pairs(objects) do
				if not object.Parent or (object.Name == "Button" and object.Parent.Name == "ColorPicker") then
					objects[i] = nil
				else
					object[property] = color3
				end
			end
		end
	end
	

	function library:toggle()
		local main = self.container and self.container:FindFirstChild("Main")
		if not main then return end
		if self._collapsed then
			self._collapsed = false
			main.ClipsDescendants = false
			utility:Tween(main, {Size = self._normalSize or UDim2.new(0, 460, 0, 300)}, 0.2)
		else
			self._normalSize = main.Size
			self._collapsed = true
			main.ClipsDescendants = true
			utility:Tween(main, {Size = UDim2.new(0, main.AbsoluteSize.X, 0, 36)}, 0.2)
		end
	end

	function library:Notify(title, text, callback)
		if self.activeNotification and self.activeNotification.close then
			self.activeNotification.close()
		end

		title = tostring(title or "Thông báo")
		text = tostring(text or "")
		local notification = utility:Create("Frame", {
			Name = "Notification",
			Parent = self.container,
			BackgroundColor3 = Color3.fromRGB(42, 48, 62),
			BackgroundTransparency = 0.12,
			BorderSizePixel = 0,
			Size = UDim2.new(0, 280, 0, 68),
			Position = UDim2.new(1, -296, 1, -84),
			ZIndex = 100,
			ClipsDescendants = true
		})
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 15)
		corner.Parent = notification
		local outline = Instance.new("UIStroke")
		outline.Color = Color3.fromRGB(175, 190, 220)
		outline.Transparency = 0.52
		outline.Thickness = 1
		outline.Parent = notification

		utility:Create("TextLabel", {
			Name = "Title", Parent = notification,
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 14, 0, 9),
			Size = UDim2.new(1, -48, 0, 19),
			Font = Enum.Font.GothamSemibold, Text = title,
			TextColor3 = Color3.fromRGB(248, 249, 255),
			TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 101
		})
		utility:Create("TextLabel", {
			Name = "Text", Parent = notification,
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 14, 0, 31),
			Size = UDim2.new(1, -26, 0, 25),
			Font = Enum.Font.Gotham, Text = text,
			TextColor3 = Color3.fromRGB(205, 211, 225),
			TextSize = 11, TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center, ZIndex = 101
		})
		local closeButton = utility:Create("TextButton", {
			Name = "Close", Parent = notification,
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BackgroundTransparency = 0.88,
			BorderSizePixel = 0,
			Position = UDim2.new(1, -29, 0, 8),
			Size = UDim2.new(0, 20, 0, 20),
			Font = Enum.Font.GothamBold, Text = "×",
			TextColor3 = Color3.fromRGB(245, 247, 255),
			TextSize = 15, ZIndex = 102, AutoButtonColor = true
		})
		local closeCorner = Instance.new("UICorner")
		closeCorner.CornerRadius = UDim.new(1, 0)
		closeCorner.Parent = closeButton

		local active = true
		local function close()
			if not active then return end
			active = false
			if self.activeNotification and self.activeNotification.notification == notification then
				self.activeNotification = nil
			end
			if notification.Parent then
				utility:Tween(notification, {
					BackgroundTransparency = 1,
					Position = notification.Position + UDim2.new(0, 18, 0, 0)
				}, 0.18)
				for _, child in ipairs(notification:GetChildren()) do
					if child:IsA("TextLabel") or child:IsA("TextButton") then
						utility:Tween(child, {TextTransparency = 1, BackgroundTransparency = 1}, 0.15)
					end
				end
				task.delay(0.2, function()
					if notification.Parent then notification:Destroy() end
				end)
			end
		end
		self.activeNotification = {close = close, notification = notification}
		closeButton.MouseButton1Click:Connect(function()
			if callback then callback(false) end
			close()
		end)
		task.delay(5, close)
	end

	function section:addButton(title, callback)
		local button = utility:Create("ImageButton", {
			Name = "Button",
			Parent = self.container,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 30),
			ZIndex = 2,
			Image = "rbxassetid://5028857472",
			ImageColor3 = themes.DarkContrast,
			ScaleType = Enum.ScaleType.Slice,
			SliceCenter = Rect.new(2, 2, 298, 298)
		}, {
			utility:Create("TextLabel", {
				Name = "Title",
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 1, 0),
				ZIndex = 3,
				Font = Enum.Font.Gotham,
				Text = title,
				TextColor3 = themes.TextColor,
				TextSize = 12,
				TextTransparency = 0.10000000149012
			})
		})
		table.insert(self.modules, button)
		local text = button.Title
		local debounce
		button.MouseButton1Click:Connect(function()
			if debounce then return end
			utility:Pop(button, 10)
			debounce = true
			text.TextSize = 0
			utility:Tween(button.Title, {TextSize = 14}, 0.2)
			wait(0.2)
			utility:Tween(button.Title, {TextSize = 12}, 0.2)
			if callback then
				callback(function(...) self:updateButton(button, ...) end)
			end
			debounce = false
		end)
		return button
	end
	
	-- Added Keybind to Toggle

	function section:addToggle(title, default, callback, keybindDefault, keybindCallback, keybindMode)
		local toggle = utility:Create("ImageButton", {
			Name = "Toggle", Parent = self.container, BackgroundTransparency = 1,
			BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 32), ZIndex = 2,
			Image = "rbxassetid://5028857472", ImageColor3 = themes.DarkContrast,
			ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(2, 2, 298, 298)
		}, {
			utility:Create("TextLabel", {
				Name = "Title", AnchorPoint = Vector2.new(0, 0.5),
				BackgroundTransparency = 1, Position = UDim2.new(0, 10, 0.5, 0),
				Size = UDim2.new(0.55, 0, 1, 0), ZIndex = 3,
				Font = Enum.Font.Gotham, Text = title, TextColor3 = themes.TextColor,
				TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left
			}),
			utility:Create("ImageLabel", {
				Name = "Button", BackgroundTransparency = 1, BorderSizePixel = 0,
				Position = UDim2.new(1, -50, 0.5, -8), Size = UDim2.new(0, 40, 0, 16),
				ZIndex = 2, Image = "rbxassetid://5028857472",
				ImageColor3 = themes.LightContrast, ScaleType = Enum.ScaleType.Slice,
				SliceCenter = Rect.new(2, 2, 298, 298)
			}, {
				utility:Create("ImageLabel", {
					Name = "Frame", BackgroundTransparency = 1,
					Position = UDim2.new(0, 2, 0.5, -6), Size = UDim2.new(0, 14, 0, 12),
					ZIndex = 3, Image = "rbxassetid://5028857472",
					ImageColor3 = themes.TextColor, ScaleType = Enum.ScaleType.Slice,
					SliceCenter = Rect.new(2, 2, 298, 298)
				})
			})
		})
		local toggleCorner = Instance.new("UICorner"); toggleCorner.CornerRadius = UDim.new(0, 11); toggleCorner.Parent = toggle
		local toggleStroke = Instance.new("UIStroke"); toggleStroke.Color = Color3.fromRGB(180, 195, 220); toggleStroke.Transparency = 0.88; toggleStroke.Thickness = 1; toggleStroke.Parent = toggle
		local active = default == true
		local mode = (tostring(keybindMode or "Toggle"):lower() == "hold") and "Hold" or "Toggle"
		local bindInfo, bindConnection, currentKey, capturing
		local keybindBtn
		if keybindDefault then
			keybindBtn = utility:Create("TextButton", {
				Name = "Keybind", Parent = toggle, BackgroundColor3 = Color3.fromRGB(40, 42, 52),
				BackgroundTransparency = 0.12, BorderSizePixel = 0,
				Position = UDim2.new(1, -104, 0.5, -9), Size = UDim2.new(0, 44, 0, 18),
				ZIndex = 4, AutoButtonColor = false, Text = keybindDefault.Name,
				TextColor3 = Color3.fromRGB(220, 224, 235), TextSize = 10,
				Font = Enum.Font.GothamSemibold
			})
			local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 8); corner.Parent = keybindBtn
			local keyStroke = Instance.new("UIStroke"); keyStroke.Color = Color3.fromRGB(190, 205, 230); keyStroke.Transparency = 0.78; keyStroke.Parent = keybindBtn
			currentKey = keybindDefault
			bindInfo = {title = title, key = currentKey.Name}
			local ownerLibrary = self.page.library
			table.insert(ownerLibrary.boundKeys, bindInfo)
			local function setKey(key)
				if bindConnection then bindConnection:UnBind(); bindConnection = nil end
				currentKey = key
				keybindBtn.Text = key and key.Name or "None"
				bindInfo.key = key and key.Name or "None"
				if key then
					local keyIsDown = false
					local function apply(value)
						value = value == true
						if active == value then return end
						active = value
						self:updateToggle(toggle, nil, active)
						if callback then callback(active, function(v) active = v == true; self:updateToggle(toggle, nil, active) end) end
					end
					bindConnection = utility:BindToKey(key, function()
						if mode == "Hold" then
							if keyIsDown then return end
							keyIsDown = true
							apply(true)
						else
							apply(not active)
						end
					end, function()
						if mode == "Hold" and keyIsDown then
							keyIsDown = false
							apply(false)
						end
					end)
				end
				if ownerLibrary.refreshBoundKeys then ownerLibrary.refreshBoundKeys() end
				if keybindCallback then keybindCallback(key) end
			end
			setKey(keybindDefault)
			keybindBtn.MouseButton1Click:Connect(function()
				if capturing then return end
				capturing = true
				keybindBtn.Text = "..."
				task.spawn(function()
					local captured = utility:KeyPressed()
					local picked = captured.UserInputType == Enum.UserInputType.Keyboard and captured.KeyCode or captured.UserInputType
					if keybindBtn.Parent then setKey(picked) end
					capturing = false
				end)
			end)
		end
		table.insert(self.modules, toggle)
		self:updateToggle(toggle, nil, active)
		toggle.MouseButton1Click:Connect(function()
			if capturing then return end
			active = not active
			self:updateToggle(toggle, nil, active)
			if callback then callback(active, function(v) active = v == true; self:updateToggle(toggle, nil, active) end) end
		end)
		-- Roblox Instances cannot be extended with custom Lua methods/properties.
		-- Keep the controller functions in a section-owned registry instead.
		self.toggleBindModeSetters = self.toggleBindModeSetters or setmetatable({}, {__mode = "k"})
		self.toggleBindModeGetters = self.toggleBindModeGetters or setmetatable({}, {__mode = "k"})
		self.toggleBindModeSetters[toggle] = function(newMode)
			mode = tostring(newMode or "Toggle"):lower() == "hold" and "Hold" or "Toggle"
			if bindInfo then bindInfo.mode = mode end
			if mode == "Hold" and active then
				active = false
				self:updateToggle(toggle, nil, false)
				if callback then callback(false) end
			end
			return mode
		end
		self.toggleBindModeGetters[toggle] = function() return mode end
		return toggle
	end

	function section:setToggleBindMode(toggle, newMode)
		local setter = self.toggleBindModeSetters and self.toggleBindModeSetters[toggle]
		if not setter then return nil, "Toggle không thuộc section này" end
		return setter(newMode)
	end

	function section:getToggleBindMode(toggle)
		local getter = self.toggleBindModeGetters and self.toggleBindModeGetters[toggle]
		if not getter then return nil end
		return getter()
	end

	function section:addTextbox(title, default, callback)
		local textbox = utility:Create("ImageButton", {
			Name = "Textbox",
			Parent = self.container,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 30),
			ZIndex = 2,
			Image = "rbxassetid://5028857472",
			ImageColor3 = themes.DarkContrast,
			ScaleType = Enum.ScaleType.Slice,
			SliceCenter = Rect.new(2, 2, 298, 298)
		}, {
			utility:Create("TextLabel", {
				Name = "Title",
				AnchorPoint = Vector2.new(0, 0.5),
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 10, 0.5, 1),
				Size = UDim2.new(0.5, 0, 1, 0),
				ZIndex = 3,
				Font = Enum.Font.Gotham,
				Text = title,
				TextColor3 = themes.TextColor,
				TextSize = 12,
				TextTransparency = 0.10000000149012,
				TextXAlignment = Enum.TextXAlignment.Left
			}),
			utility:Create("ImageButton", {
				Name = "Button",
				BackgroundTransparency = 1,
				Position = UDim2.new(1, -110, 0.5, -8),
				Size = UDim2.new(0, 100, 0, 16),
				ZIndex = 2,
				Image = "rbxassetid://5028857472",
				ImageColor3 = themes.LightContrast,
				ScaleType = Enum.ScaleType.Slice,
				SliceCenter = Rect.new(2, 2, 298, 298)
			}, {
				utility:Create("TextBox", {
					Name = "Textbox", 
					BackgroundTransparency = 1,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Position = UDim2.new(0, 5, 0, 0),
					Size = UDim2.new(1, -10, 1, 0),
					ZIndex = 3,
					Font = Enum.Font.GothamSemibold,
					Text = default or "",
					TextColor3 = themes.TextColor,
					TextSize = 11
				})
			})
		})
		
		table.insert(self.modules, textbox)
		local button = textbox.Button
		local input = button.Textbox
		
		textbox.MouseButton1Click:Connect(function()
			if textbox.Button.Size ~= UDim2.new(0, 100, 0, 16) then return end
			utility:Tween(textbox.Button, {Size = UDim2.new(0, 200, 0, 16), Position = UDim2.new(1, -210, 0.5, -8)}, 0.2)
			wait()
			input.TextXAlignment = Enum.TextXAlignment.Left
			input:CaptureFocus()
		end)
		
		input:GetPropertyChangedSignal("Text"):Connect(function()
			if button.ImageTransparency == 0 and (button.Size == UDim2.new(0, 200, 0, 16) or button.Size == UDim2.new(0, 100, 0, 16)) then
				utility:Pop(button, 10)
			end
			if callback then
				callback(input.Text, nil, function(...) self:updateTextbox(textbox, ...) end)
			end
		end)
		
		input.FocusLost:Connect(function()
			input.TextXAlignment = Enum.TextXAlignment.Center
			utility:Tween(textbox.Button, {Size = UDim2.new(0, 100, 0, 16), Position = UDim2.new(1, -110, 0.5, -8)}, 0.2)
			if callback then
				callback(input.Text, true, function(...) self:updateTextbox(textbox, ...) end)
			end
		end)
		return textbox
	end
	
	function section:addKeybind(title, default, callback, changedCallback)
		local keybind = utility:Create("ImageButton", {
			Name = "Keybind",
			Parent = self.container,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 30),
			ZIndex = 2,
			Image = "rbxassetid://5028857472",
			ImageColor3 = themes.DarkContrast,
			ScaleType = Enum.ScaleType.Slice,
			SliceCenter = Rect.new(2, 2, 298, 298)
		}, {
			utility:Create("TextLabel", {
				Name = "Title",
				AnchorPoint = Vector2.new(0, 0.5),
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 10, 0.5, 1),
				Size = UDim2.new(1, 0, 1, 0),
				ZIndex = 3,
				Font = Enum.Font.Gotham,
				Text = title,
				TextColor3 = themes.TextColor,
				TextSize = 12,
				TextTransparency = 0.10000000149012,
				TextXAlignment = Enum.TextXAlignment.Left
			}),
			utility:Create("ImageButton", {
				Name = "Button",
				BackgroundTransparency = 1,
				Position = UDim2.new(1, -110, 0.5, -8),
				Size = UDim2.new(0, 100, 0, 16),
				ZIndex = 2,
				Image = "rbxassetid://5028857472",
				ImageColor3 = themes.LightContrast,
				ScaleType = Enum.ScaleType.Slice,
				SliceCenter = Rect.new(2, 2, 298, 298)
			}, {
				utility:Create("TextLabel", {
					Name = "Text",
					BackgroundTransparency = 1,
					ClipsDescendants = true,
					Size = UDim2.new(1, 0, 1, 0),
					ZIndex = 3,
					Font = Enum.Font.GothamSemibold,
					Text = default and default.Name or "None",
					TextColor3 = themes.TextColor,
					TextSize = 11
				}),
				utility:Create("ImageButton", { -- Dropdown arrow for presets
					Name = "Arrow",
					BackgroundTransparency = 1,
					Position = UDim2.new(1, -16, 0, 0),
					Size = UDim2.new(0, 16, 1, 0),
					Image = "rbxassetid://5012539403",
					ImageColor3 = themes.TextColor,
					Rotation = 90 -- Points down
				})
			})
		})
		
		table.insert(self.modules, keybind)
		local text = keybind.Button.Text
		local button = keybind.Button
		
		local animate = function() if button.ImageTransparency == 0 then utility:Pop(button, 10) end end
		self.binds[keybind] = {callback = function()
			animate()
			if callback then callback(function(...) self:updateKeybind(keybind, ...) end) end
		end}
		if default and callback then self:updateKeybind(keybind, nil, default) end
		local ownerLibrary = self.page.library
		ownerLibrary.boundKeys = ownerLibrary.boundKeys or {}
		local bindInfo = {title = title, key = default and default.Name or "None"}
		table.insert(ownerLibrary.boundKeys, bindInfo)
		if ownerLibrary.refreshBoundKeys then ownerLibrary.refreshBoundKeys() end
		
		-- Dropdown for Presets
		local presetFrame = utility:Create("ImageLabel", {
			Name = "Presets",
			Parent = keybind,
			BackgroundTransparency = 1,
			Position = UDim2.new(1, -110, 1, 2),
			Size = UDim2.new(0, 100, 0, 0),
			Visible = false,
			ZIndex = 4,
			Image = "rbxassetid://5028857472",
			ImageColor3 = themes.Background,
			ScaleType = Enum.ScaleType.Slice,
			SliceCenter = Rect.new(2, 2, 298, 298),
			ClipsDescendants = true
		}, {
			utility:Create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) })
		})
		
		local presets = { "E", "Q", "F", "G", "Z", "X", "C", "V", "MouseButton1", "MouseButton2" }
		local isOpen = false
		
		for i, v in pairs(presets) do
			local pBtn = utility:Create("ImageButton", {
				Parent = presetFrame,
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 20),
				ZIndex = 5,
				Image = "rbxassetid://5028857472",
				ImageColor3 = themes.DarkContrast,
				ScaleType = Enum.ScaleType.Slice,
				SliceCenter = Rect.new(2, 2, 298, 298)
			}, {
				utility:Create("TextLabel", {
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 1, 0),
					Text = v,
					TextColor3 = themes.TextColor,
					TextSize = 11,
					Font = Enum.Font.Gotham
				})
			})
			pBtn.MouseButton1Click:Connect(function()
				local key
				if v:find("Mouse") then
					key = Enum.UserInputType[v]
				else
					key = Enum.KeyCode[v]
				end
				self:updateKeybind(keybind, nil, key)
				text.Text = key.Name
				presetFrame.Visible = false
				isOpen = false
			end)
		end
		
		local arrow = keybind.Button:FindFirstChild("Arrow")
		if arrow and arrow:IsA("GuiButton") then
			arrow.MouseButton1Click:Connect(function()
				isOpen = not isOpen
				presetFrame.Visible = isOpen
				utility:Tween(presetFrame, {Size = isOpen and UDim2.new(0, 100, 0, #presets * 22) or UDim2.new(0, 100, 0, 0)}, 0.2)
			end)
		end
		
		-- InputBegan is supported by GuiObjects including TextLabel/ImageLabel.
		-- MouseButton1Click is intentionally avoided because it only exists on GuiButtons.
		local isCapturing = false
		text.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 or isCapturing then return end
			isCapturing = true
			animate()
			text.Text = "..."
			task.spawn(function()
				local captured = utility:KeyPressed()
				local picked = captured.UserInputType == Enum.UserInputType.Keyboard and captured.KeyCode or captured.UserInputType
				if picked == Enum.KeyCode.Escape then picked = nil end
				if keybind.Parent then
					self:updateKeybind(keybind, nil, picked)
					if changedCallback then changedCallback(picked, function(...) self:updateKeybind(keybind, ...) end) end
				end
				animate()
				isCapturing = false
			end)
		end)
		
		return keybind
	end
	
	function section:addColorPicker(title, default, callback)
		local colorpicker = utility:Create("ImageButton", {
			Name = "ColorPicker",
			Parent = self.container,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 30),
			ZIndex = 2,
			Image = "rbxassetid://5028857472",
			ImageColor3 = themes.DarkContrast,
			ScaleType = Enum.ScaleType.Slice,
			SliceCenter = Rect.new(2, 2, 298, 298)
		},{
			utility:Create("TextLabel", {
				Name = "Title",
				AnchorPoint = Vector2.new(0, 0.5),
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 10, 0.5, 1),
				Size = UDim2.new(0.5, 0, 1, 0),
				ZIndex = 3,
				Font = Enum.Font.Gotham,
				Text = title,
				TextColor3 = themes.TextColor,
				TextSize = 12,
				TextTransparency = 0.10000000149012,
				TextXAlignment = Enum.TextXAlignment.Left
			}),
			utility:Create("ImageButton", {
				Name = "Button",
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Position = UDim2.new(1, -50, 0.5, -7),
				Size = UDim2.new(0, 40, 0, 14),
				ZIndex = 2,
				Image = "rbxassetid://5028857472",
				ImageColor3 = Color3.fromRGB(255, 255, 255),
				ScaleType = Enum.ScaleType.Slice,
				SliceCenter = Rect.new(2, 2, 298, 298)
			})
		})
		
		local tab = utility:Create("ImageLabel", {
			Name = "ColorPicker",
			Parent = self.page.library.container,
			BackgroundTransparency = 1,
			Position = UDim2.new(0.75, 0, 0.400000006, 0),
			Selectable = true,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.new(0, 220, 0, 220),
			Image = "rbxassetid://5028857472",
			ImageColor3 = themes.Background,
			ScaleType = Enum.ScaleType.Slice,
			SliceCenter = Rect.new(2, 2, 298, 298),
			Visible = false,
		}, {
			utility:Create("ImageLabel", {
				Name = "Glow",
				BackgroundTransparency = 1,
				Position = UDim2.new(0, -15, 0, -15),
				Size = UDim2.new(1, 30, 1, 30),
				ZIndex = 0,
				Image = "rbxassetid://5028857084",
				ImageColor3 = themes.Glow,
				ScaleType = Enum.ScaleType.Slice,
				SliceCenter = Rect.new(22, 22, 278, 278)
			}),
			utility:Create("TextLabel", {
				Name = "Title",
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 10, 0, 8),
				Size = UDim2.new(1, -40, 0, 16),
				ZIndex = 2,
				Font = Enum.Font.GothamSemibold,
				Text = title,
				TextColor3 = themes.TextColor,
				TextSize = 14,
				TextXAlignment = Enum.TextXAlignment.Left
			}),
			utility:Create("ImageButton", {
				Name = "Close",
				BackgroundTransparency = 1,
				Position = UDim2.new(1, -26, 0, 8),
				Size = UDim2.new(0, 16, 0, 16),
				ZIndex = 2,
				Image = "rbxassetid://5012538583",
				ImageColor3 = themes.TextColor
			}), 
			utility:Create("Frame", {
				Name = "Container",
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 8, 0, 32),
				Size = UDim2.new(1, -18, 1, -40)
			}, {
				utility:Create("UIListLayout", {
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, 6)
				}),
				utility:Create("ImageButton", {
					Name = "Canvas",
					BackgroundTransparency = 1,
					BorderColor3 = themes.LightContrast,
					Size = UDim2.new(1, 0, 0, 88),
					AutoButtonColor = false,
					Image = "rbxassetid://5108535320",
					ImageColor3 = Color3.fromRGB(255, 0, 0),
					ScaleType = Enum.ScaleType.Slice,
					SliceCenter = Rect.new(2, 2, 298, 298)
				}, {
					utility:Create("ImageLabel", {
						Name = "White_Overlay",
						BackgroundTransparency = 1,
						Size = UDim2.new(1, 0, 0, 60),
						Image = "rbxassetid://5107152351",
						SliceCenter = Rect.new(2, 2, 298, 298)
					}),
					utility:Create("ImageLabel", {
						Name = "Black_Overlay",
						BackgroundTransparency = 1,
						Size = UDim2.new(1, 0, 0, 60),
						Image = "rbxassetid://5107152095",
						SliceCenter = Rect.new(2, 2, 298, 298)
					}),
					utility:Create("ImageLabel", {
						Name = "Cursor",
						BackgroundColor3 = themes.TextColor,
						AnchorPoint = Vector2.new(0.5, 0.5),
						BackgroundTransparency = 1.000,
						Size = UDim2.new(0, 10, 0, 10),
						Position = UDim2.new(0, 0, 0, 0),
						Image = "rbxassetid://5100115962",
						SliceCenter = Rect.new(2, 2, 298, 298)
					})
				}),
				utility:Create("ImageButton", {
					Name = "Color",
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					Position = UDim2.new(0, 0, 0, 4),
					Selectable = false,
					Size = UDim2.new(1, 0, 0, 16),
					ZIndex = 2,
					AutoButtonColor = false,
					Image = "rbxassetid://5028857472",
					ScaleType = Enum.ScaleType.Slice,
					SliceCenter = Rect.new(2, 2, 298, 298)
				}, {
					utility:Create("Frame", {
						Name = "Select",
						BackgroundColor3 = themes.TextColor,
						BorderSizePixel = 1,
						Position = UDim2.new(1, 0, 0, 0),
						Size = UDim2.new(0, 2, 1, 0),
						ZIndex = 2
					}),
					utility:Create("UIGradient", {
						Color = ColorSequence.new({
							ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 0, 0)), 
							ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)), 
							ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 255, 0)), 
							ColorSequenceKeypoint.new(0.50, Color3.fromRGB(0, 255, 255)), 
							ColorSequenceKeypoint.new(0.66, Color3.fromRGB(0, 0, 255)), 
							ColorSequenceKeypoint.new(0.82, Color3.fromRGB(255, 0, 255)), 
							ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 0, 0))
						})
					})
				}),
				utility:Create("Frame", {
					Name = "Inputs",
					BackgroundTransparency = 1,
					Position = UDim2.new(0, 10, 0, 158),
					Size = UDim2.new(1, 0, 0, 20)
				}, {
					utility:Create("UIListLayout", {
						FillDirection = Enum.FillDirection.Horizontal,
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = UDim.new(0, 6)
					}),
					utility:Create("ImageLabel", {
						Name = "R",
						BackgroundTransparency = 1,
						BorderSizePixel = 0,
						Size = UDim2.new(0.305, 0, 1, 0),
						ZIndex = 2,
						Image = "rbxassetid://5028857472",
						ImageColor3 = themes.DarkContrast,
						ScaleType = Enum.ScaleType.Slice,
						SliceCenter = Rect.new(2, 2, 298, 298)
					}, {
						utility:Create("TextLabel", {
							Name = "Text",
							BackgroundTransparency = 1,
							Size = UDim2.new(0.400000006, 0, 1, 0),
							ZIndex = 2,
							Font = Enum.Font.Gotham,
							Text = "R:",
							TextColor3 = themes.TextColor,
							TextSize = 10.000
						}),
						utility:Create("TextBox", {
							Name = "Textbox",
							BackgroundTransparency = 1,
							Position = UDim2.new(0.300000012, 0, 0, 0),
							Size = UDim2.new(0.600000024, 0, 1, 0),
							ZIndex = 2,
							Font = Enum.Font.Gotham,
							PlaceholderColor3 = themes.DarkContrast,
							Text = "255",
							TextColor3 = themes.TextColor,
							TextSize = 10.000
						})
					}),
					utility:Create("ImageLabel", {
						Name = "G",
						BackgroundTransparency = 1,
						BorderSizePixel = 0,
						Size = UDim2.new(0.305, 0, 1, 0),
						ZIndex = 2,
						Image = "rbxassetid://5028857472",
						ImageColor3 = themes.DarkContrast,
						ScaleType = Enum.ScaleType.Slice,
						SliceCenter = Rect.new(2, 2, 298, 298)
					}, {
						utility:Create("TextLabel", {
							Name = "Text",
							BackgroundTransparency = 1,
							ZIndex = 2,
							Size = UDim2.new(0.400000006, 0, 1, 0),
							Font = Enum.Font.Gotham,
							Text = "G:",
							TextColor3 = themes.TextColor,
							TextSize = 10.000
						}),
						utility:Create("TextBox", {
							Name = "Textbox",
							BackgroundTransparency = 1,
							Position = UDim2.new(0.300000012, 0, 0, 0),
							Size = UDim2.new(0.600000024, 0, 1, 0),
							ZIndex = 2,
							Font = Enum.Font.Gotham,
							Text = "255",
							TextColor3 = themes.TextColor,
							TextSize = 10.000
						})
					}),
					utility:Create("ImageLabel", {
						Name = "B",
						BackgroundTransparency = 1,
						BorderSizePixel = 0,
						Size = UDim2.new(0.305, 0, 1, 0),
						ZIndex = 2,
						Image = "rbxassetid://5028857472",
						ImageColor3 = themes.DarkContrast,
						ScaleType = Enum.ScaleType.Slice,
						SliceCenter = Rect.new(2, 2, 298, 298)
					}, {
						utility:Create("TextLabel", {
							Name = "Text",
							BackgroundTransparency = 1,
							Size = UDim2.new(0.400000006, 0, 1, 0),
							ZIndex = 2,
							Font = Enum.Font.Gotham,
							Text = "B:",
							TextColor3 = themes.TextColor,
							TextSize = 10.000
						}),
						utility:Create("TextBox", {
							Name = "Textbox",
							BackgroundTransparency = 1,
							Position = UDim2.new(0.300000012, 0, 0, 0),
							Size = UDim2.new(0.600000024, 0, 1, 0),
							ZIndex = 2,
							Font = Enum.Font.Gotham,
							Text = "255",
							TextColor3 = themes.TextColor,
							TextSize = 10.000
						})
					}),
				}),
				utility:Create("ImageButton", {
					Name = "Button",
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					Size = UDim2.new(1, 0, 0, 20),
					ZIndex = 2,
					Image = "rbxassetid://5028857472",
					ImageColor3 = themes.DarkContrast,
					ScaleType = Enum.ScaleType.Slice,
					SliceCenter = Rect.new(2, 2, 298, 298)
				}, {
					utility:Create("TextLabel", {
						Name = "Text",
						BackgroundTransparency = 1,
						Size = UDim2.new(1, 0, 1, 0),
						ZIndex = 3,
						Font = Enum.Font.Gotham,
						Text = "Submit",
						TextColor3 = themes.TextColor,
						TextSize = 11.000
					})
				})
			})
		})
		
		local popupCorner = Instance.new("UICorner")
		popupCorner.CornerRadius = UDim.new(0, 16)
		popupCorner.Parent = tab
		local popupStroke = Instance.new("UIStroke")
		popupStroke.Color = Color3.fromRGB(170, 190, 220)
		popupStroke.Transparency = 0.72
		popupStroke.Thickness = 1
		popupStroke.Parent = tab
		for _, part in ipairs({tab.Container.Canvas, tab.Container.Color, tab.Container.Button, tab.Container.Inputs.R, tab.Container.Inputs.G, tab.Container.Inputs.B}) do
			if part and part:IsA("GuiObject") then
				local c = Instance.new("UICorner")
				c.CornerRadius = UDim.new(0, 7)
				c.Parent = part
			end
		end
		utility:DraggingEnabled(tab)
		local hueGradient = tab.Container.Color:FindFirstChildOfClass("UIGradient")
		if hueGradient then
			task.spawn(function()
				local phase = 0
				while tab.Parent do
					if tab.Visible then
						phase = (phase + 0.012) % 1
						hueGradient.Rotation = phase * 360
					end
					task.wait(0.16)
				end
			end)
		end
		table.insert(self.modules, colorpicker)
		local allowed = { [""] = true }
		local canvas = tab.Container.Canvas
		local color = tab.Container.Color
        local rgbMode = false
        local rgbModeButton = Instance.new("TextButton")
        rgbModeButton.Name = "RGBMode"
        rgbModeButton.Parent = tab
        rgbModeButton.BackgroundColor3 = Color3.fromRGB(48, 54, 68)
        rgbModeButton.BackgroundTransparency = 0.12
        rgbModeButton.BorderSizePixel = 0
        rgbModeButton.Position = UDim2.new(1, -62, 0, 6)
        rgbModeButton.Size = UDim2.new(0, 32, 0, 18)
        rgbModeButton.ZIndex = 4
        rgbModeButton.Font = Enum.Font.GothamSemibold
        rgbModeButton.Text = "RGB"
        rgbModeButton.TextSize = 9
        rgbModeButton.TextColor3 = Color3.fromRGB(235, 240, 250)
        local rgbModeCorner = Instance.new("UICorner")
        rgbModeCorner.CornerRadius = UDim.new(0, 6)
        rgbModeCorner.Parent = rgbModeButton
        rgbModeButton.MouseButton1Click:Connect(function()
            rgbMode = not rgbMode
            canvas.Visible = not rgbMode
            color.Visible = not rgbMode
            tab.Size = rgbMode and UDim2.new(0, 220, 0, 112) or UDim2.new(0, 220, 0, 220)
            rgbModeButton.BackgroundColor3 = rgbMode and Color3.fromRGB(65, 105, 150) or Color3.fromRGB(48, 54, 68)
        end)
		local canvasSize, canvasPosition = canvas.AbsoluteSize, canvas.AbsolutePosition
		local colorSize, colorPosition = color.AbsoluteSize, color.AbsolutePosition
		local draggingColor, draggingCanvas
		local color3 = default or Color3.fromRGB(255, 255, 255)
		local hue, sat, brightness = 0, 0, 1
		local rgb = { r = 255, g = 255, b = 255 }
		self.colorpickers[colorpicker] = {
			tab = tab,
			callback = function(prop, value)
				rgb[prop] = value
				hue, sat, brightness = Color3.toHSV(Color3.fromRGB(rgb.r, rgb.g, rgb.b))
			end
		}
		local userColorCallback = callback
		local applyColor = function(value)
			if userColorCallback then
				userColorCallback(value, function(...) self:updateColorPicker(colorpicker, ...) end)
			end
		end
		utility:DraggingEnded(function() draggingColor, draggingCanvas = false, false end)
		if default then
			self:updateColorPicker(colorpicker, nil, default)
			hue, sat, brightness = Color3.toHSV(default)
			default = Color3.fromHSV(hue, sat, brightness)
			for i, prop in pairs({"r", "g", "b"}) do rgb[prop] = default[prop:upper()] * 255 end
		end
		for i, container in pairs(tab.Container.Inputs:GetChildren()) do
			if container:IsA("ImageLabel") then
				local textbox = container.Textbox
				local focused
				textbox.Focused:Connect(function() focused = true end)
				textbox.FocusLost:Connect(function()
					focused = false
					if not tonumber(textbox.Text) then textbox.Text = math.floor(rgb[container.Name:lower()]) end
				end)
				textbox:GetPropertyChangedSignal("Text"):Connect(function()
					local text = textbox.Text
					if not allowed[text] and not tonumber(text) then textbox.Text = text:sub(1, #text - 1)
					elseif focused and not allowed[text] then
						rgb[container.Name:lower()] = math.clamp(tonumber(textbox.Text), 0, 255)
						local color3 = Color3.fromRGB(rgb.r, rgb.g, rgb.b)
						hue, sat, brightness = Color3.toHSV(color3)
						self:updateColorPicker(colorpicker, nil, color3)
						applyColor(color3)
					end
				end)
			end
		end
		canvas.MouseButton1Down:Connect(function()
			draggingCanvas = true
			while draggingCanvas do
				local x, y = mouse.X, mouse.Y
				sat = math.clamp((x - canvasPosition.X) / canvasSize.X, 0, 1)
				brightness = 1 - math.clamp((y - canvasPosition.Y) / canvasSize.Y, 0, 1)
				color3 = Color3.fromHSV(hue, sat, brightness)
				for i, prop in pairs({"r", "g", "b"}) do rgb[prop] = color3[prop:upper()] * 255 end
				self:updateColorPicker(colorpicker, nil, {hue, sat, brightness}) 
				utility:Tween(canvas.Cursor, {Position = UDim2.new(sat, 0, 1 - brightness, 0)}, 0.1) 
				applyColor(color3)
				utility:Wait()
			end
		end)
		color.MouseButton1Down:Connect(function()
			draggingColor = true
			while draggingColor do
				hue = 1 - math.clamp(1 - ((mouse.X - colorPosition.X) / colorSize.X), 0, 1)
				color3 = Color3.fromHSV(hue, sat, brightness)
				for i, prop in pairs({"r", "g", "b"}) do rgb[prop] = color3[prop:upper()] * 255 end
				local x = hue 
				self:updateColorPicker(colorpicker, nil, {hue, sat, brightness}) 
				utility:Tween(tab.Container.Color.Select, {Position = UDim2.new(x, 0, 0, 0)}, 0.1) 
				applyColor(color3)
				utility:Wait()
			end
		end)
		local button = colorpicker.Button
		local toggle, debounce, animate
		lastColor = Color3.fromHSV(hue, sat, brightness)
		animate = function(visible, overwrite)
			if overwrite then
				if not toggle then return end
				if debounce then while debounce do utility:Wait() end end
			elseif not overwrite then
				if debounce then return end
				if button.ImageTransparency == 0 then utility:Pop(button, 10) end
			end
			toggle = visible
			debounce = true
			if visible then
				if self.page.library.activePicker and self.page.library.activePicker ~= animate then self.page.library.activePicker(nil, true) end
				self.page.library.activePicker = animate
				lastColor = Color3.fromHSV(hue, sat, brightness)
				local x1, x2 = button.AbsoluteSize.X / 2, 220
				local px, py = button.AbsolutePosition.X, button.AbsolutePosition.Y
				tab.ClipsDescendants = true
				tab.Visible = true
				tab.Size = UDim2.new(0, 0, 0, 0)
				tab.Position = UDim2.new(0, x1 + x2 + px, 0, py)
				utility:Tween(tab, {Size = rgbMode and UDim2.new(0, 220, 0, 112) or UDim2.new(0, 220, 0, 220)}, 0.2)
				wait(0.2)
				tab.ClipsDescendants = false
				canvasSize, canvasPosition = canvas.AbsoluteSize, canvas.AbsolutePosition
				colorSize, colorPosition = color.AbsoluteSize, color.AbsolutePosition
			else
				utility:Tween(tab, {Size = UDim2.new(0, 0, 0, 0)}, 0.2)
				tab.ClipsDescendants = true
				wait(0.2)
				tab.Visible = false
			end
			debounce = false
		end
		local toggleTab = function() animate(not toggle) end
		button.MouseButton1Click:Connect(toggleTab)
		colorpicker.MouseButton1Click:Connect(toggleTab)
		tab.Container.Button.MouseButton1Click:Connect(function() animate() end)
		tab.Close.MouseButton1Click:Connect(function()
			self:updateColorPicker(colorpicker, nil, lastColor)
			animate()
		end)
		return colorpicker
	end
	
	function section:addSlider(title, default, min, max, callback)
		local slider = utility:Create("ImageButton", {
			Name = "Slider",
			Parent = self.container,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.new(0.292817682, 0, 0.299145311, 0),
			Size = UDim2.new(1, 0, 0, 50),
			ZIndex = 2,
			Image = "rbxassetid://5028857472",
			ImageColor3 = themes.DarkContrast,
			ScaleType = Enum.ScaleType.Slice,
			SliceCenter = Rect.new(2, 2, 298, 298)
		}, {
			utility:Create("TextLabel", {
				Name = "Title",
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 10, 0, 6),
				Size = UDim2.new(0.5, 0, 0, 16),
				ZIndex = 3,
				Font = Enum.Font.Gotham,
				Text = title,
				TextColor3 = themes.TextColor,
				TextSize = 12,
				TextTransparency = 0.10000000149012,
				TextXAlignment = Enum.TextXAlignment.Left
			}),
			utility:Create("TextBox", {
				Name = "TextBox",
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Position = UDim2.new(1, -30, 0, 6),
				Size = UDim2.new(0, 20, 0, 16),
				ZIndex = 3,
				Font = Enum.Font.GothamSemibold,
				Text = default or min,
				TextColor3 = themes.TextColor,
				TextSize = 12,
				TextXAlignment = Enum.TextXAlignment.Right
			}),
			utility:Create("TextLabel", {
				Name = "Slider",
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 10, 0, 28),
				Size = UDim2.new(1, -20, 0, 16),
				ZIndex = 3,
				Text = "",
			}, {
				utility:Create("ImageLabel", {
					Name = "Bar",
					AnchorPoint = Vector2.new(0, 0.5),
					BackgroundTransparency = 1,
					Position = UDim2.new(0, 0, 0.5, 0),
					Size = UDim2.new(1, 0, 0, 4),
					ZIndex = 3,
					Image = "rbxassetid://5028857472",
					ImageColor3 = themes.LightContrast,
					ScaleType = Enum.ScaleType.Slice,
					SliceCenter = Rect.new(2, 2, 298, 298)
				}, {
					utility:Create("ImageLabel", {
						Name = "Fill",
						BackgroundTransparency = 1,
						Size = UDim2.new(0.8, 0, 1, 0),
						ZIndex = 3,
						Image = "rbxassetid://5028857472",
						ImageColor3 = themes.TextColor,
						ScaleType = Enum.ScaleType.Slice,
						SliceCenter = Rect.new(2, 2, 298, 298)
					}, {
						utility:Create("ImageLabel", {
							Name = "Circle",
							AnchorPoint = Vector2.new(0.5, 0.5),
							BackgroundTransparency = 1,
							ImageTransparency = 1.000,
							ImageColor3 = themes.TextColor,
							Position = UDim2.new(1, 0, 0.5, 0),
							Size = UDim2.new(0, 10, 0, 10),
							ZIndex = 3,
							Image = "rbxassetid://4608020054"
						})
					})
				})
			})
		})
		table.insert(self.modules, slider)
		local allowed = { [""] = true, ["-"] = true }
		local textbox = slider.TextBox
		local circle = slider.Slider.Bar.Fill.Circle
		local value = default or min
		local dragging, last
		local function callCallback(newValue)
			if callback then
				callback(newValue, function(...) self:updateSlider(slider, ...) end)
			end
		end
		self:updateSlider(slider, nil, value, min, max)
		utility:DraggingEnded(function() dragging = false end)
		slider.MouseButton1Down:Connect(function()
            if dragging then return end
			dragging = true
            utility:Tween(circle, {BackgroundTransparency = 0.30}, 0.1)
			while dragging and slider.Parent do
                local previous = value
				value = self:updateSlider(slider, nil, nil, min, max, value)
                if value ~= previous then callCallback(value) end
				run.RenderStepped:Wait()
			end
			utility:Tween(circle, {BackgroundTransparency = 0.55}, 0.15)
		end)
		textbox.FocusLost:Connect(function()
			if not tonumber(textbox.Text) then
				value = self:updateSlider(slider, nil, default or min, min, max)
				callCallback(value)
			end
		end)
		textbox:GetPropertyChangedSignal("Text"):Connect(function()
			local text = textbox.Text
			if not allowed[text] and not tonumber(text) then
				textbox.Text = text:sub(1, #text - 1)
			elseif not allowed[text] then
				value = self:updateSlider(slider, nil, tonumber(text) or value, min, max)
				callCallback(value)
			end
		end)
		return slider
	end
	
	function section:addDropdown(title, list, defaultOrCallback, callbackOrNil)
        -- Backward compatible: (title, list, callback) and (title, list, default, callback).
        local defaultValue, callback
        if type(defaultOrCallback) == "function" then
            callback = defaultOrCallback
        else
            defaultValue = defaultOrCallback
            callback = callbackOrNil
        end
		local dropdown = utility:Create("Frame", {
			Name = "Dropdown",
			Parent = self.container,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 30),
			ClipsDescendants = true
		}, {
			utility:Create("UIListLayout", {
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 4)
			}),
			utility:Create("ImageLabel", {
				Name = "Search",
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 30),
				ZIndex = 2,
				Image = "rbxassetid://5028857472",
				ImageColor3 = themes.DarkContrast,
				ScaleType = Enum.ScaleType.Slice,
				SliceCenter = Rect.new(2, 2, 298, 298)
			}, {
				utility:Create("TextBox", {
					Name = "TextBox",
					AnchorPoint = Vector2.new(0, 0.5),
					BackgroundTransparency = 1,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Position = UDim2.new(0, 10, 0.5, 1),
					Size = UDim2.new(1, -42, 1, 0),
					ZIndex = 3,
					Font = Enum.Font.Gotham,
					Text = title,
					TextColor3 = themes.TextColor,
					TextSize = 12,
					TextTransparency = 0.10000000149012,
					TextXAlignment = Enum.TextXAlignment.Left
				}),
				utility:Create("ImageButton", {
					Name = "Button",
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					Position = UDim2.new(1, -28, 0.5, -9),
					Size = UDim2.new(0, 18, 0, 18),
					ZIndex = 3,
					Image = "rbxassetid://5012539403",
					ImageColor3 = themes.TextColor,
					SliceCenter = Rect.new(2, 2, 298, 298)
				})
			}),
			utility:Create("ImageLabel", {
				Name = "List",
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 1, -34),
				ZIndex = 2,
				Image = "rbxassetid://5028857472",
				ImageColor3 = themes.Background,
				ScaleType = Enum.ScaleType.Slice,
				SliceCenter = Rect.new(2, 2, 298, 298)
			}, {
				utility:Create("ScrollingFrame", {
					Name = "Frame",
					Active = true,
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					Position = UDim2.new(0, 4, 0, 4),
					Size = UDim2.new(1, -8, 1, -8),
					CanvasPosition = Vector2.new(0, 28),
					CanvasSize = UDim2.new(0, 0, 0, 120),
					ZIndex = 2,
					ScrollBarThickness = 3,
					ScrollBarImageColor3 = themes.DarkContrast
				}, {
					utility:Create("UIListLayout", {
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = UDim.new(0, 4)
					})
				})
			})
		})
		table.insert(self.modules, dropdown)
		local search = dropdown.Search
		search.TextBox.Size = UDim2.new(1, -166, 1, 0)
		search.BackgroundColor3 = Color3.fromRGB(42, 46, 58)
		search.BackgroundTransparency = 0.16
		local shellCorner = Instance.new("UICorner"); shellCorner.CornerRadius = UDim.new(0, 12); shellCorner.Parent = search
		local shellStroke = Instance.new("UIStroke"); shellStroke.Color = Color3.fromRGB(155, 170, 195); shellStroke.Transparency = 0.78; shellStroke.Parent = search
		dropdown.List.BackgroundColor3 = Color3.fromRGB(34, 38, 48)
		dropdown.List.BackgroundTransparency = 0.12
		local listCorner = Instance.new("UICorner"); listCorner.CornerRadius = UDim.new(0, 12); listCorner.Parent = dropdown.List
		local listStroke = Instance.new("UIStroke"); listStroke.Color = Color3.fromRGB(155, 170, 195); listStroke.Transparency = 0.8; listStroke.Parent = dropdown.List
		local selectedValue = utility:Create("TextLabel", {
			Name = "SelectedValue", Parent = search, BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -48, 0.5, 0),
			Size = UDim2.new(0, 112, 0, 20), Font = Enum.Font.GothamSemibold,
			Text = "Chưa chọn", TextColor3 = Color3.fromRGB(160, 165, 180),
			TextSize = 10, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 4
		})
		local focused
		list = list or {}
		local allOptions = table.clone(list)
        if defaultValue ~= nil then
            selectedValue.Text = tostring(defaultValue)
            selectedValue.TextColor3 = themes.TextColor
        elseif list[1] ~= nil then
            selectedValue.Text = tostring(list[1])
        end
		search.Button.MouseButton1Click:Connect(function()
			if search.Button.Rotation == 0 then self:updateDropdown(dropdown, nil, list, callback)
			else self:updateDropdown(dropdown, nil, nil, callback) end
		end)
		search.TextBox.Focused:Connect(function()
			if search.Button.Rotation == 0 then self:updateDropdown(dropdown, nil, list, callback) end
			focused = true
		end)
		search.TextBox.FocusLost:Connect(function() focused = false end)
		search.TextBox:GetPropertyChangedSignal("Text"):Connect(function()
			if focused then
				local filtered = utility:Sort(search.TextBox.Text, allOptions)
				self:updateDropdown(dropdown, nil, filtered, callback)
			end
		end)
		dropdown:GetPropertyChangedSignal("Size"):Connect(function() self:Resize() end)
		return dropdown
	end
	
	function library:SelectPage(page, toggle)
		if toggle and self.focusedPage == page then return end
		local button = page.button
		if toggle then
			button.Title.TextTransparency = 0
			button.Title.Font = Enum.Font.GothamSemibold
			if button:FindFirstChild("Icon") then button.Icon.ImageTransparency = 0 end
			local focusedPage = self.focusedPage
			self.focusedPage = page
			if focusedPage then self:SelectPage(focusedPage) end
			local existingSections = focusedPage and #focusedPage.sections or 0
			local sectionsRequired = #page.sections - existingSections
			page:Resize()
			for i, section in pairs(page.sections) do section.container.Parent.BackgroundTransparency = 0 end
			if sectionsRequired < 0 then
				for i = existingSections, #page.sections + 1, -1 do
					local section = focusedPage.sections[i].container.Parent
					utility:Tween(section, {BackgroundTransparency = 0.55}, 0.1)
				end
			end
			wait(0.1)
			page.container.Visible = true
			if focusedPage then focusedPage.container.Visible = false end
			if sectionsRequired > 0 then
				for i = existingSections + 1, #page.sections do
					local section = page.sections[i].container.Parent
					section.BackgroundTransparency = 0.55
					utility:Tween(section, {BackgroundTransparency = 0.30}, 0.05)
				end
			end
			wait(0.05)
			for i, section in pairs(page.sections) do
				utility:Tween(section.container.Title, {TextTransparency = 0}, 0.1)
				section:Resize(true)
				wait(0.05)
			end
			wait(0.05)
			page:Resize(true)
		else
			button.Title.Font = Enum.Font.Gotham
			button.Title.TextTransparency = 0.65
			if button:FindFirstChild("Icon") then button.Icon.ImageTransparency = 0.65 end
			for i, section in pairs(page.sections) do	
				utility:Tween(section.container.Parent, {Size = UDim2.new(1, -10, 0, 28)}, 0.1)
				utility:Tween(section.container.Title, {TextTransparency = 1}, 0.1)
			end
			wait(0.1)
			page.lastPosition = page.container.CanvasPosition.Y
			page:Resize()
		end
	end
	
	function page:Resize(scroll)
		local padding = 10
		local size = 0
		for i, section in pairs(self.sections) do size = size + section.container.Parent.AbsoluteSize.Y + padding end
		self.container.CanvasSize = UDim2.new(0, 0, 0, size)
		self.container.ScrollBarImageTransparency = (size > self.container.AbsoluteSize.Y) and 0 or 1
		if scroll then utility:Tween(self.container, {CanvasPosition = Vector2.new(0, self.lastPosition or 0)}, 0.2) end
	end
	
	function section:Resize(smooth)
		if self.page.library.focusedPage ~= self.page then return end
		local padding = 4
		local size = (4 * padding) + self.container.Title.AbsoluteSize.Y 
		for i, module in pairs(self.modules) do size = size + module.AbsoluteSize.Y + padding end
		if smooth then utility:Tween(self.container.Parent, {Size = UDim2.new(1, -10, 0, size)}, 0.05)
		else self.container.Parent.Size = UDim2.new(1, -10, 0, size) self.page:Resize() end
	end
	
	function section:getModule(info)
		if table.find(self.modules, info) then return info end
		for i, module in pairs(self.modules) do
			if (module:FindFirstChild("Title") or module:FindFirstChild("TextBox", true)).Text == info then return module end
		end
		error("No module found under "..tostring(info))
	end
	
	function section:updateButton(button, title)
		button = self:getModule(button)
		button.Title.Text = title
	end
	
	function section:updateToggle(toggle, title, value)
		toggle = self:getModule(toggle)
		local position = {In = UDim2.new(0, 2, 0.5, -6), Out = UDim2.new(0, 20, 0.5, -6)}
		local frame = toggle.Button.Frame
		value = value and "Out" or "In"
		if title then toggle.Title.Text = title end
		utility:Tween(frame, {Size = UDim2.new(1, -22, 1, -9), Position = position[value] + UDim2.new(0, 0, 0, 2.5)}, 0.2)
		wait(0.1)
		utility:Tween(frame, {Size = UDim2.new(1, -22, 1, -4), Position = position[value]}, 0.1)
	end
	
	function section:updateTextbox(textbox, title, value)
		textbox = self:getModule(textbox)
		if title then textbox.Title.Text = title end
		if value then textbox.Button.Textbox.Text = value end
	end
	
	function section:updateKeybind(keybind, title, key)
		keybind = self:getModule(keybind)
		local text = keybind.Button.Text
		local bind = self.binds[keybind]
		if title then keybind.Title.Text = title end
		if bind.connection then bind.connection = bind.connection:UnBind() end
		if key then
			self.binds[keybind].connection = utility:BindToKey(key, bind.callback)
			text.Text = key.Name
		else
			text.Text = "None"
		end
		local owner = self.page.library
		if owner.boundKeys then
			for _, item in ipairs(owner.boundKeys) do
				if item.title == keybind.Title.Text then item.key = key and key.Name or "None" end
			end
			if owner.refreshBoundKeys then owner.refreshBoundKeys() end
		end
	end
	
	function section:updateColorPicker(colorpicker, title, color)
		colorpicker = self:getModule(colorpicker)
		local picker = self.colorpickers[colorpicker]
		local tab = picker.tab
		local callback = picker.callback
		if title then colorpicker.Title.Text = title tab.Title.Text = title end
		local color3
		local hue, sat, brightness
		if type(color) == "table" then hue, sat, brightness = unpack(color) color3 = Color3.fromHSV(hue, sat, brightness)
		else color3 = color hue, sat, brightness = Color3.toHSV(color3) end
		utility:Tween(colorpicker.Button, {ImageColor3 = color3}, 0.5)
		utility:Tween(tab.Container.Color.Select, {Position = UDim2.new(hue, 0, 0, 0)}, 0.1)
		utility:Tween(tab.Container.Canvas, {ImageColor3 = Color3.fromHSV(hue, 1, 1)}, 0.5)
		utility:Tween(tab.Container.Canvas.Cursor, {Position = UDim2.new(sat, 0, 1 - brightness)}, 0.5)
		for i, container in pairs(tab.Container.Inputs:GetChildren()) do
			if container:IsA("ImageLabel") then
				local value = math.clamp(color3[container.Name:lower()], 0, 1) * 255
				container.Textbox.Text = math.floor(value)
			end
		end
	end
	
	function section:updateSlider(slider, title, value, min, max, lvalue)
		slider = self:getModule(slider)
		if title then slider.Title.Text = title end
		local bar = slider.Slider.Bar
		local percent = bar.AbsoluteSize.X > 0 and (mouse.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X or 0
		if value then percent = (max ~= min) and ((value - min) / (max - min)) or 0 end
		percent = math.clamp(percent, 0, 1)
		value = value or math.floor(min + (max - min) * percent)
		slider.TextBox.Text = value
		utility:Tween(bar.Fill, {Size = UDim2.new(percent, 0, 1, 0)}, 0.1)
		if value ~= lvalue and slider.ImageTransparency == 0 then utility:Pop(slider, 10) end
		return value
	end
	
	function section:updateDropdown(dropdown, title, list, callback)
		dropdown = self:getModule(dropdown)
		if title then dropdown.Search.TextBox.Text = title end
		local entries = 0
		utility:Pop(dropdown.Search, 10)
		for i, button in pairs(dropdown.List.Frame:GetChildren()) do
			if button:IsA("ImageButton") then button:Destroy() end
		end
		for i, value in pairs(list or {}) do
			local button = utility:Create("ImageButton", {
				Parent = dropdown.List.Frame,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 30),
				ZIndex = 2,
				Image = "rbxassetid://5028857472",
				ImageColor3 = themes.DarkContrast,
				ScaleType = Enum.ScaleType.Slice,
				SliceCenter = Rect.new(2, 2, 298, 298)
			}, {
				utility:Create("TextLabel", {
					BackgroundTransparency = 1,
					Position = UDim2.new(0, 10, 0, 0),
					Size = UDim2.new(1, -10, 1, 0),
					ZIndex = 3,
					Font = Enum.Font.Gotham,
					Text = value,
					TextColor3 = themes.TextColor,
					TextSize = 12,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTransparency = 0.10000000149012
				})
			})
			local optionCorner = Instance.new("UICorner"); optionCorner.CornerRadius = UDim.new(0, 8); optionCorner.Parent = button
			button.MouseButton1Click:Connect(function()
				local selectedValue = dropdown.Search:FindFirstChild("SelectedValue")
				local featureTitle = dropdown.Search.TextBox.Text
				if selectedValue then selectedValue.Text = tostring(value); selectedValue.TextColor3 = themes.TextColor end
				-- Close the option list without rebuilding it or firing the callback twice.
				for _, option in ipairs(dropdown.List.Frame:GetChildren()) do
					if option:IsA("ImageButton") then option:Destroy() end
				end
				dropdown.List.Frame.CanvasSize = UDim2.new(0, 0, 0, 0)
				utility:Tween(dropdown, {Size = UDim2.new(1, 0, 0, 30)}, 0.18)
				utility:Tween(dropdown.Search.Button, {Rotation = 0}, 0.18)
				if callback then task.spawn(function() callback(value, function(...) self:updateDropdown(dropdown, ...) end) end) end
				local libraryObject = self.page.library
				if libraryObject.Notify then libraryObject:Notify("Đã chọn", tostring(featureTitle) .. ": " .. tostring(value)) end
			end)
			entries = entries + 1
		end
		local frame = dropdown.List.Frame
		utility:Tween(dropdown, {Size = UDim2.new(1, 0, 0, (entries == 0 and 30) or math.clamp(entries, 0, 3) * 34 + 38)}, 0.3)
		utility:Tween(dropdown.Search.Button, {Rotation = list and 180 or 0}, 0.3)
		if entries > 3 then
			for i, button in pairs(dropdown.List.Frame:GetChildren()) do
				if button:IsA("ImageButton") then button.Size = UDim2.new(1, -6, 0, 30) end
			end
			frame.CanvasSize = UDim2.new(0, 0, 0, (entries * 34) - 4)
			frame.ScrollBarImageTransparency = 0
		else
			frame.CanvasSize = UDim2.new(0, 0, 0, 0)
			frame.ScrollBarImageTransparency = 1
		end
	end
end

print("dino was here :\)")
return library
