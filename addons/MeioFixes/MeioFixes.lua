local ADDON = ...

-- Errors stopped, per fix: this session and in all (MeioFixesDB). Shown by /meiofixes so the
-- fixes can be seen working; nothing else reads them.
local FIXES = {
	{ key = "ahClick", label = "clicking an auction before it loads" },
	{ key = "deposit", label = "posting a trade good with no deposit" },
	{ key = "professions", label = "the profession window after a talent change" },
}
local SCROLL = "recipeScroll"
local session = { ahClick = 0, deposit = 0, professions = 0, [SCROLL] = 0 }
local db

local function Stopped(key)
	session[key] = session[key] + 1
	if db then db[key] = (db[key] or 0) + 1 end
end

-- Profession recipe list: each row registers for RefreshCraftableCount in OnShow and again
-- in OnHide (meant to unregister), so rows released back to the ScrollBox pool keep the
-- callback after losing their GetElementData accessor, and the next refresh
-- (PLAYER_TALENT_UPDATE) errors in SetCraftableCount. Drop the callback for released rows.
-- The release hides the row (OnHide re-registers) after OnReleasedFrame fires, and then
-- strips the accessors, so check on the next frame.
local REFRESH_EVENT = "ProfessionsRecipeListMixin.Event.RefreshCraftableCount"
local owner = {}
local watched = setmetatable({}, { __mode = "k" })

-- a dropped row would have errored at the next refresh: one error per refresh, as BugSack
-- shows it
local dropped

local function registered(row)
	for _, callbacks in pairs(EventRegistry:GetCallbackTables()) do
		local byOwner = callbacks[REFRESH_EVENT]
		if byOwner and byOwner[row] then return true end
	end
end

local function onReleased(_, row)
	C_Timer.After(0, function()
		if row.GetElementData then return end
		if registered(row) then dropped = true end
		EventRegistry:UnregisterCallback(REFRESH_EVENT, row)
	end)
end

local function onRefresh()
	if dropped then
		dropped = nil
		Stopped("professions")
	end
end

local function watch(list)
	local view = list and list.ScrollBox and list.ScrollBox:GetView()
	if not view or watched[view] then return end
	if not next(watched) then
		EventRegistry:RegisterCallback(REFRESH_EVENT, onRefresh, owner)
	end
	watched[view] = true
	view:RegisterCallback(ScrollBoxListViewMixin.Event.OnReleasedFrame, onReleased, owner)
end

-- Recipe list during a search: Init rebuilds the list on every TRADE_SKILL_LIST_UPDATE (a
-- craft, bags changing) and, with text in the search box, always scrolls it to the top. Same
-- profession and same text as last time: put it back. Init's own reset fires OnScroll too, so
-- the offset wanted is the last one from an earlier frame.
local function keepScroll(page)
	local list = page and page.RecipeList
	local box = list and list.ScrollBox
	if not (box and box.ScrollToOffset and list.SearchBox and page.Init) then return end
	local offset, offsetAt, before = 0, 0, 0
	box:RegisterCallback(BaseScrollBoxEvents.OnScroll, function()
		local now = GetTime()
		if now ~= offsetAt then before, offsetAt = offset, now end
		offset = box:GetDerivedScrollOffset()
	end, owner)

	local lastText, lastProfession
	hooksecurefunc(page, "Init", function(_, info)
		local text = list.SearchBox:GetText() or ""
		local profession = info and info.professionID
		local same = text ~= "" and text == lastText and profession == lastProfession
		lastText, lastProfession = text, profession
		-- openRecipeID: Blizzard scrolled to a recipe on purpose
		if not same or info.openRecipeID then return end
		local wanted = offsetAt == GetTime() and before or offset
		if wanted - box:GetDerivedScrollOffset() < 1 then return end
		box:ScrollToOffset(wanted, ScrollBoxConstants.NoScrollInterpolation)
		if box:GetDerivedScrollOffset() >= 1 then Stopped(SCROLL) end
	end)
end

local professionsWatched
local function watchProfessions()
	local frame = ProfessionsFrame
	if not frame then return end
	if not professionsWatched then
		professionsWatched = true
		keepScroll(frame.CraftingPage)
	end
	watch(frame.CraftingPage and frame.CraftingPage.RecipeList)
	local browse = frame.OrdersPage and frame.OrdersPage.BrowseFrame
	watch(browse and browse.RecipeList)
end

-- AH Browse: SelectBrowseResult indexes C_AuctionHouse.GetItemKeyInfo (nilable) unchecked,
-- so clicking a result whose item info hasn't arrived errors. Rows click on mouse up: a
-- row without info is disabled on mouse down, which drops that one click instead of
-- erroring, and re-enabled after the mouse up (or by Blizzard's initializer on reuse).
-- Only Enable/Disable and our own hooked scripts: Blizzard's click path stays untainted.
-- Every result's info is asked for as results arrive, so this rarely triggers.
local guarded = setmetatable({}, { __mode = "k" })

local function infoMissing(row)
	local key = row.rowData and row.rowData.itemKey
	return key and not C_AuctionHouse.GetItemKeyInfo(key)
end

local function onRowDown(row, button)
	if button ~= "LeftButton" or IsModifiedClick("DRESSUP") then return end
	if not infoMissing(row) then return end
	guarded[row] = true
	row:Disable()
	Stopped("ahClick")
end

local function onRowUp(row)
	if not guarded[row] then return end
	C_Timer.After(0, function()
		if guarded[row] then
			guarded[row] = nil
			row:Enable()
		end
	end)
end

local hooked = setmetatable({}, { __mode = "k" })

local function onRowAcquired(_, row)
	-- released between mouse down and up: don't hand the row back disabled
	if guarded[row] then row:Enable() end
	guarded[row] = nil
	if hooked[row] then return end
	hooked[row] = true
	row:HookScript("OnMouseDown", onRowDown)
	row:HookScript("OnMouseUp", onRowUp)
end

local function warmItemKeys()
	for _, r in ipairs(C_AuctionHouse.GetBrowseResults() or {}) do
		if r.itemKey then C_AuctionHouse.GetItemKeyInfo(r.itemKey) end
	end
end

-- Commodity Sell frame: GetDepositAmount returns C_AuctionHouse.CalculateCommodityDeposit,
-- which is nilable (Forever gives nil for trade goods at times), and CanPostItem compares
-- GetMoney() with it: an error on Post or on any post-state update. Fall back to the item
-- deposit, else 0, so Post goes ahead and the server decides; Blizzard's value whenever it
-- has one. Replacing this one method taints the Post click; PostCommodity only needs the
-- hardware event, which the click still carries (TSM posts from addon code the same way).
-- Asked for on every post-state update: count once per item until Blizzard has a deposit.
local depositCounted

local function itemID(cf)
	local ok, id = pcall(function() return C_Item.GetItemID(cf:GetItem()) end)
	return ok and id or true
end

local function fixCommodityDeposit(cf)
	if not cf or not cf.GetDepositAmount then return end
	local blizzard = cf.GetDepositAmount
	cf.GetDepositAmount = function(self)
		local deposit = blizzard(self)
		if deposit then
			depositCounted = nil
			return deposit
		end
		local id = itemID(self)
		if depositCounted ~= id then
			depositCounted = id
			Stopped("deposit")
		end
		local ok, asItem = pcall(C_AuctionHouse.CalculateItemDeposit, self:GetItem(),
			self:GetDuration(), self:GetQuantity())
		return ok and asItem or 0
	end
end

local ahWatched
local function watchAuctionHouse()
	local ah = AuctionHouseFrame
	if not ah or ahWatched then return end
	ahWatched = true
	local list = ah.BrowseResultsFrame and ah.BrowseResultsFrame.ItemList
	if list and list.ScrollBox then
		list.ScrollBox:RegisterCallback(ScrollBoxListMixin.Event.OnAcquiredFrame,
			onRowAcquired, owner)
	end
	fixCommodityDeposit(ah.CommoditiesSellFrame)
end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
f:RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_ADDED")
f:SetScript("OnEvent", function(_, event, name)
	if event ~= "ADDON_LOADED" then
		warmItemKeys()
	elseif name == ADDON then
		MeioFixesDB = MeioFixesDB or {}
		db = MeioFixesDB
	elseif name == "Blizzard_Professions" then
		watchProfessions()
	elseif name == "Blizzard_AuctionHouseUI" then
		watchAuctionHouse()
	end
end)
if C_AddOns.IsAddOnLoaded("Blizzard_Professions") then watchProfessions() end
if C_AddOns.IsAddOnLoaded("Blizzard_AuctionHouseUI") then watchAuctionHouse() end

local PREFIX = "|cffb090ffMeioFixes:|r "
local function say(line) DEFAULT_CHAT_FRAME:AddMessage(line) end

local function Help()
	say(PREFIX .. "stops Blizzard auction house and profession window bugs")
	say("  |cffffd100/meiofixes|r - what each fix stopped, this session and in all")
	say("  |cffffd100/meiofixes help|r - this list")
end

local function Report()
	local now, all = 0, 0
	for _, fix in ipairs(FIXES) do
		now = now + session[fix.key]
		all = all + (db and db[fix.key] or 0)
	end
	say(PREFIX .. ("%d Blizzard error%s stopped this session, %d in all"):format(
		now, now == 1 and "" or "s", all))
	for _, fix in ipairs(FIXES) do
		say(("  %s: %d |cff999999(%d in all)|r"):format(fix.label, session[fix.key],
			db and db[fix.key] or 0))
	end
	say(("  Recipe list kept in place during a search: %d |cff999999(%d in all)|r"):format(
		session[SCROLL], db and db[SCROLL] or 0))
end

SLASH_MEIOFIXES1 = "/meiofixes"
SlashCmdList.MEIOFIXES = function(msg)
	msg = strtrim(msg or ""):lower()
	if msg == "" then
		Report()
	elseif msg == "help" or msg == "?" then
		Help()
	else
		say(PREFIX .. ('unknown command "%s"'):format(msg))
		Help()
	end
end
