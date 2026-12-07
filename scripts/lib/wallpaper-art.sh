# Palette-driven wallpaper artwork in 1200 × 675 design coordinates.
# Sourced by neobrix-generate-wallpapers after loading the palette.

wallpaper_tint() {
    local base="$1" accent="$2" amount="$3" offset from to
    for offset in 0 2 4; do
        from=$((16#${base:offset:2}))
        to=$((16#${accent:offset:2}))
        printf '%02x' "$(((from * (100 - amount) + to * amount + 50) / 100))"
    done
}

draw_wadi() {
    local flow="$PRIMARY"
    [[ "$1" != dusk ]] || flow="$TERTIARY"
    cat <<SVG
<g stroke="#$OUTLINE" stroke-width="6" stroke-linecap="round" stroke-linejoin="round">
  <path fill="#$(wallpaper_tint "$BG_DEEP" "$PRIMARY" 13)" d="M-20 205H182L260 257H403L487 320H608L697 397H811L900 481H1014L1220 642V700H-20Z"/>
  <path fill="#$(wallpaper_tint "$SURFACE_ALT" "$PRIMARY" 21)" d="M-20 296H143L216 349H364L449 416H577L667 494H782L880 578H992L1114 700H-20Z"/>
  <path fill="#$(wallpaper_tint "$SURFACE_ALT" "$SECONDARY" 19)" d="M-20 386H99L190 451H321L411 521H534L629 603H734L825 700H-20Z"/>
  <path fill="#$BG" d="M-20 486H58L156 550H285L383 627H502L571 700H-20Z"/>
  <path fill="#$BG_DEEP" d="M1220 120H902L842 162H736L675 213H564L496 261H446L508 304H630L721 381H835L924 465H1040L1220 602Z"/>
  <path fill="#$(wallpaper_tint "$SURFACE_ALT" "$TERTIARY" 12)" d="M1220 150H932L868 192H763L698 242H586L537 277H647L745 353H859L949 438H1063L1220 550Z"/>
  <path fill="#$BG" d="M1220 201H971L905 241H802L748 286H684L771 326H884L974 408H1088L1220 505Z"/>
  <path id="river" fill="none" stroke-width="25" d="M409 259L493 321H613L704 399H817L909 483H1020L1220 637"/>
  <path fill="none" stroke="#$flow" stroke-width="14" d="M409 259L493 321H613L704 399H817L909 483H1020L1220 637"/>
  <path fill="none" stroke="#$(wallpaper_tint "$OUTLINE" "$BG" 28)" stroke-width="3" d="M625 550L666 585H729M142 559L178 584H227"/>
  <circle cx="907" cy="91" r="24" fill="#$(wallpaper_tint "$DESKTOP" "$flow" 55)" stroke-width="5"/>
</g>
SVG
}

draw_courtyard() {
    local sun="$PRIMARY"
    [[ "$1" != dusk ]] || sun="$TERTIARY"
    cat <<SVG
<path d="M0 549H1200" fill="none" stroke="#$(wallpaper_tint "$OUTLINE" "$DESKTOP" 57)" stroke-width="4"/>
<g stroke="#$OUTLINE" stroke-width="6" stroke-linejoin="round">
  <circle cx="1004" cy="163" r="45" fill="#$OUTLINE"/>
  <circle cx="990" cy="151" r="45" fill="#$sun"/>
  <rect x="616" y="229" width="488" height="330" rx="10" fill="#$OUTLINE"/>
  <rect x="602" y="215" width="488" height="330" rx="10" fill="#$SURFACE_ALT"/>
  <path fill="#$OUTLINE" transform="translate(15 15)" d="M490 567V337a216 216 0 0 1 432 0v230Z"/>
  <path fill="#$(wallpaper_tint "$BG" "$PRIMARY" 25)" d="M490 567V337a216 216 0 0 1 432 0v230Z"/>
  <path fill="#$BG_DEEP" d="M550 564V353a156 156 0 0 1 312 0v211Z"/>
  <path fill="#$(wallpaper_tint "$SURFACE_ALT" "$SECONDARY" 11)" d="M584 564V354a122 122 0 0 1 244 0v210Z"/>
  <rect x="659" y="341" width="118" height="219" rx="5" fill="#$OUTLINE"/>
  <rect x="650" y="332" width="118" height="219" rx="5" fill="#$(wallpaper_tint "$BG" "$SECONDARY" 52)"/>
  <rect x="704" y="432" width="21" height="11" rx="3" fill="#$PRIMARY" stroke-width="4"/>
  <rect x="464" y="560" width="525" height="40" rx="7" fill="#$OUTLINE"/>
  <rect x="454" y="550" width="525" height="40" rx="7" fill="#$BG"/>
  <rect x="427" y="594" width="606" height="43" rx="8" fill="#$OUTLINE"/>
  <rect x="415" y="582" width="606" height="43" rx="8" fill="#$SURFACE_ALT"/>
  <rect x="381" y="629" width="700" height="41" rx="8" fill="#$OUTLINE"/>
  <rect x="369" y="617" width="700" height="41" rx="8" fill="#$(wallpaper_tint "$SURFACE_ALT" "$TERTIARY" 18)"/>
  <path fill="none" stroke="#$(wallpaper_tint "$OUTLINE" "$BG" 38)" stroke-width="3" d="M1020 263h25v213m-25 28h24"/>
</g>
SVG
}

draw_switchyard() {
    local ink="#$OUTLINE"
    local a='M-20 510H298L408 400H838L948 290H1220'
    local b='M320 695V564L530 354V211L635 106H1220'
    local c='M-20 226H278L435 383H624L786 545H1220'
    cat <<SVG
<defs>
  <pattern id="station-grid" x="20" y="105" width="35" height="35" patternUnits="userSpaceOnUse">
    <rect width="2" height="2" fill="#$(wallpaper_tint "$DESKTOP" "$FG" 19)"/>
  </pattern>
  <g id="stop">
    <rect x="-8" y="-8" width="20" height="20" rx="4" fill="$ink"/>
    <rect x="-10" y="-10" width="20" height="20" rx="4" fill="#$BG" stroke="$ink" stroke-width="4"/>
  </g>
</defs>
<path d="M0 105H1200V675H0Z" fill="url(#station-grid)"/>
<g fill="none" stroke-linecap="round" stroke-linejoin="round">
  <path d="$a" stroke="$ink" stroke-width="23"/>
  <path d="$b" stroke="$ink" stroke-width="23"/>
  <path d="$c" stroke="$ink" stroke-width="23"/>
  <path d="$a" stroke="#$PRIMARY" stroke-width="13"/>
  <path d="$b" stroke="#$SECONDARY" stroke-width="13"/>
  <path d="$c" stroke="#$TERTIARY" stroke-width="13"/>
</g>
<g xmlns:xlink="http://www.w3.org/1999/xlink">
  <use xlink:href="#stop" x="144" y="510"/><use xlink:href="#stop" x="298" y="510"/>
  <use xlink:href="#stop" x="785" y="400"/><use xlink:href="#stop" x="948" y="290"/><use xlink:href="#stop" x="1080" y="290"/>
  <use xlink:href="#stop" x="320" y="608"/><use xlink:href="#stop" x="530" y="246"/>
  <use xlink:href="#stop" x="635" y="106"/><use xlink:href="#stop" x="839" y="106"/><use xlink:href="#stop" x="1070" y="106"/>
  <use xlink:href="#stop" x="128" y="226"/><use xlink:href="#stop" x="278" y="226"/>
  <use xlink:href="#stop" x="786" y="545"/><use xlink:href="#stop" x="950" y="545"/><use xlink:href="#stop" x="1085" y="545"/>
</g>
<g stroke="$ink" stroke-width="6">
  <rect x="482" y="356" width="109" height="95" rx="13" fill="$ink"/>
  <rect x="473" y="347" width="109" height="95" rx="13" fill="#$BG"/>
  <rect x="488" y="365" width="14" height="58" rx="4" fill="#$PRIMARY" stroke-width="3"/>
  <rect x="517" y="365" width="14" height="58" rx="4" fill="#$SECONDARY" stroke-width="3"/>
  <rect x="546" y="365" width="14" height="58" rx="4" fill="#$TERTIARY" stroke-width="3"/>
  <rect x="83" y="540" width="106" height="45" rx="8" fill="$ink"/>
  <rect x="76" y="533" width="106" height="45" rx="8" fill="#$SURFACE_ALT"/>
  <rect x="90" y="546" width="15" height="18" rx="3" fill="#$PRIMARY" stroke-width="3"/>
  <rect x="117" y="546" width="15" height="18" rx="3" fill="#$SECONDARY" stroke-width="3"/>
  <rect x="144" y="546" width="15" height="18" rx="3" fill="#$TERTIARY" stroke-width="3"/>
</g>
SVG
}

draw_paper_stack() {
    local tab="$PRIMARY" back=43 mid=55
    if [[ "$1" == dusk ]]; then tab="$TERTIARY"; back=23; mid=14; fi
    cat <<SVG
<g stroke="#$OUTLINE" stroke-width="7" stroke-linejoin="round">
  <rect x="882" y="155" width="77" height="111" rx="10" fill="#$OUTLINE"/>
  <rect x="874" y="147" width="77" height="111" rx="10" fill="#$PRIMARY"/>
  <g transform="translate(579 201) rotate(4.87)">
    <rect x="14" y="14" width="420" height="380" rx="12" fill="#$OUTLINE"/>
    <rect width="420" height="380" rx="12" fill="#$(wallpaper_tint "$SURFACE_ALT" "$TERTIARY" "$back")"/>
  </g>
  <g transform="translate(549 236) rotate(-6.88)">
    <rect x="14" y="14" width="438" height="357" rx="12" fill="#$OUTLINE"/>
    <rect width="438" height="357" rx="12" fill="#$(wallpaper_tint "$BG" "$SECONDARY" "$mid")"/>
  </g>
  <g transform="translate(510 263) rotate(-2.01)">
    <rect x="14" y="14" width="420" height="344" rx="12" fill="#$OUTLINE"/>
    <rect width="420" height="344" rx="12" fill="#$BG"/>
    <path d="M341 0H408Q420 0 420 12V79Z" fill="#$(wallpaper_tint "$SURFACE_ALT" "$TERTIARY" 32)" stroke-width="5"/>
    <path d="M27 307h82m-82 14h55" fill="none" stroke="#$(wallpaper_tint "$OUTLINE" "$BG" 37)" stroke-width="3"/>
  </g>
  <rect x="875" y="289" width="115" height="40" rx="8" fill="#$OUTLINE"/>
  <rect x="868" y="282" width="115" height="40" rx="8" fill="#$tab" stroke-width="6"/>
</g>
SVG
}

generate_wallpaper_art() {
    local design="$1" mode="$2" aspect=slice
    # Fill desktop displays. On portrait displays, fit the full composition
    # against its own background so off-center artwork is still visible.
    if (( W < H )); then aspect=meet; fi
    printf '<svg xmlns="http://www.w3.org/2000/svg" width="%s" height="%s">\n' "$W" "$H"
    printf '<rect width="100%%" height="100%%" fill="#%s"/>\n' "$DESKTOP"
    printf '<svg width="100%%" height="100%%" viewBox="0 0 1200 675" preserveAspectRatio="xMidYMid %s">\n' "$aspect"
    case "$design" in
        wadi) draw_wadi "$mode" ;;
        courtyard) draw_courtyard "$mode" ;;
        switchyard) draw_switchyard ;;
        paper-stack) draw_paper_stack "$mode" ;;
    esac
    printf '</svg>\n</svg>\n'
}
