param(
    [string]$Candidate = "$PSScriptRoot/../build/contributors-cleanup/candidate.git",
    [string]$Report = "$PSScriptRoot/../build/contributors-cleanup/commit-map.json"
)
$ErrorActionPreference = 'Stop'
python "$PSScriptRoot/clean-contributor-history.py" $Candidate $Report --verify
if ($LASTEXITCODE -ne 0) { throw 'Contributor history verification failed' }
