"""Serialized request processing for a thread or a pipe."""

import json
import sys
from concurrent.futures import ThreadPoolExecutor

from .controller import Session


def execute(session, message):
    try:
        payload = session.handle(json.loads(message))
    except Exception as error:
        payload = {"error": str(error) or type(error).__name__}
    return json.dumps(payload, separators=(",", ":"))


def submit(pool, session, message, deliver):
    if message.strip() == "cancel":
        session.cancel.set()
        return
    session.cancel.clear()
    future = pool.submit(execute, session, message)
    future.add_done_callback(lambda job: deliver(job.result()))


if __name__ == "__main__":
    session = Session()
    with ThreadPoolExecutor(max_workers=1) as pool:
        for line in sys.stdin:
            submit(pool, session, line, lambda result: print(result, flush=True))
