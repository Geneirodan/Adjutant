import unittest

from assistant.commands import CommandMatcher


class CommandMatcherTests(unittest.TestCase):
    def setUp(self):
        self.matcher = CommandMatcher(
            {
                "names": ["Adjutant", "Assistant"],
                "commands": [
                    {
                        "words": ["turn", "on", "the", "light"],
                        "strict_order": False,
                        "output": "light on",
                    },
                    {
                        "words": ["turn", "off", "the", "light"],
                        "strict_order": True,
                        "output": "light off",
                    },
                ],
            }
        )

    def test_matches_name_and_command_without_strict_order(self):
        command = self.matcher.find("Adjutant, light the on turn")

        self.assertIsNotNone(command)
        self.assertEqual(command["output"], "light on")

    def test_matches_strict_order_command(self):
        command = self.matcher.find("Assistant, turn off the light")

        self.assertIsNotNone(command)
        self.assertEqual(command["output"], "light off")

    def test_rejects_unknown_name(self):
        self.assertIsNone(self.matcher.find("Computer, turn on the light"))

    def test_rejects_wrong_strict_order(self):
        self.assertIsNone(self.matcher.find("Assistant, light the turn off"))


if __name__ == "__main__":
    unittest.main()
