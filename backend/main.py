from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from openai import OpenAI
import requests
import os
from dotenv import load_dotenv

# Import auth routes
from auth import router as auth_router

# Load environment variables
load_dotenv()
OPENAI_API_KEY = os.getenv("OPENAI_API_KEY")
YOUTUBE_API_KEY = os.getenv("YOUTUBE_API_KEY")

app = FastAPI()
client = OpenAI(api_key=OPENAI_API_KEY)

# ✅ Enable CORS for Flutter app
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],   # ⚠️ Replace with your frontend IP/domain in production
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Mount authentication routes
app.include_router(auth_router, prefix="/auth", tags=["auth"])

# ===============================
# 🔹 Auto-detect server IP
# ===============================
@app.get("/ping")
async def ping(request: Request):
    """
    Returns the server's IP and port as seen by the client.
    Helps Flutter auto-detect backend without hardcoding.
    """
    return {
        "server_ip": request.url.hostname,
        "server_port": request.url.port or 8000
    }

# ===============================
# Notes API
# ===============================
class NoteRequest(BaseModel):
    subject: str
    board: str
    class_: str
    topic: str
    additionalDetail: str
    language: str
    detailedness: float

@app.post("/generate-note")
async def generate_note(req: NoteRequest):
    # Map detailedness slider into labels
    detail_level = (
        "Basic" if req.detailedness < 0.25 else
        "Moderate" if req.detailedness < 0.5 else
        "Detailed" if req.detailedness < 0.75 else
        "Very Detailed"
    )

    # === AI Notes Generation ===
    prompt = f"""
    Generate {detail_level} educational notes in {req.language}.
    Subject: {req.subject}
    Board/University: {req.board}
    Class/Semester: {req.class_}
    Topic: {req.topic}
    Additional details: {req.additionalDetail}
    """

    response = client.chat.completions.create(
        model="gpt-4o-mini",
        messages=[
            {"role": "system", "content": "You are a helpful teacher creating structured notes for students."},
            {"role": "user", "content": prompt}
        ],
        max_tokens=600
    )

    note = response.choices[0].message.content.strip()

    # === YouTube Recommendations ===
    search_query = f"{req.subject} {req.topic} lecture for {req.board} class {req.class_} in {req.language}"
    yt_url = "https://www.googleapis.com/youtube/v3/search"
    yt_params = {
        "part": "snippet",
        "q": search_query,
        "type": "video",
        "maxResults": 5,
        "key": YOUTUBE_API_KEY
    }

    yt_response = requests.get(yt_url, params=yt_params)
    videos = []
    if yt_response.status_code == 200:
        yt_data = yt_response.json()
        for item in yt_data.get("items", []):
            videos.append({
                "title": item["snippet"]["title"],
                "videoId": item["id"]["videoId"],
                "thumbnail": item["snippet"]["thumbnails"]["high"]["url"]
            })

    return {"note": note, "recommendations": videos}
