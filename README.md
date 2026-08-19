## 1. Flutter ve FVM (Mobil Uygulama)

WordSpark mobil uygulamasında, tüm ekip üyelerinin aynı SDK sürümünü kullanmasını garanti altına almak için **FVM (Flutter Version Management)** kullanılmaktadır.

### Altyapı ve Sürümler
* **Flutter:** 3.44.4
* **Dart:** 3.12.2
* **FVM:** 4.1.2

### Kurulum Adımları

**1. FVM Kurulumunu Kontrol Edin:**
Bilgisayarınızda FVM'in kurulu olup olmadığını doğrulayın. Kuruluysa 3. adıma geçin.
```bash
fvm --version
```

**2. FVM'i Kurun (Kurulu Değilse):**
```bash
dart pub global activate fvm
```

**3. Projeyi Yapılandırın:**
Projeyi klonladıktan sonra terminalden mobil uygulama klasörüne gidin ve FVM ile ilgili sürümü çekin. Bu işlem `.fvmrc` dosyasındaki yapılandırmayı okur.
```bash
cd wordspark_mobil
fvm use 3.44.4
```

**4. Kurulumu Doğrulayın:**
Beklenen çıktı: Flutter 3.44.4 ve Dart 3.12.2 olmalıdır.
```bash
fvm flutter --version
```

### Kullanım ve Geliştirici Notları
* **Komut Çalıştırma:** Projede sistem geneli Flutter sürümü yerine WordSpark'a özel sürümün çalışması için tüm komutların başına `fvm` eklenmelidir.
```bash
fvm flutter pub get
fvm flutter run
```
* **Git Yapılandırması:** `.fvm/` klasörü `.gitignore` içindedir ve repoya atılmaz. Sadece `.fvmrc` dosyası repoda tutulur.
* **VS Code Entegrasyonu:** Proje, VS Code'un FVM tarafından yönetilen SDK'yı göreceği şekilde ayarlanmıştır. Projeyi ilk açtığınızda terminali yeniden başlatmanız gerekebilir.

---

## 2. Docker (Yerel Geliştirme Ortamı)

Projenin geliştirme ortamını standartlaştırmak, işletim sistemi farklılıklarından kaynaklı sorunları ve sanal ortam (`venv`) gereksinimini ortadan kaldırmak amacıyla proje Dockerize edilmiştir.

### Altyapı ve Sürümler
* **Python:** 3.12 (`python:3.12-slim` imajı)
* **Django:** 6.0.7
* **Bağımlılıklar:** `requirements.txt` üzerinden konteyner inşası sırasında otomatik yüklenir.
* **Yapılandırma Dosyaları:** `Dockerfile`, `docker-compose.yml` ve `.dockerignore` projenin ana dizinindedir.

### Kurulum Adımları

**1. Ön Koşulu Sağlayın:**
Bilgisayarınızda Docker Desktop'ın kurulu ve arka planda çalışıyor ("Engine running") olduğundan emin olun.

**2. Proje Dizinine Gidin:**
Terminali açarak projenin ana dizinine (`manage.py` dosyasının bulunduğu klasör) geçiş yapın.

**3. Konteyneri İnşa Edin ve Başlatın:**
Projeyi ilk kez kurarken veya `requirements.txt` dosyasına yeni bir paket eklendiğinde imajı yeniden oluşturarak ayağa kaldırmak için aşağıdaki komutu kullanın:
```bash
docker-compose up --build
```
