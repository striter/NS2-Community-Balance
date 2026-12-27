local ObstacleMixin_AddToMesh = _G.ObstacleMixin.AddToMesh

-- Build 347 puts every ObstacleMixin on the navmesh, tunnels and infantry portals included, and never
-- whitelists them. A tunnel across a corridor can split the mesh in two and stop bot movement through
-- that area completely, and all bots can already walk over both classes.

function ObstacleMixin:AddToMesh()
    if self:isa("TunnelEntrance") or self:isa("InfantryPortal") then
        return
    end

    ObstacleMixin_AddToMesh(self)
end
