namespace AgentPad.Core
{
    using System;
    using System.Collections.Generic;
    using System.Diagnostics;
    using System.Runtime.InteropServices;

    /// <summary>
    /// Brings an agent's terminal window/tab to the front:
    ///  • macOS: selects the iTerm2 or Terminal.app tab owning <c>tty</c> (passed via osascript argv, never interpolated).
    ///  • Windows: walks the process ancestry of <c>pid</c> (up to WindowsTerminal / PowerShell / mintty / IDE) and focuses its window via Win32.
    /// </summary>
    public static class TerminalFocus
    {
        internal const String Script = @"
on run argv
  set targetTty to item 1 of argv
  if application ""iTerm2"" is running then
    tell application ""iTerm2""
      repeat with w in windows
        repeat with t in tabs of w
          repeat with s in sessions of t
            if (tty of s as text) is targetTty then
              select w
              tell t to select
              tell s to select
              activate
              return ""iTerm2""
            end if
          end repeat
        end repeat
      end repeat
    end tell
  end if
  if application ""Terminal"" is running then
    tell application ""Terminal""
      repeat with w in windows
        repeat with t in tabs of w
          if (tty of t as text) is targetTty then
            set selected of t to true
            set index of w to 1
            activate
            return ""Terminal""
          end if
        end repeat
      end repeat
    end tell
  end if
  return """"
end run";

        public static String Focus(String tty) => Focus(tty, 0, null, null);

        public static String Focus(String tty, Int32 pid, String tool = null, String project = null)
        {
            if (OperatingSystem.IsMacOS())
            {
                return FocusMacTty(tty);
            }

            if (OperatingSystem.IsWindows())
            {
                var focused = FocusWindowsPid(pid);
                if (!String.IsNullOrEmpty(focused))
                {
                    return focused;
                }

                return FocusWindowsByToolAndProject(tool, project);
            }

            return "";
        }

        private static String FocusMacTty(String tty)
        {
            if (!IsValidTty(tty))
            {
                return "";
            }

            try
            {
                var psi = new ProcessStartInfo("/usr/bin/osascript")
                {
                    RedirectStandardInput = true,
                    RedirectStandardOutput = true,
                    RedirectStandardError = true,
                    UseShellExecute = false,
                    CreateNoWindow = true,
                };
                psi.ArgumentList.Add("-");
                psi.ArgumentList.Add(tty);
                using var p = Process.Start(psi);
                p.StandardInput.Write(Script);
                p.StandardInput.Close();
                var output = p.StandardOutput.ReadToEndAsync();
                if (!p.WaitForExit(4000))
                {
                    p.Kill();
                    return "";
                }

                return output.Result.Trim();
            }
            catch (Exception)
            {
                return "";
            }
        }

        private static String FocusWindowsPid(Int32 pid)
        {
            if (pid <= 0)
            {
                return "";
            }

            try
            {
                var chain = AncestorPidsWindows(pid, maxDepth: 8);
                if (chain.Count == 0)
                {
                    return "";
                }

                var found = IntPtr.Zero;
                var matchedPid = 0u;

                // Prefer closest ancestor with a visible top-level window (e.g. WindowsTerminal.exe, pwsh.exe, Code.exe, Cursor.exe).
                foreach (var targetPid in chain)
                {
                    Win32.EnumWindows((hWnd, _) =>
                    {
                        if (!Win32.IsWindowVisible(hWnd))
                        {
                            return true;
                        }

                        Win32.GetWindowThreadProcessId(hWnd, out var winPid);
                        if (winPid == (UInt32)targetPid)
                        {
                            found = hWnd;
                            matchedPid = winPid;
                            return false;
                        }

                        return true;
                    }, IntPtr.Zero);

                    if (found != IntPtr.Zero)
                    {
                        break;
                    }
                }

                if (found == IntPtr.Zero)
                {
                    return "";
                }

                ForceForeground(found);
                return matchedPid.ToString();
            }
            catch (Exception)
            {
                return "";
            }
        }

        private static String FocusWindowsByToolAndProject(String tool, String project)
        {
            try
            {
                var t = (tool ?? "").Trim().ToLowerInvariant();
                var p = (project ?? "").Trim();
                String[] preferredProcs = t switch
                {
                    "cursor" => new[] { "cursor" },
                    "agy" or "antigravity" => new[] { "antigravity", "windowsterminal", "pwsh", "powershell" },
                    "claude" or "codex" or "opencode" or "copilot" or "gemini" => new[] { "windowsterminal", "pwsh", "powershell", "code", "cursor", "antigravity" },
                    _ => new[] { "windowsterminal", "cursor", "antigravity", "code", "pwsh", "powershell" },
                };

                var pidToName = new Dictionary<UInt32, String>();
                foreach (var proc in Process.GetProcesses())
                {
                    try
                    {
                        pidToName[(UInt32)proc.Id] = proc.ProcessName.ToLowerInvariant();
                    }
                    catch (Exception)
                    {
                    }
                    finally
                    {
                        proc.Dispose();
                    }
                }

                var bestHwnd = IntPtr.Zero;
                var bestPid = 0u;
                var bestScore = -1;

                Win32.EnumWindows((hWnd, _) =>
                {
                    if (!Win32.IsWindowVisible(hWnd))
                    {
                        return true;
                    }

                    var titleLen = Win32.GetWindowTextLength(hWnd);
                    if (titleLen <= 0)
                    {
                        return true;
                    }

                    Win32.GetWindowThreadProcessId(hWnd, out var winPid);
                    if (!pidToName.TryGetValue(winPid, out var pname))
                    {
                        return true;
                    }

                    var rank = Array.IndexOf(preferredProcs, pname);
                    if (rank < 0)
                    {
                        return true;
                    }

                    var sb = new System.Text.StringBuilder(titleLen + 1);
                    Win32.GetWindowText(hWnd, sb, sb.Capacity);
                    var title = sb.ToString();

                    var score = (preferredProcs.Length - rank) * 10;
                    if (!String.IsNullOrEmpty(t) && title.IndexOf(t, StringComparison.OrdinalIgnoreCase) >= 0)
                    {
                        score += 40;
                    }

                    if (!String.IsNullOrEmpty(p) && p.Length >= 2 && title.IndexOf(p, StringComparison.OrdinalIgnoreCase) >= 0)
                    {
                        score += 25;
                    }

                    if (score > bestScore)
                    {
                        bestScore = score;
                        bestHwnd = hWnd;
                        bestPid = winPid;
                    }

                    return true;
                }, IntPtr.Zero);

                if (bestHwnd == IntPtr.Zero)
                {
                    return "";
                }

                ForceForeground(bestHwnd);
                return bestPid.ToString();
            }
            catch (Exception)
            {
                return "";
            }
        }

        private static void ForceForeground(IntPtr hWnd)
        {
            if (hWnd == IntPtr.Zero)
            {
                return;
            }

            if (Win32.IsIconic(hWnd))
            {
                Win32.ShowWindow(hWnd, Win32.SW_RESTORE);
            }

            Win32.AllowSetForegroundWindow(Win32.ASFW_ANY);

            var fg = Win32.GetForegroundWindow();
            var fgThread = fg != IntPtr.Zero ? Win32.GetWindowThreadProcessId(fg, out _) : 0u;
            var targetThread = Win32.GetWindowThreadProcessId(hWnd, out _);
            var curThread = Win32.GetCurrentThreadId();
            var attachedFg = false;
            var attachedTarget = false;

            try
            {
                if (fgThread != 0 && fgThread != curThread)
                {
                    attachedFg = Win32.AttachThreadInput(curThread, fgThread, true);
                }

                if (targetThread != 0 && targetThread != curThread && targetThread != fgThread)
                {
                    attachedTarget = Win32.AttachThreadInput(curThread, targetThread, true);
                }

                Win32.BringWindowToTop(hWnd);
                Win32.SetForegroundWindow(hWnd);
            }
            finally
            {
                if (attachedTarget)
                {
                    Win32.AttachThreadInput(curThread, targetThread, false);
                }

                if (attachedFg)
                {
                    Win32.AttachThreadInput(curThread, fgThread, false);
                }
            }
        }

        private static List<Int32> AncestorPidsWindows(Int32 startPid, Int32 maxDepth)
        {
            var parents = new Dictionary<UInt32, UInt32>();
            var snap = Win32.CreateToolhelp32Snapshot(Win32.TH32CS_SNAPPROCESS, 0);
            if (snap != IntPtr.Zero && snap != new IntPtr(-1))
            {
                try
                {
                    var entry = new Win32.PROCESSENTRY32 { dwSize = (UInt32)Marshal.SizeOf<Win32.PROCESSENTRY32>() };
                    if (Win32.Process32First(snap, ref entry))
                    {
                        do
                        {
                            parents[entry.th32ProcessID] = entry.th32ParentProcessID;
                        }
                        while (Win32.Process32Next(snap, ref entry));
                    }
                }
                finally
                {
                    Win32.CloseHandle(snap);
                }
            }

            var chain = new List<Int32>();
            var cur = (UInt32)startPid;
            for (var i = 0; i < maxDepth && cur > 4 && !chain.Contains((Int32)cur); i++)
            {
                chain.Add((Int32)cur);
                if (!parents.TryGetValue(cur, out var next) || next == 0)
                {
                    break;
                }

                cur = next;
            }

            return chain;
        }

        public static Boolean IsValidTty(String tty) =>
            !String.IsNullOrEmpty(tty)
            && System.Text.RegularExpressions.Regex.IsMatch(tty, @"^/dev/ttys?[0-9a-z]{1,6}$");

        private static class Win32
        {
            public const UInt32 TH32CS_SNAPPROCESS = 0x00000002;
            public const Int32 SW_RESTORE = 9;
            public const UInt32 ASFW_ANY = 0xFFFFFFFF;

            public delegate Boolean EnumWindowsProc(IntPtr hWnd, IntPtr lParam);

            [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
            public struct PROCESSENTRY32
            {
                public UInt32 dwSize;
                public UInt32 cntUsage;
                public UInt32 th32ProcessID;
                public IntPtr th32DefaultHeapID;
                public UInt32 th32ModuleID;
                public UInt32 cntThreads;
                public UInt32 th32ParentProcessID;
                public Int32 pcPriClassBase;
                public UInt32 dwFlags;
                [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 260)]
                public String szExeFile;
            }

            [DllImport("user32.dll")]
            public static extern Boolean EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);

            [DllImport("user32.dll")]
            public static extern Boolean IsWindowVisible(IntPtr hWnd);

            [DllImport("user32.dll")]
            public static extern Boolean IsIconic(IntPtr hWnd);

            [DllImport("user32.dll")]
            public static extern Boolean ShowWindow(IntPtr hWnd, Int32 nCmdShow);

            [DllImport("user32.dll")]
            public static extern Boolean SetForegroundWindow(IntPtr hWnd);

            [DllImport("user32.dll")]
            public static extern Boolean BringWindowToTop(IntPtr hWnd);

            [DllImport("user32.dll")]
            public static extern IntPtr GetForegroundWindow();

            [DllImport("user32.dll")]
            public static extern Boolean AttachThreadInput(UInt32 idAttach, UInt32 idAttachTo, Boolean fAttach);

            [DllImport("user32.dll")]
            public static extern Boolean AllowSetForegroundWindow(UInt32 dwProcessId);

            [DllImport("user32.dll", CharSet = CharSet.Unicode)]
            public static extern Int32 GetWindowText(IntPtr hWnd, System.Text.StringBuilder lpString, Int32 nMaxCount);

            [DllImport("user32.dll", CharSet = CharSet.Unicode)]
            public static extern Int32 GetWindowTextLength(IntPtr hWnd);

            [DllImport("user32.dll")]
            public static extern UInt32 GetWindowThreadProcessId(IntPtr hWnd, out UInt32 lpdwProcessId);

            [DllImport("kernel32.dll")]
            public static extern UInt32 GetCurrentThreadId();

            [DllImport("kernel32.dll", SetLastError = true)]
            public static extern IntPtr CreateToolhelp32Snapshot(UInt32 dwFlags, UInt32 th32ProcessID);

            [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
            public static extern Boolean Process32First(IntPtr hSnapshot, ref PROCESSENTRY32 lppe);

            [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
            public static extern Boolean Process32Next(IntPtr hSnapshot, ref PROCESSENTRY32 lppe);

            [DllImport("kernel32.dll", SetLastError = true)]
            public static extern Boolean CloseHandle(IntPtr hObject);
        }
    }
}
