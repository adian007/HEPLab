#include "UiKit.h"
#include "WorkbenchTheme.h"

#include <QAction>
#include <QDialog>
#include <QFrame>
#include <QKeyEvent>
#include <QLabel>
#include <QLineEdit>
#include <QListWidget>
#include <QPainter>
#include <QPainterPath>
#include <QScrollArea>
#include <QVBoxLayout>

#include <cmath>
#include <limits>

namespace heplab::ui {
namespace {

QPixmap paintGlyph(Glyph glyph, const QColor& color)
{
    QPixmap pixmap(48, 48);
    pixmap.fill(Qt::transparent);
    QPainter p(&pixmap);
    p.setRenderHint(QPainter::Antialiasing);
    p.scale(2.0, 2.0);  // drawn on a 24 × 24 grid
    p.setPen(QPen(color, 1.7, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
    p.setBrush(Qt::NoBrush);
    const auto line = [&p](double x1, double y1, double x2, double y2) {
        p.drawLine(QPointF(x1, y1), QPointF(x2, y2));
    };
    const auto circle = [&p](double x, double y, double r) { p.drawEllipse(QPointF(x, y), r, r); };
    switch (glyph) {
    case Glyph::Projects:
        for (const double x : {3.5, 13.5})
            for (const double y : {3.5, 13.5}) p.drawRoundedRect(QRectF(x, y, 7, 7), 2, 2);
        break;
    case Glyph::Simulation:
        line(4, 7, 20, 7); line(4, 12, 20, 12); line(4, 17, 20, 17);
        p.setBrush(color);
        circle(9, 7, 2); circle(15, 12, 2); circle(7, 17, 2);
        break;
    case Glyph::Inspector: {
        circle(12, 12, 8.5);
        circle(12, 12, 3.5);
        QPainterPath track(QPointF(12, 12));
        track.quadTo(17, 10, 21, 3);
        p.drawPath(track);
        break;
    }
    case Glyph::Data:
        p.drawEllipse(QRectF(5, 3, 14, 5));
        line(5, 5.5, 5, 18.5); line(19, 5.5, 19, 18.5);
        p.drawArc(QRectF(5, 9.5, 14, 5), 180 * 16, 180 * 16);
        p.drawArc(QRectF(5, 16, 14, 5), 180 * 16, 180 * 16);
        break;
    case Glyph::Runs:
        line(3.5, 20, 20.5, 20);
        line(7, 20, 7, 13); line(12, 20, 12, 5); line(17, 20, 17, 10);
        break;
    case Glyph::Validation:
        circle(12, 12, 8.5);
        line(8, 12.5, 11, 15.5); line(11, 15.5, 16.5, 9);
        break;
    case Glyph::Learning:
        line(12, 6, 12, 20);
        p.drawPolyline(QPolygonF{{12, 6}, {7, 4}, {3, 5}, {3, 18}, {7, 17}, {12, 20}});
        p.drawPolyline(QPolygonF{{12, 6}, {17, 4}, {21, 5}, {21, 18}, {17, 17}, {12, 20}});
        break;
    case Glyph::Play:
        p.setBrush(color);
        p.drawPolygon(QPolygonF{{8, 5}, {19, 12}, {8, 19}});
        break;
    case Glyph::Pause:
        p.setBrush(color);
        p.drawRoundedRect(QRectF(7, 5, 3.5, 14), 1, 1);
        p.drawRoundedRect(QRectF(13.5, 5, 3.5, 14), 1, 1);
        break;
    case Glyph::Search:
        circle(10.5, 10.5, 6); line(15, 15, 20, 20);
        break;
    case Glyph::Menu:
        line(4, 7, 20, 7); line(4, 12, 20, 12); line(4, 17, 20, 17);
        break;
    case Glyph::Field:
        circle(12, 12, 3);
        p.drawArc(QRectF(3, 3, 18, 18), 30 * 16, 120 * 16);
        p.drawArc(QRectF(3, 3, 18, 18), 210 * 16, 120 * 16);
        break;
    }
    return pixmap;
}

} // namespace

QIcon icon(Glyph glyph)
{
    QIcon result;
    result.addPixmap(paintGlyph(glyph, QColor("#8a919b")), QIcon::Normal);
    result.addPixmap(paintGlyph(glyph, QColor("#4c8dff")), QIcon::Selected);
    result.addPixmap(paintGlyph(glyph, QColor("#565c66")), QIcon::Disabled);
    return result;
}

QFrame* card(QWidget* parent, const QString& title)
{
    auto* frame = new QFrame(parent);
    frame->setProperty("card", true);
    auto* layout = new QVBoxLayout(frame);
    layout->setContentsMargins(14, 12, 14, 12);
    layout->setSpacing(8);
    if (!title.isEmpty()) {
        auto* heading = new QLabel(title, frame);
        heading->setProperty("cardTitle", true);
        layout->addWidget(heading);
    }
    return frame;
}

QVBoxLayout* scrollBody(QWidget* page)
{
    auto* area = new QScrollArea(page);
    area->setWidgetResizable(true);
    area->setFrameShape(QFrame::NoFrame);
    auto* content = new QWidget(area);
    content->setObjectName("scrollContent");
    auto* layout = new QVBoxLayout(content);
    layout->setContentsMargins(0, 0, 4, 0);
    layout->setSpacing(12);
    area->setWidget(content);
    page->layout()->addWidget(area);
    return layout;
}

void showCommandPalette(QWidget* window, const QList<QAction*>& actions)
{
    QDialog dialog(window, Qt::Popup | Qt::FramelessWindowHint);
    dialog.setObjectName("commandPalette");
    auto* layout = new QVBoxLayout(&dialog);
    auto* query = new QLineEdit(&dialog);
    query->setPlaceholderText(QObject::tr("Type a command or workspace…"));
    query->setAccessibleName(QObject::tr("Search commands"));
    auto* list = new QListWidget(&dialog);
    layout->addWidget(query);
    layout->addWidget(list);
    for (auto* action : actions) {
        if (!action->isEnabled()) continue;
        const QString shortcut = action->shortcut().toString(QKeySequence::NativeText);
        auto* item = new QListWidgetItem(
            shortcut.isEmpty() ? action->text() : action->text() + "    " + shortcut, list);
        item->setData(Qt::UserRole, QVariant::fromValue(static_cast<QObject*>(action)));
    }
    const auto firstVisible = [list] {
        for (int row = 0; row < list->count(); ++row)
            if (!list->item(row)->isHidden()) { list->setCurrentRow(row); return; }
        list->setCurrentRow(-1);
    };
    QObject::connect(query, &QLineEdit::textChanged, &dialog, [list, firstVisible](const QString& text) {
        for (int row = 0; row < list->count(); ++row)
            list->item(row)->setHidden(!list->item(row)->text().contains(text.trimmed(), Qt::CaseInsensitive));
        firstVisible();
    });
    // Enter in the search field accepts; arrow keys move the list selection.
    class Arrows final : public QObject {
    public:
        QListWidget* list;
        bool eventFilter(QObject*, QEvent* event) override
        {
            if (event->type() != QEvent::KeyPress) return false;
            const int key = static_cast<QKeyEvent*>(event)->key();
            if (key != Qt::Key_Up && key != Qt::Key_Down) return false;
            const int step = key == Qt::Key_Down ? 1 : -1;
            for (int row = list->currentRow() + step; row >= 0 && row < list->count(); row += step)
                if (!list->item(row)->isHidden()) { list->setCurrentRow(row); break; }
            return true;
        }
    } arrows;
    arrows.list = list;
    query->installEventFilter(&arrows);
    QObject::connect(query, &QLineEdit::returnPressed, &dialog, &QDialog::accept);
    QObject::connect(list, &QListWidget::itemClicked, &dialog, &QDialog::accept);
    firstVisible();
    dialog.resize(460, 380);
    dialog.move(window->mapToGlobal(QPoint((window->width() - dialog.width()) / 2, 70)));
    query->setFocus();
    if (dialog.exec() != QDialog::Accepted || !list->currentItem()) return;
    if (auto* action = qobject_cast<QAction*>(list->currentItem()->data(Qt::UserRole).value<QObject*>()))
        action->trigger();
}

BendPreview::BendPreview(QWidget* parent) : QWidget(parent)
{
    setMinimumSize(240, 230);
    setAccessibleName(tr("Magnetic bending preview"));
}

void BendPreview::setParameters(double momentumGeV, double fieldTesla)
{
    momentum_ = momentumGeV;
    field_ = fieldTesla;
    setAccessibleDescription(summary());
    update();
}

double BendPreview::radiusM() const
{
    if (field_ == 0.0) return std::numeric_limits<double>::infinity();
    return momentum_ / (0.299792458 * std::abs(field_));
}

QString BendPreview::summary() const
{
    const double radius = radiusM();
    if (!std::isfinite(radius)) return tr("Zero field: both muons travel in straight lines.");
    // Deviation from the initial direction after the helix has advanced 1 m.
    const QString bend = radius >= 1.0
        ? tr("%1 cm off axis after 1 m").arg((radius - std::sqrt(radius * radius - 1.0)) * 100.0, 0, 'f', 1)
        : tr("curls within 1 m");
    return tr("Bend radius %1 m  ·  %2").arg(radius, 0, 'f', 2).arg(bend);
}

void BendPreview::paintEvent(QPaintEvent*)
{
    constexpr double boreM = 3.0;     // solenoid bore radius used by the detector model
    constexpr double trackerM = 1.10; // tracker envelope radius
    QPainter p(this);
    p.setRenderHint(QPainter::Antialiasing);
    p.fillRect(rect(), QColor("#0e1013"));
    const double scale = (std::min(width(), height() - 24) - 12) / (2.0 * boreM);
    // The top strip is left for the legend.
    const QPointF center(width() / 2.0, (height() + 24) / 2.0);
    const auto screen = [&](double x, double y) { return center + QPointF(x * scale, -y * scale); };

    p.setPen(QPen(QColor("#22262c"), 1));
    for (const double r : {0.5, 2.0}) p.drawEllipse(center, r * scale, r * scale);
    p.drawLine(screen(-boreM, 0), screen(boreM, 0));
    p.drawLine(screen(0, -boreM), screen(0, boreM));
    p.setPen(QPen(QColor("#4a5059"), 1.4));
    p.drawEllipse(center, trackerM * scale, trackerM * scale);
    p.setPen(QPen(QColor("#5b626c"), 1.4, Qt::DashLine));
    p.drawEllipse(center, boreM * scale, boreM * scale);

    const double radius = radiusM();
    for (const int charge : {-1, 1}) {
        const double direction = charge < 0 ? 1.0 : -1.0;  // μ− starts along +x, μ+ along −x
        // Sense of rotation: positive charge in +Bz turns clockwise.
        const double turn = -charge * (field_ > 0 ? 1.0 : -1.0);
        QPainterPath path(center);
        for (int step = 1; step <= 600; ++step) {
            const double s = step * 0.012;
            double x = s, y = 0.0;
            if (std::isfinite(radius)) {
                const double angle = s / radius;
                if (angle > 2 * 3.14159265358979) break;
                x = radius * std::sin(angle);
                y = turn * radius * (1.0 - std::cos(angle));
            }
            x *= direction;
            y *= direction;
            path.lineTo(screen(x, y));
            if (std::hypot(x, y) >= boreM) break;
        }
        QColor color = charge < 0 ? QColor("#4c8dff") : QColor("#ff6b6b");
        p.setPen(QPen(color, 2.4, Qt::SolidLine, Qt::RoundCap));
        p.drawPath(path);
        p.setBrush(color);
        p.drawEllipse(path.currentPosition(), 3.5, 3.5);
        p.setBrush(Qt::NoBrush);
    }
    p.setPen(QColor("#e6e8eb"));
    p.drawText(QPointF(10, 18), tr("μ−"));
    p.setPen(Qt::NoPen);
    p.setBrush(QColor("#4c8dff"));
    p.drawEllipse(QPointF(33, 13), 3.5, 3.5);
    p.setPen(QColor("#e6e8eb"));
    p.drawText(QPointF(46, 18), tr("μ+"));
    p.setPen(Qt::NoPen);
    p.setBrush(QColor("#ff6b6b"));
    p.drawEllipse(QPointF(69, 13), 3.5, 3.5);
    p.setPen(QColor("#959ca6"));
    p.drawText(QRectF(8, 6, width() - 16, 16), Qt::AlignRight, tr("transverse plane · bore 3 m"));
}

} // namespace heplab::ui
