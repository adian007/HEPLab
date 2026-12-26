#pragma once

#include <QApplication>
#include <QColor>
#include <QFont>
#include <QPalette>
#include <QStyle>
#include <QStyleFactory>

// Colour tokens shared by the style sheet, the painted widgets and the HTML views.
struct WorkbenchColors {
    QColor canvas, surface, raised, border, text, muted, accent, accentSoft, good, warn, bad;
};

inline WorkbenchColors workbenchColors(bool dark)
{
    if (dark)
        return {QColor("#101215"), QColor("#16191d"), QColor("#1f2329"), QColor("#2b3037"),
                QColor("#e6e8eb"), QColor("#959ca6"), QColor("#4c8dff"), QColor("#232a36"),
                QColor("#46b27c"), QColor("#d5a23f"), QColor("#ff6b6b")};
    return {QColor("#f4f5f6"), QColor("#ffffff"), QColor("#eceef0"), QColor("#d8dbe0"),
            QColor("#181b1f"), QColor("#5b626c"), QColor("#2563d9"), QColor("#e3e9f5"),
            QColor("#1c7a4f"), QColor("#8a5d0a"), QColor("#c0343f")};
}

inline bool workbenchIsDark()
{
    return QApplication::palette().color(QPalette::Window).lightness() < 128;
}

inline void applyWorkbenchTheme(bool dark, bool compact)
{
    auto* app = qobject_cast<QApplication*>(QCoreApplication::instance());
    app->setStyleSheet({});
    app->setStyle(QStyleFactory::create("Fusion"));
    QFont uiFont = app->font();
#ifdef Q_OS_WIN
    uiFont.setFamily(QStringLiteral("Segoe UI"));
#endif
    uiFont.setPointSizeF(compact ? 9.0 : 10.0);
    app->setFont(uiFont);

    const WorkbenchColors c = workbenchColors(dark);
    QPalette palette = app->style()->standardPalette();
    palette.setColor(QPalette::Window, c.canvas);
    palette.setColor(QPalette::Base, c.surface);
    palette.setColor(QPalette::AlternateBase, c.raised);
    palette.setColor(QPalette::Button, c.raised);
    palette.setColor(QPalette::Mid, c.border);
    palette.setColor(QPalette::Link, c.accent);
    palette.setColor(QPalette::ToolTipBase, c.raised);
    palette.setColor(QPalette::ToolTipText, c.text);
    for (auto role : {QPalette::WindowText, QPalette::Text, QPalette::ButtonText})
        palette.setColor(role, c.text);
    for (auto role : {QPalette::WindowText, QPalette::Text, QPalette::ButtonText})
        palette.setColor(QPalette::Disabled, role, c.muted);
    palette.setColor(QPalette::Highlight, dark ? QColor("#2f62b8") : QColor("#2563d9"));
    palette.setColor(QPalette::HighlightedText, Qt::white);
    palette.setColor(QPalette::PlaceholderText, c.muted);
    app->setPalette(palette);

    QString sheet = QString::fromUtf8(R"(
        QMainWindow, QDialog { background: @canvas; }
        QToolTip { background: @raised; color: @text; border: 1px solid @border; padding: 5px 8px; }

        QWidget#workspaceRail { background: @surface; border-right: 1px solid @border; }
        QLabel#workspaceBrand { font-size: 17pt; font-weight: 700; color: @text; }
        QLabel#railFooter { color: @muted; font-size: 8pt; }
        QListWidget#mainNavigation { background: transparent; border: 0; outline: 0; }
        QListWidget#mainNavigation::item { min-height: @navheight; padding: 2px 8px;
            border: 0; border-left: 3px solid transparent; color: @muted; }
        QListWidget#mainNavigation::item:hover:!selected { color: @text; }
        QListWidget#mainNavigation::item:selected { background: @raised; color: @text;
            border-left-color: @accent; }

        QWidget#workspaceHeader { background: @canvas; border-bottom: 1px solid @border; }
        QLabel#pageTitle { font-size: 13pt; font-weight: 600; }
        QLabel#workerPill { color: @muted; padding: 0 6px; }
        QLabel#workerPill[state="ready"] { color: @good; }
        QLabel#workerPill[state="busy"] { color: @warn; }
        QLabel#workerPill[state="error"] { color: @bad; }
        QPushButton#commandSearch { text-align: left; color: @muted; min-width: 180px; }

        QPushButton, QToolButton { background: @raised; border: 1px solid @border; border-radius: 4px;
            padding: 0 12px; min-height: @control; }
        QPushButton:hover:enabled, QToolButton:hover:enabled { border-color: @accent; }
        QPushButton:pressed:enabled, QToolButton:pressed:enabled { background: @soft; }
        QPushButton:disabled, QToolButton:disabled { color: @muted; background: transparent; }
        QPushButton:focus, QToolButton:focus { border-color: @accent; }
        QPushButton[primary="true"]:enabled { background: @accent; border-color: @accent; color: @onaccent; }
        QPushButton[primary="true"]:hover:enabled { border-color: @text; }
        QToolButton::menu-indicator { image: none; width: 0; }

        QLineEdit { background: @surface; border: 1px solid @border; border-radius: 4px;
            padding-left: 8px; min-height: @control; selection-background-color: #2f62b8; }
        QLineEdit:focus { border-color: @accent; }
        QLineEdit:disabled { background: @canvas; color: @muted; }
        /* Spin and combo boxes keep Fusion's frame, which also draws their arrows. */
        QComboBox, QSpinBox, QDoubleSpinBox { min-height: @control; padding-left: 6px; }
        QComboBox QAbstractItemView { background: @raised; border: 1px solid @border; outline: 0; }

        QGroupBox, QFrame[card="true"] { background: @surface; border: 1px solid @border; border-radius: 4px; }
        QGroupBox { margin-top: 0; padding: 32px 8px 6px 8px; font-weight: 600; }
        QGroupBox::title { subcontrol-origin: margin; subcontrol-position: top left; left: 14px; top: 10px; }
        QGroupBox QLabel, QFrame[card="true"] QLabel { font-weight: 400; background: transparent; }
        QLabel[cardTitle="true"] { font-size: 11pt; font-weight: 700; }
        QFrame[card="true"] QLabel[muted="true"], QLabel[muted="true"] { color: @muted; }
        QTextBrowser, QTextEdit, QListWidget, QTableWidget { background: @surface; border: 1px solid @border;
            border-radius: 4px; outline: 0; }
        QTableWidget { alternate-background-color: @raised; gridline-color: @border; }
        QHeaderView::section { background: @raised; color: @muted; border: 0;
            border-bottom: 1px solid @border; padding: 6px 8px; font-weight: 600; }
        QListWidget::item { padding: 6px 8px; border-radius: 6px; }
        QListWidget::item:selected, QTableWidget::item:selected { background: @soft; color: @text; }
        QListWidget#learningLessons::item { min-height: 40px; }

        QTabWidget::pane { border: 1px solid @border; border-radius: 4px; top: -1px; background: @surface; }
        QTabBar::tab { background: transparent; border: 0; border-bottom: 2px solid transparent;
            padding: 7px 14px; color: @muted; }
        QTabBar::tab:hover { color: @text; }
        QTabBar::tab:selected { color: @accent; border-bottom-color: @accent; font-weight: 600; }

        QToolBar { border: 0; spacing: 6px; padding: 4px 0; background: transparent; }
        QToolBar#inspectorControls QPushButton, QToolBar#inspectorControls QComboBox,
        QToolBar#inspectorControls QToolButton { min-height: 24px; padding-left: 9px; padding-right: 9px; }
        QLabel#eventSummary { color: @muted; }
        QDockWidget { font-weight: 600; }
        QDockWidget::title { background: @raised; padding: 6px 10px; text-align: left; border-radius: 6px; }
        QSplitter::handle { background: @canvas; }
        QSplitter::handle:hover { background: @accent; }

        QSlider::groove:horizontal { height: 4px; border-radius: 2px; background: @border; }
        QSlider::sub-page:horizontal { border-radius: 2px; background: @accent; }
        QSlider::handle:horizontal { width: 14px; margin: -6px 0; border-radius: 7px; background: #ffffff;
            border: 2px solid @accent; }
        QProgressBar { border: 1px solid @border; border-radius: 6px; background: @surface; text-align: center; }
        QProgressBar::chunk { border-radius: 5px; background: @accent; }

        QScrollArea { border: 0; background: transparent; }
        QScrollArea > QWidget > QWidget#scrollContent { background: @canvas; }
        QScrollBar:vertical { width: 10px; background: transparent; margin: 2px; }
        QScrollBar:horizontal { height: 10px; background: transparent; margin: 2px; }
        QScrollBar::handle { background: @border; border-radius: 3px; min-height: 28px; min-width: 28px; }
        QScrollBar::handle:hover { background: @muted; }
        QScrollBar::add-line, QScrollBar::sub-line { width: 0; height: 0; }
        QScrollBar::add-page, QScrollBar::sub-page { background: transparent; }

        QMenu { background: @raised; border: 1px solid @border; padding: 5px; }
        QMenu::item { padding: 6px 24px 6px 22px; border-radius: 5px; }
        QMenu::item:selected { background: @soft; color: @accent; }
        QMenu::separator { height: 1px; background: @border; margin: 4px 8px; }
        QStatusBar { background: @surface; border-top: 1px solid @border; color: @muted; }
        QStatusBar QLabel { color: @muted; padding: 0 6px; }
        QDialog#commandPalette { background: @surface; border: 1px solid @accent; border-radius: 4px; }
    )");
    const QList<std::pair<QString, QString>> tokens{
        {"@canvas", c.canvas.name()}, {"@surface", c.surface.name()}, {"@raised", c.raised.name()},
        {"@border", c.border.name()}, {"@text", c.text.name()}, {"@muted", c.muted.name()},
        {"@accent", c.accent.name()}, {"@soft", c.accentSoft.name()}, {"@good", c.good.name()},
        {"@warn", c.warn.name()}, {"@bad", c.bad.name()},
        {"@onaccent", dark ? "#0b0d10" : "#ffffff"},
        {"@control", QString::number(compact ? 22 : 28) + "px"},
        {"@navheight", QString::number(compact ? 24 : 32) + "px"}};
    for (const auto& [token, value] : tokens) sheet.replace(token, value);
    app->setStyleSheet(sheet);
}
