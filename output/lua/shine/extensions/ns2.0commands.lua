
local Plugin = Shine.Plugin( ... )

Plugin.HasConfig = false

function Plugin:Initialise()
	self:CreateCommands()
	return true
end

function Plugin:CreateCommands()
    --Admin comamnds
	local function AdminScalePlayer( _client, _target, scale )
        local player = _target:GetControllingPlayer()
        if not player or not player.SetScale then return end
        player:SetScale(scale)
        Shine:AdminPrint( nil, "%s set %s scale to %s", true,  Shine.GetClientInfo( _client ), Shine.GetClientInfo( target ), scale )
	end

    self:BindCommand( "sh_scale", "scale", AdminScalePlayer )
    :AddParam{ Type = "client" }
    :AddParam{ Type = "number", Round = false, Min = 0.1, Max = 5, Optional = true, Default = 0.5 }
    :Help( "设置ID对应玩家的大小." )

    local function AdminSetAllScale( _client, scale )
        for client in Shine.IterateClients() do
            local player = client:GetControllingPlayer()
            if not player.SetScale then return end
            player:SetScale(scale)
		end

        Shine:AdminPrint( nil, "%s set all scale to %s", true,  Shine.GetClientInfo( _client ), scale )
	end

    self:BindCommand( "sh_scale_all", "scale_all", AdminSetAllScale )
    :AddParam{ Type = "number", Round = false, Min = 0.1, Max = 5, Optional = true, Default = 0.5 }
    :Help( "设置所有玩家的大小." )

    local function AdminGiveTeamRes( _client, teamNumber, amount )
        local team = GetGamerules():GetTeam( teamNumber )
        if not team then
            Shine:Notify( _client, "Invalid team number." )
            return
        end

        if team.AddTeamResources then
            team:AddTeamResources( amount )
            Shine:AdminPrint( nil, "%s gave %s resources to team %s", true, Shine.GetClientInfo( _client ), amount, teamNumber )
        else
            Shine:Notify( _client, "Team does not support resource giving." )
        end
    end

    self:BindCommand( "sh_give_tres", "give_tres", AdminGiveTeamRes )
    :AddParam{ Type = "number", Min = 1, Max = 2, Help = "Team number (1=Marine, 2=Alien)" }
    :AddParam{ Type = "number", Min = -200,Max=200, Help = "Amount of resources" }
    :Help( "Give resources to a team." )

    local function AdminReadyRoomHeavy( _client )
        local player = _client:GetControllingPlayer()
        if player and player:GetTeamNumber() == kTeamReadyRoom and player:isa("Player") and not player:isa("ReadyRoomHeavy") then
            player:Replace( ReadyRoomHeavy.kMapName, player:GetTeamNumber() )
        end
    end

    self:BindCommand( "sh_rrheavy", "rrheavy", AdminReadyRoomHeavy )
    :Help( "变身成重装兵." )
end

return Plugin
