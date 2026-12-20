#include "profile.h"
#include "intro.h"
#include "benchmark.h"
// Exercise the actual QML scene in a private settings directory.
#include <QQmlExpression>
#include <QTimer>
#include <QtTest/QTest>

void capture(QQuickWindow *window) {
    if (QCoreApplication::arguments().value(2) == "--bench") return benchmark(window);
    if (QCoreApplication::arguments().value(2) == "--profile") return profileWindow(window);
    if (QCoreApplication::arguments().value(2) == "--intro") return checkIntro(window, QCoreApplication::arguments().contains("--record"));
    auto timer = new QTimer(window);
    QObject::connect(timer, &QTimer::timeout, window, [window, step=0]() mutable {
        auto run = [window](QString expression) {
            QQmlExpression script(qmlContext(window), window, expression);
            QVariant result = script.evaluate();
            if (script.hasError()) qFatal("%s", qPrintable(script.error().toString()));
            return result;
        };
        auto save = [window](QString name) {
            if (!window->grabWindow().save("build/" + name + ".png"))
                qFatal("Failed to capture window");
        };
        if (run("Store.busy").toBool()) return;
        switch (step++) {
        case 0:
            run("welcomeView.finish()");
            run("Store.request('open', Qt.application.arguments[2])");
            break;
        case 1:
            if (run("Store.graph.nodes.length").toInt() != 8) qFatal("Unexpected history");
            run("if (Hub.agents[0]?.path) Hub.link('codex',Store.repo.path); Store.go('Agent Hub')");
            QTest::qWait(280);
            save("hub-check");
            run("Store.go('Overview')");
            QTest::qWait(280);
            save("overview");
            run("Store.go('History')");
            break;
        case 2:
            save("history");
            save("indicator");
            run("Store.go('Changes')");
            break;
        case 3:
            if (!run("Store.workingPatch.length").toInt()) qFatal("No working patch");
            save("changes");
            run("Store.go('Settings')");
            break;
        case 4:
            save("settings");
            run("Store.go('Branches')");
            break;
        case 5:
            save("branches");
            window->resize(960,640);
            run("Store.go('Overview')");
            break;
        case 6:
            save("small");
            window->resize(1920,1200);
            run("T.scale=1.25; T.light=true; Store.go('History')");
            break;
        case 7:
            save("large");
            run("T.light=false; T.scale=1; Store.go('Changes'); Store.newBranch()");
            window->resize(1280,800);
            break;
        case 8:
            save("dialog");
            run("modal.close()");
            QTest::mouseClick(window, Qt::LeftButton, {}, QPoint(538, 180));
            break;
        case 9:
            if (run("Store.staged").toInt() != 2) qFatal("Stage button failed");
            run("Store.toggleFile(Store.changes.findIndex(f => f.path === 'keys.py'))");
            break;
        case 10:
            if (run("Store.staged").toInt() != 1) qFatal("Unstage failed");
            run("Store.draft = 'Document the map'");
            break;
        case 11:
            QTest::mouseClick(window, Qt::LeftButton, {}, QPoint(390, 745));
            if (!run("modal.visible && modal.op==='commit'").toBool()) qFatal("No commit confirmation");
            run("modal.submit()");
            break;
        case 12:
            if (!run("Store.current.title === 'Document the map' && !Store.draft").toBool())
                qFatal("Commit failed");
            run("Store.newBranch(); branchName.text='review'; modal.submit()");
            break;
        case 13:
            if (!run("Store.local.some(b => b.name==='review')").toBool()) qFatal("Branch failed");
            run("Store.request('switch','review')");
            break;
        case 14:
            if (run("Store.repo.branch").toString() != "review") qFatal("Switch failed");
            run("Store.go('History')");
            break;
        case 15:
            QTest::mouseClick(window, Qt::LeftButton, {}, QPoint(1136,148));
            break;
        case 16:
            save("fit");
            QTest::mouseClick(window, Qt::LeftButton, {}, QPoint(534, 359));
            break;
        case 17:
            if (run("Store.selected").toInt() != 2) qFatal("Node selection failed");
            save("selection");
            run("Store.request('open', Qt.application.arguments[3])");
            break;
        case 18: {
            auto timeline = window->findChild<QObject *>("timeline");
            if (!timeline || !run("Store.repo.more && Store.graph.nodes.length===4000").toBool())
                qFatal("Unexpected history window");
            if (timeline->property("scrollX").toReal() < 300000) qFatal("HEAD outside viewport");
            save("long");
            run("Store.request('more')");
            break;
        }
        case 19:
            if (!run("!Store.repo.more && Store.graph.nodes.length===4100").toBool())
                qFatal("History paging failed");
            run("workspaceView.hidePaths=true; Store.updateProject(Store.repo.path, {pinned:true, group:'Experiments'}); Store.go('Workspace')");
            break;
        case 20:
            if (!run("Store.projects[Store.repo.path].dirty === 0 && Store.recent[0].pinned").toBool())
                qFatal("Workspace failed");
            save("workspace");
            run("Store.request('open', Qt.application.arguments[4])");
            break;
        case 21:
            run("Store.go('Merge Studio')");
            break;
        case 22:
            QTest::mouseClick(window, Qt::LeftButton, {}, QPoint(262, 138));
            break;
        case 23:
            if (!run("studioView.blocks.length===1").toBool()) qFatal("Missing conflict block");
            save("merge");
            run("studioView.use('incoming')");
            break;
        case 24:
            if (run("studioView.blocks.length").toInt()) qFatal("Block selection failed");
            run("Store.go('Contributors')");
            break;
        case 25:
            if (run("Store.people.length").toInt() < 1) qFatal("Missing contributor data");
            save("contributors");
            run("Store.request('tree',Store.current.oid)");
            break;
        case 26:
            if (!run("Store.tree.entries.length > 0").toBool()) qFatal("Empty snapshot");
            run("Store.request('blob',0)");
            break;
        case 27:
            if (!run("!!Store.blob.name").toBool()) qFatal("Snapshot preview failed");
            save("snapshot");
            run("Store.request('resolve',{index:0,text:'size = 10\\n'})");
            break;
        case 28:
            if (!run("!Store.editingMerge && Store.conflicts.length===0").toBool()) qFatal("Could not save resolution");
            run("Store.request('finish')");
            break;
        case 29:
            if (!run("!Store.operation").toBool()) qFatal("Could not finish merge");
            run("Store.request('open',Qt.application.arguments[2])");
            break;
        case 30:
            run("Store.go('Changes')");
            break;
        case 31:
            QTest::mouseClick(window, Qt::LeftButton, {}, QPoint(1190,135));
            break;
        case 32:
            save("split");
            run("Store.go('Branches'); branchView.section='Stashes'; Store.request('stash','Work in progress')");
            break;
        case 33:
            if (!run("Store.stashes.length === 1").toBool()) qFatal("Could not stash");
            save("stashes");
            run("branchView.section='Remotes'; Store.request('addRemote',{name:'local',url:Qt.application.arguments[3]})");
            break;
        case 34:
            if (!run("Store.remotes.length === 1").toBool()) qFatal("Missing remote");
            save("remotes");
            window->resize(1920,1080);
            run("Store.go('History')");
            break;
        case 35:
            save("fullhd");
            window->resize(1280,800);
            run("toast.showing=false; Store.go('Agent Hub')");
            break;
        case 36:
            save("agents");
            run("Store.category='Motion'; Store.go('Settings')");
            break;
        case 37:
            save("motion");
            run("preferences.select('Appearance'); Config.set('theme','Light')");
            break;
        case 38:
            if (!run("T.light").toBool()) qFatal("Theme");
            save("light");
            run("preferences.select('Performance')");
            break;
        case 39:
            save("performance");
            run("preferences.select('Git')");
            break;
        case 40:
            if (!run("!!Store.diagnostics.version").toBool()) qFatal("No Git version");
            run("preferences.select('Agents')");
            break;
        case 41:
            run("preferences.select('About')");
            break;
        case 42:
            save("about");
            window->close();
            QCoreApplication::quit();
        }
    });
    timer->start(550);
}
