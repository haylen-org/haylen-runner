local preferences = require('haylen.preferences')

local History = {}

local key = 'recentProjects'
local limit = 30

function History.save(entries)
    preferences.set(key, entries)
    preferences.save()
end

local kinds = {url = 'URL', zip = 'ZIP file', folder = 'Folder'}

-- The line under the name of a project: how it was opened and when it was opened last.
function History.caption(entry)
    return kinds[entry.kind] .. '  ·  ' .. os.date('%Y-%m-%d %H:%M', entry.opened)
end

function History.find(id)
    for _, entry in ipairs(History.list()) do
        if entry.id == id then
            return entry
        end
    end
end

function History.list()
    return preferences.get(key, {})
end

function History.record(entry)
    entry.opened = os.time()
    local keep = {entry}
    local expired = {}

    for _, item in ipairs(History.list()) do
        if item.id ~= entry.id then
            local list = #keep < limit and keep or expired
            list[#list + 1] = item
        end
    end

    History.save(keep)
    return expired
end

function History.remove(id)
    local keep = {}

    for _, entry in ipairs(History.list()) do
        if entry.id ~= id then
            keep[#keep + 1] = entry
        end
    end

    History.save(keep)
end

function History.clear()
    History.save({})
end

return History
