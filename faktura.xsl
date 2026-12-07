<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
  <xsl:output method="html" encoding="UTF-8"/>

  <!-- polski zapis kwot: 1 234,50 -->
  <xsl:decimal-format name="pl" decimal-separator="," grouping-separator=" "/>

  <!-- grupowanie: ta sama nazwa i ta sama cena = jeden wiersz -->
  <xsl:key name="produkty" match="pozycja" use="concat(nazwa, '|', cena)"/>

  <xsl:template match="/faktura">
    <html>
      <head>
        <title>Faktura <xsl:value-of select="@numer"/></title>
        <link rel="stylesheet" href="{@styl}"/>
      </head>
      <body>
        <div class="faktura">
          <div class="naglowek">
            <h1>Faktura <xsl:value-of select="@numer"/></h1>
            <p>Data wystawienia: <xsl:value-of select="@data"/></p>
          </div>

          <div class="sprzedawca">
            <h2>Sprzedawca</h2>
            <xsl:apply-templates select="sprzedawca"/>
          </div>

          <div class="nabywca">
            <h2>Nabywca</h2>
            <xsl:apply-templates select="nabywca"/>
          </div>

          <table class="pozycje">
            <tr>
              <th>Lp.</th>
              <th>Nazwa</th>
              <th>Ilość</th>
              <th>Cena netto</th>
              <th>Wartość netto</th>
            </tr>
            <!-- bierzemy tylko pierwsze wystąpienie każdego produktu -->
            <xsl:for-each select="pozycje/pozycja[generate-id() = generate-id(key('produkty', concat(nazwa, '|', cena))[1])]">
              <xsl:variable name="ilosc" select="sum(key('produkty', concat(nazwa, '|', cena))/ilosc)"/>
              <tr>
                <td><xsl:value-of select="position()"/></td>
                <td><xsl:value-of select="nazwa"/></td>
                <td><xsl:value-of select="$ilosc"/></td>
                <td><xsl:value-of select="format-number(cena, '# ##0,00', 'pl')"/></td>
                <td><xsl:value-of select="format-number($ilosc * cena, '# ##0,00', 'pl')"/></td>
              </tr>
            </xsl:for-each>
          </table>

          <xsl:variable name="netto">
            <xsl:call-template name="suma">
              <xsl:with-param name="lista" select="pozycje/pozycja"/>
            </xsl:call-template>
          </xsl:variable>
          <xsl:variable name="vat" select="round($netto * @vat) div 100"/>

          <div class="podsumowanie">
            <p>Razem netto: <xsl:value-of select="format-number($netto, '# ##0,00', 'pl')"/> zł</p>
            <p>VAT <xsl:value-of select="@vat"/>%: <xsl:value-of select="format-number($vat, '# ##0,00', 'pl')"/> zł</p>
            <p class="brutto">Do zapłaty: <xsl:value-of select="format-number($netto + $vat, '# ##0,00', 'pl')"/> zł</p>
          </div>
        </div>
      </body>
    </html>
  </xsl:template>

  <!-- dane firmy -->
  <xsl:template match="sprzedawca | nabywca">
    <p><xsl:value-of select="nazwa"/></p>
    <p><xsl:value-of select="adres"/></p>
    <p>NIP: <xsl:value-of select="nip"/></p>
  </xsl:template>

  <!-- suma ilość * cena dla wszystkich pozycji (XSL 1.0 wymaga rekurencji) -->
  <xsl:template name="suma">
    <xsl:param name="lista"/>
    <xsl:param name="wynik" select="0"/>
    <xsl:choose>
      <xsl:when test="$lista">
        <xsl:call-template name="suma">
          <xsl:with-param name="lista" select="$lista[position() &gt; 1]"/>
          <xsl:with-param name="wynik" select="$wynik + $lista[1]/ilosc * $lista[1]/cena"/>
        </xsl:call-template>
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="$wynik"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
