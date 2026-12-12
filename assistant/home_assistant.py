import os

import requests


class HomeAssistantClient:
    def __init__(self, config):
        home_assistant = config.get("home_assistant", {})
        self.entity_id = home_assistant.get("entity_id")
        self.url = str(
            home_assistant.get("url") or os.environ.get("HA_URL", "")
        ).rstrip("/")
        self.token = str(
            home_assistant.get("token") or os.environ.get("HA_TOKEN", "")
        )

    def check_connection(self):
        if not self.url or not self.token:
            return "Not configured"

        try:
            response = requests.get(
                f"{self.url}/api/",
                headers={"Authorization": f"Bearer {self.token}"},
                timeout=5,
            )
        except requests.RequestException:
            return "Unavailable"

        if response.status_code in (401, 403):
            return "Unauthorized"
        if response.ok:
            return "Connected"
        return f"HTTP {response.status_code}"

    def call_service(self, command):
        service = command.get("service")
        entity_id = command.get("entity_id", self.entity_id)

        if not service or not self.url or not self.token or not entity_id:
            print("Home Assistant is not configured: check url, token, and entity_id.")
            return

        data = dict(command.get("data", {}))
        data.setdefault("entity_id", entity_id)
        service_path = str(service).replace(".", "/", 1)

        try:
            response = requests.post(
                f"{self.url}/api/services/{service_path}",
                headers={
                    "Authorization": f"Bearer {self.token}",
                    "Content-Type": "application/json",
                },
                json=data,
                timeout=5,
            )
            response.raise_for_status()
            print("Home Assistant: command executed.")
        except requests.RequestException as error:
            print(f"Home Assistant error: {error}")
