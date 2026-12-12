import fitz  # PyMuPDF
from fastapi import FastAPI, UploadFile, File, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from rag_service import dava_analiz_et

app = FastAPI(title="Dava Zekası API", version="1.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

class TextRequest(BaseModel):
    text: str
    sayfa_sayisi: int = 1

@app.get("/health")
def health_check():
    return {"status": "ok", "service": "Dava Zekası AI Backend"}

@app.post("/analyze-pdf")
async def analyze_pdf(file: UploadFile = File(...)):
    if not file.filename.lower().endswith(".pdf"):
        raise HTTPException(status_code=400, detail="Lütfen sadece PDF dosyası yükleyin.")

    icerik = await file.read()
    try:
        doc = fitz.open(stream=icerik, filetype="pdf")
        sayfa_sayisi = len(doc)
        metin = "\n".join(page.get_text("text") for page in doc).strip()
    except Exception as e:
        raise HTTPException(status_code=400, detail=f"PDF okunamadı: {str(e)}")

    if len(metin) < 30:
        raise HTTPException(
            status_code=400,
            detail="PDF içinden yeterli metin çıkarılamadı (taranmış görsel PDF olabilir).",
        )

    analiz = dava_analiz_et(metin)
    analiz["sayfa_sayisi"] = sayfa_sayisi
    analiz["dosya_adi"] = file.filename
    return analiz

@app.post("/analyze-text")
def analyze_text(req: TextRequest):
    if len(req.text.strip()) < 20:
        raise HTTPException(status_code=400, detail="Analiz için en az 20 karakter metin gerekli.")

    analiz = dava_analiz_et(req.text)
    analiz["sayfa_sayisi"] = req.sayfa_sayisi
    return analiz
