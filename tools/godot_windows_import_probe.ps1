function Get-ImportProbeItem {
    param([string]$Root, [string[]]$Parts)
    $current = $Root
    for ($i = -1; $i -lt $Parts.Count; $i++) {
        if ($i -ge 0) {
            $current = Join-Path $current $Parts[$i]
        }
        try {
            $attributes = [IO.File]::GetAttributes($current)
        } catch {
            $cause = $_.Exception.GetBaseException()
            if ($cause -is [IO.FileNotFoundException] -or $cause -is [IO.DirectoryNotFoundException]) {
                return $null
            }
            throw
        }
        if ($attributes -band [IO.FileAttributes]::ReparsePoint) {
            throw "reparse_point"
        }
        $isDirectory = [bool]($attributes -band [IO.FileAttributes]::Directory)
        if ($isDirectory -ne ($i -lt ($Parts.Count - 1))) {
            throw "unexpected_file_type"
        }
    }
    return $current
}

function Get-GodotWindowsImportProbeAudit {
    param(
        [Parameter(Mandatory = $true)][string]$ProjectPath,
        [string[]]$ProbeSources = @()
    )
    $rows = [Collections.Generic.List[object]]::new()
    $active = 0
    try {
        $root = [IO.Path]::GetFullPath($ProjectPath)
        # An ancestor junction could make a different worktree look like this one.
        for ($ancestor = [IO.DirectoryInfo]::new($root); $null -ne $ancestor; $ancestor = $ancestor.Parent) {
            $kind = [IO.File]::GetAttributes($ancestor.FullName)
            if (-not ($kind -band [IO.FileAttributes]::Directory) -or ($kind -band [IO.FileAttributes]::ReparsePoint)) {
                throw "project_path_not_plain_directory"
            }
        }
        if ($ProbeSources.Count -gt 3) { throw "too_many_probes" }
    } catch {
        return [pscustomobject]@{ valid = $false; status = "invalid"; active_count = 0; probes = @(
            [pscustomobject]@{ source = $null; status = "invalid"; reason = "invalid_probe_scope" }
        ) }
    }
    $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($source in $ProbeSources) {
        $phase = "invalid_source_path"
        try {
            # Only known plain texture source paths under assets; no URI,
            # dot segments, separators other than slash, ADS or device names.
            if ($source -cnotmatch '\Aassets/(?:[A-Za-z0-9_-]+/)*[A-Za-z0-9_-]+\.(?:svg|png)\z' -or
                $source -match '(?:^|/)(?:con|prn|aux|nul|com[0-9]|lpt[0-9])(?=[/.]|$)') {
                throw $phase
            }
            if (-not $seen.Add($source)) { continue }
            $phase = "unexpected_source_file"
            $sourcePath = Get-ImportProbeItem -Root $root -Parts ($source.Split('/'))
            if ($null -eq $sourcePath) { continue }
            $active += 1
            if ([IO.FileInfo]::new($sourcePath).Length -eq 0) { throw $phase }

            $phase = "invalid_or_missing_metadata"
            $metadata = Get-ImportProbeItem -Root $root -Parts (($source + '.import').Split('/'))
            if ($null -eq $metadata) { throw $phase }
            $metadataLength = [IO.FileInfo]::new($metadata).Length
            if ($metadataLength -le 0 -or $metadataLength -gt 65536) { throw $phase }
            $remap = $false
            $dest = $null
            $leaf = [IO.Path]::GetFileName($source)
            $pattern = '\A\s*path\s*=\s*"res://\.godot/imported/(' +
                [regex]::Escape($leaf) + '-[0-9a-f]{32}\.ctex)"\s*\z'
            foreach ($line in [IO.File]::ReadAllLines($metadata)) {
                if ($line -cmatch '\A\s*\[([A-Za-z0-9_]+)\]\s*\z') {
                    $remap = $Matches[1] -ceq 'remap'
                } elseif ($remap -and $line -cmatch '\A\s*path\s*=') {
                    $match = [regex]::Match($line, $pattern)
                    if ($null -ne $dest -or -not $match.Success) { throw $phase }
                    $dest = $match.Groups[1].Value
                }
            }
            if ($null -eq $dest) { throw $phase } # feature-only remap is unsupported here

            $phase = "invalid_or_missing_artifact"
            $output = Get-ImportProbeItem -Root $root -Parts @('.godot', 'imported', $dest)
            if ($null -eq $output) { throw $phase }
            $canonicalPrefix = [IO.Path]::GetFullPath((Join-Path $root '.godot/imported')).TrimEnd([char[]]'\/') +
                [IO.Path]::DirectorySeparatorChar
            if (-not [IO.Path]::GetFullPath($output).StartsWith($canonicalPrefix, [StringComparison]::OrdinalIgnoreCase)) {
                throw $phase
            }
            $stream = [IO.File]::OpenRead($output)
            try {
                if ($stream.Length -lt 32) { throw $phase }
                foreach ($byte in @(0x47, 0x53, 0x54, 0x32)) {
                    if ($stream.ReadByte() -ne $byte) { throw $phase }
                }
            } finally {
                $stream.Dispose()
            }
            $rows.Add([pscustomobject]@{ source = $source; status = "ready"; reason = $null })
        } catch {
            # Never disclose a resolved external path; phase records the failing inspection.
            $rows.Add([pscustomobject]@{ source = $source; status = "invalid"; reason = $phase })
        }
    }
    $valid = @($rows.ToArray() | Where-Object { $_.status -eq 'invalid' }).Count -eq 0
    return [pscustomobject]@{
        valid = $valid
        status = if (-not $valid) { "invalid" } elseif ($active -eq 0) { "not_applicable" } else { "ready" }
        active_count = $active
        probes = $rows.ToArray()
    }
}
