// Drive the same offscreen window as the interaction tests.
#include <QElapsedTimer>
#include <QQmlExpression>
#include <QTimer>

void benchmark(QQuickWindow *window) {
    auto clock = new QElapsedTimer;
    clock->start();
    auto timer = new QTimer(window);
    timer->setTimerType(Qt::PreciseTimer);
    auto frames = new int(0);
    QObject::connect(window, &QQuickWindow::frameSwapped, window, [frames]() { ++*frames; });
    QObject::connect(timer, &QTimer::timeout, window,
                     [window, clock, frames, step=0, previous=0LL, worst=0LL, gap=0LL,
                      start=0LL, open=0LL, reopen=0LL, target=0]() mutable {
        auto run = [window](const QString &text) {
            QQmlExpression expression(qmlContext(window), window, text);
            QVariant value = expression.evaluate();
            if (expression.hasError()) qFatal("%s", qPrintable(expression.error().toString()));
            return value;
        };
        auto now = clock->elapsed();
        if (step == 1 || step == 2) worst = qMax(worst, now - previous);
        if (step == 4) gap = qMax(gap, now - previous);
        previous = now;
        if (step == 0 && now >= 400) {
            start = now;
            run("Store.request('open',Qt.application.arguments[3])");
            step = 1;
        } else if ((step == 1 || step == 2) && !run("Store.busy").toBool()) {
            if (!run("Store.graph.nodes.length").toInt()) qFatal("No history");
            if (step == 1) {
                open = now-start;
                run("Store.request('open',Qt.application.arguments[3])");
            } else {
                reopen = now-start;
                run("Store.go('History')");
            }
            start = now;
            step++;
        } else if (step == 3 && now-start >= 550) {
            step = 4;
            start = now;
            *frames = 0;
        } else if (step == 4) {
            if (now-start >= 2000) {
                printf("%lld %lld %lld %lld %d\n", open, reopen, worst, gap, *frames);
                fflush(stdout);
                QCoreApplication::quit();
                step = 5;
            } else if (now-start >= target * 200) {
                auto graph = window->findChild<QObject *>("timeline");
                int index = (target++ % 2) ? graph->property("count").toInt()-1 : 0;
                QMetaObject::invokeMethod(graph, "focusOn", Q_ARG(QVariant, QVariant(index)));
            }
        }
    });
    timer->start(16);
}
