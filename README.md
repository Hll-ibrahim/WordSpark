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


---


## 1. Flutter and FVM (Mobile Application)

WordSpark Mobile uses **FVM (Flutter Version Management)** to ensure that all team members use the same Flutter SDK version (3.44.4).

### Environment and Versions
* **Flutter:** 3.44.4
* **Dart:** 3.12.2
* **FVM:** 4.1.2

### Installation Steps

**1. Check FVM Installation:**
If it is already installed on your system, proceed directly to Step 3.
```bash
fvm --version
```

**2. Install FVM (If Not Installed):**
```bash
dart pub global activate fvm
```

**3. Configure the Project:**
After cloning the project, navigate to the mobile application directory and configure FVM to use Flutter 3.44.4.
```bash
cd wordspark_mobil
fvm use 3.44.4
```

**4. Verify the Installation:**
The expected output should show Flutter 3.44.4 and Dart 3.12.2.
```bash
fvm flutter --version
```

### Usage and Developer Notes
* **Running:** To ensure that the Flutter version managed specifically for WordSpark is used instead of the system-wide Flutter version, prefix Flutter commands with `fvm`.
```bash
fvm flutter pub get
fvm flutter run
```
* **Git Configuration:** The `.fvm/` directory is included in `.gitignore` and is not committed to the repository. Only the `.fvmrc` file is tracked in the repository.
* **VS Code Integration:** The project is configured so that VS Code can detect and use the SDK managed by FVM. When you first open the project, you may need to restart the terminal.

---

## 2. Docker (Local Development Environment)
The project has been Dockerized to standardize the development environment, minimize issues caused by operating system differences, and eliminate the need for a Python virtual environment (venv).

### Infrastructure and Versions
* **Python:** 3.12 (`python:3.12-slim` image)
* **Django:** 6.0.7
* **Dependencies:** Automatically installed from `requirements.txt` during the image build process.
* **Configuration Files:** `Dockerfile`, `docker-compose.yml`, and `.dockerignore` are located in the project root directory.

### Installation Steps
1. **Prerequisites:** Make sure Docker Desktop is installed on your computer and running in the background with the Docker Engine active.
2. **Navigate to the Project Directory:** Open a terminal and navigate to the project root directory, where the `manage.py` file is located.
3. **Build and Start the Container:** Run the following command to build the Docker image and start the container. This command should be used when setting up the project for the first time or whenever a new package is added to `requirements.txt`:

```bash
docker-compose up --build
