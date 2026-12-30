-- Spectator dark vision override

if Client then

    local kDarkVisionFadeTime = 0.2
    local kToggleDebounce = 0.12

    local darkVisionOn = false
    local darkVisionPressedLastFrame = false
    local darkVisionLastState = false
    local darkVisionTime = 0
    local darkVisionEndTime = 0
    local lastToggleTime = -1
    local wasSpectating = false
    local gameInputAlive = false

    local function GetIsSpectating()
        return Client.GetLocalClientTeamNumber() == kSpectatorIndex
    end

    local function HandleFlashlightBit(input)

        local pressed = bit.band(input.commands, Move.ToggleFlashlight) ~= 0
        local edge = pressed and not darkVisionPressedLastFrame
        darkVisionPressedLastFrame = pressed

        if not edge or not GetIsSpectating() then
            return false
        end
        if Shared.GetTime() - lastToggleTime < kToggleDebounce then
            return false
        end

        lastToggleTime = Shared.GetTime()
        darkVisionOn = not darkVisionOn
        return true

    end

    local function ApplyDarkVision()

        local useShader = Player.screenEffects and Player.screenEffects.darkVision
        if not useShader then
            return
        end

        local isSpectating = GetIsSpectating()

        if not isSpectating then
            if wasSpectating then
                useShader:SetActive(false)
                darkVisionOn = false
                darkVisionLastState = false
                darkVisionPressedLastFrame = false
            end
            wasSpectating = false
            return
        end

        wasSpectating = true

        if darkVisionLastState ~= darkVisionOn then
            if darkVisionOn then
                darkVisionTime = Shared.GetTime()
            else
                darkVisionEndTime = Shared.GetTime()
            end
            darkVisionLastState = darkVisionOn
        end

        local darkVisionFadeAmount = 1
        if not darkVisionOn then
            darkVisionFadeAmount = Clamp(1 - (Shared.GetTime() - darkVisionEndTime) / kDarkVisionFadeTime, 0, 1)
            if darkVisionFadeAmount <= 0 then
                useShader:SetActive(false)
                return
            end
        end

        useShader:SetActive(true)
        useShader:SetParameter("startTime", darkVisionTime)
        useShader:SetParameter("time", Shared.GetTime())
        useShader:SetParameter("amount", darkVisionFadeAmount)

    end

    local avGameInputBase = nil
    local avGameInputHook

    avGameInputHook = function(input)

        gameInputAlive = true

        if HandleFlashlightBit(input) then
            input.commands = bit.band(input.commands, bit.bnot(Move.ToggleFlashlight))
        end
        if avGameInputBase then
            avGameInputBase(input)
        end

    end

    local baseGetOutlinePlayers = nil
    local baseToggleOutlinePlayers = nil

    local avGetOutlinePlayers
    local avToggleOutlinePlayers

    avGetOutlinePlayers = function()

        if GetIsSpectating() then
            return false
        end
        if baseGetOutlinePlayers then
            return baseGetOutlinePlayers()
        end

        return false

    end

    avToggleOutlinePlayers = function()

        if not GetIsSpectating() and baseToggleOutlinePlayers then
            baseToggleOutlinePlayers()
        end

    end

    local function HookOutlinePlayers()

        local currentGet = Client.GetOutlinePlayers
        if currentGet and currentGet ~= avGetOutlinePlayers then
            baseGetOutlinePlayers = currentGet
            Client.GetOutlinePlayers = avGetOutlinePlayers
        end

        local currentToggle = Client.ToggleOutlinePlayers
        if currentToggle and currentToggle ~= avToggleOutlinePlayers then
            baseToggleOutlinePlayers = currentToggle
            Client.ToggleOutlinePlayers = avToggleOutlinePlayers
        end

    end

    local function HookGameInput()

        local current = Client.OnProcessGameInput
        if not current or current == avGameInputHook then
            return
        end

        avGameInputBase = current
        Client.OnProcessGameInput = avGameInputHook

    end

    local baseOnProcessMove = Spectator.OnProcessMove

    function Spectator:OnProcessMove(input)

        if not gameInputAlive and not Shared.GetIsRunningPrediction() then
            HandleFlashlightBit(input)
        end

        baseOnProcessMove(self, input)

    end

    local baseOnUpdateRender = Player.OnUpdateRender

    function Player:OnUpdateRender()

        if baseOnUpdateRender then
            baseOnUpdateRender(self)
        end
        if not gameInputAlive then
            HookGameInput()
            HookOutlinePlayers()
        end
        ApplyDarkVision()

    end

    local baseUpdateClientEffects = Spectator.UpdateClientEffects

    function Spectator:UpdateClientEffects(deltaTime, isLocal)

        baseUpdateClientEffects(self, deltaTime, isLocal)
        ApplyDarkVision()

    end

end
