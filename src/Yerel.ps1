# Windows API: ağacı masaüstünde (pencerelerin arkasında) tutan ve masaüstü öne
# gelince ağacı görünür kılan küçük C# sınıfı.
# Ana.ps1 tarafından yüklenir; tek başına çalıştırılmaz.

if (-not ('DeskKeeper' -as [type])) {
Add-Type -ReferencedAssemblies System.Windows.Forms -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Windows.Forms;

public class DeskKeeper : NativeWindow {
    [StructLayout(LayoutKind.Sequential)]
    struct WINDOWPOS { public IntPtr hwnd; public IntPtr hwndInsertAfter; public int x; public int y; public int cx; public int cy; public uint flags; }
    [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
    [DllImport("user32.dll")] static extern int GetWindowLong(IntPtr h, int index);
    [DllImport("user32.dll")] static extern int SetWindowLong(IntPtr h, int index, int value);
    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr h, System.Text.StringBuilder sb, int max);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("user32.dll")] static extern IntPtr GetWindow(IntPtr h, uint cmd);
    [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
    static readonly IntPtr HWND_TOP = IntPtr.Zero;
    static readonly IntPtr HWND_TOPMOST = new IntPtr(-1);
    static readonly IntPtr HWND_NOTOPMOST = new IntPtr(-2);
    const uint GW_HWNDLAST = 1, GW_HWNDPREV = 3;

    static string ClassOf(IntPtr h) {
        System.Text.StringBuilder sb = new System.Text.StringBuilder(256);
        GetClassName(h, sb, 256);
        return sb.ToString();
    }
    static bool IsDesktopClass(string c) { return c == "Progman" || c == "WorkerW"; }

    // Görev çubuğu, Başlat menüsü, Alt+Tab gibi Windows parçaları öne gelince ağacın yerini değiştirmeyiz.
    static readonly string[] ShellClasses = {
        "Shell_TrayWnd", "Shell_SecondaryTrayWnd", "NotifyIconOverflowWindow",
        "TopLevelWindowForOverflowXamlIsland", "Windows.UI.Core.CoreWindow",
        "XamlExplorerHostIslandWindow", "MultitaskingViewFrame", "TaskListThumbnailWnd",
        "ForegroundStaging", "Xaml_WindowedPopupClass"
    };

    // 1: masaüstü önde, 0: başka bir uygulama önde,
    // 2: ağacı yerinde bırak (bu programın kendi penceresi/menüsü, görev çubuğu, Başlat menüsü,
    //    simge durumuna küçültülmüş pencere ya da önde hiçbir pencere yok)
    public static int ForegroundState() {
        IntPtr f = GetForegroundWindow();
        if (f == IntPtr.Zero) return 2;
        uint pid; GetWindowThreadProcessId(f, out pid);
        if (pid == (uint)System.Diagnostics.Process.GetCurrentProcess().Id) return 2;
        string c = ClassOf(f);
        if (IsDesktopClass(c)) return 1;
        if (IsIconic(f) || Array.IndexOf(ShellClasses, c) >= 0) return 2;
        return 0;
    }

    // Ağacın normal yeri: masaüstünün hemen üstü, bütün pencerelerin arkası.
    // (HWND_BOTTOM kullanınca ağaç bazen masaüstünün de arkasına düşüp kayboluyordu.)
    // En alttan yukarı doğru masaüstü olmayan ilk pencereyi bulup ağacı onun hemen altına koyarız.
    IntPtr AboveDesktop() {
        IntPtr h = GetWindow(Handle, GW_HWNDLAST);
        int guard = 0;
        while (h != IntPtr.Zero && guard++ < 5000) {
            if (h != Handle && !IsDesktopClass(ClassOf(h))) return h;
            h = GetWindow(h, GW_HWNDPREV);
        }
        return HWND_TOP;
    }

    // Masaüstü öne gelince (Win+D, masaüstüne tıklama) ağacı her şeyin üstüne çıkar,
    // başka uygulamaya geçince geri masaüstünün hemen üstüne al
    public void ShowOverDesktop(bool on) {
        if (on) { KeepBottom = false; SetWindowPos(Handle, HWND_TOPMOST, 0, 0, 0, 0, 0x0001 | 0x0002 | 0x0010); }
        else { SetWindowPos(Handle, HWND_NOTOPMOST, 0, 0, 0, 0, 0x0001 | 0x0002 | 0x0010); KeepBottom = true; SendToBottom(); }
    }

    public bool KeepBottom = true;

    public DeskKeeper(IntPtr h, bool keepBottom) {
        KeepBottom = keepBottom;
        AssignHandle(h);
        int ex = GetWindowLong(h, -20);
        SetWindowLong(h, -20, (ex | 0x80) & ~0x40000);
        if (KeepBottom) SendToBottom();
    }
    // Ağacı masaüstünün hemen üstüne, pencerelerin arkasına yerleştirir
    public void SendToBottom() {
        SetWindowPos(Handle, AboveDesktop(), 0, 0, 0, 0, 0x0001 | 0x0002 | 0x0010);
    }
    protected override void WndProc(ref Message m) {
        if (m.Msg == 0x0046 && KeepBottom) {
            WINDOWPOS wp = (WINDOWPOS)Marshal.PtrToStructure(m.LParam, typeof(WINDOWPOS));
            wp.hwndInsertAfter = AboveDesktop();
            wp.flags &= ~0x0004u;
            Marshal.StructureToPtr(wp, m.LParam, false);
        }
        base.WndProc(ref m);
    }
}
'@
}
