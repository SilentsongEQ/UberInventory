tinsert, tsort = table.insert, table.sort
function wipe(list)
    for key in pairs(list) do
        list[key] = nil
    end
end

function strsplit(delimiter, text)
    local index = text:find(delimiter, 1, true)
    return index and text:sub(1, index - 1) or text
end

UBI_PLAYER, UBI_REALM = "Current", "Medivh"
UBI_Global_Options = { Options = { ignore_realm = true } }
UBI_Characters, UBI_Guildbanks = {}, {}
UBI_Data = {
    Medivh = {
        Earlier = { Options = { player_realm = "Earlier-Medivh" } },
        Rudestella = { Options = { player_realm = "Rudestella-Medivh" } },
        Ryana = { Options = { player_realm = "Ryana-Medivh", level = 90 } },
    },
    Other = { Ryana = { Options = { player_realm = "Ryana-Other" } } },
}
UBI_Guildbank = { ["Test Guild"] = {} }
UBI_NUM_DELETIONBUTTONS = 4
UBI_ALL_GUILDBANKS, UBI_ALL_CHARACTERS = "Guilds", "Characters"
UBI_REM_CHARACTER, UBI_REM_GUILDBANK = "Remove character %s?", "Remove guild %s?"
UBI_REM_DONE, UBI_REM_CHARNOTFOUND = "Removed %s", "Character not found: %s"
C_YELLOW, C_CLOSE = "<yellow>", "</yellow>"

local popup
function StaticPopup_Show(which, text, _, data)
    popup = { text = text, accept = StaticPopupDialogs[which].OnAccept, data = data }
end

local function accept(dialog)
    dialog.accept({}, dialog.data)
end

local function noop() end
local message
function UberInventory_Message(text)
    message = text
end
UberInventory_Build_Locations, UberInventory_ResetFilters = noop, noop
UberInventoryDeletionList = { Show = noop }
UberInventoryDeletionListScroll = {
    offset = 0,
    SetVerticalScroll = function(self, pixels)
        assert(pixels >= 0)
        self.offset = pixels / 17
    end,
}
UberInventoryDeletionListScrollScrollBar = {
    SetValue = function(_, pixels)
        UberInventoryDeletionListScroll:SetVerticalScroll(pixels)
    end,
}

function FauxScrollFrame_GetOffset(frame)
    return frame.offset
end

function FauxScrollFrame_SetOffset(frame, offset)
    frame.offset = offset
end

function FauxScrollFrame_Update(frame, length, visible)
    assert(length == frame.itemCount, "scrollbar must count only real rows")
    frame.offset = math.min(frame.offset, math.max(0, length - visible))
end

for line = 1, UBI_NUM_DELETIONBUTTONS do
    local name = "DELETION" .. line
    _G[name] = {
        Show = function(self) self.visible = true end,
        Hide = function(self) self.visible = false end,
        Enable = function(self) self.enabled = true end,
        Disable = function(self) self.enabled = false end,
    }
    _G[name .. "Name"] = {
        Show = noop,
        SetTextColor = noop,
        SetText = function(self, text) self.text = text end,
    }
end

UberInventory_GetAlts()
UberInventory_GetGuildbanks()
UberInventory_DisplayDeletionList()
assert(not DELETION1.enabled)
UberInventory_DisplayDeletionList_Click(DELETION1)
assert(not popup, "section headers must have no deletion target")

local scroll = UberInventoryDeletionListScroll
UberInventory_OnMouseWheel(scroll, -10, "DELETION")
assert(scroll.offset == 3 and DELETION1Name.text == "   > Earlier-Medivh")
UberInventory_DisplayDeletionList_Click(DELETION1)
assert(popup.text == "Remove character Earlier-Medivh?")
assert(UBI_Data.Medivh.Earlier, "clicking a row must wait for confirmation")
accept(popup)
assert(not UBI_Data.Medivh.Earlier and scroll.offset == 2)
assert(DELETION3Name.text == "   > Ryana-Medivh [<yellow>90</yellow>]")

-- The scroll offset can change before a click reaches a button painted for the previous offset.
scroll.offset = 1
UberInventory_DisplayDeletionList_Click(DELETION3)
assert(popup.text == "Remove character Ryana-Medivh?")
local ryanaPopup = popup
UberInventory_DisplayDeletionList_Click(DELETION2)
assert(popup.text == "Remove character Rudestella-Medivh?")
accept(ryanaPopup)
assert(not UBI_Data.Medivh.Ryana and UBI_Data.Medivh.Rudestella and UBI_Data.Other.Ryana)

UberInventory_OnMouseWheel(scroll, 10, "DELETION")
assert(DELETION2Name.text == "   > Test Guild")
UberInventory_DisplayDeletionList_Click(DELETION2)
assert(popup.text == "Remove guild Test Guild?")
accept(popup)
assert(not UBI_Guildbank["Test Guild"] and scroll.offset == 0)

UberInventory_RemoveData("remchar Rudestella-Medivh")
accept(popup)
assert(not DELETION4.visible)
local lastPopup = popup
UberInventory_DisplayDeletionList_Click(DELETION4)
assert(popup == lastPopup, "recycled hidden rows must clear their old target")
UberInventory_RemoveData("remchar Ryana-Unknown Realm")
assert(message == "Character not found: Ryana-Unknown Realm" and popup == lastPopup)
UberInventory_OnMouseWheel(scroll, -10, "DELETION")
assert(scroll.offset == 0)

print("PASS: deletion rows and confirmations retain the selected character or guild after scrolling and removal")
