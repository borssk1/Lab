<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
  xmlns:exsl="http://exslt.org/common" exclude-result-prefixes="exsl">
  <xsl:output method="html" encoding="UTF-8"/>

  <!-- polski zapis kwot: 1 234,50 -->
  <xsl:decimal-format name="pl" decimal-separator="," grouping-separator=" "/>

  <!-- grupowanie: ta sama nazwa i ta sama cena = jeden wiersz -->
  <xsl:key name="produkty" match="pozycja" use="concat(nazwa, '|', cena, '|', jm, '|', vat)"/>

  <xsl:key name="stawki" match="pozycja" use="vat"/>

  <xsl:template match="/faktura">
    <html>
      <head>
        <title>Faktura <xsl:value-of select="@numer"/></title>
        <link rel="stylesheet" href="styl.css"/>
      </head>
      <body>
        <div class="faktura">
          <!-- nagłówek -->
          <div class="pole s-nazwa"><xsl:value-of select="sprzedawca/nazwa"/></div>
          <div class="pole s-adres"><xsl:value-of select="sprzedawca/adres"/></div>
          <div class="pole s-nip"><xsl:value-of select="sprzedawca/nip"/></div>
          <div class="pole numer"><xsl:value-of select="@numer"/></div>
          <div class="pole miejsce"><xsl:value-of select="@miejscowosc"/></div>
          <div class="pole dzien"><xsl:value-of select="concat(substring(@data, 9, 2), '.', substring(@data, 6, 2))"/></div>
          <div class="pole rok"><xsl:value-of select="substring(@data, 3, 2)"/></div>
          <div class="pole sprzedaz"><xsl:value-of select="@sprzedaz"/></div>
          <div class="pole n-nazwa"><xsl:value-of select="nabywca/nazwa"/></div>
          <div class="pole n-adres"><xsl:value-of select="nabywca/adres"/></div>
          <div class="pole n-nip"><xsl:value-of select="nabywca/nip"/></div>

          <!-- pozycje: te same produkty w jednym wierszu -->
          <xsl:for-each select="pozycje/pozycja[generate-id() = generate-id(key('produkty', concat(nazwa, '|', cena, '|', jm, '|', vat))[1])]">
            <xsl:variable name="ilosc" select="sum(key('produkty', concat(nazwa, '|', cena, '|', jm, '|', vat))/ilosc)"/>
            <xsl:variable name="n" select="round($ilosc * cena * 100) div 100"/>
            <xsl:variable name="v" select="round($n * vat) div 100"/>
            <xsl:if test="position() &lt;= 5">
              <div class="wiersz w{position()}">
                <span class="lp"><xsl:value-of select="position()"/></span>
                <span class="nazwa"><xsl:value-of select="nazwa"/></span>
                <span class="miara"><xsl:value-of select="jm"/></span>
                <span class="ilosc"><xsl:value-of select="$ilosc"/></span>
                <xsl:call-template name="kwota">
                  <xsl:with-param name="ile" select="cena"/>
                  <xsl:with-param name="kolumna" select="'cena'"/>
                </xsl:call-template>
                <xsl:call-template name="kwota">
                  <xsl:with-param name="ile" select="$n"/>
                  <xsl:with-param name="kolumna" select="'netto'"/>
                </xsl:call-template>
                <span class="stawka"><xsl:value-of select="vat"/></span>
                <xsl:call-template name="kwota">
                  <xsl:with-param name="ile" select="$v"/>
                  <xsl:with-param name="kolumna" select="'podatek'"/>
                </xsl:call-template>
                <xsl:call-template name="kwota">
                  <xsl:with-param name="ile" select="$n + $v"/>
                  <xsl:with-param name="kolumna" select="'brutto'"/>
                </xsl:call-template>
              </div>
            </xsl:if>
            <xsl:if test="position() = 6">
              <div class="blad">UWAGA: blankiet mieści tylko 5 pozycji, nie wszystkie są widoczne!</div>
            </xsl:if>
          </xsl:for-each>
          <!-- VAT liczony od sumy netto osobno dla każdej stawki -->
          <xsl:variable name="zestawienie">
            <xsl:for-each select="pozycje/pozycja[generate-id() = generate-id(key('stawki', vat)[1])]">
              <xsl:variable name="n">
                <xsl:call-template name="suma">
                  <xsl:with-param name="lista" select="key('stawki', vat)"/>
                </xsl:call-template>
              </xsl:variable>
              <w stawka="{vat}" netto="{$n}" vat="{round($n * vat) div 100}"/>
            </xsl:for-each>
          </xsl:variable>
          <xsl:variable name="w" select="exsl:node-set($zestawienie)/w"/>

          <!-- zestawienie według stawek: klasa r23, r8, r5, r0 -->
          <xsl:for-each select="$w">
            <div class="wiersz r{@stawka}">
              <xsl:call-template name="kwota">
                <xsl:with-param name="ile" select="@netto"/>
                <xsl:with-param name="kolumna" select="'netto'"/>
              </xsl:call-template>
              <xsl:if test="@stawka != 0">
                <xsl:call-template name="kwota">
                  <xsl:with-param name="ile" select="@vat"/>
                  <xsl:with-param name="kolumna" select="'podatek'"/>
                </xsl:call-template>
              </xsl:if>
              <xsl:call-template name="kwota">
                <xsl:with-param name="ile" select="@netto + @vat"/>
                <xsl:with-param name="kolumna" select="'brutto'"/>
              </xsl:call-template>
            </div>
          </xsl:for-each>

          <xsl:variable name="netto" select="sum($w/@netto)"/>
          <xsl:variable name="podatek" select="sum($w/@vat)"/>
          <div class="wiersz razem">
            <xsl:call-template name="kwota">
              <xsl:with-param name="ile" select="$netto"/>
              <xsl:with-param name="kolumna" select="'netto'"/>
            </xsl:call-template>
            <xsl:call-template name="kwota">
              <xsl:with-param name="ile" select="$podatek"/>
              <xsl:with-param name="kolumna" select="'podatek'"/>
            </xsl:call-template>
            <xsl:call-template name="kwota">
              <xsl:with-param name="ile" select="$netto + $podatek"/>
              <xsl:with-param name="kolumna" select="'brutto'"/>
            </xsl:call-template>
          </div>

          <!-- płatność -->
          <div class="pole sposob"><xsl:value-of select="platnosc/sposob"/></div>
          <div class="pole termin"><xsl:value-of select="platnosc/termin"/></div>
          <div class="pole bank"><xsl:value-of select="platnosc/bank"/></div>
          <div class="pole konto"><xsl:value-of select="platnosc/konto"/></div>
          <xsl:variable name="razem" select="format-number($netto + $podatek, '# ##0,00', 'pl')"/>
          <div class="pole zaplata-zl"><xsl:value-of select="substring-before($razem, ',')"/></div>
          <div class="pole zaplata-gr"><xsl:value-of select="substring-after($razem, ',')"/></div>
        </div>
      </body>
    </html>
  </xsl:template>

  <!-- kwota rozbita na złote i grosze (dwie kratki) -->
  <xsl:template name="kwota">
    <xsl:param name="ile"/>
    <xsl:param name="kolumna"/>
    <xsl:variable name="t" select="format-number($ile, '# ##0,00', 'pl')"/>
    <span class="{$kolumna}-zl"><xsl:value-of select="substring-before($t, ',')"/></span>
    <span class="{$kolumna}-gr"><xsl:value-of select="substring-after($t, ',')"/></span>
  </xsl:template>

  <!-- suma ilość * cena dla wszystkich pozycji (XSL 1.0 wymaga rekurencji) -->
  <xsl:template name="suma">
    <xsl:param name="lista"/>
    <xsl:param name="wynik" select="0"/>
    <xsl:choose>
      <xsl:when test="$lista">
        <xsl:call-template name="suma">
          <xsl:with-param name="lista" select="$lista[position() &gt; 1]"/>
          <xsl:with-param name="wynik" select="$wynik + round($lista[1]/ilosc * $lista[1]/cena * 100) div 100"/>
        </xsl:call-template>
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="$wynik"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
