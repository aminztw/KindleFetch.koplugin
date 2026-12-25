local gettext = require("gettext")
local PathUtil = require("util.pathutil")

local I18n = {}
local ESCAPES = { ["\\n"] = "\n", ["\\t"] = "\t", ["\\r"] = "\r", ['\\"'] = '"', ["\\\\"] = "\\" }
local FIELDS = { msgctxt = true, msgid = true, msgid_plural = true, msgstr = true }

local function store(entry)
    if entry.fuzzy or not entry.msgid or entry.msgid == "" then
        return
    end
    local value = entry.msgid_plural and entry.plurals or entry.msgstr
    if not value or value == "" or (type(value) == "table" and (not value[0] or value[0] == "")) then
        return
    end
    local target = gettext.translation
    if entry.msgctxt and entry.msgctxt ~= "" then
        gettext.context[entry.msgctxt] = gettext.context[entry.msgctxt] or {}
        target = gettext.context[entry.msgctxt]
    end
    if target[entry.msgid] == nil then
        target[entry.msgid] = value
    end
end

-- loads a .po catalog into KOReader's gettext without overwriting existing entries
function I18n.loadFile(path)
    local file = io.open(path, "r")
    if not file then
        return false
    end
    gettext.translation = gettext.translation or {}
    gettext.context = gettext.context or {}

    local entry, dst, key = {}, nil, nil
    for line in file:lines() do
        line = line:gsub("\r$", "")
        if line == "" then
            store(entry)
            entry, dst, key = {}, nil, nil
        elseif line:sub(1, 2) == "#," and line:find("fuzzy", 1, true) then
            entry.fuzzy = true
        elseif line:sub(1, 1) ~= "#" then
            local field, idx, text = line:match('^([%a_]+)%[?(%d*)%]?%s+"(.*)"$')
            if field and FIELDS[field] then
                if idx ~= "" then
                    entry.plurals = entry.plurals or {}
                    dst, key = entry.plurals, tonumber(idx)
                else
                    dst, key = entry, field
                end
                dst[key] = text:gsub("\\.", ESCAPES)
            else
                local cont = dst and line:match('^"(.*)"$')
                if cont then
                    dst[key] = dst[key] .. cont:gsub("\\.", ESCAPES)
                end
            end
        end
    end

    store(entry)
    file:close()
    return true
end

function I18n.load(lang)
    if not lang then
        local saved = G_reader_settings and G_reader_settings:readSetting("language")
        lang = (type(saved) == "string" and saved ~= "") and saved or gettext.current_lang
    end
    if type(lang) ~= "string" or lang == "" or lang == "C" or lang:find("^en") then
        return false
    end

    local dir = PathUtil.getPluginPath() .. "/l10n/"
    local clean = lang:match("^([^.@]+)") or lang
    local base = clean:match("^([a-zA-Z]+)")
    return I18n.loadFile(dir .. clean .. ".po")
        or (base ~= nil and base ~= clean and I18n.loadFile(dir .. base .. ".po"))
end

return I18n
