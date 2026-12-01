# =====================================================================
#  Smoke test de PRODUCTION (pipeline 4 - Deploy)
#  Verifie l'application deployee en passant uniquement par le frontend
#  (Nginx), exactement comme un vrai visiteur.
#
#  Usage : powershell -File scripts/smoke-deploy.ps1 -Version 1.0.0 -Port 8095 -Report artifacts\smoke-deploy.txt
#  Code retour : 0 = PASSED, 1 = FAILED
# =====================================================================
param(
    [Parameter(Mandatory = $true)] [string] $Version,
    [string] $Port = "8095",
    [string] $Report = "artifacts\smoke-deploy.txt"
)

$base   = "http://localhost:$Port"
$failed = 0
$log    = @("Smoke test PRODUCTION - version attendue : $Version - $base", "Date : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')", "")

# 1) Attendre que l'API et la base repondent (max 90 s : les conteneurs viennent d'etre recrees)
$ok = $false
for ($i = 1; $i -le 18; $i++) {
    try {
        $r = Invoke-RestMethod "$base/health" -TimeoutSec 5
        if ($r.status -eq "UP" -and $r.database -eq "UP") { $ok = $true; break }
    } catch {}
    Start-Sleep -Seconds 5
}
if ($ok) { $log += "[PASSED] /health : API UP + base de donnees UP" }
else     { $log += "[FAILED] /health : API ou base de donnees DOWN apres 90 s"; $failed = 1 }

# 2) La version en ligne doit etre celle qu'on vient de deployer
try {
    $r = Invoke-RestMethod "$base/version" -TimeoutSec 10
    if ($r.version -eq $Version) { $log += "[PASSED] /version : $($r.version)" }
    else { $log += "[FAILED] /version : recu '$($r.version)', attendu '$Version'"; $failed = 1 }
} catch { $log += "[FAILED] /version : pas de reponse"; $failed = 1 }

# 3) La page d'accueil React est servie par Nginx
try {
    $p = Invoke-WebRequest "$base/" -UseBasicParsing -TimeoutSec 10
    if ($p.StatusCode -eq 200) { $log += "[PASSED] Page d'accueil (HTTP 200)" }
    else { $log += "[FAILED] Page d'accueil (HTTP $($p.StatusCode))"; $failed = 1 }
} catch { $log += "[FAILED] Page d'accueil : pas de reponse"; $failed = 1 }

# 4) Une vraie route metier qui lit la base, via le proxy Nginx
try {
    Invoke-RestMethod "$base/api/formations" -TimeoutSec 10 | Out-Null
    $log += "[PASSED] /api/formations (API metier + base via Nginx)"
} catch { $log += "[FAILED] /api/formations"; $failed = 1 }

$log += ""
if ($failed -eq 0) { $log += "SMOKE RESULT: PASSED" } else { $log += "SMOKE RESULT: FAILED" }

New-Item -ItemType Directory -Force -Path (Split-Path $Report) | Out-Null
$log | Tee-Object -FilePath $Report
exit $failed
