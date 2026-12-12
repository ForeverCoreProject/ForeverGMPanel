----------------------------------------------------------------------
-- Overseer - colors and fonts.
-- The palette and the font roles are GuildOS's Salão (wood and parchment, bronze and gold), trimmed to the
-- one skin. GuildOS is MIT licensed, (c) 2026 danielcosta42; see LICENSE.
----------------------------------------------------------------------
local O = Overseer

local function rgb(r, g, b, a) return { r = r, g = g, b = b, a = a or 1 } end
local function hex(h, a)
    return rgb(tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255, a)
end
O.rgb, O.hex = rgb, hex

O.Colors = {
    -- the wood
    bg          = hex("24170d"),  -- the window, behind the wood
    panel       = hex("2a1a0d"),  -- the entry strip, a dark tile, a column header
    popup       = hex("1a1009"),  -- a popup, a dropdown, the footer
    well        = hex("120b06"),  -- a field, a list body
    line        = hex("3a2a17"),  -- a row's line, a separator
    lineHi      = hex("6b5326"),  -- the metal: a control's border, the frame
    text        = hex("f6e9cf"),  -- ink on the wood
    textSoft    = hex("cdb98e"),
    label       = hex("bba57a"),
    labelDim    = hex("9e8f77"),
    disabled    = hex("5b5348"),
    gold        = hex("ffd100"),  -- the game's yellow: the title, the open room
    goldHover   = hex("ffe04d"),
    onGold      = hex("3b2512"),
    ok          = hex("7dd88f"),
    danger      = hex("ef7b72"),
    warn        = hex("e89a5a"),
    info        = hex("5b93cf"),
    gold2       = hex("ffd77a"),
    metal2      = hex("c9a24a"),  -- the bright metal: the frame's inner line, the crest's ring
    door        = hex("e6d2a5"),  -- a room's door at rest
    wood        = hex("3b2614"),  -- the open door
    crimson     = hex("b0261b"),  -- the primary button
    crimsonLine = hex("d6a84b"),
    crimsonInk  = hex("ffe08a"),
    count       = hex("c0392b"),
    darkButton  = hex("3a2c17"),
    darkInk     = hex("f2d68a"),
    darkCard    = rgb(10 / 255, 5 / 255, 2 / 255, 0.55),
    crest       = hex("6b1c12"),
    crestInk    = hex("ffd24a"),
    entryLine   = hex("4a3519"),
    close       = hex("c3271d"),
    closeLine   = hex("d6a84b"),
    -- the parchment
    paper       = hex("f3e4c2"),
    paperInk    = hex("3a2a17"),
    paperSoft   = hex("6f5a3c"),
    paperLine   = hex("dcc79c"),
    paperRule   = hex("c9b48a"),
    paperTitle  = hex("6b1d0e"),
    paperEdge   = hex("b49867"),
    paperLight  = hex("fffaf0"),
    paperLink   = hex("8a5a20"),
    paperShade  = rgb(0.878, 0.8, 0.624),
    quiet       = hex("fff6de"),
    quietInk    = hex("5a3b17"),
    -- statuses that read on the parchment
    inkOk       = hex("2f6e33"),
    inkWarn     = hex("8a4f0e"),
    inkBad      = hex("9b2116"),
    inkInfo     = hex("23558f"),
    white       = rgb(1, 1, 1),
}

----------------------------------------------------------------------
-- Fonts (SIL Open Font License, Media/Fonts): Cinzel Bold for titles, Alegreya Sans for the interface,
-- Alegreya for reading, IBM Plex Mono for command output.
----------------------------------------------------------------------
local DIR = O.MEDIA .. "Fonts\\"
local TITLE      = DIR .. "Cinzel-Bold.ttf"
local UI_REGULAR = DIR .. "AlegreyaSans-Regular.ttf"
local UI_MEDIUM  = DIR .. "AlegreyaSans-Medium.ttf"
local UI_BOLD    = DIR .. "AlegreyaSans-Bold.ttf"
local READING    = DIR .. "Alegreya-Regular.ttf"
local MONO       = DIR .. "IBMPlexMono-Medium.ttf"

O.Fonts = {
    wordmark     = { file = TITLE,      size = 16 },
    windowTitle  = { file = TITLE,      size = 15 },
    sectionTitle = { file = TITLE,      size = 14 },
    colHeader    = { file = TITLE,      size = 11 },
    metric       = { file = TITLE,      size = 18 },
    body         = { file = UI_REGULAR, size = 13 },
    medium       = { file = UI_MEDIUM,  size = 13 },
    button       = { file = UI_BOLD,    size = 12 },
    caption      = { file = UI_REGULAR, size = 11 },
    badge        = { file = UI_BOLD,    size = 11 },
    reading      = { file = READING,    size = 13 },
    mono         = { file = MONO,       size = 11 },
}

local TITLE_FACES = { [TITLE] = true }
-- None of these fonts has Hangul or Han, and Cinzel has no Cyrillic: there the game's own fonts are used.
local locale = GetLocale and GetLocale() or "enUS"
local GAME_ONLY = ({ koKR = true, zhCN = true, zhTW = true })[locale] == true

local function gameFace(file)
    if TITLE_FACES[file] then
        local f = QuestTitleFont and QuestTitleFont.GetFont and select(1, QuestTitleFont:GetFont())
        return f or STANDARD_TEXT_FONT
    end
    return STANDARD_TEXT_FONT
end

-- Set a FontString's font from a role in O.Fonts; `size` overrides the role's. Never outlined.
function O:ApplyFont(fs, size, role)
    local spec = O.Fonts[role or "body"] or O.Fonts.body
    local file = spec.file
    local px = tonumber(size) or spec.size
    if TITLE_FACES[file] then px = math.max(10, px) else px = math.max(11, px) end
    local face = file
    if GAME_ONLY or (locale == "ruRU" and TITLE_FACES[file]) then face = gameFace(file) end
    if fs:SetFont(face, px, "") == false and face ~= STANDARD_TEXT_FONT then
        fs:SetFont(STANDARD_TEXT_FONT, px, "")
    end
    return face, px
end

-- "|cffRRGGBB" for a color, for inline text.
function O:ColorCode(c)
    return string.format("|cff%02x%02x%02x", math.floor(c.r * 255 + 0.5), math.floor(c.g * 255 + 0.5), math.floor(c.b * 255 + 0.5))
end
