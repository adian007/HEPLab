#pragma once

#include <QSet>
#include <QVector3D>
#include <QVector>

// A schematic barrel detector generated in code. Radii and lengths are in metres
// with CMS-like proportions. It is a picture of where paths go, not the CMS
// geometry and not a detector response.
namespace heplab::detector {

struct Layer {
    double innerM;
    double outerM;
    int sectors;
    int slices;
    double halfLengthM;
    double gapM;
    QVector3D color;
};

// position (3), normal (3), colour (3), glow (1)
constexpr int kFloatsPerVertex = 10;

const QVector<Layer>& layers();
int cellCount();
int cellAt(const QVector3D& pointM);  // -1 in a gap or outside the detector
void appendCell(QVector<float>& mesh, int cell, const QVector3D& color, float glow, double growM = 0.0);
void appendSphere(QVector<float>& mesh, const QVector3D& centreM, double radiusM, const QVector3D& color);
void collectCells(QSet<int>& cells, const QVector<QVector3D>& pathM, int lastIndex);

}  // namespace heplab::detector
