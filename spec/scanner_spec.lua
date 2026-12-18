-- Loads the add-on the way the client does and drives it through the taxi map event.

local WOW_GLOBALS = {
  "NumTaxiNodes", "TaxiNodeName", "TaxiNodeCost", "TaxiNodeGetType",
  "UnitFactionGroup", "CreateFrame", "ForeverLayoverDB",
}

local frames

local function stubCreateFrame()
  frames = {}
  _G.CreateFrame = function()
    local frame = { events = {}, scripts = {} }
    function frame:RegisterEvent(event) self.events[event] = true end
    function frame:UnregisterEvent(event) self.events[event] = nil end
    function frame:SetScript(name, handler) self.scripts[name] = handler end
    table.insert(frames, frame)
    return frame
  end
end

local function loadFiles()
  local ns = {}
  for _, file in ipairs({ "Scanner.lua", "Core.lua" }) do
    local chunk = assert(loadfile(file))
    chunk("ForeverLayover", ns)
  end
end

-- nodes: list of { name, type, cost }
local function stubTaxiMap(faction, nodes)
  _G.UnitFactionGroup = function(unit)
    assert(unit == "player")
    return faction
  end
  _G.NumTaxiNodes = function() return #nodes end
  _G.TaxiNodeName = function(i) return nodes[i][1] end
  _G.TaxiNodeGetType = function(i) return nodes[i][2] end
  _G.TaxiNodeCost = function(i) return nodes[i][3] end
end

local function fire(event, ...)
  for _, frame in ipairs(frames) do
    if frame.events[event] and frame.scripts.OnEvent then
      frame.scripts.OnEvent(frame, event, ...)
    end
  end
end

-- As the client does: run the files, then load SavedVariables (none on a
-- first run) and fire ADDON_LOADED for this add-on.
local function loadAddon()
  loadFiles()
  fire("ADDON_LOADED", "ForeverLayover")
end

local function openTaxiMap(faction, nodes)
  stubTaxiMap(faction, nodes)
  fire("TAXIMAP_OPENED")
end

describe("Scanner", function()
  before_each(function()
    stubCreateFrame()
  end)

  after_each(function()
    for _, name in ipairs(WOW_GLOBALS) do _G[name] = nil end
  end)

  it("first scan", function()
    assert.is_nil(ForeverLayoverDB)
    loadAddon()
    openTaxiMap("Alliance", {
      { "Stormwind, Elwynn", "REACHABLE", 140 },
      { "Ironforge, Dun Morogh", "CURRENT", 0 },
      { "Sentinel Hill, Westfall", "REACHABLE", 520 },
      { "Booty Bay, Stranglethorn", "DISTANT", 0 },
    })

    assert.are.same({
      ["Stormwind, Elwynn"] = 140,
      ["Sentinel Hill, Westfall"] = 520,
    }, ForeverLayoverDB.costs.Alliance["Ironforge, Dun Morogh"])
  end)
  it("rescan with changed prices", function()
    loadAddon()
    openTaxiMap("Alliance", {
      { "Ironforge, Dun Morogh", "CURRENT", 0 },
      { "Stormwind, Elwynn", "REACHABLE", 140 },
      { "Sentinel Hill, Westfall", "REACHABLE", 520 },
    })

    openTaxiMap("Alliance", {
      { "Ironforge, Dun Morogh", "CURRENT", 0 },
      { "Stormwind, Elwynn", "REACHABLE", 133 },
      { "Menethil Harbor, Wetlands", "REACHABLE", 270 },
    })

    assert.are.same({
      ["Stormwind, Elwynn"] = 133,
      ["Sentinel Hill, Westfall"] = 520,
      ["Menethil Harbor, Wetlands"] = 270,
    }, ForeverLayoverDB.costs.Alliance["Ironforge, Dun Morogh"])
  end)
  it("both factions", function()
    loadAddon()
    openTaxiMap("Alliance", {
      { "Thelsamar, Loch Modan", "CURRENT", 0 },
      { "Ironforge, Dun Morogh", "REACHABLE", 105 },
    })
    local alliance = { ["Thelsamar, Loch Modan"] = { ["Ironforge, Dun Morogh"] = 105 } }

    openTaxiMap("Horde", {
      { "Thelsamar, Loch Modan", "CURRENT", 0 },
      { "Ironforge, Dun Morogh", "REACHABLE", 2150 },
    })

    assert.are.same(alliance, ForeverLayoverDB.costs.Alliance)
    assert.are.same(
      { ["Thelsamar, Loch Modan"] = { ["Ironforge, Dun Morogh"] = 2150 } },
      ForeverLayoverDB.costs.Horde
    )
  end)
  it("scans on TAXIMAP_OPENED", function()
    loadAddon()
    local listener
    for _, frame in ipairs(frames) do
      if frame.events.TAXIMAP_OPENED then listener = frame end
    end
    assert.is_not_nil(listener, "no frame registered TAXIMAP_OPENED")
    stubTaxiMap("Horde", {
      { "Orgrimmar, Durotar", "CURRENT", 0 },
      { "Crossroads, The Barrens", "REACHABLE", 85 },
    })

    listener.scripts.OnEvent(listener, "TAXIMAP_OPENED")

    assert.are.same(
      { ["Crossroads, The Barrens"] = 85 },
      ForeverLayoverDB.costs.Horde["Orgrimmar, Durotar"]
    )
  end)

  it("saves nothing without a current flight point or a faction", function()
    loadAddon()
    openTaxiMap("Alliance", {
      { "Stormwind, Elwynn", "REACHABLE", 140 },
    })
    openTaxiMap(nil, {
      { "Ironforge, Dun Morogh", "CURRENT", 0 },
      { "Stormwind, Elwynn", "REACHABLE", 140 },
    })

    assert.is_nil(ForeverLayoverDB.costs)
  end)
  it("skips a reachable node whose name or cost is missing", function()
    loadAddon()
    openTaxiMap("Alliance", {
      { "Ironforge, Dun Morogh", "CURRENT", 0 },
      { "Stormwind, Elwynn", "REACHABLE", 140 },
    })

    openTaxiMap("Alliance", {
      { "Ironforge, Dun Morogh", "CURRENT", 0 },
      { "Stormwind, Elwynn", "REACHABLE", nil },
      { nil, "REACHABLE", 300 },
    })

    assert.are.same(
      { ["Stormwind, Elwynn"] = 140 },
      ForeverLayoverDB.costs.Alliance["Ironforge, Dun Morogh"]
    )
  end)
  it("creates ForeverLayoverDB on its own ADDON_LOADED", function()
    loadFiles()

    fire("ADDON_LOADED", "SomeOtherAddon")
    assert.is_nil(ForeverLayoverDB)

    fire("ADDON_LOADED", "ForeverLayover")
    assert.are.same({}, ForeverLayoverDB)
    assert.is_nil(frames[1].events.ADDON_LOADED)
  end)

  it("keeps saved data on ADDON_LOADED", function()
    loadFiles()
    local saved = { costs = { Horde = { ["Orgrimmar, Durotar"] = { ["Crossroads, The Barrens"] = 85 } } } }
    _G.ForeverLayoverDB = saved -- spec files run in their own environment

    fire("ADDON_LOADED", "ForeverLayover")

    assert.are.equal(saved, ForeverLayoverDB)
    assert.are.same(
      { Horde = { ["Orgrimmar, Durotar"] = { ["Crossroads, The Barrens"] = 85 } } },
      ForeverLayoverDB.costs
    )
  end)
end)
