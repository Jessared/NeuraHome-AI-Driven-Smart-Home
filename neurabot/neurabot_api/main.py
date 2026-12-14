from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from neurabot_api.services.neurabot import generate_smart_reply, learn_command_sequence
from neurabot_api import config

app = FastAPI()

# CORS setup
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# === API Models ===
class ChatRequest(BaseModel):
    message: str

class ThresholdRequest(BaseModel):
    threshold: int

# === Main Smart Reply Endpoint ===
@app.post("/neura-reply")
async def neura_reply(request: ChatRequest):
    message = request.message

    # ✅ First generate smart reply
    smart_reply = generate_smart_reply(message)

    # ✅ Only learn if it contains a confirmed command
    if smart_reply.get("send_command"):
        learn_command_sequence(smart_reply["send_command"])

    return {
        "smart_reply": smart_reply
    }

# === Dynamic Threshold Update Endpoint ===
@app.post("/fuzzy-threshold")
async def update_fuzzy_threshold(request: ThresholdRequest):
    if 50 <= request.threshold <= 100:
        config.fuzzy_threshold = request.threshold
        return {"message": "Fuzzy threshold updated successfully.", "new_threshold": config.fuzzy_threshold}
    else:
        return {"message": "Threshold must be between 50 and 100."}
