from fastapi import APIRouter
from ..models.message_model import MessageModel
from neurabot_api.services import neurabot

router = APIRouter()

@router.post("/smart-reply")
async def get_smart_reply(message: MessageModel):
    result = neurabot.generate_smart_reply(message.message)
    return result
