<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:output method="html"
              encoding="UTF-8"
              indent="yes"
              doctype-system="about:legacy-compat"/>

  <!--  CLES DE RESOLUTION (referentiel)                              -->
  <xsl:key name="depute"    match="deputeEuropeen"             use="@identifiant"/>
  <xsl:key name="membre"    match="membreCommissionConseil"    use="@identifiant"/>
  <xsl:key name="mouvement" match="mouvementPolitiqueNational" use="@identifiant"/>
  <xsl:key name="pays"      match="pays"                       use="@code"/>

  <!-- ============================================================== -->
  <!--  PAGE                                                          -->
  <!-- ============================================================== -->
  <xsl:template match="/compteRendu">
    <html lang="fr">
      <head>
        <meta charset="UTF-8"/>
        <title>Compte rendu in extenso des débats — Parlement européen</title>
        <style>
          body{font-family:Arial,Helvetica,sans-serif;color:#1a1a1a;
               max-width:900px;margin:0 auto;padding:24px;line-height:1.5;
               background:#ffffff;}
          .bandeau{border-bottom:3px solid #003399;padding-bottom:12px;
                   margin-bottom:24px;}
          .bandeau h1{color:#003399;font-size:20px;margin:0 0 4px 0;}
          .bandeau .meta{color:#555;font-size:13px;}
          .seance{margin-bottom:8px;}
          .seance h2{font-size:16px;color:#003399;border-left:5px solid #ffcc00;
                     padding-left:10px;margin-top:28px;}
          .point{margin-top:18px;}
          .point > h3{font-size:18px;color:#111;margin-bottom:4px;}
          .point .heure{color:#777;font-size:12px;margin-bottom:14px;}
          .intervention{display:flex;gap:14px;padding:14px 0;
                        border-top:1px solid #e6e6e6;}
          .photo{flex:0 0 64px;height:64px;background:#eef1f7;border:1px solid #d3d9e6;
                 border-radius:4px;color:#9aa6bf;font-size:10px;text-align:center;
                 line-height:64px;}
          .corps{flex:1;}
          .orateur{font-weight:bold;color:#003399;}
          .groupe{color:#444;font-weight:normal;}
          .fonction{color:#444;font-style:italic;}
          .badge{display:inline-block;background:#003399;color:#fff;font-size:10px;
                 padding:1px 6px;border-radius:3px;margin-left:8px;vertical-align:middle;
                 text-transform:uppercase;}
          .typeIntervention{color:#a33;font-style:italic;font-size:13px;}
          .heureIntervention{color:#888;font-size:11px;margin-left:6px;}
          .corps p{margin:6px 0;text-align:justify;}
          .declarations h3{font-size:16px;color:#003399;margin-top:32px;
                           border-top:2px solid #003399;padding-top:14px;}
          .declarations .intervention .photo{background:#f4f0e6;border-color:#e2d9bf;
                                             color:#b3a06a;}
        </style>
      </head>
      <body>

        <div class="bandeau">
          <h1>Compte rendu in extenso des débats</h1>
          <div class="meta">
            Parlement européen —
            <xsl:value-of select="@legislature"/><sup>e</sup> législature
            (mandature <xsl:value-of select="@mandature"/>)
          </div>
        </div>

        <xsl:apply-templates select="seance"/>

      </body>
    </html>
  </xsl:template>

  <!--  SEANCE                                                        -->
  <xsl:template match="seance">
    <div class="seance">
      <h2>
        <xsl:call-template name="dateFr">
          <xsl:with-param name="d" select="@date"/>
        </xsl:call-template>
        <xsl:if test="@lieu">
          <xsl:text> — </xsl:text>
          <xsl:value-of select="@lieu"/>
        </xsl:if>
      </h2>
    </div>
    <xsl:apply-templates select="pointOrdreDuJour"/>
  </xsl:template>

  <!--  POINT DE L'ORDRE DU JOUR                                      -->
  <xsl:template match="pointOrdreDuJour">
    <div class="point">
      <h3>
        <xsl:value-of select="@numero"/>
        <xsl:text>. </xsl:text>
        <xsl:value-of select="intitule"/>
        <xsl:text> (débat)</xsl:text>
      </h3>
      <xsl:if test="@heureDebut">
        <div class="heure">Début : <xsl:value-of select="@heureDebut"/></div>
      </xsl:if>

      <xsl:apply-templates select="intervention"/>

      <xsl:if test="declarationEcrite">
        <div class="declarations">
          <h3>Déclarations écrites (article 171)</h3>
          <xsl:apply-templates select="declarationEcrite"/>
        </div>
      </xsl:if>
    </div>
  </xsl:template>

  <!--  INTERVENTION  /  DECLARATION ECRITE                           -->
  <xsl:template match="intervention | declarationEcrite">
    <div class="intervention">
      <div class="photo">MPphoto</div>
      <div class="corps">
        <p>
          <!-- Orateur résolu depuis le référentiel -->
          <xsl:call-template name="afficheInterlocuteur">
            <xsl:with-param name="id" select="@interlocuteur"/>
          </xsl:call-template>

          <!-- Type particulier (carte bleue, présidence) -->
          <xsl:choose>
            <xsl:when test="@type='questionCarteBleue'">
              <span class="typeIntervention"> — question « carte bleue »</span>
            </xsl:when>
            <xsl:when test="@type='reponseCarteBleue'">
              <span class="typeIntervention"> — réponse « carte bleue »</span>
            </xsl:when>
          </xsl:choose>

          <!-- Badge langue source -->
          <span class="badge" title="Langue source">
            <xsl:value-of select="@langue"/>
          </span>

          <!-- Heure éventuelle -->
          <xsl:if test="@heureDebut">
            <span class="heureIntervention">(<xsl:value-of select="@heureDebut"/>)</span>
          </xsl:if>
        </p>

        <!-- Paragraphes de la transcription -->
        <xsl:for-each select="paragraphe">
          <p><xsl:value-of select="."/></p>
        </xsl:for-each>
      </div>
    </div>
  </xsl:template>

  <!--  TEMPLATE NOMME : resolution d'un interlocuteur                -->
  <xsl:template name="afficheInterlocuteur">
    <xsl:param name="id"/>
    <xsl:variable name="dep" select="key('depute', $id)"/>
    <xsl:variable name="mem" select="key('membre', $id)"/>

    <xsl:choose>
      <!-- Cas 1 : depute europeen -->
      <xsl:when test="$dep">
        <xsl:variable name="mvt" select="key('mouvement', $dep/@mouvement)"/>
        <span class="orateur">
          <xsl:value-of select="$dep/prenom"/>
          <xsl:text> </xsl:text>
          <xsl:value-of select="$dep/nom"/>
        </span>
        <span class="groupe">
          <xsl:text> (</xsl:text>
          <xsl:value-of select="$mvt/@groupe"/>
          <xsl:text>, </xsl:text>
          <xsl:value-of select="$mvt/nom"/>
          <xsl:text> — </xsl:text>
          <xsl:value-of select="key('pays', $dep/@pays)/nom[@langue='fr']"/>
          <xsl:text>)</xsl:text>
        </span>
      </xsl:when>

      <!-- Cas 2 : membre de la Commission / du Conseil -->
      <xsl:when test="$mem">
        <span class="orateur">
          <xsl:value-of select="$mem/prenom"/>
          <xsl:text> </xsl:text>
          <xsl:value-of select="$mem/nom"/>
        </span>
        <span class="fonction">
          <xsl:text>, </xsl:text>
          <xsl:value-of select="$mem/fonction"/>
        </span>
      </xsl:when>

      <!-- Cas 3 : identifiant non resolu (ne devrait pas arriver si valide) -->
      <xsl:otherwise>
        <span class="orateur">[<xsl:value-of select="$id"/>]</span>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!--  TEMPLATE NOMME : date AAAA-MM-JJ -> jour mois annee (fr)      -->
  <xsl:template name="dateFr">
    <xsl:param name="d"/>
    <xsl:variable name="annee" select="substring($d,1,4)"/>
    <xsl:variable name="mois"  select="substring($d,6,2)"/>
    <xsl:variable name="jour"  select="substring($d,9,2)"/>
    <xsl:value-of select="number($jour)"/>
    <xsl:text> </xsl:text>
    <xsl:choose>
      <xsl:when test="$mois='01'">janvier</xsl:when>
      <xsl:when test="$mois='02'">février</xsl:when>
      <xsl:when test="$mois='03'">mars</xsl:when>
      <xsl:when test="$mois='04'">avril</xsl:when>
      <xsl:when test="$mois='05'">mai</xsl:when>
      <xsl:when test="$mois='06'">juin</xsl:when>
      <xsl:when test="$mois='07'">juillet</xsl:when>
      <xsl:when test="$mois='08'">août</xsl:when>
      <xsl:when test="$mois='09'">septembre</xsl:when>
      <xsl:when test="$mois='10'">octobre</xsl:when>
      <xsl:when test="$mois='11'">novembre</xsl:when>
      <xsl:when test="$mois='12'">décembre</xsl:when>
    </xsl:choose>
    <xsl:text> </xsl:text>
    <xsl:value-of select="$annee"/>
  </xsl:template>

</xsl:stylesheet>