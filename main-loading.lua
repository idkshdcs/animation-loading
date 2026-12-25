-- Reusable, throttled loading animation for the FPS Boost UI.
-- Updates visuals at 30 Hz instead of writing UI properties every rendered frame.

local RunService = game:GetService("RunService")
local Animation = {}

function Animation.Play(parent, options)
    options = options or {}
    assert(parent, "Animation.Play requires a parent")

    local duration = math.max(tonumber(options.Duration) or 2.4, 0.1)
    local loadingText = options.LoadingText or "Loading"
    local white = options.Color or Color3.fromRGB(0, 225, 225)
    local gray = Color3.fromRGB(110, 130, 145)
    local alive, elapsed, accumulator = true, 0, 0
    local connection

    local function new(className, parentObject, properties)
        local object = Instance.new(className)
        for key, value in pairs(properties or {}) do object[key] = value end
        object.Parent = parentObject
        return object
    end

    local function round(object)
        new("UICorner", object, {CornerRadius = UDim.new(1, 0)})
    end

    local overlay = new("TextButton", parent, {
        Name = "LoadingAnimation",
        Position = UDim2.fromOffset(0, -100),
        Size = UDim2.new(1, 0, 1, 200),
        Text = "",
        AutoButtonColor = false,
        BorderSizePixel = 0,
        BackgroundColor3 = Color3.fromRGB(5, 8, 13),
        BackgroundTransparency = 0,
        ZIndex = 50,
    })

    local function centered(y, width, height, color)
        return new("Frame", overlay, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.5, y),
            Size = UDim2.fromOffset(width, height),
            BorderSizePixel = 0,
            BackgroundColor3 = color or white,
            BackgroundTransparency = color and 0 or 1,
            ZIndex = 51,
        })
    end

    local rings, dots = {}, {}
    for i, size in ipairs({140, 112}) do
        local ring = centered(-40, size, size)
        ring.BackgroundTransparency = 1
        round(ring)
        local stroke = new("UIStroke", ring, {
            Color = white,
            Thickness = 6 - i * 2,
        })
        rings[i] = new("UIGradient", stroke, {
            Transparency = NumberSequence.new(0, 1),
        })
    end

    for i = 1, 8 do
        local dot = centered(-40, 8, 8, i % 2 == 0 and white or gray)
        round(dot)
        dots[i] = dot
    end

    local holder = centered(-40, 76, 76)
    holder.BackgroundTransparency = 1
    new("ImageLabel", holder, {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Image = options.Icon or "rbxassetid://15274979310",
        ScaleType = Enum.ScaleType.Fit,
        ZIndex = 52,
    })

    local pulse = new("UIScale", holder, {Scale = 1})
    local message = new("TextLabel", overlay, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 60),
        Size = UDim2.fromOffset(260, 30),
        BackgroundTransparency = 1,
        Text = loadingText .. " 0%",
        TextColor3 = white,
        TextSize = 18,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Center,
        ZIndex = 52,
    })

    local track = centered(92, 220, 8, Color3.fromRGB(35, 48, 60))
    round(track)
    local fill = new("Frame", track, {
        Size = UDim2.fromScale(0, 1),
        BackgroundColor3 = white,
        BorderSizePixel = 0,
    })
    round(fill)

    local controller = {GUI = overlay}

    function controller:Stop()
        if not alive then return end
        alive = false
        if connection then
            connection:Disconnect()
            connection = nil
        end
        if overlay.Parent then overlay:Destroy() end
    end

    connection = RunService.Heartbeat:Connect(function(dt)
        if not alive or not overlay.Parent then
            controller:Stop()
            return
        end

        accumulator = accumulator + dt
        if accumulator < (1 / 30) then return end
        dt = accumulator
        accumulator = 0
        elapsed = elapsed + dt

        local progress = math.clamp(elapsed / duration, 0, 1)
        local eased = 1 - (1 - progress) ^ 3

        rings[1].Rotation = elapsed * 260 % 360
        rings[2].Rotation = -elapsed * 380 % 360

        for i, dot in ipairs(dots) do
            local angle = elapsed * 2.6 + i * math.pi / 4
            local radius = 88 + math.sin(elapsed * 5 + i) * 8
            dot.Position = UDim2.new(
                0.5, math.cos(angle) * radius,
                0.5, -40 + math.sin(angle) * radius
            )
        end

        pulse.Scale = 1 + math.sin(elapsed * 7) * 0.08
        fill.Size = UDim2.fromScale(eased, 1)
        message.Text = loadingText .. " " .. math.floor(eased * 100) .. "%"

        if progress >= 1 then
            controller:Stop()
            if options.OnComplete then task.spawn(options.OnComplete) end
        end
    end)

    overlay.Activated:Connect(function()
        elapsed = duration
    end)

    return controller
end

return Animation
