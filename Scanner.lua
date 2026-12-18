local _, ns = ...

local function currentNodeName(count)
  for i = 1, count do
    if TaxiNodeGetType(i) == "CURRENT" then
      return TaxiNodeName(i)
    end
  end
end

-- Saves the cost from the current flight point to every reachable one into
-- db.costs[faction][origin][destination], in copper. Routes missing from this
-- scan keep their last known cost.
function ns.Scan(db)
  local faction = UnitFactionGroup("player")
  local count = NumTaxiNodes()
  local origin = currentNodeName(count)
  if not faction or not origin then
    return
  end

  db.costs = db.costs or {}
  db.costs[faction] = db.costs[faction] or {}
  local routes = db.costs[faction][origin] or {}
  db.costs[faction][origin] = routes

  for i = 1, count do
    if TaxiNodeGetType(i) == "REACHABLE" then
      local name, cost = TaxiNodeName(i), TaxiNodeCost(i)
      if name and cost then
        routes[name] = cost
      end
    end
  end
end
