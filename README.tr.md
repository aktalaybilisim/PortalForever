<p align="center"><img src="media/PortalForever_logo.png" width="320" alt="Portal Forever"></p>

# Portal Forever

[English](README.md) | **Türkçe**

World of Warcraft için büyücü dükkânı. Portal Forever şehir sohbetinde portal, su, yemek
ya da kutu açma isteyenleri yakalar. Onları hemen davet eder, fısıldar ve trade penceresini doldurur. Her tipi kaydeder.
Tek bir buton (ya da tek bir tuş) her zaman sıradaki işi yapar: doğru portalı açar, büyüyle su ve yemek yapar,
trade açar ya da scroll kullanır.

**[Etkileşimli kılavuzu aç](https://aktalaybilisim.github.io/PortalForever/tr/)**: bir satışı baştan sona adım adım dene; çalışma şeması,
davet kuralları, bütün tıklamalar ve komutlar tek sayfada.

**Üç oyunla da uyumlu:**

| Oyun | İstemci | İndirilecek dosya |
|---|---|---|
| **WoW Forever** | 1.60 (arayüz 16001) | `PortalForever-<sürüm>.zip` |
| **WoW Classic Era** | 1.15 (arayüz 11509) | `PortalForever-<sürüm>.zip` |
| **Retail WoW** (Midnight) | 12.x (arayüz 120107) | `PortalForever-<sürüm>.zip`, bkz. [Retail](#retail-midnight) |

Sürüm 0.5.17. Her şey oyunun içinde çalışır. Masaüstü programı yoktur, internete hiçbir şey gitmez.

---

## İçindekiler

1. [Özellikler](#özellikler)
2. [Kurulum](#kurulum)
3. [Hızlı başlangıç](#hızlı-başlangıç)
4. [Satış süreci adım adım](#satış-süreci-adım-adım)
5. [Hizmetler](#hizmetler)
6. [Çubuk](#çubuk)
7. [Ana pencere](#ana-pencere)
8. [Reklam](#reklam)
9. [Komutlar](#komutlar)
10. [Ayarlar](#ayarlar)
11. [Mesaj şablonları](#mesaj-şablonları)
12. [Oyunun izin vermedikleri](#oyunun-izin-vermedikleri)
13. [Sorun giderme](#sorun-giderme)
14. [Retail (Midnight)](#retail-midnight)
15. [Geliştiriciler için](#geliştiriciler-için)

---

## Özellikler

- **İstekleri yakalar.** Trade, General, Services / LookingForGroup / World, Say / Yell, fısıltı ve grup sohbetini
  okur: "WTB port to Org", "LF mage water", "need a portal to UC?", "stuck no hs", "LF lockpick"…
  Reklamları, grup aramalarını ve warlock summon isteklerini atlar. Açamadığınız şehirleri de atlar; örneğin Horde
  büyücüsüyseniz Alliance şehirlerini.
- **Anında davet.** İstek görülür görülmez davet edilir; tek bir fısıltı oyuncuya şehri, fiyatı ve yerinizi
  söyler. Oyuncu şehir söylemediyse fısıltı nereye gitmek istediğini sorar. Ayarlar'daki
  tek seçimle bunu değiştirebilirsiniz: oyuncunun sizin şehrinizde olup olmadığı önce fısıltıyla sorulur, /who ile
  bakılır ya da bütün davetler tuşunuza kalır.
  Sadece fiyat soran fısıltıya ("50s?", "how much?") fiyat mesajı gider.
- **Tek tuş butonu.** Gruptakilerin portalını açar, stok azsa büyüyle su ve yemek yapar, trade açar ya da scroll
  kullanır. Bir tuşa atarsınız, örneğin Space.
- **Portal, su ve yemek butonları.** Bulunduğunuz şehrin portalı pasiftir, yanlışlıkla açılmaz. Butonlar asla
  kendinizi ışınlamaz.
- **Trade doldurma.** Su ve yemek stack'leri trade penceresine kendiliğinden konur.
- **Başınızda işaret.** Servis açıkken grup kurulunca tek tuşa ilk basışınız başınıza bir hedef işareti
  (varsayılan yıldız) koyar; müşteriler sizi kalabalıkta bulur.
- **Harita pini.** Davet fısıltısının sonunda durduğunuz yerin harita pini bulunur
  ("I'm here: [Map Pin Location] - look for the star over my head!"). Tıklayınca pin onun haritasına konur.
- **Seçenekler sayfası.** Portal Forever, Esc > Options > AddOns listesinde de var; oradaki butonlar addonun kendi
  penceresini açar.
- **Tip takibi.** Bugün, bu oturum ve toplam kazanç; son 14 gün; isimleriyle son tipler.
- **Büyük tipe hediye.** Trade'e en az 50 gümüş koyana aynı pencereye 1 stack su ve 1 stack yemek eklenir.
- **Su sadece mana kullananlara.** Savaşçı ve haydut su yerine yemek alır.
- **Mahsur oyuncular.** *Scroll of Liminal Passage* ile hearthstone'u olmayan oyuncunun yanına gidip portalı orada
  açarsınız.
- **Uzak bölgeye gitme** (WoW Forever). Bölgeyi seçin, orada dinlenen bir oyuncudan kısa bir davet isteyin; tek tuş
  sizi *Scroll of Liminal Passage* ile onun yanına götürür. Bkz. [Uzak bölgeye gitme](#uzak-bölgeye-gitme-wow-forever).
- **Kilitli kutular.** *Scroll of Khadgar's Unlocking* ile 125 seviyeye kadar kutuları trade penceresinden açarsınız.
- **Reklam.** Tıklanabilir portal linkleri, gerçek geri sayım ve hatırlatma. Bulunduğunuz şehir listeden çıkarılır.
- **Açık portal reklamı.** Portalınız açıkken borazana (ya da ekrandaki geri sayıma) tıklayınca yeni müşteri
  çağrılır: "Portal to Undercity is open for 42 more sec! Want in?" (sol tık reklam kanalı, sağ tık yell). Gelen
  oyuncu açık portala katılır, ikinci portal açılmaz.
- **Ekran uyarısı.** Her yeni istek ve sonradan söylenen şehir ekranın ortasında büyük yazıyla çıkar.
- **Portal sohbet penceresi.** Müşterilerinizle fısıltılar (onların ve sizin), grup sohbeti ve addonun kendi
  satırları addonun kendi "Portal" penceresine gider, General temiz kalır. Diğer fısıltılar yerinde kalır. Servis
  açılınca çubuğun hemen üstünde, çubuk genişliğinde açılır, servis kapanınca kapanır. İstediğiniz yere sürükleyin;
  çubuğa yaklaşınca üstüne ya da düğmelerin altına yapışır ve onunla birlikte hareket eder. Köşesinden (çubuğun
  üstündeyken üst kenarından) boyutlandırın, tekerlekle kaydırın, isme tıklayıp fısıldayın, yazı boyutu için **A-** / **A+**, yazışmaları düz metin olarak kopyalamak için **Kopyala** (Ctrl+C); sağ tıkla **Geçmiş sohbeti temizle**. Çubuktaki sohbet balonu Portal sohbetini açar ve kapatır (gri: kapalı, fısıltılar oyunun sohbetinde kalır). (0.5.8 sürümü onu oyunun sohbetine sekme olarak
  da koyabiliyordu; o sekme oyunun "yeni fısıltı sekmesi"nin açılmasını engellediği için kaldırıldı, pencere
  kullanılır.) Ayarlar'dan ya da `/pf chat` ile kapanır. Sohbeti
  kendi pencerelerinde gösteren Chattynator açıkken Portal penceresi açılmaz: bu satırlar Chattynator
  pencerelerinde kalır.
- **Ev işleri.** Portaldan geçen oyuncu 10 saniye sonra (trade'den sonra 45 saniye), tek tuşa bir sonraki basışınızla gruptan çıkarılır; sessiz kalan fısıltı sekmeleri kapanır. Müşterinin kendi grubundaysanız (lider siz değilseniz), bahşiş verip portaldan geçtikten 5 saniye sonra, grupta sizi bekleyen başka kimse yoksa kendiliğinden çıkarsınız; bahşiş vermediyse tek tuşunuz gruptan çıkarır.
- **Gruptaki müşteri.** Zaten bir grupta olan oyuncuya davet gitmez; addon onun grubuna katılma isteği gönderir (WoW Forever ve retail) ve bunu ona fısıldar. Kararı lider verir; size davet gelirse siz kabul edersiniz. Lideri başka bir mage olan gruptan ya da raidden hemen çıkarsınız, oradaki kimseye fısıltı gitmez. Servis açıkken başka mage'lerin grup davetleri de reddedilir; arkadaşlarınız, loncanız, müşterileriniz ve az önce yazdığınız oyuncular hariç (Ayarlar sekmesi, "Başka mage'in grubuna girme").
- **Türkçe ve İngilizce arayüz.** Yeni kurulum İngilizce açılır; Ayarlar sekmesinden ya da `/pf lang tr` ile Türkçeye
  geçin, çıkan pencere arayüzü yeniden yüklemeyi sorar (eski sürümden gelen ayarlar Türkçe kalır). Oyun yazı tiplerinde olmayan ş ğ ı harfleri s g i
  olarak yazılır; `/pf harf` ile geri açılır.

## Kurulum

1. İçinde `PortalForever.toc` olan `PortalForever` klasörünü
   `World of Warcraft\_forever_\Interface\AddOns\` (WoW Forever), `_classic_era_\Interface\AddOns\` (Classic Era)
   ya da `_retail_\Interface\AddOns\` (retail) içine kopyalayın. Klasör üç oyunda da aynıdır; her oyun kendi
   derlemesini yükler.
2. Oyunu açın; açıksa kapatıp yeniden açın. Oyun yeni dosyaları (logo dahil) sadece açılışta bulur, ilk kurulumda
   `/reload` yetmez.
3. Karakter ekranında AddOns altında **Portal Forever**'ın işaretli olduğundan emin olun.

## Hızlı başlangıç

1. Bir ana şehre gidin (Orgrimmar, Undercity, Thunder Bluff, Stormwind, Ironforge ya da Darnassus).
2. `/pf` yazıp pencereyi açın, Satış sekmesindeki **Servis: KAPALI** butonuna basarak servisi açın. Çubuk görünür.
3. Tek tuş butonuna bir tuş atayın: Esc > Key Bindings > Portal Forever > *Sıradaki işlem*.
4. Çubuktaki boru butonuna basıp Trade kanalına reklam verin.
5. Çubukta **Hazır** yazdığında tuşunuza basın.

---

## Satış süreci adım adım

```
sohbet satırı ──> algılama ──> sıra ──> davet + fısıltı ──> oyuncu gruba girer
                                                              │
     ┌────────────────────────────────────────────────────────┘
     v
 sıradaki iş (tek tuş) ──> portal / büyü / trade / scroll ──> tip sayılır ──> teşekkür ──> gruptan çıkarılır
```

### 1. Sohbette bir istek görünür

Addon Trade, General, hizmet kanalları, Say / Yell, fısıltı ve parti / raid sohbetini okur. **Kanallar...**
(Ayarlar ya da Reklam sekmesi) Say, Yell ve girdiğiniz her kanalı **Dinle** ve **Reklam** kutularıyla listeler; neyin
okunacağını ve reklamın nereye gideceğini oradan seçersiniz. Fısıltının kutusu Ayarlar sekmesindedir. Varsayılan
olarak genel kanallar sadece ana şehirdeyken okunur; fısıltılar her yerde okunur.

**AFK** iken (oyunun işareti: `/afk` ya da beş dakika hiçbir şeye dokunmamak) servis duraklar: yeni istek alınmaz,
kimse davet edilmez; böylece kimse grubunuzda gelmeyecek bir portalı beklemez. AFK başlayınca sohbette yazar,
hareket ettiğiniz anda servis devam eder.

Her satır ayrıştırıcıdan geçer (`Parser.lua`):

- **Atlananlar:** reklamlar ve grup aramaları (WTS, selling, LFM, tank, healer, guild, recruiting, summon,
  warlock…) ve 140 karakterden uzun genel satırlar.
- **Şehir:** adlarından ve takma adlarından tanınır ("org", "ogri", "uc", "tb", "darn", "sw", "if"…). "if" sadece
  bir portal kelimesinin yanında sayılır, yani "what if" Ironforge sayılmaz.
- **Ne istediği:** portal, su, yemek (miktarıyla: "2 stacks", "40 water"), kutu açma, ya da mahsur oyuncu için
  "come to me / stuck / no hs".
- **Fısıltıda** kurallar daha gevşektir: "inv", "sw pls" ya da "40 water" yeterlidir.

- **Bir şehirden diğerine:** "WTB UC > OG" ("->", "-", "to", "2" de olur) Undercity'deki oyuncunun Orgrimmar portalı
  isteğidir. Yalnız "UC > OG" bir büyücünün reklamı da olabilir: listeye girer, daveti yalnız **Davet** düğmesiyle gider.
- **Kendi kelimeleriniz:** Ayarlar > **Kendi kelimelerim...** portal, su, yemek, istek, davet, "hayır", atlanacak satıcı
  kelimeleri ve şehir adları için her alfabede kelime ekler; Rusça, Türkçe, Almanca, Fransızca ve İspanyolca hazır liste
  vardır. Soldan bir liste ya da şehir seçin, kelimeleri sağda tek tek görünür: yazıp Enter'a basınca eklenir, kelimeye
  tıklayınca düzeltilir, yanındaki X ile silinir. Yalnız bu kelimelerle tanınan istek listeye girer, daveti hep sizin
  tuşunuzdadır.

Herhangi bir satırı `/pf test <mesaj>` ile, kendi kelimelerinizi o pencerenin altında deneyebilirsiniz.

### 2. Oyuncu sıraya girer

Satış sekmesinde isim, istek ve kaynakla yeni bir satır çıkar. Ayrıca:

- ses çalar;
- sohbete tıklanabilir isimle bir satır düşer;
- ekranın ortasında büyük yazıyla, örneğin **"Ali: Portal Undercity"** yazar. Şehir söylenmediyse "Ali: portal
  istiyor, şehir soruluyor" yazar.

Aynı oyuncu 2 dakika içinde genel kanalda tekrar sorarsa atlanır. Sırada en fazla 25 kişi olur.

### 3. Davet ve fısıltı

İstek hemen davet edilir: Trade'i başka büyücüler de okuyor. Şunlar kendiliğinden davet edilmez; satırları **Davet**
düğmesiyle listede kalır:

- daveti reddeden, "stop" ya da "bot?" yazan, sizi yok sayan;
- başka şehirde olduğunu yazan ("im in org", "from uc", siz Thunder Bluff'tayken "UC > OG");
- son 30 dakikada 2 davet almış olan.

**Ayarlar** sekmesindeki tek seçim bunu değiştirir:

| Seçim | Ne yapar |
|---|---|
| **Anında davet et (tuş istemez)** (varsayılan) | İstek görünür görünmez davet gider. Hızlı olan büyücü müşteriyi alır. |
| **Önce fısıltıyla sor: burada mısın?** | Davetten önce bir fısıltı (`askPlace`): "I'm in Orgrimmar ... Are you in Orgrimmar too?" Evet diyen kendiliğinden davet edilir; hayır diyen ya da başka şehirde olan edilmez. 15 saniyede cevap gelmezse davet tuşunuzda çıkar. Bu arada başka bir büyücü daha hızlı olabilir. |
| **Önce /who ile şehrine bak (tuş ister)** | Tuşunuz önce oyuncuyu arar ("Şehrine bak: Ali"), her müşteri için bir basış: oyun aramaya yalnız tıklama ya da tuşla, 5 saniyede bir izin verir. Sizin şehrinizdeyse kendiliğinden davet edilir, başka yerdeyse edilmez, bulunamazsa davet tuşunuzda çıkar. |
| **Her daveti tuşumla ben gönderirim** | Sıradaki davet tek tuş butonunda çıkar: "Davet et: Ali (Undercity portalı)". Önce gruptaki müşterilerin işi gelir; 5 dakikadan eski istek önerilmez. "inv" fısıldayan yine kendiliğinden davet edilir. |

Sizin şehrinizde olduğunu yazana ve yanınızda /say ya da /yell ile isteyene sorulmaz, bakılmaz. **Grup dolunca raide
çevir** işaretliyse davete basışınız dolu grubu raide de çevirir.

Başka şehirdeyken gruba giren müşteriye o gelene kadar portal önerilmez. "Önce" ile başlayan iki seçimde orada 30 saniye
kalınca, diğer ikisinde 2 dakika kalınca sonraki basışınız onu gruptan çıkarır.

Davetle birlikte tek bir fısıltı gider. İçinde şehir, fiyatınız ve yerinizin harita pini (`mapPin` metni) bulunur:

| Durum | Fısıltı |
|---|---|
| Şehir belli | `invite`: "Hi Ali! Inviting you for a portal to Undercity. I'm in Orgrimmar. Free, tips welcome :) I'm here: [Map Pin Location] - look for the star over my head!" |
| Şehir yok | `whereTo`: "Hi Ali! Inviting you, I'm in Undercity. Where do you want to go? (Org / TB) Free, tips welcome :)" ve pin |
| Mahsur oyuncu | `remoteInvite`: handa beklemesini ister, fiyatı söyler |
| Sadece kutu | `lockbox`: kutuyu trade'in en alt yuvasına koymasını söyler |
| Grup dolu | `full`; davetine bastığınız oyuncu bekler, yer açılınca davet edilir |

Oyun bir satıra 255 bayt izin verir. Fısıltı uzun gelirse önce işaretin yazısı çıkar, sonra fiyat ilk kelimelerine iner,
en son pin çıkar ve oyuncu gruba girince fısıldanır. Sizin yazdığınız metinler olduğu gibi gider.

**Reddeden oyuncu.** İlk rette çubuğun yanında küçük bir kutu sorar: "Ali daveti reddetti. Yeniden davet edelim mi?"
Kutu 20 saniye sonra ya da savaş başlayınca kapanır ve her oyuncu için bir kez çıkar. **Davet et** bir davet daha
gönderir. **Hayır** derseniz, cevap vermezseniz ya da oyuncu ikinci kez reddederse **5 dakika** boyunca kendiliğinden
davet edilmez ve tuşta da önerilmez. Süre (**Reddedeni yeniden davet: bekle**, 1-60 dakika) ve soru (**İlk rette bana
sor**) Ayarlar sekmesindedir.

Satırları sırada kalır, **Davet** düğmesine siz basarsınız:

- **Reddetti, 4 dk**: daveti reddetmiştir, beklemenin bu kadarı kalmıştır. "stop", "nvm", "dont invite me" ya da "bot?"
  yazan ve sizi yok sayan oyuncu için soru çıkmaz; ayardan bağımsız olarak 30 dakika beklenir.
- **Şehri: Orgrimmar** (sizinkinden başka bir şehir): orada olduğunu yazmıştır ("im in org", "from uc"). **Başka yerde?**:
  öyle olabilir, yazdığından kesin anlaşılmıyordur. Scroll'la yanına gideceğiniz mahsur oyuncu eskisi gibi davet edilir.
- **Emin değil**: satırda "invite" geçiyordur ama davet istemiyor olabilir ("what was that invite").
- **2 kez davet, 12 dk**: aşağıdaki sınır dolmuştur.

Başka şehirdeki oyuncu için bekleme 30 dakikadır. Hepsi `/reload` sonrasında da sürer. Sınır dışındakiler,
oyuncu size "inv" fısıldayınca, grubunuza girince ya da (şehir için) sizin şehrinizde olduğunu söyleyince daha erken biter. Trade, `/say` ya da
`/yell`'deki "inv" reddi kaldırmaz; fısıltıdaki de bir kez kaldırır: yeniden reddeden oyuncu sizin basmanızı bekler.

**Sınır.** Bir oyuncuya 30 dakikada kendiliğinden en çok 2 davet ve 4 fısıltı gider; yukarıdaki ayarlar bunu aşamaz.
Cevap vermeyen, başka grupta olan ya da girip çıkan oyuncu da buna dahildir. Sizin **Davet** basışınız her zaman geçer.
Tip veren oyuncunun sayımı baştan başlar.

**Servis kapanınca** bekleyen fısıltılar ve henüz grubunuza girmemiş istekler silinir. Yeniden açtığınızda eski bir
istekten kimse davet edilmez.

90 saniyede kabul edilmeyen davet düşer. Zaten grubunuzda olan bir oyuncu şehir söylemeden portal isterse ona da
fısıltıyla şehir sorulur.

Oyuncu şehri sonradan fısıltıda ya da parti sohbetinde söyleyince satır güncellenir ve ekranda
**"Ali >> Orgrimmar"** yazar.

### 4. Oyuncu gruba girer

Satır yeşile döner (**Grupta**). Sonra:

- başınızda işaret yoksa tek tuşa bir sonraki basışınız, o basışın yaptığı işle birlikte işareti de koyar (çubukta
  "Portal: Orgrimmar (Ali) + işaret (Yıldız)" yazar); oyuncu sizi diğer oyuncuların arasında bulur (Ayarlar
  sekmesinde **Kendimi işaretle**; işaret de orada seçilir). Oyun, addonun işareti sadece bir tıklamayla koymasına
  izin verir; bu yüzden işaret ayrı bir basış istemez, sıradaki tıklamanıza eklenir. Basacak başka iş yoksa çubukta
  "Kendini işaretle: Yıldız" yazar. Her grupta bir kez olur;
- harita pini davet fısıltısına sığmadıysa ve yanınızda değilse pini şimdi alır (`mapPin`);
- **Portaldan önce tip iste** açıksa davet fısıltısı bunu fiyatın yanında söyler. Kendi metninizde `{price}` yoksa
  oyuncu `tipFirst` fısıltısını alır;
- oyuncu yanınıza gelince tek tuş trade'i önerir (su, yemek ya da kutu için "Trade aç: Ali", portal için "Tip için
  trade aç: Ali"). O zamana kadar çubukta "Trade için yanına gelmesi bekleniyor" yazar. Oyun, addonun trade'i
  sadece sizin tıklamanızla açmasına izin verir; trade kendiliğinden açılmaz.

### 5. Tek tuş sıradaki işi yapar

`Core.nextAction()` şu sırayla uyan ilk adımı seçer:

| # | Adım | Çubukta yazan |
|---|---|---|
| - | Kendi yolculuğunuz ([Uzak bölgeye gitme](#uzak-bölgeye-gitme-wow-forever), servis açık ya da kapalı): sizi davet eden oyuncuda scroll'u kullan, ışınlanmayı kabul et, grubundan çık | "Yanına git: Ali (Feralas) [scroll 3]", "Işınlanmayı kabul et", "Gruptan çık: Ali" |
| 0 | Açık trade penceresinde bir kutu var | "Kutuyu aç: tıkla, sonra trade'deki kutuya tıkla" |
| 1 | Gruptakilerin portalı (bulunduğunuz şehir hariç; önce tip istediyseniz tip geldikten sonra) | "Portal: Orgrimmar (Ali, Veli)" |
| 1b | Uzaktaki mahsur oyuncu: üzerinde Scroll of Liminal Passage kullan | "Yanına git: Ali (Tanaris) [scroll 3]" |
| 2 | Bekleyenlere su ya da yemek yetmiyor: büyüyle yap | "Su yap (20 / 40)" |
| 3 | Su, yemek ya da kutu isteyen gruptaysa: trade aç | "Trade aç: Ali" |
| 3b | Portal müşterisi tip vermediyse: tip için trade aç (portaldan sonra; önce tip istiyorsanız portaldan önce). Her oyuncuya bir kez önerilir. | "Tip için trade aç: Ali" |
| 3c | Bekleyen bir istek var ve grupta yer var: oyuncuyu davet et | "Davet et: Veli (Orgrimmar portalı)" |
| 3d | Gruptaki müşteri mana kullanıyor ve üzerinde Arcane Intellect yok: üzerine bas (seviyesine uyan rank ile; manan %20'nin altındaysa basmaz, bu yüzde değiştirilebilir; Portallar sekmesindeki **Arcane Intellect** ile kapanır) | "Arcane Intellect: Ali" |
| 4 | Ayarladığınız stoku hazır tut | "Sol su (20), sağ yemek (0)": tuş ya da sol tık su, simgeye ya da tuşa sağ tık yemek yapar. Hazırda tutulacak su tamamlanınca "Su tamam (100), yemek yap (0)" |
| 5 | Bekleme: tip, şehir, bulunduğunuz şehri isteyen oyuncu ya da eksik scroll | "Tip bekleniyor: Ali" |

Büyük ikona tıklayın, çubuktaki tuş butonuna tıklayın ya da atadığınız tuşa basın. Üçü de aynı işi yapar.

### 6. Portal açılır

Portal büyünüz tamamlanınca:

- o şehri isteyen gruptaki herkes **Portal açıldı** olarak işaretlenir;
- çubukta o portalın ikonunun altında ne kadar açık kalacağı geri sayılır ("45s"), son 10 saniye kırmızı ve
  ondalıklıdır; tıklayınca müşteri çağırır. Çubuk simge hâlindeyken yanında küçük bir portal simgesi ve bitişiğinde
  saniyeler görünür;
- **Portal açılınca grup sohbetine yaz** açıksa gruba bir satır gider;
- portal bugünün sayılarına eklenir;
- sonra tek tuş, tip vermemiş her oyuncu için "Tip için trade aç" önerir (**Portal müşterisine tip için trade aç**
  açıkken). Trade penceresi açıkken oyuncu gruptan çıkarılmaz.

### 7. Trade ve tip

Sıradaki bir oyuncuyla trade açılınca:

- su ve yemek stack'leri konur (0,3 saniyede bir);
- oyuncu **50 gümüş ya da daha fazla** koyarsa, zaten almadığı şeyler için hediye (1 su + 1 yemek stack'i) eklenir;
- trade tamamlanınca tip, trade sırasında kazandığınız para olarak hesaplanır.

Tip bugünün toplamına ve tip listesine eklenir. Oyuncu `thanks` fısıltısını alır ("Thank you for the 1g tip,
Ali!").

### 8. Bitti

Portalın şehrinde görülen müşterinin çıkarılma zamanı 10 saniye sonra, başka isteği kalmayan diğerlerininki 45 saniye sonra gelir (**İşi biten müşteriyi gruptan
çıkar** açıksa). Oyun, addonun bir oyuncuyu sadece bir tıklamayla çıkarmasına izin verir; bu yüzden çıkarma tek tuşa
bir sonraki basışınızla olur: çubuk o basışın işine "+ çıkar: Ali" ekler, basacak başka iş yoksa "Gruptan çıkar:
Ali" yazar. Aynı oyuncuyla trade açan basış onu asla çıkarmaz. Çoğu oyuncu o zamana kadar kendisi ayrılır. Gruptan
ayrılınca satırı sıradan silinir.

**Kara liste.** Tip vermeyen biri portalın şehrinde görülünce ya da portal, su, yemek veya kutu açma alıp gruptan ayrılınca sohbette "Ali tip vermeden
gitti" yazar ve bir pencere **Kara listeye al** / **Alma** diye sorar. Siz evet demeden kimse kara listeye girmez.
Ayarlar'da **Tip vermeden gidene fısılda** işaretliyse (varsayılan kapalı) aynı oyuncuya bir kez **Tipsiz gidene**
fısıltısı da gider: bir dahaki sefere küçük bir tipin hoş olacağını söyleyen nazik bir satır. Yalnızca kesin bir şey
alana gider: trade ile su, yemek ya da kutu açma, ya da geçtiği görülen portal. Servis kapalıyken hiç gitmez.
Kara listedekinin genel kanaldaki istekleri atlanır. Fısıltıyla istek
yaparsa ya da fiyat sorarsa 10 dakikada bir **Kara listedeki fısıldayınca** mesajını alır: "Sorry Ali, you left
without a tip last time, so no service. A tip in a trade clears it." Grupta olsun olmasın, trade'de tip verirse listeden çıkar. Soru Ayarlar
sekmesindeki **Tip vermeden gideni sor: kara listeye alayım mı?** ile kapatılır; `/pf black <isim>` elle ekler,
`/pf black` (ya da Satış sekmesindeki **Kara liste**) listeyi gösterir, `/pf unblack <isim>` birini affeder.

---

## Hizmetler

### Portallar
Büyücünüzün bildiği altı ana şehir portalı. Bulunduğunuz şehrin portalı asla önerilmez: butonu gridir ve tek tuş
onu atlar. Pencere üzerinizdeki Rune of Portals sayısını gösterir.

**Rune azalınca.** Her portal bir Rune of Portals harcar.
- 2 rune kaldığında ve 1 kaldığında sohbette ve ekranın ortasında, sesle birlikte "Rune of Portals: 2 kaldı" yazar.
  Çubuğun altındaki portal butonlarında rune sayısı kırmızı olur.
- 0'da portal istekleri artık alınmaz (su, yemek ve kutu açma istekleri alınır). Grupta bekleyen oyuncular için tek
  tuş "Rune of Portals bitti! Portal açılamaz: Ali" der. Reklam portal sattığı için gönderilmez; borazana basınca
  sohbette kırmızı "Rune of Portals bitti: reklam gönderilmedi" yazar. Portal butonlarında 0 görünür, tek tuş
  bu arada su ve yemek yapmaya devam eder.
- Servisi 2 ya da daha az rune ile açınca da uyarı çıkar. Rune alın ya da sadece su ve yemek satmak için Ayarlar
  sekmesinde **Portal**'ı kapatın.
- **Reagent Economy (WoW Forever Legacy yeteneği).** Bu yetenekle portallar rune istemez. 0 rune'da eklenti portal
  büyüsünün hâlâ yapılabildiğine bakar; yapılabiliyorsa yeşil "No Rune of Portals, but the portals need none
  (Reagent Economy): portal sales go on." der, portal istekleri, reklam ve tek tuş her zamanki gibi çalışır. Pencerede
  "Rune of Portals: 0 (gerekmiyor)" yazar, portal butonlarında sayı görünmez. Bu yetenek ölünce, yeniden girene
  kadar çalışmayabiliyor: büyü yeniden rune isterse kırmızı uyarı ("The portals need runes again!") çıkar ve
  yeniden girene ya da rune alana kadar portal isteği alınmaz. Üzerinizde rune varken yeteneğin olup olmadığı
  anlaşılamaz, o yüzden 2 ve 1 uyarıları yine gelir.

<p align="center"><img src="media/shot_rune_warning.png" alt="Ekranın ortasında rune uyarısı: Rune of Portals: 2 kaldı"></p>
<p align="center"><img src="media/shot_runes_out.png" alt="Rune bitince: portal butonlarında 0, reklam gönderilmedi uyarısı, tek tuş su yapıyor"></p>

### Su ve yemek
Varsayılan olarak müşteri başına 2 stack su ve 1 stack yemek verilir; miktar söyleyen müşteri söylediğini alır.
Addon bildiğiniz en yüksek rank'la büyü yapar. Varsayılan olarak 2 stack su ve 1 stack yemeği hazır tutar ve trade
penceresini kendisi doldurur.

### Büyük tipe hediye
Portallar sekmesinde: `[x] En az [0]a [50]g [0]b tip koyana [1] stack su + [1] stack yemek hediye`.
Miktarın altın, gümüş ve bakır için ayrı kutusu var: 1 altın için 100 gümüş değil, altın kutusuna 1 yazın.
Hediye aynı trade penceresine konur, siz sadece kabul edersiniz. Zaten su alan oyuncu sadece yemeği alır, yemek
alan da sadece suyu.

### Mahsur oyuncular (Scroll of Liminal Passage)
*"Teleport to a party member. Both you and the target must be resting at an inn or city."*

1. Oyuncu "stuck in Tanaris, hs on cd, any mage port to sw?" gibi bir şey yazar ya da "come" diye fısıldar.
2. Davet edilir ve bir handa beklemesi istenir.
3. Durum sütununda nerede olduğu görünür ("Uzakta: Tanaris").
4. Tek tuş scroll'u onun üzerinde kullanır. Siz dinlenme alanında değilseniz çubuk önce han ya da şehre girmenizi
   söyler.
5. Yanına varınca satırda **Yanındasın** yazar ve oyuncu tip isteyen `remoteHere` fısıltısını alır.
6. Tip gelince (ya da **Yanına varınca portaldan önce tip iste** kapalıysa hemen) tek tuş portalını açar.

Çantada scroll yoksa bu istekler atlanır. Oyun, diğer oyuncunun dinlenme alanında olup olmadığını addonlara
söylemez; scroll başarısız olursa sebebi genellikle budur. Gösterilen fiyat `{rprice}`'tır, varsayılanı "1g+ tip".

### Uzak bölgeye gitme (WoW Forever)
Aynı scroll sizi, dinlenen bir oyuncunun grubuna girebildiğiniz her yere götürür. Pencere şuralardan açılır: çubuktaki
scroll simgesi (Portal sohbeti düğmesinin yanında), küçük çubuğun simgesine Ctrl + sol tık (servis kapalıyken de), Portallar sekmesindeki **Uzak bölgeye git...**, minimap simgesine Ctrl + sol tık ya da `/pf go`.

1. Bir bölgeye tıklayın (ya da `/pf go feralas` yazın). Addon o bölgedeki oyuncuları arar ve yalnız hanı olan bir
   kasabadakileri listeler: scroll başkasına götürmez. Scroll'un iki oyuncuya ulaşmadığı kasaba bundan sonra listelenmez.
2. **Davet iste** o oyuncuya fısıldar: "Hi Ali! Are you resting at Camp Mojache in Feralas? Could you invite me briefly
   so I can use Scroll of Liminal Passage to teleport to you? Thank you! :)" Metin listenin altındadır, değiştirilebilir.
3. Gelen daveti kabul edin. Cevap verip davet etmezse butonu **Davet et** olur.
4. Bir handa durup tek tuşa basın: scroll onun üzerinde kullanılır. Bir daha basınca ışınlanma kabul edilir.
5. Varınca ona bir teşekkür fısıltısı gider; sonraki basış grubundan çıkarır.

Yabancılara saygılıdır: bir tık bir fısıltı gönderir, bir saatte en çok 10 oyuncuya sorulur, aynı oyuncuya bir saat
boyunca yeniden sorulmaz. "no" ya da "stop" diyen listeden çıkar ve bir daha hiç sorulmaz; davetinize böyle cevap veren
ve sizin ya da oyunun yok sayma listesindeki oyuncu da sorulmaz. Scroll'unuz yokken
ya da gruptayken kimseye sorulmaz. Arama en fazla 50 oyuncu gösterir ve oyun iki arama arasında birkaç saniye bekletir.
Scroll hakkında bilinenler: [docs/travel.md](docs/travel.md) (İngilizce).

### Kilitli kutular (Scroll of Khadgar's Unlocking)
*"Magically open a lock of difficulty 125 or lower."*

1. "LF lockpick", "anyone can open my lockbox?" ya da içinde "box" geçen bir fısıltı kutu isteğidir.
2. Tek tuş trade'i açar ve oyuncuya kutuyu en alt yuvaya (*Will not be traded*) koyması söylenir.
3. Kutu konunca tek tuş scroll'u kullanır. Sonra trade penceresindeki kutuya siz tıklarsınız; oyun bu tıklamayı
   addonun yapmasına izin vermez.
4. Trade tamamlanınca kutu açılmış sayılır.

Çantada scroll yoksa kutu istekleri ve reklamdaki kutu kısmı çıkarılır. Seviye (125) Ayarlar sekmesinden
ayarlanır.

---

## Çubuk

```
╭──────────────────────────────────────────────────────────────╮
│ [ikon]  Portal: Undercity (Ali)              34g 17s 77c  [X] │
│         ✓ Hazır • Space tuşuna bas             [  Space  ]    │
│                    Sonraki reklam 3:52                        │
│ ▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬───────────────────────────────────────  │
╰──────────────────────────────────────────────────────────────╯
 [Org] [UC] [TB] [Su] [Yemek] [Boru]
```

<p align="center"><img src="media/shot_bar.png" alt="Oyundaki çubuk ve altında portal, su ve yemek butonları"></p>

Aynı çubuk **WoW Classic Era**'da, level 1 bir mage'de: henüz portal ya da su/yemek büyüsü öğrenilmediği için o butonlar gri.

<p align="center"><img src="media/shot_bar_classic.png" alt="WoW Classic Era'da çubuk, level 1 mage, büyü butonları gri"></p>

- **Büyük ikon:** sıradaki iş. Yapacak iş yokken logo görünür. Tıklayınca işi yapar.
- **Başlık ve durum:** sıradaki iş. Yeşil ✓ hazır, gri ⏳ bekliyor demektir ("Sırada 2 kişi").
- **Sağ üst:** bugünkü kazanç ve servisi durduran **X**. Çubuk simgesine küçülür. Servis kapalıyken simgeye sol tık
  su, Shift + sol tık yemek yapar (kendiniz için); simgeye sağ tık (ya da minimap düğmesine tık) servisi yeniden
  başlatır ve çubuğu açar. Ayarlar'da "Tek tuş çubuğunu göster" kapatılmadıkça çubuk ekranda kalır.
- **-** (X'in solunda): çubuğu büyük simgesine küçültür. Simgeye tıklayınca çubuk geri açılır; atadığınız tuş bu
  arada da sıradaki işi yapar. Seçim sonraki girişte de kalır.
- **Tuş butonu:** atadığınız tuşu ("Space") ya da "Tıkla" yazar; o da işi yapar.
- **İlerleme çizgisi:** reklam geri sayımı. Sayarken altın, reklamdan hemen sonra mavi, zamanı gelince kırmızıdır.
- **Çubuğun altındaki butonlar:** her portal için bir buton, sonra su, yemek ve boru.
  - Bulunduğunuz şehrin portalı gridir.
  - Köşelerdeki sayılar rune, su ve yemek sayınızdır.
  - Boru: sol tık reklamı **Kanallar...**'da Reklam işaretli kanalların sıradakine gönderir (her tıklamada
    bir sonraki), sağ tık bağırır (yell). Shift basılıyken aynı şekilde mahsur
    oyuncu reklamını gönderir. Reklam zamanı gelince çerçevesi kırmızı olur.
- Çubuğu sürükleyerek taşıyın. Sağ tıklayınca ana pencere açılır.
- Çok mu büyük ya da yolunuza mı çıkıyor? Ana pencerenin **Çubuk** sekmesi **boyutunu** (küçük, orta ya da büyük)
  ayarlar, yanlışlıkla sürüklenmesin diye **konumunu kilitler**, ekranın ortasına geri alır, paneldeki alt
  düğmeleri **sola, ortaya ya da sağa** hizalar ve **bir sırada kaç düğme** olacağını belirler (az düğme çubuğu
  daraltır). Sohbetten de olur: `/pf bar lock`, `/pf bar small`, `/pf bar center`, `/pf bar reset`.

## Ana pencere

`/pf` ile, harita yanındaki addon menüsünden, atadığınız tuşla ya da Esc > Options > AddOns > Portal Forever'dan
açılır. O sayfada logo, bu pencerenin sekmelerini açan butonlar (Ayarlar, Satış, Portallar, Reklam, Mesajlar) ve
servisi açıp kapatan bir buton var.

**Minimap simgesi.** Portal Forever simgesi haritanın kenarında durur:
- sol tık bu pencereyi açar ya da kapatır, sağ tık Ayarlar sekmesini açar;
- **Ctrl + sol tık** uzak bölge penceresini açar (WoW Forever);
- **Shift + sol tık** simgeyi gizler; Ayarlar sekmesindeki **Minimap simgesi** ya da `/pf minimap` geri getirir;
- sürükleyerek haritanın çevresinde taşınır.

<p align="center"><img src="media/shot_minimap.png" alt="Harita yanındaki addon menüsünde Portal Forever"></p>

Resimler İngilizce arayüzden (Türkçe arayüzün düzeni aynı); oyuncu isimleri bulanıklaştırılmıştır.

**Satış**
<p align="center"><img src="media/shot_sales.png" width="640" alt="Satış sekmesi: kazanç, sıradaki iş, sıra ve son tipler"></p>
<p align="center"><img src="media/shot_blacklist.png" width="640" alt="Kara liste butonuna basılmış Satış sekmesi: kara listedekiler, her birinin yanında Çıkar butonu"></p>

**Portallar**
<p align="center"><img src="media/shot_portals.png" width="640" alt="Portallar sekmesi: portal butonları, portal seçenekleri, su ve yemek, büyük tipe hediye"></p>

**Reklam**
<p align="center"><img src="media/shot_advert.png" width="640" alt="Reklam sekmesi: reklam metni, fiyat, kanal, önizleme ve mahsur oyuncu reklamı"></p>

**Geçmiş**
<p align="center"><img src="media/shot_history.png" width="640" alt="Geçmiş sekmesi: günlük toplamlar ve son tipler"></p>

**Ayarlar**
<p align="center"><img src="media/shot_settings.png" width="640" alt="Ayarlar sekmesi"></p>

**Mesajlar**
<p align="center"><img src="media/shot_messages.png" width="640" alt="Mesajlar sekmesi: bütün fısıltı şablonları"></p>

| Sekme | İçinde |
|---|---|
| **Satış** | **Servis** düğmeli kazanç bandı, sıradaki iş, sıra (oyuncu, istek, durum, tip, Davet / Trade / X butonları) ve son 5 tip; **Kara liste (N)** butonu orada kara listeyi gösterir, her ismin yanında **Çıkar** butonuyla. Bir satıra sağ tıklayınca oyuncuya fısıldarsınız; X'e Shift ile tıklarsanız gruptan da çıkarılır. |
| **Portallar** | Etiketli portal butonları; rune, su, yemek ve scroll sayıları; portal seçenekleri; su ve yemek miktarları; hazır tutulacak stok; müşterilere Arcane Intellect ve bunun için en az mana; büyük tipe hediye. |
| **Reklam** | Canlı önizlemeli ve karakter sayaçlı reklam metni, fiyat, kanal, hatırlatma dakikası, gönder butonu; fiyatı ve seçenekleriyle mahsur oyuncu reklamı. |
| **Geçmiş** | Son 14 gün (müşteri, portal, su, yemek, kazanç), son 18 tip ve sıfırlama butonu. |
| **Ayarlar** | Otomatik işler, çıkarma süresi, ne sattığınız, kutu seviyesi, görünüm, dinlenen kanallar, yok sayılanlar ve kara liste, ekran uyarısı, Portal sohbet penceresi ve fısıltı sekmeleri ve seçilebilir sekiz simgesiyle başınızdaki işaret. |
| **Mesajlar** | Bütün fısıltı şablonları ve `{etiket}` listesi. |
| **Çubuk** | Çubuğun boyutu, konum kilidi, ortaya alma, panel altındaki düğmelerin hizası (sol, orta, sağ), bir sıradaki düğme sayısı ve küçük (sadece simge) çubuk. |

---

## Reklam

Oyun genel satırları (Trade, General, Say) sadece gerçek bir tıklama ya da tuş basışıyla gönderir; bu yüzden reklam
asla kendi kendine gitmez. Bunun yerine addon şunları yapar:

- metni hazırlar: `{dests}` tıklanabilir portal linklerine dönüşür; linkler 255 karaktere sığmazsa "portals to
  Orgrimmar / Thunder Bluff" yazılır;
- reklam bir sohbet kanalına gidiyorsa portalın nereden açıldığını yazar (`{from}` kelimesi), çünkü Trade kanalı bütün başkentlerde
  okunur: "UC 2 [Portal: Orgrimmar]", "portals UC 2 Orgrimmar / Thunder Bluff", "Portal UC 2 Orgrimmar is open for
  42 more sec!". Say ve yell ile giden reklam sadece çevrenizde duyulur, ona yön yazılmaz. Hiç
  istemiyorsanız `{from}` kelimesini metinden silin;
- bulunduğunuz şehri çıkarır (Undercity'deyken sadece Orgrimmar ve Thunder Bluff önerilir);
- kutu satıyorsanız ve scroll üzerinizdeyse "+ lockbox opening (up to 125)" ekler;
- sonraki reklama geri sayar (varsayılan 5 dakika) ve zamanı gelince boruyu kırmızı yapar;
- iki reklam arasında 30 saniye bekler; böylece sohbet sunucusu sizi spam diye düşürmez.

İki reklam vardır:

| Reklam | Varsayılan metin | Gönderme |
|---|---|---|
| Normal | `WTS {from}{dests}{conj}{lockbox}! {price}. /w me 'inv' :)` | boruya sol tık (sağ tık: bağır), **Kanala gönder**, `/pf ad` |
| Mahsur oyuncu | `Stuck somewhere without hearthstone? Wait in an inn, I come to you and open a portal to {dests}. {rprice}. /w me 'come' :)` | Shift + boruya tık (sağ: bağır), **Gönder**, `/pf ad2` |

## Komutlar

`/pf` ile `/portalforever` aynıdır.

| Komut | Ne yapar |
|---|---|
| `/pf` | Pencereyi açar ya da kapatır |
| `/pf on` / `/pf off` | Servisi açar ya da kapatır |
| `/pf ad` | Reklamı gönderir |
| `/pf ad2` | Mahsur oyuncu reklamını gönderir |
| `/pf go [bölge]` | Uzak bölge penceresini açar; bölge ("feralas") ya da han yeri ("gadgetzan") yazılırsa orayı arar (WoW Forever) |
| `/pf bar` | Çubuğu gizler ya da gösterir |
| `/pf chat` | Portal sohbetini açar ya da kapatır |
| `/pf confirm` | Kendi portalınızda ikinci tık onayını açar ya da kapatır |
| `/pf bar lock` / `small` / `medium` / `large` / `left` / `center` / `right` / `reset` | Çubuğu kilitler ya da kilidi açar, boyutlandırır, düğmelerini hizalar, ekranın ortasına geri alır |
| `/pf minimap` | Minimap simgesini gizler ya da gösterir (simgeye Shift + sol tık da gizler) |
| `/pf stats` | Kazanç ve portal sayısı; `/pf stats reset` sıfırlar |
| `/pf config` | Ayarlar sekmesini açar |
| `/pf ignore <isim>` / `/pf unignore <isim>` | Bir oyuncuyu yok sayar ya da yok saymayı bırakır |
| `/pf black [isim]` / `/pf unblack <isim>` | Kara listeyi gösterir ya da birini ekler; birini listeden çıkarır |
| `/pf clear` | Sırayı boşaltır |
| `/pf harf` | ş ğ ı harflerini olduğu gibi ya da s g i olarak gösterir |
| `/pf test <mesaj>` | Bir sohbet satırının nasıl anlaşılacağını gösterir |
| `/pf lang tr`, `/pf lang en` | Arayüz dili (Türkçe ya da İngilizce); gereken yeniden yüklemeyi bir pencere sorar |
| `/pf log [sayı]`, `/pf log clear` | Addonun son yaptıkları (davet, gruptan çıkarma, trade, fısıltı, harita pini, fısıltı sekmeleri, tuşa basma), saatiyle. Varsayılan 20 satır |

Tuş atamaları (Esc > Key Bindings > Portal Forever): **Sıradaki işlem**, **Pencereyi aç / kapat** ve her
şehir için bir tane (**Portal: Orgrimmar** gibi). Bir şehrin tuşu o şehrin portalını grup için açar (asla kendi teleport'unu
değil). Öğrenilmemiş portalda, karşı tarafın şehirlerinde ve içinde durduğunuz şehirde hiçbir şey yapmaz. Makroda:
`/click PortalForeverActionButton LeftButton 1` ya da `/click PortalForeverPortal_OG LeftButton 1` (SW, IF, DN, OG, UC, TB).

## Ayarlar

Bütün ayarlar hesap bazında `PortalForeverDB` içinde saklanır. Başlıca varsayılanlar:

| Ayar | Varsayılan | Nerede |
|---|---|---|
| Davet seçimi | anında | Ayarlar |
| Otomatik fısıltı | açık | Ayarlar |
| "Portal open" reklamı / açık portala katılana fısıltı | açık / açık | Reklam / Portallar |
| İlk rette bana sor | açık | Ayarlar |
| Reddedeni yeniden davet: bekle | 5 dk | Ayarlar |
| Genel kanalları sadece ana şehirde dinle | açık | Ayarlar |
| İşi biten müşteriyi şu süre sonra çıkar | 45 sn | Ayarlar / Portallar |
| Aynı oyuncu tekrar | 120 sn sonra | (kayıtlı ayar) |
| Müşteri başına su / yemek | 2 / 1 stack | Portallar |
| Hazır tutulacak stok: su / yemek | 2 / 1 stack | Portallar |
| Portaldan önce tip iste | kapalı | Portallar |
| Portal müşterisine tip için trade aç | açık | Portallar |
| Büyük tipe hediye | açık, 50 gümüş, 1 su + 1 yemek | Portallar |
| Reklam hatırlatma | 5 dk | Reklam |
| Reklamda portal linkleri | açık | Reklam |
| Mahsur oyuncu / varınca tip / fiyat | açık / açık / "1g+ tip" | Reklam |
| Kutu açma / seviye | açık / 125 | Ayarlar |
| Tip vermeden gideni sor (kara liste?) | açık | Ayarlar |
| Tip vermeden gidene fısılda | kapalı | Ayarlar |
| Ekran uyarısı | açık | Ayarlar |
| Savaşta çubuğu, pencereyi ve Portal sohbetini gizle (tuşunuz yine çalışır; o sırada müşteri fısıltıları oyunun sohbetinde görünür) | açık | Ayarlar |
| Kendimi işaretle (gruptayken, servis açıkken) | açık, yıldız | Ayarlar |
| Portal sohbeti (müşteri sohbeti General'den ayrı, servis açıkken) | açık | Ayarlar |
| Portal sohbeti ayrı pencere yerine oyunun sohbetinde sekme olsun | kapalı | Ayarlar |
| Müşteri sohbeti General'de de kalsın | kapalı | Ayarlar |
| Sessiz fısıltı sekmesini kapat | 45 sn, servis açıkken (Battle.net arkadaşının sekmesi kapanmaz) | Ayarlar |
| Fiyat `{price}` | "Free, tips welcome" | Reklam |

## Mesaj şablonları

Hazır fısıltıların ve reklamların her birinin üç ile beş arası söyleyişi vardır; aynısı arka arkaya iki kez gitmez. Kutunun
üzerine gelince hepsini görürsünüz. Mesajlar sekmesindeki **Her seferinde başka söyleyiş** kutusu bunu kapatır.

Her fısıltı Mesajlar sekmesinden değiştirilebilir; **Varsayılana dön** eski hallerine getirir. Kendi yazdığınız metin olduğu
gibi gider. Birkaç söyleyiş için araya ` // ` koyun: `Hi {name}! // Hello {name}!`. Her biri en çok 255 karakter olabilir.
Etiketler:

| Etiket | Yerine gelen |
|---|---|
| `{name}` | oyuncunun ilk adı |
| `{dest}` | istediği şehir |
| `{city}` | bulunduğunuz yer: başkentin adı, başka yerde bölgenin adı |
| `{from}` | sohbet kanalına giden reklamda "UC 2 ": bulunduğunuz şehir. Say ve yell'de boş |
| `{dests}` | açabildiğiniz şehirler (bulunduğunuz şehir hariç; mahsur oyuncu mesajlarında hepsi) |
| `{service}` | istediği şey, İngilizce ("a portal to Undercity and water") |
| `{price}` | fiyatınız |
| `{rprice}` | mahsur oyuncu fiyatı |
| `{conj}` | " + lvl 55 water & food": en yüksek Conjure Water / Food rankınızın yaptığı su ve yemeğin seviyesi, sadece sattıklarınız; ikisi de yoksa boş |
| `{lockbox}` | " + lockbox opening (up to 125)" ya da boş |
| `{gold}` | verdiği tip |
| `{pin}` | durduğunuz yere harita pini linki |
| `{mark}` | **Kendimi işaretle** açıkken " - look for the star over my head!", değilse boş |
| `{place}` / `{zone}` | sadece `travelAsk` içinde: o oyuncunun yeri ("Camp Mojache in Feralas") / yalnız bölge |

Şablonlar: `invite`, `askPlace`, `whereTo`, `full`, `tipFirst`, `priceAnswer`, `blacklisted`, `noTip`, `joinAsked`, `inGroup`, `trade`, `thanks`, `portalUp`, `remoteInvite`, `remoteHere`,
`lockbox`, `mapPin`, `ad`, `remoteAd`, `travelAsk`, `travelThanks`. `travelAsk` uzak bölge penceresinde değiştirilir; `travelThanks` için pencerede
bir alan yoktur. Boş şablon gönderilmez: harita pini fısıltısını durdurmak için `mapPin`'i
silin.

## Oyunun izin vermedikleri

Bunlar addonun değil, oyunun kurallarıdır:

- **Büyü ve eşya kullanmak sizin tıklamanızı ya da tuşunuzu ister.** Addon tek tuş butonunu hazırlar, basan
  sizsiniz. Kutunun trade penceresinde sizin tıklamanızı istemesinin sebebi de budur.
- **Genel sohbet sizin tıklamanızı ister.** Reklam ancak boruya, bir butona ya da `/pf ad`'e basınca gider.
  Fısıltı ve grup sohbeti kendiliğinden gider (0,6 saniyede bir).
- **Butonlar savaşta değişemez.** Savaştan sonra güncellenir.
- **Diğer oyuncuların dinlenme durumu görünmez.** Bu yüzden addon, mahsur oyuncunun handa olup olmadığını kontrol
  edemez.
- **Yazı tipleri:** oyun yazı tiplerinde ş ğ ı yoktur, s g i olarak yazılır (`/pf harf` ile değişir).
- **Yeni dosyalar açılışta okunur.** Yeni dosya içeren bir kurulum ya da güncellemeden sonra oyunu yeniden başlatın.

## Sorun giderme

| Sorun | Ne yapmalı |
|---|---|
| Çubuk görünmüyor | Ayarlar > "Tek tuş çubuğunu göster" seçeneğine bakın ya da `/pf bar` yazın. |
| Müşteriye yazarken yazı kutusu Portal penceresinin değil General'in altında açılıyor | Oyunun Seçenekler > Sosyal > Sohbet Stili ayarını "IM Style" yapın: yazı kutusu en son tıkladığınız pencerenin altında açılır. |
| Logo yerine yeşil kare | Oyunu yeniden başlatın (yeni dosya). |
| Bir istek yakalanmadı | `/pf test <mesaj>` ile deneyin. Ana şehirde misiniz? O kanal Ayarlar'da açık mı? |
| Reklamda "Kanal bulunamadı" | **Kanallar...** penceresinde başka bir kanala Reklam işareti koyun; Trade sadece şehirlerde çalışır. |
| Trade butonu çıkmıyor | Oyuncu grupta ve yanınızda olmalı. Su, yemek ya da kutu isteyende stok yetmeli, yoksa çubukta önce "Su yap" çıkar. Portal müşterisine tip için trade bir kez önerilir (portaldan sonra, önce tip açıksa portaldan önce); sonrası için satırındaki Trade butonunu kullanın. |
| Harfler yerine kutucuk | `/pf harf` yazıp `/reload` yapın. |
| Başımda işaret yok | Servis açık ve grupta olmalısınız; işaret tek tuşa bir sonraki basışınızla konur. Raidde işareti sadece lider ya da yardımcı koyabilir. |
| "PortalForever has been blocked from an action only available to the Blizzard UI" | 0.3.0 sürümü işareti kendiliğinden koymaya çalışıyordu; bu sürüm tuşunuzla koyar. Ignore'a basıp `/reload` yapın. |
| "Interface action failed because of an AddOn" | Sohbette oyunun durdurduğu işlem ve hemen önceki günlük satırları yazar. Bu satırların ekran görüntüsünü atın ya da `/reload` sonrası `WTF\Account\<hesap>\SavedVariables\PortalForever.lua` içindeki `log` listesini gönderin. `/pf log 50` daha fazlasını gösterir. |
| Scroll çalışmadı | Siz de oyuncu da hancısı olan bir hanın içinde olmalısınız. Çadır, kamp ateşi ve uyku tulumu sayılmaz. Scroll harcanmaz. |
| Çubukta scroll simgesi yok ya da `/pf go` bir şey yapmıyor | Scroll sadece WoW Forever'da var. Güncellemeden sonra oyunu yeniden başlatın: özellik yeni dosyalarla geldi. |

---

## Retail (Midnight)

Retail World of Warcraft için Portal Forever'ın ayrı bir derlemesi var, aynı indirmenin içindedir: oyun onu
`PortalForever/Retail` klasöründen kendisi yükler. Adı, penceresi, çubuğu,
komutları (`/pf`) ve ayarları aynıdır. Oyun farklı olduğu için farklı olanlar:

- **Bütün retail portalları**: Silvermoon City, Dornogal, Valdrakken, Oribos, iki Dalaran, Boralus / Dazar'alor,
  Shattrath, Stormshield / Warspear, Vale of Eternal Blossoms, Tol Barad, Theramore / Stonard ve eski başkentler.
  Sadece büyücünüzün bildiği portallara buton çıkar (çoğu portal eğitmeninden öğrenilir); çubuğun altında satırlar
  halinde, en kalabalık şehirler önce. Hiç portal bilmeyen büyücü hepsini gri görür.
- **Su ve yemek yerine Mana Bun**: retail'de tek bir Conjure Refreshment büyüsü var. "water", "food", "table" ve
  "mana buns" isteklerinin hepsi Mana Bun isteği sayılır. Büyük tip hediyesi 20 altın ve üstüne bir stack Mana Bun.
- **Rune of Portals, kutu açma ve mahsur oyuncu servisi yok**: retail portalları reagent istemez, scroll'lar WoW
  Forever eşyalarıdır.
- **Reklam Trade (Services) kanalına gider**; şehirlerde hizmet reklamı için olan kanal.
- **Midnight sohbet kuralları**: boss savaşında, Mythic+'da ve PvP'de oyun sohbeti addonlardan gizler; o sırada
  istekler görülmez.
- `/pf spells` her portal için oyunun "biliniyor mu" cevabını gösterir; gri kalan buton için.

<p align="center"><img src="media/retail_bar.png" alt="Retail'de çubuk: sıradaki iş, portal ve Mana Bun butonları, reklam borazanı"></p>

## Geliştiriciler için

### Dosyalar

```
PortalForever/              üç oyunun da addonu (bu klasör Interface\AddOns içine gider)
  PortalForever.toc         arayüz 16001 ve 11509, kayıtlı değişken PortalForeverDB
  Bindings.xml              tuş atamaları
  Data.lua                  şehirler, büyü ve eşya ID'leri, varsayılanlar, yazı yardımcısı (ns.T)
  Parser.lua                sohbet satırı -> istek (oyun çağrısı yok; oyun dışında test edilir)
  Core.lua                  sıra, davet, fısıltı, trade, tip, reklam, sıradaki iş, olaylar, komutlar
  Travel.lua                uzak bölgeye gitme: arama, fısıltı, scroll adımları (WoW Forever)
  UI.lua                    çubuk ve ana pencere
  TravelUI.lua              uzak bölge penceresi (WoW Forever)
  Media/Logo.tga            128x128 logo (pencere, addon listesi, boştaki çubuk)
  PortalForever_Standard.toc, Bindings_Standard.xml, Retail/
                            retail derlemesi (arayüz 120107; Mana Bun, retail portalları), sadece retail okur
retail/test/                retail derlemesinin testleri (npm install; npm test)
media/                      proje sayfaları için büyük logo, ikon önizlemesi
docs/index.html, docs/tr/, docs/guide/
                            GitHub Pages'teki etkileşimli kılavuz (İngilizce, Türkçe; yazılar sayfalarda, kod guide/ içinde)
tools/
  make_logo.py              logoyu ve oyun simgesini çizer (Python, Pillow, numpy)
  blur_names.ps1            oyun ekran görüntüsünü keser ve oyuncu isimlerini bulanıklaştırır
  test/                     sözdizimi kontrolü, ayrıştırıcı örnekleri, oyun taklitli çalıştırma
```

### Parçalar nasıl birlikte çalışır

- **Olaylar** (`Core.lua`): sohbet satırları `Parser.parse`'a, oradan `Core.handleRequest`'e gider. Grup
  değişiklikleri `Core.onRoster`'a, atılan büyüler `onSpell`'e, trade olayları `onTradeShow`, `snapshotTrade` ve
  `finishTrade`'e gider. Saniyede bir çalışan sayaç bayat davetleri düşürür, işi bitenleri çıkarır ve sessiz fısıltı
  sekmelerini kapatır.
- **Her değişiklikten sonra** `Core.changed()`, `UI.refresh()`'i çağırır. O da `Core.nextAction()`'dan sıradaki
  adımı alıp güvenli butonların özelliklerine yazar (`type` = spell, item ya da macro, `spell`, `item`, `unit`,
  işaret için `/tm` `macrotext`). Trade ve işaret sadece böyle bir tıklamayla olur, asla bir olaydan ya da
  zamanlayıcıdan değil. Özellikler
  savaşta asla değiştirilmez.
- **Yazılar:** gösterilen her metin `ns.T`'den geçer; `realLetters` açık değilse ş ğ ı, s g i olarak yazılır.
- **Dosyalar** BOM'suz UTF-8'dir; oyunun Lua 5.1'i onları bayt olarak okur.

### Testler

```powershell
cd tools\test
npm install
npm test
```

- `check.js` her Lua dosyasının sözdizimini kontrol eder (Lua 5.1 grameri). Sonra `parser_test.lua`'yı çalıştırır:
  her biri vermesi gereken istekle birlikte 39 sohbet satırı, artı harf dönüşümü.
- `sim.js` addonu taklit bir oyuna yükler; aramadan gruptan çıkmaya kadar bütün bir yolculuğu da dener. Su isteyen bir müşteriyi, portal isteyen bir
  müşteriyi ve bir "inv" fısıltısını sıradaki işe ve çubuk yazısına kadar yürütür.
- `npm run globals` her dosyanın kullandığı global adları listeler; unutulmuş bir `local`'ı bulmaya yarar.

### Logo

Logo, TranslateForever logosuyla aynı ailedendir ve aynı yöntemle, tamamen kodla çizilir (`tools/make_logo.py`,
TranslateForever'ın `docs/logo/make_logo.py` dosyasından). Arka plan, parlayan madalyon (altın baklava süslü altın ve
mavi halka, derin mavi disk) ve başlık aynıdır. Madalyonun içinde altın kilit taşlı ve altın basamaklı, altın
çerçeveli kemerli bir kapı durur; içinde mor-mavi bir portal döner.

```powershell
python tools\make_logo.py
```

`media/PortalForever_logo.png` (800 px), `media/PortalForever_logo-400.png`, oyun simgesi
`PortalForever/Media/Logo.tga` (128 px, sadece madalyon) ve `media/icon_preview.png` dosyalarını yazar. PORTAL /
FOREVER başlığı *Felix Titling* (`FELIXTI.TTF`, Windows ve Office ile gelir) yazı tipini kalınlaştırarak; altın
geçiş, koyu kontur, gölge ve üstte ince bir parlaklıkla kullanır. Yeni `Logo.tga`'dan sonra oyunu yeniden başlatın:
oyun yeni dosyaları sadece açılışta okur.

### Ekran görüntüleri

`media/` içindeki resimler oyunun kendi ekran görüntülerinden (`_forever_\Screenshots`) kesilir, oyuncu isimleri
bulanıklaştırılır:

```powershell
powershell -File tools\blur_names.ps1 WoWScrnShot.jpg media\shot_sales.png "410,125,880,612" "100,490,160,108"
```

Üçüncü değer ekran görüntüsünün saklanacak kısmıdır (x, y, genişlik, yükseklik); dördüncüsü kesilen resimde
bulanıklaştırılacak bir ya da daha fazla kutudur, `;` ile ayrılır.
