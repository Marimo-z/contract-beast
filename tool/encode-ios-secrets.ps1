# 将 iOS 签名文件编码为 GitHub Actions Secrets（Windows）
# 用法:
#   .\tool\encode-ios-secrets.ps1 -P12Path .\cert.p12 -ProfilePath .\app.mobileprovision

param(
  [Parameter(Mandatory = $true)]
  [string] $P12Path,
  [Parameter(Mandatory = $true)]
  [string] $ProfilePath
)

$ErrorActionPreference = 'Stop'

function Encode-File([string] $Path) {
  if (-not (Test-Path -LiteralPath $Path)) {
    throw "文件不存在: $Path"
  }
  $bytes = [System.IO.File]::ReadAllBytes((Resolve-Path -LiteralPath $Path))
  return [Convert]::ToBase64String($bytes)
}

Write-Host ""
Write-Host "=== BUILD_CERTIFICATE_BASE64 ===" -ForegroundColor Cyan
Write-Host (Encode-File $P12Path)
Write-Host ""
Write-Host "=== BUILD_PROVISION_PROFILE_BASE64 ===" -ForegroundColor Cyan
Write-Host (Encode-File $ProfilePath)
Write-Host ""
Write-Host "另需手动填写 Secrets:" -ForegroundColor Yellow
Write-Host "  P12_PASSWORD     = 导出 p12 时的密码"
Write-Host "  APPLE_TEAM_ID    = 10 位团队 ID"
Write-Host "  KEYCHAIN_PASSWORD = 可选"
Write-Host ""
Write-Host "说明见 docs/IOS_GITHUB_ACTIONS.md"
