# Lægger en udgave af Steampunk Odyssey på hjemmesiden (games/steampunk-odyssey/play.html) og bygger sitet.
#   powershell -File _publish_steampunk.ps1                 nyeste nummererede udgave (fx v0.41)
#   powershell -File _publish_steampunk.ps1 -Version 0.42   en bestemt udgave
# Scriptet kopierer den byggede HTML-fil, sætter en ophavsretslinje øverst, retter versionsnummer og
# filstørrelse på forsiden og kører "quarto render". Det committer og pusher ikke: siden bliver først
# offentlig, når docs/ er pushet til GitHub. Hver udgave fylder ca. 16 MB i git-historikken, så læg kun
# færdige udgaver op.
param([string]$Version)

$ErrorActionPreference = 'Stop'
$site = $PSScriptRoot
$game = (Resolve-Path -LiteralPath (Join-Path $site '..\..\Steampunk\Digital')).Path # OneDrive\Steampunk\Digital, to mapper over sitet
$dest = Join-Path $site 'games\steampunk-odyssey'
$utf8 = New-Object System.Text.UTF8Encoding($false)

if (-not $Version) {
  $Version = Get-ChildItem -LiteralPath $game -Filter 'Steampunk Odyssey v*.html' |
    ForEach-Object { if ($_.BaseName -match 'v(\d+)\.(\d+)$') { [pscustomobject]@{ V = "$($Matches[1]).$($Matches[2])"; Key = [int]$Matches[1] * 1000 + [int]$Matches[2] } } } |
    Sort-Object Key | Select-Object -Last 1 -ExpandProperty V
}
$src = Join-Path $game "Steampunk Odyssey v$Version.html"
if (-not (Test-Path -LiteralPath $src)) { throw "Findes ikke: $src" }

# 1. Spillet med en ophavsretslinje lige efter doctype
$html = [IO.File]::ReadAllText($src, $utf8)
$notice = "<!DOCTYPE html>`n<!-- Steampunk Odyssey v$Version. Copyright (c) 2026 Michael Asger Andersen. All rights reserved. See LICENSE.txt. -->"
if ($html -notmatch '^<!DOCTYPE html>') { throw 'Filen begynder ikke med <!DOCTYPE html>' }
$html = $notice + $html.Substring('<!DOCTYPE html>'.Length)
[IO.File]::WriteAllText((Join-Path $dest 'play.html'), $html, $utf8)

# 2. Versionsnummer og størrelse på forsiden
$mb = [math]::Round((Get-Item -LiteralPath (Join-Path $dest 'play.html')).Length / 1MB)
$index = Join-Path $dest 'index.html'
$page = [IO.File]::ReadAllText($index, $utf8)
$page = [regex]::Replace($page, '(<span id="version">)[^<]*(</span>)', "`${1}$Version`${2}")
$page = [regex]::Replace($page, '(<span id="size">)[^<]*(</span>)', "`${1}$mb`${2}")
[IO.File]::WriteAllText($index, $page, $utf8)

# 3. Byg sitet (games/** kopieres til docs/ som ressource, se _quarto.yml)
Push-Location $site
try { quarto render; if ($LASTEXITCODE -ne 0) { throw 'quarto render fejlede' } } finally { Pop-Location }
"Lagt op lokalt: v$Version ($mb MB). Intet er committet eller pushet."
