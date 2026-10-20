local scene = require('haylen.scene')
local urlScheme = require('url-scheme')

local Runner = require('runner')
local Style = require('style')

Style.apply()
local runner = Runner.new()
urlScheme.onOpened(function(url) runner:receive(url) end, {owner = runner})
scene.push(runner)
