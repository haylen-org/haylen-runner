local haylen = require('haylen')
local ui = require('haylen.ui')
local system = require('haylen.system')

local apple = haylen.platform == 'ios' or haylen.platform == 'macos' or haylen.platform == 'visionos'
local kind = system.info().deviceKind
local Style = {
    -- A TV shows full screens that the remote and game controllers drive by focus, with tabs at the top instead of the bars of the other devices.
    tv = kind == 'tv',
    backIcon = apple and 'images/chevron-left.svg' or 'images/arrow-left.svg',
    navigation = apple and {effect = 'slide'} or {effect = 'fade', duration = 0.22},
}

local colors = {
    background = '#FF0D1017', window = '#FF11131C', panel = '#FF181D29',
    raised = '#FF1B1F2B', border = '#FF33394A', borderStrong = '#FF58657F',
    text = '#FFE2E6F1', textMuted = '#FFB1BED6', textDisabled = '#FF788199',
    accent = '#FF5C43DC', accentHover = '#FF6A50E5', accentStrong = '#FF4832B5',
    accentText = '#FFB4C5FF', selection = '#FF263253', focus = '#FF91A7FF',
    caret = '#FFB4C5FF', dangerText = '#FFFFB0C3',
}

-- The sizes of a TV are read from the couch, so they draw half as large again as their points, which the scale of the interface adds.
local function tvTheme()
    return {
        metrics = {
            controlHeight = 56, controlRadius = 12, controlPaddingX = 20, controlPaddingY = 10,
            itemSpacing = 12, panelPadding = 24, panelRadius = 16, borderWidth = 1, dialogWidth = 560,
            focusWidth = 3, focusGap = 3, iconSize = 24, listRowHeight = 72, cellRadius = 16,
        },
        fonts = {body = {size = 20}, button = {size = 20}, caption = {size = 16}, heading = {size = 28}, title = {size = 36}},
    }
end

local function deviceTheme(touch)
    return {
        metrics = {
            controlHeight = touch and 60 or 48, controlRadius = 8, controlPaddingX = 12, controlPaddingY = 8,
            itemSpacing = 8, panelPadding = 20, panelRadius = 8, borderWidth = 1, dialogWidth = 480,
            focusWidth = 2, focusGap = 2, iconSize = 21, listRowHeight = touch and 68 or 60,
        },
        fonts = {
            body = {size = touch and 21 or 18}, button = {size = touch and 20 or 17}, caption = {size = touch and 17 or 15},
            heading = {size = touch and 26 or 24}, title = {size = touch and 32 or 30},
        },
    }
end

function Style.apply()
    local theme = Style.tv and tvTheme() or deviceTheme(kind == 'phone' or kind == 'tablet')
    ui.setTheme(ui.addTheme({name = 'runner', colors = colors, metrics = theme.metrics, fonts = theme.fonts}, 'dark'))

    if Style.tv then
        ui.setScale(1.5)
    end
end

return Style
