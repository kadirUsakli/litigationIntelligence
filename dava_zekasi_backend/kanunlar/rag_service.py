import json
import chromadb
from dotenv import load_dotenv
from google import genai
from google.genai import types
from sentence_transformers import SentenceTransformer

load_dotenv()

DB_DIR = "chroma_db"
MODELLER = ["gemini-3.5-flash-lite", "gemini-3.8-flash"]

embed_model = SentenceTransformer("paraphrase-multilingual-MiniLM-L12-v2")
chroma_client = chromadb.PersistentClient(path=DB_DIR)
collection = chroma_client.get_or_create_collection(name="turk_hukuku")
genai_client = genai.Client(http_options=types.HttpOptions(timeout=35000))

def ilgili_maddeleri_getir(metin: str, top_k: int = 5):
    if collection.count() == 0:
        return []

    sorgu_vektoru = embed_model.encode([metin[:2500]]).tolist()
    sonuclar = collection.query(query_embeddings=sorgu_vektoru, n_results=top_k)

    maddeler = []
    for doc, meta in zip(sonuclar["documents"][0], sonuclar["metadatas"][0]):
        maddeler.append({
            "kanun": meta.get("kanun", "Bilinmiyor"),
            "icerik": doc,
        })
    return maddeler

def dava_analiz_et(dava_metni: str):
    ilgili_maddeler = ilgili_maddeleri_getir(dava_metni, top_k=5)
    baglam = "\n\n---\n\n".join(
        f"[{m['kanun']}]\n{m['icerik']}" for m in ilgili_maddeler
    )

    sistem_promptu = """Sen Türk hukuku konusunda uzman, avukatlara destek sağlayan bir yapay zeka asistanısın.
Sana verilen dava/dilekçe metnini ve RAG sisteminden getirilen ilgili kanun maddelerini kullanarak objektif, somut ve hukuki dayanaklı analiz yap.
Yanıtını SADECE geçerli bir JSON objesi olarak döndür.

Zorunlu JSON şeması:
{
  "baslik": "Evrak için kısa başlık (örn: Kıdem Tazminatı & İşe İade Dilekçesi)",
  "kategori": "İş Hukuku | Borçlar Hukuku | Ticaret Hukuku | Diğer",
  "ozet": "Dava/evrak konusunun 2-3 cümlelik net özeti",
  "ilgili_kanun_maddeleri": [
    {
      "kanun_ve_madde": "Örn: 4857 Sayılı İş Kanunu m. 17",
      "uygulama_yorumu": "Bu maddenin somut olayla ilişkisi"
    }
  ],
  "risk_analizi": [
    {
      "seviye": "Yüksek | Orta | Düşük",
      "aciklama": "Süre, zamanaşımı, ispat yükü veya usul riski"
    }
  ],
  "strateji_onerileri": [
    "Avukat için somut aksiyon veya savunma önerisi 1",
    "Avukat için somut aksiyon veya savunma önerisi 2"
  ]
}"""

    kullanici_promptu = f"""DAVA / EVRAK METNİ:
{dava_metni[:8000]}

İLGİLİ KANUN MADDELERİ (RAG KAYNAKLARI):
{baglam}
"""

    son_hata = None
    for model_adi in MODELLER:
        try:
            print(f"[AI] Deneniyor: {model_adi}")
            response = genai_client.models.generate_content(
                model=model_adi,
                contents=kullanici_promptu,
                config=types.GenerateContentConfig(
                    system_instruction=sistem_promptu,
                    response_mime_type="application/json",
                    temperature=0.2,
                ),
            )
            return json.loads(response.text)
        except Exception as e:
            son_hata = e
            print(f"[AI] {model_adi} hata verdi, sıradakine geçiliyor: {e}")

    raise RuntimeError(f"Tüm modeller başarısız oldu. Son hata: {son_hata}")
