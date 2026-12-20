read_globals = {
  "NumTaxiNodes",
  "TaxiNodeName",
  "TaxiNodeCost",
  "TaxiNodeGetType",
  "UnitFactionGroup",
  "CreateFrame",
  "GameTooltip",
  "hooksecurefunc",
  "TaxiNodeOnButtonEnter",
}

globals = {
  "LayoverDB",
}

-- The gate passes --std lua51 on the command line, which replaces any `std`
-- set here, so the busted globals the specs use are listed explicitly.
files["spec"] = {
  read_globals = {
    "describe",
    "it",
    "insulate",
    "expose",
    "pending",
    "setup",
    "teardown",
    "before_each",
    "after_each",
    "lazy_setup",
    "lazy_teardown",
    "strict_setup",
    "strict_teardown",
    "finally",
    "spy",
    "stub",
    "mock",
    assert = { other_fields = true },
  },
}
