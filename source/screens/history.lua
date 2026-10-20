local haylen = require('haylen')
local ui = require('haylen.ui')

local History = require('history')
local Page = require('page')
local Style = require('style')

local Recent = haylen.class('RunnerHistory', Page)

-- A TV row is large enough to read from the couch, and the remote moves the focus from opening a project to removing it.
local tvRow = ui.card{
    ui.row{gap = 20,
        ui.button{part = 'open', icon = 'images/app.svg', justify = 'start', width = 0, grow = 1, bind = {text = 'name'}},
        ui.label{part = 'caption', bind = {text = 'caption'}, color = 'textMuted', width = 300},
        ui.button{part = 'remove', text = 'Remove', icon = 'images/remove.svg', bind = {accessibilityLabel = 'removeLabel'}},
    },
}

function Recent:init(runner)
    self.runner = runner
end

function Recent:toolbar()
    return ui.row{gap = 8,
        ui.button{id = 'back', icon = Style.backIcon, variant = 'icon', style = {metrics = {iconSize = 26, controlHeight = 60}},
            accessibilityLabel = 'Back', onClick = ui.goBack},
        ui.label{text = 'History', font = 'heading', grow = 1},
        ui.button{id = 'clear', text = self.runner.layout.toolbarLabels and 'Clear history' or 'Clear', accessibilityLabel = 'Clear history',
            variant = 'toolbar', onClick = function() self:confirmRemoval() end},
    }
end

-- The rows come first under the tabs, so the remote moves down from the tab to the first project, and Clear history closes the list.
function Recent:tvContent()
    return ui.column{grow = 1, gap = 20, alignItems = 'stretch', padding = {12, 0, 0, 0},
        ui.label{id = 'status', visible = false},
        ui.progress{id = 'progress', value = 0, visible = false},
        ui.collection{id = 'entries', grow = 1, gap = 16, focusAlign = 'center', types = {entry = {template = tvRow}},
            onClick = function(event) self:press(event.part, event.cell.item) end,
            ui.emptyState{title = 'No projects yet', message = 'Projects you open appear here.'}},
        ui.button{id = 'clear', text = 'Clear history', icon = 'images/remove.svg', align = 'start', onClick = function() self:confirmRemoval() end},
    }
end

function Recent:content()
    if Style.tv then
        return self:tvContent()
    end

    return ui.scroll{grow = 1, height = 0, scrollbar = false,
        ui.row{justify = 'center', align = 'stretch',
            ui.column{maxWidth = 760, grow = 1, alignItems = 'stretch', padding = {24, 20}, gap = 12,
                ui.label{id = 'status', visible = false},
                ui.progress{id = 'progress', value = 0, visible = false},
                ui.column{id = 'entries', alignItems = 'stretch', gap = 8},
            },
        },
    }
end

function Recent:layoutChanged()
    Page.layoutChanged(self)

    if self.gui and not Style.tv then
        self.gui:set('clear', {text = self.runner.layout.toolbarLabels and 'Clear history' or 'Clear'})
    end
end

function Recent:appear()
    self:layoutChanged()
    self:refresh()
end

function Recent:back()
    if Style.tv then
        return self.runner.busy
    end

    if not self.runner.busy then
        self.stack:pop(Style.navigation)
    end

    return true
end

function Recent:remove()
    self.runner.recent = nil
end

function Recent:sync()
    if not self.gui then
        return
    end

    local enabled = not self.runner.busy
    if not Style.tv then
        self.gui:set('back', {enabled = enabled})
    end

    self.gui:set('clear', {enabled = enabled})
    self:syncStatus()
end

function Recent:press(part, id)
    local entry = History.find(id)
    if not entry then
        return
    end

    if part == 'open' then
        self.runner:reopen(entry, self)
    else
        self:confirmRemoval(entry)
    end
end

function Recent:refreshTv(entries)
    local items = {}

    for _, entry in ipairs(entries) do
        items[#items + 1] = {id = entry.id, name = entry.name, caption = History.caption(entry), removeLabel = 'Remove ' .. entry.name}
    end

    self.gui:collection('entries'):setItems(items)
    self.gui:set('clear', {visible = #entries > 0})
    self:sync()

    -- An empty history has nothing to focus, so the focus goes back to its tab.
    if #entries == 0 then
        self.runner:focusTab('history')
    end
end

function Recent:refresh()
    local entries = History.list()
    if Style.tv then
        self:refreshTv(entries)
        return
    end

    local rows = {}

    for _, entry in ipairs(entries) do
        local caption = History.caption(entry)
        rows[#rows + 1] = ui.row{gap = 8, align = 'center',
            ui.list{grow = 1, items = {{id = entry.id, text = entry.name, caption = caption, image = 'images/app.svg'}},
                onSelect = function() self.runner:reopen(entry, self) end},
            ui.button{icon = 'images/remove.svg', variant = 'icon', accessibilityLabel = 'Remove ' .. entry.name,
                onClick = function() self:confirmRemoval(entry) end},
        }
    end

    if #rows == 0 then
        rows[1] = ui.card{ui.label{text = 'Projects you open appear here.', color = 'textMuted'}}
    end

    self.gui:replaceChildren('entries', rows)
    self.gui:set('clear', {visible = #entries > 0})
    self:sync()
end

function Recent:confirmRemoval(entry)
    if self.runner.busy then
        return
    end

    ui.presentAlert{
        title = entry and 'Remove this project?' or 'Clear project history?',
        message = entry and ('Remove “' .. entry.name .. '” and its copy from Runner? Your original files stay on your device.')
            or 'This removes recent entries and copies kept by Runner. Your original files stay on your device.',
        owner = self,
        actions = {
            {id = 'cancel', text = 'Cancel', role = 'cancel'},
            {id = 'remove', text = entry and 'Remove' or 'Clear', role = 'destructive'},
        },
        onDismiss = function(event)
            if event.result ~= 'remove' then
                return
            end

            if entry then
                self.runner:removeEntry(entry, self)
            else
                self.runner:clearHistory(self)
            end
        end,
    }
end

return Recent
