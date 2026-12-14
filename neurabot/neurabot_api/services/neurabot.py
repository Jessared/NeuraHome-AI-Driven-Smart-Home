import string
import random
import re
from collections import deque, Counter
from neurabot_api.utils.firebase_utils import smart_suggestion_ref, command_ref
from neurabot_api.utils.memory_handler import command_counter, command_sequences, save_memory
from neurabot_api.utils.fuzzy_matcher import fuzzy_find

# === Memory ===
context_memory = deque(maxlen=5)
last_user_command = None
pending_confirmation = None
pending_command = None

# ✅ Learn Sequence
def learn_command_sequence(command):
    global last_user_command
    if last_user_command:
        if last_user_command not in command_sequences:
            command_sequences[last_user_command] = {}
        command_sequences[last_user_command][command] = command_sequences[last_user_command].get(command, 0) + 1
    last_user_command = command
    command_counter[command] += 1
    save_memory()
    push_smart_suggestions(command)

def push_smart_suggestions(current_command):
    if current_command in command_sequences:
        next_commands = Counter(command_sequences[current_command])
        top_suggestions = [cmd for cmd, _ in next_commands.most_common(3)]
        smart_suggestion_ref.set(top_suggestions)

def get_most_common_commands(top_n=3):
    return [cmd for cmd, _ in command_counter.most_common(top_n)]

# ✅ Smart Reply
def generate_smart_reply(message):
    global pending_confirmation, pending_command

    message = message.lower().strip()
    message = message.translate(str.maketrans('', '', string.punctuation))

    if pending_confirmation:
        if 'yes' in message:
            command_ref.set(pending_command)
            confirmed = pending_command
            pending_command = None
            pending_confirmation = None
            learn_command_sequence(confirmed)
            return {'reply': f"Okay, executing: {confirmed}", 'send_command': confirmed}
        elif 'no' in message:
            pending_command = None
            pending_confirmation = None
            return {'reply': "Command cancelled.", 'send_command': None}
        else:
            return {'reply': "Please confirm with 'yes' or 'no'.", 'send_command': None}

    # === Keywords ===
    keywords = {
        'light': ['light', 'lamp', 'bulb'],
        'garage': ['garage'],
        'gate': ['gate'],
        'lock': ['lock', 'door'],
        'all': ['all', 'everything'],
        'help': ['help', 'assist', 'how'],
        'greeting': ['hello', 'hi'],
        'bye': ['bye', 'goodbye'],
        'thanks': ['thank', 'thanks', 'appreciate'],
    }

    actions = {
        'on': ['on', 'enable'],
        'off': ['off', 'disable'],
        'open': ['open'],
        'close': ['close'],
        'lock': ['lock', 'secure'],
        'unlock': ['unlock', 'unsecure'],
        'status': ['status', 'state', 'condition']
    }

    device = fuzzy_find(keywords, message)
    action = fuzzy_find(actions, message)

    # === GREETINGS ===
    if 'greeting' in message or device == 'greeting':
        return {'reply': random.choice(["Hello!", "Hi there!"]), 'send_command': None}

    # === GOODBYE ===
    if 'bye' in message or device == 'bye':
        return {'reply': random.choice(["Goodbye!", "See you later!"]), 'send_command': None}

    # === THANKS ===
    if 'thank' in message:
        return {'reply': "You're welcome!", 'send_command': None}

    # === HELP ===
    if 'help' in message:
        return {'reply': "You can say: 'turn on light 3', 'open garage', 'lock door'.", 'send_command': None}

    # === LIGHT COMMAND ===
    if device == 'light' and action in ['on', 'off']:
        if 'all' in message:
            command = f"light:{action} all"
            pending_confirmation = True
            pending_command = command
            return {'reply': f"Turn {action} all lights?", 'send_command': None}

        match = re.search(r'\blight\s+(\d)\b', message)
        if not match:
            match = re.search(r'\b(\d)\b', message)
        light_num = match.group(1) if match else '1'

        command = f"light:{action} {light_num}"
        pending_confirmation = True
        pending_command = command
        return {'reply': f"Turn {action} light {light_num}?", 'send_command': None}

    # === GARAGE ===
    if device == 'garage' and action in ['open', 'close']:
        command = f"garage:{action}"
        pending_confirmation = True
        pending_command = command
        return {'reply': f"Do you want to {action} the garage?", 'send_command': None}

    # === GATE ===
    if device == 'gate' and action in ['open', 'close']:
        command = f"gate:{action}"
        pending_confirmation = True
        pending_command = command
        return {'reply': f"Do you want to {action} the gate?", 'send_command': None}

    # === LOCK ===
    if device == 'lock' and action in ['on', 'off', 'lock', 'unlock']:
        command = f"lock:{action}"
        pending_confirmation = True
        pending_command = command
        return {'reply': f"Do you want to {action} the lock?", 'send_command': None}

    # === FALLBACK ===
    top_cmds = get_most_common_commands()
    return {'reply': f"I didn't get that. Try: {', '.join(top_cmds)}", 'send_command': None}
