import os
import re
import fitz  # PyMuPDF
import chromadb
from sentence_transformers import SentenceTransformer

KANUNLAR_DIR = "."
DB_DIR = "chroma_db"
BATCH_SIZE = 64

KANUN_ISIMLERI = {
    "1.5.4857.pdf": "4857 Sayılı İş Kanunu",
    "1.5.6098.pdf": "6098 Sayılı Türk Borçlar Kanunu",
    "1.5.6102.pdf": "6102 Sayılı Türk Ticaret Kanunu",
}

print("Embedding modeli yükleniyor (ilk seferde ~450 MB indirir)...")
model = SentenceTransformer("paraphrase-multilingual-MiniLM-L12-v2")
chroma_client = chromadb.PersistentClient(path=DB_DIR)
collection = chroma_client.get_or_create_collection(name="turk_hukuku")

def pdf_metin_cikar(dosya_yolu: str) -> str:
    doc = fitz.open(dosya_yolu)
    return "\n".join(page.get_text("text") for page in doc)

def maddelere_bol(metin: str) -> list[str]:
    parcalar = re.split(r"(?=\n\s*(?:Madde|MADDE)\s+\d+)", metin)
    return [p.strip()[:2500] for p in parcalar if len(p.strip()) > 60]

def main():
    for dosya in sorted(os.listdir(KANUNLAR_DIR)):
        if not dosya.endswith(".pdf"):
            continue

        kanun_adi = KANUN_ISIMLERI.get(dosya, dosya.replace(".pdf", ""))
        print(f"İşleniyor: {kanun_adi} ({dosya})...")

        metin = pdf_metin_cikar(os.path.join(KANUNLAR_DIR, dosya))
        maddeler = maddelere_bol(metin)

        for i in range(0, len(maddeler), BATCH_SIZE):
            batch = maddeler[i : i + BATCH_SIZE]
            embeddings = model.encode(batch).tolist()
            ids = [f"{dosya}_{i + j}" for j in range(len(batch))]
            metadatas = [{"kanun": kanun_adi, "kaynak_dosya": dosya} for _ in batch]

            collection.upsert(
                ids=ids,
                documents=batch,
                embeddings=embeddings,
                metadatas=metadatas,
            )
            print(f"  -> {min(i + BATCH_SIZE, len(maddeler))}/{len(maddeler)} madde işlendi...", end="\r")

        print(f"\n  -> {len(maddeler)} madde ChromaDB'ye eklendi.")

    print(f"\nTamamlandı! Veritabanında toplam {collection.count()} kanun maddesi hazır.")

if __name__ == "__main__":
    main()
