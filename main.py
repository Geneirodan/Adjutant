from assistant.app import run
from assistant.audio import choose_input_device
import sys

if __name__ == "__main__":
    
    if sys.argv[1:] == ["device"]:
        device = choose_input_device()
    else:
        run()   
