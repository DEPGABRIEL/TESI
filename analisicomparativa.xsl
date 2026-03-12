<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet
  xmlns:xsl="http://www.w3.org/1999/XSL/Transform"   
  xmlns:tei="http://www.tei-c.org/ns/1.0"
  version="1.0">
  
  <!-- specifies that the output will be HTML. -->
  <xsl:output method="html" encoding="UTF-8" indent="yes"/> 
  
  <!-- Two parameters identify the witnesses -->
  <xsl:param name="ms-id" select="'wit.ms_XIII'"/>
  <xsl:param name="renda-id" select="'wit.renda_1581'"/>

  <!-- group units by @n -->
  <xsl:key name="kUnitByN" match="tei:div[@type='unit']" use="@n"/>

  <!-- for quick lookups -->
  <xsl:key name="kPersonById" match="tei:listPerson/tei:person" use="@xml:id"/>
  <xsl:key name="kPlaceById"  match="tei:listPlace/tei:place"  use="@xml:id"/>

  <!-- Because the stylesheet uses XSLT 1.0 (without conveniences such as string-join), helper templates are introduced to print person names without including roleName information (which would otherwise interfere with clean name display in the “cards”). -->

  <xsl:template match="text()" mode="noRole">
    <xsl:value-of select="."/>
  </xsl:template>

  <!-- Suppress roleName subtree -->
  <xsl:template match="tei:roleName" mode="noRole"/>

  <!-- Also suppress <name type="roleName"> if you used that pattern -->
  <xsl:template match="tei:name[@type='roleName']" mode="noRole"/>

  <!-- Keep other inline elements: recurse -->
  <xsl:template match="*" mode="noRole">
    <xsl:apply-templates select="node()" mode="noRole"/>
  </xsl:template>

  <!--  HELPERS: compact row emission -->
  <xsl:template name="emitRowsFromList">
    <xsl:param name="types"/>
    <xsl:param name="msSegs"/>
    <xsl:param name="rSegs"/>
    <xsl:param name="unitN"/>

    <xsl:variable name="tlist" select="normalize-space($types)"/>
    <xsl:if test="string($tlist) != ''">
      <xsl:variable name="t" select="substring-before(concat($tlist,' '),' ')"/>
      <xsl:variable name="rest" select="normalize-space(substring-after($tlist,' '))"/>

      <xsl:call-template name="rowByType">
        <xsl:with-param name="t" select="$t"/>
        <xsl:with-param name="msSegs" select="$msSegs"/>
        <xsl:with-param name="rSegs" select="$rSegs"/>
        <xsl:with-param name="unitN" select="$unitN"/>
      </xsl:call-template>

      <xsl:call-template name="emitRowsFromList">
        <xsl:with-param name="types" select="$rest"/>
        <xsl:with-param name="msSegs" select="$msSegs"/>
        <xsl:with-param name="rSegs" select="$rSegs"/>
        <xsl:with-param name="unitN" select="$unitN"/>
      </xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- ROOT -->
  <xsl:template match="/tei:TEI">
    <html>
      <head>
        <title>
          <xsl:value-of select="normalize-space(tei:teiHeader/tei:fileDesc/tei:titleStmt/tei:title)"/>
        </title>

        <!-- Leaflet (maps) -->
        <link rel="stylesheet">
          <xsl:attribute name="href">https://unpkg.com/leaflet@1.9.4/dist/leaflet.css</xsl:attribute>
        </link>
        <script>
          <xsl:attribute name="src">https://unpkg.com/leaflet@1.9.4/dist/leaflet.js</xsl:attribute>
        </script>

        <style>
          body{font-family:system-ui,-apple-system,Segoe UI,Roboto,Arial,sans-serif;background:#f3f4f6;margin:16px;line-height:1.35;color:#111827;}
          a{color:#2563eb;text-decoration:none}
          a:hover{text-decoration:underline}
          .page{max-width:1200px;margin:0 auto;}
          .topbar{display:flex;gap:10px;flex-wrap:wrap;align-items:center;margin-bottom:10px;}
          .brand{font-weight:800;color:#1d4ed8;margin:0;font-size:1.25rem;}
          .pill{display:inline-flex;align-items:center;gap:8px;padding:6px 10px;border:1px solid #d1d5db;border-radius:999px;background:#fff;font-size:.9rem;}
          .pill b{color:#111827}
          .grid2{display:grid;grid-template-columns:1.25fr .75fr;gap:12px;}
          .grid2b{display:grid;grid-template-columns:1fr 1fr;gap:12px;}
          @media (max-width: 980px){.grid2,.grid2b{grid-template-columns:1fr}}
          .card{background:#fff;border:1px solid #e5e7eb;border-radius:14px;padding:12px;box-shadow:0 1px 2px rgba(0,0,0,.04);}
          .card h2{margin:0 0 8px 0;font-size:1.05rem;}
          .metaRow{display:flex;gap:8px;flex-wrap:wrap;align-items:baseline;margin:6px 0;}
          .k{color:#6b7280;font-size:.85rem;min-width:120px;}
          .v{color:#111827}
          .small{color:#6b7280;font-size:.9rem}
          .chips{display:flex;flex-wrap:wrap;gap:6px;margin-top:8px;}
          .chip{display:inline-flex;gap:6px;align-items:center;padding:4px 8px;border-radius:999px;border:1px solid #e5e7eb;background:#f9fafb;font-size:.85rem;color:#374151;}
          .chip .dot{width:8px;height:8px;border-radius:99px;background:#93c5fd;display:inline-block}
          .sectionTitle{margin:14px 0 8px 0;font-weight:800;color:#111827;font-size:1.05rem;}
          .mapWrap{height:360px;border-radius:14px;overflow:hidden;border:1px solid #e5e7eb;}
          #placesMap{height:360px;width:100%;}
          .lists{display:grid;grid-template-columns:1fr 1fr;gap:12px;}
          @media (max-width: 980px){.lists{grid-template-columns:1fr}}
          .entityList{display:flex;flex-direction:column;gap:10px;}
          .entityCard{border:1px solid #e5e7eb;border-radius:14px;padding:10px;background:#fff;}
          .entityHead{display:flex;gap:10px;align-items:baseline;flex-wrap:wrap}
          .entityName{font-weight:800;color:#111827}
          .entityId{font-size:.8rem;color:#6b7280;background:#f9fafb;border:1px solid #e5e7eb;border-radius:999px;padding:2px 8px;}
          .entityRole{margin-top:6px;color:#374151}
          .entityMeta{margin-top:8px;display:flex;flex-wrap:wrap;gap:6px}
          .badge{font-size:.8rem;border:1px solid #e5e7eb;background:#f9fafb;border-radius:999px;padding:2px 8px;color:#374151}
          .anchor{scroll-margin-top:12px}

          /* Synopsis styling */
          .unit{background:#fff;border:1px solid #d1d5db;border-radius:14px;padding:12px;margin:12px 0;}
          .unitHead{border-top:1px solid #e5e7eb;margin-top:8px;padding-top:8px;margin-bottom:8px;color:#1d4ed8;font-weight:700;}
          .unitN{display:inline-block;padding:2px 8px;border:1px solid #d1d5db;border-radius:999px;background:#f3f4f6;font-size:0.9em;color:#111827;margin-right:8px;}
          .unitIntro{margin:0 0 10px 0;padding:8px 10px;background:#eff6ff;border:1px solid #bfdbfe;border-radius:12px;color:#1e3a8a;font-size:0.95em;}
          table.syn{width:100%;border-collapse:separate;border-spacing:10px;margin-bottom:6px;}
          td.col{width:50%;vertical-align:top;background:#fafafa;border:1px solid #e5e7eb;border-radius:12px;padding:10px;}
          .colTitle{margin:0 0 10px 0;font-weight:800;color:#111827;}
          table.typeRows{width:100%;border-collapse:separate;border-spacing:10px;}
          td.typeCol{width:50%;vertical-align:top;background:#fafafa;border:1px solid #e5e7eb;border-radius:12px;padding:10px;}
          .seg{display:block;padding:6px 8px;margin:6px 0;border-left:4px solid #9ca3af;border-radius:10px;background:#fff;}
          .segType{display:inline-block;font-size:0.75em;padding:1px 6px;border:1px solid #d1d5db;border-radius:999px;background:#f9fafb;color:#374151;margin-right:6px;}
          .xref{display:inline-block;font-size:0.75em;padding:1px 6px;border:1px solid #cbd5e1;border-radius:999px;background:#f8fafc;color:#475569;margin-left:6px;}
          .gap{display:inline-block;font-style:italic;color:#6b7280;padding:0 4px;}
          .noteMargin{display:block;padding:6px 8px;margin:6px 0;border-left:4px solid #a78bfa;border-radius:10px;background:#f5f3ff;}
          .noteLabel{display:inline-block;font-size:0.75em;padding:1px 6px;border:1px solid #c4b5fd;border-radius:999px;background:#fff;color:#5b21b6;margin-right:6px;}
          .t-authorial-stance{border-left-color:#60a5fa;background:#eff6ff;}
          .t-authorial-fear{border-left-color:#f87171;background:#fef2f2;}
          .t-institutional-display{border-left-color:#34d399;background:#ecfdf5;}
          .t-miracle-status,.t-miracle-event{border-left-color:#f59e0b;background:#fffbeb;}
          .t-conflict,.t-accusation{border-left-color:#ef4444;background:#fef2f2;}
          .t-speech,.t-speech-and-institution{border-left-color:#2563eb;background:#eff6ff;}
          .t-departure{border-left-color:#6b7280;background:#f3f4f6;}
          .missing{color:#9ca3af;font-style:italic;}
          .pb{margin:0 2px;color:#6b7280;}

          /* entity links in text */
          .ent{padding:1px 4px;border-radius:6px;border:1px solid #e5e7eb;background:#f9fafb}
          .ent.person{border-color:#bfdbfe;background:#eff6ff}
          .ent.place{border-color:#bbf7d0;background:#ecfdf5}
        </style>
      </head>

      <body>
        <div class="page">

          <div class="topbar">
            <h1 class="brand">
              <xsl:value-of select="normalize-space(tei:teiHeader/tei:fileDesc/tei:titleStmt/tei:title)"/>
            </h1>
          </div>

          <div class="grid2">

            <div class="card">
              <h2>TEI header metadata</h2>

              <div class="metaRow">
                <div class="k">Title</div>
                <div class="v">
                  <xsl:value-of select="normalize-space(tei:teiHeader/tei:fileDesc/tei:titleStmt/tei:title)"/>
                </div>
              </div>

              <div class="metaRow">
                <div class="k">Responsibility</div>
                <div class="v">
                  <xsl:value-of select="normalize-space(tei:teiHeader/tei:fileDesc/tei:titleStmt//tei:respStmt/tei:resp)"/>
                  <xsl:text> — </xsl:text>
                  <xsl:value-of select="normalize-space(tei:teiHeader/tei:fileDesc/tei:titleStmt//tei:respStmt/tei:name)"/>
                </div>
              </div>

              <div class="metaRow">
                <div class="k">Authority</div>
                <div class="v">
                  <xsl:value-of select="normalize-space(tei:teiHeader/tei:fileDesc/tei:publicationStmt/tei:authority)"/>
                </div>
              </div>

              <div class="metaRow">
                <div class="k">Publication place</div>
                <div class="v">
                  <xsl:value-of select="normalize-space(tei:teiHeader/tei:fileDesc/tei:publicationStmt/tei:pubPlace)"/>
                </div>
              </div>

              <div class="metaRow">
                <div class="k">Licence.OS</div>
                <div class="v">
                  <xsl:variable name="licT" select="tei:teiHeader/tei:fileDesc/tei:publicationStmt/tei:availability/tei:licence/@target"/>
                  <xsl:choose>
                    <xsl:when test="string($licT)!=''">
                      <a>
                        <xsl:attribute name="href"><xsl:value-of select="$licT"/></xsl:attribute>
                        <xsl:value-of select="normalize-space(tei:teiHeader/tei:fileDesc/tei:publicationStmt/tei:availability/tei:licence)"/>
                      </a>
                    </xsl:when>
                    <xsl:otherwise>
                      <xsl:value-of select="normalize-space(tei:teiHeader/tei:fileDesc/tei:publicationStmt/tei:availability/tei:licence)"/>
                    </xsl:otherwise>
                  </xsl:choose>
                </div>
              </div>

              <div class="sectionTitle">Witnesses</div>
              <div class="chips">
                <xsl:for-each select="tei:teiHeader//tei:sourceDesc//tei:listWit/tei:witness">
                  <span class="chip">
                    <span class="dot"/>
                    <b><xsl:value-of select="@xml:id"/></b>
                    <xsl:text> — </xsl:text>
                    <xsl:value-of select="normalize-space(tei:bibl)"/>
                  </span>
                </xsl:for-each>
              </div>

              <div class="sectionTitle">Jump to</div>
              <div class="chips">
                <span class="chip"><a href="#persons">Persons</a></span>
                <span class="chip"><a href="#places">Places</a></span>
                <span class="chip"><a href="#synopsis">Synopsis</a></span>
              </div>
            </div>

            <div class="card">
              <h2>Places map</h2>
              <div class="small">Markers come from <code>&lt;listPlace&gt;</code> where <code>&lt;geo&gt;lat, lon&lt;/geo&gt;</code> is available.</div>
              <div class="mapWrap" style="margin-top:10px;">
                <div id="placesMap"></div>
              </div>
            </div>

          </div>

          <!-- PERSONS + PLACES (cards)  -->
          <div class="lists" style="margin-top:12px;">

            <div class="card anchor" id="persons">
              <h2>Persons</h2>
              <div class="entityList">
                <xsl:for-each select="tei:teiHeader//tei:listPerson/tei:person">
                  <xsl:sort select="@xml:id"/>

                  <div class="entityCard">
                    <xsl:attribute name="id">
                      <xsl:text>person-</xsl:text>
                      <xsl:value-of select="@xml:id"/>
                    </xsl:attribute>

                    <div class="entityHead">
                      <div class="entityName">

                        <!-- NAME (bold): ONLY forename + surname (if present) OR roleName OR persName w/o roleName -->
                        <xsl:variable name="nm">
                          <xsl:choose>

                            <!-- forename + surname -->
                            <xsl:when test="tei:persName[1]/tei:forename or tei:persName[1]/tei:surname">
                              <xsl:value-of
                                select="normalize-space(concat(tei:persName[1]/tei:forename[1], ' ', tei:persName[1]/tei:surname[1]))"/>
                            </xsl:when>

                            <!-- role-only persons encoded as <name type='roleName'> -->
                            <xsl:when test="tei:persName[1]//tei:name[@type='roleName']">
                              <xsl:value-of select="normalize-space(tei:persName[1]//tei:name[@type='roleName'][1])"/>
                            </xsl:when>

                            <!-- fallback: persName content excluding roleName (XSLT 1.0 safe) -->
                            <xsl:when test="tei:persName[1]">
                              <xsl:variable name="tmp">
                                <xsl:apply-templates select="tei:persName[1]/node()" mode="noRole"/>
                              </xsl:variable>
                              <xsl:value-of select="normalize-space(string($tmp))"/>
                            </xsl:when>

                            <xsl:otherwise>Unnamed person</xsl:otherwise>
                          </xsl:choose>
                        </xsl:variable>

                        <b><xsl:value-of select="normalize-space($nm)"/></b>
                      </div>
                    </div>

                    <!-- ROLE (kept under the name) -->
                    <xsl:if test=".//tei:roleName or tei:note[@type='role']">
                      <div class="entityRole">
                        <xsl:choose>
                          <xsl:when test=".//tei:roleName">
                            <xsl:value-of select="normalize-space(.//tei:roleName[1])"/>
                          </xsl:when>
                          <xsl:otherwise>
                            <xsl:value-of select="normalize-space(tei:note[@type='role'][1])"/>
                          </xsl:otherwise>
                        </xsl:choose>
                      </div>
                    </xsl:if>

                    <div class="entityMeta">
                      <xsl:if test="tei:birth/@when or tei:death/@when">
                        <span class="badge">
                          <xsl:text>dates: </xsl:text>
                          <xsl:if test="tei:birth/@when"><xsl:value-of select="tei:birth/@when"/></xsl:if>
                          <xsl:text>–</xsl:text>
                          <xsl:if test="tei:death/@when"><xsl:value-of select="tei:death/@when"/></xsl:if>
                        </span>
                      </xsl:if>

                      <xsl:for-each select="tei:idno">
                        <span class="badge">
                          <xsl:value-of select="@type"/>
                          <xsl:text>: </xsl:text>
                          <xsl:value-of select="normalize-space(.)"/>
                        </span>
                      </xsl:for-each>

                      <xsl:if test="tei:persName[@type='alt'] or tei:persName[@xml:lang='it']">
                        <span class="badge">
                          <xsl:text>alt: </xsl:text>
                          <xsl:value-of select="normalize-space((tei:persName[@type='alt'] | tei:persName[@xml:lang='it'])[1])"/>
                        </span>
                      </xsl:if>
                    </div>

                    <xsl:if test="tei:note[@type='attestation']">
                      <div class="small" style="margin-top:8px;">
                        <b>Attestation:</b>
                        <xsl:text> </xsl:text>
                        <xsl:value-of select="normalize-space(tei:note[@type='attestation'][1])"/>
                      </div>
                    </xsl:if>
                  </div>
                </xsl:for-each>
              </div>
            </div>

            <div class="card anchor" id="places">
              <h2>Places</h2>
              <div class="entityList">
                <xsl:for-each select="tei:teiHeader//tei:listPlace/tei:place">
                  <xsl:sort select="@xml:id"/>

                  <div class="entityCard">
                    <xsl:attribute name="id">
                      <xsl:text>place-</xsl:text>
                      <xsl:value-of select="@xml:id"/>
                    </xsl:attribute>

                    <div class="entityHead">
                      <div class="entityName">
                        <b>
                          <xsl:value-of select="normalize-space(tei:placeName[@type='main'][1] | tei:placeName[1])"/>
                        </b>
                      </div>
                    </div>

                    <xsl:if test="tei:note[@type='role']">
                      <div class="small" style="margin-top:8px;">
                        <b>Role:</b>
                        <xsl:text> </xsl:text>
                        <xsl:value-of select="normalize-space(tei:note[@type='role'][1])"/>
                      </div>
                    </xsl:if>

                    <xsl:if test="tei:location/tei:geo">
                      <div style="margin-top:8px;">
                        <a>
                          <xsl:attribute name="href">javascript:void(0)</xsl:attribute>
                          <xsl:attribute name="onclick">
                            <xsl:text>focusPlace('</xsl:text>
                            <xsl:value-of select="@xml:id"/>
                            <xsl:text>');</xsl:text>
                          </xsl:attribute>
                          Center map here
                        </a>
                      </div>
                    </xsl:if>
                  </div>
                </xsl:for-each>
              </div>
            </div>

          </div>

          <!-- SYNOPSIS  -->
          <div class="card anchor" id="synopsis" style="margin-top:12px;">
            <h2>Synopsis</h2>

            <xsl:variable name="ms" select=".//tei:text[@xml:id=$ms-id]"/>
            <xsl:variable name="renda" select=".//tei:text[@xml:id=$renda-id]"/>

            <xsl:variable name="allUnits" select="($ms//tei:div[@type='unit'] | $renda//tei:div[@type='unit'])"/>

            <xsl:for-each select="$allUnits[generate-id(.) = generate-id(key('kUnitByN', @n)[1])]">
              <xsl:sort select="number(@n)" data-type="number"/>

              <xsl:variable name="n" select="@n"/>
              <xsl:variable name="nLabel" select="format-number(number($n),'00')"/>

              <xsl:variable name="msUnit" select="$ms//tei:div[@type='unit'][@n=$n][1]"/>
              <xsl:variable name="rUnit"  select="$renda//tei:div[@type='unit'][@n=$n][1]"/>

              <xsl:variable name="msSegs" select="$msUnit//tei:seg[@type]"/>
              <xsl:variable name="rSegs"  select="$rUnit//tei:seg[@type]"/>

              <div class="unit">
                <div class="unitHead">
                  <span class="unitN">Unit <xsl:value-of select="$nLabel"/></span>

                  <xsl:choose>
                    <xsl:when test="number($n)=1 and $msUnit/tei:head and $rUnit/tei:head">
                      <xsl:value-of select="normalize-space($msUnit/tei:head)"/>
                      <xsl:text> / </xsl:text>
                      <xsl:value-of select="normalize-space($rUnit/tei:head)"/>
                    </xsl:when>

                    <xsl:when test="$msUnit/tei:head">
                      <xsl:value-of select="normalize-space($msUnit/tei:head)"/>
                    </xsl:when>
                    <xsl:when test="$rUnit/tei:head">
                      <xsl:value-of select="normalize-space($rUnit/tei:head)"/>
                    </xsl:when>
                    <xsl:otherwise/>
                  </xsl:choose>
                </div>

                <div class="unitIntro">
                  <xsl:call-template name="unit-intro-en">
                    <xsl:with-param name="n" select="$n"/>
                  </xsl:call-template>
                </div>

                <table class="syn">
                  <tr>
                    <td class="col">
                      <div class="colTitle">MS (13th century)</div>
                      <xsl:if test="$msUnit">
                        <xsl:apply-templates select="$msUnit//tei:note[@place='margin']" mode="syn"/>
                      </xsl:if>
                    </td>
                    <td class="col">
                      <div class="colTitle">Renda (1581)</div>
                      <xsl:if test="$rUnit">
                        <xsl:apply-templates select="$rUnit//tei:note[@place='margin']" mode="syn"/>
                      </xsl:if>
                    </td>
                  </tr>
                </table>

                <table class="typeRows">
                  <xsl:choose>

                    <!-- UNIT 02 custom -->
                    <xsl:when test="number($n)=2">
                      <xsl:call-template name="emitRowsFromList">
                        <xsl:with-param name="types" select="'nobilitas-topos rational-detachment active-sanctity meditative-rumination moral-certification resolute-action immediate-departure'"/>
                        <xsl:with-param name="msSegs" select="$msSegs"/>
                        <xsl:with-param name="rSegs" select="$rSegs"/>
                        <xsl:with-param name="unitN" select="$n"/>
                      </xsl:call-template>

                      <xsl:if test="$msSegs[@type='textual-closure'] or $rSegs[@type='textual-closure']">
                        <xsl:call-template name="rowByType">
                          <xsl:with-param name="t" select="'textual-closure'"/>
                          <xsl:with-param name="msSegs" select="$msSegs"/>
                          <xsl:with-param name="rSegs" select="$rSegs"/>
                          <xsl:with-param name="unitN" select="$n"/>
                        </xsl:call-template>
                      </xsl:if>
                    </xsl:when>

                    <!-- UNIT 03 custom -->
                    <xsl:when test="number($n)=3">
                      <xsl:call-template name="emitRowsFromList">
                        <xsl:with-param name="types" select="'habit-assumptio hospitality-ritual ascetic-practice ascetic-defense'"/>
                        <xsl:with-param name="msSegs" select="$msSegs"/>
                        <xsl:with-param name="rSegs" select="$rSegs"/>
                        <xsl:with-param name="unitN" select="$n"/>
                      </xsl:call-template>

                      <xsl:if test="$msSegs[@type='textual-closure'] or $rSegs[@type='textual-closure']">
                        <xsl:call-template name="rowByType">
                          <xsl:with-param name="t" select="'textual-closure'"/>
                          <xsl:with-param name="msSegs" select="$msSegs"/>
                          <xsl:with-param name="rSegs" select="$rSegs"/>
                          <xsl:with-param name="unitN" select="$n"/>
                        </xsl:call-template>
                      </xsl:if>
                    </xsl:when>

                    <!-- UNIT 08 custom -->
                    <xsl:when test="number($n)=8">
                      <xsl:call-template name="emitRowsFromList">
                        <xsl:with-param name="types" select="'empirical-search persistence discovery-damage restoration-labor iterative-struggle patience-limit holy-rebuke miracle-response'"/>
                        <xsl:with-param name="msSegs" select="$msSegs"/>
                        <xsl:with-param name="rSegs" select="$rSegs"/>
                        <xsl:with-param name="unitN" select="$n"/>
                      </xsl:call-template>
                    </xsl:when>

                    <!-- UNIT 09 custom (FIXED) -->
                    <xsl:when test="number($n)=9">
                      <xsl:call-template name="emitRowsFromList">
                        <xsl:with-param name="types"
                          select="'foundation miracle-builder completion-and-supply dedication-frame miracle-mute post-dedication-building miracle-wolf exemptio setting offerings dispensatio presbyters-request fear-of-poverty escalation accusation response-intro'"/>
                        <xsl:with-param name="msSegs" select="$msSegs"/>
                        <xsl:with-param name="rSegs" select="$rSegs"/>
                        <xsl:with-param name="unitN" select="$n"/>
                      </xsl:call-template>

                      <xsl:call-template name="rowByType">
                        <xsl:with-param name="t" select="'speech'"/>
                        <xsl:with-param name="msSegs" select="$msSegs"/>
                        <xsl:with-param name="rSegs" select="$rSegs"/>
                        <xsl:with-param name="unitN" select="$n"/>
                      </xsl:call-template>

                      <xsl:call-template name="rowByType">
                        <xsl:with-param name="t" select="'departure'"/>
                        <xsl:with-param name="msSegs" select="$msSegs"/>
                        <xsl:with-param name="rSegs" select="$rSegs"/>
                        <xsl:with-param name="unitN" select="$n"/>
                      </xsl:call-template>
                    </xsl:when>

                    <!-- DEFAULT -->
                    <xsl:otherwise>
                      <xsl:choose>
                        <xsl:when test="number($n)=1">
                          <!-- master = Renda for unit 01 -->
                          <xsl:for-each select="$rSegs[
                            @type != 'textual-closure'
                            and
                            not(@type =
                              preceding::tei:seg[@type]
                                [ancestor::tei:div[@type='unit'][1] = $rUnit]
                              /@type
                            )
                          ]">
                            <xsl:variable name="t" select="@type"/>
                            <xsl:call-template name="rowByType">
                              <xsl:with-param name="t" select="$t"/>
                              <xsl:with-param name="msSegs" select="$msSegs"/>
                              <xsl:with-param name="rSegs" select="$rSegs"/>
                              <xsl:with-param name="unitN" select="$n"/>
                            </xsl:call-template>
                          </xsl:for-each>

                          <!-- other-only = MS -->
                          <xsl:for-each select="$msSegs[
                            @type != 'textual-closure'
                            and not(@type = $rSegs/@type)
                            and
                            not(@type =
                              preceding::tei:seg[@type]
                                [ancestor::tei:div[@type='unit'][1] = $msUnit]
                              /@type
                            )
                          ]">
                            <xsl:variable name="t" select="@type"/>
                            <xsl:call-template name="rowByType">
                              <xsl:with-param name="t" select="$t"/>
                              <xsl:with-param name="msSegs" select="$msSegs"/>
                              <xsl:with-param name="rSegs" select="$rSegs"/>
                              <xsl:with-param name="unitN" select="$n"/>
                            </xsl:call-template>
                          </xsl:for-each>
                        </xsl:when>

                        <xsl:otherwise>
                          <!-- master = MS -->
                          <xsl:for-each select="$msSegs[
                            @type != 'textual-closure'
                            and
                            not(@type =
                              preceding::tei:seg[@type]
                                [ancestor::tei:div[@type='unit'][1] = $msUnit]
                              /@type
                            )
                          ]">
                            <xsl:variable name="t" select="@type"/>
                            <xsl:call-template name="rowByType">
                              <xsl:with-param name="t" select="$t"/>
                              <xsl:with-param name="msSegs" select="$msSegs"/>
                              <xsl:with-param name="rSegs" select="$rSegs"/>
                              <xsl:with-param name="unitN" select="$n"/>
                            </xsl:call-template>
                          </xsl:for-each>

                          <!-- other-only = Renda -->
                          <xsl:for-each select="$rSegs[
                            @type != 'textual-closure'
                            and not(@type = $msSegs/@type)
                            and
                            not(@type =
                              preceding::tei:seg[@type]
                                [ancestor::tei:div[@type='unit'][1] = $rUnit]
                              /@type
                            )
                          ]">
                            <xsl:variable name="t" select="@type"/>
                            <xsl:call-template name="rowByType">
                              <xsl:with-param name="t" select="$t"/>
                              <xsl:with-param name="msSegs" select="$msSegs"/>
                              <xsl:with-param name="rSegs" select="$rSegs"/>
                              <xsl:with-param name="unitN" select="$n"/>
                            </xsl:call-template>
                          </xsl:for-each>
                        </xsl:otherwise>
                      </xsl:choose>

                      <!-- textual-closure always last -->
                      <xsl:if test="$msSegs[@type='textual-closure'] or $rSegs[@type='textual-closure']">
                        <xsl:call-template name="rowByType">
                          <xsl:with-param name="t" select="'textual-closure'"/>
                          <xsl:with-param name="msSegs" select="$msSegs"/>
                          <xsl:with-param name="rSegs" select="$rSegs"/>
                          <xsl:with-param name="unitN" select="$n"/>
                        </xsl:call-template>
                      </xsl:if>
                    </xsl:otherwise>
                  </xsl:choose>
                </table>

              </div>
            </xsl:for-each>

          </div>

          <!-- JS: map + focusing -->
          <script>
            <xsl:text>
(function(){
  var map = L.map('placesMap');
  L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
    maxZoom: 18,
    attribution: '&amp;copy; OpenStreetMap contributors'
  }).addTo(map);

  var markers = {};
  var bounds = [];
</xsl:text>

            <xsl:for-each select="tei:teiHeader//tei:listPlace/tei:place[tei:location/tei:geo]">
              <xsl:variable name="gid" select="@xml:id"/>
              <xsl:variable name="g" select="normalize-space(tei:location/tei:geo)"/>
              <xsl:variable name="lat" select="normalize-space(substring-before($g,','))"/>
              <xsl:variable name="lon" select="normalize-space(substring-after($g,','))"/>
              <xsl:variable name="lbl" select="normalize-space(tei:placeName[@type='main'][1] | tei:placeName[1])"/>

              <xsl:text>
  (function(){
    var id = '</xsl:text><xsl:value-of select="$gid"/><xsl:text>';
    var lat = </xsl:text><xsl:value-of select="$lat"/><xsl:text>;
    var lon = </xsl:text><xsl:value-of select="$lon"/><xsl:text>;
    var label = '</xsl:text><xsl:value-of select="translate($lbl, &quot;'&quot;, &quot;’&quot;)"/><xsl:text>';
    var m = L.marker([lat, lon]).addTo(map).bindPopup('&lt;b&gt;' + label + '&lt;br/&gt;#' + id);
    markers[id] = m;
    bounds.push([lat, lon]);
  })();
</xsl:text>
            </xsl:for-each>

            <xsl:text>
  if(bounds.length){
    map.fitBounds(bounds, {padding:[18,18]});
  }else{
    map.setView([41.0, 14.8], 6);
  }

  window.focusPlace = function(id){
    if(!markers[id]) return;
    var ll = markers[id].getLatLng();
    map.setView(ll, 11);
    markers[id].openPopup();
    var el = document.getElementById('place-' + id);
    if(el) el.scrollIntoView({behavior:'smooth', block:'start'});
  };
})();
</xsl:text>
          </script>

        </div>
      </body>
    </html>
  </xsl:template>

  <!-- SUPPRESS default header rendering -->
  <xsl:template match="tei:teiHeader"/>

  <!-- MARGIN NOTES  -->
  <xsl:template match="tei:note[@place='margin']" mode="syn">
    <div class="noteMargin">
      <xsl:if test="@target">
        <xsl:attribute name="title">
          <xsl:text>targets: </xsl:text>
          <xsl:value-of select="@target"/>
        </xsl:attribute>
      </xsl:if>
      <span class="noteLabel">margin</span>
      <xsl:value-of select="normalize-space(.)"/>
    </div>
  </xsl:template>

  <!-- ROW RENDERING  -->
  <xsl:template name="rowByType">
    <xsl:param name="t"/>
    <xsl:param name="msSegs"/>
    <xsl:param name="rSegs"/>
    <xsl:param name="unitN"/>

    <tr>
      <td class="typeCol">
        <xsl:call-template name="renderSegsByType">
          <xsl:with-param name="segs" select="$msSegs[@type=$t]"/>
          <xsl:with-param name="t" select="$t"/>
          <xsl:with-param name="unitN" select="$unitN"/>
        </xsl:call-template>
      </td>
      <td class="typeCol">
        <xsl:call-template name="renderSegsByType">
          <xsl:with-param name="segs" select="$rSegs[@type=$t]"/>
          <xsl:with-param name="t" select="$t"/>
          <xsl:with-param name="unitN" select="$unitN"/>
        </xsl:call-template>
      </td>
    </tr>
  </xsl:template>

  <xsl:template name="renderSegsByType">
    <xsl:param name="segs"/>
    <xsl:param name="t"/>
    <xsl:param name="unitN"/>

    <xsl:choose>
      <xsl:when test="count($segs) &gt; 0">
        <xsl:for-each select="$segs">
          <xsl:variable name="cls">
            <xsl:text>seg</xsl:text>
            <xsl:text> t-</xsl:text>
            <xsl:value-of select="translate(@type,' ','-')"/>
          </xsl:variable>

          <div class="{$cls}">
            <span class="segType"><xsl:value-of select="@type"/></span>

            <!-- Unit 09: no ↔ badge -->
            <xsl:if test="@corresp and not(number($unitN)=9)">
              <span class="xref">
                <xsl:attribute name="title">
                  <xsl:text>corresp: </xsl:text>
                  <xsl:value-of select="@corresp"/>
                </xsl:attribute>
                <xsl:text>↔</xsl:text>
              </span>
            </xsl:if>

            <xsl:text> </xsl:text>
            <xsl:apply-templates select="node()" mode="seg"/>
          </div>
        </xsl:for-each>
      </xsl:when>
      <xsl:otherwise>
        <div class="missing">—</div>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- SEG MODE: keep text, link entities  -->
  <xsl:template match="text()" mode="seg">
    <xsl:value-of select="."/>
  </xsl:template>

  <xsl:template match="tei:persName" mode="seg">
    <xsl:variable name="rid">
      <xsl:choose>
        <xsl:when test="@ref and starts-with(@ref,'#')"><xsl:value-of select="substring-after(@ref,'#')"/></xsl:when>
        <xsl:when test="@ref"><xsl:value-of select="@ref"/></xsl:when>
        <xsl:when test="@corresp and starts-with(@corresp,'#')"><xsl:value-of select="substring-after(@corresp,'#')"/></xsl:when>
        <xsl:when test="@corresp"><xsl:value-of select="@corresp"/></xsl:when>
        <xsl:otherwise/>
      </xsl:choose>
    </xsl:variable>

    <xsl:choose>
      <xsl:when test="string($rid)!='' and count(key('kPersonById',$rid)) &gt; 0">
        <a class="ent person">
          <xsl:attribute name="href">
            <xsl:text>#person-</xsl:text><xsl:value-of select="$rid"/>
          </xsl:attribute>
          <xsl:apply-templates select="node()" mode="seg"/>
        </a>
      </xsl:when>
      <xsl:otherwise>
        <xsl:apply-templates select="node()" mode="seg"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="tei:placeName" mode="seg">
    <xsl:variable name="rid">
      <xsl:choose>
        <xsl:when test="@ref and starts-with(@ref,'#')"><xsl:value-of select="substring-after(@ref,'#')"/></xsl:when>
        <xsl:when test="@ref"><xsl:value-of select="@ref"/></xsl:when>
        <xsl:otherwise/>
      </xsl:choose>
    </xsl:variable>

    <xsl:choose>
      <xsl:when test="string($rid)!='' and count(key('kPlaceById',$rid)) &gt; 0">
        <a class="ent place">
          <xsl:attribute name="href">
            <xsl:text>#place-</xsl:text><xsl:value-of select="$rid"/>
          </xsl:attribute>
          <xsl:apply-templates select="node()" mode="seg"/>
        </a>
      </xsl:when>
      <xsl:otherwise>
        <xsl:apply-templates select="node()" mode="seg"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="tei:gap" mode="seg">
    <span class="gap">
      <xsl:text>[gap</xsl:text>
      <xsl:if test="@reason">
        <xsl:text>: </xsl:text><xsl:value-of select="@reason"/>
      </xsl:if>
      <xsl:if test="@n">
        <xsl:text>, </xsl:text><xsl:value-of select="@n"/>
      </xsl:if>
      <xsl:text>]</xsl:text>
    </span>
  </xsl:template>

  <xsl:template match="tei:hi" mode="seg">
    <xsl:apply-templates select="node()" mode="seg"/>
  </xsl:template>

  <xsl:template match="tei:lb" mode="seg"><br/></xsl:template>

  <xsl:template match="tei:pb" mode="seg">
    <span class="pb">
      <xsl:choose>
        <xsl:when test="@n"><sup><xsl:value-of select="@n"/></sup></xsl:when>
        <xsl:otherwise>&#x25ae;</xsl:otherwise>
      </xsl:choose>
    </span>
  </xsl:template>

  <!-- Unit intros (kept) -->
  <xsl:template name="unit-intro-en">
    <xsl:param name="n"/>
    <xsl:choose>
      <xsl:when test="number($n)=1">
        <xsl:text>Prologus/Praefatio: the MS frames writing as moral edification and a “curative” response to a present crisis (charity grown cold), transmitting the saint’s life and miracles to rekindle faith; Renda reverses the frame, opening with an accumulative celebration of Montevergine as a visible “sacred city,” consolidating institutional memory through privileges, confirmations, and public authority.</xsl:text>
      </xsl:when>
      <xsl:when test="number($n)=2">
        <xsl:text>Incipit and early formation: both texts share the nobilitas-topos, but the MS emphasizes inner rumination and rational detachment, whereas Renda streamlines motivation and accelerates narrative action.</xsl:text>
      </xsl:when>
      <xsl:when test="number($n)=3">
        <xsl:text>Peregrinatio and the blacksmith: in the MS, authority is grounded in obedience and spiritual submission (ascetic practice defended from within); in Renda, the episode becomes more “navigable,” supported by paratext and a more externalized rhetoric of legitimacy.</xsl:text>
      </xsl:when>
      <xsl:when test="number($n)=4">
        <xsl:text>The iron hoops: technical description is closely shared, yet the MS builds secrecy as a narrative ethic, while Renda shifts interpretive force to the margin and to rapid moral decoding.</xsl:text>
      </xsl:when>
      <xsl:when test="number($n)=5">
        <xsl:text>The blind man’s miracle: both preserve the prodigy and the saint’s refusal of personal glory, but the MS expands the episode into a fuller drama of humility and reputation, whereas Renda segments it as a discrete, quickly consultable miracle unit.</xsl:text>
      </xsl:when>
      <xsl:when test="number($n)=6">
        <xsl:text>Vocational unit (Ioannes – brigands – vision in fire): a highly stable narrative sequence; Renda strengthens the turning point through paratext (margin note) and compresses connective tissue, reinforcing the scene as an immediately identifiable node.</xsl:text>
      </xsl:when>
      <xsl:when test="number($n)=7">
        <xsl:text>Lorica and cophia: the MS foregrounds invisibility and fear of praise as moral strategy; Renda retains the ascetic armament but favors a quicker penitential reading, reinforced by marginal interpretation and indexing cues.</xsl:text>
      </xsl:when>
      <xsl:when test="number($n)=8">
        <xsl:text>The spring and the bear: effort and miracle are interwoven; the MS integrates the prodigy into eremitic routine (damage–repair–repetition–rebuke), while Renda adds an “empirical search/persistence” prelude and labels the episode as a catalogable miracle.</xsl:text>
      </xsl:when>
      <xsl:when test="number($n)=9">
        <xsl:text>Monte Virgiliano and institutional tension: the MS centers communal economy (offerings/dispensatio) and the ensuing conflict over resources, culminating in William’s speech and departure; Renda reframes the same cluster within a broader institutional narrative, embedding foundation/dedication material and explicit normative statements.</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>Aligned synopsis: shared narrative skeleton with editorial mediation shaping how the page is read and consulted.</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

</xsl:stylesheet>

