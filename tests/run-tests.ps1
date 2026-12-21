# Execute Lua 5.1 tests even if lua5.1.exe cannot launch on this host.
param([string]$LuaDll = 'C:\Tools\Lua51\lua5.1.dll')
$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $LuaDll -PathType Leaf)) { throw "Lua DLL not found: $LuaDll" }
$env:PATH = (Split-Path -Parent $LuaDll) + ';' + $env:PATH
if (-not ('ForeverLatencyLua' -as [type])) {
    $escaped = $LuaDll.Replace('"', '""')
    Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class ForeverLatencyLua {
    [DllImport(@"$escaped", CallingConvention=CallingConvention.Cdecl)] public static extern IntPtr luaL_newstate();
    [DllImport(@"$escaped", CallingConvention=CallingConvention.Cdecl)] public static extern void lua_close(IntPtr state);
    [DllImport(@"$escaped", CallingConvention=CallingConvention.Cdecl)] public static extern void luaL_openlibs(IntPtr state);
    [DllImport(@"$escaped", CallingConvention=CallingConvention.Cdecl)] public static extern int luaL_loadfile(IntPtr state, string path);
    [DllImport(@"$escaped", CallingConvention=CallingConvention.Cdecl)] public static extern int lua_pcall(IntPtr state, int nargs, int nresults, int errfunc);
    [DllImport(@"$escaped", CallingConvention=CallingConvention.Cdecl)] public static extern IntPtr lua_tolstring(IntPtr state, int index, IntPtr length);
}
"@
}
Push-Location (Join-Path $PSScriptRoot '..\..')
$state = [ForeverLatencyLua]::luaL_newstate()
try {
    if ($state -eq [IntPtr]::Zero) { throw 'Lua state could not be created.' }
    [ForeverLatencyLua]::luaL_openlibs($state)
    $rc = [ForeverLatencyLua]::luaL_loadfile($state, 'ForeverLatency/tests/test_latency.lua')
    if ($rc -eq 0) { $rc = [ForeverLatencyLua]::lua_pcall($state, 0, 0, 0) }
    if ($rc -ne 0) {
        $message = [Runtime.InteropServices.Marshal]::PtrToStringAnsi([ForeverLatencyLua]::lua_tolstring($state, -1, [IntPtr]::Zero))
        throw "Lua tests failed: $message"
    }
} finally {
    if ($state -ne [IntPtr]::Zero) { [ForeverLatencyLua]::lua_close($state) }
    Pop-Location
}
