local function edge(cost, time)
  return { cost = cost, time = time }
end

describe("tooltip lines", function()
  local ns = {}
  for _, file in ipairs({ "Calculator.lua", "TooltipLines.lua" }) do
    assert(loadfile(file))("Layover", ns)
  end

  it("builds the graph", function()
    local costs = {
      A = { B = 50, C = 300, Unlearned = 10 },
      B = { C = 70, A = 40 },
      C = { A = 20 },
      Unlearned = { A = 10 },
    }
    local times = {
      A = { B = 100, C = 120, Unlearned = 30 },
      B = { C = 90 }, -- B to A has a cost but no time
      C = { B = 80 }, -- C to B has a time but no cost
      Unlearned = { A = 30 },
    }
    local known = { A = true, B = true, C = true }

    assert.are.same({
      A = { B = edge(50, 100), C = edge(300, 120) },
      B = { C = edge(70, 90) },
    }, ns.BuildGraph(costs, times, known))
    assert.are.same({}, ns.BuildGraph(nil, times, known))
    assert.are.same({}, ns.BuildGraph(costs, nil, known))
  end)

  -- The sample graph of calculator_spec.lua.
  -- A to C: direct is fast but dear, through B is cheap but slow.
  local sample = {
    A = { B = edge(50, 100), C = edge(300, 120) },
    B = { C = edge(70, 90), D = edge(10, 20) },
    C = { D = edge(5, 5) },
    E = { A = edge(1, 1) },
  }

  it("shows both routes", function()
    assert.are.same({
      "Cheapest route",
      "1. B",
      "2. C",
      "Total: 1s 20c, 3:10",
      "Fastest route",
      "1. C",
      "Total: 3s, 2:00",
    }, ns.TooltipLines(sample, "A", "C"))
  end)

  it("merges identical routes", function()
    local graph = {
      A = { B = edge(50, 40), C = edge(300, 120) },
      B = { C = edge(70, 50) },
    }
    assert.are.same({
      "Cheapest and fastest route",
      "1. B",
      "2. C",
      "Total: 1s 20c, 1:30",
    }, ns.TooltipLines(graph, "A", "C"))
  end)

  it("direct flight is best", function()
    assert.are.same({}, ns.TooltipLines(sample, "A", "B"))
    -- Through B costs and takes exactly as much as flying direct.
    local tied = {
      A = { B = edge(50, 40), C = edge(120, 90) },
      B = { C = edge(70, 50) },
    }
    assert.are.same({}, ns.TooltipLines(tied, "A", "C"))
  end)

  it("no data", function()
    assert.are.same({}, ns.TooltipLines(sample, "A", "A"))
    assert.are.same({}, ns.TooltipLines(sample, "A", "D")) -- only through B or C
    assert.are.same({}, ns.TooltipLines(sample, "A", "E")) -- no route at all
    assert.are.same({}, ns.TooltipLines(sample, "Nowhere", "A"))
    assert.are.same({}, ns.TooltipLines({}, "A", "B"))
  end)

  it("formats totals", function()
    -- The total line of a two-hop route that beats the direct flight on both.
    local function total(cost, time)
      local lines = ns.TooltipLines({
        A = { B = edge(cost, time), C = edge(cost + 1, time + 1) },
        B = { C = edge(0, 0) },
      }, "A", "C")
      return lines[#lines]
    end
    assert.are.equal("Total: 1g 23s 45c, 1:05", total(12345, 65))
    assert.are.equal("Total: 1g 5c, 62:05", total(10005, 3725))
    assert.are.equal("Total: 0c, 0:09", total(0, 9))
    assert.are.equal("Total: 2g, 1:00", total(20000, 60))
  end)
end)

describe("tooltip hook", function()
  local WOW_GLOBALS = {
    "NumTaxiNodes", "TaxiNodeName", "TaxiNodeGetType", "UnitFactionGroup",
    "GameTooltip", "TaxiNodeOnButtonEnter", "hooksecurefunc", "LayoverDB",
  }

  local STORMWIND, LAKESHIRE, DARKSHIRE = "Stormwind, Elwynn", "Lakeshire, Redridge", "Darkshire, Duskwood"

  local tooltip, unwrapped

  before_each(function()
    tooltip, unwrapped = {}, {}
    _G.GameTooltip = {
      AddLine = function(_, text, _, _, _, wrap)
        table.insert(tooltip, text)
        if not wrap then table.insert(unwrapped, text) end
      end,
      Show = function() table.insert(tooltip, "<shown>") end,
    }
    -- Blizzard's handler shows the node's name.
    _G.TaxiNodeOnButtonEnter = function(button)
      GameTooltip:AddLine(TaxiNodeName(button:GetID()), nil, nil, nil, true)
      GameTooltip:Show()
    end
    -- As the client does: run the hook after the original, with its arguments.
    _G.hooksecurefunc = function(name, hook)
      local original = assert(_G[name])
      _G[name] = function(...)
        original(...)
        hook(...)
      end
    end

    local ns = {}
    for _, file in ipairs({ "Data/FlightTimes.lua", "Calculator.lua", "TooltipLines.lua", "Tooltip.lua" }) do
      assert(loadfile(file))("Layover", ns)
    end
    -- SavedVariables load after the files. Here the stop at Lakeshire saves
    -- money on the way from Stormwind to Darkshire.
    _G.LayoverDB = {
      costs = {
        Alliance = {
          [STORMWIND] = { [LAKESHIRE] = 50, [DARKSHIRE] = 300 },
          [LAKESHIRE] = { [DARKSHIRE] = 70 },
        },
      },
    }
  end)

  after_each(function()
    for _, name in ipairs(WOW_GLOBALS) do _G[name] = nil end
  end)

  -- Hovers the last of `nodes`, a list of { name, type }, and returns what
  -- happened to the tooltip after Blizzard's own name line and Show.
  local function hover(faction, nodes)
    tooltip = {}
    _G.UnitFactionGroup = function() return faction end
    _G.NumTaxiNodes = function() return #nodes end
    _G.TaxiNodeName = function(i) return nodes[i][1] end
    _G.TaxiNodeGetType = function(i) return nodes[i][2] end
    _G.TaxiNodeOnButtonEnter({ GetID = function() return #nodes end })

    assert.are.same({ nodes[#nodes][1], "<shown>" }, { tooltip[1], tooltip[2] })
    return { select(3, unpack(tooltip)) }
  end

  it("adds lines on hover", function()
    assert.are.same({
      "Cheapest route",
      "1. Lakeshire, Redridge",
      "2. Darkshire, Duskwood",
      "Total: 1s 20c, 2:53",
      "Fastest route",
      "1. Darkshire, Duskwood",
      "Total: 3s, 1:56",
      "<shown>",
    }, hover("Alliance", {
      { LAKESHIRE, "REACHABLE" },
      { STORMWIND, "CURRENT" },
      { DARKSHIRE, "REACHABLE" },
    }))
    assert.are.same({}, unwrapped)
  end)

  it("leaves the tooltip alone", function()
    local function map(currentType, stopType, hoveredType)
      return { { STORMWIND, currentType }, { LAKESHIRE, stopType }, { DARKSHIRE, hoveredType } }
    end
    for _, hoveredType in ipairs({ "CURRENT", "UNREACHABLE", "DISTANT", "NONE" }) do
      assert.are.same({}, hover("Alliance", map("CURRENT", "REACHABLE", hoveredType)))
    end
    local open = map("CURRENT", "REACHABLE", "REACHABLE")
    assert.are.same({}, hover(nil, open))
    assert.are.same({}, hover("Horde", open)) -- no costs for this faction
    assert.are.same({}, hover("Alliance", map("REACHABLE", "REACHABLE", "REACHABLE")))
    -- The stop isn't learned, so the direct flight is the only route.
    assert.are.same({}, hover("Alliance", map("CURRENT", "UNREACHABLE", "REACHABLE")))

    _G.LayoverDB = {}
    assert.are.same({}, hover("Alliance", open))
    _G.LayoverDB = nil
    assert.are.same({}, hover("Alliance", open))
  end)

  it("installs no hook without Blizzard's handler", function()
    local hooked = {}
    -- As the client does: hooking a function that doesn't exist is an error.
    _G.hooksecurefunc = function(name)
      table.insert(hooked, name)
      assert(_G[name], "hooksecurefunc(): " .. name .. " is not a function")
    end
    _G.TaxiNodeOnButtonEnter = nil

    assert.has_no.errors(function() assert(loadfile("Tooltip.lua"))("Layover", {}) end)
    assert.are.same({}, hooked)
  end)
end)
