-- luacheck: read globals describe it assert.are assert.is_nil

local ns = {}
assert(loadfile("Calculator.lua"))("Layover", ns)

local function edge(cost, time)
  return { cost = cost, time = time }
end

describe("calculator", function()
  -- A to C: direct is fast but dear, through B is cheap but slow.
  local graph = {
    A = { B = edge(50, 100), C = edge(300, 120) },
    B = { C = edge(70, 90), D = edge(10, 20) },
    C = { D = edge(5, 5) },
    E = { A = edge(1, 1) },
  }

  it("totals a route", function()
    assert.are.same({ 120, 190 }, { ns.RouteTotals(graph, { "A", "B", "C" }) })
    assert.are.same({ 0, 0 }, { ns.RouteTotals(graph, { "A" }) })
  end)

  it("rejects a broken route", function()
    -- D has no flights out; A has some, but none to D.
    assert.are.same({ nil, "no flight from D to A" }, { ns.RouteTotals(graph, { "B", "D", "A" }) })
    assert.are.same({ nil, "no flight from A to D" }, { ns.RouteTotals(graph, { "A", "D" }) })
  end)

  it("direct route", function()
    assert.are.same({ { "A", "B" }, 50, 100 }, { ns.Cheapest(graph, "A", "B") })
    assert.are.same({ { "A", "B" }, 50, 100 }, { ns.Fastest(graph, "A", "B") })
  end)

  it("cheaper multi-hop route", function()
    assert.are.same({ { "A", "B", "C" }, 120, 190 }, { ns.Cheapest(graph, "A", "C") })
  end)

  it("cheapest and fastest differ", function()
    assert.are.same({ { "A", "B", "C" }, 120, 190 }, { ns.Cheapest(graph, "A", "C") })
    assert.are.same({ { "A", "C" }, 300, 120 }, { ns.Fastest(graph, "A", "C") })
  end)

  it("no route", function()
    for _, find in ipairs({ ns.Cheapest, ns.Fastest }) do
      assert.is_nil(find(graph, "A", "E")) -- E only has flights out
      assert.is_nil(find(graph, "D", "A")) -- D only has flights in
      assert.is_nil(find(graph, "Nowhere", "A"))
      assert.is_nil(find(graph, "A", "Nowhere"))
    end
  end)

  it("same node", function()
    for _, find in ipairs({ ns.Cheapest, ns.Fastest }) do
      assert.are.same({ { "A" }, 0, 0 }, { find(graph, "A", "A") })
      assert.are.same({ { "Nowhere" }, 0, 0 }, { find(graph, "Nowhere", "Nowhere") })
    end
  end)

  it("breaks ties", function()
    -- S to T, cost and time of each route:
    -- through X 100, 80; through Y 100, 60; through Z 130, 60.
    local tied = {
      S = { X = edge(50, 40), Y = edge(60, 30), Z = edge(70, 30) },
      X = { T = edge(50, 40) },
      Y = { T = edge(40, 30) },
      Z = { T = edge(60, 30) },
    }
    assert.are.same({ { "S", "Y", "T" }, 100, 60 }, { ns.Cheapest(tied, "S", "T") })
    assert.are.same({ { "S", "Y", "T" }, 100, 60 }, { ns.Fastest(tied, "S", "T") })

    -- Both totals tie. The search reaches T through P and Q (three hops) before
    -- it reaches it through R (two hops).
    local hops = {
      S = { P = edge(0, 0), R = edge(5, 5) },
      P = { Q = edge(0, 0) },
      Q = { T = edge(10, 10) },
      R = { T = edge(5, 5) },
    }
    for _, find in ipairs({ ns.Cheapest, ns.Fastest }) do
      assert.are.same({ { "S", "R", "T" }, 10, 10 }, { find(hops, "S", "T") })
    end
  end)
end)
