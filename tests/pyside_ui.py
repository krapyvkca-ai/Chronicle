"""Optional end-to-end PySide run. No provider/network use or real agent launch."""

import os
import sys
import tempfile
import time
import traceback
from pathlib import Path

from fixture import fixture


def check(window):
    from PySide6.QtCore import QCoreApplication, QTimer
    from PySide6.QtQml import QQmlEngine, QQmlExpression

    def run(source):
        expr = QQmlExpression(QQmlEngine.contextForObject(window), window, source)
        value = expr.evaluate()
        if expr.hasError():
            raise RuntimeError(expr.error().toString())
        return value[0] if isinstance(value, tuple) else value

    def scenario():
        while run("Store.busy || Hub.pending"):
            yield
        assert run("Store.graph.nodes.length===8 && Hub.agents[0].path.endsWith('/codex')")
        run("Store.go('Agent Hub'); Hub.link('codex',Store.repo.path); Config.set('remember',true)")
        while run("Hub.pending"):
            yield
        assert run("hubView.linked && hubView.visible")
        for n in range(2):
            run("""Store.confirm('Test launch?', 'Isolated test executable', 'launch',
                {key:'codex', binary:Hub.agents[0].path, path:Store.repo.path,
                 title:'Test', prompt:'Review', confirmed:true})""")
            assert run("modal.visible && Hub.sessions.length") == n
            run("modal.submit()")
            while run("Hub.pending"):
                yield
        assert run("Hub.running.length===2 && !!hubView.session")
        run("Store.request('refresh')")
        while run("Store.busy || Hub.running.length"):
            yield
        assert run("Hub.sessions.every(s => s.status==='Completed' && s.answer==='Checked')")
        assert run("Hub.archive.length===2 && !Hub.storage.saved.includes('Checked')")
        run("Store.openChanges(hubView.session.path)")
        while run("Store.busy"):
            yield
        assert run("Store.page==='Changes' && Store.workingPatch.length>0")
        run("Store.go('Settings'); preferences.select('Appearance'); Config.set('theme','Light')")
        assert run("T.light && preferences.build.includes('PySide6')")
        run("Hub.clearHistory()")
        while run("Hub.pending"):
            yield
        assert run("!Hub.history.length")
        print("PySide6 UI: concurrent CLI fixtures, Git refresh, Changes, storage and theme passed")

    started = time.monotonic()
    states = scenario()

    def advance():
        try:
            if time.monotonic()-started > 12:
                raise TimeoutError
            next(states)
            QTimer.singleShot(30, advance)
        except StopIteration:
            window.close()
        except Exception:
            traceback.print_exc()
            QCoreApplication.exit(1)
    QTimer.singleShot(30, advance)


with tempfile.TemporaryDirectory() as private:
    os.environ.update(HOME=private, XDG_CONFIG_HOME=private, XDG_DATA_HOME=private,
                      XDG_CACHE_HOME=private, QT_QPA_PLATFORM="offscreen", QT_QUICK_BACKEND="software",
                      GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM="1",
                      PATH=private + ":/usr/bin:/bin")
    exe = Path(private) / "codex"
    exe.write_text("""#!/bin/sh
test "$*" = "exec --json --ephemeral --sandbox read-only -" || exit 2
test "$(cat)" = Review || exit 3
echo '{"type":"turn.started"}'
sleep 1
echo '{"type":"item.completed","item":{"type":"agent_message","text":"Checked"}}'
echo '{"type":"turn.completed"}'
""")
    exe.chmod(0o700)
    sys.argv[1:] = [str(fixture())]
    from main import launch
    sys.exit(launch(check))
