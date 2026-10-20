local haylen = require('haylen')
local ui = require('haylen.ui')

local LocalFiles = haylen.class('RunnerLocalFiles', ui.Screen)

function LocalFiles:init(runner)
    self.runner = runner
end

function LocalFiles:build()
    return ui.dialog{
        title = 'Open a local project',
        message = 'Choose a Haylen project ZIP or the folder that contains haylen.json.',
        buttons = {
            {id = 'cancel', text = 'Cancel'},
            {id = 'zip', text = 'Open ZIP'},
            {id = 'folder', text = 'Open folder', variant = 'primary'},
        },
        onAnswer = function(event)
            self.presentation:dismiss()
            if event.button ~= 'cancel' then
                self.runner:pick(event.button)
            end
        end,
    }
end

return LocalFiles
