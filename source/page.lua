local haylen = require('haylen')
local ui = require('haylen.ui')

local Style = require('style')

local Page = haylen.class('RunnerPage', ui.Screen)
local barStyle = {metrics = {panelRadius = 0}}
local pageStyle = {colors = {panel = 'background'}, metrics = {panelRadius = 0}}

-- A TV page is its content alone, under the tabs of the frame, while the other devices give each page its toolbar and its footer.
function Page:build()
    if Style.tv then
        return ui.column{id = 'content', grow = 1, gap = 0, alignItems = 'stretch', self:content()}
    end

    local layout = self.runner.layout

    return ui.stack{grow = 1, align = 'stretch', alignItems = 'stretch',
        ui.panel{padding = 0, style = pageStyle},
        ui.column{grow = 1, gap = 0, alignItems = 'stretch',
            ui.panel{id = 'toolbar', padding = layout.toolbar, style = barStyle, self:toolbar()},
            ui.column{id = 'content', grow = 1, gap = 0, padding = layout.content, alignItems = 'stretch', self:content()},
            ui.panel{id = 'footer', padding = layout.footer, style = barStyle,
                ui.row{gap = 12, align = 'center',
                    ui.label{text = self.runner.versionLine, font = 'caption', color = 'textMuted', grow = 1},
                    ui.button{id = 'privacy', text = 'Privacy', variant = 'link', accessibilityLabel = 'Privacy policy',
                        visible = haylen.platform ~= 'tvos', onClick = function() self.runner:openPrivacy(self) end},
                },
            },
        },
    }
end

function Page:layoutChanged()
    if not self.gui or Style.tv then
        return
    end

    self.gui:set('toolbar', {padding = self.runner.layout.toolbar})
    self.gui:set('footer', {padding = self.runner.layout.footer})
    self.gui:set('content', {padding = self.runner.layout.content})
end

function Page:message(text, failed, progress)
    self.status = text
    self.failed = failed
    self.progress = progress
end

function Page:syncStatus()
    local status = self.status or ''

    if not Style.tv then
        self.gui:set('privacy', {enabled = not self.runner.busy})
    end

    self.gui:set('status', {text = status, visible = status ~= '', color = self.failed and 'dangerText' or 'textMuted'})
    self.gui:set('progress', {visible = self.progress ~= nil, value = self.progress or 0})
end

return Page
