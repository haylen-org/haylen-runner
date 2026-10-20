local http = require('http')

local Download = {}

Download.limit = 512 * 1024 * 1024

function Download.fetch(url, path, onProgress)
    local scope <close> = http.client.controller()
    local response, failure = http.client.download({
        url = url,
        path = path,
        timeoutSeconds = 600,
        maxResponseBytes = Download.limit,
        controller = scope,
        onProgress = onProgress,
    }):await()

    if not response then
        error('Could not download the project. ' .. tostring(failure), 0)
    end

    local server = response.headers['haylen-development-server']
    if server and not (server:match('^ws://.+') or server:match('^wss://.+')) then
        error('The download server returned an invalid hot reload address.', 0)
    end

    return server
end

return Download
