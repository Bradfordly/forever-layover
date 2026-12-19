-- luacheck: read globals describe it assert.are assert.is_true

local ns = {}
assert(loadfile("Data/FlightTimes.lua"))("Layover", ns)

describe("flight times", function()
  it("flight times format", function()
    local factions = {}
    for faction, origins in pairs(ns.FlightTimes) do
      local count = 0
      for origin, destinations in pairs(origins) do
        assert.are.equal("string", type(origin))
        for destination, seconds in pairs(destinations) do
          assert.are.equal("string", type(destination))
          assert.are.equal("number", type(seconds))
          assert.is_true(seconds > 0)
          count = count + 1
        end
      end
      assert.is_true(count >= 2, faction .. " has fewer than two flight times")
      factions[faction] = true
    end
    assert.are.same({ Alliance = true, Horde = true }, factions)
  end)
end)
