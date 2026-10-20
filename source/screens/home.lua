local haylen = require('haylen')
local system = require('haylen.system')
local ui = require('haylen.ui')

local History = require('history')
local LocalFiles = require('screens.local-files')
local Page = require('page')
local Style = require('style')
local scanner = require('qr-scanner')

local Home = haylen.class('RunnerHome', Page)

local standardLayout = {padding = {32, 20}, gap = 24, columns = 1, maxWidth = 610}
local compactLayout = {padding = {14, 20}, gap = 14, columns = 1, maxWidth = 610}
local wideLayout = {padding = {16, 24}, gap = 24, columns = 2, maxWidth = 960}

-- The TV shows the projects opened last as a row of cards under the form, as the apps of a TV show what to continue.
local recentCount = 6
local recentCard = ui.card{width = 300, gap = 6, alignItems = 'start',
    ui.icon{image = 'images/app.svg', size = 28, color = 'accentText', accessibilityHidden = true},
    ui.label{part = 'name', bind = {text = 'name'}, font = 'heading', maxWidth = 252},
    ui.label{part = 'caption', bind = {text = 'caption'}, font = 'caption', color = 'textMuted'},
}

-- The sentence that tells how to return from a project to the runner, with the gestures that `Runner.returnHold` turns on.
function Home.returnHint()
    if system.info().deviceKind == 'tv' and haylen.platform == 'android' then
        return 'Hold Back or Play/Pause on the remote, or Menu and Options on a game controller, to return to Runner.'
    end

    if system.info().deviceKind == 'tv' then
        return 'Hold Play/Pause on the remote, or Menu and Options on a game controller, to return to Runner.'
    end

    if haylen.platform == 'android' or haylen.platform == 'ios' then
        return 'Hold three fingers on the screen to return to Runner.'
    end

    return 'Hold Escape to return to Runner.'
end

function Home:init(runner)
    self.runner = runner
end

function Home:toolbar()
    local labels = self.runner.layout.toolbarLabels

    return ui.row{gap = 4,
        ui.label{id = 'toolbar-title', text = 'Runner', font = self.runner.layout.compactTitle and 'body' or 'heading', grow = 1},
        ui.button{id = 'local', text = 'Local', icon = 'images/folder.svg', variant = 'toolbar', visible = haylen.platform ~= 'tvos',
            onClick = function() ui.present(LocalFiles(self.runner), {style = 'dialog', owner = self}) end},
        ui.button{id = 'history', text = labels and 'History' or '', accessibilityLabel = 'History',
            icon = 'images/clock.svg', variant = labels and 'toolbar' or 'icon',
            onClick = function() self.runner:showHistory() end},
    }
end

function Home:projectLayout()
    if self.runner.layout.wideForm then
        return wideLayout
    end

    return self.runner.layout.compact and compactLayout or standardLayout
end

function Home:form()
    return ui.column{alignItems = 'stretch', gap = 14,
        ui.formField{label = 'Project URL',
            ui.textField{id = 'url', value = self.runner.url, placeholder = 'https://example.com/project.zip',
                accessibilityLabel = 'Address of the app', keyboard = 'url', returnKey = 'go',
                autocorrect = false, autocapitalize = 'none', focusUp = not Style.tv and 'history' or nil, focusDown = 'open',
                onChange = function(event) self.runner.url = event.value end,
                onSubmit = function(event) self.runner:openUrl(event.value) end},
        },
        ui.row{gap = 10, wrap = true,
            ui.button{id = 'open', text = 'Open', variant = 'primary', width = 0, grow = 1, minWidth = 148,
                focusUp = 'url', onClick = function() self.runner:openUrl(self.runner.url) end},
            ui.button{id = 'scan', text = 'Scan QR code', icon = 'images/qr.svg', width = 0, grow = 1, minWidth = 148,
                visible = scanner.available(), onClick = function() self.runner:scan() end},
        },
        ui.progress{id = 'progress', value = 0, visible = false},
        ui.label{id = 'status', text = '', visible = false},
    }
end

-- The TV page fills the screen under the tabs: the title and the way back beside the form, the recent projects as large cards and the versions at the end.
function Home:tvContent()
    return ui.column{grow = 1, gap = 32, alignItems = 'stretch', padding = {12, 0, 0, 0},
        ui.row{grow = 1, gap = 56,
            ui.column{width = 0, grow = 1, gap = 16, alignItems = 'start',
                ui.label{text = 'Open a Haylen project', font = 'title'},
                ui.label{text = 'Type the address of a project ZIP, or open a project you played before.', color = 'textMuted', maxWidth = 520},
                ui.row{gap = 12,
                    ui.icon{image = 'images/info.svg', size = 22, color = 'accentText', accessibilityHidden = true},
                    ui.label{text = Home.returnHint(), font = 'caption', color = 'textMuted', maxWidth = 500},
                },
            },
            ui.card{width = 0, grow = 1, self:form()},
        },
        ui.column{id = 'recent', gap = 14, alignItems = 'stretch', visible = false,
            ui.label{text = 'Recent projects', font = 'heading'},
            ui.collection{id = 'recent-projects', axis = 'horizontal', height = 150, gap = 20, focusAlign = 'start',
                types = {project = {template = recentCard, interactive = true}},
                onSelect = function(event) self:openRecent(event.item) end},
        },
        ui.label{text = self.runner.versionLine, font = 'caption', color = 'textDisabled'},
    }
end

function Home:content()
    if Style.tv then
        return self:tvContent()
    end

    local layout = self:projectLayout()

    return ui.scroll{grow = 1, height = 0, scrollbar = false, fill = true,
        ui.column{justify = 'center', alignItems = 'stretch',
            ui.row{justify = 'center', align = 'stretch',
                ui.grid{id = 'project-block', grow = 1, alignItems = 'stretch', columns = layout.columns,
                    maxWidth = layout.maxWidth, padding = layout.padding, gap = layout.gap,
                    ui.column{justify = 'center', alignItems = 'stretch', gap = 9,
                        ui.image{image = 'images/logo.svg', height = 50, width = 168, align = 'center'},
                        ui.label{text = 'Open a Haylen project', font = 'title', textAlign = 'center'},
                        ui.label{text = 'Paste a link to a Haylen project ZIP.', textAlign = 'center', color = 'textMuted'},
                    },
                    ui.column{alignItems = 'stretch', gap = 18,
                        ui.card{self:form()},
                        ui.column{alignItems = 'center', gap = 6,
                            ui.icon{image = 'images/info.svg', size = 18, color = 'accentText', accessibilityHidden = true},
                            ui.label{text = Home.returnHint(), font = 'caption', textAlign = 'center', color = 'textMuted', maxWidth = 360},
                        },
                    },
                },
            },
        },
    }
end

function Home:layoutChanged()
    Page.layoutChanged(self)

    if self.gui and not Style.tv then
        local layout = self.runner.layout
        local variant = layout.toolbarLabels and 'toolbar' or 'icon'
        self.gui:set('project-block', self:projectLayout())
        self.gui:set('toolbar-title', {font = layout.compactTitle and 'body' or 'heading'})
        self.gui:set('history', {text = layout.toolbarLabels and 'History' or '', variant = variant})
    end
end

function Home:appear()
    self:layoutChanged()
    self:sync()
end

function Home:sync()
    if not self.gui then
        return
    end

    local enabled = not self.runner.busy
    if Style.tv then
        self:syncRecent()
    else
        self.gui:set('local', {enabled = enabled})
        self.gui:set('history', {enabled = enabled})
    end

    self.gui:set('open', {enabled = enabled})
    self.gui:set('scan', {enabled = enabled})
    self.gui:set('url', {enabled = enabled})
    self:syncStatus()
end

function Home:syncRecent()
    local items = {}

    for _, entry in ipairs(History.list()) do
        if #items == recentCount then
            break
        end

        items[#items + 1] = {id = entry.id, name = entry.name, caption = History.caption(entry)}
    end

    self.gui:collection('recent-projects'):setItems(items)
    self.gui:set('recent', {visible = #items > 0})
end

function Home:openRecent(id)
    local entry = History.find(id)
    if entry and not self.runner.busy then
        self.runner:reopen(entry, self)
    end
end

function Home:focusOpen()
    self.gui:command('open', 'focus')
end

function Home:setUrl(url)
    if self.gui then
        self.gui:set('url', {value = url})
    end
end

return Home
