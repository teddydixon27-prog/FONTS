-- BitmapTextLabel
-- Converts an existing TextLabel to use a bitmap font atlas ModuleScript.
--
-- Usage:
-- local BitmapTextLabel = require(path.To.BitmapTextLabel)
-- local Switch2Font = require(path.To.GeneratedSwitch2Font)
-- local controller = BitmapTextLabel.Apply(script.Parent.TextLabel, Switch2Font)
--
-- The font module must contain:
-- Font.Image = "rbxassetid://..."
-- Font.Glyphs = {
--     ["A"] = {X=0, Y=0, W=12, H=16, Advance=13},
-- }
--
-- Generate the glyph map with Switch2FontAtlasBuilder.lua.
-- Call controller:Destroy() to restore the original TextLabel rendering.

local BitmapTextLabel = {}

local function getGlyph(font, character)
    return font.Glyphs[character]
end

local function getLineWidth(font, text, glyphHeight, spacing, spaceWidth)
    local width = 0
    for _, codepoint in utf8.codes(text) do
        local character = utf8.char(codepoint)
        if character == " " then
            width += spaceWidth
        else
            local glyph = getGlyph(font, character)
            if glyph then
                width += (glyph.Advance or glyph.W) * glyphHeight / glyph.H + spacing
            else
                width += spaceWidth
            end
        end
    end
    if width > 0 then
        width -= spacing
    end
    return width
end

local function splitLines(text)
    local lines = {}
    for line in (text .. "\n"):gmatch("(.-)\n") do
        table.insert(lines, line)
    end
    return lines
end

local function wrapLine(font, line, maxWidth, glyphHeight, spacing, spaceWidth)
    if maxWidth <= 0 or line == "" then
        return {line}
    end

    local result = {}
    local current = ""

    for word in line:gmatch("%S+") do
        local candidate = current == "" and word or (current .. " " .. word)
        if current ~= "" and getLineWidth(font, candidate, glyphHeight, spacing, spaceWidth) > maxWidth then
            table.insert(result, current)
            current = word
        else
            current = candidate
        end

        if getLineWidth(font, current, glyphHeight, spacing, spaceWidth) > maxWidth then
            local partial = ""
            for _, codepoint in utf8.codes(current) do
                local character = utf8.char(codepoint)
                local nextText = partial .. character
                if partial ~= "" and getLineWidth(font, nextText, glyphHeight, spacing, spaceWidth) > maxWidth then
                    table.insert(result, partial)
                    partial = character
                else
                    partial = nextText
                end
            end
            current = partial
        end
    end

    if current ~= "" or #result == 0 then
        table.insert(result, current)
    end

    return result
end

local function buildLines(font, text, maxWidth, glyphHeight, spacing, spaceWidth, wrap)
    local lines = {}
    for _, line in ipairs(splitLines(text)) do
        local wrapped = wrap and wrapLine(font, line, maxWidth, glyphHeight, spacing, spaceWidth) or {line}
        for _, wrappedLine in ipairs(wrapped) do
            table.insert(lines, wrappedLine)
        end
    end
    return lines
end

local function getHorizontalAlignment(textLabel)
    if textLabel.TextXAlignment == Enum.TextXAlignment.Center then
        return 0.5
    elseif textLabel.TextXAlignment == Enum.TextXAlignment.Right then
        return 1
    end
    return 0
end

local function render(controller)
    local label = controller.Label
    local font = controller.Font
    local options = controller.Options
    local canvas = controller.Canvas

    if not label.Parent or not canvas.Parent then
        return
    end

    for _, child in ipairs(canvas:GetChildren()) do
        child:Destroy()
    end

    canvas.Size = UDim2.fromScale(1, 1)

    local text = label.Text or ""
    local glyphHeight = options.Height or label.TextSize
    glyphHeight = math.max(1, glyphHeight)

    local spacing = options.Spacing
    if spacing == nil then
        spacing = math.max(0, math.floor(glyphHeight * 0.04))
    end

    local spaceWidth = options.SpaceWidth or glyphHeight * 0.35
    local lineSpacing = options.LineSpacing or 0
    local lineHeight = glyphHeight + lineSpacing
    local availableWidth = label.AbsoluteSize.X
    local wrap = options.Wrap
    if wrap == nil then
        wrap = label.TextWrapped
    end

    local lines = buildLines(
        font,
        text,
        availableWidth,
        glyphHeight,
        spacing,
        spaceWidth,
        wrap
    )

    local widths = {}
    local totalHeight = #lines * lineHeight
    for index, line in ipairs(lines) do
        widths[index] = getLineWidth(font, line, glyphHeight, spacing, spaceWidth)
    end

    local yOffset = 0
    if label.TextYAlignment == Enum.TextYAlignment.Center then
        yOffset = math.max(0, (label.AbsoluteSize.Y - totalHeight) / 2)
    elseif label.TextYAlignment == Enum.TextYAlignment.Bottom then
        yOffset = math.max(0, label.AbsoluteSize.Y - totalHeight)
    end

    local horizontalAlignment = getHorizontalAlignment(label)

    for lineIndex, line in ipairs(lines) do
        local lineWidth = widths[lineIndex]
        local xOffset = math.max(0, (availableWidth - lineWidth) * horizontalAlignment)
        local y = yOffset + (lineIndex - 1) * lineHeight

        for _, codepoint in utf8.codes(line) do
            local character = utf8.char(codepoint)
            if character == " " then
                xOffset += spaceWidth
            else
                local glyph = getGlyph(font, character)
                if glyph and glyph.W > 0 and glyph.H > 0 then
                    local scale = glyphHeight / glyph.H
                    local width = glyph.W * scale

                    local image = Instance.new("ImageLabel")
                    image.Name = "Glyph"
                    image.BackgroundTransparency = 1
                    image.BorderSizePixel = 0
                    image.Image = font.Image
                    image.ImageRectOffset = Vector2.new(glyph.X, glyph.Y)
                    image.ImageRectSize = Vector2.new(glyph.W, glyph.H)
                    image.ImageColor3 = options.Color or label.TextColor3
                    image.ImageTransparency = options.Transparency or label.TextTransparency
                    image.ScaleType = Enum.ScaleType.Stretch
                    image.Size = UDim2.fromOffset(width, glyphHeight)
                    image.Position = UDim2.fromOffset(xOffset, y)
                    image.ZIndex = canvas.ZIndex
                    image.Parent = canvas

                    xOffset += (glyph.Advance or glyph.W) * scale + spacing
                else
                    xOffset += spaceWidth
                end
            end
        end
    end
end

function BitmapTextLabel.Apply(textLabel, font, options)
    assert(typeof(textLabel) == "Instance" and textLabel:IsA("TextLabel"), "Apply expects a TextLabel")
    assert(type(font) == "table" and type(font.Image) == "string" and type(font.Glyphs) == "table",
        "Font module must provide Image and Glyphs")

    options = options or {}

    local old = textLabel:FindFirstChild("__BitmapFontRenderer")
    if old then
        old:Destroy()
    end

    local canvas = Instance.new("Frame")
    canvas.Name = "__BitmapFontRenderer"
    canvas.BackgroundTransparency = 1
    canvas.BorderSizePixel = 0
    canvas.Position = UDim2.fromScale(0, 0)
    canvas.Size = UDim2.fromScale(1, 1)
    canvas.ClipsDescendants = true
    canvas.ZIndex = textLabel.ZIndex + 1
    canvas.Parent = textLabel

    local controller = {
        Label = textLabel,
        Font = font,
        Options = options,
        Canvas = canvas,
        Connections = {},
        OriginalTextTransparency = textLabel.TextTransparency,
        OriginalTextStrokeTransparency = textLabel.TextStrokeTransparency,
    }

    textLabel.TextTransparency = 1
    textLabel.TextStrokeTransparency = 1

    local function refresh()
        if controller.Canvas.Parent then
            render(controller)
        end
    end

    table.insert(controller.Connections, textLabel:GetPropertyChangedSignal("Text"):Connect(refresh))
    table.insert(controller.Connections, textLabel:GetPropertyChangedSignal("TextSize"):Connect(refresh))
    table.insert(controller.Connections, textLabel:GetPropertyChangedSignal("TextColor3"):Connect(refresh))
    table.insert(controller.Connections, textLabel:GetPropertyChangedSignal("TextTransparency"):Connect(function()
        if textLabel.TextTransparency ~= 1 then
            textLabel.TextTransparency = 1
        end
        refresh()
    end))
    table.insert(controller.Connections, textLabel:GetPropertyChangedSignal("TextXAlignment"):Connect(refresh))
    table.insert(controller.Connections, textLabel:GetPropertyChangedSignal("TextYAlignment"):Connect(refresh))
    table.insert(controller.Connections, textLabel:GetPropertyChangedSignal("TextWrapped"):Connect(refresh))
    table.insert(controller.Connections, textLabel:GetPropertyChangedSignal("AbsoluteSize"):Connect(refresh))
    table.insert(controller.Connections, textLabel:GetPropertyChangedSignal("ZIndex"):Connect(function()
        canvas.ZIndex = textLabel.ZIndex + 1
        refresh()
    end))

    function controller:Refresh()
        refresh()
    end

    function controller:Destroy()
        for _, connection in ipairs(self.Connections) do
            connection:Disconnect()
        end
        if self.Canvas then
            self.Canvas:Destroy()
        end
        if self.Label and self.Label.Parent then
            self.Label.TextTransparency = self.OriginalTextTransparency
            self.Label.TextStrokeTransparency = self.OriginalTextStrokeTransparency
        end
    end

    refresh()
    return controller
end

return BitmapTextLabel
