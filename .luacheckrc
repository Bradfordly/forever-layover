read_globals = {
  "NumTaxiNodes",
  "TaxiNodeName",
  "TaxiNodeCost",
  "TaxiNodeGetType",
  "UnitFactionGroup",
  "CreateFrame",
}

globals = {
  "ForeverLayoverDB",
}

-- The gate passes --std lua51 on the command line, which replaces any `std`
-- set here, so the busted globals the specs use are listed explicitly.
files["spec"] = {
  read_globals = {
    "describe",
    "it",
    "before_each",
    "after_each",
    assert = { other_fields = true },
  },
}
