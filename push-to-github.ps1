param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$RepoUrl
)

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

if (-not (Test-Path ".git")) {
    Write-Host "not a git repo: $PSScriptRoot" -ForegroundColor Red
    exit 1
}

$existing = git remote get-url origin 2>$null
if ($LASTEXITCODE -eq 0 -and $existing) {
    Write-Host "origin -> $existing, updating" -ForegroundColor Yellow
    git remote set-url origin $RepoUrl
} else {
    git remote add origin $RepoUrl
}

Write-Host "pushing main -> $RepoUrl" -ForegroundColor Cyan
git push -u origin main

if ($LASTEXITCODE -ne 0) {
    Write-Host ""
    Write-Host "push failed. common causes:" -ForegroundColor Red
    Write-Host "  1) password auth: GitHub needs a Personal Access Token (scope: repo + workflow)"
    Write-Host "  2) repo already has commits: git pull --rebase origin main, then retry"
    exit 1
}

Write-Host ""
Write-Host "done. open the repo's Actions tab; build-ipa starts on its own." -ForegroundColor Green
