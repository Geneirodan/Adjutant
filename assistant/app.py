import json
import queue
import threading
import sounddevice as sd
from vosk import KaldiRecognizer, Model, SetLogLevel

from .commands import CommandMatcher
from .config import DEFAULT_DEVICE, load_config
from .home_assistant import HomeAssistantClient


def run(stop_event=None, device_override=None):
    if stop_event is None:
        stop_event = threading.Event()

    config = load_config()
    device = (
        device_override
        if device_override is not None
        else int(config.get("device", DEFAULT_DEVICE))
    )
    matcher = CommandMatcher(config)
    home_assistant = HomeAssistantClient(config)

    SetLogLevel(-1)
    print("Loading the model...")
    model = Model(lang="ru")

    info = sd.query_devices(device)
    rate = int(info["default_samplerate"])
    recognizer = KaldiRecognizer(model, rate)
    audio_queue = queue.Queue()

    def callback(indata, _frames, _time_info, status):
        if status:
            print(status)
        audio_queue.put(bytes(indata))

    print("System ready.")
    print("Waiting for commands in the format: name, command.")
    print("Press Ctrl+C to exit.")

    try:
        with sd.RawInputStream(
            device=device,
            samplerate=rate,
            channels=1,
            dtype="int16",
            blocksize=4000,
            callback=callback,
        ):
            while not stop_event.is_set():
                try:
                    data = audio_queue.get(timeout=0.2)
                except queue.Empty:
                    continue

                if recognizer.AcceptWaveform(data):
                    result = json.loads(recognizer.Result())
                    phrase = result.get("text", "").lower().strip()

                    if phrase:
                        print("RECOGNIZED:", phrase)

                        command = matcher.find(phrase)
                        if command:
                            print(command.get("output", "COMMAND ACCEPTED"))
                            home_assistant.call_service(command)

    except KeyboardInterrupt:
        print("Finished.")
