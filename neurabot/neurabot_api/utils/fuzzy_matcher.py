from rapidfuzz import process
from neurabot_api.config import fuzzy_threshold  # Import the current threshold

def fuzzy_find(word_list, text):
    words = text.split()

    # Try matching entire message
    for key, vals in word_list.items():
        result = process.extractOne(
            text,
            vals,
            score_cutoff=fuzzy_threshold
        )
        if result:
            match, score, _ = result
            return key

    # Try matching individual words
    for word in words:
        for key, vals in word_list.items():
            result = process.extractOne(
                word,
                vals,
                score_cutoff=fuzzy_threshold
            )
            if result:
                match, score, _ = result
                return key

    return None
