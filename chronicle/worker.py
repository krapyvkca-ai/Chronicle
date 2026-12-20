"""Serialized request processing for a thread or a pipe."""

import json
import sys
from concurrent.futures import ThreadPoolExecutor

from .controller import Session
from .hub import Hub


def execute(session, message):
    try:
        payload = session.handle(json.loads(message))
    except Exception as error:
        payload = {"error": str(error) or type(error).__name__}
    return json.dumps(payload, separators=(",", ":"))


def submit(pool, session, message, deliver, hub=None):
    if hub and message.lstrip().startswith('{"hub":'):
        def control():
            try:
                return json.dumps(hub.handle(json.loads(message)))
            except Exception:
                return json.dumps(dict(hub="error", error="Agent control unavailable."))
        future = hub.queue.submit(control)
        future.add_done_callback(lambda job: None if job.cancelled() else deliver(job.result()))
        return
    if message.strip() == "cancel":
        session.cancel.set()
        return
    session.cancel.clear()
    future = pool.submit(execute, session, message)
    future.add_done_callback(lambda job: deliver(job.result()))


if __name__ == "__main__":
    session = Session()
    hub = Hub()
    from threading import Lock
    output = Lock()

    def deliver(result):
        with output:
            print(result, flush=True)

    with ThreadPoolExecutor(max_workers=1) as pool:
        try:
            for line in sys.stdin:
                submit(pool, session, line, deliver, hub)
        finally:
            hub.close()
