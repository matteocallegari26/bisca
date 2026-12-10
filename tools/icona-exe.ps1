# Mette dentro un .exe un'icona .ico e il nome del gioco al posto di quelli che
# ha già. Sono quelli che Windows mostra in Esplora file e nella barra delle
# applicazioni. Va fatto su love.exe PRIMA di accodarci bisca.love.
#   tools\icona-exe.ps1 -Exe copia-di-love.exe -Ico assets\bisca.ico -Nome Bisca -Versione 1.2
param(
  [Parameter(Mandatory = $true)][string]$Exe,
  [Parameter(Mandatory = $true)][string]$Ico,
  [Parameter(Mandatory = $true)][string]$Nome,
  [Parameter(Mandatory = $true)][string]$Versione
)
$ErrorActionPreference = 'Stop'

Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;

public static class IconaExe {
  const int RT_ICON = 3, RT_GROUP_ICON = 14, RT_VERSION = 16;
  delegate bool NameProc(IntPtr m, IntPtr type, IntPtr name, IntPtr p);
  delegate bool LangProc(IntPtr m, IntPtr type, IntPtr name, ushort lang, IntPtr p);
  [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr LoadLibraryEx(string f, IntPtr r, uint flags);
  [DllImport("kernel32.dll", SetLastError = true)] static extern bool FreeLibrary(IntPtr m);
  [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern bool EnumResourceNames(IntPtr m, IntPtr type, NameProc f, IntPtr p);
  [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern bool EnumResourceLanguages(IntPtr m, IntPtr type, IntPtr name, LangProc f, IntPtr p);
  [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr BeginUpdateResource(string f, bool deleteAll);
  [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern bool UpdateResource(IntPtr h, IntPtr type, IntPtr name, ushort lang, byte[] data, uint size);
  [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern bool EndUpdateResource(IntPtr h, bool discard);

  class Res { public int Type; public int Id; public string Name; public ushort Lang; }

  static List<Res> Find(string exe) {
    var found = new List<Res>();
    IntPtr m = LoadLibraryEx(exe, IntPtr.Zero, 2);   // solo come file di dati
    if (m == IntPtr.Zero) throw new Win32Exception();
    try {
      foreach (int t in new[] { RT_ICON, RT_GROUP_ICON, RT_VERSION }) {
        int type = t;
        LangProc lang = null;
        NameProc name = (mm, tt, n, p) => {
          bool isId = ((long)n >> 16) == 0;
          string s = isId ? null : Marshal.PtrToStringUni(n);
          lang = (m2, t2, n2, l, p2) => { found.Add(new Res { Type = type, Id = isId ? (int)n : 0, Name = s, Lang = l }); return true; };
          EnumResourceLanguages(mm, tt, n, lang, IntPtr.Zero);
          return true;
        };
        EnumResourceNames(m, (IntPtr)type, name, IntPtr.Zero);
      }
    } finally { FreeLibrary(m); }
    return found;
  }

  static void Update(IntPtr h, int type, Res r, int id, ushort lang, byte[] data) {
    IntPtr name = r != null && r.Name != null ? Marshal.StringToHGlobalUni(r.Name) : (IntPtr)(r != null ? r.Id : id);
    try {
      if (!UpdateResource(h, (IntPtr)type, name, lang, data, data == null ? 0u : (uint)data.Length)) throw new Win32Exception();
    } finally { if (r != null && r.Name != null) Marshal.FreeHGlobal(name); }
  }

  // Un blocco della scheda "Dettagli": lunghezze, chiave, valore, figli; tutto
  // allineato a 4 byte (formato VS_VERSIONINFO di Windows).
  static byte[] Block(string key, byte[] value, int valueLen, bool text, params byte[][] children) {
    var m = new MemoryStream();
    Action pad = () => { while (m.Length % 4 != 0) m.WriteByte(0); };
    Action<int> w16 = v => m.Write(BitConverter.GetBytes((ushort)v), 0, 2);
    w16(0); w16(valueLen); w16(text ? 1 : 0);
    byte[] k = Encoding.Unicode.GetBytes(key + "\0");
    m.Write(k, 0, k.Length); pad();
    if (value != null) m.Write(value, 0, value.Length);
    foreach (byte[] c in children) { pad(); m.Write(c, 0, c.Length); }
    byte[] r = m.ToArray();
    BitConverter.GetBytes((ushort)r.Length).CopyTo(r, 0);
    return r;
  }

  static byte[] Text(string key, string value) {
    return Block(key, Encoding.Unicode.GetBytes(value + "\0"), value.Length + 1, true);
  }

  static byte[] Version(string name, string version) {
    Version v = new Version(version);
    uint hi = ((uint)v.Major << 16) | (uint)v.Minor, lo = (uint)Math.Max(v.Build, 0) << 16;
    var f = new MemoryStream();
    foreach (uint n in new uint[] { 0xFEEF04BD, 0x10000, hi, lo, hi, lo, 0x3F, 0, 0x40004, 1, 0, 0, 0 }) f.Write(BitConverter.GetBytes(n), 0, 4);
    byte[] strings = Block("StringFileInfo", null, 0, true, Block("040904b0", null, 0, true,
      Text("FileDescription", name), Text("ProductName", name), Text("InternalName", name), Text("OriginalFilename", name + ".exe"),
      Text("FileVersion", version), Text("ProductVersion", version),
      Text("LegalCopyright", string.Format("Made with L{0}VE 11.5, Copyright {1} 2006-2024 L{0}VE Development Team", (char)0xD6, (char)0xA9))));
    byte[] lang = Block("VarFileInfo", null, 0, true, Block("Translation", new byte[] { 0x09, 0x04, 0xB0, 0x04 }, 4, false));
    return Block("VS_VERSION_INFO", f.ToArray(), (int)f.Length, false, strings, lang);
  }

  public static int Put(string exe, string ico, string name, string version) {
    byte[] f = File.ReadAllBytes(ico);
    int n = BitConverter.ToUInt16(f, 4);
    if (BitConverter.ToUInt16(f, 2) != 1 || n == 0) throw new InvalidDataException("non e' un file .ico");
    List<Res> old = Find(exe);
    IntPtr h = BeginUpdateResource(exe, false);
    if (h == IntPtr.Zero) throw new Win32Exception();
    bool ok = false;
    try {
      foreach (Res r in old) Update(h, r.Type, r, 0, r.Lang, null);
      // le voci del .ico diventano RT_ICON 1..n, l'elenco un RT_GROUP_ICON
      var group = new MemoryStream();
      group.Write(f, 0, 6);
      for (int i = 0; i < n; i++) {
        int e = 6 + 16 * i;
        byte[] img = new byte[BitConverter.ToInt32(f, e + 8)];
        Array.Copy(f, BitConverter.ToInt32(f, e + 12), img, 0, img.Length);
        Update(h, RT_ICON, null, i + 1, 1033, img);
        group.Write(f, e, 12);
        group.Write(BitConverter.GetBytes((ushort)(i + 1)), 0, 2);
      }
      Update(h, RT_GROUP_ICON, null, 1, 1033, group.ToArray());
      Update(h, RT_VERSION, null, 1, 1033, Version(name, version));
      ok = true;
    } finally { if (!EndUpdateResource(h, !ok) && ok) throw new Win32Exception(); }
    // controllo: adesso ci sono solo le nostre
    int icons = 0, groups = 0;
    foreach (Res r in Find(exe)) { if (r.Type == RT_ICON) icons++; else if (r.Type == RT_GROUP_ICON) groups++; }
    if (icons != n || groups != 1) throw new InvalidDataException("icone nell'exe: " + icons + " in " + groups + " gruppi, attese " + n + " in 1");
    return n;
  }
}
'@

$file = (Resolve-Path $Exe).Path
$n = [IconaExe]::Put($file, (Resolve-Path $Ico).Path, $Nome, $Versione)
$info = [Diagnostics.FileVersionInfo]::GetVersionInfo($file)
if ($info.FileDescription -ne $Nome -or $info.ProductName -ne $Nome -or $info.ProductVersion -ne $Versione) {
  throw "nome nell'eseguibile: '$($info.FileDescription)' $($info.ProductVersion), atteso '$Nome' $Versione"
}
Write-Host "      icona ($n misure) e nome '$Nome $Versione' nell'eseguibile"
