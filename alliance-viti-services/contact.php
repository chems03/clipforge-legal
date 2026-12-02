<?php
// Formulaire de devis – Alliance Viti Services
// Envoie chaque demande par e-mail. Fonctionne sur l'hébergement web OVH.

$destinataire = 'contact@alliancevitiservices.fr';  // adresse qui reçoit les demandes
$expediteur   = 'contact@alliancevitiservices.fr';  // doit être une adresse du domaine (exigence OVH)

header('Content-Type: application/json; charset=utf-8');

function reponse($ok, $code = 200) {
    http_response_code($code);
    echo json_encode(['ok' => $ok]);
    exit;
}

if ($_SERVER['REQUEST_METHOD'] !== 'POST') reponse(false, 405);

// Anti-spam : champ caché que seuls les robots remplissent
if (!empty($_POST['site_web'])) reponse(true);

function champ($nom) {
    $v = isset($_POST[$nom]) ? $_POST[$nom] : '';
    if (is_array($v)) $v = implode(', ', $v);
    return trim(str_replace(["\r", "\n"], ' ', strip_tags((string)$v)));
}

$nom       = champ('Nom');
$domaine   = champ('Domaine');
$telephone = champ('Téléphone');
$email     = champ('email');
$commune   = champ('Commune');
$surface   = champ('Surface_(ha)') ?: champ('Surface (ha)');
$periode   = champ('Période');
$presta    = champ('Prestations');
$message   = isset($_POST['Message']) ? trim(strip_tags((string)$_POST['Message'])) : '';

if ($nom === '' || $telephone === '' || $message === '' || !filter_var($email, FILTER_VALIDATE_EMAIL)) {
    reponse(false, 400);
}

$corps  = "Nouvelle demande de devis depuis le site\n";
$corps .= "========================================\n\n";
$corps .= "Nom / Prénom  : $nom\n";
$corps .= "Domaine       : $domaine\n";
$corps .= "Téléphone     : $telephone\n";
$corps .= "E-mail        : $email\n";
$corps .= "Commune       : $commune\n";
$corps .= "Surface (ha)  : $surface\n";
$corps .= "Prestations   : $presta\n";
$corps .= "Période       : $periode\n\n";
$corps .= "Message :\n$message\n";

$sujet = '=?UTF-8?B?' . base64_encode("Demande de devis – $nom") . '?=';
$entetes  = "From: Site Alliance Viti Services <$expediteur>\r\n";
$entetes .= "Reply-To: $email\r\n";
$entetes .= "MIME-Version: 1.0\r\n";
$entetes .= "Content-Type: text/plain; charset=UTF-8\r\n";
$entetes .= "Content-Transfer-Encoding: 8bit\r\n";

$envoye = mail($destinataire, $sujet, $corps, $entetes);
reponse($envoye, $envoye ? 200 : 500);
