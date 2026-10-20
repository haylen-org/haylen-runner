-- The texts the runner opens: the address of a zip file, typed or pasted, or a link of the runner, which the camera of the device, the scanner of the runner, other apps and the page of the web hand over. A link names an address as `haylen-runner://open/url/<address>` and a project on this computer as `haylen-runner://open/path/<path>`, each value percent-encoded.
local urlScheme = require('url-scheme')

local Address = {}

function Address.decoded(value)
    return (value:gsub('%%(%x%x)', function(hex)
        return string.char(tonumber(hex, 16))
    end))
end

function Address.forms()
    local scheme = urlScheme.scheme()
    return string.format('"%s://open/url/<address>" or "%s://open/path/<path>"', scheme, scheme)
end

-- Returns what a text names, `{url = address}` for the address of a zip file or `{path = path}` for a project folder or ZIP on this computer, or nil and the sentence that says what is wrong.
function Address.parse(text)
    local trimmed = (text or ''):match('^%s*(.-)%s*$')
    if trimmed:match('^https?://.+') then
        return {url = trimmed}
    end

    local prefix = urlScheme.scheme():lower() .. '://'
    if trimmed:sub(1, #prefix):lower() ~= prefix then
        return nil, 'Type the address of a zip file, starting with "http://" or "https://".'
    end

    local kind, value = trimmed:sub(#prefix + 1):match('^open/(%a+)/(.+)$')
    if kind == 'url' then
        local url = Address.decoded(value)
        if not url:match('^https?://.+') then
            return nil, 'The link names no address of a zip file. Put an address that starts with "http://" or "https://" after "open/url/".'
        end

        return {url = url}
    end

    if kind == 'path' then
        return {path = Address.decoded(value)}
    end

    return nil, 'The runner does not know the link "' .. trimmed .. '". Open a project with ' .. Address.forms() .. '.'
end

-- Returns whether the server of an address is on the local network, such as the computer of a developer, which Android 17 lets the runner reach only once the person grants it.
function Address.isLocal(url)
    local bracketed = url:match('^https?://%[([^%]]+)%]')
    if bracketed then
        local lower = bracketed:lower()
        return lower:match('^f[cd]') ~= nil or lower:match('^fe[89ab]') ~= nil
    end

    local host = (url:match('^https?://([^/:?#]+)') or ''):lower()
    local first, second = host:match('^(%d+)%.(%d+)%.%d+%.%d+$')
    if not first then
        return host:match('%.local$') ~= nil
    end

    first, second = tonumber(first), tonumber(second)
    return first == 10 or (first == 172 and second >= 16 and second <= 31) or (first == 192 and second == 168) or (first == 169 and second == 254)
end

return Address
