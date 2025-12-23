param(
  [string]$DbUser = "finance",
  [string]$DbPass = "Finance@123456",
  [string]$JwtSecret = "dev-secret-change-me-please-32-bytes-min"
)

$ErrorActionPreference = "Stop"

Set-Location (Split-Path $PSScriptRoot -Parent)

$env:DB_USERNAME = $DbUser
$env:DB_PASSWORD = $DbPass
$env:APP_JWT_SECRET = $JwtSecret

Write-Host "Starting backend with:" -ForegroundColor Cyan
Write-Host "DB_USERNAME=$env:DB_USERNAME"
Write-Host "APP_JWT_SECRET length=$($env:APP_JWT_SECRET.Length)"

.\gradlew bootRun









