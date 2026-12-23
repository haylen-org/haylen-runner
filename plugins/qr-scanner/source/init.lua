-- Lua API of the QR Scanner plugin, which an app loads with `require('qr-scanner')`. The camera of iPhones, iPads and Macs reads the code through AVFoundation, and Android devices through the code scanner of Google Play services.
local bridge = require('haylen.bridge')
local system = require('haylen.system')
local systemPermissions = require('system-permissions')

local handle = bridge.plugin('qr-scanner')
local scanner = {}

systemPermissions.declare('qr-scanner', {'camera'})

-- Returns whether a native part reads codes on this device, which TVs, desktops and browsers lack, Android TVs included, where the native part starts without a camera to read with.
function scanner.available()
    return handle.native and system.info().deviceKind ~= 'tv'
end

-- Shows the camera until it reads a QR code. Returns a promise of `{text}`, which fails with the code `cancelled` when the person closes the scanner or the call gives up, `denied` when the person refused the camera and `unsupported` on a device that cannot scan. The table `options` takes the `owner`, `cancel` and `timeout` of a call of the bridge.
function scanner.scanAsync(options)
    return handle:callAsync('scan', {}, options)
end

return scanner
