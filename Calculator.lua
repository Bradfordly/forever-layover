local _, ns = ...

-- A graph holds one faction's direct flights:
-- graph[origin][destination] = { cost = copper, time = seconds }.

-- Returns the total cost and total time of flying the nodes in order, or nil
-- and a message when two nodes in a row have no direct flight.
-- `route` is a non-empty list of node names, such as one Cheapest or Fastest
-- returned; those return nil when there is no route, so check for that first.
-- A route of one node totals 0, 0 without looking the node up.
function ns.RouteTotals(graph, route)
  local cost, time = 0, 0
  for i = 2, #route do
    local from, to = route[i - 1], route[i]
    local flight = graph[from] and graph[from][to]
    if not flight then
      return nil, "no flight from " .. from .. " to " .. to
    end
    cost, time = cost + flight.cost, time + flight.time
  end
  return cost, time
end

local function routeTo(node, previous)
  local route = {}
  while node do
    table.insert(route, 1, node)
    node = previous[node]
  end
  return route
end

-- Compares two routes by the wanted total, then by the other one, then by
-- number of hops.
local function isBetter(a, b, first, second)
  if a[first] ~= b[first] then
    return a[first] < b[first]
  end
  if a[second] ~= b[second] then
    return a[second] < b[second]
  end
  return a.hops < b.hops
end

-- Dijkstra's shortest path. `best` holds the best totals found so far for each
-- node, and `previous` the node flown from to get them.
local function search(graph, from, to, first, second)
  local best = { [from] = { cost = 0, time = 0, hops = 0 } }
  local previous, done = {}, {}

  while true do
    local node
    for name, totals in pairs(best) do
      if not done[name] and (not node or isBetter(totals, best[node], first, second)) then
        node = name
      end
    end
    if not node then
      return nil
    end
    local here = best[node]
    if node == to then
      return routeTo(node, previous), here.cost, here.time
    end

    done[node] = true
    for name, flight in pairs(graph[node] or {}) do
      local totals = {
        cost = here.cost + flight.cost,
        time = here.time + flight.time,
        hops = here.hops + 1,
      }
      if not best[name] or isBetter(totals, best[name], first, second) then
        best[name], previous[name] = totals, node
      end
    end
  end
end

-- Cheapest and Fastest return the best route's nodes, `from` and `to` included,
-- then its total cost and total time, or nil when there is no route.
-- Equally cheap routes are settled by time, and equally fast ones by cost.
-- When `from` equals `to` they return { from }, 0, 0, even for a name that isn't
-- in the graph.
function ns.Cheapest(graph, from, to)
  return search(graph, from, to, "cost", "time")
end

function ns.Fastest(graph, from, to)
  return search(graph, from, to, "time", "cost")
end
