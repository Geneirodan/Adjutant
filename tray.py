import ctypes
import os
import sys
import threading
import traceback
from pathlib import Path

import pystray
from PIL import Image

from assistant.app import run
from assistant.audio import list_input_devices, save_selected_device
from assistant.config import DEFAULT_DEVICE, load_config
from assistant.home_assistant import HomeAssistantClient

LOG_FILE = Path(
    os.environ.get("LOCALAPPDATA", Path.home())
) / "Adjutant" / "adjutant.log"


def report_error(message, error):
    details = "".join(traceback.format_exception(type(error), error, error.__traceback__))
    try:
        LOG_FILE.parent.mkdir(parents=True, exist_ok=True)
        with LOG_FILE.open("a", encoding="utf-8") as log_file:
            log_file.write(details)
            log_file.write("\n")
    except OSError:
        pass

    full_message = f"{message}\n\n{error}\n\nDetails: {LOG_FILE}"
    if os.name == "nt":
        ctypes.windll.user32.MessageBoxW(
            None,
            full_message,
            "Adjutant error",
            0x10,
        )
    else:
        print(full_message)


def create_icon_image():
    application_root = Path(getattr(sys, "_MEIPASS", Path(__file__).resolve().parent))
    icon_file = application_root / "assets" / "adjutant.png"
    with Image.open(icon_file) as image:
        return image.convert("RGBA")


class RecognitionController:
    def __init__(self):
        self.device = int(load_config().get("device", DEFAULT_DEVICE))
        self.stop_event = None
        self.worker = None
        self.icon = None

    def start(self):
        self.stop_event = threading.Event()
        self.worker = threading.Thread(
            target=self._run,
            kwargs={
                "stop_event": self.stop_event,
                "device_override": self.device,
            },
            name="voice-recognition",
            daemon=True,
        )
        self.worker.start()

    def _run(self, **kwargs):
        try:
            run(**kwargs)
        except Exception as error:
            self.stop_event.set()
            report_error("Voice recognition failed.", error)
            if self.icon is not None:
                self.icon.stop()

    def stop(self):
        if self.stop_event is not None:
            self.stop_event.set()
        if self.worker is not None:
            self.worker.join(timeout=3)

    def select_device(self, device_index):
        self.device = device_index
        save_selected_device(device_index)
        self.stop()
        self.start()


def device_menu(controller):
    def select_device(device_index):
        def action(_icon, _item):
            try:
                controller.select_device(device_index)
            except Exception as error:
                report_error("Could not change the microphone.", error)

        return action

    def items():
        devices = list_input_devices()
        if not devices:
            yield pystray.MenuItem("No active input devices", None, enabled=False)
            return

        for index, device in devices:
            yield pystray.MenuItem(
                f"[{index}] {device['name']}",
                select_device(index),
                checked=lambda _, index=index: index == controller.device,
            )

    return pystray.Menu(items)


class ConnectionMonitor:
    def __init__(self, client):
        self.client = client
        self.status = "Checking..."
        self.icon = None
        self.stop_event = threading.Event()
        self.started = False
        self.worker = threading.Thread(
            target=self._monitor,
            name="home-assistant-status",
            daemon=True,
        )

    def start(self):
        self.started = True
        self.worker.start()

    def stop(self):
        self.stop_event.set()
        if self.started:
            self.worker.join(timeout=1)

    def _monitor(self):
        while not self.stop_event.is_set():
            self.status = self.client.check_connection()
            if self.icon is not None:
                self.icon.title = f"Adjutant — Home Assistant: {self.status}"
                self.icon.update_menu()
            self.stop_event.wait(30)


def main():
    controller = RecognitionController()
    monitor = ConnectionMonitor(HomeAssistantClient(load_config()))

    def exit_application(icon, _item):
        controller.stop()
        monitor.stop()
        icon.stop()

    try:
        icon = pystray.Icon(
            "adjutant",
            create_icon_image(),
            "Adjutant — Home Assistant: Checking...",
            menu=pystray.Menu(
                pystray.MenuItem("Select microphone", device_menu(controller)),
                pystray.MenuItem(
                    lambda _item: f"Home Assistant: {monitor.status}",
                    None,
                    enabled=False,
                ),
                pystray.MenuItem("Exit", exit_application),
            ),
        )
        controller.icon = icon
        monitor.icon = icon
        controller.start()
        monitor.start()

        icon.run()
    except Exception as error:
        report_error("Adjutant could not start.", error)
    finally:
        controller.stop()
        monitor.stop()


if __name__ == "__main__":
    main()
