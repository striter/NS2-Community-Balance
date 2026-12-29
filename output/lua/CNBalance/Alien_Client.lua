local spectateDarkVision = false

function Alien.GetSpectateDarkVision()
    return spectateDarkVision
end

function Alien.ToggleSpectateDarkVision()
    spectateDarkVision = not spectateDarkVision
end

local baseGetDarkVisionEnabled = Alien.GetDarkVisionEnabled

function Alien:GetDarkVisionEnabled()

    if not Client.GetIsControllingPlayer() then
        return spectateDarkVision
    end

    return baseGetDarkVisionEnabled(self)

end
