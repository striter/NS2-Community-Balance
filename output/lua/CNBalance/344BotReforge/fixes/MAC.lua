-- Build 347's marine commander brain asks every MAC for GetOrderScanRadius while it manages them. The build 344
-- body that CNBalance/Structures/Marine/MAC.lua replaces it with never had the method: it reads the flat
-- MAC.kOrderScanRadius directly for its own weld and construct searches.

function MAC:GetOrderScanRadius()
    return MAC.kOrderScanRadius
end
