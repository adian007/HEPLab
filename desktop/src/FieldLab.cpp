#include "FieldLab.h"

#include <QComboBox>
#include <QDialog>
#include <QDoubleSpinBox>
#include <QFormLayout>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLabel>
#include <QPainter>
#include <QVBoxLayout>

extern "C" quint32 heplab_field_v1(double, double, qint32, double, quint32);
extern "C" const char* heplab_result_v1();

namespace {
class Orbit final : public QWidget {
public:
    QPolygonF points;
    double span = 1.0;

    void paintEvent(QPaintEvent*) override
    {
        QPainter painter(this);
        painter.setRenderHint(QPainter::Antialiasing);
        painter.fillRect(rect(), palette().base());
        const double scale = (qMin(width(), height()) - 48) / (2 * span);
        painter.translate(width() / 2., height() / 2.);
        const double edge = span * scale;
        for (int i = -4; i <= 4; ++i) {
            painter.setPen(i ? palette().mid().color() : palette().text().color());
            const double t = i * edge / 4;
            painter.drawLine(QLineF(t, -edge, t, edge));
            painter.drawLine(QLineF(-edge, t, edge, t));
        }
        painter.drawText(QPointF(4, -edge - 5), QString("y  +%1 m").arg(span));
        painter.drawText(QPointF(edge - 45, 16), QString("x  +%1 m").arg(span));
        painter.scale(scale, -scale);
        QPen pen(palette().highlight().color(), 3);
        pen.setCosmetic(true);
        painter.setPen(pen);
        painter.drawPolyline(points);
        if (!points.isEmpty()) painter.drawEllipse(points.last(), 4 / scale, 4 / scale);
    }
};
}

void openFieldLab(QWidget* parent)
{
    auto* lab = new QDialog(parent);
    lab->setAttribute(Qt::WA_DeleteOnClose);
    lab->setWindowTitle("Magnetic field laboratory");
    lab->resize(620, 680);
    auto* layout = new QVBoxLayout(lab);
    layout->addWidget(new QLabel("Transverse muon · uniform axial field · vacuum · no decay", lab));
    auto* form = new QFormLayout;
    layout->addLayout(form);
    auto number = [lab, form](const QString& label, double lo, double hi, double value) {
        auto* input = new QDoubleSpinBox(lab);
        input->setRange(lo, hi);
        input->setSingleStep(0.1);
        input->setValue(value);
        input->setKeyboardTracking(false);
        form->addRow(label, input);
        return input;
    };
    auto* pt = number("Transverse momentum [GeV/c]", 0.1, 20, 1);
    auto* field = number("Bz [T]", -10, 10, 2);
    field->setObjectName("labBz");
    auto* path = number("Path [m]", 0.1, 10, 4);
    auto* charge = new QComboBox(lab);
    charge->addItems({"Muon (−1 e)", "Antimuon (+1 e)"});
    form->addRow("Particle", charge);
    auto* plot = new Orbit;
    plot->setMinimumSize(280, 280);
    layout->addWidget(plot, 1);
    auto* readout = new QLabel(lab);
    readout->setObjectName("labResult");
    layout->addWidget(readout);
    const auto update = [=] {
        const auto length = heplab_field_v1(pt->value(), field->value(),
            charge->currentIndex() ? 1 : -1, path->value(), 512);
        const auto result = QJsonDocument::fromJson(
            QByteArray(heplab_result_v1(), length)).object();
        plot->points.clear();
        plot->span = path->value();
        for (const auto& point : result["points_m"].toArray()) {
            const auto xyz = point.toArray();
            plot->points << QPointF(xyz.at(0).toDouble(), xyz.at(1).toDouble());
        }
        plot->update();
        if (plot->points.isEmpty()) {
            readout->setText(result["error"].toString("Trajectory unavailable"));
            return;
        }
        const QString radius = result["radius_m"].isNull() ? "straight"
            : QString("%1 m").arg(result["radius_m"].toDouble(), 0, 'g', 6);
        readout->setText(QString("Radius %1    ·    Flight %2 ns    ·    Rust / uniform-muon-v1")
            .arg(radius).arg(result["flight_ns"].toDouble(), 0, 'g', 6));
    };
    for (auto* spin : {pt, field, path})
        QObject::connect(spin, &QDoubleSpinBox::valueChanged, lab, update);
    QObject::connect(charge, &QComboBox::currentIndexChanged, lab, update);
    update();
    lab->show();
}
