# Mise en ligne du site Alliance Viti Services sur l'hebergement OVH
# Envoie index.html, contact.php et le dossier images dans le dossier www.

$ErrorActionPreference = 'Stop'
$hote   = 'ftp.cluster129.hosting.ovh.net'
$racine = $PSScriptRoot

function Pause-Fin { Write-Host ''; Read-Host 'Appuyez sur Entree pour fermer' | Out-Null }

Write-Host ''
Write-Host '=== Mise en ligne de alliancevitiservices.fr ===' -ForegroundColor Yellow
Write-Host ''

if (-not (Test-Path (Join-Path $racine 'index.html'))) {
    Write-Host "index.html introuvable a cote de ce fichier. Lancez-le depuis le dossier extrait du .zip." -ForegroundColor Red
    Pause-Fin; exit 1
}

$login = Read-Host 'Login FTP (laisser vide pour : alliajg)'
if ([string]::IsNullOrWhiteSpace($login)) { $login = 'alliajg' }
$mdp   = Read-Host 'Mot de passe FTP (rien ne s affiche quand vous tapez, c est normal)' -AsSecureString
$cred  = New-Object System.Net.NetworkCredential($login, $mdp)
$script:ssl = $true

function Nouvelle-Requete([string]$chemin, [string]$methode) {
    $r = [System.Net.FtpWebRequest]::Create("ftp://$hote/$chemin")
    $r.Method      = $methode
    $r.Credentials = $cred
    $r.EnableSsl   = $script:ssl
    $r.UseBinary   = $true
    $r.UsePassive  = $true
    $r.KeepAlive   = $false
    return $r
}

function Tester-Connexion {
    $r = Nouvelle-Requete 'www/' ([System.Net.WebRequestMethods+Ftp]::ListDirectory)
    $rep = $r.GetResponse(); $rep.Close()
}

Write-Host ''
Write-Host 'Connexion a OVH...'
try { Tester-Connexion }
catch {
    $script:ssl = $false
    try { Tester-Connexion }
    catch {
        Write-Host ''
        Write-Host 'Connexion refusee. Verifiez le login et le mot de passe FTP (onglet FTP - SSH chez OVH).' -ForegroundColor Red
        Write-Host ("Detail : " + $_.Exception.Message)
        Pause-Fin; exit 1
    }
}
Write-Host 'Connecte.' -ForegroundColor Green

function Creer-Dossier([string]$chemin) {
    try { $r = Nouvelle-Requete $chemin ([System.Net.WebRequestMethods+Ftp]::MakeDirectory); $r.GetResponse().Close() } catch { }
}

function Envoyer([string]$local, [string]$distant) {
    $octets = [System.IO.File]::ReadAllBytes($local)
    $r = Nouvelle-Requete $distant ([System.Net.WebRequestMethods+Ftp]::UploadFile)
    $r.ContentLength = $octets.Length
    $flux = $r.GetRequestStream(); $flux.Write($octets, 0, $octets.Length); $flux.Close()
    $r.GetResponse().Close()
    Write-Host ("  envoye : " + $distant)
}

try {
    Envoyer (Join-Path $racine 'index.html')  'www/index.html'
    Envoyer (Join-Path $racine 'contact.php') 'www/contact.php'
    Creer-Dossier 'www/images'
    Get-ChildItem (Join-Path $racine 'images') -File | ForEach-Object {
        Envoyer $_.FullName ('www/images/' + $_.Name)
    }
}
catch {
    Write-Host ''
    Write-Host 'Erreur pendant l envoi :' -ForegroundColor Red
    Write-Host $_.Exception.Message
    Pause-Fin; exit 1
}

Write-Host ''
Write-Host 'Termine ! Le site est en ligne : http://alliancevitiservices.fr' -ForegroundColor Green
Write-Host '(si la page OVH s affiche encore, attendez quelques minutes et rafraichissez)'
Start-Process 'http://alliancevitiservices.fr'
Pause-Fin
