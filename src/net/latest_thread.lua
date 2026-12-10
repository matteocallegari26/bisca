-- Chiede a un indirizzo https dove manda, senza seguirlo, e mette la risposta
-- nel canale (false se non si sa). LÖVE 11 non ha https: lo fa Windows (WinHTTP).
local address, answer = ...

local function ask()
  local ffi = require("ffi")
  ffi.cdef[[
    void *WinHttpOpen(const uint16_t *agent, uint32_t access, const uint16_t *proxy, const uint16_t *bypass, uint32_t flags);
    int WinHttpSetTimeouts(void *h, int resolve, int connect, int send, int receive);
    void *WinHttpConnect(void *session, const uint16_t *host, uint16_t port, uint32_t reserved);
    void *WinHttpOpenRequest(void *connect, const uint16_t *verb, const uint16_t *path, const uint16_t *version,
      const uint16_t *referrer, const uint16_t **accept, uint32_t flags);
    int WinHttpSetOption(void *h, uint32_t option, void *value, uint32_t length);
    int WinHttpSendRequest(void *request, const uint16_t *headers, uint32_t headersLength, void *optional,
      uint32_t optionalLength, uint32_t total, uintptr_t context);
    int WinHttpReceiveResponse(void *request, void *reserved);
    int WinHttpQueryHeaders(void *request, uint32_t info, const uint16_t *name, void *buffer, uint32_t *length, uint32_t *index);
    int WinHttpCloseHandle(void *h);
  ]]
  local AUTOMATIC_PROXY, SECURE, DISABLE_FEATURE, DISABLE_REDIRECTS, LOCATION = 4, 0x00800000, 63, 2, 33
  local http = ffi.load("winhttp")
  local function wide(s)      -- solo lettere semplici
    local w = ffi.new("uint16_t[?]", #s + 1)
    for i = 1, #s do w[i - 1] = s:byte(i) end
    return w
  end
  local host, path = address:match("^https://([^/]+)(/.*)$")
  local open = {}
  local function keep(h)
    if h == nil then error("WinHTTP") end
    open[#open + 1] = h
    return h
  end
  local ok, url = pcall(function()
    local session = keep(http.WinHttpOpen(wide("Bisca"), AUTOMATIC_PROXY, nil, nil, 0))
    http.WinHttpSetTimeouts(session, 4000, 4000, 4000, 4000)
    local connection = keep(http.WinHttpConnect(session, wide(host), 443, 0))
    local request = keep(http.WinHttpOpenRequest(connection, wide("HEAD"), wide(path), nil, nil, nil, SECURE))
    http.WinHttpSetOption(request, DISABLE_FEATURE, ffi.new("uint32_t[1]", DISABLE_REDIRECTS), 4)
    if http.WinHttpSendRequest(request, nil, 0, nil, 0, 0, 0) == 0 or http.WinHttpReceiveResponse(request, nil) == 0 then return false end
    local size = ffi.new("uint32_t[1]", 2048)
    local buffer = ffi.new("uint16_t[1024]")
    if http.WinHttpQueryHeaders(request, LOCATION, nil, buffer, size, nil) == 0 then return false end
    local t = {}
    for i = 0, size[0] / 2 - 1 do t[#t + 1] = string.char(buffer[i] % 256) end
    return table.concat(t)
  end)
  for i = #open, 1, -1 do http.WinHttpCloseHandle(open[i]) end
  return ok and url
end

local ok, url = pcall(ask)
answer:push(ok and url or false)
