import sounddevice as sd

from .config import load_config, save_config


def list_input_devices():
    return [
        (index, device)
        for index, device in enumerate(sd.query_devices())
        if int(device["max_input_channels"]) > 0
    ]

def save_selected_device(device_index):
    config = load_config()
    config["device"] = device_index
    save_config(config)


def get_device_name(device_index):
    return sd.query_devices(device_index)["name"]
