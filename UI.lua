local _, ns = ...
local UI = {}
ns.UI = UI

local ROWS, ROW_H, W = 16, 16, 340
local HEAD = 54                  -- title row + tab row; the column headers start here
local TOP = HEAD + 14            -- ... and the list below them
local COLOURS = { orange = "|cffff8040", yellow = "|cffffff00", green = "|cff40c040", grey = "|cff808080" }
local frame, rows, summary, optBtn, opts, unlearnedCB, colHead
local tabs, filterBtns = {}, {}  -- "Skill-ups" / "Profit" / "Recipes" tabs, and the Recipes view's All / Owned / Missing
local overtimeText, chefText
local list, offset, listFor = {}, 0, nil   -- the ranked list, the first row shown, and which profession it is for
local scrollTrack, scrollThumb
local checks = {}
local skin                       -- EllesmereUI skin facade, if available
local skinFonts, skinBoxes = {}, {}
local function skinFont(fs) skinFonts[#skinFonts + 1] = fs; if skin then skin.Font(fs) end; return fs end
local openedBySlash, dismissed, showOpts = false, false, false

local function DB() return ns.DB end
-- The tab showing. At max skill the Skill-ups tab is hidden (unless "Skill-ups at max"), so Profit shows instead.
local function View()
  local v = DB().view
  if v == "recipes" or v == "profit" then return v end
  return ns.SkillTabShown() and "skill" or "profit"
end
local function Filter() local f = DB().recipeFilter; return (f == "owned" or f == "missing") and f or "all" end

-- ---------------------------------------------------------------- list
local itemTip, costTip
local function hideCompare(t)
  for _, st in ipairs(t.shoppingTooltips or {}) do
    if st:IsShown() and st:GetOwner() == t then st:Hide() end
  end
end

local function tip(name, item)
  local t = CreateFrame("GameTooltip", name, UIParent, "GameTooltipTemplate")
  t:SetFrameStrata("TOOLTIP")
  if item then
    -- No "Equipped" comparison unless Shift is held.
    t.supportsItemComparison = false
    t:HookScript("OnUpdate", function(self) if not IsShiftKeyDown() then hideCompare(self) end end)
  end
  return t
end

-- Profit (value mode): green when you make gold, red when you lose it.
local function profitText(v)
  if v == nil or v == -math.huge then return "|cff808080no price|r" end
  local m = ns.Money(math.abs(v))
  return v >= 0 and ("|cff40c040+|r" .. m) or ("|cffff4040-|r" .. m)
end

-- Reagent lines. One you'd make yourself (craft or smelt) shows no cost of its own; instead a "»" line under it
-- for each of its materials, with what that much of it costs (nested reagents indent further).
local function qtyText(q)
  if q == math.floor(q) then return tostring(q) end
  return (("%.2f"):format(q):gsub("0+$", ""))
end
local function addReagentLines(lines, depth)
  depth = depth or 0
  for _, l in ipairs(lines) do
    local prefix = depth == 0 and "" or (string.rep("    ", depth - 1) .. "  |cff808080»|r ")
    local name = prefix .. qtyText(l.q) .. "x " .. ns.ItemColor(l.id) .. ns.ItemName(l.id) .. "|r"
    local made = l.u.craft and (l.u.src == "craft" or l.u.src == "smelt") and depth < 3
    if made then
      costTip:AddDoubleLine(name, "|cff808080" .. l.u.src .. "|r", 1, 1, 1)
      local r, sub = l.u.craft, {}
      local per = l.q / ns.Made(r)
      local reag = r[10]
      for i = 1, #reag, 2 do
        sub[#sub + 1] = { id = reag[i], q = reag[i + 1] * per, u = ns.UnitCost(reag[i]) }
      end
      addReagentLines(sub, depth + 1)
    else
      local r, g, b = 1, 1, 1
      if depth > 0 then r, g, b = 0.85, 0.85, 0.85 end
      costTip:AddDoubleLine(name, (l.u.p and ns.Money(l.u.p * l.q) or "?") .. " |cff808080" .. l.u.src .. "|r", r, g, b)
    end
  end
end

local function showRecipeTooltip(row)
  local x = row.x
  itemTip = itemTip or tip("BestSkillUpItemTip", true)
  costTip = costTip or tip("BestSkillUpCostTip")

  itemTip:SetOwner(frame, "ANCHOR_NONE")
  itemTip:ClearAllPoints()
  itemTip:SetPoint("TOPLEFT", frame, "TOPRIGHT", 2, 0)
  local out = x.r[2]
  if out and out > 0 then
    itemTip:SetHyperlink("item:" .. out)
    -- Auctionator only adds its price to GameTooltip, so add the line ourselves (for what one craft makes).
    local made = math.max(1, x.r[3] or 1)
    local ah = ns.AHPrice(out)
    itemTip:AddDoubleLine("Auction x" .. made, ah and ns.Money(ah * made) or "|cff808080no price|r", 0.4, 0.73, 1, 1, 1, 1)
  else
    itemTip:AddLine(x.r[1])
  end
  itemTip:Show()

  costTip:SetOwner(frame, "ANCHOR_NONE")
  costTip:ClearAllPoints()
  costTip:SetPoint("TOPLEFT", itemTip, "BOTTOMLEFT", 0, -2)
  costTip:AddLine(COLOURS[x.colour] .. x.r[1] .. "|r")
  if x.value then
    costTip:AddDoubleLine("Profit per craft", profitText(x.profit), 1, 1, 1)
  else
    costTip:AddDoubleLine(("%d%%  ·  %.2f crafts/pt"):format(x.p * 100, 1 / x.p), ns.Money(x.perPt) .. "/pt", 1, 1, 1)
  end
  addReagentLines(x.c.lines)
  costTip:AddDoubleLine("Cost", ns.Money(x.c.cost), 0.6, 0.6, 0.6)
  if x.c.back > 0 then
    local src = x.c.rsrc
    if src == "disenchant" then src = ns.SalvagerOn() and "D/E (salvager)" or "D/E" end
    costTip:AddDoubleLine("Back", ns.Money(x.c.back) .. " |cff808080" .. src .. "|r", 0.6, 0.6, 0.6)
  end
  if not x.value then costTip:AddDoubleLine("Net", ns.Money(x.c.net), 0.6, 0.6, 0.6) end
  if x.value and ns.DB.resale == "none" then costTip:AddLine("Valued at AH or vendor (resale is set to Ignore)", 0.6, 0.6, 0.6) end
  local o, y, g, gr = ns.Thresholds(x.r)
  costTip:AddLine(("|cffff8040%d|r |cffffff00%d|r |cff40c040%d|r |cff808080%d|r"):format(o, y, g, gr))
  if ns.OvertimeRank() > 0 and x.p > 0 and x.p < 1 then
    costTip:AddLine(("Includes Working Overtime %d/5 (%d%% fewer misses)"):format(ns.OvertimeRank(), ns.OvertimeBonus() * 100 + 0.5), 0.6, 0.6, 0.6)
  end
  local spec = not x.known and ns.SpecNeeded(x.id)
  if spec then costTip:AddLine("Needs " .. (ns.Data.specNames[spec] or spec) .. " (you haven't specialised yet)", 1, 0.82, 0) end
  if x.r.cook and ns.ChefRank() > 0 then
    costTip:AddLine(("Includes Master Chef %d/5 (%.2f made per craft)"):format(ns.ChefRank(), x.c.made), 0.6, 0.6, 0.6)
  end
  if x.r.corrected then
    local b = x.r.base
    costTip:AddLine(("Colours corrected from your game (Wowhead: %d %d %d %d)"):format(b[1], b[2], b[3], b[4]), 0.6, 0.6, 0.6)
  end
  if x.r.pinned then costTip:AddLine("Disenchant an item you already have. Odds estimated (Classic).", 0.6, 0.6, 0.6) end
  if not x.known and ns.Prof().scanned then costTip:AddLine("Not learned · " .. x.r[9], 1, 0.4, 0.4) end
  costTip:Show()
  UI.hovered = row
end

-- Recipes view: what it makes, when you can learn it, its colours and where it comes from.
local function showListTooltip(row)
  local x = row.x
  itemTip = itemTip or tip("BestSkillUpItemTip", true)
  costTip = costTip or tip("BestSkillUpCostTip")
  itemTip:SetOwner(frame, "ANCHOR_NONE")
  itemTip:ClearAllPoints()
  itemTip:SetPoint("TOPLEFT", frame, "TOPRIGHT", 2, 0)
  local out = x.r[2]
  if out and out > 0 then itemTip:SetHyperlink("item:" .. out) else itemTip:SetHyperlink("spell:" .. x.id) end
  itemTip:Show()
  costTip:SetOwner(frame, "ANCHOR_NONE")
  costTip:ClearAllPoints()
  costTip:SetPoint("TOPLEFT", itemTip, "BOTTOMLEFT", 0, -2)
  costTip:AddLine(x.r[1], 1, 1, 1)
  local o, y, g, gr = ns.Thresholds(x.r)
  costTip:AddDoubleLine("Learn at", tostring(o), 0.6, 0.6, 0.6, 1, 1, 1)
  costTip:AddLine(("|cffff8040%d|r |cffffff00%d|r |cff40c040%d|r |cff808080%d|r"):format(o, y, g, gr))
  costTip:AddDoubleLine("Source", x.r[9], 0.6, 0.6, 0.6, 1, 1, 1)
  local spec = ns.SpecNeeded(x.id)
  if spec then costTip:AddDoubleLine("Needs", ns.Data.specNames[spec] or tostring(spec), 0.6, 0.6, 0.6, 1, 1, 1) end
  if x.owned == true then costTip:AddLine("Learned", 0.25, 0.75, 0.25)
  elseif x.owned == false then costTip:AddLine("Not learned", 1, 0.4, 0.4)
  else costTip:AddLine("Open the profession window to see which you know", 0.6, 0.6, 0.6) end
  costTip:AddLine("Shift-click: Wowhead link", 0.5, 0.5, 0.5)
  costTip:Show()
  UI.hovered = row
end

-- Every recipe of the shown profession, by the skill it's learned at.
local function recipeList()
  local P = ns.Data.professions[ns.active]
  local prof = ns.Prof()
  local scanned = prof.scanned
  local filter = Filter()
  local out, owned, total = {}, 0, 0
  for id, r in pairs(P and P.recipes or {}) do
    if not r.pinned and (prof.known[id] or not ns.SpecBlocked(id)) then
      local known = prof.known[id] and true or false
      total = total + 1
      if known then owned = owned + 1 end
      local keep = filter == "all" or not scanned or (filter == "owned") == known
      if keep then
        local owned            -- true / false, or nil when the profession hasn't been scanned yet
        if scanned then owned = known elseif known then owned = true end
        out[#out + 1] = { id = id, r = r, owned = owned }
      end
    end
  end
  table.sort(out, function(a, b)
    if a.r[5] ~= b.r[5] then return a.r[5] < b.r[5] end
    return a.r[1] < b.r[1]
  end)
  return out, owned, total, scanned
end

local function hideTooltips()
  UI.hovered = nil
  if itemTip then itemTip:Hide() end
  if costTip then costTip:Hide() end
end

-- Re-draw when item data arrives (first hover of an uncached item).
local loader = CreateFrame("Frame")
loader:RegisterEvent("GET_ITEM_INFO_RECEIVED")
loader:SetScript("OnEvent", function(_, _, id)
  local row = UI.hovered
  if row and row.x and row.x.r[2] == id and row:IsMouseOver() then
    if row.x.listView then showListTooltip(row) else showRecipeTooltip(row) end
  end
end)

local function makeRow(i)
  local b = CreateFrame("Button", nil, frame)
  b:SetSize(W - 24, ROW_H)
  b:SetPoint("TOPLEFT", 8, -TOP - (i - 1) * ROW_H)
  b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
  b.left = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.left:SetPoint("LEFT", 2, 0); b.left:SetWidth(190); b.left:SetJustifyH("LEFT"); b.left:SetWordWrap(false)
  b.mid = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.mid:SetPoint("LEFT", 194, 0); b.mid:SetWidth(36); b.mid:SetJustifyH("RIGHT")
  b.right = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.right:SetPoint("RIGHT", -2, 0); b.right:SetJustifyH("RIGHT")
  skinFont(b.left); skinFont(b.mid); skinFont(b.right)
  b:SetScript("OnEnter", function(self)
    if not self.x then return end
    if self.x.listView then showListTooltip(self) else showRecipeTooltip(self) end
  end)
  b:SetScript("OnLeave", hideTooltips)
  b:SetScript("OnClick", function(self)
    if not self.x then return end
    if IsShiftKeyDown() then UI.ShowLink(self.x) else ns.SelectRecipe(self.x.id) end
  end)
  return b
end

-- ---------------------------------------------------------------- scrolling
local function maxOffset() return math.max(0, #list - ROWS) end

local function updateScrollbar()
  local n = #list
  if showOpts or n <= ROWS then scrollTrack:Hide(); return end
  scrollTrack:Show()
  local h = scrollTrack:GetHeight()
  local th = math.max(16, h * ROWS / n)
  scrollThumb:SetHeight(th)
  scrollThumb:ClearAllPoints()
  scrollThumb:SetPoint("TOP", scrollTrack, "TOP", 0, -(h - th) * offset / maxOffset())
end

local renderRows
local function scrollTo(o)
  o = math.max(0, math.min(maxOffset(), math.floor(o + 0.5)))
  if o == offset then return end
  offset = o
  hideTooltips()
  renderRows()
end

local listInfo = {}
function renderRows()
  local scanned = ns.Prof().scanned
  local n = #list
  if View() == "recipes" and not showOpts then
    local range = n > ROWS and ("%d-%d of %d"):format(offset + 1, math.min(offset + ROWS, n), n) or tostring(n)
    summary:SetText(listInfo.scanned and ("%s · you know %d of %d"):format(range, listInfo.owned, listInfo.total)
      or (range .. " recipes · open the profession to see which you know"))
    local skill = ns.Prof().skill
    for i = 1, ROWS do
      local x, b = list[offset + i], rows[i]
      if x then
        b.x = x
        local r = x.r
        if r[2] > 0 and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, r[2]) end
        local col = not skill and "|cffffffff" or (skill < r[5] and "|cff9a6a6a") or COLOURS[ns.Colour(r, skill)]
        b.left:SetText(col .. r[1] .. "|r" .. (x.owned == false and " |cffff6060*|r" or ""))
        b.mid:SetText(tostring(r[5]))
        b.right:SetText((x.owned == true and "|cff40c040" or "|cff909090") .. r[9] .. "|r")
        b:Show()
      else
        b.x = nil; b:Hide()
      end
    end
    updateScrollbar()
    return
  end
  local what = View() == "profit" and "recipes by profit" or "options"
  if n > ROWS then
    summary:SetText(("%d-%d of %d %s"):format(offset + 1, math.min(offset + ROWS, n), n, what))
  else
    summary:SetText(n .. " " .. what)
  end
  for i = 1, ROWS do
    local x, b = list[offset + i], rows[i]
    if x and not showOpts then
      b.x = x
      if x.r[2] > 0 and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, x.r[2]) end
      b.left:SetText(COLOURS[x.colour] .. x.r[1] .. "|r" .. ((not x.known and scanned) and " |cffff6060*|r" or ""))
      if x.value then
        b.mid:SetText("")
        b.right:SetText(profitText(x.profit))
      else
        b.mid:SetText(("%d%%"):format(x.p * 100))
        b.right:SetText(ns.Money(x.perPt))
      end
      b:Show()
    else
      b.x = nil; b:Hide()
    end
  end
  updateScrollbar()
end

-- Sortable columns. Each view's columns: what they sort by, the first direction on click, and the tie-break.
-- No saved sort = the list's own order (cost per point / profit / learn level), shown on its column.
local HUGE = math.huge
local function nameOf(x) return x.r[1] or "" end
local SORTS = {
  skill = {
    left = { first = "asc", default = false, cmp = function(a, b) return nameOf(a), nameOf(b), a.perPt or HUGE, b.perPt or HUGE end },
    mid = { first = "desc", cmp = function(a, b) return a.p or 0, b.p or 0, a.perPt or HUGE, b.perPt or HUGE end },
    right = { first = "asc", default = "asc", cmp = function(a, b) return a.perPt or HUGE, b.perPt or HUGE, -(a.p or 0), -(b.p or 0) end },
  },
  profit = {
    left = { first = "asc", cmp = function(a, b) return nameOf(a), nameOf(b), -(a.profit or -HUGE), -(b.profit or -HUGE) end },
    right = { first = "desc", default = "desc", cmp = function(a, b) return a.profit or -HUGE, b.profit or -HUGE, nameOf(a), nameOf(b) end },
  },
  recipes = {
    left = { first = "asc", cmp = function(a, b) return nameOf(a), nameOf(b), a.r[5] or 0, b.r[5] or 0 end },
    mid = { first = "asc", default = "asc", cmp = function(a, b) return a.r[5] or 0, b.r[5] or 0, nameOf(a), nameOf(b) end },
    right = { first = "asc", cmp = function(a, b) return a.r[9] or "", b.r[9] or "", a.r[5] or 0, b.r[5] or 0 end },
  },
}
-- The saved sort for a view, or its default: column, "asc"/"desc", and whether it's the default.
local function sortFor(view)
  local saved = DB().sorts and DB().sorts[view]
  if saved and SORTS[view][saved.col] then return saved.col, saved.dir, false end
  for col, c in pairs(SORTS[view]) do if c.default then return col, c.default, true end end
end
-- Rows with no price (cost per point or profit unknown) always go last, and the pinned Disenchant row first,
-- whichever way the column is sorted.
local function unpriced(x, view)
  if view == "skill" then return x.perPt == nil or x.perPt == HUGE end
  if view == "profit" then return x.profit == nil or x.profit == -HUGE end
  return false
end
local function applySort(view)
  local col, dir, isDefault = sortFor(view)
  if isDefault or not col then return end      -- the list's own order already
  local cmp, desc = SORTS[view][col].cmp, dir == "desc"
  table.sort(list, function(a, b)
    if (a.r and a.r.pinned) ~= (b.r and b.r.pinned) then return (a.r and a.r.pinned) and true or false end
    local ua, ub = unpriced(a, view), unpriced(b, view)
    if ua ~= ub then return ub end
    local a1, b1, a2, b2 = cmp(a, b)
    if a1 ~= b1 then if desc then return a1 > b1 else return a1 < b1 end end
    if a2 ~= b2 then return a2 < b2 end
    return (a.id or 0) < (b.id or 0)
  end)
end
function UI.SortBy(col)
  local view = View()
  if not SORTS[view][col] then return end
  local cur, dir = sortFor(view)
  DB().sorts = DB().sorts or {}
  if cur == col then dir = (dir == "asc") and "desc" or "asc" else dir = SORTS[view][col].first end
  local d = SORTS[view][col].default
  if d and d == dir then DB().sorts[view] = nil else DB().sorts[view] = { col = col, dir = dir } end   -- back at the default: forget it
  UI.Update()
end
UI.SORTS = SORTS

local function fillList()
  if View() == "recipes" then
    local owned, total, scanned
    list, owned, total, scanned = recipeList()
    for _, x in ipairs(list) do x.listView = true end
    listInfo = { owned = owned, total = total, scanned = scanned }
  elseif View() == "profit" then
    list = ns.EvaluateValue()
  else
    list = ns.Evaluate()
  end
  applySort(View())
  local key = ns.active .. View() .. Filter()
  if listFor ~= key then offset, listFor = 0, key end   -- new profession, tab or filter: back to the top
  offset = math.min(offset, maxOffset())
  renderRows()
end

function UI.ScrollInfo() return offset, #list, ROWS end
function UI.CurrentList() return list end

-- Mouse wheel: 3 rows a notch, a page with Shift. The bar on the right can be dragged or clicked.
local function buildScroll()
  frame:EnableMouseWheel(true)
  frame:SetScript("OnMouseWheel", function(_, delta)
    if showOpts then return end
    scrollTo(offset - delta * (IsShiftKeyDown() and ROWS or 3))
  end)
  scrollTrack = CreateFrame("Button", nil, frame)
  scrollTrack:SetPoint("TOPRIGHT", -6, -TOP)
  scrollTrack:SetSize(6, ROWS * ROW_H)
  local bg = scrollTrack:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints(); bg:SetColorTexture(1, 1, 1, 0.08)
  scrollThumb = CreateFrame("Frame", nil, scrollTrack)
  scrollThumb:SetWidth(6)
  local tex = scrollThumb:CreateTexture(nil, "ARTWORK")
  tex:SetAllPoints(); tex:SetColorTexture(0.91, 0.76, 0.35, 0.7)
  local function offsetAtCursor()
    local _, y = GetCursorPosition()
    y = y / scrollTrack:GetEffectiveScale()
    local top, h = scrollTrack:GetTop(), scrollTrack:GetHeight()
    local th = scrollThumb:GetHeight()
    local frac = (top - y - th / 2) / math.max(1, h - th)
    return frac * maxOffset()
  end
  scrollTrack:SetScript("OnMouseDown", function(self)
    scrollTo(offsetAtCursor())
    self:SetScript("OnUpdate", function() scrollTo(offsetAtCursor()) end)
  end)
  scrollTrack:SetScript("OnMouseUp", function(self) self:SetScript("OnUpdate", nil) end)
  scrollTrack:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end)
  scrollTrack:Hide()
end

-- Addons can't open a browser: show the Wowhead URL ready to copy.
local linkFrame
function UI.ShowLink(x)
  local url = "https://www.wowhead.com/forever/spell=" .. x.id
  if not linkFrame then
    local f = CreateFrame("Frame", "BestSkillUpLinkFrame", UIParent, "BackdropTemplate")
    f:SetSize(380, 64); f:SetPoint("CENTER", 0, 120)
    f:SetFrameStrata("DIALOG"); f:SetToplevel(true); f:EnableMouse(true)
    f:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
      tile = true, tileSize = 16, edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    f:SetBackdropColor(0.06, 0.05, 0.04, 0.97); f:SetBackdropBorderColor(0.55, 0.45, 0.25, 1)
    f.label = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    f.label:SetPoint("TOPLEFT", 10, -9)
    local eb = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
    eb:SetSize(350, 20); eb:SetPoint("BOTTOM", 2, 10); eb:SetAutoFocus(false)
    eb:SetScript("OnTextChanged", function(self, user) if user then self:SetText(f.url); self:HighlightText() end end)
    eb:SetScript("OnEnterPressed", function() f:Hide() end)
    eb:SetScript("OnEscapePressed", function() f:Hide() end)
    eb:SetScript("OnEditFocusLost", function() f:Hide() end)
    eb:SetScript("OnKeyUp", function(_, key) if key == "C" and IsControlKeyDown() then C_Timer.After(0.05, function() f:Hide() end) end end)
    f.eb = eb
    linkFrame = f
    skinFont(f.label)
    if skin then f:SetBackdrop(nil); skin.Panel(f); skin.EditBox(eb) end
  end
  linkFrame.url = url
  linkFrame.label:SetText(x.r[1] .. "  ·  Ctrl+C")
  linkFrame:Show()
  linkFrame.eb:SetText(url)
  linkFrame.eb:SetFocus()
  linkFrame.eb:HighlightText()
end

-- ---------------------------------------------------------------- options
local function header(parent, text, y)
  local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  fs:SetPoint("TOPLEFT", 4, y); fs:SetText(text)
  skinFont(fs)
end

local function check(parent, label, x, y, get, set)
  local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
  cb:SetSize(20, 20); cb:SetPoint("TOPLEFT", x, y)
  local fs = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  fs:SetPoint("LEFT", cb, "RIGHT", 0, 1); fs:SetText(label)
  skinFont(fs)
  cb:SetScript("OnClick", function(self) set(self:GetChecked() and true or false); UI.SyncOptions(); ns.Refresh(0) end)
  cb.get = get
  checks[#checks + 1] = cb
  return cb
end

local function numBox(parent, label, x, y, key)
  local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  fs:SetPoint("TOPLEFT", x, y - 4); fs:SetText(label)
  skinFont(fs)
  local eb = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
  eb:SetSize(30, 16); eb:SetPoint("LEFT", fs, "RIGHT", 8, 0)
  eb:SetAutoFocus(false); eb:SetNumeric(true); eb:SetMaxLetters(3)
  skinBoxes[#skinBoxes + 1] = eb
  eb:SetScript("OnShow", function(self) self:SetText(tostring(DB()[key])) end)
  local function commit(self)
    local v = tonumber(self:GetText()); if v then DB()[key] = math.min(100, v) end
    self:SetText(tostring(DB()[key])); self:ClearFocus(); ns.Refresh(0)
  end
  eb:SetScript("OnEnterPressed", commit)
  eb:SetScript("OnEditFocusLost", commit)
  eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
end

local function buildOptions()
  opts = CreateFrame("Frame", nil, frame)
  opts:SetPoint("TOPLEFT", 8, -HEAD); opts:SetPoint("BOTTOMRIGHT", -8, 28)
  opts:Hide()
  local src, rg = DB().sources, DB().reagents
  local y = 0
  header(opts, "Recipe sources", y); y = y - 14
  local cols = { 0, 108, 216 }
  local items = { { "Trainer", "trainer" }, { "Vendor", "vendor" }, { "Drop", "drop" }, { "Quest", "quest" }, { "Other", "other" } }
  for i, it in ipairs(items) do
    local c, r = (i - 1) % 3, math.floor((i - 1) / 3)
    check(opts, it[1], cols[c + 1], y - r * 20, function() return DB().sources[it[2]] end, function(v) DB().sources[it[2]] = v end)
  end
  check(opts, "Unlearned", cols[3], y - 20, function() return DB().includeUnlearned end, function(v) DB().includeUnlearned = v end)
  y = y - 48

  header(opts, "Reagent sources", y); y = y - 14
  check(opts, "Vendor", cols[1], y, function() return DB().reagents.vendor end, function(v) DB().reagents.vendor = v end)
  check(opts, "Auction House", cols[2], y, function() return DB().reagents.ah end, function(v) DB().reagents.ah = v end)
  check(opts, "Wowhead avg", cols[3], y, function() return DB().useWH end, function(v) DB().useWH = v end)
  check(opts, "Craft", cols[1], y - 20, function() return DB().reagents.craft end, function(v) DB().reagents.craft = v end)
  check(opts, "Smelt (Mining)", cols[2], y - 20, function() return DB().reagents.smelt end, function(v) DB().reagents.smelt = v end)
  y = y - 48

  header(opts, "Value of crafted items", y); y = y - 14
  for i, it in ipairs({ { "Ignore", "none" }, { "Vendor", "vendor" }, { "AH or vendor", "ah" } }) do
    check(opts, it[1], cols[i], y, function() return DB().resale == it[2] end, function() DB().resale = it[2] end)
  end
  check(opts, "Disenchant", cols[1], y - 20, function() return ns.UseDisenchant() end, function(v) DB().disenchant = v end)
  check(opts, "Arcane Salvager", cols[2], y - 20, function() return ns.SalvagerOn() end, function(v) DB().salvagerBonus = v and true or false end)
  check(opts, "Skill-ups at max", cols[3], y - 20, function() return DB().skillupsAtMax == true end, function(v) DB().skillupsAtMax = v and true or false end)
  y = y - 46
  numBox(opts, "AH cut %", 4, y, "ahCut")
  numBox(opts, "Sell-through %", 112, y, "ahSellThrough")
  y = y - 30

  -- Legacy talent ranks (this character): - n/5 +
  local function rankRow(label, key, rankFn)
    local lbl = opts:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lbl:SetPoint("TOPLEFT", 4, y - 3); lbl:SetText(label)
    local function stepper(text, x, delta)
      local b = CreateFrame("Button", nil, opts, "UIPanelButtonTemplate")
      b:SetSize(20, 18); b:SetPoint("TOPLEFT", x, y); b:SetText(text)
      b:SetScript("OnClick", function()
        ns.CDB[key] = math.max(0, math.min(5, rankFn() + delta))
        UI.SyncOptions(); ns.Refresh(0)
      end)
    end
    stepper("-", 112, -1)
    local txt = opts:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    txt:SetPoint("TOPLEFT", 136, y - 3)
    stepper("+", 166, 1)
    local note = opts:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    note:SetPoint("TOPLEFT", 192, y - 3); note:SetText("Legacy talent")
    y = y - 22
    return txt
  end
  overtimeText = rankRow("Working Overtime", "overtime", ns.OvertimeRank)
  chefText = rankRow("Master Chef", "chef", ns.ChefRank)
end

function UI.SyncOptions()
  for _, cb in ipairs(checks) do cb:SetChecked(cb.get() and true or false) end
  if overtimeText then overtimeText:SetText(("%d/5"):format(ns.OvertimeRank())) end
  if chefText then chefText:SetText(("%d/5"):format(ns.ChefRank())) end
  if unlearnedCB then unlearnedCB:SetChecked(DB().includeUnlearned) end
end

-- ---------------------------------------------------------------- frame
function UI.Update()
  if not frame or not frame:IsShown() then return end
  local c = ns.Prof()
  frame.title:SetText("BSU · " .. ns.ProfName() .. " " .. (c.skill and (c.skill .. "/" .. (c.maxSkill or "?")) or "?"))
  optBtn:SetText(showOpts and "Back" or "Options")
  opts:SetShown(showOpts)
  local rv = View() == "recipes"
  unlearnedCB:SetShown(not showOpts and not rv)
  local tx = 8
  for _, t in ipairs(tabs) do
    local shown = t.view ~= "skill" or ns.SkillTabShown()
    t:SetShown(shown)
    if shown then t:ClearAllPoints(); t:SetPoint("TOPLEFT", tx, -30); tx = tx + 60 end
  end
  for _, t in ipairs(tabs) do
    if t.view == View() and not showOpts then t:LockHighlight(); t.text:SetTextColor(1, 0.82, 0) else t:UnlockHighlight(); t.text:SetTextColor(0.75, 0.75, 0.75) end
  end
  for _, fb in ipairs(filterBtns) do
    fb:SetShown(rv and not showOpts)
    if fb.filter == Filter() then fb:LockHighlight(); fb.text:SetTextColor(1, 0.82, 0) else fb:UnlockHighlight(); fb.text:SetTextColor(0.75, 0.75, 0.75) end
  end
  local heads = { skill = { "Item", "Skill-up %", "Cost per point" }, profit = { "Item", "", "Profit per craft" },
    recipes = { "Recipe", "Learned at", "Source" } }
  local h = heads[View()]
  colHead:SetShown(not showOpts)
  local scol, sdir = sortFor(View())
  for _, col in ipairs({ "left", "mid", "right" }) do
    local label = h[col == "left" and 1 or col == "mid" and 2 or 3]
    local sortable = label ~= "" and SORTS[View()][col] ~= nil
    local arrow = ""
    if sortable and col == scol then
      arrow = sdir == "desc" and " |TInterface\\Buttons\\Arrow-Down-Up:10:10|t" or " |TInterface\\Buttons\\Arrow-Up-Up:10:10|t"
    end
    colHead[col]:SetText(label .. arrow)
    if col == scol then colHead[col]:SetTextColor(1, 1, 1) else colHead[col]:SetTextColor(1, 0.82, 0) end
    colHead.btn[col]:SetShown(sortable)
  end
  UI.SyncOptions()
  fillList()
  if showOpts then summary:SetText("") end
end

local function anchor()
  frame:ClearAllPoints()
  local p = DB().point
  if p then frame:SetPoint(p[1], UIParent, p[2], p[3], p[4])
  elseif ProfessionsFrame and ProfessionsFrame:IsShown() then frame:SetPoint("TOPLEFT", ProfessionsFrame, "TOPRIGHT", 2, 0)
  elseif TradeSkillFrame and TradeSkillFrame:IsShown() then frame:SetPoint("TOPLEFT", TradeSkillFrame, "TOPRIGHT", 2, 0)
  else frame:SetPoint("CENTER") end
end

local function build()
  frame = CreateFrame("Frame", "BestSkillUpFrame", UIParent, "BackdropTemplate")
  frame:SetSize(W, TOP + ROWS * ROW_H + 30)
  frame:SetFrameStrata("HIGH")
  frame:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
  frame:SetBackdropColor(0.06, 0.05, 0.04, 0.95)
  frame:SetBackdropBorderColor(0.55, 0.45, 0.25, 1)
  frame:SetMovable(true); frame:EnableMouse(true); frame:SetClampedToScreen(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local a, _, b, x, y = self:GetPoint()
    DB().point = { a, b, x, y }
  end)
  frame:Hide()
  tinsert(UISpecialFrames, "BestSkillUpFrame")

  frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  frame.title:SetPoint("TOPLEFT", 10, -10)
  -- Click the title to show the next profession.
  local switch = CreateFrame("Button", nil, frame)
  switch:SetPoint("TOPLEFT", frame.title, "TOPLEFT", -2, 2)
  switch:SetPoint("BOTTOMRIGHT", frame.title, "BOTTOMRIGHT", 2, -2)
  switch:SetScript("OnClick", function() ns.CycleActive(); ns.Refresh(0) end)
  switch:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText("Click to show the next profession", 1, 1, 1); GameTooltip:Show()
  end)
  switch:SetScript("OnLeave", function() GameTooltip:Hide() end)
  local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
  frame.close = close
  close:SetPoint("TOPRIGHT", 2, 2)
  close:SetScript("OnClick", function() frame:Hide(); openedBySlash = false; dismissed = true end)

  unlearnedCB = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
  unlearnedCB:SetSize(20, 20); unlearnedCB:SetPoint("TOPRIGHT", -50, -6)
  local ul = unlearnedCB:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  ul:SetPoint("LEFT", unlearnedCB, "RIGHT", 0, 1); ul:SetText("All")
  frame.unlearnedLabel = ul
  unlearnedCB:SetScript("OnClick", function(self) DB().includeUnlearned = self:GetChecked() and true or false; ns.Refresh(0) end)

  -- Tab row: Skill-ups | Recipes, and (Recipes) All / Owned / Missing.
  local function smallButton(text, w, x, onClick)
    local b = CreateFrame("Button", nil, frame)
    b:SetSize(w, 18); b:SetPoint("TOPLEFT", x, -30)
    local bg = b:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(1, 1, 1, 0.06)
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("CENTER"); b.text:SetText(text)
    skinFont(b.text)
    b:SetScript("OnClick", onClick)
    return b
  end
  for i, t in ipairs({ { "Skill-ups", "skill" }, { "Profit", "profit" }, { "Recipes", "recipes" } }) do
    local b = smallButton(t[1], 58, 8 + (i - 1) * 60, function()
      DB().view = t[2]; showOpts = false; hideTooltips(); UI.Update()
    end)
    b.view = t[2]; tabs[#tabs + 1] = b
  end
  for i, f in ipairs({ { "All", "all" }, { "Owned", "owned" }, { "Missing", "missing" } }) do
    local b = smallButton(f[1], 46, W - 8 - 3 * 48 + (i - 1) * 48 + 4, function()
      DB().recipeFilter = f[2]; hideTooltips(); UI.Update()
    end)
    b.filter = f[2]; filterBtns[#filterBtns + 1] = b
  end

  -- Column headers, lined up with the row columns; the labels follow the tab (UI.Update).
  colHead = CreateFrame("Frame", nil, frame)
  colHead:SetPoint("TOPLEFT", 8, -HEAD); colHead:SetSize(W - 24, 14)
  local function headText(point, x, w, justify)
    local fs = colHead:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fs:SetPoint(point, x, 1); if w then fs:SetWidth(w) end; fs:SetJustifyH(justify)
    skinFont(fs)
    return fs
  end
  colHead.left = headText("LEFT", 2, 150, "LEFT")
  colHead.mid = headText("RIGHT", -(W - 24 - 230), 70, "RIGHT")   -- right edge = the rows' middle column
  colHead.right = headText("RIGHT", -2, 100, "RIGHT")
  -- Click a header to sort by it; click again to reverse.
  colHead.btn = {}
  for _, col in ipairs({ "left", "mid", "right" }) do
    local b = CreateFrame("Button", nil, colHead)
    b:SetAllPoints(colHead[col]); b:SetHeight(14)
    b:SetScript("OnClick", function() UI.SortBy(col) end)
    b:SetScript("OnEnter", function() colHead[col]:SetAlpha(0.75) end)
    b:SetScript("OnLeave", function() colHead[col]:SetAlpha(1) end)
    colHead.btn[col] = b
  end
  local line = colHead:CreateTexture(nil, "ARTWORK")
  line:SetColorTexture(1, 0.82, 0, 0.25); line:SetHeight(1)
  line:SetPoint("BOTTOMLEFT", 0, 0); line:SetPoint("BOTTOMRIGHT", 0, 0)

  rows = {}
  for i = 1, ROWS do rows[i] = makeRow(i) end
  buildScroll()
  buildOptions()

  summary = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  summary:SetPoint("BOTTOMLEFT", 10, 10)

  optBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
  optBtn:SetSize(70, 18); optBtn:SetPoint("BOTTOMRIGHT", -8, 7)
  optBtn:SetScript("OnClick", function() showOpts = not showOpts; UI.Update() end)

  frame:SetScript("OnShow", function() anchor(); ns.ClearCache(); UI.Update() end)
  if skin then UI.ApplySkin(skin) end
end

-- EllesmereUI theme (its public skinning API). Safe to call more than once.
function UI.ApplySkin(S)
  skin = S
  if not frame then return end
  frame:SetBackdrop(nil)
  S.Shell(frame)
  S.CloseButton(frame.close)
  S.Button(optBtn)
  S.Checkbox(unlearnedCB)
  for _, cb in ipairs(checks) do S.Checkbox(cb) end
  for _, eb in ipairs(skinBoxes) do S.EditBox(eb) end
  S.Font(frame.title); S.Font(summary); S.Font(frame.unlearnedLabel)
  for _, fs in ipairs(skinFonts) do S.Font(fs) end
  if linkFrame then linkFrame:SetBackdrop(nil); S.Panel(linkFrame); S.EditBox(linkFrame.eb) end
end

if EllesmereUI and EllesmereUI.RegisterSkin then
  EllesmereUI.RegisterSkin("BestSkillUp", function(S) UI.ApplySkin(S) end)
end

function UI.Init() if not frame then build() end end
function UI.ShowView(v)
  UI.Init()
  DB().view = v; showOpts = false; hideTooltips()
  if frame:IsShown() then UI.Update() else openedBySlash = true; frame:Show() end
end
function UI.Toggle()
  UI.Init()
  if frame:IsShown() then frame:Hide(); openedBySlash = false else openedBySlash = true; frame:Show() end
end
function UI.ShowOptions()
  UI.Init(); showOpts = true
  if not frame:IsShown() then openedBySlash = true; frame:Show() else UI.Update() end
end
function UI.OnProfessionShown()
  UI.Init()
  if DB().shown and not dismissed and not frame:IsShown() then frame:Show() end
end
function UI.OnProfessionHidden()
  dismissed = false
  if frame and frame:IsShown() and not openedBySlash then frame:Hide() end
end
function UI.ResetPosition() if frame then anchor() end end
