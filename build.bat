/* 2>nul
@echo off
setlocal
cd /d "%~dp0"
taskkill /im CalcPaste.exe /f >nul 2>&1
timeout /t 1 /nobreak >nul

set "CSC=%WINDIR%\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if not exist "%CSC%" set "CSC=%WINDIR%\Microsoft.NET\Framework\v4.0.30319\csc.exe"
if not exist "%CSC%" goto :fail

echo Creating icon...
"%CSC%" /nologo /target:winexe /out:CalcPaste.exe "%~nx0"
if errorlevel 1 goto :fail
start "" /wait CalcPaste.exe --makeicon
if not exist CalcPaste.ico goto :fail

echo Building CalcPaste.exe...
"%CSC%" /nologo /target:winexe /optimize+ /win32icon:CalcPaste.ico /out:CalcPaste.exe "%~nx0"
if errorlevel 1 goto :fail
del CalcPaste.ico

start "" CalcPaste.exe
echo Done.
exit /b 0

:fail
echo BUILD FAILED
pause
exit /b 1
*/
using System;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Imaging;
using System.Drawing.Text;
using System.IO;
using System.Runtime.InteropServices;
using System.Text.RegularExpressions;
using System.Threading;
using System.Windows.Forms;
using Microsoft.Win32;

class CalcPaste
{
    delegate bool EnumProc(IntPtr h, IntPtr p);

    [DllImport("user32.dll")]
    static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")]
    static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("user32.dll")]
    static extern bool EnumChildWindows(IntPtr h, EnumProc f, IntPtr p);
    [DllImport("user32.dll")]
    static extern uint GetClipboardSequenceNumber();
    [DllImport("kernel32.dll")]
    static extern IntPtr GetCurrentProcess();
    [DllImport("psapi.dll")]
    static extern bool EmptyWorkingSet(IntPtr process);

    const string RegKey = @"HKEY_CURRENT_USER\Software\CalcPaste";

    static string original, changed;
    static bool wasInCalc;
    static bool floatMode;
    static uint lastSeq;
    static IntPtr lastWindow;
    static bool lastResult;
    static int lastTick;

    static bool IsCalcProcess(IntPtr h)
    {
        uint pid;
        GetWindowThreadProcessId(h, out pid);
        try
        {
            using (var p = Process.GetProcessById((int)pid))
            {
                string n = p.ProcessName.ToLowerInvariant();
                return n == "calculatorapp" || n == "calculator" ||
                       n == "calc" || n == "win32calc";
            }
        }
        catch (Exception) { return false; }
    }

    static bool CalcIsActive()
    {
        IntPtr w = GetForegroundWindow();
        if (w == IntPtr.Zero) return false;

        if (w == lastWindow && Environment.TickCount - lastTick < 1000)
            return lastResult;

        bool found = IsCalcProcess(w);
        if (!found)
            EnumChildWindows(w, (h, p) => {
                found = IsCalcProcess(h);
                return !found;
            }, IntPtr.Zero);

        lastWindow = w;
        lastResult = found;
        lastTick = Environment.TickCount;
        return found;
    }

    static void SetClip(string s)
    {
        Clipboard.SetText(s);
        lastSeq = GetClipboardSequenceNumber();
    }

    static void Check()
    {
        bool inCalc = CalcIsActive();
        try
        {
            uint seq = GetClipboardSequenceNumber();
            bool isNew = seq != lastSeq;

            // ничего не изменилось: буфер не читаем
            if (!isNew && inCalc == wasInCalc) return;

            string clip = Clipboard.GetText();

            if (isNew)
            {
                original = null;
                lastSeq = seq;

                if ((inCalc || wasInCalc) && Regex.IsMatch(clip,
                    @"^\s*-?(\d{1,3}(\s\d{3})+|\d+)(,\d*)?(e[+-]?\d+)?\s*$"))
                {
                    string result = Regex.Replace(clip, @"\s", "");
                    if (floatMode) result = result.Replace(',', '.');
                    if (result != clip)
                    {
                        clip = result;
                        SetClip(clip);
                    }
                }
            }

            if (inCalc && Regex.IsMatch(clip, @"^\s*-?\d*\.\d*(e[+-]?\d+)?\s*$"))
            {
                string converted = clip.Replace('.', ',');
                SetClip(converted);
                original = clip;
                changed = converted;
            }
            else if (!inCalc && original != null)
            {
                if (clip == changed) SetClip(original);
                original = null;
            }

            wasInCalc = inCalc;
        }
        catch (ExternalException) { lastSeq = 0; }
    }

    static Bitmap DrawIcon(bool dot, int size)
    {
        var bmp = new Bitmap(size, size);
        using (var g = Graphics.FromImage(bmp))
        using (var font = new Font("Arial", size * 0.5f, FontStyle.Bold, GraphicsUnit.Pixel))
        using (var format = new StringFormat())
        {
            format.Alignment = StringAlignment.Center;
            format.LineAlignment = StringAlignment.Center;
            g.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
            g.Clear(dot ? Color.RoyalBlue : Color.DimGray);
            g.DrawString(dot ? "0.1" : "0,1", font, Brushes.White,
                         new RectangleF(0, 0, size, size), format);
        }
        return bmp;
    }

    static Icon TrayIcon(bool dot)
    {
        using (var bmp = DrawIcon(dot, 32))
            return Icon.FromHandle(bmp.GetHicon());
    }

    static void SaveIco(string path)
    {
        using (var bmp = DrawIcon(true, 256))
        using (var png = new MemoryStream())
        using (var w = new BinaryWriter(File.Create(path)))
        {
            bmp.Save(png, ImageFormat.Png);
            w.Write((short)0); w.Write((short)1); w.Write((short)1);
            w.Write((byte)0); w.Write((byte)0); w.Write((byte)0); w.Write((byte)0);
            w.Write((short)1); w.Write((short)32);
            w.Write((int)png.Length); w.Write(22);
            w.Write(png.ToArray());
        }
    }

    [STAThread]
    static void Main(string[] args)
    {
        if (args.Length > 0 && args[0] == "--makeicon")
        {
            SaveIco("CalcPaste.ico");
            return;
        }

        bool first;
        using (var mutex = new Mutex(true, "CalcPasteSingleInstance", out first))
        {
            if (!first) return;

            object saved = Registry.GetValue(RegKey, "FloatMode", 1);
            floatMode = saved == null || saved.ToString() != "0";
            lastSeq = GetClipboardSequenceNumber();

            var icon = new NotifyIcon { Icon = TrayIcon(floatMode), Text = "CalcPaste" };
            var menu = new ContextMenu();
            var item = new MenuItem("Float Mode ( . )") { Checked = floatMode };
            item.Click += (s, e) =>
            {
                floatMode = !floatMode;
                item.Checked = floatMode;
                icon.Icon = TrayIcon(floatMode);
                Registry.SetValue(RegKey, "FloatMode", floatMode ? 1 : 0);
            };
            menu.MenuItems.Add(item);
            menu.MenuItems.Add("-");
            menu.MenuItems.Add("Exit", (s, e) => Application.Exit());
            icon.ContextMenu = menu;
            icon.Visible = true;

            var timer = new System.Windows.Forms.Timer { Interval = 100 };
            timer.Tick += (s, e) => Check();
            timer.Start();

            var trim = new System.Windows.Forms.Timer { Interval = 10000 };
            trim.Tick += (s, e) => EmptyWorkingSet(GetCurrentProcess());
            trim.Start();

            Application.Run();
            icon.Visible = false;
        }
    }
}