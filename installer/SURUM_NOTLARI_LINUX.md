## Okul Zili 1.6.3 – yalnızca Linux

Bu sürüm **yalnızca Linux** içindir (Lubuntu, Ubuntu, Mint…). Windows'ta değişiklik yok: Windows için en son sürüm
**[1.6.0](https://github.com/PrintGoldenMan/paksoy-okul-zili/releases/tag/v1.6.0)**'dır; Windows'taki programlar bu sürümü önermez.

### Tek komutla kurulum (paketi indirmeden)
Bir uçbirim (terminal) açıp şunu yapıştırın (yönetici izni gerekmez):

```sh
curl -fsSL https://raw.githubusercontent.com/PrintGoldenMan/paksoy-okul-zili/HEAD/installer/linux/okulzili-yonet.sh | bash
```

`curl` yoksa: `wget -qO- https://raw.githubusercontent.com/PrintGoldenMan/paksoy-okul-zili/HEAD/installer/linux/okulzili-yonet.sh | bash`

Betik en yeni Linux sürümünü indirir, SHA256 ile doğrular ve kurar; program kuruluysa günceller (ayarlar ve sesler
korunur). Sonunda **«Yeni sürümler kendiliğinden kurulsun mu?»** diye sorar.

### Bu sürümde yeni: otomatik güncelleme
- Açıksa bilgisayar açıldıktan 15 dakika sonra ve 6 saatte bir yeni sürüme bakılır; varsa kendiliğinden kurulur.
- **Zil, tören (İstiklal Marşı) ya da anons çalarken beklenir.** Yeni sürüm program açıkken indirilir; program
  yalnızca birkaç saniyeliğine kapanıp yeni sürümle yeniden açılır.
- Açmak / kapatmak: `okulzili-yonet otomatik-guncelleme ac | kapat` (menüde de var).
- Kayıtlar: `~/.local/share/OkulZili/otomatik-guncelleme.log` · durum: `okulzili-yonet durum`
- Kaldırınca zamanlayıcı da silinir.

Bu sayfadaki **okulzili-yonet.sh** aynı betiktir: indirip `bash okulzili-yonet.sh` yazmak da olur.

### Zaten kuruluysa
`okulzili-yonet guncelle`, programdaki **«Güncelleme var»** düğmesi ya da yukarıdaki tek komut.

Önceki sürümler: [1.6.2](https://github.com/PrintGoldenMan/paksoy-okul-zili/releases/tag/v1.6.2) (yeni İstiklal Marşı kaydı) ·
[1.6.1](https://github.com/PrintGoldenMan/paksoy-okul-zili/releases/tag/v1.6.1) (`okulzili-yonet`) ·
[1.6.0](https://github.com/PrintGoldenMan/paksoy-okul-zili/releases/tag/v1.6.0) (Ses Testi).
