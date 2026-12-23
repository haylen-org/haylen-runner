local events = require('haylen.events')
local haylen = require('haylen')
local system = require('haylen.system')
local ui = require('haylen.ui')
local viewport = require('haylen.viewport')

local History = require('history')
local Home = require('screens.home')
local Projects = require('projects')
local Recent = require('screens.history')
local Style = require('style')
local externalLinks = require('external-links')
local scanner = require('qr-scanner')
local systemDialogs = require('system-dialogs')

local Runner = {}
Runner.__index = Runner

Runner.kSystems = {macos = 'macOS', windows = 'Windows', linux = 'Linux', ios = 'iOS', tvos = 'tvOS', android = 'Android', web = 'Web'}
Runner.kPrivacy = 'https://haylenengine.com/runner/privacy/'

function Runner.new()
    return setmetatable({url = '', busy = false}, Runner)
end

function Runner.versionLine()
    local info = system.info()
    local platform = Runner.kSystems[haylen.platform] or haylen.platform
    return string.format('Runner %s  ·  Haylen %s  ·  %s %s', haylen.config.version, haylen.version, platform, info.osVersion or '')
end

-- The gestures that return from a project to the runner. A remote of Android TV often has no play and pause, so there a held Back returns too.
function Runner.returnHold()
    local androidTv = haylen.platform == 'android' and system.info().deviceKind == 'tv'
    return {back = androidTv}
end

function Runner:update()
    local _, scale = ui.scale()
    if not self.frameInsetsChanged and self.frameScale == scale then
        return
    end

    local screen = viewport.visibleRect()
    local safe = viewport.safeRect()
    local top = (safe:top() - screen:top()) / scale
    local right = (screen:right() - safe:right()) / scale
    local bottom = (screen:bottom() - safe:bottom()) / scale
    local left = (safe:left() - screen:left()) / scale

    local width = safe.width / scale
    local compact = safe.height / scale < 540
    self.layout = {
        frame = {top + 8, right + 24, bottom + 8, left + 24},
        toolbar = {top + 6, right + 18, 6, left + 18},
        footer = {8, right + 18, bottom + 8, left + 18},
        content = {0, right, 0, left},
        compact = compact,
        wideForm = compact and width >= 780,
        toolbarLabels = width >= 500,
        compactTitle = width < 370,
    }

    self.home:layoutChanged()

    if self.tabBar then
        self.frame:set('tv-frame', {padding = self.layout.frame})
    end

    if self.recent then
        self.recent:layoutChanged()
    end

    self.frameScale = scale
    self.frameInsetsChanged = false
end

function Runner:enter()
    self.versionLine = Runner.versionLine()
    self.home = Home(self)
    self.frameInsetsChanged = true
    self:update()

    local function invalidateInsets()
        self.frameInsetsChanged = true
    end

    events.on('windowResized', invalidateInsets, {owner = self})
    events.on('windowSafeAreaChanged', invalidateInsets, {owner = self})

    if Style.tv then
        self:mountTabs()
    else
        self.frame = ui.mount(ui.column{id = 'screen', grow = 1, alignItems = 'stretch'}, {owner = self, placement = 'screen', sharedFocus = true})
        self.stack = ui.newNavigationStack{gui = self.frame, id = 'screen', root = self.home, owner = self}
    end

    self:work(self.home, function() Projects.clean(History.list()) end, function()
        local link = self.pendingLink
        self.pendingLink = nil
        if link then
            self:receive(link)
        elseif system.info().deviceKind == 'tv' then
            self.home:focusOpen()
        end
    end)
end

-- The TV frame holds the tabs at the top, like the apps of a TV, and each tab keeps a full screen under them that the remote and game controllers drive by focus.
function Runner:mountTabs()
    local function tab(id, text)
        return ui.button{id = 'tab-' .. id, text = text, variant = 'toolbar', checked = id == 'open', minWidth = 180,
            onClick = function() self:selectTab(id) end}
    end

    self.frame = ui.mount(ui.column{id = 'tv-frame', grow = 1, gap = 20, alignItems = 'stretch', padding = self.layout.frame,
        ui.row{gap = 16,
            ui.image{image = 'images/logo.svg', height = 36, width = 120},
            ui.row{grow = 1, gap = 12, justify = 'center', tab('open', 'Home'), tab('history', 'History')},
            ui.spacer{width = 120},
        },
        ui.column{id = 'screen', grow = 1, alignItems = 'stretch'},
    }, {owner = self, placement = 'screen', sharedFocus = true})

    self.tabBar = ui.newNavigationTabs{gui = self.frame, id = 'screen', selected = 'open', owner = self,
        tabs = {
            {id = 'open', root = function() return self.home end},
            {id = 'history', root = function()
                self.recent = Recent(self)
                return self.recent
            end},
        },
        onChange = function(event)
            self.frame:set('tab-' .. event.previous, {checked = false})
            self.frame:set('tab-' .. event.selected, {checked = true})
        end,
    }
end

function Runner:selectTab(id)
    if not self.busy then
        self.tabBar:select(id)
    end
end

function Runner:focusTab(id)
    self.frame:command('tab-' .. id, 'focus')
end

function Runner:showHistory()
    if self.busy or self.recent then
        return
    end

    self.recent = Recent(self)
    self.stack:push(self.recent, Style.navigation)
end

function Runner:receive(url)
    if not self.frame or self.busy then
        self.pendingLink = url
        return
    end

    if self.tabBar then
        self.tabBar:select('open')
    elseif self.recent then
        self.stack:popToRoot(Style.navigation)
    end

    self:openUrl(url)
end

function Runner:sync()
    self.home:sync()

    if self.recent then
        self.recent:sync()
    end
end

function Runner:message(text, failed, progress)
    self.operationPage:message(text, failed, progress)
    self:sync()
end

function Runner:work(page, callback, finished)
    if self.busy then
        return
    end

    self.busy = true
    self.operationPage = page
    self:message('')
    haylen.spawn(function()
        local ok, problem = pcall(callback)
        self.busy = false

        if not ok then
            self:message(tostring(problem), true)
        else
            self:sync()
        end

        self.operationPage = nil

        if finished then
            finished()
        elseif self.pendingLink and not (ok and problem == true) then
            local link = self.pendingLink
            self.pendingLink = nil
            self:receive(link)
        end
    end, {owner = self})
end

function Runner:open(entry)
    self:message('Checking the project…')
    local ok, path, options = pcall(Projects.prepare, entry, function(received, total)
        local ratio = total and total > 0 and received / total or nil
        self:message(string.format('Downloading project · %.1f MiB', received / 1048576), false, ratio)
    end)

    if not ok then
        if entry.pending or entry.kind == 'url' then
            Projects.discard(entry)
        end

        error(path, 0)
    end

    for _, expired in ipairs(History.record(entry)) do
        Projects.discard(expired)
    end

    options.returnOverlay = {
        panel = ui.themeColor('panel'),
        border = ui.themeColor('border'),
        text = ui.themeColor('text'),
        track = ui.themeColor('window'),
        progress = ui.themeColor('accentHover'),
    }
    options.returnHold = Runner.returnHold()
    self:message('Starting the project…')
    haylen.launch(path, options)
    return true
end

function Runner:openAddress(text)
    local entry = Projects.entry(text)
    if entry.kind == 'url' then
        self.url = entry.location
        self.home:setUrl(self.url)
    end

    return self:open(entry)
end

function Runner:openUrl(text)
    self:work(self.home, function() return self:openAddress(text) end)
end

function Runner:scan()
    self:work(self.home, function()
        local result, message, failure = scanner.scanAsync({owner = self}):await()

        if failure and failure.code ~= 'cancelled' then
            error(message, 0)
        end

        if result then
            return self:openAddress(result.text)
        end
    end)
end

function Runner:pick(kind)
    if self.busy then
        return
    end

    local picked
    if kind == 'zip' then
        picked = systemDialogs.openFiles({title = 'Open project ZIP', filters = {{name = 'Haylen project ZIP', extensions = {'zip'}}}})
    else
        picked = systemDialogs.openFolder({title = 'Open project folder'})
    end

    self:work(self.home, function()
        local answer, message = picked:await()
        if message then
            error(message, 0)
        end

        if not answer then
            return
        end

        local path = kind == 'zip' and answer[1].path or answer
        return self:open(Projects.localSelection(kind, path))
    end)
end

function Runner:openPrivacy(page)
    if self.busy then
        return
    end

    local request = externalLinks.open(Runner.kPrivacy)
    self:work(page, function()
        local _, message = request:await()

        if message then
            error(message, 0)
        end
    end)
end

function Runner:reopen(entry, page)
    self:work(page, function() return self:open(entry) end)
end

function Runner:removeEntry(entry, page)
    self:work(page, function()
        History.remove(entry.id)
        page:refresh()
        Projects.discard(entry)
    end)
end

function Runner:clearHistory(page)
    self:work(page, function()
        History.clear()
        page:refresh()
        Projects.clean({})
    end)
end

return Runner
