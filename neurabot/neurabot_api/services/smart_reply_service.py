from neurabot_api.services import neurabot

def get_smart_reply(message: str):
    return neurabot.generate_smart_reply(message)
