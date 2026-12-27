pragma ComponentBehavior: Bound
import qs.services
import qs.modules.common
import qs.modules.ii.bar
import QtQuick
import QtQuick.Layouts
import Quickshell

/** Night light, screen brightness and protection from sudden bright content. */
ControlPage {
    id: root
    readonly property var monitor: Brightness.getMonitorForScreen(root.QsWindow.window?.screen)
    readonly property var night: Config.options.light.night
    readonly property int coolest: 6500
    readonly property int warmest: 1200
    readonly property real dimmest: Hyprsunset.gammaLowerLimit
    title: Translation.tr("Night light")
    hasSwitch: false
    hasSettings: false
    on: true

    component SwitchRow: PageRow {
        id: row
        property bool checked
        property color tint: Ui.amber
        highlightColor: tint
        highlighted: checked
        side: Switch { on: row.checked; tint: row.tint; onClicked: row.clicked() }
    }

    SwitchRow {
        icon: "bedtime"
        title: Translation.tr("Night light")
        detail: checked ? Translation.tr("On") : Translation.tr("Off")
        checked: Hyprsunset.temperatureActive
        onClicked: Hyprsunset.toggleTemperature(!checked)
    }
    SwitchRow {
        icon: "schedule"
        title: Translation.tr("Turn on by itself")
        detail: Translation.tr("%1 to %2").arg(root.night.from).arg(root.night.to)
        checked: root.night.automatic
        onClicked: root.night.automatic = !checked
    }
    PageHeading { text: Translation.tr("Warmth") }
    LevelSlider {
        icon: "thermostat"
        fillColor: Ui.amber
        value: (root.coolest - root.night.colorTemperature) / (root.coolest - root.warmest)
        onMoved: v => root.night.colorTemperature = Math.round((root.coolest - v * (root.coolest - root.warmest)) / 50) * 50
    }

    PageHeading { text: Translation.tr("Brightness") }
    LevelSlider {
        visible: !!root.monitor
        icon: "light_mode"
        value: root.monitor?.brightness ?? 0
        onMoved: v => root.monitor.setBrightness(Math.max(0.01, v))
    }
    PageHeading { text: Translation.tr("Extra dimming") }
    LevelSlider { // gamma: 100% = no extra dimming
        icon: "brightness_low"
        value: (100 - Hyprsunset.gamma) / (100 - root.dimmest)
        onMoved: v => Hyprsunset.setGamma(Math.round(100 - v * (100 - root.dimmest)))
    }

    PageHeading { text: Translation.tr("Soften sudden bright screens (experimental)") }
    SwitchRow {
        icon: "filter"
        tint: Ui.blue
        title: Translation.tr("Dim the picture")
        detail: Translation.tr("Instant, but uses power and can shift colors")
        checked: HyprlandAntiFlashbangShader.enabled
        onClicked: checked ? HyprlandAntiFlashbangShader.disable() : HyprlandAntiFlashbangShader.enable()
    }
    SwitchRow {
        icon: "light_mode"
        tint: Ui.blue
        title: Translation.tr("Lower the backlight")
        detail: Translation.tr("A little slower, keeps colors right")
        checked: Config.options.light.antiFlashbang.enable
        onClicked: Config.options.light.antiFlashbang.enable = !checked
    }
}
