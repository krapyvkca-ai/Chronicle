// Compare the same UI, idle interval and navigation loop across releases.
#include <QQmlExpression>
#include <QTimer>
#include <QFile>
#include <atomic>
#include <ctime>
#include <unistd.h>

void profileWindow(QQuickWindow *window) {
    auto frames = std::make_shared<std::atomic<int>>(0);
    QObject::connect(window,&QQuickWindow::frameSwapped,window,[frames]{ ++*frames; },Qt::DirectConnection);
    auto timer = new QTimer(window);
    timer->setTimerType(Qt::PreciseTimer);
    QObject::connect(timer,&QTimer::timeout,window,[window,timer,frames,step=0,prev=std::clock()]() mutable {
        auto run = [window](const QString &text) {
            QQmlExpression expr(qmlContext(window),window,text);
            auto result = expr.evaluate();
            if (expr.hasError()) qFatal("%s",qPrintable(expr.error().toString()));
            return result;
        };
        auto mark = [&](const char *phase) {
            QFile file("/proc/self/statm");
            if (!file.open(QIODevice::ReadOnly)) qFatal("RSS unavailable");
            auto rss = file.readAll().split(' ').at(1).toDouble() * sysconf(_SC_PAGESIZE)/1048576;
            auto now = std::clock();
            printf("%s %.1f ms CPU, %d frames, %.1f MiB RSS\n",phase,
                   (now-prev)*1000./CLOCKS_PER_SEC,frames->exchange(0),rss);
            fflush(stdout);
            prev=now;
        };
        if (step==0) {
            mark("startup");
            timer->setInterval(3000);
        } else if (step==1) {
            mark("idle");
            run("Store.request('open',Qt.application.arguments[3])");
            timer->setInterval(700);
        } else if (step==2) {
            if (!run("Store.graph.nodes.length > 0").toBool()) qFatal("No test history");
            mark("open");
            timer->setInterval(80);
        } else {
            if (step==63 || step==123) mark(step==63 ? "60 switches" : "120 switches");
            if (step==123) { QCoreApplication::quit(); return; }
            run(QString("Store.go(['History','Changes','Branches','Settings'][%1])").arg((step-3)%4));
        }
        ++step;
    });
    timer->start(3500);
}
