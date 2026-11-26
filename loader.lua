local http = game:GetService("HttpService")
local raw = "https://raw.githubusercontent.com/DarkBotGen/boosting-assistant/"
if _G.boostingAssistantLoading then return end

local ok, revision = pcall(function()
	local ref = http:JSONDecode(game:HttpGet("https://api.github.com/repos/DarkBotGen/boosting-assistant/git/ref/heads/main"))
	local sha = ref and ref.object and ref.object.sha
	assert(type(sha) == "string" and #sha == 40 and sha:match("^[%da-f]+$"))
	return sha
end)

local fetched, source = false, nil
if ok then
	fetched, source = pcall(function()
		return game:HttpGet(raw .. revision .. "/boosting-assistant.lua")
	end)
end
if not fetched then
	fetched, source = pcall(function()
		return game:HttpGet(raw .. "main/boosting-assistant.lua")
	end)
end
if not fetched then
	error("Boosting Assistant download failed: " .. tostring(source), 0)
end

local run, err = loadstring(source)
if not run then
	error("Boosting Assistant compile failed: " .. tostring(err), 0)
end

local previous = _G.boostingAssistant
local started, result = xpcall(run, debug.traceback)
if not started then
	local partial = _G.boostingAssistant
	if partial and partial ~= previous and type(partial.Destroy) == "function" then
		pcall(function()
			partial:Destroy()
		end)
	end
	_G.boostingAssistantLoading = nil
	error("Boosting Assistant startup failed: " .. tostring(result), 0)
end
return result
