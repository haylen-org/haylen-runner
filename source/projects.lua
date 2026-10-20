local crypto = require('crypto')
local fs = require('fs')
local haylen = require('haylen')
local network = require('local-network')
local storage = require('haylen.storage')
local zip = require('zip')

local Address = require('address')
local Download = require('download')

local Projects = {}

local root = storage.root() .. '/projects'
local desktop = {macos = true, windows = true, linux = true}

local function checked(promise)
    local value, failure = promise:await()
    if failure then
        error(tostring(failure), 0)
    end

    return value
end

local function identifier(kind, location)
    return crypto.digest('SHA256', kind .. ':' .. location, 'hex')
end

local function place(entry)
    return root .. '/' .. entry.id
end

local function packagePath(entry)
    if entry.kind == 'folder' then
        return place(entry) .. '/project'
    end

    return place(entry) .. '/project.zip'
end

local function copyFolder(source, destination, budget, depth)
    if depth >= 64 then
        error('The selected folder exceeds 64 levels.', 0)
    end

    checked(fs.mkdir(destination))

    for _, name in ipairs(checked(fs.readdir(source))) do
        budget.entries = budget.entries + 1
        if budget.entries > 10000 then
            error('The selected folder exceeds 10,000 entries.', 0)
        end

        local from = source .. '/' .. name
        local to = destination .. '/' .. name
        local info = checked(fs.stat(from))

        if info.isSymlink then
            error('Choose a project folder without symbolic links.', 0)
        end

        if info.isDir then
            copyFolder(from, to, budget, depth + 1)
        elseif info.isFile then
            budget.bytes = budget.bytes + info.size
            if budget.bytes > Download.limit then
                error('The selected folder exceeds 512 MiB.', 0)
            end

            checked(fs.copy(from, to))
        else
            error('The selected folder contains an unsupported file.', 0)
        end
    end
end

local function validateFile(path, kind)
    local ok, info = pcall(function() return checked(fs.stat(path)) end)
    if not ok then
        error('The project could not be accessed. Check that it is still available at its original location. ' .. tostring(info), 0)
    end

    if kind == 'folder' and not info.isDir then
        error('Choose the folder that contains haylen.json.', 0)
    end

    if kind == 'zip' and (not info.isFile or not path:lower():match('%.zip$')) then
        error('Choose a Haylen project ZIP.', 0)
    end

    if kind == 'zip' and info.size > Download.limit then
        error('The ZIP exceeds 512 MiB.', 0)
    end
end

-- Returns the entry of a project on this computer that a link names by its path: a folder with `haylen.json` or a ZIP. Only desktops read a path that no picker of the system handed over.
local function linkedPath(path)
    if not desktop[haylen.platform] then
        error('A link with a path opens a project on macOS, Windows and Linux. On this device, open the project with Local or by its address.', 0)
    end

    if not fs.exists(path) then
        error('Nothing exists at ' .. path .. '. Link to the folder of a Haylen app or to its ZIP.', 0)
    end

    local info = checked(fs.stat(path))
    if info.isDir then
        if not fs.exists(path .. '/haylen.json') then
            error('The folder ' .. path .. ' holds no haylen.json. Link to the folder of a Haylen app or to its ZIP.', 0)
        end

        return Projects.localSelection('folder', path)
    end

    if not info.isFile or not path:lower():match('%.zip$') then
        error('The file ' .. path .. ' is no project ZIP. Link to the folder of a Haylen app or to its ZIP.', 0)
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
        return linkedPath(target.path)
    end

    return {id = identifier('url', target.url), kind = 'url', location = target.url}
end

function Projects.localSelection(kind, path)
    local entry = {kind = kind}

    if desktop[haylen.platform] then
        entry.id = identifier(kind, path)
        entry.location = path
        return entry
    end

    entry.id = crypto.uuidV4()
    entry.snapshot = true
    entry.pending = path
    return entry
end

local function checkLocalNetwork(url)
    if haylen.platform ~= 'android' or not Address.isLocal(url) then
        return
    end

    local state, failure = network.requestPermission():await()
    if failure then
        error(failure.message, 0)
    end

    if state == 'denied' then
        error('Allow local network access in Settings to open this address.', 0)
    end
end

local function removePickerCopy(entry)
    local copiedFolder = haylen.platform == 'android' or haylen.platform == 'web'
    if entry.pending and (entry.kind == 'zip' or copiedFolder) and fs.exists(entry.pending) then
        checked(fs.removeRecursive(entry.pending))
    end
end

local function hasEntryPoint(path, kind)
    if kind == 'folder' then
        local main = path .. '/source/main.lua'
        return fs.exists(main) and checked(fs.stat(main)).isFile
    end

    for _, entry in ipairs(checked(zip.list(path))) do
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
        checkLocalNetwork(entry.location)
        checked(fs.mkdir(place(entry)))
        path = packagePath(entry)
        server = Download.fetch(entry.location, path, onProgress)
    elseif entry.snapshot then
        path = packagePath(entry)

        if entry.pending then
            validateFile(entry.pending, entry.kind)
            checked(fs.mkdir(place(entry)))
            if entry.kind == 'folder' then
                copyFolder(entry.pending, path, {entries = 0, bytes = 0}, 0)
            else
                checked(fs.copy(entry.pending, path))
            end
        end
    end

    if entry.kind ~= 'url' then
        validateFile(path, entry.kind)
    end

    local info = checked(haylen.packageInfo(path))
    if not hasEntryPoint(path, entry.kind) then
        error('This project is missing source/main.lua.', 0)
    end

    removePickerCopy(entry)
    entry.name = info.name
    entry.pending = nil
    return path, {
        address = entry.kind == 'url' and entry.location or nil,
        developmentServer = server,
        nativeAccess = false,
    }
end

function Projects.discard(entry)
    removePickerCopy(entry)
    if entry.kind == 'url' or entry.snapshot then
        local directory = place(entry)
        if fs.exists(directory) then
            checked(fs.removeRecursive(directory))
        end
    end
end

function Projects.clean(entries)
    if not fs.exists(root) then
        return
    end

    local keep = {}
    for _, entry in ipairs(entries) do
        keep[entry.id] = true
    end

    for _, id in ipairs(checked(fs.readdir(root))) do
        if not keep[id] then
            checked(fs.removeRecursive(root .. '/' .. id))
        end
    end
end

return Projects
