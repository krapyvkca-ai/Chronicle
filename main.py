"""Chronicle's PySide6 desktop entry point."""

import os
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from chronicle import VERSION
from chronicle.controller import Session
from chronicle.worker import execute

ROOT = Path(__file__).resolve().parent


def launch():
    from PySide6.QtCore import QObject, QUrl, Signal, Slot
    from PySide6.QtGui import QGuiApplication, QIcon
    from PySide6.QtQml import QQmlApplicationEngine
    from PySide6.QtQuickControls2 import QQuickStyle

    class Bridge(QObject):
        received = Signal(str)

        @Slot(QUrl, result=str)
        def localPath(self, url):
            return url.toLocalFile()

        @Slot(str)
        def send(self, message):
            future = pool.submit(execute, session, message)
            future.add_done_callback(lambda job: self.received.emit(job.result()))

    app = QGuiApplication(sys.argv)
    app.setOrganizationName("Chronicle")
    app.setApplicationName("Chronicle")
    app.setApplicationVersion(VERSION)
    app.setWindowIcon(QIcon(str(ROOT / "assets/chronicle.svg")))
    QQuickStyle.setStyle("Basic")
    session = Session()
    with ThreadPoolExecutor(max_workers=1) as pool:
        host = Bridge()
        engine = QQmlApplicationEngine()
        engine.rootContext().setContextProperty("bridge", host)
        engine.rootContext().setContextProperty("initialPath", os.path.abspath(sys.argv[1])
                                                if len(sys.argv) > 1 else "")
        engine.load(QUrl.fromLocalFile(str(ROOT / "qml/Main.qml")))
        if not engine.rootObjects():
            return 1
        return app.exec()


if __name__ == "__main__":
    try:
        sys.exit(launch())
    except ModuleNotFoundError as exc:
        if not exc.name.startswith("PySide6"):
            raise
        sys.exit("PySide6 is missing. Run ./run.sh to set up Chronicle.")
