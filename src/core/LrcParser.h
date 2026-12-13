#pragma once

#include <QString>
#include <QVariantList>
#include <QVector>

struct LrcLine
{
    double timeSec = -1.0; // < 0 means unsynced plain line
    QString text;
};

struct ParsedLyrics
{
    bool synced = false;
    QVector<LrcLine> lines;
};

class LrcParser
{
public:
    static ParsedLyrics parse(const QString &raw);
    static int findActiveLineIndex(const QVector<LrcLine> &lines, double positionSec);
    static QVariantList toVariantList(const QVector<LrcLine> &lines);
};
