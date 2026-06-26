------------- CONFIG STORAGE
local configName = modules.game_bot.contentsPanel.config:getCurrentOption().text

-- ===============================
-- LNS STORAGE CORE UNIFICADO
-- ===============================
if not _LNS_STORAGE_CORE_V2 then
  _LNS_STORAGE_CORE_V2 = true

  local function lnsConfigName()
    local botPanel = modules.game_bot and modules.game_bot.contentsPanel
    local config = botPanel and botPanel.config and botPanel.config:getCurrentOption()
    local name = config and config.text
    return name and name ~= "" and name or "default"
  end

  local function lnsCharName()
    local n = g_game.getCharacterName and g_game.getCharacterName()
    if (not n or n == "") and g_game.getLocalPlayer() then
      n = g_game.getLocalPlayer():getName()
    end
    return n and n ~= "" and n or nil
  end

  local function lnsSafeName(name)
    return tostring(name or "UNKNOWN"):gsub("[^%w_%-.]", "_")
  end

  local function lnsDir(kind)
    return "/bot/" .. lnsConfigName() .. "/storage/" .. tostring(kind or "settings") .. "/"
  end

  local function lnsEnsureDir(kind)
    local dir = lnsDir(kind)
    if not g_resources.directoryExists(dir) then
      g_resources.makeDir(dir)
    end
  end

  local function lnsCharFile(kind)
    local char = lnsCharName()
    if not char then return nil end
    return lnsDir(kind) .. lnsSafeName(char) .. ".json"
  end

  local function lnsReadJson(path)
    if not path then return {} end
    if not g_resources.fileExists(path) then return {} end

    local content = g_resources.readFileContents(path)
    if not content or content == "" then return {} end

    local ok, data = pcall(function()
      return json.decode(content)
    end)

    if ok and type(data) == "table" then
      return data
    end

    print("[LNS Storage] JSON invalido: " .. path)
    return {}
  end

  local function lnsMerge(old, new)
    if type(old) ~= "table" then old = {} end
    if type(new) ~= "table" then return old end

    for k, v in pairs(new) do
      if type(v) == "table" and type(old[k]) == "table" then
        lnsMerge(old[k], v)
      else
        old[k] = v
      end
    end

    return old
  end

  local function lnsWriteJson(path, data, kind)
    if not path or type(data) ~= "table" then return false end

    lnsEnsureDir(kind or "settings")

    local old = lnsReadJson(path)
    local final = lnsMerge(old, data)

    g_resources.writeFileContents(path, json.encode(final))
    return true
  end

  function loadLnsStorage(kind)
    local path = lnsCharFile(kind or "settings")
    return lnsReadJson(path or "")
  end

  function saveLnsStorage(kind, data)
    local path = lnsCharFile(kind or "settings")
    if not path then return false end

    lnsEnsureDir(kind or "settings")
    g_resources.writeFileContents(path, json.encode(data))
    return true
  end

  function loadCaveCharStorage() return loadLnsStorage("cave") end
  function saveCaveCharStorage(data) return saveLnsStorage("cave", data) end

  function loadTargetCharStorage() return loadLnsStorage("target") end
  function saveTargetCharStorage(data) return saveLnsStorage("target", data) end

  function normalizeIdList(list)
    local out, seen = {}, {}
    for _, entry in ipairs(list or {}) do
      local id = type(entry) == "table" and tonumber(entry.id) or tonumber(entry)
      if id and not seen[id] then
        seen[id] = true
        table.insert(out, id)
      end
    end
    table.sort(out)
    return out
  end

  function normalizeSharedMap(mapOrList)
    local out = {}
    for _, id in ipairs(normalizeIdList(mapOrList)) do
      out[tostring(id)] = { state = true, ts = "0" }
    end
    return out
  end

  function sharedMapToList(map)
    local out = {}
    for k, v in pairs(map or {}) do
      local id = tonumber(k)
      if id and type(v) == "table" and v.state == true then
        table.insert(out, id)
      end
    end
    table.sort(out)
    return out
  end
end

-- STORAGE INIT
charStorage = charStorage or loadLnsStorage("settings")

MAIN_DIRECTORY = "/bot/" .. modules.game_bot.contentsPanel.config:getCurrentOption().text .. "/storage/"
STORAGE_DIRECTORY = MAIN_DIRECTORY .. "Settings.json"

if not g_resources.fileExists(STORAGE_DIRECTORY) then
  g_resources.writeFileContents(STORAGE_DIRECTORY, json.encode({}, 2))
end

function loadSettings()
  local ok, result = pcall(function()
    return json.decode(g_resources.readFileContents(STORAGE_DIRECTORY))
  end)
  return ok and result or {}
end

function saveSettings(data)
  local ok, result = pcall(function()
    return json.encode(data, 2)
  end)
  if ok then
    g_resources.writeFileContents(STORAGE_DIRECTORY, result)
  end
end

function normalizeContainerItems(items)
  local r = {}
  if type(items) ~= "table" then return r end

  for _, v in pairs(items) do
    local id = (type(v) == "table") and (v.getId and v:getId() or v.id) or v
    id = tonumber(id)
    if id and id > 0 then
      table.insert(r, id)
    end
  end

  return r
end

settings = loadSettings()

settings.combo = settings.combo or {}
settings.combo.safeIdsAndares = normalizeContainerItems(settings.combo.safeIdsAndares or {435, 1948, 386, 1949})

settings.food = settings.food or {}
settings.food.items = normalizeContainerItems(settings.food.items or {})

settings.utility = settings.utility or {}
settings.utility.proximaBpID = normalizeContainerItems(settings.utility.proximaBpID or {2854})
settings.utility.transformarCoin = normalizeContainerItems(settings.utility.transformarCoin or {3031, 3035, 3043})
settings.utility.doorIds = normalizeContainerItems(settings.utility.doorIds or {5129, 5102, 5111, 5120, 11246})

settings.follow = settings.follow or {}
settings.follow.ropeID = tostring(settings.follow.ropeID or "3003")
settings.follow.ropeIDS = normalizeContainerItems(settings.follow.ropeIDS or {386})
settings.follow.useIDS = normalizeContainerItems(settings.follow.useIDS or {})
settings.follow.doorsIDS = normalizeContainerItems(settings.follow.doorsIDS or {})

settings.pvp = settings.pvp or {}
settings.pvp.destroyField = settings.pvp.destroyField or {}
settings.pvp.destroyField.fieldItems = normalizeContainerItems(settings.pvp.destroyField.fieldItems or {2118, 2122, 105, 2119})

saveSettings(settings)

-- UI BOT CUSTOM
local codPanel = setupUI([[
Panel
  id: codPanel
  height: 57

  Button
    id: buttonDiscord
    anchors.left: parent.left
    anchors.right: parent.right
    text: Discord
    color: white

  Button
    id: buttonYoutube
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: prev.bottom
    text: YouTube
    color: red
]])

codPanel.buttonDiscord.onClick = function()
  g_platform.openUrl("https://discord.gg/fkW6X72wsN")
end

codPanel.buttonYoutube.onClick = function()
  g_platform.openUrl("https://youtube.com")
end

print("[LNS Custom] Auth removido - rodando localmente.")