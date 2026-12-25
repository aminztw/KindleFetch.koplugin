local helper = require("helper")

describe("I18n", function()
    local gettext
    local i18n

    before_each(function()
        helper.reset()
        helper.state.data_dir = helper.tmpdir("data")
        gettext = require("gettext")
        i18n = require("util.i18n")
    end)

    after_each(helper.cleanup)

    it("loads zh_TW.po into gettext.translation and gettext.context", function()
        helper.state.reader_settings.language = "zh_TW"

        assert.is_true(i18n.load())
        assert.are.equal("進階", gettext.translation["Advanced"])
        assert.are.equal("搜尋", gettext.translation["Search"])
        assert.are.equal("正在 %1 中搜尋\n「%2」…", gettext.translation["Searching %1 for\n“%2”..."])
        assert.are.equal("%1 年代", gettext.translation["%1s"])
        assert.are.equal("%1 和 %2", gettext.context["names of sites"]["%1 and %2"])
        assert.are.same({ [0] = "%1 本書" }, gettext.translation["1 book"])
    end)

    it("handles locale suffixes like zh_TW.UTF-8", function()
        helper.state.reader_settings.language = "zh_TW.UTF-8"

        assert.is_true(i18n.load())
        assert.are.equal("進階", gettext.translation["Advanced"])
    end)

    it("does not overwrite existing KOReader translations", function()
        gettext.translation["Advanced"] = "先進的"
        gettext.context = {
            ["names of sites"] = {
                ["%1 and %2"] = "%1 與 %2",
            },
        }
        helper.state.reader_settings.language = "zh_TW"

        assert.is_true(i18n.load())
        assert.are.equal("先進的", gettext.translation["Advanced"])
        assert.are.equal("%1 與 %2", gettext.context["names of sites"]["%1 and %2"])
        assert.are.equal("正在尋找下載連結…", gettext.translation["Finding a download link..."])
    end)

    it("uses gettext.current_lang when KOReader has no saved language", function()
        helper.state.reader_settings.language = nil
        gettext.current_lang = "zh_TW.UTF-8"

        assert.is_true(i18n.load())
        assert.are.equal("進階", gettext.translation["Advanced"])
    end)

    it("does nothing for English, C, or unknown locales", function()
        for __, lang in ipairs({ "en", "en_US", "C", "xx" }) do
            helper.state.reader_settings.language = lang
            assert.is_false(i18n.load())
        end
        assert.is_nil(gettext.translation["Finding a download link..."])
    end)

    it("skips fuzzy entries when loading a .po file", function()
        local dir = helper.tmpdir("i18n")
        local path = dir .. "/zz.po"
        helper.writeFile(
            path,
            table.concat({
                "#, fuzzy",
                'msgid "Hello"',
                'msgstr "你好（模糊）"',
                "",
                'msgid "World"',
                'msgstr "世界"',
                "",
                "#, c-format, fuzzy",
                'msgid "Fuzzy Plural"',
                'msgid_plural "Fuzzy Plurals"',
                'msgstr[0] "模糊複數"',
                "",
            }, "\n")
        )

        assert.is_true(i18n.loadFile(path))
        assert.is_nil(gettext.translation["Hello"])
        assert.are.equal("世界", gettext.translation["World"])
        assert.is_nil(gettext.translation["Fuzzy Plural"])
    end)

    it("works with StringUtil.plural for loaded zh_TW plurals", function()
        gettext.ngettext = function(singular, plural)
            return gettext.translation[singular] and gettext.translation[singular][0] or singular, plural
        end
        helper.state.reader_settings.language = "zh_TW"
        assert.is_true(i18n.load())

        local StringUtil = require("util.stringutil")
        assert.are.equal("%1 本書", (StringUtil.plural("1 book", "%1 books", 5)))
    end)
end)
