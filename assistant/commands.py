import re
from collections import Counter


def normalize_words(value):
    text = " ".join(value) if isinstance(value, list) else str(value)
    return re.findall(r"[а-яёa-z0-9]+", text.lower())


class CommandMatcher:
    def __init__(self, config):
        self.names = [
            normalize_words(name)
            for name in config.get("names", [])
            if normalize_words(name)
        ]
        self.commands = config.get("commands", [])

    def find(self, phrase):
        words = normalize_words(phrase)

        for name_words in sorted(self.names, key=len, reverse=True):
            if words[:len(name_words)] != name_words:
                continue

            command_words = words[len(name_words):]
            for command in self.commands:
                expected_words = normalize_words(command.get("words", []))
                if not expected_words:
                    continue

                if command.get("strict_order", False):
                    matches = command_words == expected_words
                else:
                    matches = Counter(command_words) == Counter(expected_words)

                if matches:
                    return command

        return None
