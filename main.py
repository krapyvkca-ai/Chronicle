"""Chronicle's PySide6 desktop entry point."""

import os
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from chronicle import VERSION
from chronicle.controller import Session
from chronicle.worker import submit, Hub

ROOT = Path(__file__).resolve().parent


def launch(on_loaded=None):
    from PySide6.QtCore import QObject, QUrl, Signal, Slot
    from PySide6.QtGui import QGuiApplication, QIcon
    from PySide6.QtQml import QQmlApplicationEngine
    from PySide6.QtQuickControls2 import QQuickStyle

    class Bridge(QObject):
        received = Signal(str)

        @Slot(str)
        def copyDiagnostics(self, text):
            app.clipboard().setText(text)

        @Slot(result=str)
        def buildInfo(self):
            from PySide6.QtCore import qVersion, QSysInfo
            return f"PySide6 Qt {qVersion()} · {QSysInfo.buildCpuArchitecture()}"

        @Slot(QUrl, result=str)
        def localPath(self, url):
            return url.toLocalFile()

        @Slot(str)
        def send(self, message):
            submit(pool, session, message, self.received.emit, hub)

    app = QGuiApplication(sys.argv)
    app.setOrganizationName("Chronicle")
    app.setApplicationName("Chronicle")
    app.setApplicationVersion(VERSION)
    app.setWindowIcon(QIcon(str(ROOT / "assets/chronicle.svg")))
    QQuickStyle.setStyle("Basic")
    session = Session()
    hub = Hub()
    app.aboutToQuit.connect(hub.close)
    with ThreadPoolExecutor(max_workers=1) as pool:
        host = Bridge()
        engine = QQmlApplicationEngine()
        engine.rootContext().setContextProperty("bridge", host)
        engine.rootContext().setContextProperty("initialPath", os.path.abspath(sys.argv[1])
                                                if len(sys.argv) > 1 else "")
        engine.load(QUrl.fromLocalFile(str(ROOT / "qml/Main.qml")))
        if not engine.rootObjects():
            return 1
        if on_loaded:
            on_loaded(engine.rootObjects()[0])
        return app.exec()


if __name__ == "__main__":
    try:
        sys.exit(launch())
    except ModuleNotFoundError as exc:
        if not exc.name.startswith("PySide6"):
            raise
        sys.exit("PySide6 is missing. Run ./run.sh to set up Chronicle.")
