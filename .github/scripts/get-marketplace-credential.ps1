<#
.SYNOPSIS
  Signs in to the Visual Studio Marketplace with trusted publishing and returns a short-lived credential.

.DESCRIPTION
  No stored token is involved. The script runs inside a GitHub Actions job that has
  "permissions: id-token: write" and does two things:

  1. It asks GitHub for a signed statement (an OIDC token) that says which repository and
     workflow this run belongs to.
  2. It hands that statement to the Marketplace. The Marketplace compares it with the
     Trusted Publishing policy of the publisher and, when they match, returns a credential
     that is valid for 15 minutes.

  The credential is the only thing written to the output, so a caller can do:
    $token = & .github/scripts/get-marketplace-credential.ps1
  and pass it to "VsixPublisher.exe publish -personalAccessToken $token".

  Why not "VsixPublisher.exe publish -oidc": its own exchange leaves out the api-version and
  fails with VsixPub0047 (microsoft/vsmarketplace issue 2310, open on 2026-12-20). This script
  makes the same exchange with the api-version, as the madskristensen/publish-marketplace
  action does.
#>
param(
    [string]$PublishManifest = "publishManifest.json"
)

$ErrorActionPreference = 'Stop'

$publisher = (Get-Content -LiteralPath $PublishManifest -Raw | ConvertFrom-Json).publisher
if ([string]::IsNullOrWhiteSpace($publisher)) {
    throw "No 'publisher' found in $PublishManifest."
}

if (-not $env:ACTIONS_ID_TOKEN_REQUEST_URL -or -not $env:ACTIONS_ID_TOKEN_REQUEST_TOKEN) {
    throw "GitHub gave this job no way to prove its identity. The job needs 'permissions: id-token: write' and must run in GitHub Actions."
}

# 1. GitHub's signed statement about this run, addressed to the Marketplace.
$request = [System.UriBuilder]::new($env:ACTIONS_ID_TOKEN_REQUEST_URL)
$query = @($request.Query.TrimStart('?') -split '&' | Where-Object { $_ -and $_ -notmatch '^audience=' })
$request.Query = ($query + 'audience=marketplace.visualstudio.com') -join '&'
$oidc = Invoke-RestMethod -Method Get -Uri $request.Uri.AbsoluteUri -Headers @{
    Authorization = "Bearer $env:ACTIONS_ID_TOKEN_REQUEST_TOKEN"
    Accept        = 'application/json'
}
if ($oidc.value -isnot [string] -or [string]::IsNullOrWhiteSpace($oidc.value)) {
    throw "GitHub returned no identity token."
}
Write-Host "::add-mask::$($oidc.value)"

# 2. The Marketplace checks the statement against the publisher's Trusted Publishing policy.
try {
    $exchange = Invoke-RestMethod -Method Post `
        -Uri 'https://marketplace.visualstudio.com/_apis/gallery/token?api-version=7.2-preview.1' `
        -Headers @{
            Authorization          = "FederatedToken $($oidc.value)"
            Accept                 = 'application/json'
            'X-Market-CI-Provider' = 'github-actions'
        } `
        -ContentType 'application/json' `
        -Body (@{ publisherName = $publisher } | ConvertTo-Json -Compress)
}
catch {
    $detail = $_.ErrorDetails.Message
    if ([string]::IsNullOrWhiteSpace($detail)) { $detail = $_.Exception.Message }
    throw ("The Marketplace refused the sign-in for publisher '$publisher': $detail " +
        "Check the Trusted Publishing policy of the publisher: repository owner, repository and workflow file " +
        "name must match this run exactly, and the Environment field must be empty.")
}
if ($exchange.credential -isnot [string] -or [string]::IsNullOrWhiteSpace($exchange.credential)) {
    throw "The Marketplace answered the sign-in without a credential."
}
Write-Host "::add-mask::$($exchange.credential)"
Write-Host "Signed in to the Marketplace as publisher '$publisher' with trusted publishing."

$exchange.credential
