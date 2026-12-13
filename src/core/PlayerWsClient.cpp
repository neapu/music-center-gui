#include "PlayerWsClient.h"

#include <QDebug>
#include <QJsonDocument>
#include <QJsonParseError>
#include <algorithm>

PlayerWsClient::PlayerWsClient(QObject *parent)
    : QObject(parent)
{
    m_reconnectTimer.setSingleShot(true);
    m_pingTimer.setInterval(25000);

    connect(&m_socket, &QWebSocket::connected, this, &PlayerWsClient::onConnected);
    connect(&m_socket, &QWebSocket::disconnected, this, &PlayerWsClient::onDisconnected);
    connect(&m_socket, &QWebSocket::textMessageReceived, this, &PlayerWsClient::onTextMessageReceived);
    connect(&m_socket, &QWebSocket::errorOccurred, this, &PlayerWsClient::onSocketError);
    connect(&m_reconnectTimer, &QTimer::timeout, this, &PlayerWsClient::onReconnectTimeout);
    connect(&m_pingTimer, &QTimer::timeout, this, &PlayerWsClient::onPingTimeout);
}

void PlayerWsClient::connectToServer(const QUrl &url)
{
    m_url = url;
    m_shouldReconnect = true;
    m_reconnectDelayMs = 1000;
    m_reconnectTimer.stop();
    if (m_socket.state() != QAbstractSocket::UnconnectedState) {
        m_socket.abort();
    }
    m_socket.open(m_url);
}

void PlayerWsClient::reconnectNow()
{
    if (!m_url.isValid()) {
        return;
    }
    connectToServer(m_url);
}

void PlayerWsClient::disconnectFromServer()
{
    m_shouldReconnect = false;
    m_reconnectTimer.stop();
    m_pingTimer.stop();
    m_socket.close();
}

bool PlayerWsClient::isConnected() const
{
    return m_connected;
}

void PlayerWsClient::sendAction(const QJsonObject &payload)
{
    if (!m_connected) {
        emit errorOccurred(QStringLiteral("未连接到后端服务"));
        return;
    }
    QJsonObject obj = payload;
    if (!obj.contains(QStringLiteral("requestId"))) {
        obj.insert(QStringLiteral("requestId"), QStringLiteral("gui-%1").arg(++m_requestSeq));
    }
    const QByteArray raw = QJsonDocument(obj).toJson(QJsonDocument::Compact);
    m_socket.sendTextMessage(QString::fromUtf8(raw));
}

void PlayerWsClient::onConnected()
{
    m_connected = true;
    m_reconnectDelayMs = 1000;
    m_reconnectTimer.stop();
    m_pingTimer.start();
    qInfo() << "WebSocket connected:" << m_url;
    emit connectedChanged(true);
}

void PlayerWsClient::onDisconnected()
{
    const bool wasConnected = m_connected;
    m_connected = false;
    m_pingTimer.stop();
    if (wasConnected) {
        qInfo() << "WebSocket disconnected";
        emit connectedChanged(false);
    }
    if (m_shouldReconnect) {
        scheduleReconnect();
    }
}

void PlayerWsClient::onTextMessageReceived(const QString &message)
{
    QJsonParseError parseError{};
    const QJsonDocument doc = QJsonDocument::fromJson(message.toUtf8(), &parseError);
    if (parseError.error != QJsonParseError::NoError || !doc.isObject()) {
        qWarning() << "Invalid WS JSON message:" << parseError.errorString();
        return;
    }
    emit messageReceived(doc.object());
}

void PlayerWsClient::onSocketError(QAbstractSocket::SocketError)
{
    qWarning() << "WebSocket error:" << m_socket.errorString();
    if (!m_connected && m_shouldReconnect) {
        scheduleReconnect();
    }
}

void PlayerWsClient::onReconnectTimeout()
{
    if (!m_shouldReconnect || !m_url.isValid()) {
        return;
    }
    if (m_socket.state() == QAbstractSocket::UnconnectedState) {
        m_socket.open(m_url);
    }
}

void PlayerWsClient::onPingTimeout()
{
    if (m_connected) {
        m_socket.ping();
    }
}

void PlayerWsClient::scheduleReconnect()
{
    if (m_reconnectTimer.isActive()) {
        return;
    }
    m_reconnectTimer.start(m_reconnectDelayMs);
    m_reconnectDelayMs = std::min(5000, m_reconnectDelayMs * 2);
}
