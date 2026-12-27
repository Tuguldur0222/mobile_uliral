param(
  [ValidateRange(0, 9)]
  [int] $StudentLastDigit = 0
)

$ErrorActionPreference = 'Stop'
$projectId = 'demo-minii-cargo'
$auth = 'http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts'
$documents = "http://127.0.0.1:8085/v1/projects/$projectId/databases/(default)/documents"
$adminPhone = '90000001'
$adminPassword = 'CargoDemo2026'
$credentials = @{
  email = "$adminPhone@cargo.invalid"
  password = $adminPassword
  returnSecureToken = $true
} | ConvertTo-Json

try {
  $admin = Invoke-RestMethod -Method Post -Uri "${auth}:signUp?key=demo" -Body $credentials -ContentType 'application/json'
} catch {
  if ($_.ErrorDetails.Message -notmatch 'EMAIL_EXISTS') { throw }
  $admin = Invoke-RestMethod -Method Post -Uri "${auth}:signInWithPassword?key=demo" -Body $credentials -ContentType 'application/json'
}

# The Firestore emulator accepts its owner token for local data provisioning.
$headers = @{ Authorization = 'Bearer owner' }
$profile = @{
  fields = @{
    name = @{ stringValue = 'Demo admin' }
    phone = @{ stringValue = $adminPhone }
    role = @{ stringValue = 'admin' }
  }
} | ConvertTo-Json -Depth 5
$tariff = @{ fields = @{ studentLastDigit = @{ integerValue = "$StudentLastDigit" } } } | ConvertTo-Json -Depth 5

Invoke-RestMethod -Method Patch -Uri "$documents/users/$($admin.localId)" -Headers $headers -Body ([System.Text.Encoding]::UTF8.GetBytes($profile)) -ContentType 'application/json; charset=utf-8' | Out-Null
Invoke-RestMethod -Method Patch -Uri "$documents/settings/tariff" -Headers $headers -Body $tariff -ContentType 'application/json' | Out-Null
Write-Output "Local admin ready: $adminPhone. Demo tariff: $((2500 + 100 * $StudentLastDigit)) MNT/kg."
