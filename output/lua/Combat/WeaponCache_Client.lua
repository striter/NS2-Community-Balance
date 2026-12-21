local kSupplyAuraCinematic = PrecacheAsset("cinematics/marine/blue_float_field.cinematic")

function WeaponCache:OnInitClient()
    if not self.clientConstructionComplete then
        self.clientConstructionComplete = self.constructionComplete
    end
end

function WeaponCache:GetWarmupCompleted()
    return not self.timeConstructionCompleted or (self.timeConstructionCompleted + 0.7 < Shared.GetTime())
end

-- Handle use key press to open buy menu
function WeaponCache:OnUse(player, elapsedTime, useSuccessTable)
    self:UpdateArmoryWarmUp()

    if GetIsUnitActive(self) and not Shared.GetIsRunningPrediction() and not player.buyMenu and self:GetWarmupCompleted() then
        if Client.GetLocalPlayer() == player then
            Client.SetCursor("ui/Cursor_MarineCommanderDefault.dds", 0, 0)
            player:BuyMenu(self)
        end
    end
end

function WeaponCache:SetOpacity(amount, identifier)
    for i = 0, self:GetNumChildren() - 1 do
        local child = self:GetChildAtIndex(i)
        if HasMixin(child, "Model") then
            child:SetOpacity(amount, identifier)
        end
    end
end

function WeaponCache:UpdateArmoryWarmUp()
    if self.clientConstructionComplete ~= self.constructionComplete and self.constructionComplete then
        self.clientConstructionComplete = self.constructionComplete
        self.timeConstructionCompleted = Shared.GetTime()
    end
end

function WeaponCache:OnUpdateRender()
    PROFILE("WeaponCache:OnUpdateRender")

    if self.showAura and GetIsUnitActive(self) then
        if not self.supplyAuraCinematic then
            self.supplyAuraCinematic = Client.CreateCinematic(RenderScene.Zone_Default)
            self.supplyAuraCinematic:SetCinematic(kSupplyAuraCinematic)
            self.supplyAuraCinematic:SetCoords(self:GetCoords())
            self.supplyAuraCinematic:SetRepeatStyle(Cinematic.Repeat_Loop)
        end
    elseif self.supplyAuraCinematic then
        Client.DestroyCinematic(self.supplyAuraCinematic)
        self.supplyAuraCinematic = nil
    end
end

function WeaponCache:OnDestroy()
    if self.supplyAuraCinematic then
        Client.DestroyCinematic(self.supplyAuraCinematic)
        self.supplyAuraCinematic = nil
    end

    ScriptActor.OnDestroy(self)
end
