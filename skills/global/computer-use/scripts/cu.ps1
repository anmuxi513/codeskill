# DSH computer-use toolkit for Windows
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File cu.ps1 <command> [-opt value ...]
# Output: single-line JSON on stdout. Exit 0 = ok, 1 = error.

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$ArgList = @($args)
if ($ArgList.Count -eq 0) {
    Write-Output '{"ok":false,"error":"usage: cu.ps1 <info|shot|move|click|drag|scroll|type|key|windows|focus|active|launch|wait> [...]"}'
    exit 2
}
$Command = [string]$ArgList[0]
$Opt = @{}
for ($i = 1; $i -lt $ArgList.Count; $i++) {
    $a = [string]$ArgList[$i]
    if ($a.Length -gt 1 -and $a.StartsWith('-')) {
        $name = $a.Substring(1).ToLowerInvariant()
        $val = $true
        if ($i + 1 -lt $ArgList.Count) {
            $nxt = [string]$ArgList[$i + 1]
            $isFlag = $nxt.StartsWith('-') -and -not ($nxt -match '^-?\d+(\.\d+)?$')
            if (-not $isFlag) { $val = $nxt; $i++ }
        }
        $Opt[$name] = $val
    }
}
function Opt([string]$name, $default) {
    if ($Opt.ContainsKey($name)) { return $Opt[$name] }
    return $default
}
function Num([string]$name, [int]$default) {
    if (-not $Opt.ContainsKey($name)) { return $default }
    return [int]$Opt[$name]
}
function OutJson($obj) {
    return ($obj | ConvertTo-Json -Compress -Depth 8)
}

Add-Type -TypeDefinition @'
using System;
using System.Text;
using System.Runtime.InteropServices;

public static class CuNative
{
    [StructLayout(LayoutKind.Sequential)]
    public struct POINT { public int X; public int Y; }

    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }

    [StructLayout(LayoutKind.Sequential)]
    public struct MOUSEINPUT
    {
        public int dx; public int dy; public uint mouseData; public uint dwFlags; public uint time; public IntPtr dwExtraInfo;
    }

    [StructLayout(LayoutKind.Sequential)]
    public struct KEYBDINPUT
    {
        public ushort wVk; public ushort wScan; public uint dwFlags; public uint time; public IntPtr dwExtraInfo;
    }

    [StructLayout(LayoutKind.Explicit)]
    public struct INPUTUNION
    {
        [FieldOffset(0)] public MOUSEINPUT mi;
        [FieldOffset(0)] public KEYBDINPUT ki;
    }

    [StructLayout(LayoutKind.Sequential)]
    public struct INPUT
    {
        public uint type;
        public INPUTUNION u;
    }

    public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);

    [DllImport("user32.dll", SetLastError = true)] public static extern bool SetProcessDpiAwarenessContext(IntPtr value);
    [DllImport("user32.dll", SetLastError = true)] public static extern bool SetProcessDPIAware();
    [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
    [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
    [DllImport("user32.dll")] public static extern int GetSystemMetrics(int index);
    [DllImport("user32.dll")] public static extern uint SendInput(uint count, INPUT[] inputs, int size);
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern void SwitchToThisWindow(IntPtr hWnd, bool altTab);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int cmd);
    [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetWindowText(IntPtr hWnd, StringBuilder sb, int maxCount);
    [DllImport("user32.dll")] public static extern int GetWindowTextLength(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint pid);
    [DllImport("user32.dll")] public static extern bool EnumWindows(EnumWindowsProc cb, IntPtr lParam);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);
    [DllImport("user32.dll")] public static extern IntPtr GetWindowLongPtr(IntPtr hWnd, int index);
    [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr hWnd, int index);
    [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
    [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint idAttach, uint idAttachTo, bool fAttach);
    [DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(IntPtr hWnd, int attr, out int value, int size);

    public static bool InitDpi()
    {
        try { if (SetProcessDpiAwarenessContext(new IntPtr(-4))) return true; } catch (Exception) { }
        try { if (SetProcessDPIAware()) return true; } catch (Exception) { }
        return false;
    }

    public static string Title(IntPtr h)
    {
        int len = GetWindowTextLength(h);
        if (len <= 0) return "";
        StringBuilder sb = new StringBuilder(len + 2);
        GetWindowText(h, sb, sb.Capacity);
        return sb.ToString();
    }

    public static IntPtr LongPtr(IntPtr h, int idx)
    {
        if (IntPtr.Size == 8) return GetWindowLongPtr(h, idx);
        return new IntPtr(GetWindowLong(h, idx));
    }

    public static int Cloaked(IntPtr h)
    {
        int v = 0;
        try { DwmGetWindowAttribute(h, 14, out v, 4); } catch (Exception) { }
        return v;
    }

    public static bool Activate(IntPtr h)
    {
        if (h == IntPtr.Zero) return false;
        if (IsIconic(h)) ShowWindow(h, 9);
        IntPtr fg = GetForegroundWindow();
        uint dummy;
        uint tidFg = GetWindowThreadProcessId(fg, out dummy);
        uint tidTarget = GetWindowThreadProcessId(h, out dummy);
        uint cur = GetCurrentThreadId();
        bool a1 = false;
        bool a2 = false;
        if (tidFg != cur) a1 = AttachThreadInput(cur, tidFg, true);
        if (tidTarget != cur && tidTarget != tidFg) a2 = AttachThreadInput(cur, tidTarget, true);
        bool ok = SetForegroundWindow(h);
        if (!ok)
        {
            BringWindowToTop(h);
            SwitchToThisWindow(h, false);
            ok = SetForegroundWindow(h);
        }
        if (a2) AttachThreadInput(cur, tidTarget, false);
        if (a1) AttachThreadInput(cur, tidFg, false);
        return GetForegroundWindow() == h;
    }

    public static void Mouse(uint flags, uint data)
    {
        INPUT[] arr = new INPUT[1];
        arr[0].type = 0;
        arr[0].u.mi.dx = 0;
        arr[0].u.mi.dy = 0;
        arr[0].u.mi.mouseData = data;
        arr[0].u.mi.dwFlags = flags;
        arr[0].u.mi.time = 0;
        arr[0].u.mi.dwExtraInfo = IntPtr.Zero;
        SendInput(1, arr, Marshal.SizeOf(typeof(INPUT)));
    }

    public static void Key(ushort vk, bool up, bool extended)
    {
        INPUT[] arr = new INPUT[1];
        arr[0].type = 1;
        arr[0].u.ki.wVk = vk;
        arr[0].u.ki.wScan = 0;
        uint flags = 0;
        if (up) flags |= 2;
        if (extended) flags |= 1;
        arr[0].u.ki.dwFlags = flags;
        arr[0].u.ki.time = 0;
        arr[0].u.ki.dwExtraInfo = IntPtr.Zero;
        SendInput(1, arr, Marshal.SizeOf(typeof(INPUT)));
    }

    public static void Unicode(ushort unit)
    {
        INPUT[] arr = new INPUT[2];
        for (int i = 0; i < 2; i++)
        {
            arr[i].type = 1;
            arr[i].u.ki.wVk = 0;
            arr[i].u.ki.wScan = unit;
            arr[i].u.ki.dwFlags = (uint)(4 | (i == 1 ? 2 : 0));
            arr[i].u.ki.time = 0;
            arr[i].u.ki.dwExtraInfo = IntPtr.Zero;
        }
        SendInput(2, arr, Marshal.SizeOf(typeof(INPUT)));
    }
}
'@

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$dpiOk = [CuNative]::InitDpi()
$VS = [System.Windows.Forms.SystemInformation]::VirtualScreen

function Get-Cursor {
    $p = New-Object CuNative+POINT
    [void][CuNative]::GetCursorPos([ref]$p)
    return @($p.X, $p.Y)
}

function Get-WinInfo([IntPtr]$h) {
    $r = New-Object CuNative+RECT
    [void][CuNative]::GetWindowRect($h, [ref]$r)
    $pid2 = [uint32]0
    [void][CuNative]::GetWindowThreadProcessId($h, [ref]$pid2)
    $proc = ''
    try { $proc = (Get-Process -Id $pid2 -ErrorAction Stop).ProcessName } catch { }
    return [ordered]@{
        hwnd       = [int64]$h
        title      = [CuNative]::Title($h)
        process    = $proc
        pid        = [int]$pid2
        x          = $r.Left
        y          = $r.Top
        width      = ($r.Right - $r.Left)
        height     = ($r.Bottom - $r.Top)
        minimized  = [bool][CuNative]::IsIconic($h)
        foreground = ([CuNative]::GetForegroundWindow() -eq $h)
    }
}

function Get-Windows {
    $found = New-Object System.Collections.ArrayList
    $cb = [CuNative+EnumWindowsProc]{
        param($h, $l)
        try {
            if ([CuNative]::IsWindowVisible($h)) {
                $len = [CuNative]::GetWindowTextLength($h)
                if ($len -gt 0) {
                    $ex = [CuNative]::LongPtr($h, -20).ToInt64()
                    $tool = ($ex -band 0x80) -ne 0
                    if (-not $tool -and ([CuNative]::Cloaked($h) -eq 0)) {
                        [void]$found.Add((Get-WinInfo([IntPtr]$h)))
                    }
                }
            }
        } catch { }
        return $true
    }
    [void][CuNative]::EnumWindows($cb, [IntPtr]::Zero)
    return $found
}

function Resolve-Target {
    if ($Opt.ContainsKey('hwnd')) { return [IntPtr]::new([int64]$Opt['hwnd']) }
    $title = [string](Opt 'title' '')
    $procName = [string](Opt 'process' '')
    $all = Get-Windows
    $match = @($all | Where-Object {
        ($title -eq '' -or $_.title -like "*$title*") -and ($procName -eq '' -or $_.process -eq $procName)
    })
    if ($match.Count -eq 0) { return [IntPtr]::Zero }
    return [IntPtr]::new([int64]$match[0].hwnd)
}

function Step-Move([int]$x, [int]$y) {
    [void][CuNative]::SetCursorPos($x, $y)
}

$result = $null

try {
    switch ($Command) {
        'info' {
            $c = Get-Cursor
            $fg = [CuNative]::GetForegroundWindow()
            $result = [ordered]@{
                ok      = $true
                command = 'info'
                screen  = [ordered]@{ left = $VS.Left; top = $VS.Top; width = $VS.Width; height = $VS.Height }
                dpiAware = $dpiOk
                monitors = @([System.Windows.Forms.Screen]::AllScreens | ForEach-Object {
                        [ordered]@{ device = $_.DeviceName; primary = $_.Primary; x = $_.Bounds.X; y = $_.Bounds.Y; width = $_.Bounds.Width; height = $_.Bounds.Height }
                    })
                cursor  = @($c[0], $c[1])
                foreground = $(if ($fg -ne [IntPtr]::Zero) { Get-WinInfo($fg) } else { $null })
            }
        }
        'shot' {
            $dir = Join-Path $env:TEMP 'dsh-cu'
            [void][System.IO.Directory]::CreateDirectory($dir)
            $path = [string](Opt 'path' (Join-Path $dir ('shot-' + (Get-Date -Format 'HHmmss-fff') + '.png')))
            $x = Num 'x' $VS.Left
            $y = Num 'y' $VS.Top
            $w = Num 'w' $VS.Width
            $h = Num 'h' $VS.Height
            $bmp = New-Object System.Drawing.Bitmap($w, $h)
            $g = [System.Drawing.Graphics]::FromImage($bmp)
            $g.CopyFromScreen($x, $y, 0, 0, (New-Object System.Drawing.Size($w, $h)))
            $grid = Num 'grid' 0
            if ($grid -gt 0) {
                $pen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(120, 0, 255, 128)), 1
                $font = New-Object System.Drawing.Font('Consolas', 11)
                $brush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(230, 0, 255, 128))
                for ($gx = 0; $gx -lt $w; $gx += $grid) {
                    $g.DrawLine($pen, $gx, 0, $gx, $h)
                    $g.DrawString([string]($gx + $x), $font, $brush, [float]($gx + 2), [float]2)
                }
                for ($gy = 0; $gy -lt $h; $gy += $grid) {
                    $g.DrawLine($pen, 0, $gy, $w, $gy)
                    if ($gy -gt 0) { $g.DrawString([string]($gy + $y), $font, $brush, [float]2, [float]($gy + 1)) }
                }
                $pen.Dispose(); $font.Dispose(); $brush.Dispose()
            }
            $g.Dispose()
            $maxW = Num 'maxwidth' 0
            $scale = 1.0
            if ($maxW -gt 0 -and $w -gt $maxW) {
                $scale = [double]$maxW / [double]$w
                $nw = $maxW
                $nh = [int][math]::Round($h * $scale)
                $small = New-Object System.Drawing.Bitmap($nw, $nh)
                $g2 = [System.Drawing.Graphics]::FromImage($small)
                $g2.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
                $g2.DrawImage($bmp, 0, 0, $nw, $nh)
                $g2.Dispose()
                $bmp.Dispose()
                $bmp = $small
            }
            $dest = [System.IO.Path]::GetFullPath($path)
            [void][System.IO.Directory]::CreateDirectory([System.IO.Path]::GetDirectoryName($dest))
            $bmp.Save($dest, [System.Drawing.Imaging.ImageFormat]::Png)
            $imgW = $bmp.Width
            $imgH = $bmp.Height
            $bmp.Dispose()
            $c = Get-Cursor
            $result = [ordered]@{
                ok      = $true
                command = 'shot'
                path    = $dest
                image   = [ordered]@{ width = $imgW; height = $imgH }
                screen  = [ordered]@{ left = $VS.Left; top = $VS.Top; width = $VS.Width; height = $VS.Height }
                scale   = [math]::Round($scale, 4)
                cursor  = @($c[0], $c[1])
            }
        }
        'move' {
            $x = Num 'x' 0
            $y = Num 'y' 0
            Step-Move $x $y
            $c = Get-Cursor
            $result = [ordered]@{ ok = $true; command = 'move'; cursor = @($c[0], $c[1]) }
        }
        'click' {
            $useCur = -not ($Opt.ContainsKey('x') -or $Opt.ContainsKey('y'))
            if (-not $useCur) { Step-Move (Num 'x' 0) (Num 'y' 0); Start-Sleep -Milliseconds 40 }
            $button = ([string](Opt 'button' 'left')).ToLowerInvariant()
            $count = Num 'count' 1
            $delay = Num 'delay' 60
            switch ($button) {
                'left'   { $d = 0x0002; $u = 0x0004 }
                'right'  { $d = 0x0008; $u = 0x0010 }
                'middle' { $d = 0x0020; $u = 0x0040 }
                default  { throw "unknown button: $button" }
            }
            for ($k = 0; $k -lt $count; $k++) {
                [CuNative]::Mouse([uint32]$d, [uint32]0)
                Start-Sleep -Milliseconds 25
                [CuNative]::Mouse([uint32]$u, [uint32]0)
                if ($k -lt $count - 1) { Start-Sleep -Milliseconds $delay }
            }
            $c = Get-Cursor
            $result = [ordered]@{ ok = $true; command = 'click'; button = $button; count = $count; cursor = @($c[0], $c[1]) }
        }
        'drag' {
            $x1 = Num 'x1' 0; $y1 = Num 'y1' 0
            $x2 = Num 'x2' 0; $y2 = Num 'y2' 0
            $button = ([string](Opt 'button' 'left')).ToLowerInvariant()
            switch ($button) {
                'left'   { $d = 0x0002; $u = 0x0004 }
                'right'  { $d = 0x0008; $u = 0x0010 }
                'middle' { $d = 0x0020; $u = 0x0040 }
                default  { throw "unknown button: $button" }
            }
            $steps = Num 'steps' 24
            Step-Move $x1 $y1
            Start-Sleep -Milliseconds 60
            [CuNative]::Mouse([uint32]$d, [uint32]0)
            Start-Sleep -Milliseconds 60
            for ($k = 1; $k -le $steps; $k++) {
                $nx = [int]($x1 + ($x2 - $x1) * $k / $steps)
                $ny = [int]($y1 + ($y2 - $y1) * $k / $steps)
                Step-Move $nx $ny
                Start-Sleep -Milliseconds 12
            }
            Start-Sleep -Milliseconds 60
            [CuNative]::Mouse([uint32]$u, [uint32]0)
            $result = [ordered]@{ ok = $true; command = 'drag'; from = @($x1, $y1); to = @($x2, $y2) }
        }
        'scroll' {
            $delta = Num 'delta' 3
            if ($Opt.ContainsKey('x') -or $Opt.ContainsKey('y')) { Step-Move (Num 'x' 0) (Num 'y' 0); Start-Sleep -Milliseconds 40 }
            $notches = [math]::Abs($delta)
            $dir = if ($delta -ge 0) { 0x0800 } else { 0x0800 }
            $amount = [uint32]([int64]120 * [math]::Sign($delta))
            for ($k = 0; $k -lt $notches; $k++) {
                [CuNative]::Mouse([uint32]$dir, $amount)
                Start-Sleep -Milliseconds 30
            }
            $result = [ordered]@{ ok = $true; command = 'scroll'; delta = $delta }
        }
        'type' {
            $text = [string](Opt 'text' '')
            if ($text -eq '') { throw 'type requires -text' }
            $interval = Num 'interval' 1
            if (Opt 'paste' $false) {
                $old = $null
                try { $old = Get-Clipboard -Raw -ErrorAction Stop } catch { }
                Set-Clipboard -Value $text
                Start-Sleep -Milliseconds 80
                [CuNative]::Key(17, $false, $false)   # ctrl down
                [CuNative]::Key(86, $false, $false)   # v
                [CuNative]::Key(86, $true, $false)
                [CuNative]::Key(17, $true, $false)
                Start-Sleep -Milliseconds 180
                if ($null -ne $old) { try { Set-Clipboard -Value $old } catch { } }
                $result = [ordered]@{ ok = $true; command = 'type'; mode = 'paste'; length = $text.Length }
            } else {
                foreach ($ch in $text.ToCharArray()) {
                    $code = [int]$ch
                    if ($code -eq 13 -or $code -eq 10) { [CuNative]::Key(13, $false, $false); [CuNative]::Key(13, $true, $false) }
                    elseif ($code -eq 9) { [CuNative]::Key(9, $false, $false); [CuNative]::Key(9, $true, $false) }
                    else { [CuNative]::Unicode([uint16]$code) }
                    if ($interval -gt 0) { Start-Sleep -Milliseconds $interval }
                }
                $result = [ordered]@{ ok = $true; command = 'type'; mode = 'unicode'; length = $text.Length }
            }
        }
        'key' {
            $spec = [string](Opt 'keys' '')
            if ($spec -eq '') { throw 'key requires -keys (e.g. ctrl+s, alt+tab, enter)' }
            $spec = $spec -replace '\+\+', '+plus'
            $parts = @($spec -split '\+' | Where-Object { $_ -ne '' })
            $mods = @{ 'ctrl' = 17; 'control' = 17; 'shift' = 16; 'alt' = 18; 'menu' = 18; 'win' = 91; 'lwin' = 91; 'rwin' = 92 }
            $named = @{
                'enter' = 13; 'return' = 13; 'tab' = 9; 'esc' = 27; 'escape' = 27; 'space' = 32; 'backspace' = 8; 'bs' = 8
                'delete' = 46; 'del' = 46; 'insert' = 45; 'ins' = 45; 'home' = 36; 'end' = 35
                'pageup' = 33; 'pgup' = 33; 'pagedown' = 34; 'pgdn' = 34
                'up' = 38; 'down' = 40; 'left' = 37; 'right' = 39
                'capslock' = 20; 'printscreen' = 44; 'prtsc' = 44; 'pause' = 19; 'scrolllock' = 145
                'apps' = 93; 'contextmenu' = 93; 'numlock' = 144
                'plus' = 187; 'equal' = 187; 'equals' = 187; 'minus' = 189; 'comma' = 188; 'period' = 190; 'dot' = 190
                'slash' = 191; 'semicolon' = 186; 'quote' = 222; 'backtick' = 192; 'grave' = 192
                'lbracket' = 219; 'rbracket' = 221; 'backslash' = 220
            }
            $extended = @(33, 34, 35, 36, 37, 38, 39, 40, 45, 46, 44, 91, 92, 93, 144)
            $pressedMods = New-Object System.Collections.ArrayList
            $main = $null
            foreach ($p in $parts) {
                $low = $p.ToLowerInvariant()
                if ($mods.ContainsKey($low)) {
                    if ($null -eq $main) { [void]$pressedMods.Add([int]$mods[$low]) }
                } else {
                    $main = $p
                }
            }
            if ($null -eq $main) { throw "no main key in: $spec" }
            $low = $main.ToLowerInvariant()
            $vk = 0
            $isExt = $false
            if ($named.ContainsKey($low)) { $vk = [int]$named[$low] }
            elseif ($low -match '^f([1-9]|1[0-9]|2[0-4])$') { $vk = 111 + [int]$Matches[1] }
            elseif ($main.Length -eq 1) {
                $c = [char]$main
                if ([char]::IsLetter($c)) { $vk = [int][char]::ToUpperInvariant($c) }
                elseif ([char]::IsDigit($c)) { $vk = [int]$c }
                else { $vk = 0 }
            }
            if ($vk -eq 0) { throw "unsupported key: $main" }
            $isExt = $extended -contains $vk
            foreach ($m in $pressedMods) { if ($m -eq 91 -or $m -eq 92) { [CuNative]::Key([uint16]$m, $false, $true) } else { [CuNative]::Key([uint16]$m, $false, $false) } }
            Start-Sleep -Milliseconds 30
            [CuNative]::Key([uint16]$vk, $false, $isExt)
            Start-Sleep -Milliseconds 25
            [CuNative]::Key([uint16]$vk, $true, $isExt)
            Start-Sleep -Milliseconds 25
            for ($i = $pressedMods.Count - 1; $i -ge 0; $i--) {
                $m = $pressedMods[$i]
                if ($m -eq 91 -or $m -eq 92) { [CuNative]::Key([uint16]$m, $true, $true) } else { [CuNative]::Key([uint16]$m, $true, $false) }
            }
            $result = [ordered]@{ ok = $true; command = 'key'; keys = $spec; vk = $vk }
        }
        'windows' {
            $all = Get-Windows
            $filter = [string](Opt 'filter' '')
            $probing = [string](Opt 'process' '')
            if ($filter -ne '') { $all = @($all | Where-Object { $_.title -like "*$filter*" }) }
            if ($probing -ne '') { $all = @($all | Where-Object { $_.process -eq $probing }) }
            $all = @($all | Select-Object -First 40)
            $result = [ordered]@{ ok = $true; command = 'windows'; count = $all.Count; windows = $all }
        }
        'focus' {
            $h = Resolve-Target
            if ($h -eq [IntPtr]::Zero) { throw 'no matching window' }
            $ok = [CuNative]::Activate($h)
            Start-Sleep -Milliseconds 250
            $result = [ordered]@{ ok = $ok; command = 'focus'; window = (Get-WinInfo($h)) }
        }
        'active' {
            $fg = [CuNative]::GetForegroundWindow()
            $result = [ordered]@{ ok = $true; command = 'active'; window = $(if ($fg -ne [IntPtr]::Zero) { Get-WinInfo($fg) } else { $null }) }
        }
        'launch' {
            $target = [string](Opt 'path' '')
            if ($target -eq '') { throw 'launch requires -path' }
            $launchArgs = [string](Opt 'arguments' '')
            if ($launchArgs -eq '') { $p = Start-Process -FilePath $target -PassThru } else { $p = Start-Process -FilePath $target -ArgumentList $launchArgs -PassThru }
            $result = [ordered]@{ ok = $true; command = 'launch'; pid = $p.Id; process = $p.ProcessName }
        }
        'wait' {
            $ms = Num 'ms' 500
            Start-Sleep -Milliseconds $ms
            $result = [ordered]@{ ok = $true; command = 'wait'; ms = $ms }
        }
        default { throw "unknown command: $Command" }
    }
} catch {
    $msg = $_.Exception.Message
    Write-Output (OutJson ([ordered]@{ ok = $false; command = $Command; error = $msg }))
    exit 1
}

Write-Output (OutJson $result)
exit 0
