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
		self.keybinds = {}
		self.ended = {}
		local function dispatch(key)
			local list = self.keybinds[key]
			if list then
				for _, callback in ipairs(list) do
					task.spawn(callback)
				end
			end
		end
		input.InputBegan:Connect(function(key, processed)
			if processed and key.UserInputType == Enum.UserInputType.Keyboard then return end
			if key.UserInputType == Enum.UserInputType.Keyboard then
				dispatch(key.KeyCode)
			else
				dispatch(key.UserInputType)
			end
		end)
		input.InputEnded:Connect(function(key)
			if key.UserInputType == Enum.UserInputType.MouseButton1 or key.UserInputType == Enum.UserInputType.MouseButton2 then
				for _, callback in ipairs(self.ended) do task.spawn(callback) end
			end
		end)
	end

	function utility:BindToKey(key, callback)
		self.keybinds[key] = self.keybinds[key] or {}
		table.insert(self.keybinds[key], callback)
		local active = true
		return {
			UnBind = function()
				if not active then return end
				active = false
				local list = self.keybinds[key]
				if list then
					for i = #list, 1, -1 do
						if list[i] == callback then table.remove(list, i) end
					end
					if #list == 0 then self.keybinds[key] = nil end
				end
			end
		}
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
			utility:Create("ImageLabel", { -- Floating Bar Base
				Name = "Main",
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 0.95, 0), 
				Size = UDim2.new(0, 460, 0, 320),
				Image = "rbxassetid://4641149554",
				ImageColor3 = themes.Background,
				ScaleType = Enum.ScaleType.Slice,
				SliceCenter = Rect.new(4, 4, 296, 296)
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
					SliceCenter = Rect.new(24, 24, 276, 276)
				}),
				-- Floating Tab Bar at the bottom
				utility:Create("ImageLabel", {
					Name = "Tabs",
					BackgroundTransparency = 1,
					ClipsDescendants = true,
					AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.new(0.5, 0, 1, -10),
					Size = UDim2.new(0, 400, 0, 40),
					ZIndex = 3,
					Image = "rbxassetid://5012534273",
					ImageColor3 = themes.DarkContrast,
					ScaleType = Enum.ScaleType.Slice,
					SliceCenter = Rect.new(4, 4, 296, 296)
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
				utility:Create("ImageLabel", {
					Name = "TopBar",
					BackgroundTransparency = 1,
					ClipsDescendants = true,
					Size = UDim2.new(1, 0, 0, 38),
					ZIndex = 5,
					Image = "rbxassetid://4595286933",
					ImageColor3 = themes.Accent,
					ScaleType = Enum.ScaleType.Slice,
					SliceCenter = Rect.new(4, 4, 296, 296)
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

		-- Rounded floating status bar, kept separate from the main window.
		local floating = utility:Create("Frame", {
			Name = "FloatingBar", Parent = container, AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 12), Size = UDim2.new(0, 390, 0, 38),
			BackgroundColor3 = Color3.fromRGB(28, 30, 38), BackgroundTransparency = 0.16, BorderSizePixel = 0,
			ZIndex = 20, Active = true
		})
		round(floating, 18); stroke(floating, Color3.fromRGB(100, 105, 125), 0.25)
		utility:Create("TextLabel", {
			Name = "Account", Parent = floating, BackgroundTransparency = 1,
			Position = UDim2.new(0, 14, 0, 0), Size = UDim2.new(0, 132, 1, 0),
			Font = Enum.Font.GothamSemibold, Text = player.DisplayName .. "  (@" .. player.Name .. ")",
			TextColor3 = Color3.fromRGB(245, 245, 250), TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 21
		})
		local status = utility:Create("TextLabel", {
			Name = "Status", Parent = floating, BackgroundTransparency = 1,
			Position = UDim2.new(0, 140, 0, 0), Size = UDim2.new(0, 104, 1, 0),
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
		local closeButton = circleButton("Close", Color3.fromRGB(245, 75, 82), 248, "×")
		local hideButton = circleButton("Hide", Color3.fromRGB(250, 190, 65), 276, "−")
		local expandButton = circleButton("Expand", Color3.fromRGB(70, 205, 125), 304, "+")
		local bindsButton = circleButton("BindsToggle", Color3.fromRGB(95, 155, 245), 332, "⌄")
		local bindsPanel = utility:Create("Frame", {
			Name = "BoundKeysPanel", Parent = container, BackgroundColor3 = Color3.fromRGB(22, 23, 29),
			BorderSizePixel = 0, Position = UDim2.new(0.5, -195, 0, 56), Size = UDim2.new(0, 390, 0, 0),
			ClipsDescendants = true, Visible = false, ZIndex = 19
		})
		round(bindsPanel, 12); stroke(bindsPanel, Color3.fromRGB(100, 105, 125), 0.35)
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
		closeButton.MouseButton1Click:Connect(function()
			utility:Tween(floating, {BackgroundTransparency = 1}, 0.15)
			container:Destroy()
		end)
		hideButton.MouseButton1Click:Connect(function()
			main.Visible = false
			expandButton.Visible = true
		end)
		expandButton.MouseButton1Click:Connect(function()
			main.Visible = true
			utility:Tween(main, {Size = UDim2.new(0, 460, 0, 320)}, 0.22)
			expandButton.Visible = false
		end)
		expandButton.Visible = false
		utility:DraggingEnabled(floating, floating)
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

		local instance = setmetatable({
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
			Position = UDim2.new(0, 10, 0, 44),
			Size = UDim2.new(1, -20, 1, -86), -- Compact content area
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
		local container = utility:Create("ImageLabel", {
			Name = title,
			Parent = page.container,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -10, 0, 28),
			ZIndex = 2,
			Image = "rbxassetid://5028857472",
			ImageColor3 = themes.LightContrast,
			ScaleType = Enum.ScaleType.Slice,
			SliceCenter = Rect.new(4, 4, 296, 296),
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
		
		local sectionCorner = Instance.new("UICorner"); sectionCorner.CornerRadius = UDim.new(0, 12); sectionCorner.Parent = container
		local sectionStroke = Instance.new("UIStroke"); sectionStroke.Color = Color3.fromRGB(70, 75, 90); sectionStroke.Transparency = 0.65; sectionStroke.Parent = container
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
		if self.toggling then return end
		self.toggling = true
		local container = self.container.Main
		local topbar = container.TopBar
		if self.position then
			utility:Tween(container, {Size = UDim2.new(0, 460, 0, 320), Position = self.position}, 0.2)
			wait(0.2)
			utility:Tween(topbar, {Size = UDim2.new(1, 0, 0, 38)}, 0.2)
			wait(0.2)
			container.ClipsDescendants = false
			self.position = nil
		else
			self.position = container.Position
			container.ClipsDescendants = true
			utility:Tween(topbar, {Size = UDim2.new(1, 0, 1, 0)}, 0.2)
			wait(0.2)
			utility:Tween(container, {Size = UDim2.new(0, 460, 0, 0), Position = self.position + UDim2.new(0, 0, 0, 320)}, 0.2)
			wait(0.2)
		end
		self.toggling = false
	end
	
	function library:Notify(title, text, callback)
		if self.activeNotification then
			self.activeNotification = self.activeNotification()
		end
		local notification = utility:Create("Frame", {
			Name = "Notification",
			Parent = self.container,
			BackgroundTransparency = 0.14,
			BackgroundColor3 = Color3.fromRGB(30, 32, 40),
			Size = UDim2.new(0, 200, 0, 60),
			ZIndex = 3,
			ClipsDescendants = true
		}, {
			utility:Create("ImageLabel", {
				Name = "Flash",
				Size = UDim2.new(1, 0, 1, 0),
				BackgroundTransparency = 1,
				Image = "rbxassetid://4641149554",
				ImageColor3 = themes.TextColor,
				ImageTransparency = 0.9,
				ZIndex = 5
			}),
			utility:Create("ImageLabel", {
				Name = "Glow",
				BackgroundTransparency = 1,
				Position = UDim2.new(0, -15, 0, -15),
				Size = UDim2.new(1, 30, 1, 30),
				ZIndex = 2,
				Image = "rbxassetid://5028857084",
				ImageColor3 = themes.Glow,
				ScaleType = Enum.ScaleType.Slice,
				SliceCenter = Rect.new(24, 24, 276, 276)
			}),
			utility:Create("TextLabel", {
				Name = "Title",
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 10, 0, 8),
				Size = UDim2.new(1, -40, 0, 16),
				ZIndex = 4,
				Font = Enum.Font.GothamSemibold,
				TextColor3 = themes.TextColor,
				TextSize = 14.000,
				TextXAlignment = Enum.TextXAlignment.Left
			}),
			utility:Create("TextLabel", {
				Name = "Text",
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 10, 1, -24),
				Size = UDim2.new(1, -40, 0, 16),
				ZIndex = 4,
				Font = Enum.Font.Gotham,
				TextColor3 = themes.TextColor,
				TextSize = 12.000,
				TextXAlignment = Enum.TextXAlignment.Left
			}),
			utility:Create("ImageButton", {
				Name = "Accept",
				BackgroundTransparency = 1,
				Position = UDim2.new(1, -26, 0, 8),
				Size = UDim2.new(0, 16, 0, 16),
				Image = "rbxassetid://5012538259",
				ImageColor3 = themes.TextColor,
				ZIndex = 4
			}),
			utility:Create("ImageButton", {
				Name = "Decline",
				BackgroundTransparency = 1,
				Position = UDim2.new(1, -26, 1, -24),
				Size = UDim2.new(0, 16, 0, 16),
				Image = "rbxassetid://5012538583",
				ImageColor3 = themes.TextColor,
				ZIndex = 4
			})
		})
		local notificationCorner = Instance.new("UICorner"); notificationCorner.CornerRadius = UDim.new(0, 14); notificationCorner.Parent = notification
		local notificationStroke = Instance.new("UIStroke"); notificationStroke.Color = Color3.fromRGB(170, 180, 205); notificationStroke.Transparency = 0.72; notificationStroke.Thickness = 1; notificationStroke.Parent = notification
		utility:DraggingEnabled(notification)
		title = title or "Notification"
		text = text or ""
		notification.Title.Text = title
		notification.Text.Text = text
		local padding = 10
		local textSize = game:GetService("TextService"):GetTextSize(text, 12, Enum.Font.Gotham, Vector2.new(math.huge, 16))
		notification.Position = library.lastNotification or UDim2.new(0, padding, 1, -(notification.AbsoluteSize.Y + padding))
		notification.Size = UDim2.new(0, 0, 0, 60)
		utility:Tween(notification, {Size = UDim2.new(0, textSize.X + 70, 0, 60)}, 0.2)
		wait(0.2)
		notification.ClipsDescendants = false
		utility:Tween(notification.Flash, {Size = UDim2.new(0, 0, 0, 60), Position = UDim2.new(1, 0, 0, 0)}, 0.2)
		local active = true
		local close = function()
			if not active then return end
			active = false
			notification.ClipsDescendants = true
			library.lastNotification = notification.Position
			notification.Flash.Position = UDim2.new(0, 0, 0, 0)
			utility:Tween(notification.Flash, {Size = UDim2.new(1, 0, 1, 0)}, 0.2)
			wait(0.2)
			utility:Tween(notification, {Size = UDim2.new(0, 0, 0, 60), Position = notification.Position + UDim2.new(0, textSize.X + 70, 0, 0)}, 0.2)
			wait(0.2)
			notification:Destroy()
		end
		self.activeNotification = close
		notification.Accept.MouseButton1Click:Connect(function()
			if not active then return end
			if callback then callback(true) end
			close()
		end)
		notification.Decline.MouseButton1Click:Connect(function()
			if not active then return end
			if callback then callback(false) end
			close()
		end)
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

	function section:addToggle(title, default, callback, keybindDefault, keybindCallback)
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
		local active = default == true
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
			local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 6); corner.Parent = keybindBtn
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
					bindConnection = utility:BindToKey(key, function()
						active = not active
						self:updateToggle(toggle, nil, active)
						if callback then callback(active, function(v) active = v == true; self:updateToggle(toggle, nil, active) end) end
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
		return toggle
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
			Size = UDim2.new(0, 162, 0, 169),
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
					Size = UDim2.new(1, 0, 0, 60),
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
					Size = UDim2.new(1, 0, 0, 16)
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
		
		utility:DraggingEnabled(tab)
		local hueGradient = tab.Container.Color:FindFirstChildOfClass("UIGradient")
		if hueGradient then
			task.spawn(function()
				local phase = 0
				while tab.Parent do
					phase = (phase + 0.004) % 1
					hueGradient.Rotation = phase * 360
					task.wait(0.03)
				end
			end)
		end
		table.insert(self.modules, colorpicker)
		local allowed = { [""] = true }
		local canvas = tab.Container.Canvas
		local color = tab.Container.Color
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
				local x1, x2 = button.AbsoluteSize.X / 2, 162
				local px, py = button.AbsolutePosition.X, button.AbsolutePosition.Y
				tab.ClipsDescendants = true
				tab.Visible = true
				tab.Size = UDim2.new(0, 0, 0, 0)
				tab.Position = UDim2.new(0, x1 + x2 + px, 0, py)
				utility:Tween(tab, {Size = UDim2.new(0, 162, 0, 169)}, 0.2)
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
		local callback = function(value)
			if callback then
				callback(value, function(...) self:updateSlider(slider, ...) end)
			end
		end
		self:updateSlider(slider, nil, value, min, max)
		utility:DraggingEnded(function() dragging = false end)
		slider.MouseButton1Down:Connect(function(input)
			dragging = true
			while dragging do
				utility:Tween(circle, {ImageTransparency = 0}, 0.1)
				value = self:updateSlider(slider, nil, nil, min, max, value)
				callback(value)
				utility:Wait()
			end
			wait(0.5)
			utility:Tween(circle, {ImageTransparency = 1}, 0.2)
		end)
		textbox.FocusLost:Connect(function()
			if not tonumber(textbox.Text) then
				value = self:updateSlider(slider, nil, default or min, min, max)
				callback(value)
			end
		end)
		textbox:GetPropertyChangedSignal("Text"):Connect(function()
			local text = textbox.Text
			if not allowed[text] and not tonumber(text) then
				textbox.Text = text:sub(1, #text - 1)
			elseif not allowed[text] then
				value = self:updateSlider(slider, nil, tonumber(text) or value, min, max)
				callback(value)
			end
		end)
		return slider
	end
	
	function section:addDropdown(title, list, callback)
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
		local shellCorner = Instance.new("UICorner"); shellCorner.CornerRadius = UDim.new(0, 10); shellCorner.Parent = search
		local listCorner = Instance.new("UICorner"); listCorner.CornerRadius = UDim.new(0, 10); listCorner.Parent = dropdown.List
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
			for i, section in pairs(page.sections) do section.container.Parent.ImageTransparency = 0 end
			if sectionsRequired < 0 then
				for i = existingSections, #page.sections + 1, -1 do
					local section = focusedPage.sections[i].container.Parent
					utility:Tween(section, {ImageTransparency = 1}, 0.1)
				end
			end
			wait(0.1)
			page.container.Visible = true
			if focusedPage then focusedPage.container.Visible = false end
			if sectionsRequired > 0 then
				for i = existingSections + 1, #page.sections do
					local section = page.sections[i].container.Parent
					section.ImageTransparency = 1
					utility:Tween(section, {ImageTransparency = 0}, 0.05)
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
		self.container.ScrollBarImageTransparency = size > self.container.AbsoluteSize.Y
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
				if selectedValue then selectedValue.Text = tostring(value); selectedValue.TextColor3 = themes.TextColor end
				if callback then
					callback(value, function(...) self:updateDropdown(dropdown, ...) end)
				end
				self:updateDropdown(dropdown, value, nil, callback)
				local libraryObject = self.page.library
				if libraryObject.Notify then libraryObject:Notify("Đã chọn", tostring(dropdown.Search.TextBox.Text) .. ": " .. tostring(value)) end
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
