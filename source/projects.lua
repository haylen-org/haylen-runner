local crypto = require('crypto')
local fs = require('fs')
local haylen = require('haylen')
local network = require('local-network')
local storage = require('haylen.storage')
local zip = require('zip')

local Address = require('address')
local Download = require('download')

local Projects = {}

Projects.kRoot = storage.root() .. '/projects'
Projects.kDesktops = {macos = true, windows = true, linux = true}

-- Waits for a promise and raises the message of its failure.
function Projects.checked(promise)
    local value, message = promise:await()
    if message then
        error(message, 0)
    end

    return value
end

function Projects.identifier(kind, location)
    return crypto.digest('SHA256', kind .. ':' .. location, 'hex')
end

function Projects.place(entry)
    return Projects.kRoot .. '/' .. entry.id
end

function Projects.packagePath(entry)
    if entry.kind == 'folder' then
        return Projects.place(entry) .. '/project'
    end

    return Projects.place(entry) .. '/project.zip'
end

function Projects.copyFolder(source, destination, budget, depth)
    if depth >= 64 then
        error('The selected folder exceeds 64 levels.', 0)
    end

    Projects.checked(fs.mkdir(destination))

    for _, name in ipairs(Projects.checked(fs.readdir(source))) do
        budget.entries = budget.entries + 1
        if budget.entries > 10000 then
            error('The selected folder exceeds 10,000 entries.', 0)
        end

        local from = source .. '/' .. name
        local to = destination .. '/' .. name
        local info = Projects.checked(fs.stat(from))

        if info.isSymlink then
            error('Choose a project folder without symbolic links.', 0)
        end

        if info.isDir then
            Projects.copyFolder(from, to, budget, depth + 1)
        elseif info.isFile then
            budget.bytes = budget.bytes + info.size
            if budget.bytes > Download.limit then
                error('The selected folder exceeds 512 MiB.', 0)
            end

            Projects.checked(fs.copy(from, to))
        else
            error('The selected folder contains an unsupported file.', 0)
        end
    end
end

function Projects.validateFile(path, kind)
    local ok, info = pcall(function() return Projects.checked(fs.stat(path)) end)
    if not ok then
        error('The project could not be accessed. Check that it is still available at its original location. ' .. tostring(info), 0)
    end

    if kind == 'folder' and not info.isDir then
        error('Choose the folder that contains "haylen.json".', 0)
    end

    if kind == 'zip' and (not info.isFile or not path:lower():match('%.zip$')) then
        error('Choose a Haylen project ZIP.', 0)
    end

    if kind == 'zip' and info.size > Download.limit then
        error('The ZIP exceeds 512 MiB.', 0)
    end
end

-- Returns the entry of a project on this computer that a link names by its path: a folder with `haylen.json` or a ZIP. Only desktops read a path that no picker of the system handed over.
function Projects.linkedPath(path)
    if not Projects.kDesktops[haylen.platform] then
        error('A link with a path opens a project on macOS, Windows and Linux. On this device, open the project with Local or by its address.', 0)
    end

    if not fs.exists(path) then
        error('Nothing exists at "' .. path .. '". Link to the folder of a Haylen app or to its ZIP.', 0)
    end

    local info = Projects.checked(fs.stat(path))
    if info.isDir then
        if not fs.exists(path .. '/haylen.json') then
            error('The folder "' .. path .. '" holds no "haylen.json". Link to the folder of a Haylen app or to its ZIP.', 0)
        end

        return Projects.localSelection('folder', path)
    end

    if not info.isFile or not path:lower():match('%.zip$') then
        error('The file "' .. path .. '" is no project ZIP. Link to the folder of a Haylen app or to its ZIP.', 0)
    end

    return Projects.localSelection('zip', path)
end

-- Returns the entry of the project that a typed address, a scanned code or a link names.
function Projects.entry(text)
    local target, problem = Address.parse(text)
    if not target then
        error(problem, 0)
    end

    if target.path then
        return Projects.linkedPath(target.path)
    end

    return {id = Projects.identifier('url', target.url), kind = 'url', location = target.url}
end

function Projects.localSelection(kind, path)
    local entry = {kind = kind}

    if Projects.kDesktops[haylen.platform] then
        entry.id = Projects.identifier(kind, path)
        entry.location = path
        return entry
    end

    entry.id = crypto.uuidV4()
    entry.snapshot = true
    entry.pending = path
    return entry
end

function Projects.checkLocalNetwork(url)
    if haylen.platform ~= 'android' or not Address.isLocal(url) then
        return
    end

    local state = Projects.checked(network.requestPermission())
    if state == 'denied' then
        error('Allow local network access in Settings to open this address.', 0)
    end
end

function Projects.removePickerCopy(entry)
    local copiedFolder = haylen.platform == 'android' or haylen.platform == 'web'
    if entry.pending and (entry.kind == 'zip' or copiedFolder) and fs.exists(entry.pending) then
        Projects.checked(fs.removeRecursive(entry.pending))
    end
end

function Projects.hasEntryPoint(path, kind)
    if kind == 'folder' then
        local main = path .. '/source/main.lua'
        return fs.exists(main) and Projects.checked(fs.stat(main)).isFile
    end

    for _, entry in ipairs(Projects.checked(zip.list(path))) do
        if entry.name == 'source/main.lua' then
            return true
        end
    end

    return false
end

function Projects.prepare(entry, onProgress)
    local path = entry.location
    local server

    if entry.kind == 'url' then
        Projects.checkLocalNetwork(entry.location)
        Projects.checked(fs.mkdir(Projects.place(entry)))
        path = Projects.packagePath(entry)
        server = Download.fetch(entry.location, path, onProgress)
    elseif entry.snapshot then
        path = Projects.packagePath(entry)

        if entry.pending then
            Projects.validateFile(entry.pending, entry.kind)
            Projects.checked(fs.mkdir(Projects.place(entry)))
            if entry.kind == 'folder' then
                Projects.copyFolder(entry.pending, path, {entries = 0, bytes = 0}, 0)
            else
                Projects.checked(fs.copy(entry.pending, path))
            end
        end
    end

    if entry.kind ~= 'url' then
        Projects.validateFile(path, entry.kind)
    end

    local info = Projects.checked(haylen.packageInfoAsync(path))
    if not Projects.hasEntryPoint(path, entry.kind) then
        error('This project is missing "source/main.lua".', 0)
    end

    Projects.removePickerCopy(entry)
    entry.name = info.name
    entry.pending = nil
    return path, {
        address = entry.kind == 'url' and entry.location or nil,
        developmentServer = server,
        nativeAccess = false,
    }
end

function Projects.discard(entry)
    Projects.removePickerCopy(entry)
    if entry.kind == 'url' or entry.snapshot then
        local directory = Projects.place(entry)
        if fs.exists(directory) then
            Projects.checked(fs.removeRecursive(directory))
        end
    end
end

function Projects.clean(entries)
    if not fs.exists(Projects.kRoot) then
        return
    end

    local keep = {}
    for _, entry in ipairs(entries) do
        keep[entry.id] = true
    end

    for _, id in ipairs(Projects.checked(fs.readdir(Projects.kRoot))) do
        if not keep[id] then
            Projects.checked(fs.removeRecursive(Projects.kRoot .. '/' .. id))
        end
    end
end

return Projects
