#pragma once

#include <QIcon>
#include <QList>
#include <QWidget>

class QAction;
class QFrame;
class QLabel;
class QVBoxLayout;

namespace heplab::ui {

enum class Glyph { Projects, Simulation, Inspector, Data, Runs, Validation, Learning,
                   Play, Pause, Search, Menu, Field };

// Line icons painted in code, so no third-party icon assets are needed.
QIcon icon(Glyph glyph);

QFrame* card(QWidget* parent, const QString& title = {});

// A page body that scrolls instead of forcing a tall minimum window.
QVBoxLayout* scrollBody(QWidget* page);

// Searchable list of the window's commands; runs the chosen action.
void showCommandPalette(QWidget* window, const QList<QAction*>& actions);

// Ideal helix preview for the transverse muon pair. It draws the requested
// momentum and field only; it is not a run result.
class BendPreview final : public QWidget {
public:
    explicit BendPreview(QWidget* parent = nullptr);
    void setParameters(double momentumGeV, double fieldTesla);
    double radiusM() const;  // infinity when the field is zero
    QString summary() const;

protected:
    void paintEvent(QPaintEvent* event) override;

private:
    double momentum_ = 2.0;
    double field_ = 3.8;
};

} // namespace heplab::ui
