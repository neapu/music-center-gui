#include "LrcParser.h"

#include <QRegularExpression>
#include <QVariantMap>
#include <algorithm>
#include <cmath>

ParsedLyrics LrcParser::parse(const QString &raw)
{
    ParsedLyrics result;
    QString normalized = raw;
    normalized.replace(QStringLiteral("\r\n"), QStringLiteral("\n"));
    normalized.replace(QLatin1Char('\r'), QLatin1Char('\n'));
    normalized = normalized.trimmed();
    if (normalized.isEmpty()) {
        return result;
    }

    static const QRegularExpression timeTagRe(
        QStringLiteral(R"(\[(\d{1,3}):(\d{1,2})(?:[.:](\d{1,3}))?\])"));
    static const QRegularExpression offsetRe(
        QStringLiteral(R"(^\[offset:([+-]?\d+)\]$)"),
        QRegularExpression::CaseInsensitiveOption);
    static const QRegularExpression metaTagRe(
        QStringLiteral(R"(^\[(ti|ar|al|by|re|ve):.*\]$)"),
        QRegularExpression::CaseInsensitiveOption);

    double offsetSec = 0.0;
    QVector<LrcLine> timedLines;
    QVector<LrcLine> plainLines;

    const QStringList rawLines = normalized.split(QLatin1Char('\n'));
    for (const QString &rawLine : rawLines) {
        const QString line = rawLine.trimmed();
        if (line.isEmpty()) {
            continue;
        }

        const QRegularExpressionMatch offsetMatch = offsetRe.match(line);
        if (offsetMatch.hasMatch()) {
            offsetSec = offsetMatch.captured(1).toDouble() / 1000.0;
            continue;
        }

        if (metaTagRe.match(line).hasMatch()) {
            continue;
        }

        QVector<double> timestamps;
        QRegularExpressionMatchIterator it = timeTagRe.globalMatch(line);
        while (it.hasNext()) {
            const QRegularExpressionMatch m = it.next();
            const double min = m.captured(1).toDouble();
            const double sec = m.captured(2).toDouble();
            const QString fracRaw = m.captured(3);
            double frac = 0.0;
            if (fracRaw.size() == 1) {
                frac = fracRaw.toDouble() / 10.0;
            } else if (fracRaw.size() == 2) {
                frac = fracRaw.toDouble() / 100.0;
            } else if (fracRaw.size() >= 3) {
                frac = fracRaw.toDouble() / 1000.0;
            }
            const double t = std::max(0.0, min * 60.0 + sec + frac + offsetSec);
            timestamps.append(t);
        }

        QString text = line;
        text.remove(timeTagRe);
        text = text.trimmed();

        if (!timestamps.isEmpty()) {
            if (text.isEmpty()) {
                continue;
            }
            for (double t : timestamps) {
                timedLines.append(LrcLine{t, text});
            }
        } else if (!text.isEmpty()) {
            plainLines.append(LrcLine{-1.0, text});
        }
    }

    if (!timedLines.isEmpty()) {
        std::stable_sort(timedLines.begin(), timedLines.end(), [](const LrcLine &a, const LrcLine &b) {
            return a.timeSec < b.timeSec;
        });
        result.synced = true;
        result.lines = std::move(timedLines);
        return result;
    }

    result.synced = false;
    result.lines = std::move(plainLines);
    return result;
}

int LrcParser::findActiveLineIndex(const QVector<LrcLine> &lines, double positionSec)
{
    int lo = 0;
    int hi = static_cast<int>(lines.size()) - 1;
    int ans = -1;

    while (lo <= hi) {
        const int mid = lo + ((hi - lo) >> 1);
        const double t = lines[mid].timeSec;
        if (t >= 0.0 && t <= positionSec + 0.15) {
            ans = mid;
            lo = mid + 1;
        } else {
            hi = mid - 1;
        }
    }
    return ans;
}

QVariantList LrcParser::toVariantList(const QVector<LrcLine> &lines)
{
    QVariantList out;
    out.reserve(lines.size());
    for (const LrcLine &line : lines) {
        QVariantMap item;
        item.insert(QStringLiteral("time"), line.timeSec);
        item.insert(QStringLiteral("text"), line.text);
        out.append(item);
    }
    return out;
}
