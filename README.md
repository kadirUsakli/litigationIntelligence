# litigationIntelligence

**Dava Zekası (litigationIntelligence)**, avukatlar ve hukuk profesyonelleri için geliştirilmiş; dava dilekçelerini, ihtarnameleri ve hukuki evrakları **8 temel Türk Kanunu** üzerine kurulu **RAG (Retrieval-Augmented Generation)** mimarisiyle saniyeler içinde analiz eden yapay zeka destekli mobil hukuk asistanı uygulamasıdır.

---

## 🎯 Projenin Amacı

Hukuk pratiğinde yoğun evrak inceleme, ilgili kanun maddelerini tespit etme, süre/usul risklerini öngörme ve duruşma anında mevzuata hızla ulaşma süreçlerini hızlandırmak için tasarlanmıştır:

- **Çoklu Evrak Girişi:** Tekli/çoklu sayfa **Kamera Taraması (OCR)**, **PDF Belgesi**, **Galeri Fotoğrafı** ve **Metin ile Hızlı Analiz** seçenekleri.
- **Kanun Dayanaklı AI Raporu:** Dosya özeti, ilgili kanun maddeleri ve uygulama yorumları, risk analizi (`Yüksek / Orta / Düşük`) ve somut savunma/aksiyon stratejileri.
- **Kurumsal PDF Raporu & Paylaşım:** Analiz sonuçlarını Türkçe karakter destekli, kurumsal tasarımlı PDF raporu olarak oluşturup WhatsApp, E-posta veya Dosyalar üzerinden tek dokunuşla paylaşma.
- **Hızlı Mevzuat & Okuma Modu:** Duruşma veya inceleme anında 8 temel Türk Kanunu'nun kritik maddelerinde anlık arama, punto büyütme/küçültme (`A+ / A-`) ve kopyalama.
- **Çoklu Cihaz Bulut Senkronizasyonu:** Firebase Auth ve Cloud Firestore ile her kullanıcıya izole, tüm cihazlarda anlık senkronize evrak arşivi ve kalıcı Avukat/Baro profili.
- **Kurumsal Tasarım:** "Duruşma Dosyası Bordosu & Adliye Altını" tasarım diliyle Koyu (Gece Adliye) ve Açık (Gündüz Duruşma) tema desteği.

---

## 📱 Ekran Görüntüleri

### Karşılama & Tanıtım
| Evrak Analizi | Hızlı Mevzuat | Kurumsal PDF Raporu | Güvenli Evrak Arşivi |
| :---: | :---: | :---: | :---: |
| <img src="screenshots/onboarding_1.png" width="210" alt="Karşılama - Evrak Analizi" /> | <img src="screenshots/onboarding_2.png" width="210" alt="Karşılama - Hızlı Mevzuat" /> | <img src="screenshots/onboarding_3.png" width="210" alt="Karşılama - Kurumsal PDF Raporu" /> | <img src="screenshots/onboarding_4.png" width="210" alt="Karşılama - Güvenli Evrak Arşivi" /> |

### Kimlik Doğrulama & Ana Ekranlar
| Giriş Yap | Üye Ol | Ana Sayfa | Hızlı Mevzuat |
| :---: | :---: | :---: | :---: |
| <img src="screenshots/login.png" width="210" alt="Giriş Yap" /> | <img src="screenshots/register.png" width="210" alt="Üye Ol" /> | <img src="screenshots/home.png" width="210" alt="Ana Sayfa" /> | <img src="screenshots/legislation.png" width="210" alt="Hızlı Mevzuat ve Kritik Maddeler" /> |

### Evrak Arşivi, Profil & Kurumsal PDF Çıktısı
| Evrak Arşivi | Profil & Ayarlar | PDF Raporu (Sayfa 1) | PDF Raporu (Sayfa 2) |
| :---: | :---: | :---: | :---: |
| <img src="screenshots/documents.png" width="210" alt="Evrak Arşivi" /> | <img src="screenshots/profile.png" width="210" alt="Profil ve Ayarlar" /> | <img src="screenshots/pdf_report_1.png" width="210" alt="Kurumsal PDF Raporu Sayfa 1" /> | <img src="screenshots/pdf_report_2.png" width="210" alt="Kurumsal PDF Raporu Sayfa 2" /> |

### Yapay Zeka Analiz Raporu
| Dosya Özeti | Risk Analizi | İlgili Kanun Maddeleri | Strateji Önerileri |
| :---: | :---: | :---: | :---: |
| <img src="screenshots/analysis_summary.png" width="210" alt="Analiz Raporu - Dosya Özeti" /> | <img src="screenshots/analysis_risks.png" width="210" alt="Analiz Raporu - Risk Analizi" /> | <img src="screenshots/analysis_statutes.png" width="210" alt="Analiz Raporu - İlgili Kanun Maddeleri" /> | <img src="screenshots/analysis_strategy.png" width="210" alt="Analiz Raporu - Strateji Önerileri" /> |

---

## 🛠️ Kullanılan Teknolojiler

### Mobil Uygulama (Frontend)
- **Flutter & Dart** (`SDK ^3.13.2`) — iOS ve Android tek kod tabanı
- **Firebase Authentication** — E-posta/Şifre ve Google ile Giriş (`firebase_auth`, `google_sign_in`)
- **Cloud Firestore** — Kullanıcı bazlı gerçek zamanlı evrak ve profil senkronizasyonu (`cloud_firestore`)
- **PDF & Paylaşım** — `pdf`, `printing`, `path_provider`, `share_plus`
- **Dosya & Görüntü İşleme** — Yerel platform kanalı (Kamera / Galeri / OCR / Scoped Storage PDF okuma) ve `file_picker`
- **Ağ İletişimi** — `http` (FastAPI `/analyze-text` ve `/analyze-pdf` entegrasyonu)

### Yapay Zeka & Hukuk Sunucusu (Backend)
- **FastAPI & Uvicorn** — Yüksek performanslı REST API (`GET /health`, `POST /analyze-text`, `POST /analyze-pdf`)
- **ChromaDB** — Kalıcı vektör veritabanı (`turk_hukuku` koleksiyonu)
- **SentenceTransformers** — Çok dilli gömme modeli (`paraphrase-multilingual-MiniLM-L12-v2`)
- **Google Gemini API (`google-genai`)** — Yapılandırılmış JSON şeması ile hukuki analiz motoru
- **PyMuPDF (`fitz`)** — Mevzuat ve dava PDF'lerinden metin çıkarımı ve madde bazlı parçalama

### 📚 RAG Bilgi Tabanındaki 8 Temel Türk Kanunu

| Kısaltma | Kanun No | Kanun Adı |
| :---: | :---: | :--- |
| **TCK** | 5237 | Türk Ceza Kanunu |
| **CMK** | 5271 | Ceza Muhakemesi Kanunu |
| **TMK** | 4721 | Türk Medeni Kanunu |
| **HMK** | 6100 | Hukuk Muhakemeleri Kanunu |
| **İİK** | 2004 | İcra ve İflas Kanunu |
| **İş Kanunu** | 4857 | İş Kanunu |
| **TBK** | 6098 | Türk Borçlar Kanunu |
| **TTK** | 6102 | Türk Ticaret Kanunu |

---

## 📁 Proje Yapısı

```text
litigationIntelligence/
├── lib/
│   ├── main.dart                         # Uygulama giriş noktası ve Firebase başlatma
│   ├── models/
│   │   ├── document_item.dart            # Evrak ve analiz raporu veri modeli
│   │   └── legislation_data.dart         # 8 temel Türk Kanunu hızlı mevzuat verisi
│   ├── page/
│   │   ├── onboarding_page.dart          # Karşılama ve tanıtım ekranı
│   │   ├── auth_page.dart                # Giriş / Kayıt ve Google Sign-In
│   │   ├── home_page.dart                # Ana Sayfa, analiz akışları ve alt navigasyon
│   │   ├── document_page.dart            # Evrak Arşivi sekmesi
│   │   ├── profile_page.dart             # Profil, tema ve uygulama ayarları sekmesi
│   │   └── multi_page_scan_page.dart     # Çoklu sayfa kamera tarama önizleme ekranı
│   ├── services/
│   │   ├── auth_service.dart             # Kimlik doğrulama ve kalıcı profil servisi
│   │   ├── firestore_document_service.dart # Cloud Firestore senkronizasyon servisi
│   │   ├── legal_api_service.dart        # FastAPI istemcisi (/analyze-text, /analyze-pdf)
│   │   └── pdf_report_service.dart       # Kurumsal PDF analiz raporu oluşturucu
│   └── theme/
│       └── app_theme.dart                # Duruşma Bordosu & Adliye Altını temaları
├── dava_zekasi_backend/
│   └── kanunlar/
│       ├── main.py                       # FastAPI sunucusu
│       ├── rag_service.py                # ChromaDB + Gemini RAG analiz servisi
│       ├── ingest.py                     # 8 kanun PDF'ini vektör veritabanına aktarma
│       ├── requirements.txt              # Python bağımlılıkları
│       └── .env.example                  # Ortam değişkeni şablonu
└── screenshots/                          # Uygulama ekran görüntüleri
```

---

## 🚀 Kurulum Adımları

### Ön Gereksinimler
- **Flutter SDK** (`>= 3.13.2`) ve Dart
- **Python 3.10+**
- **Firebase Projesi** (Authentication + Cloud Firestore etkin)
- **Google Gemini API Anahtarı**

### 1. Repoyu Klonlayın

```bash
git clone https://github.com/kadirUsakli/litigationIntelligence.git
cd litigationIntelligence
```

### 2. Backend (FastAPI + ChromaDB RAG) Kurulumu

```bash
cd dava_zekasi_backend/kanunlar

# Sanal ortam oluşturun ve etkinleştirin
python3 -m venv venv
source venv/bin/activate   # Windows: venv\Scripts\activate

# Python bağımlılıklarını yükleyin
pip install -r requirements.txt

# Ortam değişkenlerini ayarlayın
cp .env.example .env
# .env dosyasını açıp GEMINI_API_KEY değerinizi girin
```

ChromaDB vektör veritabanını 8 Türk Kanunu PDF'leri ile oluşturmak (veya güncellemek) için:

```bash
python ingest.py
```

FastAPI sunucusunu yerel ağdan erişilebilir şekilde başlatın:

```bash
uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

Sunucunun çalıştığını doğrulamak için tarayıcıdan `http://127.0.0.1:8000/health` adresini açabilirsiniz.

### 3. Mobil Uygulama (Flutter) Kurulumu

Proje kök dizinine dönüp bağımlılıkları yükleyin:

```bash
cd ../..
flutter pub get
```

- **Firebase Yapılandırması:** Kendi Firebase projenize ait `google-services.json` (`android/app/`) ve `GoogleService-Info.plist` (`ios/Runner/`) dosyalarının yer aldığından emin olun (gerekirse `flutterfire configure` çalıştırın).
- **Backend Adresi:** [lib/services/legal_api_service.dart](lib/services/legal_api_service.dart) dosyasındaki `hostPort` değerini:
  - **iOS Simülatör** için `127.0.0.1:8000`
  - **Android Emülatör** için `10.0.2.2:8000`
  - **Fiziksel Cihaz (aynı Wi-Fi)** için bilgisayarınızın yerel IP adresi (`<YEREL_IP>:8000`) olacak şekilde ayarlayın.

Uygulamayı çalıştırın:

```bash
flutter run
```

---

## ⚠️ Yasal Uyarı

*Bu uygulama tarafından üretilen analizler, ilgili kanun atıfları ve strateji önerileri yalnızca ön değerlendirme ve karar destek amaçlıdır; kesin hukuki mütalaa niteliği taşımaz.*
