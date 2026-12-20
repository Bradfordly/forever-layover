local _, ns = ...

-- Seconds in the air for each direct flight, by faction, origin and
-- destination, named as TaxiNodeName returns them on an English client.
-- Times differ by direction. A flight that isn't listed has no known time.
--
-- Source: times recorded in Classic by Flight Timer Classic (CC BY 2.0),
-- https://github.com/timohausmann/FlightTimerClassic, Data.lua at a650ebb.
ns.FlightTimes = {
  Alliance = {
    ["Stormwind, Elwynn"] = {
      ["Lakeshire, Redridge"] = 113,
      ["Darkshire, Duskwood"] = 116,
    },
    ["Lakeshire, Redridge"] = {
      ["Stormwind, Elwynn"] = 113,
      ["Darkshire, Duskwood"] = 60,
    },
    ["Darkshire, Duskwood"] = {
      ["Stormwind, Elwynn"] = 88,
      ["Lakeshire, Redridge"] = 60,
    },
  },
  Horde = {
    ["Orgrimmar, Durotar"] = {
      ["Crossroads, The Barrens"] = 110,
      ["Thunder Bluff, Mulgore"] = 224,
    },
    ["Crossroads, The Barrens"] = {
      ["Orgrimmar, Durotar"] = 142,
      ["Thunder Bluff, Mulgore"] = 182,
    },
    ["Thunder Bluff, Mulgore"] = {
      ["Orgrimmar, Durotar"] = 207,
      ["Crossroads, The Barrens"] = 159,
    },
  },
}
