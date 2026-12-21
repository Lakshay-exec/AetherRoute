using System;
using System.ComponentModel;
using System.Runtime.InteropServices;

public sealed class AetherGlass : IDisposable
{
    private const int BackdropStyle = 0x08000000 | 0x00200000 | 0x0080 | 0x0020;
    private const int Popup = unchecked((int)0x80000000);
    private const int UseHostBackdropBrush = 17;
    private const int ShowWithoutActivation = 0x0040 | 0x0010;
    private const uint WindowPositionChanged = 0x0047;
    private const uint Activate = 0x0006;
    private const uint ShowWindowMsg = 0x0018;
    private const uint NonclientDestroy = 0x0082;

    [StructLayout(LayoutKind.Sequential)]
    private struct DispatcherOptions
    {
        public int Size, ThreadType, ApartmentType;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct Rect
    {
        public int Left, Top, Right, Bottom;
    }

    [ComImport, Guid("29E691FA-4567-4DCA-B319-D0F207EB6807"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    private interface ICompositorDesktopInterop
    {
        [PreserveSig]
        int CreateDesktopWindowTarget(IntPtr window, [MarshalAs(UnmanagedType.Bool)] bool topmost, out IntPtr target);
    }

    private delegate IntPtr SubclassCallback(IntPtr window, uint message, UIntPtr wParam, IntPtr lParam,
        UIntPtr id, UIntPtr data);

    [DllImport("CoreMessaging.dll")]
    private static extern int CreateDispatcherQueueController(DispatcherOptions options, out IntPtr controller);

    [DllImport("dwmapi.dll")]
    private static extern int DwmSetWindowAttribute(IntPtr window, int attribute, ref int value, int size);

    [DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    private static extern IntPtr CreateWindowEx(int exStyle, string className, string title, int style,
        int x, int y, int width, int height, IntPtr parent, IntPtr menu, IntPtr instance, IntPtr parameter);

    [DllImport("user32.dll")]
    private static extern bool DestroyWindow(IntPtr window);

    [DllImport("user32.dll")]
    private static extern bool GetWindowRect(IntPtr window, out Rect rectangle);

    [DllImport("user32.dll")]
    private static extern bool IsWindowVisible(IntPtr window);

    [DllImport("user32.dll")]
    private static extern bool IsIconic(IntPtr window);

    [DllImport("user32.dll")]
    private static extern bool ShowWindow(IntPtr window, int command);

    [DllImport("user32.dll")]
    private static extern bool SetWindowPos(IntPtr window, IntPtr insertAfter, int x, int y, int width, int height, int flags);

    [DllImport("comctl32.dll")]
    private static extern bool SetWindowSubclass(IntPtr window, SubclassCallback callback, UIntPtr id, UIntPtr data);

    [DllImport("comctl32.dll")]
    private static extern bool RemoveWindowSubclass(IntPtr window, SubclassCallback callback, UIntPtr id);

    [DllImport("comctl32.dll")]
    private static extern IntPtr DefSubclassProc(IntPtr window, uint message, UIntPtr wParam, IntPtr lParam);

    // This app has one UI thread and retains its compositor queue until exit.
    private static IntPtr dispatcherQueue;
    private readonly IntPtr foreground;
    private readonly SubclassCallback callback;
    private IntPtr backdrop;
    private bool tracking;
    private bool syncing;

    public int Width { get; private set; }
    public int Height { get; private set; }

    public AetherGlass(IntPtr foreground)
    {
        this.foreground = foreground;
        callback = OnWindowMessage;
        backdrop = CreateWindowEx(BackdropStyle, "Static", "", Popup, 0, 0, 0, 0,
            IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero);
        if (backdrop == IntPtr.Zero)
            throw new Win32Exception();
        Sync();
    }

    public static void InitializeDispatcher()
    {
        if (dispatcherQueue != IntPtr.Zero)
            return;
        var options = new DispatcherOptions { Size = Marshal.SizeOf(typeof(DispatcherOptions)), ThreadType = 2, ApartmentType = 2 };
        Marshal.ThrowExceptionForHR(CreateDispatcherQueueController(options, out dispatcherQueue));
    }

    public object CreateTarget(object compositor)
    {
        int enabled = 1;
        Marshal.ThrowExceptionForHR(DwmSetWindowAttribute(backdrop, UseHostBackdropBrush, ref enabled, sizeof(int)));
        IntPtr target;
        Marshal.ThrowExceptionForHR(((ICompositorDesktopInterop)compositor).CreateDesktopWindowTarget(backdrop, false, out target));
        try
        {
            return Marshal.GetObjectForIUnknown(target);
        }
        finally
        {
            Marshal.Release(target);
        }
    }

    public void TrackWindow()
    {
        tracking = SetWindowSubclass(foreground, callback, UIntPtr.Zero, UIntPtr.Zero);
        if (!tracking)
            throw new InvalidOperationException("Could not attach the glass backdrop to the window.");
        Sync();
    }

    public void Sync()
    {
        Rect rect;
        if (syncing || backdrop == IntPtr.Zero || !GetWindowRect(foreground, out rect))
            return;
        syncing = true;
        try
        {
            if (!IsWindowVisible(foreground) || IsIconic(foreground))
            {
                if (IsWindowVisible(backdrop))
                    ShowWindow(backdrop, 0);
                return;
            }

            Width = rect.Right - rect.Left;
            Height = rect.Bottom - rect.Top;
            if (tracking && IsWindowVisible(foreground))
                SetWindowPos(backdrop, foreground, rect.Left, rect.Top, Width, Height, ShowWithoutActivation);
        }
        finally
        {
            syncing = false;
        }
    }

    private IntPtr OnWindowMessage(IntPtr window, uint message, UIntPtr wParam, IntPtr lParam, UIntPtr id, UIntPtr data)
    {
        if (message == NonclientDestroy)
            Dispose();

        IntPtr result = DefSubclassProc(window, message, wParam, lParam);
        if (message == WindowPositionChanged || message == Activate || message == ShowWindowMsg)
            Sync();
        return result;
    }

    public void Dispose()
    {
        if (tracking)
        {
            RemoveWindowSubclass(foreground, callback, UIntPtr.Zero);
            tracking = false;
        }
        if (backdrop != IntPtr.Zero)
        {
            DestroyWindow(backdrop);
            backdrop = IntPtr.Zero;
        }
    }
}
