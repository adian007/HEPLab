#include "DetectorModel.h"

#include <algorithm>
#include <cmath>

namespace heplab::detector {
namespace {

constexpr double kTwoPi = 6.283185307179586;

void appendVertex(QVector<float>& mesh, const QVector3D& p, const QVector3D& n,
                  const QVector3D& color, float glow)
{
    mesh << p.x() << p.y() << p.z() << n.x() << n.y() << n.z()
         << color.x() << color.y() << color.z() << glow;
}

void appendQuad(QVector<float>& mesh, const QVector3D& a, const QVector3D& b, const QVector3D& c,
                const QVector3D& d, const QVector3D& color, float glow)
{
    const QVector3D n = QVector3D::normal(a, b, c);
    for (const QVector3D& p : {a, b, c, a, c, d}) appendVertex(mesh, p, n, color, glow);
}

struct Address {
    const Layer* layer;
    int sector;
    int slice;
};

Address address(int cell)
{
    for (const Layer& layer : layers()) {
        const int count = layer.sectors * layer.slices;
        if (cell < count) return {&layer, cell / layer.slices, cell % layer.slices};
        cell -= count;
    }
    return {nullptr, 0, 0};
}

}  // namespace

const QVector<Layer>& layers()
{
    const QVector3D silicon(0.36f, 0.47f, 0.60f);
    const QVector3D crystal(0.40f, 0.54f, 0.52f);
    const QVector3D brass(0.42f, 0.40f, 0.55f);
    const QVector3D coil(0.58f, 0.61f, 0.66f);
    const QVector3D iron(0.44f, 0.22f, 0.25f);
    const QVector3D chamber(0.55f, 0.57f, 0.60f);
    static const QVector<Layer> result{
        {0.22, 0.25, 8, 9, 2.6, 0.012, silicon},   // silicon tracker
        {0.45, 0.48, 14, 9, 2.6, 0.014, silicon},
        {0.75, 0.78, 22, 9, 2.6, 0.016, silicon},
        {1.05, 1.08, 30, 9, 2.6, 0.018, silicon},
        {1.29, 1.70, 36, 11, 3.0, 0.022, crystal},  // electromagnetic calorimeter
        {1.85, 2.80, 24, 11, 3.8, 0.028, brass},    // hadron calorimeter
        {2.98, 3.55, 48, 1, 4.2, 0.0, coil},        // solenoid
        {4.05, 4.55, 12, 5, 6.2, 0.07, iron},       // return yoke and muon chambers
        {4.66, 4.80, 12, 5, 6.2, 0.10, chamber},
        {4.95, 5.70, 12, 5, 6.2, 0.07, iron},
        {5.82, 6.00, 12, 5, 6.2, 0.10, chamber},
        {6.20, 7.20, 12, 5, 6.2, 0.07, iron},
    };
    return result;
}

int cellCount()
{
    int total = 0;
    for (const Layer& layer : layers()) total += layer.sectors * layer.slices;
    return total;
}

int cellAt(const QVector3D& point)
{
    const double radius = std::hypot(point.x(), point.y());
    double phi = std::atan2(point.y(), point.x());
    if (phi < 0) phi += kTwoPi;
    int first = 0;
    for (const Layer& layer : layers()) {
        const int count = layer.sectors * layer.slices;
        const double step = kTwoPi / layer.sectors;
        // Sector 0 is centred on +x, so an axis-aligned path is not lost in a gap.
        const int sector = static_cast<int>(phi / step + 0.5) % layer.sectors;
        double offset = phi - sector * step;
        if (offset > kTwoPi / 2) offset -= kTwoPi;
        const double apothem = radius * std::cos(offset);  // faces are flat
        if (apothem >= layer.innerM && apothem <= layer.outerM
            && std::abs(point.z()) <= layer.halfLengthM) {
            const double length = 2.0 * layer.halfLengthM / layer.slices;
            const double along = point.z() + layer.halfLengthM;
            const int slice = std::min(static_cast<int>(along / length), layer.slices - 1);
            const double local = along - slice * length;
            const bool inGap = local < layer.gapM / 2 || local > length - layer.gapM / 2
                || std::abs(offset) > step / 2 - layer.gapM / (2 * layer.innerM);
            return inGap ? -1 : first + sector * layer.slices + slice;
        }
        first += count;
    }
    return -1;
}

void appendCell(QVector<float>& mesh, int cell, const QVector3D& color, float glow, double grow)
{
    const Address at = address(cell);
    if (!at.layer) return;
    const Layer& layer = *at.layer;
    const double step = kTwoPi / layer.sectors;
    const double half = step / 2 - layer.gapM / (2 * layer.innerM);
    const double middle = at.sector * step;
    const double length = 2.0 * layer.halfLengthM / layer.slices;
    const double z0 = -layer.halfLengthM + at.slice * length + layer.gapM / 2 - grow;
    const double z1 = z0 + length - layer.gapM + 2 * grow;
    const auto corner = [&](double apothem, double angle, double z) {
        const double r = apothem / std::cos(angle - middle);
        return QVector3D(r * std::cos(angle), r * std::sin(angle), z);
    };
    const double in = layer.innerM - grow, out = layer.outerM + grow;
    const double a = middle - half, b = middle + half;
    const QVector3D i0 = corner(in, a, z0), i1 = corner(in, b, z0), i2 = corner(in, b, z1),
                    i3 = corner(in, a, z1), o0 = corner(out, a, z0), o1 = corner(out, b, z0),
                    o2 = corner(out, b, z1), o3 = corner(out, a, z1);
    appendQuad(mesh, o0, o1, o2, o3, color, glow);
    appendQuad(mesh, i1, i0, i3, i2, color, glow);
    appendQuad(mesh, i0, o0, o3, i3, color, glow);
    appendQuad(mesh, o1, i1, i2, o2, color, glow);
    appendQuad(mesh, i3, o3, o2, i2, color, glow);
    appendQuad(mesh, i0, i1, o1, o0, color, glow);
}

void appendSphere(QVector<float>& mesh, const QVector3D& centre, double radius, const QVector3D& color)
{
    constexpr int rings = 8, segments = 12;
    const auto normal = [](int ring, int segment) {
        const double polar = kTwoPi / 2 * ring / rings, azimuth = kTwoPi * segment / segments;
        return QVector3D(std::sin(polar) * std::cos(azimuth), std::sin(polar) * std::sin(azimuth),
                         std::cos(polar));
    };
    for (int ring = 0; ring < rings; ++ring) {
        for (int segment = 0; segment < segments; ++segment) {
            const QVector3D quad[4] = {normal(ring, segment), normal(ring + 1, segment),
                                       normal(ring + 1, segment + 1), normal(ring, segment + 1)};
            for (const int index : {0, 1, 2, 0, 2, 3})
                appendVertex(mesh, centre + quad[index] * radius, quad[index], color, 1.0f);
        }
    }
}

void collectCells(QSet<int>& cells, const QVector<QVector3D>& path, int lastIndex)
{
    lastIndex = std::min<int>(lastIndex, path.size() - 1);
    for (int index = 1; index <= lastIndex; ++index) {
        const QVector3D from = path.at(index - 1), delta = path.at(index) - from;
        // 1 cm steps: finer than the thinnest (3 cm) layer.
        const int steps = std::clamp(static_cast<int>(delta.length() / 0.01f) + 1, 1, 2000);
        for (int step = 0; step <= steps; ++step) {
            const int cell = cellAt(from + delta * (static_cast<float>(step) / steps));
            if (cell >= 0) cells.insert(cell);
        }
    }
}

}  // namespace heplab::detector
