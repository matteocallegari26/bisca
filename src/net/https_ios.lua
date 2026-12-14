-- https su iPhone: lo fa Foundation (NSURLConnection), chiamata da Lua con
-- l'FFI di LuaJIT attraverso il runtime Objective-C. Segue i rimandi e
-- restituisce l'indirizzo finale (per GitHub ".../releases/tag/v1.4")
-- oppure false. Gira dentro un thread.
return function(address)
  local ffi = require("ffi")
  pcall(ffi.cdef, [[
    void *objc_getClass(const char *name);
    void *sel_registerName(const char *name);
    void objc_msgSend(void);
    void *objc_autoreleasePoolPush(void);
    void objc_autoreleasePoolPop(void *pool);
  ]])
  local C = ffi.C
  -- objc_msgSend va chiamata con il tipo esatto di ogni metodo
  local function send(ctype) return ffi.cast(ctype, C.objc_msgSend) end
  local sendStr = send("void *(*)(void *, void *, const char *)")
  local sendObj = send("void *(*)(void *, void *, void *)")
  local sendNone = send("void *(*)(void *, void *)")
  local sendSetObj = send("void (*)(void *, void *, void *)")
  local sendSetDouble = send("void (*)(void *, void *, double)")
  local sendSync = send("void *(*)(void *, void *, void *, void **, void **)")
  local sendUTF8 = send("const char *(*)(void *, void *)")
  local sel = C.sel_registerName
  local cls = C.objc_getClass

  local pool = C.objc_autoreleasePoolPush()
  local ok, url = pcall(function()
    local str = sendStr(cls("NSString"), sel("stringWithUTF8String:"), address)
    local nsurl = sendObj(cls("NSURL"), sel("URLWithString:"), str)
    if nsurl == nil then return false end
    local req = sendObj(cls("NSMutableURLRequest"), sel("requestWithURL:"), nsurl)
    sendSetObj(req, sel("setHTTPMethod:"), sendStr(cls("NSString"), sel("stringWithUTF8String:"), "HEAD"))
    sendSetDouble(req, sel("setTimeoutInterval:"), 4)
    local response = ffi.new("void *[1]")
    local err = ffi.new("void *[1]")
    sendSync(cls("NSURLConnection"), sel("sendSynchronousRequest:returningResponse:error:"), req, response, err)
    if response[0] == nil then return false end
    local final = sendNone(response[0], sel("URL"))
    if final == nil then return false end
    local abs = sendNone(final, sel("absoluteString"))
    if abs == nil then return false end
    local chars = sendUTF8(abs, sel("UTF8String"))
    return chars ~= nil and ffi.string(chars) or false
  end)
  C.objc_autoreleasePoolPop(pool)
  return ok and url or false
end
