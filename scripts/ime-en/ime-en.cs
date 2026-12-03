// 지금 앞에 있는 창(Neovim이 도는 터미널)의 한글 입력기를 영문으로 돌린다.
// autocmds.lua가 InsertLeave·CmdlineLeave 때 부른다. "get"을 주면 바꾸지 않고 지금 상태만 찍는다(1 = 한글, 0 = 영문).
// 만들기: scripts/ime-en/build.ps1
using System;
using System.Runtime.InteropServices;

static class ImeEn
{
    [StructLayout(LayoutKind.Sequential)]
    struct RECT { public int Left, Top, Right, Bottom; }

    [StructLayout(LayoutKind.Sequential)]
    struct GUITHREADINFO
    {
        public int cbSize, flags;
        public IntPtr hwndActive, hwndFocus, hwndCapture, hwndMenuOwner, hwndMoveSize, hwndCaret;
        public RECT rcCaret;
    }

    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr hWnd, IntPtr pid);
    [DllImport("user32.dll")] static extern bool GetGUIThreadInfo(uint tid, ref GUITHREADINFO info);
    [DllImport("imm32.dll")] static extern IntPtr ImmGetDefaultIMEWnd(IntPtr hWnd);
    [DllImport("user32.dll")]
    static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint msg, IntPtr wParam, IntPtr lParam,
        uint flags, uint timeoutMs, out IntPtr result);

    const uint WM_IME_CONTROL = 0x283;
    const int IMC_GETCONVERSIONMODE = 0x001;
    const int IMC_SETCONVERSIONMODE = 0x002;
    const int IME_CMODE_HANGUL = 0x001;
    const uint SMTO_ABORTIFHUNG = 0x2;

    static int Main(string[] args)
    {
        IntPtr fg = GetForegroundWindow();
        if (fg == IntPtr.Zero) return 1;

        // 입력기 창은 스레드마다 하나라 포커스 창이든 바깥 창이든 같지만, 포커스 창을 먼저 쓴다.
        IntPtr target = fg;
        var gui = new GUITHREADINFO();
        gui.cbSize = Marshal.SizeOf(typeof(GUITHREADINFO));
        if (GetGUIThreadInfo(GetWindowThreadProcessId(fg, IntPtr.Zero), ref gui) && gui.hwndFocus != IntPtr.Zero)
            target = gui.hwndFocus;

        IntPtr ime = ImmGetDefaultIMEWnd(target);
        if (ime == IntPtr.Zero) return 2;

        IntPtr mode;
        if (SendMessageTimeout(ime, WM_IME_CONTROL, (IntPtr)IMC_GETCONVERSIONMODE, IntPtr.Zero,
                SMTO_ABORTIFHUNG, 200, out mode) == IntPtr.Zero) return 3;

        if (args.Length > 0 && args[0] == "get")
        {
            Console.WriteLine(mode.ToInt64() & IME_CMODE_HANGUL);
            return 0;
        }

        long m = mode.ToInt64();
        if ((m & IME_CMODE_HANGUL) == 0) return 0; // 이미 영문
        IntPtr ignored;
        SendMessageTimeout(ime, WM_IME_CONTROL, (IntPtr)IMC_SETCONVERSIONMODE, (IntPtr)(m & ~IME_CMODE_HANGUL),
            SMTO_ABORTIFHUNG, 200, out ignored);
        return 0;
    }
}
