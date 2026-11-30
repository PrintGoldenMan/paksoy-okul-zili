## Okul Zili 1.6.1 – yalnızca Linux

Bu sürüm **yalnızca Linux** içindir (Lubuntu, Ubuntu, Mint…). Windows'ta değişiklik yok: Windows için en son sürüm
**[1.6.0](https://github.com/PrintGoldenMan/paksoy-okul-zili/releases/tag/v1.6.0)**'dır; Windows'taki programlar bu sürümü önermez.

### Kurulum / güncelleme
**OkulZili-Linux-x86_64-1.6.1.tar.gz** dosyasını indirip açın; klasörde bir uçbirim açıp şunu yazın (yönetici izni
gerekmez; eski sürüm varsa ayarlar ve sesler korunarak, önce yedeklenerek güncellenir):

```sh
bash kur.sh
```

### Bu sürümde yeni: `okulzili-yonet`
Kurulumla birlikte uçbirimden yönetim aracı **`okulzili-yonet`** da kurulur. Bundan sonra paketi elle indirmeniz
gerekmez: kurulu sürümü GitHub'daki en yeni sürümle karşılaştırır, paketi indirip SHA256 ile doğrular ve kurar.
Yalnızca `okulzili-yonet` yazılırsa ne yapmak istediğinizi bir menüden sorar.

```sh
okulzili-yonet                 # menü
okulzili-yonet durum           # kurulu sürüm, en yeni sürüm, program açık mı, veri klasörü
okulzili-yonet denetle         # yeni sürüm var mı?
okulzili-yonet guncelle        # en yeni sürüme güncelle (ayarlar korunur; açık program yeniden açılır)
okulzili-yonet kur 1.6.0       # belirli bir sürümü kur / eski sürüme dön
okulzili-yonet kaldir          # kaldır: ayarlar ve sesler kalsın mı / yedeklenip silinsin mi / silinsin mi?
okulzili-yonet yedekle         # ayarlar + sesler → ~/OkulZili-yedek-….tar.gz
okulzili-yonet geri-yukle DOSYA
okulzili-yonet sifirla         # ayarları ya da her şeyi sıfırla (eskisi kenara alınır, silinmez)
okulzili-yonet baslat | durdur | yeniden-baslat
okulzili-yonet otomatik ac|kapat
okulzili-yonet surumler | notlar | gunluk | sistem | temizle | kendini-guncelle
okulzili-yonet guncelle --evet # hiçbir şey sormadan
```

İlk kurulumdan sonra komut bulunamazsa oturumu kapatıp açın ya da `~/.local/bin/okulzili-yonet` yazın.

### Diğer değişiklikler
- Program yeni sürümü ararken bu bilgisayar için dosyası olan en yeni sürüme bakar. Böylece yalnızca Linux için
  yayınlanan sürümler Linux'ta görünür, Windows'ta önerilmez. (1.6.0'daki «Güncelleme var» düğmesi bu sürümü
  göremez; 1.6.0'dan güncellemek için paketteki `bash kur.sh` komutunu kullanın.)
- `kur.sh --koru`: ayarları sormadan korur.

1.6.0'daki yenilikler (Ses Testi ve diğerleri) için: [1.6.0 sürüm notları](https://github.com/PrintGoldenMan/paksoy-okul-zili/releases/tag/v1.6.0).
