"""Build a single ELF with Qt resources and an appended Python zip application."""

import platform
import subprocess
from pathlib import Path
from xml.etree import ElementTree as ET
from zipfile import ZipFile, ZIP_DEFLATED


def run(*args):
    subprocess.run(args, check=True)


def pkg(*args):
    return subprocess.check_output(["pkg-config", *args], text=True).strip()


def main(revision=None):
    kit = Path(pkg("--variable=libexecdir", "Qt6Core"))
    out = Path("dist") / f"Chronicle-0.3.0-prealpha-linux-{platform.machine()}"
    out.parent.mkdir(exist_ok=True)
    Path("build").mkdir(exist_ok=True)
    xml = ET.Element("RCC")
    resources = ET.SubElement(xml, "qresource", prefix="/")
    for folder in ("qml", "assets"):
        for file in sorted(Path(folder).rglob("*")):
            if file.suffix in {".qml", ".svg"} or file.name == "qmldir":
                ET.SubElement(resources, "file", alias=str(file)).text = "../" + str(file)
    ET.ElementTree(xml).write("build/resources.qrc")
    run(kit / "rcc", "build/resources.qrc", "-o", "build/resources.cpp")
    run(kit / "moc", "scripts/qt_host.cpp", "-o", "build/qt_host.moc")
    run("c++", "-O2", "-s", "-std=c++17", "-DCHRONICLE_BUNDLE", "-fPIC", "-Ibuild",
        "scripts/qt_host.cpp", "build/resources.cpp", "-o", out,
        *pkg("--cflags", "--libs", "Qt6Quick", "Qt6QuickControls2").split())
    with ZipFile(out, "a", ZIP_DEFLATED) as app:
        for file in sorted(Path("chronicle").glob("*.py")):
            app.write(file)
        app.writestr("__main__.py", 'import runpy\nrunpy.run_module("chronicle.worker", run_name="__main__")\n')
        app.write("LICENSE")
        if revision:
            app.writestr("REVISION", revision + "\n")
    print(out)


if __name__ == "__main__":
    main()
