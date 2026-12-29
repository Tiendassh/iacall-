from datetime import datetime, timezone
from typing import Literal

from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field

app = FastAPI(
    title="CÍRCULO API",
    version="0.1.0",
    description="Private, consent-first platform for adults.",
)

class AgeGateRequest(BaseModel):
    is_adult: bool
    terms_accepted: bool

class ConnectionRequest(BaseModel):
    target_profile_id: str = Field(min_length=1, max_length=80)
    intent: Literal["friendship", "dating", "group"] = "friendship"

@app.get("/health")
def health():
    return {
        "status": "ok",
        "service": "circulo-api",
        "time": datetime.now(timezone.utc).isoformat(),
        "stage": "bootstrap",
    }

@app.post("/v1/access/age-gate")
def age_gate(payload: AgeGateRequest):
    # This declaration is only a UI gate, NOT legal age verification.
    # Production must integrate a privacy-preserving age assurance provider.
    if not payload.is_adult or not payload.terms_accepted:
        raise HTTPException(status_code=403, detail="Access restricted to adults who accept the terms.")
    return {"accepted": True, "verification_required": True}

@app.get("/v1/features")
def features():
    return {
        "profiles": "planned",
        "mutual_connections": "planned",
        "private_chat": "planned",
        "group_chat": "planned",
        "private_media": "planned",
        "video_player_translation": {
            "transcription": "planned",
            "spanish_subtitles": "planned",
            "argentine_spanish_dubbing": "planned",
        },
        "voice_and_video_calls": "planned",
        "status": "bootstrap",
    }

@app.post("/v1/connections/requests")
def create_connection_request(payload: ConnectionRequest):
    # Deliberately disabled until authenticated identity, blocking,
    # consent records and persistence are implemented.
    raise HTTPException(
        status_code=501,
        detail="Connection requests are not enabled until authentication and consent storage are implemented.",
    )
