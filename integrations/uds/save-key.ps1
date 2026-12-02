$ErrorActionPreference = 'Stop'
$directory = Join-Path $env:LOCALAPPDATA 'SberSmile'
$path = Join-Path $directory 'uds-key.dpapi'
$key = Read-Host 'UDS API key' -AsSecureString
try {
    if ($key.Length -eq 0) { throw 'Empty UDS API key.' }
    $encrypted = ConvertFrom-SecureString -SecureString $key
    [void][IO.Directory]::CreateDirectory($directory)
    [IO.File]::WriteAllText($path, $encrypted)
    Write-Output 'UDS key saved for the current Windows user.'
} finally {
    $key.Dispose()
}
