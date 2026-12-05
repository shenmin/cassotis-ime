param(
    [string]$Version = '',
    [string]$SourceRoot = '..',
    [string]$ScriptPath = '..\installer\cassotis_ime.iss'
)

$ErrorActionPreference = 'Stop'

function resolve-iscc {
    $candidates = @(
        'C:\Program Files (x86)\Inno Setup 6\ISCC.exe',
        'C:\Program Files\Inno Setup 6\ISCC.exe'
    )

    foreach ($candidate in $candidates) {
        if (Test-Path -LiteralPath $candidate) {
            return $candidate
        }
    }

    $cmd = Get-Command iscc.exe -ErrorAction SilentlyContinue
    if ($cmd -ne $null) {
        return $cmd.Source
    }

    throw 'ISCC.exe not found. Please install Inno Setup 6.'
}

function require-path {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    if (-not (Test-Path -LiteralPath $Path)) {
        throw "Missing required path: $Path"
    }
}

function get-shared-version {
    param(
        [Parameter(Mandatory = $true)]
        [string]$VersionPropsPath
    )

    require-path $VersionPropsPath

    [xml]$xml = Get-Content -LiteralPath $VersionPropsPath -Raw -Encoding UTF8
    $versionText = [string]($xml.Project.PropertyGroup.CassotisVersion | Select-Object -First 1)
    if ([string]::IsNullOrWhiteSpace($versionText)) {
        throw "CassotisVersion not found in $VersionPropsPath"
    }

    return $versionText.Trim()
}

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $scriptDir '..\tools\runtime_payload_fingerprint.ps1')
. (Join-Path $scriptDir '..\tools\base_dictionary.ps1')
$resolvedScriptPath = Resolve-Path -LiteralPath (Join-Path $scriptDir $ScriptPath)
$resolvedSourceRoot = Resolve-Path -LiteralPath (Join-Path $scriptDir $SourceRoot)
$versionPropsPath = Join-Path $resolvedSourceRoot 'version.props'
$localAppData = $env:LOCALAPPDATA
if ([string]::IsNullOrWhiteSpace($localAppData)) {
    $localAppData = [Environment]::GetFolderPath('LocalApplicationData')
}
$runtimeDataSourceDir = Join-Path $localAppData 'CassotisIme\data'
$iscc = resolve-iscc

if ([string]::IsNullOrWhiteSpace($Version)) {
    $Version = get-shared-version -VersionPropsPath $versionPropsPath
}

$runtimePayloadFiles = @(
    'out\cassotis_ime_host.exe',
    'out\cassotis_ime_tray_host.exe',
    'out\cassotis_ime_svr.dll',
    'out\cassotis_ime_svr32.dll',
    'out\cassotis_ime_profile_reg.exe',
    'out\sqlite3_64.dll',
    'out\cassotis_pinyin_transformer_ort.dll',
    'out\onnxruntime.dll',
    'out\onnxruntime_providers_shared.dll',
    'out\char_lm\char_lm.onnx',
    'out\char_lm\char_lm_vocab.bin',
    'out\char_lm\pinyin_readings.json',
    'out\char_lm\runtime_manifest.json'
)

$requiredFiles = @(
    'cassotis_ime_yanquan.ico',
    'version.props'
) + $runtimePayloadFiles + @(
    'third_party\onnxruntime\LICENSE',
    'third_party\onnxruntime\ThirdPartyNotices.txt',
    'third_party\opencc\LICENSE',
    'third_party\wubi_haifeng\LICENSE',
    'third_party\shape_input\NOTICE.txt',
    'third_party\shape_input\CHAIZI-LICENSE.txt',
    'third_party\emoji\NOTICE.txt',
    'third_party\emoji\UNICODE-LICENSE.txt'
)

foreach ($relativePath in $requiredFiles) {
    require-path (Join-Path $resolvedSourceRoot $relativePath)
}

require-path (Join-Path $runtimeDataSourceDir 'dict_sc.db')
require-path (Join-Path $runtimeDataSourceDir 'dict_tc.db')
# The Wubi/pinyin mixed scheme's code table (rebuild_dict.ps1 copies it).
require-path (Join-Path $runtimeDataSourceDir 'wubi86_table.txt')
# The stroke and component tables of u (rebuild_dict.ps1 copies them).
require-path (Join-Path $runtimeDataSourceDir 'shape_input_sc.txt')
require-path (Join-Path $runtimeDataSourceDir 'shape_input_tc.txt')
# The tables of emoji after words (rebuild_dict.ps1 copies them).
require-path (Join-Path $runtimeDataSourceDir 'emoji_sc.txt')
require-path (Join-Path $runtimeDataSourceDir 'emoji_tc.txt')

# The runtime reads short-word promotions from the dictionary instead of a
# model, and the word frequencies of the general text and of conversation for
# the choice without a context. A dictionary without any of them is quietly
# worse, so it is not packaged.
$dictInit = Join-Path $resolvedSourceRoot 'out\cassotis_ime_dict_init.exe'
require-path $dictInit
foreach ($dictName in @('dict_sc.db', 'dict_tc.db')) {
    & $dictInit (Join-Path $runtimeDataSourceDir $dictName) (Join-Path $resolvedSourceRoot 'data\schema.sql') '--require-short-promotion'
    if ($LASTEXITCODE -ne 0) {
        throw "$dictName has no short promotion table. Run rebuild_dict.ps1 first."
    }
    & $dictInit (Join-Path $runtimeDataSourceDir $dictName) (Join-Path $resolvedSourceRoot 'data\schema.sql') '--require-word-frequency'
    if ($LASTEXITCODE -ne 0) {
        throw "$dictName has no word frequency table. Run rebuild_dict.ps1 first."
    }
    & $dictInit (Join-Path $runtimeDataSourceDir $dictName) (Join-Path $resolvedSourceRoot 'data\schema.sql') '--require-conversation-frequency'
    if ($LASTEXITCODE -ne 0) {
        throw "$dictName has no conversation frequency table. Run rebuild_dict.ps1 first."
    }
}

# Every account reads the packaged copy read-only from the program folder.
foreach ($dictName in @('dict_sc.db', 'dict_tc.db')) {
    Assert-CassotisPackagedDictionary -Path (Join-Path $runtimeDataSourceDir $dictName)
}

# Dictionary-only updates need a new immutable directory too. Hash after the
# dictionary validator, which can migrate a database before packaging it.
$runtimeBuildId = Get-CassotisRuntimeBuildId -SourceRoot $resolvedSourceRoot `
    -RuntimePayloadFiles $runtimePayloadFiles -RuntimeDataSourceDir $runtimeDataSourceDir

Write-Host "[installer] runtime_build_id=$runtimeBuildId"
& $iscc ("/DAppVersion=$Version") ("/DRuntimeBuildId=$runtimeBuildId") ("/DSourceRoot=$resolvedSourceRoot") ("/DRuntimeDataSourceDir=$runtimeDataSourceDir") $resolvedScriptPath
if ($LASTEXITCODE -ne 0) {
    throw "ISCC failed with exit code $LASTEXITCODE"
}
