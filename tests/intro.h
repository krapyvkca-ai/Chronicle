// Sample the real QML properties and scene at deterministic animation times.
#include <QDir>
#include <QTimer>
#include <QQmlExpression>
#include <QtTest/QTest>

void checkIntro(QQuickWindow *window, bool record) {
    QTimer::singleShot(80, window, [window,record] {
        auto run = [window](const QString &text) {
            QQmlExpression expr(qmlContext(window), window, text);
            auto value = expr.evaluate();
            if (expr.hasError()) qFatal("%s",qPrintable(expr.error().toString()));
            return value;
        };
        auto check = [&](const QString &test) {
            if (!run(test).toBool()) qFatal("Intro failed %s",qPrintable(test));
        };
        auto sample = [&](int ms, QString name) {
            run(QString("welcomeView.finish(); welcomeView.elapsed=%1").arg(ms));
            QTest::qWait(20);
            if (!name.isEmpty() && !window->grabWindow().save("build/"+name+".png"))
                qFatal("Capture failed");
        };
        check("welcomeView.playing && welcomeView.angle === -90");
        if (record) {
            QDir().mkpath("build/frames");
            for (int i=0; i<192; ++i)
                sample(qMin(2940,qRound(i*1000./60)),QString("frames/%1").arg(i,3,10,QChar('0')));
        }
        auto pixel = [&](int x,int dy) {
            auto image = window->grabWindow();
            int axis = run("welcomeView.axis").toInt();
            return image.pixelColor(qRound(x*image.devicePixelRatio()),qRound((axis+dy)*image.devicePixelRatio()));
        };
        auto green = [](QColor c) { return c.green() > c.red()+45 && c.green()>155; };
        sample(0,"awakening");
        if (!green(pixel(640,-27)) || green(pixel(667,0))) qFatal("Initial mark orientation");
        check("welcomeView.angle === -90 && !welcomeView.front && !welcomeView.reveal(0)");
        double last = -90;
        for (int ms : {300,500,700,900,1120}) {
            sample(ms,ms == 700 ? "momentum" : "");
            double angle = run("welcomeView.angle").toDouble();
            if (angle>=last) qFatal("Wrong rotation");
            last=angle;
        }
        check("welcomeView.angle === -372");
        sample(1450,"settled");
        check("welcomeView.angle === -360 && welcomeView.tip(640) === 640");
        if (!green(pixel(667,0))) qFatal("Final mark orientation");
        window->resize(960,640);
        sample(1850,"convergence");
        check("welcomeView.tip(480) === 264 && welcomeView.nodeSize(360,480) === 5 && !welcomeView.nodeSize(220,480)");
        // Both outer segments must already have ink while the inner ones remain blank.
        for (int side : {-1,1}) {
            auto background = pixel(480+side*110,25);
            if (pixel(480+side*340,0)==background || pixel(480+side*110,0)!=background)
                qFatal("Incorrect stroke direction");
        }
        window->resize(1280,800);
        sample(2380,"reveal");
        check("welcomeView.tip(640) === 48 && welcomeView.reveal(0)>0 && !welcomeView.reveal(2)");
        sample(2940,"welcome");
        check("welcomeView.reveal(6) === 1 && !welcomeView.playing");
        for (int ms : {0,710,1920,2440}) {
            run(QString("welcomeView.play(); welcomeView.elapsed=%1").arg(ms));
            QTest::keyClick(window, Qt::Key_Escape);
            check("!welcomeView.playing && welcomeView.elapsed===2940");
        }
        run("Store.go('Settings'); Store.previewIntro()");
        check("welcomeView.playing");
        run("Store.go('Workspace'); Store.go('Welcome')");
        check("!welcomeView.playing");
        run("T.reduced=true; welcomeView.play()");
        check("welcomeView.playing && welcomeView.angle===-360 && welcomeView.front===1");
        QTest::qWait(220);
        check("!welcomeView.playing");
        run("T.motion=false; welcomeView.play()");
        check("!welcomeView.playing");
        QCoreApplication::quit();
    });
}
