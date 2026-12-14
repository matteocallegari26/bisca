-- https su Android: lo fa Java (java.net.HttpURLConnection), chiamato da Lua
-- con l'FFI di LuaJIT attraverso JNI. Segue i rimandi e restituisce
-- l'indirizzo finale (per GitHub ".../releases/tag/v1.4") oppure false.
-- Gira dentro un thread: SDL_AndroidGetJNIEnv lo aggancia a Java da solo.
return function(address)
  local ffi = require("ffi")
  pcall(ffi.cdef, [[
    typedef struct { void *f[171]; } BiscaJNIFunctions;
    typedef BiscaJNIFunctions *BiscaJNIEnv;
    typedef union { uint8_t z; int8_t b; uint16_t c; int16_t s; int32_t i; int64_t j; float f; double d; void *l; } BiscaJValue;
    void *SDL_AndroidGetJNIEnv(void);
  ]])
  local sdl = ffi.C
  local okLib, lib = pcall(ffi.load, "SDL2")
  if okLib then sdl = lib end
  local env = ffi.cast("BiscaJNIEnv *", sdl.SDL_AndroidGetJNIEnv())
  if env == nil then return false end
  local fn = env[0].f
  -- posizioni nella tabella delle funzioni JNI (specifica JNI)
  local function jni(index, ctype) return ffi.cast(ctype, fn[index]) end
  local FindClass = jni(6, "void *(*)(BiscaJNIEnv *, const char *)")
  local ExceptionOccurred = jni(15, "void *(*)(BiscaJNIEnv *)")
  local ExceptionClear = jni(17, "void (*)(BiscaJNIEnv *)")
  local DeleteLocalRef = jni(23, "void (*)(BiscaJNIEnv *, void *)")
  local NewObjectA = jni(30, "void *(*)(BiscaJNIEnv *, void *, void *, const BiscaJValue *)")
  local GetMethodID = jni(33, "void *(*)(BiscaJNIEnv *, void *, const char *, const char *)")
  local CallObjectMethodA = jni(36, "void *(*)(BiscaJNIEnv *, void *, void *, const BiscaJValue *)")
  local CallIntMethodA = jni(51, "int32_t (*)(BiscaJNIEnv *, void *, void *, const BiscaJValue *)")
  local CallVoidMethodA = jni(63, "void (*)(BiscaJNIEnv *, void *, void *, const BiscaJValue *)")
  local NewStringUTF = jni(167, "void *(*)(BiscaJNIEnv *, const char *)")
  local GetStringUTFChars = jni(169, "const char *(*)(BiscaJNIEnv *, void *, uint8_t *)")
  local ReleaseStringUTFChars = jni(170, "void (*)(BiscaJNIEnv *, void *, const char *)")

  local refs = {}
  local function keep(ref)
    if ExceptionOccurred(env) ~= nil then ExceptionClear(env); error("java") end
    if ref == nil then error("java nil") end
    refs[#refs + 1] = ref
    return ref
  end
  local function check()
    if ExceptionOccurred(env) ~= nil then ExceptionClear(env); error("java") end
  end
  local function args(...)
    local n = select("#", ...)
    local a = ffi.new("BiscaJValue[?]", math.max(1, n))
    for i = 1, n do
      local v = select(i, ...)
      if type(v) == "number" then a[i - 1].i = v else a[i - 1].l = v end
    end
    return a
  end

  local ok, url = pcall(function()
    local URL = keep(FindClass(env, "java/net/URL"))
    local Conn = keep(FindClass(env, "java/net/HttpURLConnection"))
    local Object = keep(FindClass(env, "java/lang/Object"))
    local newURL = GetMethodID(env, URL, "<init>", "(Ljava/lang/String;)V"); check()
    local open = GetMethodID(env, URL, "openConnection", "()Ljava/net/URLConnection;"); check()
    local setConnect = GetMethodID(env, Conn, "setConnectTimeout", "(I)V"); check()
    local setRead = GetMethodID(env, Conn, "setReadTimeout", "(I)V"); check()
    local setMethod = GetMethodID(env, Conn, "setRequestMethod", "(Ljava/lang/String;)V"); check()
    local code = GetMethodID(env, Conn, "getResponseCode", "()I"); check()
    local getURL = GetMethodID(env, Conn, "getURL", "()Ljava/net/URL;"); check()
    local toString = GetMethodID(env, Object, "toString", "()Ljava/lang/String;"); check()
    local disconnect = GetMethodID(env, Conn, "disconnect", "()V"); check()

    local url = keep(NewObjectA(env, URL, newURL, args(keep(NewStringUTF(env, address)))))
    local conn = keep(CallObjectMethodA(env, url, open, args()))
    CallVoidMethodA(env, conn, setConnect, args(4000)); check()
    CallVoidMethodA(env, conn, setRead, args(4000)); check()
    CallVoidMethodA(env, conn, setMethod, args(keep(NewStringUTF(env, "HEAD")))); check()
    local status = CallIntMethodA(env, conn, code, args()); check()
    local final = keep(CallObjectMethodA(env, conn, getURL, args()))
    local jstr = keep(CallObjectMethodA(env, final, toString, args()))
    local chars = GetStringUTFChars(env, jstr, nil); check()
    local s = ffi.string(chars)
    ReleaseStringUTFChars(env, jstr, chars)
    CallVoidMethodA(env, conn, disconnect, args()); check()
    if status < 200 or status >= 400 then return false end
    return s
  end)
  for i = #refs, 1, -1 do DeleteLocalRef(env, refs[i]) end
  return ok and url or false
end
