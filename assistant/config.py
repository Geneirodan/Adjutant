import json
import sys
from pathlib import Path


if getattr(sys, "frozen", False):
    PROJECT_ROOT = Path(sys.executable).resolve().parent
else:
    PROJECT_ROOT = Path(__file__).resolve().parent.parent
CONFIG_FILE = PROJECT_ROOT / "config.json"
DEFAULT_DEVICE = 1


def load_config(config_file=CONFIG_FILE):
    if not config_file.exists():
        return {}

    with config_file.open("r", encoding="utf-8") as file:
        return json.load(file)


def save_config(config, config_file=CONFIG_FILE):
    with config_file.open("w", encoding="utf-8") as file:
        json.dump(config, file, ensure_ascii=False, indent=2)
        file.write("\n")
