<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:media="http://search.yahoo.com/mrss/">
    
    <!--
    Il faut indiquer que la sortie est du HTML.
    Le doctype-system="about:legacy-compat" génère un <!DOCTYPE html>
    -->
    <xsl:output method="html" doctype-system="about:legacy-compat"/>

    <!--
    C'est la template racine qui se déclenche dès que l'on rencontre la racine "/" du document XML.
    Tout le HTML de la page est généré après celle-ci.
    -->
    <xsl:template match="/">
        <html>
            <head>
                <title>Flux RSS</title>
                <style>
                    #conteneur {
                        display: flex;
                        flex-wrap: wrap;
                    }

                    .carte {
                        width: 50%;
                        box-sizing: border-box;
                        border: 1px solid black;
                        padding: 10px;
                    }

                    .titre {
                        font-weight: bold;
                        text-align: center;
                        background-color: lightgrey;
                        padding: 5px;
                    }

                    .image {
                        text-align: center;
                    }

                    .description {
                        text-align: left;
                        font-size: 0.9em;
                        padding: 5px;
                    }

                    .date {
                        text-align: center;
                        font-size: 0.8em;
                        color: grey;
                        padding: 5px;
                    }
                </style>
            </head>
            <body>
                <div id="conteneur">

                    <!-- 
                    xsl:for-each : boucle sur chaque élément indiqué.
                    Le chemin XPath absolu /rss/channel/item cible précisément les articles du flux.
                    À l'intérieur, le nœud courant (.) est un <item> ce qui permet de sélectionner ces éléments fils directement.
                    -->
                    <xsl:for-each select="/rss/channel/item">
                        <div class="carte">
                            <div class="titre">

                                <!-- 
                                xsl:value-of : copie le contenu textuel de l'élément indiqué.
                                Ici, on récupère le titre.
                                -->
                                <xsl:value-of select="title"/>
                            </div>

                            <!-- 
                            Image cliquable : on crée un <a> et un <img>.
                            On ne peut pas écrire href="..." directement en XSLT car la valeur est dynamique.
                            On utilise xsl:attribute pour créer l'attribut et xsl:value-of pour récupérer sa valeur.
                            href : récupéré depuis l'élément <link> de l'item
                            src  : récupéré depuis l'attribut @url de <media:content>
                            -->
                            <div class="image">
                                <a>
                                    <xsl:attribute name="href">
                                        <xsl:value-of select="link"/>
                                    </xsl:attribute>
                                    <img>
                                        <xsl:attribute name="src">
                                            <xsl:value-of select="media:content/@url"/>
                                        </xsl:attribute>
                                    </img>
                                </a>
                            </div>

                            <!-- 
                            Description : contenu textuel de <description>, affiché sous l'image en petit paragraphe.
                            -->
                            <div class="description">
                                <xsl:value-of select="description"/>
                            </div>

                            <!-- 
                              Date de publication : contenu textuel de <pubDate>, affiché centré en bas de la carte.
                            -->
                            <div class="date">
                                <xsl:value-of select="pubDate"/>
                            </div>
                        </div>
                    </xsl:for-each>
                </div>
            </body>
        </html>
    </xsl:template>

</xsl:stylesheet>