local _, ns = ...

-- Hooking a missing function is an error, so a client without this window
-- just gets no lines. Blizzard's UI loads this function at startup, before
-- add-ons, so checking once is enough.
if not TaxiNodeOnButtonEnter then
  return
end

-- Adds the suggested routes to a flight point's tooltip. Runs after Blizzard's
-- own handler, which has filled and shown the tooltip by then.
hooksecurefunc("TaxiNodeOnButtonEnter", function(button)
  local hovered = button:GetID()
  local costs = LayoverDB and LayoverDB.costs
  if TaxiNodeGetType(hovered) ~= "REACHABLE" or not costs then
    return
  end

  -- Saved costs are shared by the whole account, so only fly through points
  -- this character has learned.
  -- The loop finds the current node by its type, as currentNodeName in Scanner.lua
  -- does: change both together.
  local origin
  local known = {}
  for i = 1, NumTaxiNodes() do
    local name, nodeType = TaxiNodeName(i), TaxiNodeGetType(i)
    if name and (nodeType == "CURRENT" or nodeType == "REACHABLE") then
      known[name] = true
      if nodeType == "CURRENT" then
        origin = name
      end
    end
  end

  -- Without a faction or an origin there are no flights, so no lines.
  local faction = UnitFactionGroup("player")
  local graph = ns.BuildGraph(costs[faction], ns.FlightTimes[faction], known)
  local lines = ns.TooltipLines(graph, origin, TaxiNodeName(hovered))
  if #lines == 0 then
    return
  end
  for _, line in ipairs(lines) do
    GameTooltip:AddLine(line, 1, 1, 1, true) -- white, wrapped
  end
  GameTooltip:Show()
end)
