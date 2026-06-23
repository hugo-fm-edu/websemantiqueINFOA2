<?xml version="1.0" encoding="UTF-8"?>

<!-- Transformation XML vers HTML -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:output method="html" encoding="UTF-8" indent="yes"/>

  <!-- Template principal -->
  <xsl:template match="/">
    <html>
      <head>
        <title>Liste de 6 enseignants</title>

        <!-- Style de la page -->
        <style type="text/css">
          body {
            background-color: #ffff99;
            font-family: serif;
          }

          .cadre {
            border: 4px solid black;
            width: 780px;
            margin: 50px;
            padding: 50px;
          }

          table {
            border-collapse: separate;
            border-spacing: 0;
            font-family: sans-serif;
            font-size: 22px;
          }

          th {
            font-family: serif;
            font-size: 36px;
            text-align: left;
            padding: 10px;
          }

          td {
            background-color: #27a7c4;
            border: 2px solid #ffff99;
            padding: 10px;
          }

          tr.femme td {
            background-color: #ee99dd;
          }

          .italique {
            font-style: italic;
          }
        </style>
      </head>

      <body>
        <div class="cadre">
          <table>
            <!-- En-tête du tableau -->
            <tr>
              <th>Prénom</th>
              <th>Nom</th>
              <th>Description</th>
              <th></th>
              <th></th>
            </tr>

            <!-- Parcours des enseignants -->
            <xsl:for-each select="enseignants/enseignant[not(equipe='A3')]">
              <tr>
                <!-- Ligne femme -->
                <xsl:if test="@sexe='f'">
                  <xsl:attribute name="class">femme</xsl:attribute>
                </xsl:if>

                <!-- Données affichées -->
                <td><xsl:value-of select="prenom"/></td>
                <td><xsl:value-of select="nom"/></td>
                <td><xsl:copy-of select="note/node()"/></td>
                <td><xsl:value-of select="labo"/></td>

                <!-- Équipe -->
                <td>
                  <xsl:choose>
                    <xsl:when test="equipe">
                      <xsl:value-of select="equipe"/>
                    </xsl:when>
                    <xsl:otherwise>
                      <span class="italique">(pas d'équipe)</span>
                    </xsl:otherwise>
                  </xsl:choose>
                </td>
              </tr>
            </xsl:for-each>

          </table>
        </div>
      </body>
    </html>
  </xsl:template>

</xsl:stylesheet>