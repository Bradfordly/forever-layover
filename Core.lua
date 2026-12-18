local addonName, ns = ...

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("TAXIMAP_OPENED")
frame:SetScript("OnEvent", function(self, event, loadedName)
  if event == "ADDON_LOADED" then
    if loadedName == addonName then
      ForeverLayoverDB = ForeverLayoverDB or {}
      self:UnregisterEvent("ADDON_LOADED")
    end
  elseif event == "TAXIMAP_OPENED" then
    ns.Scan(ForeverLayoverDB)
  end
end)
