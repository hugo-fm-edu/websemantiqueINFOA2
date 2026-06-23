<?php
//recuperation des params
$caractere = $_GET['caractere'] ?? '';
$hexDe = $_GET['hex_de'] ?? '';
$hexA = $_GET['hex_a'] ?? '';
$decDe = $_GET['dec_de'] ?? '';
$decA = $_GET['dec_a'] ?? '';


//determine le nb d'octet qu'un char UTF-8 doit occuper a partir de son premier octet
function longueurUtf8Attendue($premierOctet) {
    if (($premierOctet & 0x80) === 0x00) return 1; //0xxxxxxx
    if (($premierOctet & 0xE0) === 0xC0) return 2; //110xxxxx
    if (($premierOctet & 0xF0) === 0xE0) return 3; //1110xxxx
    if (($premierOctet & 0xF8) === 0xF0) return 4; //11110xxx
    return false; //faux si le premier octet pas valide
}

$erreurCaractere = '';
if ($caractere !== '') {
    $longueurAttendue = longueurUtf8Attendue(ord($caractere[0]));
    if ($longueurAttendue === false) {
        $erreurCaractere = "Le champ « caractère » contient un octet UTF-8 invalide.";
    } elseif (strlen($caractere) !== $longueurAttendue) { //il faut qu'un seul char soit taper
        $erreurCaractere = "Veuillez ne saisir qu'un seul caractère Unicode dans ce champ.";
        $caractere = ''; //si c'est le cas, on annule
    }
}

//UTF-8 -> UCS-4
// décode le 1er char UTF-8 d'une chaine d'octets et retourne son code unicode UCS-4
function utf8VersUcs4($octets) {
    $premier = ord($octets[0]);

    //cas 1: un seul octet: 0xxxxxxx => code point sur 7 bits
    if (($premier & 0x80) === 0x00) {
        return $premier & 0x7F;
    }

    //cas 2: 2 octets: 110xxxxx => 5  10xxxxxx => 6
    if (($premier & 0xE0) === 0xC0) {
        $o2 = ord($octets[1]);
        $bits1 = $premier & 0x1F; //110xxxxx
        $bits2 = $o2 & 0x3F; //10xxxxxx
        return ($bits1 << 6) | $bits2;
    }

    //cas 3: 3 octets : 1110xxxx => 4 10xxxxxx => 6 10xxxxxx => 6
    if (($premier & 0xF0) === 0xE0) {
        $o2 = ord($octets[1]);
        $o3 = ord($octets[2]);
        $bits1 = $premier & 0x0F; //1110xxxx
        $bits2 = $o2 & 0x3F; //10xxxxxx
        $bits3 = $o3 & 0x3F; //10xxxxxx
        return ($bits1 << 12) | ($bits2 << 6) | $bits3;
    }

    //cas 4:  4 octets : 11110xxx => 3 10xxxxxx =>6 10xxxxxx =>6 10xxxxxx=>6
    if (($premier & 0xF8) === 0xF0) {
        $o2 = ord($octets[1]);
        $o3 = ord($octets[2]);
        $o4 = ord($octets[3]);
        $bits1 = $premier & 0x07; //11110xxx
        $bits2 = $o2 & 0x3F; //10xxxxxx
        $bits3 = $o3 & 0x3F; //10xxxxxx
        $bits4 = $o4 & 0x3F; //10xxxxxx
        return ($bits1 << 18) | ($bits2 << 12) | ($bits3 << 6) | $bits4;
    }

    //si invalide
    return false;
}

$codePoint = null;
if ($caractere !== '') {
    $codePoint = utf8VersUcs4($caractere);
}


// UCS-4 => tableau de 4 octets (Big endian)
function ucs4VersOctets($codePoint) {
    $o1 = ($codePoint >> 24) & 0xFF; //on decale vers la droite de 24 bits et on masque avec 0xFF
    $o2 = ($codePoint >> 16) & 0xFF; //de 16
    $o3 = ($codePoint >> 8) & 0xFF;  // de 8
    $o4 = $codePoint & 0xFF;	     // de 0
    return array($o1, $o2, $o3, $o4); //retourne les 4 octets en big endian 
}

//UCS-4 => UTF-16 BE
function ucs4VersUtf16be($codePoint) {

    //cas 1: que deux octets (une seule unite de 16 bits)
    if ($codePoint <= 0xFFFF) {
        $haut = ($codePoint >> 8) & 0xFF;
        $bas = $codePoint & 0xFF;
        return array($haut, $bas);
    }

    //cas 2: pour le reste exemple emojis
    $reduit = $codePoint - 0x10000; //sur 20 bits
    $high = 0xD800 + (($reduit >> 10) & 0x3FF);
    $low = 0xDC00 + ($reduit & 0x3FF);

    return array(
        ($high >> 8) & 0xFF,
        $high & 0xFF,
        ($low >> 8) & 0xFF,
        $low & 0xFF,
    );
}

$octetsUcs4 = null;
$octetsUtf16 = null;
if ($codePoint !== null) {
    $octetsUcs4 = ucs4VersOctets($codePoint);
    $octetsUtf16 = ucs4VersUtf16be($codePoint);
}


//formattage en hexadecimal 
function octetsVersHexa($octets) {
    $parts = array();
    foreach ($octets as $o) {
        $parts[] = sprintf("%02X", $o);
    }
    return implode(' ', $parts);
}


// UCS-4 => UTF-8
function ucs4VersUtf8($codePoint) {
    
    //cas 1: un octet => 0xxxxxxx
    if ($codePoint <= 0x7F) {
        return array($codePoint & 0x7F);
    }

    //cas 2 : 2 octets => 110xxxxx 10xxxxxx
    if ($codePoint <= 0x7FF) {
        $o1 = 0xC0 | (($codePoint >> 6) & 0x1F);
        $o2 = 0x80 | ($codePoint & 0x3F);
        return array($o1, $o2);
    }

    //cas 3: 3 octets => 1110xxxx 10xxxxxx 10xxxxxx
    if ($codePoint <= 0xFFFF) {
        $o1 = 0xE0 | (($codePoint >> 12) & 0x0F);
        $o2 = 0x80 | (($codePoint >> 6) & 0x3F);
        $o3 = 0x80 | ($codePoint & 0x3F);
        return array($o1, $o2, $o3);
    }

    //cas 4: 4 octets => 11110xxx 10xxxxxx 10xxxxxx 10xxxxxx
    $o1 = 0xF0 | (($codePoint >> 18) & 0x07);
    $o2 = 0x80 | (($codePoint >> 12) & 0x3F);
    $o3 = 0x80 | (($codePoint >> 6) & 0x3F);
    $o4 = 0x80 | ($codePoint & 0x3F);
    return array($o1, $o2, $o3, $o4);
}

$octetsUtf8 = null;
if ($codePoint !== null) {
    $octetsUtf8 = ucs4VersUtf8($codePoint);
}


//pour concatener les octets
function octetsVersChaine($octets) {
    $chaine = '';
    foreach ($octets as $o) {
        $chaine .= chr($o);
    }
    return $chaine;
}


//pour afficher un octet en binaire
function octetVersBinaire($octet) {
    $bits = '';
    for ($i = 7; $i >= 0; $i--) {
        $bits .= (($octet >> $i) & 1) ? '1' : '0';
    }
    return $bits;
}

//pour colorer la sortie pour distinguer les groupes de bits
$couleursTranches = array('#1a73e8', '#188038', '#e8710a', '#9334e6');
//les bits marqueurs en noir, et ceux de donnees selon la position de l'octet 
function binaireColore($octets, $nbBitsMarqueur, $couleursTranches) {
    $sorties = array();
    foreach ($octets as $i => $octet) {
        $bits = octetVersBinaire($octet);
        $nb = $nbBitsMarqueur[$i];
        $marqueur = substr($bits, 0, $nb);
        $donnees = substr($bits, $nb);
        $couleur = $couleursTranches[$i % count($couleursTranches)];
        $sorties[] = '<span style="color:#000;">' . $marqueur . '</span>'
            . '<span style="color:' . $couleur . ';">' . $donnees . '</span>';
    }
    return implode(' ', $sorties);
}

//Coloration pour UTF-8
function marqueursUtf8($octets) {
    $n = count($octets);
    $marqueurPremierOctet = array(1 => 1, 2 => 3, 3 => 4, 4 => 5); // 0x / 110x / 1110x / 11110x
    $res = array();
    foreach ($octets as $i => $o) {
        $res[] = ($i === 0) ? $marqueurPremierOctet[$n] : 2;
    }
    return $res;
}

//Coloration pour UCS-4 (pas de structure de bits marqueurs tout est donnée)
function marqueursUcs4($octets) {
    return array_fill(0, count($octets), 0);
}

//Coloration pour UTF-16 BE
function marqueursUtf16($octets) {
    if (count($octets) === 2) {
        return array(0, 0);
    }
    //4 octets => 110110xx xxxxxxxx 110111xx xxxxxxxx
    return array(6, 0, 6, 0);
}



//ici on calcule la liste des résultats (code point + encodages) pour une plage [debut, fin].
function calculerResultatsPlage($debut, $fin) {
    //pour s'assurer que debut <= fin
    if ($debut > $fin) {
        $tmp = $debut;
        $debut = $fin;
        $fin = $tmp;
    }

    $resultats = array();
    for ($cp = $debut; $cp <= $fin; $cp++) {
        $resultats[] = array(
            'codePoint' => $cp,
            'ucs4' => ucs4VersOctets($cp),
            'utf16' => ucs4VersUtf16be($cp),
            'utf8' => ucs4VersUtf8($cp),
        );
    }
    return $resultats;
}


//pour afficher un tableau des resultats pour une plage donnee
function afficherTableauPlage($resultats) {
    ?>
    <table border="1" cellpadding="4">
        <tr>
            <th>Caractère</th>
            <th>Code point (dec)</th>
            <th>Code point (hex)</th>
            <th>UCS-4</th>
            <th>UTF-16 BE</th>
            <th>UTF-8</th>
        </tr>
        <?php foreach ($resultats as $res) { ?>
        <tr>
            <td><?= htmlspecialchars(octetsVersChaine($res['utf8'])) ?></td>
            <td><?= $res['codePoint'] ?></td>
            <td><?= sprintf('%X', $res['codePoint']) ?></td>
            <td><?= octetsVersHexa($res['ucs4']) ?></td>
            <td><?= octetsVersHexa($res['utf16']) ?></td>
            <td><?= octetsVersHexa($res['utf8']) ?></td>
        </tr>
        <?php } ?>
    </table>
    <?php
}


//on calcule la plage hexadecimal
$erreurPlageHex = '';
$plageHexResultats = array();
$hexRempli = ($hexDe !== '' || $hexA !== '');
if ($hexRempli) { //si les deux sont vides
    if ($hexDe === '' || $hexA === '') { //si un des deux est vide
        $erreurPlageHex = "Veuillez remplir les deux champs de la plage hexadécimale (de / à).";
    } elseif (!ctype_xdigit($hexDe) || !ctype_xdigit($hexA)) { //si les chars sont bien hexadecimaux
        $erreurPlageHex = "La plage hexadécimale ne doit contenir que des chiffres hexadécimaux (0-9, A-F).";
    } else {
        $plageHexResultats = calculerResultatsPlage(hexdec($hexDe), hexdec($hexA));
    }
}

//on calcule la plage decimale
$erreurPlageDec = '';
$plageDecResultats = array();
$decRempli = ($decDe !== '' || $decA !== '');
if ($decRempli) { //si les deux sont vides
    if ($decDe === '' || $decA === '') { //si un des deux est vide
        $erreurPlageDec = "Veuillez remplir les deux champs de la plage décimale (de / à).";
    } elseif (!ctype_digit($decDe) || !ctype_digit($decA)) { ////si les chars sont bien decimaux
        $erreurPlageDec = "La plage décimale ne doit contenir que des chiffres (0-9).";
    } else {
        $plageDecResultats = calculerResultatsPlage((int)$decDe, (int)$decA);
    }
}
?>
<!-- Page Web -->
<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="UTF-8">
    <title>Caractères Unicode</title>
</head>
<body>

    <h1>Caractères Unicode</h1>

    <form method="get" action="">
        <p>
            Caractère :
            <input type="text" name="caractere" value="<?= htmlspecialchars($caractere) ?>">
        </p>
        <p>
            Plage de caractères : de
            <input type="text" name="hex_de" size="4" value="<?= htmlspecialchars($hexDe) ?>">
            à
            <input type="text" name="hex_a" size="4" value="<?= htmlspecialchars($hexA) ?>">
            (hexadécimal)
        </p>
        <p>
            Plage de caractères : de
            <input type="text" name="dec_de" size="4" value="<?= htmlspecialchars($decDe) ?>">
            à
            <input type="text" name="dec_a" size="4" value="<?= htmlspecialchars($decA) ?>">
            (décimal)
        </p>
        <p>
            <button type="submit">Envoi</button>
        </p>
    </form>

    <hr>

    <?php if ($erreurCaractere !== '') { ?>
        <p style="color: red;"><?= htmlspecialchars($erreurCaractere) ?></p>
    <?php } elseif ($caractere !== '') { ?>
        <p style="font-family: monospace;">
            UCS-4 &nbsp;: <?= binaireColore($octetsUcs4, marqueursUcs4($octetsUcs4), $couleursTranches) ?><br>
            &rarr; UTF-8 &nbsp;: <?= binaireColore($octetsUtf8, marqueursUtf8($octetsUtf8), $couleursTranches) ?><br>
            UCS-4 &nbsp;: <?= binaireColore($octetsUcs4, marqueursUcs4($octetsUcs4), $couleursTranches) ?><br>
            &rarr; UTF-16 : <?= binaireColore($octetsUtf16, marqueursUtf16($octetsUtf16), $couleursTranches) ?>
        </p>
        <p>
            UCS-4 : <?= octetsVersHexa($octetsUcs4) ?>
            &mdash; UTF-8 : <?= octetsVersHexa($octetsUtf8) ?>
            &mdash; UTF-16 : <?= octetsVersHexa($octetsUtf16) ?>
            &mdash; Caractère : <?= htmlspecialchars($caractere) ?>
        </p>
    <?php } ?>

    <?php if ($erreurPlageHex !== '') { ?>
        <p style="color: red;"><?= htmlspecialchars($erreurPlageHex) ?></p>
    <?php } elseif (!empty($plageHexResultats)) { ?>
        <h2>Plage hexadécimale</h2>
        <?php afficherTableauPlage($plageHexResultats); ?>
    <?php } ?>

    <?php if ($erreurPlageDec !== '') { ?>
        <p style="color: red;"><?= htmlspecialchars($erreurPlageDec) ?></p>
    <?php } elseif (!empty($plageDecResultats)) { ?>
        <h2>Plage décimale</h2>
        <?php afficherTableauPlage($plageDecResultats); ?>
    <?php } ?>
</body>
</html>
