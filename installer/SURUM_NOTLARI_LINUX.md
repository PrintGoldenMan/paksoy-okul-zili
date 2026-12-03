## Okul Zili 1.6.2 – yalnızca Linux

Bu sürüm **yalnızca Linux** içindir (Lubuntu, Ubuntu, Mint…). Windows'ta değişiklik yok: Windows için en son sürüm
**[1.6.0](https://github.com/PrintGoldenMan/paksoy-okul-zili/releases/tag/v1.6.0)**'dır; Windows'taki programlar bu sürümü önermez.

### Bu sürümde yeni
- **İstiklal Marşı** düğmesinin programla gelen kaydı yenilendi (yaklaşık 65 saniye). Ayarlar → Zil Sesleri → Tören Sesleri bölümünden
  başka bir kayıt seçmediyseniz yeni kayıt kendiliğinden kullanılır; ek zillerde seçili «İstiklal Marşı» da yenisini
  çalar. «Saygı Duruşu + İstiklal Marşı» ve zil sesi değişmedi.

### Güncelleme
- **1.6.1 kuruluysa:** uçbirimde

  ```sh
  okulzili-yonet guncelle
  ```

  ya da programdaki **«Güncelleme var»** düğmesi. Ayarlar ve sesler korunur.
- **1.6.0 ya da daha eskisi kuruluysa / ilk kurulum:** **OkulZili-Linux-x86_64-1.6.2.tar.gz** dosyasını indirip açın;
  klasörde bir uçbirim açıp şunu yazın (yönetici izni gerekmez; eski sürüm varsa ayarlar ve sesler korunarak, önce
  yedeklenerek güncellenir):

  ```sh
  bash kur.sh
  ```

  Uçbirimden tek seferde:

  ```sh
  curl -L https://github.com/PrintGoldenMan/paksoy-okul-zili/releases/download/v1.6.2/OkulZili-Linux-x86_64-1.6.2.tar.gz | tar xz && bash OkulZili-Linux-1.6.2/kur.sh
  ```

Uçbirimden yönetim aracı `okulzili-yonet` için: [1.6.1 sürüm notları](https://github.com/PrintGoldenMan/paksoy-okul-zili/releases/tag/v1.6.1).
1.6.0'daki yenilikler (Ses Testi ve diğerleri) için: [1.6.0 sürüm notları](https://github.com/PrintGoldenMan/paksoy-okul-zili/releases/tag/v1.6.0).
