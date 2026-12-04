# Yılbaşı Ağacı

Windows masaüstünde duran, animasyonlu ve özelleştirilebilir bir yılbaşı ağacı. Yanında
kendi yüzünüzü koyabileceğiniz, koşup dans eden ve konfeti patlatan bir yılbaşı cini var.

![Genel görünüm](ekran_goruntuleri/genel.png)

![Cinin hareketleri](ekran_goruntuleri/hareket.gif)

## Özellikler

- **Masaüstünde durur:** Ağaç pencerelerin arkasında kalır, çalıştığınız uygulamaların önüne geçmez.
  Masaüstüne döndüğünüzde görünür olur. İsterseniz her şeyin üstüne de çıkarabilirsiniz.
- **Ağaç:** 5 dal rengi (klasik yeşil, mavi ladin, karlı çam, beyaz, pembe), 4 süs teması
  (kırmızı-altın, gümüş-mavi, rengârenk, aşk), 4 süs yoğunluğu.
- **Işıklar:** Teker teker yanıp sönen sıcak beyaz ya da rengârenk ışıklar.
- **Ekstralar:** Çoraplar, baston şekerler, kalpli süsler, hediye paketleri.
- **Efektler:** Kar yağışı, ateş böcekleri, parıltılar.
- **Yılbaşı cini:** 5 saç modeli x 6 saç rengi = 30 farklı cin. Koşma, dans ve zıplama
  hareketleri; zıplarken ellerinden konfeti patlar.
- **Kendi yüzünüz:** Bir fotoğraf seçin; yüzünüz otomatik bulunur, cinin ten rengine ve
  ışığına uydurularak yerleştirilir.
- **Geri sayım:** Yılbaşına kalan gün sayısı.
- **Boyut:** Hazır boyutlar, kaydırma çubuğuyla özel boyut ya da Ctrl + fare tekerleği.
- **Kayıtlı görünümler:** Beğendiğiniz görünümü isimle kaydedin, sonra tek tıkla geri dönün.
  Son 30 değişikliği geri alabilirsiniz.
- Bütün seçimler otomatik kaydedilir; bilgisayarı açınca otomatik başlatılabilir.

![Ağaç renkleri](ekran_goruntuleri/agac_renkleri.png)

![Cin çeşitleri](ekran_goruntuleri/cin_cesitleri.png)

## Kurulum

1. Sağ üstteki **Code → Download ZIP** ile projeyi indirin.
2. ZIP'e sağ tıklayıp **Tümünü ayıkla** deyin. (ZIP'in içinden doğrudan çalıştırmayın.)
3. Çıkan klasördeki **`Agaci Baslat.bat`** dosyasına çift tıklayın.

Ek bir program kurmanız gerekmez; Windows'ta zaten bulunan PowerShell ve .NET kullanılır.

**Gereksinimler:** Windows 10 (1809 ve sonrası) ya da Windows 11.

## Kullanım

| İşlem | Nasıl |
| --- | --- |
| Taşımak | Ağaca sol tıklayıp sürükleyin |
| Bütün seçenekler | Ağaca sağ tıklayın |
| Boyutu değiştirmek | Ctrl'ye basılı tutup fare tekerleğini çevirin |
| Kapatmak | Sağ tık → Ağacı kapat |

### Kendi yüzünüzü cine koymak

1. Sağ tık → **Yılbaşı cini → Fotoğraf seç (yüzünü cine koy)...**
2. Yüzünüzün net ve önden göründüğü bir fotoğraf seçin (JPG ya da PNG).
3. Yüz biraz kaymışsa **Yüzün yerini ayarla...** penceresinden konumunu, büyüklüğünü ve
   yönünü düzeltebilirsiniz.

En iyi sonuç için: kameraya düz bakan, eşit ışıklı, saçın alnı ve yanakları kapatmadığı,
gözlüksüz bir fotoğraf kullanın.

**Gizlilik:** Fotoğrafınız yalnızca kendi bilgisayarınızda işlenir, hiçbir yere gönderilmez.
Ayarlar ve işlenmiş yüz `%APPDATA%\YilbasiAgaci` klasöründe saklanır.

## Sık karşılaşılan durumlar

- **"Windows bilgisayarınızı korudu" uyarısı:** Program imzasız olduğu için çıkar.
  **Ek bilgi → Yine de çalıştır** deyin.
- **Antivirüs uyarısı:** Program PowerShell'i görünmez pencerede çalıştırdığı için bazı
  antivirüsler uyarı verebilir. Kodun tamamı bu depoda açıktır. Eski sürümlerin
  "Bilgisayar açılınca başlat" kısayolu (`Yilbasi Agaci.lnk`) bazı antivirüslerce zararlı
  sanılabiliyordu; güncel sürümde kısayol yalnızca `Agaci Baslat.bat` dosyasını açar.
  Eski kısayolu silip seçeneği yeniden açmanız yeterlidir.
- **Ağaç açılmıyor:** ZIP'i klasöre çıkardığınızdan ve `gorseller` klasörünün
  `Agaci Baslat.bat` ile aynı yerde olduğundan emin olun.
- **Fotoğrafta yüz bulunamadı:** Yüzün daha büyük ve önden göründüğü bir fotoğraf deneyin.
  iPhone'un HEIC biçimi desteklenmez; JPG'ye çevirin.

## Proje yapısı

```
Agaci Baslat.bat        Programı PowerShell penceresi göstermeden başlatır
src/
  Ana.ps1               Giriş noktası: modülleri yükler, pencereyi açar
  Yerel.ps1             Ağacı masaüstünde tutan Windows API sınıfı (C#)
  Ayarlar.ps1           Varsayılanlar, kayıt dosyası, kayıtlı görünümler, geri alma
  Yardimcilar.ps1       Renk, fırça, animasyon ve görsel yükleme yardımcıları
  Agac.ps1              Pencere ve ağacın katmanları
  Cin.ps1               Yılbaşı cininin katmanları
  Efektler.ps1          Parıltı, geri sayım, konfeti, kar, ateş böcekleri
  Uygulama.ps1          Seçimlerin ekrana uygulanması, boyut penceresi
  Yuz.ps1               Fotoğraf seçme, yüz algılama, yüz ayar penceresi
  yuz.cs                Fotoğraftaki yüzü cine uyduran görüntü işleme kodu (C#)
  Menu.ps1              Sağ tık menüsü, sürükleme, Ctrl + tekerlek
  Animasyon.ps1         Animasyon döngüsü
gorseller/              Programın kullandığı görseller
araclar/                Görselleri üreten Python araçları
ekran_goruntuleri/      README görselleri
```

## Görselleri yeniden üretmek

`araclar` klasöründeki Python araçları bütün görselleri sıfırdan üretir (Python 3.10+):

```
pip install -r araclar/requirements.txt
python araclar/agac_gorselleri.py                 # ağaç, süsler, ışık konumları
python araclar/cin_setini_bol.py cin_seti.png     # cin setini katmanlara böler
python araclar/sikistir.py                        # görselleri küçültür
```

`cin_setini_bol.py`, 5 satır (saç modeli) x 6 sütun (saç rengi) halinde, şeffaf arka planlı
ve bütün cinlerin aynı pozda olduğu tek bir görseli bekler.

## Görsel kaynakları

- **Ağaç, süsler, ışıklar, hediyeler, yıldız:** `araclar/agac_gorselleri.py` ile kodla üretildi.
- **Yılbaşı cini:** Temel cin görseli [CleanPNG](https://www.cleanpng.com/png-cartoon-girl-red-and-green-outfit-bell-green-skirt-uxbijm/)
  sitesinden alındı. 30 saç modeli ve rengi varyasyonu bu görselden **Google Gemini** ile üretildi.

Cin görsellerinin hakları ilgili sahiplerine aittir ve bu projenin MIT lisansı kapsamında değildir.
Bir hak sahibi olarak görselin kaldırılmasını istiyorsanız lütfen bir issue açın.

## Lisans

Kod [MIT lisansı](LICENSE) ile dağıtılmaktadır.
