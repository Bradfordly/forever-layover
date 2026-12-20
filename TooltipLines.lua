local _, ns = ...

-- Joins one faction's saved costs and flight times into the calculator's graph.
-- Keeps only flights that have both numbers and whose two ends are in `known`,
-- a set of node names.
function ns.BuildGraph(costs, times, known)
  local graph = {}
  if not costs or not times then
    return graph
  end
  for from, destinations in pairs(costs) do
    for to, cost in pairs(destinations) do
      local time = times[from] and times[from][to]
      if time and known[from] and known[to] then
        graph[from] = graph[from] or {}
        graph[from][to] = { cost = cost, time = time }
      end
    end
  end
  return graph
end

-- Copper and seconds are whole numbers, as TaxiNodeCost and ns.FlightTimes give
-- them.

-- Leaves out zero units: 10005 is "1g 5c". Nothing at all is "0c".
local function formatMoney(copper)
  local parts = {}
  local function add(amount, unit)
    if amount > 0 then
      table.insert(parts, amount .. unit)
    end
  end
  add(math.floor(copper / 10000), "g")
  add(math.floor(copper / 100) % 100, "s")
  add(copper % 100, "c")
  return #parts > 0 and table.concat(parts, " ") or "0c"
end

local function formatTime(seconds)
  return ("%d:%02d"):format(math.floor(seconds / 60), seconds % 60)
end

local function addBlock(lines, title, route, cost, time)
  table.insert(lines, title)
  for i = 2, #route do
    table.insert(lines, (i - 1) .. ". " .. route[i])
  end
  table.insert(lines, "Total: " .. formatMoney(cost) .. ", " .. formatTime(time))
end

local function isSameRoute(a, b)
  return table.concat(a, "\n") == table.concat(b, "\n")
end

-- Returns the tooltip lines for the cheapest and the fastest route, as a list of
-- strings. The list is empty when there is nothing to suggest: the direct flight
-- is best on both, or the graph has no direct flight to compare a detour with.
function ns.TooltipLines(graph, from, to)
  local lines = {}
  if not graph[from] or not graph[from][to] then
    return lines
  end

  local cheapest, cheapestCost, cheapestTime = ns.Cheapest(graph, from, to)
  local fastest, fastestCost, fastestTime = ns.Fastest(graph, from, to)

  if isSameRoute(cheapest, fastest) then
    if #cheapest > 2 then
      addBlock(lines, "Cheapest and fastest route", cheapest, cheapestCost, cheapestTime)
    end
  else
    addBlock(lines, "Cheapest route", cheapest, cheapestCost, cheapestTime)
    addBlock(lines, "Fastest route", fastest, fastestCost, fastestTime)
  end
  return lines
end
