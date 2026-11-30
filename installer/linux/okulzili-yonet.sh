#!/usr/bin/env bash
# Okul Zili – Linux yönetim aracı (uçbirim). Kurulu sürümü ve GitHub'daki en yeni sürümü gösterir; kurar,
# günceller, kaldırır, yedekler, sıfırlar, programı başlatır/durdurur. Yönetici (sudo) izni gerekmez.
#
#   okulzili-yonet                    Menü (ne yapmak istediğinizi sorar)
#   okulzili-yonet durum              Kurulu sürüm, en yeni sürüm, program açık mı, veriler
#   okulzili-yonet denetle            Yeni sürüm var mı?
#   okulzili-yonet guncelle           En yeni sürüme güncelle (ayarlar ve sesler korunur)
#   okulzili-yonet kur [SÜRÜM]        Kur / yeniden kur / belirli bir sürümü kur (ör. 1.5.0)
#   okulzili-yonet kaldir             Kaldır (verilerin silinip silinmeyeceği sorulur)
#   okulzili-yonet surumler           Yayınlanmış Linux sürümleri
#   okulzili-yonet notlar [SÜRÜM]     Sürüm notları
#   okulzili-yonet yedekle [DOSYA]    Ayarlar + sesler → .tar.gz
#   okulzili-yonet geri-yukle DOSYA   Yedekten geri yükle (şimdiki veriler önce yedeklenir)
#   okulzili-yonet sifirla            Ayarları ya da her şeyi sıfırla (eskisi yedeklenir)
#   okulzili-yonet baslat | durdur | yeniden-baslat
#   okulzili-yonet otomatik ac|kapat  Bilgisayar açılınca başlasın mı?
#   okulzili-yonet gunluk [SATIR]     Programın kayıt dosyası (son satırlar)
#   okulzili-yonet sistem             Sistem denetimi (ses, tepsi, uyku engeli…)
#   okulzili-yonet temizle            Eski yedekleri, indirilmiş paketleri ve önbellekleri temizle
#   okulzili-yonet kendini-guncelle   Bu aracı en yeni sürümle değiştir
#   Seçenekler: --evet (hiçbir şey sorma, önerileni yap)   --yardim
#
# Ortam: OKULZILI_DEPO (varsayılan PrintGoldenMan/paksoy-okul-zili), OKULZILI_API (GitHub API adresi).

if [ -z "${BASH_VERSION:-}" ]; then exec bash "$0" "$@"; fi
set -u

DEPO="${OKULZILI_DEPO:-PrintGoldenMan/paksoy-okul-zili}"
API="${OKULZILI_API:-https://api.github.com}"
VERI_KOK="${XDG_DATA_HOME:-$HOME/.local/share}"
AYAR_KOK="${XDG_CONFIG_HOME:-$HOME/.config}"
ONBELLEK="${XDG_CACHE_HOME:-$HOME/.cache}/okulzili"
BIN="$HOME/.local/bin"
PROGRAM="$BIN/okulzili"
SURUM_DOSYASI="$BIN/.okulzili.surum"
KUR_KOPYASI="$BIN/.okulzili-kur.sh"        # kur.sh'nin kurulu kopyası (internetsiz kaldırma için)
OTOMATIK="$AYAR_KOK/autostart/okulzili.desktop"
BEKCI="okulzili-bekci"
ESKI_VERI="$HOME/.okul_zili"
if [ -d "$ESKI_VERI" ]; then VERI="$ESKI_VERI"; else VERI="$VERI_KOK/OkulZili"; fi
AYARLAR="$VERI/ayarlar.json"
MIMARI="x86_64"

EVET=0; ARGS=()
for arg in "$@"; do
    case "$arg" in
        --evet|-y) EVET=1 ;;
        --yardim|-h|--help) sed -n '2,24p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) ARGS+=("$arg") ;;
    esac
done
set -- "${ARGS[@]+"${ARGS[@]}"}"
[ -t 0 ] || EVET=1

if [ -t 1 ]; then
    K=$'\e[1;31m'; S=$'\e[1;33m'; Y=$'\e[1;32m'; M=$'\e[1;34m'; D=$'\e[2m'; N=$'\e[0m'
else
    K=""; S=""; Y=""; M=""; D=""; N=""
fi
baslik() { printf '\n%s== %s ==%s\n' "$M" "$1" "$N"; }
iyi()    { printf '  %s✓%s %s\n' "$Y" "$N" "$1"; }
uyari()  { printf '  %s!%s %s\n' "$S" "$N" "$1"; }
hata()   { printf '  %s✗%s %s\n' "$K" "$N" "$1"; }
bilgi()  { printf '    %s\n' "$1"; }
olumcul() { printf '\n%sHata:%s %s\n' "$K" "$N" "$1" >&2; exit 1; }
var() { command -v "$1" >/dev/null 2>&1; }

if [ "${EUID:-$(id -u)}" = 0 ] && [ "${OKULZILI_YONETICI:-0}" != 1 ]; then
    olumcul "okulzili-yonet'i sudo olmadan, kendi kullanıcınızla çalıştırın (program kullanıcıya kurulur)."
fi

evet_mi() {   # evet_mi "Soru" E|H → önerilen yanıt büyük harf; --evet ile önerilen kullanılır
    local cevap
    if [ "$EVET" = 1 ]; then [ "${2:-E}" = E ]; return; fi
    if [ "${2:-E}" = E ]; then printf '%s [E/h] ' "$1"; else printf '%s [e/H] ' "$1"; fi
    read -r cevap || cevap=""
    case "${cevap,,}" in
        "") [ "${2:-E}" = E ] ;;
        e|evet|y|yes) return 0 ;;
        *) return 1 ;;
    esac
}

sec() {   # sec "Soru" "seçenek1" "seçenek2"… → seçilen numara (1…); --evet ile 1
    local soru="$1" i cevap; shift
    if [ "$EVET" = 1 ]; then echo 1; return; fi
    printf '%s\n' "$soru" >&2
    for i in $(seq 1 $#); do printf '  %d) %s\n' "$i" "${!i}" >&2; done
    printf '  Seçiminiz [1]: ' >&2
    read -r cevap || cevap=1
    [[ "$cevap" =~ ^[0-9]+$ ]] && [ "$cevap" -ge 1 ] && [ "$cevap" -le $# ] || cevap=1
    echo "$cevap"
}

surum_buyuk() { [ "$1" != "$2" ] && [ "$(printf '%s\n%s\n' "$1" "$2" | sort -V | tail -n1)" = "$1" ]; }
kurulu_surum() {
    if [ -f "$SURUM_DOSYASI" ]; then tr -d '[:space:]' < "$SURUM_DOSYASI"
    elif [ -x "$PROGRAM" ]; then echo "1.5.0-öncesi"
    fi
}
calisan_pidler() { pgrep -x -u "$(id -u)" okulzili 2>/dev/null || true; }
ayar_degeri() {
    [ -f "$AYARLAR" ] || return 0
    grep -o "\"$1\": *\"[^\"]*\"" "$AYARLAR" 2>/dev/null | head -n1 | sed 's/.*: *"//; s/"$//'
}

# -- GitHub sürümleri ---------------------------------------------------------------------------------
SURUMLER_JSON=""
indir() {   # indir URL HEDEF
    if var curl; then curl -fL --retry 3 --connect-timeout 15 -sS -o "$2" "$1"
    elif var wget; then wget -q --tries=3 -O "$2" "$1"
    else olumcul "curl ya da wget gerekli (sudo apt install curl)"; fi
}
oku() {   # oku URL → standart çıktı
    if var curl; then curl -fL --retry 2 --connect-timeout 15 -sS -H "Accept: application/vnd.github+json" "$1"
    elif var wget; then wget -q -O - --header "Accept: application/vnd.github+json" "$1"
    else olumcul "curl ya da wget gerekli (sudo apt install curl)"; fi
}

surumleri_yukle() {   # sürüm listesi bir kez alınır; alt kabukta değil, komutun başında ana kabukta çağrılır
    [ -n "$SURUMLER_JSON" ] && return 0
    var python3 || olumcul "python3 gerekli (Ubuntu/Lubuntu'da yüklüdür)."
    SURUMLER_JSON="$(oku "$API/repos/$DEPO/releases?per_page=50")" \
        || olumcul "GitHub'a ulaşılamadı. İnternet bağlantısını denetleyin."
}

surumleri_al() {   # yayınlanmış ve Linux paketi olan sürümler: «sürüm<TAB>tarih<TAB>boyut<TAB>adres<TAB>sha256»
    [ -n "$SURUMLER_JSON" ] || olumcul "İç hata: sürüm listesi yüklenmedi."
    printf '%s' "$SURUMLER_JSON" | python3 -c '
import json, sys
arch = sys.argv[1]
for r in json.load(sys.stdin):
    if r.get("draft") or r.get("prerelease"):
        continue
    for a in r.get("assets", []):
        name = a.get("name", "")
        if name.startswith("OkulZili-Linux-" + arch) and name.endswith(".tar.gz"):
            digest = (a.get("digest") or "").replace("sha256:", "")
            print("\t".join([r["tag_name"].lstrip("vV"), (r.get("published_at") or "")[:10],
                             str(a.get("size", 0)), a.get("browser_download_url", ""), digest]))
            break
' "$MIMARI" | sort -t "$(printf '\t')" -k1,1 -V -r
}

en_yeni() { surumleri_al | head -n1; }

surum_satiri() { surumleri_al | awk -F '\t' -v s="$1" '$1 == s'; }

notlari_al() {   # notlari_al SÜRÜM → sürüm notları (markdown)
    printf '%s' "$SURUMLER_JSON" | python3 -c '
import json, sys
for r in json.load(sys.stdin):
    if r["tag_name"].lstrip("vV") == sys.argv[1]:
        print(r.get("body") or "(not yok)")
' "$1"
}

# -- paket indirme ve kur.sh ---------------------------------------------------------------------------
PAKET=""
paketi_indir() {   # paketi_indir SÜRÜM → $PAKET = açılmış paket klasörü
    local satir surum adres ozet arsiv
    satir="$(surum_satiri "$1")"
    [ -n "$satir" ] || olumcul "$1 sürümünün Linux paketi bulunamadı (okulzili-yonet surumler)."
    IFS=$'\t' read -r surum _ _ adres ozet <<< "$satir"
    mkdir -p "$ONBELLEK"
    arsiv="$ONBELLEK/OkulZili-Linux-$MIMARI-$surum.tar.gz"
    if [ -f "$arsiv" ] && [ -n "$ozet" ] && echo "$ozet  $arsiv" | sha256sum -c --quiet 2>/dev/null; then
        iyi "Paket zaten indirilmiş: $arsiv"
    else
        bilgi "İndiriliyor: $adres"
        indir "$adres" "$arsiv.part" || { rm -f "$arsiv.part"; olumcul "Paket indirilemedi."; }
        mv -f "$arsiv.part" "$arsiv"
        if [ -n "$ozet" ]; then
            echo "$ozet  $arsiv" | sha256sum -c --quiet 2>/dev/null \
                || { rm -f "$arsiv"; olumcul "İndirilen paket bozuk (SHA256 tutmuyor); yeniden deneyin."; }
            iyi "Paket doğrulandı (SHA256)"
        fi
    fi
    PAKET="$(mktemp -d "${TMPDIR:-/tmp}/okulzili-paket.XXXXXX")"
    tar -xzf "$arsiv" -C "$PAKET" --strip-components=1 || olumcul "Paket açılamadı."
    [ -f "$PAKET/kur.sh" ] || olumcul "Pakette kur.sh yok."
    # yalnızca son iki paket tutulur
    ls -1t "$ONBELLEK"/OkulZili-Linux-*.tar.gz 2>/dev/null | tail -n +3 | xargs -r rm -f
}
temizle_paket() { [ -n "$PAKET" ] && rm -rf "$PAKET"; PAKET=""; }
trap temizle_paket EXIT

kur_sh() {   # kur_sh BETİK [SEÇENEK…]: kur.sh'yi çalıştırır; --evet ve (root ise) --yonetici-olarak aktarılır
    local betik="$1"; shift
    local ek=()
    [ "$EVET" = 1 ] && ek+=(--evet)
    [ "${EUID:-$(id -u)}" = 0 ] && ek+=(--yonetici-olarak)
    bash "$betik" "${ek[@]+"${ek[@]}"}" "$@"
}

# -- komutlar ------------------------------------------------------------------------------------------
durum() {
    baslik "Okul Zili"
    local kurulu; kurulu="$(kurulu_surum)"
    if [ -n "$kurulu" ]; then iyi "Kurulu sürüm: $kurulu ($PROGRAM)"
    else bilgi "Program kurulu değil."; fi
    local pidler; pidler="$(calisan_pidler)"
    if [ -n "$pidler" ]; then iyi "Program açık (süreç: $(echo $pidler))"
    elif [ -n "$kurulu" ]; then uyari "Program şu an kapalı: ziller çalmaz (okulzili-yonet baslat)"; fi
    if [ -f "$OTOMATIK" ]; then iyi "Bilgisayar açılınca başlar"; elif [ -n "$kurulu" ]; then
        uyari "Otomatik başlatma kapalı (okulzili-yonet otomatik ac)"; fi
    if var systemctl && systemctl --user is-enabled --quiet "$BEKCI.timer" 2>/dev/null; then
        iyi "Kapanırsa 5 dakika içinde yeniden açılır (bekçi)"; fi
    if [ -f "$AYARLAR" ]; then
        local okul n=0
        okul="$(ayar_degeri school_name)"
        [ -d "$VERI/kutuphane" ] && n="$(find "$VERI/kutuphane" -maxdepth 1 -name '*.opus' 2>/dev/null | wc -l)"
        iyi "Veriler: $VERI (${okul:-okul adı yok} · $n ses · $(du -sh "$VERI" 2>/dev/null | cut -f1))"
    fi
}

denetle() {
    surumleri_yukle
    local kurulu son surum tarih
    kurulu="$(kurulu_surum)"
    son="$(en_yeni)"
    [ -n "$son" ] || olumcul "Yayınlanmış Linux sürümü bulunamadı."
    IFS=$'\t' read -r surum tarih _ <<< "$son"
    baslik "Sürüm denetimi"
    bilgi "En yeni Linux sürümü: $surum ($tarih)"
    if [ -z "$kurulu" ]; then
        uyari "Program kurulu değil (okulzili-yonet kur)"; return 2
    elif [ "$kurulu" = "1.5.0-öncesi" ] || surum_buyuk "$surum" "$kurulu"; then
        uyari "Güncelleme var: $kurulu → $surum (okulzili-yonet guncelle)"; return 1
    else
        iyi "Güncel ($kurulu)"; return 0
    fi
}

guncelle() {
    surumleri_yukle
    local kurulu son surum
    kurulu="$(kurulu_surum)"
    son="$(en_yeni)"; [ -n "$son" ] || olumcul "Yayınlanmış Linux sürümü bulunamadı."
    surum="${son%%$'\t'*}"
    if [ -n "$kurulu" ] && [ "$kurulu" != "1.5.0-öncesi" ] && ! surum_buyuk "$surum" "$kurulu"; then
        iyi "Zaten en yeni sürüm kurulu ($kurulu)."
        evet_mi "  Yine de yeniden kurulsun mu?" H || return 0
    fi
    kur "$surum"
}

kur() {   # kur [SÜRÜM]
    surumleri_yukle
    local surum="${1:-}" kurulu
    [ -n "$surum" ] || surum="$(en_yeni | cut -f1)"
    [ -n "$surum" ] || olumcul "Yayınlanmış Linux sürümü bulunamadı."
    kurulu="$(kurulu_surum)"
    baslik "Kurulum: ${kurulu:-yok} → $surum"
    if [ -n "$kurulu" ] && [ "$kurulu" != "1.5.0-öncesi" ] && surum_buyuk "$kurulu" "$surum"; then
        uyari "Kurulu sürüm ($kurulu) daha yeni. Eski sürüme dönmek, yeni ayarları tanımayabilir."
        evet_mi "  Yine de $surum kurulsun mu?" H || return 0
    fi
    local veri_secimi=(--koru)
    if [ -f "$AYARLAR" ] && [ "$EVET" = 0 ]; then
        case "$(sec "Ayarlar ve sesler ne olsun?" "Koru (önerilen)" \
                 "Yalnızca ayarları sıfırla (sesler kalır, eski ayarlar yedeklenir)" \
                 "Her şeyi sıfırla (eski klasör yedek olarak saklanır)")" in
            2) veri_secimi=(--sifirla-ayarlar) ;;
            3) veri_secimi=(--sifirla-hepsi) ;;
        esac
    fi
    paketi_indir "$surum"
    kur_sh "$PAKET/kur.sh" "${veri_secimi[@]+"${veri_secimi[@]}"}"
    # Bu araç ve kur.sh'nin kopyası da yenilenir (kur.sh yeni sürümde kendisi de kurar).
    [ -f "$PAKET/okulzili-yonet.sh" ] && install -m 755 "$PAKET/okulzili-yonet.sh" "$BIN/okulzili-yonet" 2>/dev/null
    temizle_paket
}

kaldir() {
    baslik "Kaldırma"
    local kurulu; kurulu="$(kurulu_surum)"
    if [ -z "$kurulu" ] && [ ! -d "$VERI" ]; then bilgi "Okul Zili kurulu değil."; return 0; fi
    bilgi "Kurulu sürüm: ${kurulu:-yok} · veriler: $VERI"
    evet_mi "  Okul Zili kaldırılsın mı?" E || { bilgi "Vazgeçildi."; return 0; }
    local sil=()
    if [ -d "$VERI" ]; then
        case "$(sec "Ayarlar, ders saatleri ve sesler ne olsun?" \
                 "Kalsın (yeniden kurulursa kaldığı yerden devam eder) (önerilen)" \
                 "Önce yedek alınsın, sonra silinsin" \
                 "Silinsin (geri alınamaz)")" in
            2) yedekle "" && sil=(--verileri-de-sil) ;;
            3) evet_mi "  Bütün ayarlar ve sesler kalıcı olarak silinecek. Emin misiniz?" H && sil=(--verileri-de-sil) ;;
        esac
    fi
    local betik="$KUR_KOPYASI"
    if [ ! -f "$betik" ]; then
        uyari "Kurulum betiğinin kopyası yok; en yeni paketten alınıyor."
        surumleri_yukle
        paketi_indir "$(en_yeni | cut -f1)"; betik="$PAKET/kur.sh"
    fi
    local ek=(--kaldir --evet "${sil[@]+"${sil[@]}"}")
    [ "${EUID:-$(id -u)}" = 0 ] && ek+=(--yonetici-olarak)
    bash "$betik" "${ek[@]}"   # okulzili-yonet de kaldırılır
    temizle_paket
}

surumler() {
    surumleri_yukle
    local kurulu satir surum tarih boyut
    kurulu="$(kurulu_surum)"
    baslik "Yayınlanmış Linux sürümleri"
    while IFS=$'\t' read -r surum tarih boyut _; do
        [ -n "$surum" ] || continue
        satir="  $surum  $D$tarih  $((boyut / 1048576)) MB$N"
        [ "$surum" = "$kurulu" ] && satir="$satir  $Y← kurulu$N"
        printf '%s\n' "$satir"
    done < <(surumleri_al)
}

notlar() {
    surumleri_yukle
    local surum="${1:-}"
    [ -n "$surum" ] || surum="$(en_yeni | cut -f1)"
    [ -n "$(surum_satiri "$surum")" ] || olumcul "$surum sürümü bulunamadı."
    baslik "$surum sürüm notları"
    notlari_al "$surum" | sed -n '/^### Bu sürümde yeni/,/^### [0-9]/p' | sed '$d' | grep -v '^$' \
        || notlari_al "$surum"
}

yedekle() {   # yedekle [DOSYA]
    [ -d "$VERI" ] || { uyari "Yedeklenecek veri yok ($VERI)."; return 1; }
    local hedef="${1:-}"
    [ -n "$hedef" ] || hedef="$HOME/OkulZili-yedek-$(date +%Y%m%d-%H%M%S).tar.gz"
    tar -czf "$hedef" -C "$(dirname "$VERI")" --exclude="$(basename "$VERI")/anons_onbellek" \
        --exclude="$(basename "$VERI")/ses_testi" --exclude="$(basename "$VERI")/gomulu" \
        --exclude="$(basename "$VERI")/araclar" --exclude="$(basename "$VERI")/calisiyor.lock" \
        "$(basename "$VERI")" || { hata "Yedek alınamadı."; return 1; }
    iyi "Yedek: $hedef ($(du -h "$hedef" | cut -f1))"
}

durdur() {
    local pidler; pidler="$(calisan_pidler)"
    [ -n "$pidler" ] || { bilgi "Program zaten kapalı."; return 0; }
    # Bekçi bilerek kapatılan programı yeniden açmasın (programın «Programı kapat» düğmesiyle aynı işaret)
    mkdir -p "$VERI" && date '+%Y-%m-%d %H:%M' > "$VERI/kullanici_kapatti"
    kill -TERM $pidler 2>/dev/null || true
    local _
    for _ in $(seq 1 20); do [ -z "$(calisan_pidler)" ] && break; sleep 0.5; done
    pidler="$(calisan_pidler)"; [ -n "$pidler" ] && kill -KILL $pidler 2>/dev/null
    iyi "Program kapatıldı (ziller çalmaz)."
}

baslat() {
    [ -x "$PROGRAM" ] || olumcul "Program kurulu değil (okulzili-yonet kur)."
    if [ -n "$(calisan_pidler)" ]; then bilgi "Program zaten açık."; return 0; fi
    rm -f "$VERI/kullanici_kapatti"
    nohup "$PROGRAM" "${1:-}" >/dev/null 2>&1 &
    disown 2>/dev/null || true
    iyi "Program açılıyor."
}

geri_yukle() {   # geri_yukle DOSYA
    local dosya="${1:-}"
    [ -f "$dosya" ] || olumcul "Yedek dosyası bulunamadı: ${dosya:-(verilmedi)}"
    tar -tzf "$dosya" 2>/dev/null | grep -q '/ayarlar.json$' || olumcul "Bu dosya bir Okul Zili yedeği değil."
    evet_mi "  Şimdiki ayarlar ve sesler bu yedekle değiştirilsin mi? (önce şimdikiler yedeklenir)" E || return 0
    local acikti=""; [ -n "$(calisan_pidler)" ] && acikti=1
    durdur
    [ -d "$VERI" ] && { yedekle "" || return 1; mv "$VERI" "$VERI.geri-yukleme-oncesi-$(date +%Y%m%d-%H%M%S)"; }
    mkdir -p "$VERI"
    tar -xzf "$dosya" -C "$VERI" --strip-components=1 || olumcul "Yedek açılamadı."
    iyi "Yedek geri yüklendi: $VERI"
    [ -n "$acikti" ] && baslat
}

sifirla() {
    [ -d "$VERI" ] || { bilgi "Sıfırlanacak veri yok."; return 0; }
    local secim; secim="$(sec "Ne sıfırlansın?" "Vazgeç" \
        "Yalnızca ayarlar (ders saatleri, tatiller…; sesler kalır)" "Her şey (ayarlar, sesler, önbellek)")"
    [ "$secim" = 1 ] && { bilgi "Vazgeçildi."; return 0; }
    local acikti=""; [ -n "$(calisan_pidler)" ] && acikti=1
    durdur
    if [ "$secim" = 2 ]; then
        mkdir -p "$VERI/yedekler"
        [ -f "$AYARLAR" ] && cp -p "$AYARLAR" "$VERI/yedekler/ayarlar-sifirlama-$(date +%Y%m%d-%H%M%S).json"
        rm -f "$AYARLAR" "$AYARLAR.bak"
        iyi "Ayarlar sıfırlandı (eskisi $VERI/yedekler içinde); açılışta kurulum sihirbazı başlar."
    else
        local yedek; yedek="$VERI.yedek-$(date +%Y%m%d-%H%M%S)"
        mv "$VERI" "$yedek" && iyi "Her şey sıfırlandı; eskisi saklandı: $yedek"
    fi
    [ -n "$acikti" ] && baslat
}

otomatik() {
    case "${1:-}" in
        ac)
            [ -x "$PROGRAM" ] || olumcul "Program kurulu değil."
            mkdir -p "$(dirname "$OTOMATIK")"
            printf '%s\n' "[Desktop Entry]" "Type=Application" "Name=Okul Zili" \
                "Comment=Okullar için otomatik zil programı" "Exec=\"$PROGRAM\" --oz-arka-plan" "Icon=okulzili" \
                "Terminal=false" "X-GNOME-Autostart-enabled=true" "X-GNOME-Autostart-Delay=5" > "$OTOMATIK"
            iyi "Bilgisayar açılınca başlar (pencere açılmadan, simge olarak)." ;;
        kapat) rm -f "$OTOMATIK"; iyi "Otomatik başlatma kapatıldı." ;;
        *) if [ -f "$OTOMATIK" ]; then iyi "Otomatik başlatma açık"; else bilgi "Otomatik başlatma kapalı"; fi
           bilgi "Değiştirmek için: okulzili-yonet otomatik ac | kapat" ;;
    esac
}

gunluk() {
    local log="$VERI/kayit.log"
    [ -f "$log" ] || { bilgi "Kayıt dosyası yok ($log)."; return 0; }
    tail -n "${1:-40}" "$log"
}

sistem() {
    if [ -f "$KUR_KOPYASI" ]; then EVET=1 kur_sh "$KUR_KOPYASI" --denetle; return; fi
    surumleri_yukle
    paketi_indir "$(en_yeni | cut -f1)"
    EVET=1 kur_sh "$PAKET/kur.sh" --denetle
    temizle_paket
}

temizle() {
    baslik "Temizlik"
    local n
    n="$(ls -1 "$VERI"/yedekler/ayarlar-*.json 2>/dev/null | wc -l)"
    if [ "$n" -gt 3 ] && evet_mi "  $n ayar yedeği var; en yeni 3'ü dışındakiler silinsin mi?" E; then
        ls -1t "$VERI"/yedekler/ayarlar-*.json | tail -n +4 | xargs -r rm -f && iyi "Eski ayar yedekleri silindi."
    fi
    for d in "$VERI".yedek-* "$VERI".geri-yukleme-oncesi-*; do
        [ -d "$d" ] || continue
        evet_mi "  Eski veri klasörü silinsin mi: $d ($(du -sh "$d" | cut -f1))?" H && rm -rf "$d" && iyi "Silindi: $d"
    done
    if [ -d "$ONBELLEK" ] && evet_mi "  İndirilmiş paketler silinsin mi? ($(du -sh "$ONBELLEK" | cut -f1))" E; then
        rm -rf "$ONBELLEK" && iyi "İndirilmiş paketler silindi."
    fi
    if [ -d "$VERI/anons_onbellek" ] && evet_mi "  Anons önbelleği silinsin mi? (gerektiğinde yeniden hazırlanır)" H; then
        rm -rf "$VERI/anons_onbellek" && iyi "Anons önbelleği silindi."
    fi
}

kendini_guncelle() {
    surumleri_yukle
    paketi_indir "$(en_yeni | cut -f1)"
    [ -f "$PAKET/okulzili-yonet.sh" ] || olumcul "Pakette okulzili-yonet.sh yok."
    mkdir -p "$BIN"
    install -m 755 "$PAKET/okulzili-yonet.sh" "$BIN/okulzili-yonet" && iyi "okulzili-yonet güncellendi: $BIN/okulzili-yonet"
    temizle_paket
}

menu() {
    while true; do
        durum
        local secim
        secim="$(sec $'\nNe yapmak istiyorsunuz?' "Yeni sürüm var mı? (denetle)" "Güncelle" "Kur / yeniden kur / sürüm seç" \
            "Programı başlat" "Programı durdur" "Yedek al" "Yedekten geri yükle" "Ayarları ya da her şeyi sıfırla" \
            "Otomatik başlatmayı aç/kapat" "Kayıtları göster" "Sistem denetimi" "Temizlik" "Kaldır" "Çık")"
        case "$secim" in
            1) denetle ;;
            2) guncelle ;;
            3) surumler; printf '  Kurulacak sürüm (boş = en yeni): '; read -r s || s=""; kur "$s" ;;
            4) baslat ;;
            5) evet_mi "  Program kapatılırsa ziller ÇALMAZ. Kapatılsın mı?" H && durdur ;;
            6) yedekle "" ;;
            7) printf '  Yedek dosyası: '; read -r f || f=""; geri_yukle "$f" ;;
            8) sifirla ;;
            9) if [ -f "$OTOMATIK" ]; then otomatik kapat; else otomatik ac; fi ;;
            10) gunluk 40 ;;
            11) sistem ;;
            12) temizle ;;
            13) kaldir; return ;;
            *) return ;;
        esac
        [ "$EVET" = 1 ] && return
        printf '\n%s(devam etmek için Enter)%s' "$D" "$N"; read -r _ || return
    done
}

komut="${1:-}"; [ $# -gt 0 ] && shift
case "$komut" in
    "") if [ -t 0 ]; then menu; else durum; fi ;;
    durum) durum ;;
    denetle) denetle ;;
    guncelle) guncelle ;;
    kur) kur "${1:-}" ;;
    kaldir) kaldir ;;
    surumler) surumler ;;
    notlar) notlar "${1:-}" ;;
    yedekle) yedekle "${1:-}" ;;
    geri-yukle) geri_yukle "${1:-}" ;;
    sifirla) sifirla ;;
    baslat) baslat ;;
    durdur) durdur ;;
    yeniden-baslat) durdur; baslat ;;
    otomatik) otomatik "${1:-}" ;;
    gunluk) gunluk "${1:-40}" ;;
    sistem) sistem ;;
    temizle) temizle ;;
    kendini-guncelle) kendini_guncelle ;;
    *) echo "Bilinmeyen komut: $komut (yardım: okulzili-yonet --yardim)" >&2; exit 2 ;;
esac
