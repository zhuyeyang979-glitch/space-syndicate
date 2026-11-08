Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
function Assert-DevOutputPath {
 [CmdletBinding()]
 param([Parameter(Mandatory)][string]$Path,[string[]]$ApprovedRoots=@('D:\DevProjects','D:\DevStorage','E:\SpaceSyndicateData'))
 if(-not [IO.Path]::IsPathFullyQualified($Path)){throw 'STORAGE_ABSOLUTE_PATH_REQUIRED'}
 $full=[IO.Path]::GetFullPath($Path).TrimEnd('\')
 if($full.Substring(2).Contains(':')){throw 'STORAGE_ALTERNATE_STREAM_REJECTED'}
 $approved=$false
 foreach($root in $ApprovedRoots){
  $r=[IO.Path]::GetFullPath($root).TrimEnd('\')
  if($full -ieq $r -or $full.StartsWith($r+'\',[StringComparison]::OrdinalIgnoreCase)){$approved=$true;break}
 }
 if(-not $approved){throw "STORAGE_OUTSIDE_APPROVED_ROOT: $full"}
 $cursor=$full
 while($cursor){
  if(Test-Path -LiteralPath $cursor){
   $i=Get-Item -LiteralPath $cursor -Force -ErrorAction Stop
   if($i.Attributes -band [IO.FileAttributes]::ReparsePoint){throw "STORAGE_REPARSE_POINT_REJECTED: $cursor"}
   if(-not $i.PSIsContainer -and $cursor -ne $full){throw 'STORAGE_ANCESTOR_NOT_DIRECTORY'}
  }
  $parent=[IO.Path]::GetDirectoryName($cursor)
  if($parent -eq $cursor){break};$cursor=$parent
 }
 return $full
}
function Assert-DevStoragePolicy {
 param([Parameter(Mandatory)][object]$Policy)
 if($Policy.schema -cne 'dev-storage-policy-v2'){throw 'STORAGE_POLICY_SCHEMA_INVALID'}
 $fields=@('system_min_gib','system_fraction','system_transient_gib','system_hard_floor_gib','small_system_min_gib','small_system_fraction','small_max_write_gib','target_min_gib','target_fraction','write_multiplier','write_margin_gib','default_expected_write_gib')
 foreach($field in $fields){
  $property=$Policy.PSObject.Properties[$field]
  if($null -eq $property -or $null -eq $property.Value -or $property.Value -is [bool] -or $property.Value -is [string]){throw "STORAGE_POLICY_NUMBER_REQUIRED: $field"}
  $number=[double]$property.Value
  if(-not [double]::IsFinite($number)){throw "STORAGE_POLICY_NUMBER_NOT_FINITE: $field"}
 }
 if($Policy.system_min_gib -lt 10 -or $Policy.system_fraction -lt 0.05 -or $Policy.system_fraction -gt 0.5 -or $Policy.system_transient_gib -lt 1){throw 'STORAGE_SYSTEM_RESERVE_POLICY_INVALID'}
 if($Policy.system_hard_floor_gib -lt 4 -or $Policy.small_system_min_gib -lt 5 -or $Policy.small_system_fraction -lt 0.025 -or $Policy.small_system_fraction -gt $Policy.system_fraction -or $Policy.small_system_min_gib -gt $Policy.system_min_gib -or $Policy.system_hard_floor_gib -gt $Policy.small_system_min_gib){throw 'STORAGE_SMALL_RESERVE_POLICY_INVALID'}
 if($Policy.small_max_write_gib -le 0 -or $Policy.small_max_write_gib -gt 0.25){throw 'STORAGE_SMALL_WRITE_LIMIT_POLICY_INVALID'}
 if($Policy.target_min_gib -lt 20 -or $Policy.target_fraction -lt 0.05 -or $Policy.target_fraction -gt 0.5){throw 'STORAGE_TARGET_RESERVE_POLICY_INVALID'}
 if($Policy.write_multiplier -lt 1 -or $Policy.write_multiplier -gt 4 -or $Policy.write_margin_gib -lt 0.25 -or $Policy.default_expected_write_gib -le 0 -or $Policy.default_expected_write_gib -gt 4096){throw 'STORAGE_WRITE_BUDGET_POLICY_INVALID'}
}
function Get-DevStoragePolicy {
 $file=Assert-DevOutputPath 'D:\DevStorage\storage-policy.json' -ApprovedRoots @('D:\DevStorage')
 if(-not(Test-Path -LiteralPath $file -PathType Leaf)){throw 'STORAGE_POLICY_MISSING_NO_C_FALLBACK'}
 $p=Get-Content -LiteralPath $file -Raw -Encoding utf8|ConvertFrom-Json
 Assert-DevStoragePolicy $p
 return $p
}
function Get-DevStorageVolumes {
 @(foreach($letter in @('C','D','E')){
  try{$d=[IO.DriveInfo]::new($letter+':\');if(-not $d.IsReady){throw 'Volume not ready'}
   [pscustomobject]@{Drive=$letter;Available=$true;SizeBytes=[long]$d.TotalSize;FreeBytes=[long]$d.AvailableFreeSpace;Error=''}
  }catch{[pscustomobject]@{Drive=$letter;Available=$false;SizeBytes=0L;FreeBytes=0L;Error=$_.Exception.Message}}
 })
}
function Test-DevStorageCapacity {
 [CmdletBinding()]
 param([Parameter(Mandatory)][object[]]$Volumes,[Parameter(Mandatory)][object]$Policy,
       [ValidateSet('D','E')][string[]]$TargetDrives=@('D','E'),
       [ValidateRange(0,4096)][double]$ExpectedWriteGiB=2,
       [ValidateSet('Small','Standard','Build','Recording')][string]$TaskClass='Standard')
 Assert-DevStoragePolicy $Policy
 if(-not [double]::IsFinite($ExpectedWriteGiB) -or $ExpectedWriteGiB -le 0){throw 'STORAGE_POSITIVE_FINITE_WRITE_BUDGET_REQUIRED'}
 if($TaskClass -eq 'Small' -and $ExpectedWriteGiB -gt $Policy.small_max_write_gib){throw 'STORAGE_SMALL_TASK_BUDGET_EXCEEDED'}
 if($TargetDrives.Count -eq 0){throw 'STORAGE_TARGET_VOLUME_REQUIRED_NO_C_FALLBACK'}
 $errors=[Collections.Generic.List[object]]::new()
 $checks=[Collections.Generic.List[object]]::new()
 $letters=@('C')+@($TargetDrives|Select-Object -Unique)
 foreach($letter in $letters){
  $rows=@($Volumes|Where-Object Drive -ceq $letter)
  if($rows.Count -ne 1 -or $rows[0].Available -isnot [bool] -or -not $rows[0].Available){
   $errors.Add([pscustomobject]@{Code='STORAGE_VOLUME_MISSING_NO_C_FALLBACK';Drive=$letter;Message="Required $($letter): volume is missing or unavailable."})
   continue
  }
  $v=$rows[0]
  $size=[double]$v.SizeBytes;$free=[double]$v.FreeBytes
  if(-not [double]::IsFinite($size) -or -not [double]::IsFinite($free) -or $size -le 0 -or $free -lt 0 -or $free -gt $size){
   $errors.Add([pscustomobject]@{Code='STORAGE_VOLUME_MEASUREMENT_INVALID';Drive=$letter;Message='Invalid volume capacity/free-space measurement.'})
   continue
  }
  $hardFloor=0L
  if($letter -eq 'C'){
   $hardFloor=[long][math]::Ceiling([double]$Policy.system_hard_floor_gib*1GB)
   $systemMin=$Policy.system_min_gib;$systemFraction=$Policy.system_fraction
   if($TaskClass -eq 'Small'){$systemMin=$Policy.small_system_min_gib;$systemFraction=$Policy.small_system_fraction}
   $reserve=[long][math]::Ceiling([math]::Max([double]$systemMin*1GB,$size*[double]$systemFraction))
   $budget=[long][math]::Ceiling([double]$Policy.system_transient_gib*1GB)
  }else{
   $reserve=[long][math]::Ceiling([math]::Max([double]$Policy.target_min_gib*1GB,$size*[double]$Policy.target_fraction))
   $budget=[long][math]::Ceiling(($ExpectedWriteGiB*[double]$Policy.write_multiplier+[double]$Policy.write_margin_gib)*1GB)
  }
  $required=[math]::Max($hardFloor,$reserve+$budget)
  $checks.Add([pscustomobject]@{Drive=$letter;FreeBytes=[long]$free;CapacityBytes=[long]$size;ReserveBytes=$reserve;BudgetBytes=$budget;RequiredFreeBytes=[long]$required;HardFloorBytes=$hardFloor;HardFloorReady=($free -ge $hardFloor);Ready=($free -ge $required)})
  if($free -lt $hardFloor){
   $errors.Add([pscustomobject]@{Code='STORAGE_SYSTEM_HARD_STOP_NO_C_FALLBACK';Drive=$letter;Message=("C: free {0:N2} GiB is below hard floor {1:N2} GiB. No launch or C: fallback." -f ($free/1GB),($hardFloor/1GB))})
  }elseif($free -lt $required){
   $errors.Add([pscustomobject]@{Code='STORAGE_FREE_SPACE_BELOW_RESERVE_NO_C_FALLBACK';Drive=$letter;Message=("$($letter): free {0:N2} GiB; require {1:N2} GiB for $TaskClass including reserve and task budget. No C: fallback." -f ($free/1GB),($required/1GB))})
  }
 }
 [pscustomobject]@{Ready=($errors.Count -eq 0);TaskClass=$TaskClass;ExpectedWriteGiB=$ExpectedWriteGiB;SmallTaskMaxWriteGiB=[double]$Policy.small_max_write_gib;SystemHardFloorBytes=[long]([double]$Policy.system_hard_floor_gib*1GB);Checks=@($checks);Errors=@($errors);FallbackToC=$false}
}
function Get-DevStorageCapacity {
 param([ValidateSet('D','E')][string[]]$TargetDrives=@('D','E'),[ValidateRange(0,4096)][double]$ExpectedWriteGiB=2,
       [ValidateSet('Small','Standard','Build','Recording')][string]$TaskClass='Standard')
 Test-DevStorageCapacity -Volumes (Get-DevStorageVolumes) -Policy (Get-DevStoragePolicy) -TargetDrives $TargetDrives -ExpectedWriteGiB $ExpectedWriteGiB -TaskClass $TaskClass
}
function Assert-DevStorageCapacity {
 param([ValidateSet('D','E')][string[]]$TargetDrives=@('D','E'),[ValidateRange(0,4096)][double]$ExpectedWriteGiB=2,
       [ValidateSet('Small','Standard','Build','Recording')][string]$TaskClass='Standard')
 $r=Get-DevStorageCapacity -TargetDrives $TargetDrives -ExpectedWriteGiB $ExpectedWriteGiB -TaskClass $TaskClass
 if(-not $r.Ready){throw (($r.Errors|ForEach-Object {$_.Code+': '+$_.Message}) -join [Environment]::NewLine)}
 $r
}
function Get-DevToolEnvironment {
 param([Parameter(Mandatory)][string]$TempPath,[string]$CacheRoot='D:\DevStorage\caches')
 Assert-DevOutputPath $TempPath|Out-Null
 $root=Assert-DevOutputPath $CacheRoot -ApprovedRoots @('D:\DevStorage\caches')
 @{TEMP=$TempPath;TMP=$TempPath;NPM_CONFIG_CACHE=(Join-Path $root 'npm');PIP_CACHE_DIR=(Join-Path $root 'pip');UV_CACHE_DIR=(Join-Path $root 'uv')}
}
Export-ModuleMember -Function Assert-DevOutputPath,Get-DevStoragePolicy,Get-DevStorageVolumes,Test-DevStorageCapacity,Get-DevStorageCapacity,Assert-DevStorageCapacity,Get-DevToolEnvironment
