#include <QQmlExpression>
#include <QSettings>
#include <QTimer>

void seedFoundation() {
    QSettings store;
    store.beginGroup("desktop");
    store.setValue("light", true);
    store.setValue("animations", false);
    store.setValue("uiScale",1.1);
    store.setValue("paths",R"([{"name":"Isolated","path":"/isolated","pinned":true,"group":"Review"}])");
    store.setValue("savedWidth",1040);
}

void checkPreferences(QQuickWindow *window, bool migrated) {
    QTimer::singleShot(250, window, [window,migrated] {
        auto check = [window](QString test) {
            QQmlExpression expr(qmlContext(window),window,test);
            if (!expr.evaluate().toBool()) qFatal("Settings failed %s",qPrintable(test));
        };
        check("T.light && !T.motion && T.scale===1.1 && width===1040");
        check("Store.recent[0].pinned && Store.recent[0].group==='Review'");
        check("!welcomeView.playing && !Store.autoFetch");
        if (migrated) {
            check("Config.data.history===500 && !Hub.indicator && Config.data.reduced && T.custom==='#79c6a1'");
            check("Config.reset('Appearance'); !T.light && T.scale===1 && Config.data.reduced");
        } else {
            check("Config.set('history',500); Config.set('indicator',false); Config.set('reduced',true); Config.set('accent','#79c6a1'); true");
        }
        window->close();
        QCoreApplication::quit();
    });
}
