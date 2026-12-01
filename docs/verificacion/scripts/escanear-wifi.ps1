# Pide a Windows un escaneo de redes Wi-Fi (WlanScan) y espera unos segundos.
# netsh wlan show networks solo muestra el resultado del ultimo escaneo; estando
# conectado, Windows escanea poco y la lista puede quedar reducida a una red.
param([int]$Espera = 6)
Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices;
public static class WlanEscaneo {
  [DllImport("wlanapi.dll")] static extern int WlanOpenHandle(uint v, IntPtr r, out uint nv, out IntPtr h);
  [DllImport("wlanapi.dll")] static extern int WlanCloseHandle(IntPtr h, IntPtr r);
  [DllImport("wlanapi.dll")] static extern int WlanEnumInterfaces(IntPtr h, IntPtr r, out IntPtr list);
  [DllImport("wlanapi.dll")] static extern int WlanScan(IntPtr h, ref Guid g, IntPtr ssid, IntPtr ie, IntPtr r);
  [DllImport("wlanapi.dll")] static extern void WlanFreeMemory(IntPtr p);
  public static int Escanear() {
    uint nv; IntPtr h; int rc = WlanOpenHandle(2, IntPtr.Zero, out nv, out h); if (rc != 0) return rc;
    IntPtr il; WlanEnumInterfaces(h, IntPtr.Zero, out il);
    int n = Marshal.ReadInt32(il);
    for (int i = 0; i < n; i++) {
      Guid g = (Guid)Marshal.PtrToStructure(new IntPtr(il.ToInt64() + 8 + i * 532), typeof(Guid));
      rc = WlanScan(h, ref g, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero);
    }
    WlanFreeMemory(il); WlanCloseHandle(h, IntPtr.Zero); return rc;
  }
}
'@
$rc = [WlanEscaneo]::Escanear()
Start-Sleep -Seconds $Espera
"WlanScan: codigo $rc"
