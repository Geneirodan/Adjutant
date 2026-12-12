import json
import sys
from copy import deepcopy
from pathlib import Path


def application_directory():
    """Return the directory containing the app or the source checkout."""
    if getattr(sys, "frozen", False):
        return Path(sys.executable).resolve().parent
    return Path(__file__).resolve().parent.parent


CONFIG_FILE = application_directory() / "config.json"
DEFAULT_DEVICE = 1
DEFAULT_CONFIG = {
    "device": DEFAULT_DEVICE,
    "home_assistant": {
        "url": "",
        "token": "",
        "entity_id": "light.lights",
    },
    "names": ["адъютант", "дежурный"],
    "commands": [
        {
            "words": ["включи", "свет"],
            "strict_order": False,
            "output": "COMMAND: TURN LIGHT ON",
            "service": "light.turn_on",
        },
        {
            "words": ["выключи", "свет"],
            "strict_order": False,
            "output": "COMMAND: TURN LIGHT OFF",
            "service": "light.turn_off",
        },
    ],
}


def load_config(config_file=None):
    config_file = CONFIG_FILE if config_file is None else Path(config_file)
    if not config_file.exists():
        config = deepcopy(DEFAULT_CONFIG)
        save_config(config, config_file)
        return config

    with config_file.open("r", encoding="utf-8") as file:
        return json.load(file)


def save_config(config, config_file=None):
    config_file = CONFIG_FILE if config_file is None else Path(config_file)
    config_file.parent.mkdir(parents=True, exist_ok=True)
    with config_file.open("w", encoding="utf-8") as file:
        json.dump(config, file, ensure_ascii=False, indent=2)
        file.write("\n")
