local _, ns = ...

local frame = CreateFrame("Frame")
frame:RegisterEvent("TAXIMAP_OPENED")
frame:SetScript("OnEvent", function()
  ForeverLayoverDB = ForeverLayoverDB or {}
  ns.Scan(ForeverLayoverDB)
end)
