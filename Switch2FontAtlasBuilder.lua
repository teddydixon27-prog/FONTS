-- Switch2 Font Atlas Builder
-- Roblox Studio plugin source.
-- 1. Upload Switch2.png to Roblox as an image and copy its asset ID.
-- 2. Paste the asset ID into this plugin.
-- 3. Drag a rectangle around each glyph, type its character, and click Add Glyph.
-- 4. Copy the generated ModuleScript source into a ModuleScript.

local toolbar = plugin:CreateToolbar("Switch2 Font")
local openButton = toolbar:CreateButton("Atlas Builder", "Open the Switch2 bitmap font atlas builder", "")
openButton.ClickableWhenViewportHidden = true

local widgetInfo = DockWidgetPluginGuiInfo.new(
    Enum.InitialDockState.Float,
    true,
    false,
    620,
    720,
    440,
    480
)

local widget = plugin:CreateDockWidgetPluginGui("Switch2FontAtlasBuilder", widgetInfo)
widget.Title = "Switch2 Font Atlas Builder"

local function make(className, properties, parent)
    local object = Instance.new(className)
    for property, value in pairs(properties) do
        object[property] = value
    end
    object.Parent = parent
    return object
end

local root = make("Frame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Color3.fromRGB(35, 35, 40),
    BorderSizePixel = 0,
}, widget)

local imageIdBox = make("TextBox", {
    Position = UDim2.fromOffset(10, 10),
    Size = UDim2.new(1, -20, 0, 32),
    PlaceholderText = "Roblox image ID (rbxassetid://...)",
    Text = "",
    ClearTextOnFocus = false,
    TextSize = 14,
    TextColor3 = Color3.new(1, 1, 1),
    BackgroundColor3 = Color3.fromRGB(55, 55, 63),
}, root)

local characterBox = make("TextBox", {
    Position = UDim2.fromOffset(10, 50),
    Size = UDim2.fromOffset(130, 32),
    PlaceholderText = "Character",
    Text = "",
    ClearTextOnFocus = false,
    TextSize = 16,
    TextColor3 = Color3.new(1, 1, 1),
    BackgroundColor3 = Color3.fromRGB(55, 55, 63),
}, root)

local function makeButton(text, x, width, color)
    return make("TextButton", {
        Position = UDim2.fromOffset(x, 50),
        Size = UDim2.fromOffset(width, 32),
        Text = text,
        TextSize = 14,
        TextColor3 = Color3.new(1, 1, 1),
        BackgroundColor3 = color,
        BorderSizePixel = 0,
    }, root)
end

local addButton = makeButton("Add Glyph", 150, 105, Color3.fromRGB(35, 125, 75))
local clearButton = makeButton("Clear", 265, 75, Color3.fromRGB(130, 65, 65))
local generateButton = makeButton("Generate", 350, 95, Color3.fromRGB(55, 95, 150))

local status = make("TextLabel", {
    Position = UDim2.fromOffset(10, 90),
    Size = UDim2.new(1, -20, 0, 28),
    BackgroundTransparency = 1,
    Text = "Paste the Roblox image ID, then drag around a character.",
    TextColor3 = Color3.fromRGB(225, 225, 225),
    TextSize = 13,
    TextXAlignment = Enum.TextXAlignment.Left,
}, root)

local preview = make("ImageLabel", {
    Position = UDim2.fromOffset(10, 122),
    Size = UDim2.new(1, -20, 0, 420),
    BackgroundColor3 = Color3.fromRGB(225, 225, 225),
    BorderColor3 = Color3.fromRGB(100, 100, 100),
    Image = "",
    ScaleType = Enum.ScaleType.Stretch,
}, root)

local selection = make("Frame", {
    BackgroundColor3 = Color3.fromRGB(35, 145, 255),
    BackgroundTransparency = 0.72,
    BorderColor3 = Color3.fromRGB(0, 90, 220),
    BorderSizePixel = 2,
    Visible = false,
    ZIndex = 5,
}, preview)

local output = make("TextBox", {
    Position = UDim2.fromOffset(10, 552),
    Size = UDim2.new(1, -20, 1, -562),
    BackgroundColor3 = Color3.fromRGB(20, 20, 24),
    TextColor3 = Color3.fromRGB(220, 240, 220),
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
    TextWrapped = false,
    ClearTextOnFocus = false,
    MultiLine = true,
    TextSize = 12,
    Font = Enum.Font.Code,
    Text = "-- Add glyphs, then click Generate.",
}, root)

local IMAGE_WIDTH = 314
local IMAGE_HEIGHT = 314
local glyphs = {}
local dragStart
local dragFinish
local isDragging = false

local function normalizedImageId()
    local value = imageIdBox.Text:gsub("%s+", "")
    if value == "" then
        return ""
    end
    if value:find("rbxassetid://", 1, true) then
        return value
    end
    return "rbxassetid://" .. value
end

local function updateImage()
    preview.Image = normalizedImageId()
end

imageIdBox.FocusLost:Connect(updateImage)

local function localPoint(input)
    local position = input.Position
    local origin = preview.AbsolutePosition
    local size = preview.AbsoluteSize
    return Vector2.new(
        math.clamp(position.X - origin.X, 0, size.X),
        math.clamp(position.Y - origin.Y, 0, size.Y)
    )
end

local function drawSelection(a, b)
    local left = math.min(a.X, b.X)
    local top = math.min(a.Y, b.Y)
    local right = math.max(a.X, b.X)
    local bottom = math.max(a.Y, b.Y)
    selection.Position = UDim2.fromOffset(left, top)
    selection.Size = UDim2.fromOffset(right - left, bottom - top)
    selection.Visible = true
end

preview.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragStart = localPoint(input)
        dragFinish = dragStart
        isDragging = true
        drawSelection(dragStart, dragFinish)
    end
end)

preview.InputChanged:Connect(function(input)
    if isDragging and input.UserInputType == Enum.UserInputType.MouseMovement then
        dragFinish = localPoint(input)
        drawSelection(dragStart, dragFinish)
    end
end)

game:GetService("UserInputService").InputChanged:Connect(function(input)
    if isDragging and input.UserInputType == Enum.UserInputType.MouseMovement then
        dragFinish = localPoint(input)
        drawSelection(dragStart, dragFinish)
    end
end)

game:GetService("UserInputService").InputEnded:Connect(function(input)
    if isDragging and input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragFinish = localPoint(input)
        drawSelection(dragStart, dragFinish)
        isDragging = false
    end
end)

local function selectedRectangle()
    if not dragStart or not dragFinish then
        return nil
    end

    local size = preview.AbsoluteSize
    if size.X <= 0 or size.Y <= 0 then
        return nil
    end

    local left = math.floor(math.min(dragStart.X, dragFinish.X) / size.X * IMAGE_WIDTH + 0.5)
    local top = math.floor(math.min(dragStart.Y, dragFinish.Y) / size.Y * IMAGE_HEIGHT + 0.5)
    local right = math.floor(math.max(dragStart.X, dragFinish.X) / size.X * IMAGE_WIDTH + 0.5)
    local bottom = math.floor(math.max(dragStart.Y, dragFinish.Y) / size.Y * IMAGE_HEIGHT + 0.5)

    left = math.clamp(left, 0, IMAGE_WIDTH)
    top = math.clamp(top, 0, IMAGE_HEIGHT)
    right = math.clamp(right, 0, IMAGE_WIDTH)
    bottom = math.clamp(bottom, 0, IMAGE_HEIGHT)

    return left, top, right - left, bottom - top
end

local function countGlyphs()
    local count = 0
    for _ in pairs(glyphs) do
        count += 1
    end
    return count
end

local function generateModule()
    local lines = {
        "-- Generated Switch2 bitmap font module",
        "local Font = {}",
        "Font.Image = " .. string.format("%q", normalizedImageId()),
        "Font.ImageSize = Vector2.new(314, 314)",
        "Font.Glyphs = {",
    }

    local characters = {}
    for character in pairs(glyphs) do
        table.insert(characters, character)
    end
    table.sort(characters)

    for _, character in ipairs(characters) do
        local glyph = glyphs[character]
        table.insert(lines, string.format(
            "    [%q] = {X=%d, Y=%d, W=%d, H=%d, Advance=%d},",
            character, glyph.X, glyph.Y, glyph.W, glyph.H, glyph.Advance
        ))
    end

    table.insert(lines, "}")
    table.insert(lines, "")
    table.insert(lines, "function Font.CreateText(parent, text, options)")
    table.insert(lines, "    options = options or {}")
    table.insert(lines, "    local height = options.Height or 32")
    table.insert(lines, "    local spacing = options.Spacing or 1")
    table.insert(lines, "    local color = options.Color or Color3.new(1, 1, 1)")
    table.insert(lines, "    local container = Instance.new('Frame')")
    table.insert(lines, "    container.Name = options.Name or 'BitmapText'")
    table.insert(lines, "    container.BackgroundTransparency = 1")
    table.insert(lines, "    container.BorderSizePixel = 0")
    table.insert(lines, "    container.Size = UDim2.fromOffset(0, height)")
    table.insert(lines, "    container.AutomaticSize = Enum.AutomaticSize.None")
    table.insert(lines, "    container.ClipsDescendants = false")
    table.insert(lines, "    container.Parent = parent")
    table.insert(lines, "    local x, y = 0, 0")
    table.insert(lines, "    local lineHeight = height")
    table.insert(lines, "    for _, codepoint in utf8.codes(text) do")
    table.insert(lines, "        local character = utf8.char(codepoint)")
    table.insert(lines, "        if character == '\\n' then")
    table.insert(lines, "            x = 0")
    table.insert(lines, "            y += lineHeight")
    table.insert(lines, "        elseif character == ' ' then")
    table.insert(lines, "            x += height * 0.35")
    table.insert(lines, "        else")
    table.insert(lines, "            local glyph = Font.Glyphs[character]")
    table.insert(lines, "            if glyph then")
    table.insert(lines, "                local scale = height / glyph.H")
    table.insert(lines, "                local width = glyph.W * scale")
    table.insert(lines, "                local image = Instance.new('ImageLabel')")
    table.insert(lines, "                image.Name = 'Glyph'")
    table.insert(lines, "                image.BackgroundTransparency = 1")
    table.insert(lines, "                image.BorderSizePixel = 0")
    table.insert(lines, "                image.Image = Font.Image")
    table.insert(lines, "                image.ImageRectOffset = Vector2.new(glyph.X, glyph.Y)")
    table.insert(lines, "                image.ImageRectSize = Vector2.new(glyph.W, glyph.H)")
    table.insert(lines, "                image.ImageColor3 = color")
    table.insert(lines, "                image.ScaleType = Enum.ScaleType.Stretch")
    table.insert(lines, "                image.Size = UDim2.fromOffset(width, height)")
    table.insert(lines, "                image.Position = UDim2.fromOffset(x, y)")
    table.insert(lines, "                image.Parent = container")
    table.insert(lines, "                x += (glyph.Advance or glyph.W) * scale + spacing")
    table.insert(lines, "            else")
    table.insert(lines, "                x += height * 0.35")
    table.insert(lines, "            end")
    table.insert(lines, "        end")
    table.insert(lines, "    end")
    table.insert(lines, "    container.Size = UDim2.fromOffset(math.max(x, 1), y + height)")
    table.insert(lines, "    return container")
    table.insert(lines, "end")
    table.insert(lines, "return Font")

    output.Text = table.concat(lines, "\n")
    status.Text = "Generated ModuleScript. Click the output and press Ctrl+A, Ctrl+C."
end

addButton.MouseButton1Click:Connect(function()
    local character = characterBox.Text
    if character == "" then
        status.Text = "Type the character represented by the selected glyph."
        return
    end

    local x, y, width, height = selectedRectangle()
    if not x or width < 1 or height < 1 then
        status.Text = "Drag a rectangle around a glyph first."
        return
    end

    glyphs[character] = {
        X = x,
        Y = y,
        W = width,
        H = height,
        Advance = width,
    }

    status.Text = string.format(
        "Saved %q  |  X:%d Y:%d W:%d H:%d  |  Total: %d glyphs",
        character, x, y, width, height, countGlyphs()
    )
    generateModule()
end)

clearButton.MouseButton1Click:Connect(function()
    glyphs = {}
    selection.Visible = false
    dragStart = nil
    dragFinish = nil
    status.Text = "Cleared the glyph map."
    output.Text = "-- Add glyphs, then click Generate."
end)

generateButton.MouseButton1Click:Connect(generateModule)

openButton.Click:Connect(function()
    widget.Enabled = not widget.Enabled
end)
