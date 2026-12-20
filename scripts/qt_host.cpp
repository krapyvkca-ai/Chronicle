// Optional native Qt host for distributions shipping Qt Quick without PySide6.
#include <QDir>
#include <QClipboard>
#include <QGuiApplication>
#include <QIcon>
#include <QProcess>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QQuickWindow>
#ifdef CHRONICLE_TEST
#include "capture.h"
#include "preferences.h"
#endif

class Bridge final : public QObject {
    Q_OBJECT
    QProcess worker;
public:
    explicit Bridge(const QString &root) {
#ifndef CHRONICLE_BUNDLE
        worker.setWorkingDirectory(root);
#else
        Q_UNUSED(root);
#endif
        worker.setProcessChannelMode(QProcess::ForwardedErrorChannel);
        connect(&worker, &QProcess::readyReadStandardOutput, this, [this] {
            while (worker.canReadLine()) emit received(QString::fromUtf8(worker.readLine()));
        });
        connect(&worker, &QProcess::errorOccurred, this, [this] {
            emit received(R"({"error":"Cannot start the Python worker."})");
        });
        connect(&worker, &QProcess::finished, this, [this] {
            emit received(R"({"error":"Python worker stopped. Restart Chronicle."})");
        });
#ifdef CHRONICLE_BUNDLE
        worker.start("python3", {"-I", QCoreApplication::applicationFilePath()});
#else
        worker.start("python3", {"-m", "chronicle.worker"});
#endif
    }
    ~Bridge() override {
        worker.closeWriteChannel();
        if (worker.state() != QProcess::NotRunning) worker.waitForFinished(125000);
    }
    Q_INVOKABLE void copyDiagnostics(const QString &text) {
        QGuiApplication::clipboard()->setText(text);
    }
    Q_INVOKABLE QString buildInfo() {
        return QString("Native Qt %1 · %2").arg(qVersion(), QSysInfo::buildCpuArchitecture());
    }
    Q_INVOKABLE QString localPath(const QUrl &url) { return url.toLocalFile(); }
    Q_INVOKABLE void send(const QString &s) {
        if (worker.state() == QProcess::NotRunning)
            emit received(R"({"error":"Python worker unavailable."})");
        else worker.write(s.toUtf8() + '\n');
    }
signals:
    void received(QString message);
};

int main(int argc, char **argv) {
    QGuiApplication app(argc, argv);
    QCoreApplication::setOrganizationName("Chronicle");
    QCoreApplication::setApplicationName("Chronicle");
    QCoreApplication::setApplicationVersion("0.3.0-prealpha");
#ifdef CHRONICLE_BUNDLE
    const QString root = ":";
    const QUrl scene("qrc:/qml/Main.qml");
#else
    const auto root = QDir(QCoreApplication::applicationDirPath() + "/..").absolutePath();
    const QUrl scene = QUrl::fromLocalFile(root + "/qml/Main.qml");
#endif
    app.setWindowIcon(QIcon(root + "/assets/chronicle.svg"));
    QQuickStyle::setStyle("Basic");
#ifdef CHRONICLE_TEST
    if (app.arguments().contains("--migrate")) seedFoundation();
#endif
    Bridge bridge(root);
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty("bridge", &bridge);
    engine.rootContext()->setContextProperty("initialPath", argc > 1 ?
        QFileInfo(QString::fromLocal8Bit(argv[1])).absoluteFilePath() : QString(""));
    engine.load(scene);
    if (engine.rootObjects().isEmpty()) return 1;
#ifdef CHRONICLE_TEST
    auto window = qobject_cast<QQuickWindow *>(engine.rootObjects().first());
    if (app.arguments().contains("--migrate") || app.arguments().contains("--persist"))
        checkPreferences(window,app.arguments().contains("--persist"));
    else capture(window);
#endif
    return app.exec();
}
#include "qt_host.moc"
