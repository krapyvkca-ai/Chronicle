"""Serialized request processing for a thread or a pipe."""

import json
import sys

from .controller import Session


def execute(session, message):
    try:
        payload = session.handle(json.loads(message))
    except Exception as error:
        payload = {"error": str(error) or type(error).__name__}
    return json.dumps(payload, separators=(",", ":"))


if __name__ == "__main__":
    session = Session()
    for line in sys.stdin:
        print(execute(session, line), flush=True)
