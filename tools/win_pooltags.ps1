# oven 2026-11-17: Windows pool usage per tag (read-only, admin). Prints tag|NonPagedBytes|NonPagedOutstanding|PagedBytes for big tags. ASCII; run via EncodedCommand.
Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices;
public static class PT {
 [DllImport("ntdll.dll")] public static extern int NtQuerySystemInformation(int c, IntPtr b, int l, out int r);
 public static string Dump() {
  int len = 1 << 20; int r; IntPtr b = IntPtr.Zero; int st;
  while (true) { b = Marshal.AllocHGlobal(len); st = NtQuerySystemInformation(22, b, len, out r); if (st == unchecked((int)0xC0000004)) { Marshal.FreeHGlobal(b); len *= 2; continue; } break; }
  if (st != 0) return "status " + st.ToString("X");
  int n = Marshal.ReadInt32(b); var sb = new System.Text.StringBuilder();
  for (int i = 0; i < n; i++) { IntPtr e = IntPtr.Add(b, 8 + i * 40);
   byte[] t = new byte[4]; Marshal.Copy(e, t, 0, 4);
   long np = Marshal.ReadInt64(e, 32); long pp = Marshal.ReadInt64(e, 16);
   int na = Marshal.ReadInt32(e, 24); int nf = Marshal.ReadInt32(e, 28);
   if (np > 1048576 || pp > 104857600) sb.AppendLine(System.Text.Encoding.ASCII.GetString(t).Replace("\0"," ") + "|" + np + "|" + (na - nf) + "|" + pp); }
  Marshal.FreeHGlobal(b); return n + " tags\n" + sb.ToString(); } }
"@
(Get-Date -Format s); [PT]::Dump()
