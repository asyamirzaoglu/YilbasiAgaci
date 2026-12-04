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
    static readonly IntPtr HWND_BOTTOM = new IntPtr(1);

    // 1: masaüstü önde, 2: bu programın kendi penceresi/menüsü önde, 0: başka bir uygulama önde
    public static int ForegroundState() {
        IntPtr f = GetForegroundWindow();
        if (f == IntPtr.Zero) return 0;
        uint pid; GetWindowThreadProcessId(f, out pid);
        if (pid == (uint)System.Diagnostics.Process.GetCurrentProcess().Id) return 2;
        System.Text.StringBuilder sb = new System.Text.StringBuilder(64);
        GetClassName(f, sb, 64);
        string c = sb.ToString();
        return (c == "WorkerW" || c == "Progman") ? 1 : 0;
    }
    // Masaüstü öne gelince ağacı masaüstünün üstüne çıkar, başka uygulamaya geçince geri arkaya al
    public void ShowOverDesktop(bool on) {
        if (on) { KeepBottom = false; SetWindowPos(Handle, new IntPtr(-1), 0, 0, 0, 0, 0x0001 | 0x0002 | 0x0010); }
        else { SetWindowPos(Handle, new IntPtr(-2), 0, 0, 0, 0, 0x0001 | 0x0002 | 0x0010); KeepBottom = true; SendToBottom(); }
    }

    public bool KeepBottom = true;

    public DeskKeeper(IntPtr h, bool keepBottom) {
        KeepBottom = keepBottom;
        AssignHandle(h);
        int ex = GetWindowLong(h, -20);
        SetWindowLong(h, -20, (ex | 0x80) & ~0x40000);
        if (KeepBottom) SendToBottom();
    }
    public void SendToBottom() {
        SetWindowPos(Handle, HWND_BOTTOM, 0, 0, 0, 0, 0x0001 | 0x0002 | 0x0010);
    }
    protected override void WndProc(ref Message m) {
        if (m.Msg == 0x0046 && KeepBottom) {
            WINDOWPOS wp = (WINDOWPOS)Marshal.PtrToStructure(m.LParam, typeof(WINDOWPOS));
            wp.hwndInsertAfter = HWND_BOTTOM;
            wp.flags &= ~0x0004u;
            Marshal.StructureToPtr(wp, m.LParam, false);
        }
        base.WndProc(ref m);
    }
}
'@
}
