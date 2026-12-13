#pragma once

#include <QJsonObject>
#include <QObject>
#include <QTimer>
#include <QUrl>
#include <QWebSocket>

class PlayerWsClient : public QObject
{
    Q_OBJECT
public:
    explicit PlayerWsClient(QObject *parent = nullptr);

    void connectToServer(const QUrl &url);
    void reconnectNow();
    void disconnectFromServer();
    bool isConnected() const;

    void sendAction(const QJsonObject &payload);

signals:
    void connectedChanged(bool connected);
    void messageReceived(const QJsonObject &message);
    void errorOccurred(const QString &message);

private slots:
    void onConnected();
    void onDisconnected();
    void onTextMessageReceived(const QString &message);
    void onSocketError(QAbstractSocket::SocketError error);
    void onReconnectTimeout();
    void onPingTimeout();

private:
    void scheduleReconnect();

    QWebSocket m_socket;
    QUrl m_url;
    QTimer m_reconnectTimer;
    QTimer m_pingTimer;
    bool m_connected = false;
    bool m_shouldReconnect = false;
    int m_reconnectDelayMs = 1000;
    quint64 m_requestSeq = 0;
};
