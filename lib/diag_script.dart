/// Script de diagnóstico executado no Windows remoto. Só lê informações e devolve JSON.
const diagScript = r'''
$ErrorActionPreference='SilentlyContinue';$ProgressPreference='SilentlyContinue'
$o=Get-CimInstance Win32_OperatingSystem
$d=@(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3'|%{@{d=$_.DeviceID;f=[math]::Round($_.FreeSpace/1GB,1);t=[math]::Round($_.Size/1GB,1)}})
$m=Get-MpComputerStatus
$n=@{};Get-MpThreat|%{$n["$($_.ThreatID)"]=$_.ThreatName}
$t=@(Get-MpThreatDetection|select -First 15|%{@{n=$n["$($_.ThreatID)"];r=($_.Resources -join ';')}})
$p=@(Get-CimInstance Win32_Process|?{$_.ExecutablePath -match '\\(Temp|Downloads|Public|AppData)\\'}|select -First 20|%{@{n=$_.Name;p=$_.ExecutablePath;s="$((Get-AuthenticodeSignature $_.ExecutablePath).Status)"}})
$r=@(foreach($h in 'HKLM','HKCU'){(Get-ItemProperty "${h}:\Software\Microsoft\Windows\CurrentVersion\Run").PSObject.Properties|?{$_.Name -notmatch '^PS'}|%{@{n=$_.Name;v="$($_.Value)"}}})
$f=@(Get-WinEvent -FilterHashtable @{LogName='Security';Id=4625;StartTime=(Get-Date).AddHours(-24)} -MaxEvents 500).Count
$a=@(Get-LocalGroupMember -SID S-1-5-32-544|%{"$($_.Name)"})
@{host=$env:COMPUTERNAME;os=$o.Caption;ram=[math]::Round($o.TotalVisibleMemorySize/1MB,1);disks=$d;av=@{on=$m.AntivirusEnabled;rt=$m.RealTimeProtectionEnabled;sig=$m.AntivirusSignatureAge};threats=$t;procs=$p;run=$r;fails=$f;admins=$a;nla=(Get-ItemProperty 'HKLM:\System\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp').UserAuthentication}|ConvertTo-Json -Depth 4 -Compress
''';
