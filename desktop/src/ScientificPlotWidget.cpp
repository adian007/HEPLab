#include "ScientificPlotWidget.h"

#include <QMap>
#include <QMouseEvent>
#include <QHelpEvent>
#include <QJsonArray>
#include <QPainter>
#include <QToolTip>

#include <algorithm>
#include <cmath>

namespace {
QRectF plotArea(const QRect& bounds)
{
    return QRectF(bounds).adjusted(64, 42, -24, -52);
}

// A 1, 2 or 5 step (times a power of ten) giving about four intervals.
double niceStep(double span)
{
    const double raw = span / 4.0;
    const double magnitude = std::pow(10.0, std::floor(std::log10(raw)));
    for (const double factor : {1.0, 2.0, 5.0})
        if (raw <= factor * magnitude) return factor * magnitude;
    return 10.0 * magnitude;
}
}

ScientificPlotWidget::ScientificPlotWidget(QWidget* parent) : QWidget(parent)
{
    setMinimumSize(260, 200);
    setAccessibleName(tr("Run distribution"));
    rebuildHistogram();
}

void ScientificPlotWidget::setResult(const QJsonObject& result)
{
    const auto analysis = result.value("analysis").toObject();
    weighted_ = analysis.value("kind").toString() == "collision";
    const auto read = [this](const QJsonArray& rows, const char* key, QVector<Sample>& values) {
        values.clear();
        values.reserve(rows.size());
        for (qsizetype index = 0; index < rows.size(); ++index) {
            const auto row = rows.at(index).toObject();
            const auto value = row.value(QLatin1String(key));
            const auto weight = row.value("weight");
            if (!value.isDouble() || !std::isfinite(value.toDouble())
                || (weighted_ && (!weight.isDouble() || !std::isfinite(weight.toDouble())))) continue;
            values.append({value.toDouble(), row.value("event").toInteger(-index - 1),
                           weighted_ ? weight.toDouble() : 1.0});
        }
    };
    const auto rows = analysis.value("event_rows").toArray();
    const auto objects = analysis.value("samples").toArray();
    read(weighted_ ? rows : analysis.value("pairs").toArray(),
        weighted_ ? "mass_gev" : "truth_mass_gev", masses_);
    read(objects, "pt_gev", momenta_);
    read(objects, "eta", etas_);
    read(rows, "met_gev", missing_);
    read(rows, "jets", jets_);
    rebuildHistogram();
}

const QVector<ScientificPlotWidget::Sample>& ScientificPlotWidget::samples() const
{
    switch (observable_) {
    case Observable::MuonPt: return momenta_;
    case Observable::MuonEta: return etas_;
    case Observable::MissingPt: return missing_;
    case Observable::JetCount: return jets_;
    default: return masses_;
    }
}

QString ScientificPlotWidget::title() const
{
    switch (observable_) {
    case Observable::MuonPt: return weighted_ ? tr("Reconstructed muon pT") : tr("Truth muon pT");
    case Observable::MuonEta: return weighted_ ? tr("Reconstructed muon pseudorapidity") : tr("Truth muon pseudorapidity");
    case Observable::MissingPt: return tr("Missing transverse momentum");
    case Observable::JetCount: return tr("Reconstructed jet multiplicity");
    default: return weighted_ ? tr("Reconstructed dimuon mass before the mass window")
                              : tr("Truth-pair invariant mass");
    }
}

QString ScientificPlotWidget::units() const
{
    switch (observable_) {
    case Observable::MuonPt: return tr("pT [GeV/c]");
    case Observable::MuonEta: return tr("Pseudorapidity (eta)");
    case Observable::MissingPt: return tr("Missing pT [GeV/c]");
    case Observable::JetCount: return tr("Jets per event");
    default: return tr("Mass [GeV/c²]");
    }
}

QPair<double, double> ScientificPlotWidget::naturalAxisRange() const
{
    if (observable_ == Observable::MuonEta) return {-6.0, 6.0};
    double maximum = 1.0;
    for (const auto& sample : samples()) maximum = std::max(maximum, sample.value);
    return {0.0, maximum * 1.05};
}

void ScientificPlotWidget::setObservable(Observable observable)
{
    if (observable_ == observable) return;
    observable_ = observable;
    resetAxisRange();
}

void ScientificPlotWidget::setGraphMode(GraphMode mode)
{
    if (graphMode_ == mode) return;
    graphMode_ = mode;
    emit histogramChanged();
    update();
}

void ScientificPlotWidget::setBinCount(int count)
{
    binCount_ = std::clamp(count, 2, 200);
    rebuildHistogram();
}

bool ScientificPlotWidget::setAxisRange(double minimum, double maximum)
{
    if (!(maximum > minimum) || !std::isfinite(maximum - minimum)) return false;
    axisRange_ = qMakePair(minimum, maximum);
    rebuildHistogram();
    return true;
}

void ScientificPlotWidget::resetAxisRange()
{
    axisRange_.reset();
    rebuildHistogram();
}

void ScientificPlotWidget::setLogarithmicCounts(bool enabled)
{
    logarithmicCounts_ = enabled;
    update();
}

void ScientificPlotWidget::setShowUncertainties(bool enabled)
{
    showUncertainties_ = enabled;
    update();
}

void ScientificPlotWidget::rebuildHistogram()
{
    const auto& values = samples();
    const auto range = axisRange_.value_or(naturalAxisRange());
    minimum_ = range.first;
    maximum_ = range.second;
    rows_.fill(BinRow{}, binCount_);
    eventIndices_.fill({}, binCount_);
    const double step = (maximum_ - minimum_) / binCount_;
    for (int i = 0; i < binCount_; ++i) {
        rows_[i].low = minimum_ + i * step;
        rows_[i].high = minimum_ + (i + 1) * step;
    }
    underflow_ = overflow_ = 0;
    QMap<qint64, QMap<int, double>> eventCounts;
    for (const auto& sample : values) {
        if (sample.value < minimum_) {
            ++underflow_;
        } else if (sample.value > maximum_) {
            ++overflow_;
        } else {
            const int bin = std::min(binCount_ - 1, static_cast<int>(
                (sample.value - minimum_) / (maximum_ - minimum_) * binCount_));
            rows_[bin].count += sample.weight;
            eventCounts[sample.event][bin] += sample.weight;
        }
    }
    totalInRange_ = 0.0;
    for (auto& row : rows_) {
        totalInRange_ += row.count;
        row.cumulative = totalInRange_;
    }
    normalized_ = totalInRange_ > 0 && std::isfinite(totalInRange_);
    for (auto& row : rows_)
        row.normalized = normalized_ ? row.count / totalInRange_ : qQNaN();

    // C = sum_e v_e v_e^T. Accumulate the norms of J v_e directly,
    // including bins where this event only contributes to the denominator.
    for (auto it = eventCounts.cbegin(); it != eventCounts.cend(); ++it) {
        const auto& event = it.value();
        // Legacy samples without an index have negative synthetic keys.
        if (it.key() >= 0) {
            for (auto entry = event.cbegin(); entry != event.cend(); ++entry)
                eventIndices_[entry.key()].append(it.key());
        }
        double total = 0.0;
        for (double weight : event) total += weight;
        double prefix = 0.0;
        for (int i = 0; i < binCount_; ++i) {
            auto& row = rows_[i];
            const double w = event.value(i);
            prefix += w;
            row.uncertainty = std::hypot(row.uncertainty, w);
            row.cumulativeUncertainty = std::hypot(row.cumulativeUncertainty, prefix);
            if (normalized_) {
                const double delta = (w - row.normalized * total) / totalInRange_;
                row.normalizedUncertainty = std::hypot(row.normalizedUncertainty, delta);
                normalized_ = std::isfinite(row.normalizedUncertainty);
            }
        }
    }
    if (!normalized_)
        for (auto& row : rows_) row.normalized = row.normalizedUncertainty = qQNaN();
    eventCount_ = eventCounts.size();
    setAccessibleDescription(tr("%1 samples, %2 bins, %3 underflow and %4 overflow.")
        .arg(values.size()).arg(binCount_).arg(underflow_).arg(overflow_));
    emit histogramChanged();
    update();
}

int ScientificPlotWidget::populatedBinCount() const
{
    int populated = 0;
    for (int i = 0; i < binCount_; ++i) {
        if (rows_[i].count != 0.0 || rows_[i].uncertainty > 0.0) ++populated;
    }
    return populated;
}

QByteArray ScientificPlotWidget::binsCsv() const
{
    QByteArray data = "# Errors: independent events, clustered samples, unit-area Jacobian\n";
    if (!normalized_) data += "# Unit-area normalization unavailable; fields left blank\n";
    data += "bin_low,bin_high,count,uncertainty_event_sumw2,normalized_fraction,normalized_uncertainty,cumulative,cumulative_uncertainty\n";
    for (const auto& r : rows_) {
        QByteArrayList fields;
        for (double value : {r.low, r.high, r.count, r.uncertainty, r.normalized,
                             r.normalizedUncertainty, r.cumulative, r.cumulativeUncertainty})
            fields << (std::isfinite(value) ? QByteArray::number(value, 'g', 17) : QByteArray());
        data += fields.join(',') + '\n';
    }
    return data;
}

bool ScientificPlotWidget::event(QEvent* event)
{
    if (event->type() == QEvent::MouseButtonPress) {
        const auto* mouse = static_cast<QMouseEvent*>(event);
        const auto area = plotArea(rect());
        if (mouse->button() == Qt::LeftButton && eventCount_ && area.contains(mouse->position())) {
            const double x = (mouse->position().x() - area.left()) / area.width();
            emit binActivated(std::clamp(int(x * binCount_), 0, binCount_ - 1));
            return true;
        }
    }
    if (event->type() != QEvent::ToolTip) return QWidget::event(event);
    const auto* help = static_cast<QHelpEvent*>(event);
    const auto plot = plotArea(rect());
    if (eventCount_ == 0 || !plot.contains(help->pos())) {
        QToolTip::hideText();
        return true;
    }
    const int bin = std::clamp(static_cast<int>((help->pos().x() - plot.left())
        / plot.width() * binCount_), 0, binCount_ - 1);
    const double step = (maximum_ - minimum_) / binCount_;
    const auto& row = rows_.at(bin);
    QString tip = tr("%1 to %2 · %3\n%4: %5\nEvent-level uncertainty: ±%6")
        .arg(minimum_ + bin * step, 0, 'g', 5).arg(minimum_ + (bin + 1) * step, 0, 'g', 5)
        .arg(units(), weighted_ ? tr("Sum of weights") : tr("Entries"))
        .arg(row.count, 0, 'g', 6).arg(row.uncertainty, 0, 'g', 4);
    if (graphMode_ == GraphMode::NormalizedShape && normalized_) {
        tip += tr("\nNormalized fraction: %1 ± %2")
            .arg(row.normalized, 0, 'g', 4)
            .arg(row.normalizedUncertainty, 0, 'g', 3);
    } else if (graphMode_ == GraphMode::Cumulative) {
        tip += tr("\nCumulative: %1 ± %2")
            .arg(row.cumulative, 0, 'g', 6)
            .arg(row.cumulativeUncertainty, 0, 'g', 4);
    }
    QToolTip::showText(help->globalPos(), tip, this);
    return true;
}

void ScientificPlotWidget::paintEvent(QPaintEvent*)
{
    QPainter painter(this);
    painter.setRenderHint(QPainter::Antialiasing);
    const auto colors = palette();
    painter.fillRect(rect(), colors.base());
    const auto plot = plotArea(rect());
    if (plot.width() <= 0 || plot.height() <= 0) return;

    const QColor ink = colors.text().color();
    painter.setPen(ink);
    QFont titleFont = font();
    titleFont.setBold(true);
    painter.setFont(titleFont);
    painter.drawText(QRectF(14, 6, width() - 28, 27), Qt::AlignVCenter,
        painter.fontMetrics().elidedText(title(), Qt::ElideRight, width() - 28));
    painter.setFont(font());
    if (samples().isEmpty()) {
        painter.drawText(plot, Qt::AlignCenter | Qt::TextWordWrap,
            tr("The current run has no entries for this observable."));
        return;
    }
    if (graphMode_ == GraphMode::NormalizedShape && !normalized_) {
        painter.drawText(plot, Qt::AlignCenter | Qt::TextWordWrap,
            tr("Unit-area normalization is unavailable (in-range sum of weights %1).")
                .arg(totalInRange_, 0, 'g', 4));
        return;
    }

    QVector<double> plotCounts(binCount_, 0.0);
    QVector<double> plotErrors(binCount_, 0.0);
    for (int i = 0; i < binCount_; ++i) {
        const auto& row = rows_.at(i);
        if (graphMode_ == GraphMode::NormalizedShape) {
            plotCounts[i] = row.normalized;
            plotErrors[i] = row.normalizedUncertainty;
        } else if (graphMode_ == GraphMode::Cumulative) {
            plotCounts[i] = row.cumulative;
            plotErrors[i] = row.cumulativeUncertainty;
        } else {
            plotCounts[i] = row.count;
            plotErrors[i] = row.uncertainty;
        }
        if (!std::isfinite(plotCounts[i]) || !std::isfinite(plotErrors[i])) {
            painter.drawText(plot, Qt::AlignCenter, tr("Histogram exceeds numerical range."));
            return;
        }
    }

    const bool log = logarithmicCounts_ && !weighted_ && graphMode_ != GraphMode::NormalizedShape;
    double bottom = log ? 0.5 : 0.0;
    double top = graphMode_ == GraphMode::NormalizedShape ? 0.01 : (weighted_ ? 0.01 : 2.0);
    for (int i = 0; i < binCount_; ++i) {
        const double error = showUncertainties_ ? plotErrors[i] : 0.0;
        top = std::max(top, plotCounts[i] + error);
        if (weighted_) bottom = std::min(bottom, plotCounts[i] - error);
    }
    top *= 1.08;
    if (weighted_) bottom *= 1.08;
    const auto scale = [&](double value) { return log ? std::log10(std::max(value, bottom)) : value; };
    const auto y = [&](double value) {
        const double fraction = (scale(value) - scale(bottom)) / (scale(top) - scale(bottom));
        return plot.bottom() - plot.height() * fraction;
    };
    const auto tick = [](double value) { return QString::number(value, 'g', 4); };
    QColor grid = ink;
    grid.setAlpha(42);
    QVector<double> ticks;
    const double span = top - bottom;
    if (!log && std::isfinite(span) && span > 0) {
        const double step = niceStep(span);
        const double first = std::ceil(bottom / step);
        for (int index = 0; index < 12 && (first + index) * step <= top; ++index)
            ticks << (first + index) * step;
    } else {
        for (int line = 0; line <= 4; ++line)
            ticks << std::pow(10.0, scale(bottom) + line / 4.0 * (scale(top) - scale(bottom)));
    }
    for (const double value : ticks) {
        const double position = y(value);
        painter.setPen(grid);
        painter.drawLine(QPointF(plot.left(), position), QPointF(plot.right(), position));
        painter.setPen(ink);
        painter.drawText(QRectF(0, position - 9, plot.left() - 6, 18),
                         Qt::AlignRight | Qt::AlignVCenter, tick(value));
    }

    const QColor accent = colors.link().color();
    const double binWidth = plot.width() / binCount_;
    painter.save();
    painter.setClipRect(plot);
    painter.setPen(grid);
    painter.drawLine(QPointF(plot.left(), y(0)), QPointF(plot.right(), y(0)));
    const bool stepLine = graphMode_ == GraphMode::Step
        || graphMode_ == GraphMode::NormalizedShape
        || graphMode_ == GraphMode::Cumulative;
    for (int i = 0; i < binCount_; ++i) {
        const double count = plotCounts[i];
        const double position = y(count);
        const double left = plot.left() + i * binWidth;
        if (graphMode_ == GraphMode::Bars && count != 0) {
            const double zero = y(0);
            const QRectF bar(left + std::min(1.0, binWidth * 0.08), std::min(zero, position),
                std::max(1.0, binWidth - 2.0), std::abs(zero - position));
            QLinearGradient shade(bar.topLeft(), bar.bottomLeft());
            QColor faded = accent;
            faded.setAlpha(110);
            shade.setColorAt(0.0, accent);
            shade.setColorAt(1.0, faded);
            painter.fillRect(bar, shade);
        } else if (stepLine) {
            if (graphMode_ == GraphMode::NormalizedShape && count > 0.0) {
                QColor fill = accent;
                fill.setAlpha(55);
                const double zero = y(0);
                painter.fillRect(QRectF(left, std::min(zero, position),
                    binWidth, std::abs(zero - position)), fill);
            }
            painter.setPen(QPen(accent, 2));
            painter.drawLine(QPointF(left, position), QPointF(left + binWidth, position));
            if (i > 0) painter.drawLine(QPointF(left, y(plotCounts[i - 1])), QPointF(left, position));
        }
        if (!showUncertainties_ || plotErrors[i] == 0.0) continue;
        const double error = plotErrors[i];
        const double high = y(count + error);
        const double low = y(count - error);
        const double center = left + binWidth / 2;
        const double cap = std::min(4.0, binWidth / 2);
        painter.setPen(ink);
        painter.drawLine(QPointF(center, high), QPointF(center, low));
        painter.drawLine(QPointF(center - cap, high), QPointF(center + cap, high));
        painter.drawLine(QPointF(center - cap, low), QPointF(center + cap, low));
    }
    painter.restore();

    const int populated = populatedBinCount();
    if (eventCount_ == 1 || populated == 1) {
        const QString badge = eventCount_ == 1
            ? tr("Descriptive view · 1 in-range event")
            : tr("Low-statistics · 1 populated bin");
        const int bw = painter.fontMetrics().horizontalAdvance(badge) + 14;
        const QRectF badgeRect(plot.right() - bw - 6, plot.top() + 6, bw, 20);
        painter.save();
        painter.setPen(QPen(colors.mid().color(), 1));
        painter.setBrush(colors.alternateBase());
        painter.drawRoundedRect(badgeRect, 4, 4);
        painter.setPen(ink);
        painter.drawText(badgeRect, Qt::AlignCenter, badge);
        painter.restore();
    }

    painter.setPen(ink);
    painter.drawLine(plot.bottomLeft(), plot.bottomRight());
    const int divisions = plot.width() < 320 ? 2 : 4;
    for (int index = 0; index <= divisions; ++index) {
        const double fraction = index / static_cast<double>(divisions);
        const double x = plot.left() + fraction * plot.width();
        painter.drawText(QRectF(x - 28, plot.bottom() + 2, 56, 16), Qt::AlignCenter,
            tick(minimum_ + fraction * (maximum_ - minimum_)));
    }
    painter.drawText(QRectF(plot.left(), plot.bottom() + 18, plot.width(), 16), Qt::AlignCenter, units());
    QString yLabel;
    if (graphMode_ == GraphMode::NormalizedShape) yLabel = tr("Unit-area fraction");
    else if (graphMode_ == GraphMode::Cumulative) yLabel = weighted_ ? tr("Cumulative Σw") : tr("Cumulative entries");
    else yLabel = weighted_ ? tr("Sum of weights") : log ? tr("Entries (log)") : tr("Entries");
    painter.save();
    painter.translate(12, plot.center().y());
    painter.rotate(-90);
    painter.drawText(QRectF(-plot.height() / 2, -10, plot.height(), 20), Qt::AlignCenter, yLabel);
    painter.restore();
    QString footer = tr("%1 entries (%2 events) · %3 below · %4 above")
        .arg(samples().size()).arg(eventCount_).arg(underflow_).arg(overflow_);
    if (weighted_) footer += tr(" · raw signed weights (no lumi scaling)");
    if (logarithmicCounts_ && (weighted_ || graphMode_ == GraphMode::NormalizedShape))
        footer += tr(" · log Y disabled for signed/normalized");
    if (showUncertainties_) footer += tr(" · √Σw²");
    painter.drawText(QRect(14, height() - 18, width() - 28, 17), Qt::AlignVCenter,
        painter.fontMetrics().elidedText(footer, Qt::ElideRight, width() - 28));
}
