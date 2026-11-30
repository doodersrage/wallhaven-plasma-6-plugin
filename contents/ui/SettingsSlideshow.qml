import QtQuick
import QtQuick.Controls as QtControls2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// All settings > Slideshow: timing, pause rules and motion.
// config.qml re-exports every cfg_* property below; Plasma only looks there.
QtControls2.ScrollView {
    id: slideshowScroll

    required property var settings   // config.qml root
    property alias slideshowForm: slideshowForm
    property alias cfg_RandomInterval: intervalSpin.value
    property alias cfg_SlideshowPaused: slideshowPausedCheck.checked
    property alias cfg_IntervalJitterPercent: jitterSpin.value
    property alias cfg_DayIntervalMin: dayIntervalSpin.value
    property alias cfg_NightIntervalMin: nightIntervalSpin.value
    property alias cfg_CrossfadeMs: crossfadeSpin.value
    property alias cfg_TransitionMode: transitionCombo.currentValue
    property alias cfg_ImageQuality: qualityCombo.currentValue
    property alias cfg_KenBurnsEnabled: kenBurnsCheck.checked
    property alias cfg_KenBurnsSpeed: kenBurnsSpeedSpin.value
    property alias cfg_ImageEnhanceEnabled: imageEnhanceCheck.checked
    property alias cfg_EnhanceBrightness: enhanceBrightnessSpin.value
    property alias cfg_EnhanceContrast: enhanceContrastSpin.value
    property alias cfg_EnhanceSaturation: enhanceSaturationSpin.value
    property alias cfg_ShowAttribution: attributionCheck.checked
    property alias cfg_AttributionCorner: attributionCornerCombo.currentValue
    property alias cfg_AttributionAutoHideSec: attributionHideSpin.value
    property alias cfg_AttributionFontScale: attributionScaleSpin.value
    property alias cfg_ShowStatusBanner: statusBannerCheck.checked
    property alias cfg_PauseOnIdleEnabled: pauseIdleCheck.checked
    property alias cfg_IdlePauseMinutes: idlePauseMinutesSpin.value
    property alias cfg_ReducedMotion: reducedMotionCheck.checked
    property alias cfg_ParallaxEnabled: parallaxCheck.checked
    property alias cfg_ParallaxStrength: parallaxStrengthSpin.value
    property alias cfg_PauseOnBatteryLow: pauseBatteryCheck.checked
    property alias cfg_BatteryLowThreshold: batteryThresholdSpin.value
    property alias cfg_PauseWhenInactive: pauseInactiveCheck.checked
    property alias cfg_MusicReactiveEnabled: musicReactiveCheck.checked
    property alias cfg_MusicReactiveIntensity: musicReactiveIntensitySpin.value
    property alias intervalSpin: intervalSpin
    property alias kenBurnsCheck: kenBurnsCheck
    property alias parallaxCheck: parallaxCheck
    property alias pauseBatteryCheck: pauseBatteryCheck
    property alias pauseIdleCheck: pauseIdleCheck
    property alias pauseInactiveCheck: pauseInactiveCheck
    property alias reducedMotionCheck: reducedMotionCheck
    property alias slideshowPausedCheck: slideshowPausedCheck
    property alias transitionCombo: transitionCombo

    contentWidth: availableWidth
    clip: true

    Kirigami.FormLayout {
        id: slideshowForm

        width: slideshowScroll.availableWidth
        twinFormLayouts: typeof appearanceRoot !== "undefined" ? [appearanceRoot.parentLayout] : []

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Timing")
            Kirigami.FormData.isSection: true
        }

        QtControls2.SpinBox {
            id: intervalSpin
            readonly property string searchTerms: "interval min"

            Kirigami.FormData.label: i18n("Interval (min):")
            from: 0
            to: 10080
        }

        QtControls2.CheckBox {
            id: slideshowPausedCheck
            readonly property string searchTerms: "pause"

            Kirigami.FormData.label: i18n("Pause:")
            text: i18n("Pause automatic slideshow")
            enabled: intervalSpin.value > 0
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            text: i18n("0 = manual only. Pause also available from desktop Wallpaper Actions.")
            opacity: 0.7
            wrapMode: Text.WordWrap
        }

        QtControls2.SpinBox {
            id: jitterSpin
            readonly property string searchTerms: "interval jitter"

            Kirigami.FormData.label: i18n("Interval jitter (%):")
            from: 0
            to: 50
        }

        QtControls2.SpinBox {
            id: dayIntervalSpin
            readonly property string searchTerms: "day interval min"

            Kirigami.FormData.label: i18n("Day interval (min):")
            from: 0
            to: 10080
        }

        QtControls2.SpinBox {
            id: nightIntervalSpin
            readonly property string searchTerms: "night interval min"

            Kirigami.FormData.label: i18n("Night interval (min):")
            from: 0
            to: 10080
        }

        QtControls2.Label {
            readonly property string searchTerms: "day night interval"
            Kirigami.FormData.label: " "
            text: i18n("Day/night intervals override the base interval when set (6am–8pm = day).")
            opacity: 0.7
            wrapMode: Text.WordWrap
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Pause automatically")
            Kirigami.FormData.isSection: true
        }

        QtControls2.CheckBox {
            id: pauseInactiveCheck
            readonly property string searchTerms: "screen lock pause"

            Kirigami.FormData.label: i18n("Screen lock pause:")
            text: i18n("Pause the slideshow while the screen is locked")
        }

        QtControls2.CheckBox {
            id: pauseIdleCheck
            readonly property string searchTerms: "idle pause"

            Kirigami.FormData.label: i18n("Idle pause:")
            text: i18n("Pause when the session has been idle for several minutes")
        }

        QtControls2.SpinBox {
            id: idlePauseMinutesSpin
            readonly property string searchTerms: "idle threshold min"
            readonly property bool applies: (pauseIdleCheck.checked || settings.searching)

            Kirigami.FormData.label: i18n("Idle threshold (min):")
            from: 1
            to: 120
            enabled: pauseIdleCheck.checked
        }

        QtControls2.CheckBox {
            id: pauseBatteryCheck
            readonly property string searchTerms: "battery pause"

            Kirigami.FormData.label: i18n("Battery pause:")
            text: i18n("Pause slideshow on low battery")
        }

        QtControls2.SpinBox {
            id: batteryThresholdSpin
            readonly property string searchTerms: "battery threshold"
            readonly property bool applies: (pauseBatteryCheck.checked || settings.searching)

            Kirigami.FormData.label: i18n("Battery threshold (%):")
            from: 5
            to: 80
            enabled: pauseBatteryCheck.checked
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Transitions & motion")
            Kirigami.FormData.isSection: true
        }

        QtControls2.ComboBox {
            id: transitionCombo
            readonly property string searchTerms: "transition"

            Kirigami.FormData.label: i18n("Transition:")
            textRole: "label"
            valueRole: "value"
            model: [{
                "label": i18n("Crossfade"),
                "value": "crossfade"
            }, {
                "label": i18n("Fade through black"),
                "value": "fadeblack"
            }, {
                "label": i18n("Slide"),
                "value": "slide"
            }, {
                "label": i18n("Zoom"),
                "value": "zoom"
            }, {
                "label": i18n("Random"),
                "value": "random"
            }, {
                "label": i18n("Instant"),
                "value": "instant"
            }]
        }

        QtControls2.SpinBox {
            id: crossfadeSpin
            readonly property string searchTerms: "crossfade ms"

            Kirigami.FormData.label: i18n("Crossfade (ms):")
            from: 0
            to: 3000
            stepSize: 100
        }

        QtControls2.CheckBox {
            id: kenBurnsCheck
            readonly property string searchTerms: "ken burns"

            Kirigami.FormData.label: i18n("Ken Burns:")
            text: i18n("Slow pan/zoom")
        }

        QtControls2.SpinBox {
            id: kenBurnsSpeedSpin
            readonly property string searchTerms: "ken burns speed"
            readonly property bool applies: (kenBurnsCheck.checked || settings.searching)

            Kirigami.FormData.label: i18n("Ken Burns speed:")
            from: 1
            to: 100
            enabled: kenBurnsCheck.checked
        }

        QtControls2.CheckBox {
            id: musicReactiveCheck
            readonly property string searchTerms: "music reactive pacing"
            readonly property bool applies: (kenBurnsCheck.checked || settings.searching)

            Kirigami.FormData.label: i18n("Music-reactive pacing:")
            text: i18n("Speed up Ken Burns panning while music is playing (via MPRIS)")
            enabled: kenBurnsCheck.checked
        }

        QtControls2.Label {
            readonly property bool applies: !kenBurnsCheck.checked
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Enable Ken Burns above for music-reactive pacing to take effect.")
        }

        QtControls2.SpinBox {
            id: musicReactiveIntensitySpin
            readonly property string searchTerms: "music reactivity"
            readonly property bool applies: ((musicReactiveCheck.checked && kenBurnsCheck.checked) || settings.searching)

            Kirigami.FormData.label: i18n("Music reactivity (%):")
            from: 0
            to: 100
            enabled: musicReactiveCheck.checked && kenBurnsCheck.checked
        }

        QtControls2.CheckBox {
            id: parallaxCheck
            readonly property string searchTerms: "parallax"

            Kirigami.FormData.label: i18n("Parallax:")
            text: i18n("Slowly pan across the wallpaper")
        }

        QtControls2.SpinBox {
            id: parallaxStrengthSpin
            readonly property string searchTerms: "parallax strength"
            readonly property bool applies: (parallaxCheck.checked || settings.searching)

            Kirigami.FormData.label: i18n("Parallax strength:")
            from: 0
            to: 100
            enabled: parallaxCheck.checked
        }

        QtControls2.CheckBox {
            id: reducedMotionCheck
            readonly property string searchTerms: "reduced motion accessibility a11y"

            Kirigami.FormData.label: i18n("Reduced motion:")
            text: i18n("Disable Ken Burns and parallax motion (accessibility / battery)")
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Image")
            Kirigami.FormData.isSection: true
        }

        QtControls2.ComboBox {
            id: qualityCombo
            readonly property string searchTerms: "image quality"

            Kirigami.FormData.label: i18n("Download size:")
            textRole: "label"
            valueRole: "value"
            model: [{
                "label": i18n("Small (thumbnail, low bandwidth)"),
                "value": "small"
            }, {
                "label": i18n("Large (full wallpaper)"),
                "value": "large"
            }, {
                "label": i18n("Original (full wallpaper)"),
                "value": "original"
            }]
        }

        QtControls2.CheckBox {
            id: imageEnhanceCheck
            readonly property string searchTerms: "image enhance"

            Kirigami.FormData.label: i18n("Image enhance:")
            text: i18n("Apply brightness/contrast/saturation adjustments to the wallpaper")
        }

        QtControls2.SpinBox {
            id: enhanceBrightnessSpin
            readonly property string searchTerms: "brightness"
            readonly property bool applies: (imageEnhanceCheck.checked || settings.searching)

            Kirigami.FormData.label: i18n("Brightness:")
            from: -100
            to: 100
            stepSize: 5
            enabled: imageEnhanceCheck.checked
            textFromValue: function(value) { return value + "%"; }
            valueFromText: function(text) { return parseInt(text, 10) || 0; }
        }

        QtControls2.SpinBox {
            id: enhanceContrastSpin
            readonly property string searchTerms: "contrast"
            readonly property bool applies: (imageEnhanceCheck.checked || settings.searching)

            Kirigami.FormData.label: i18n("Contrast:")
            from: -100
            to: 100
            stepSize: 5
            enabled: imageEnhanceCheck.checked
            textFromValue: function(value) { return value + "%"; }
            valueFromText: function(text) { return parseInt(text, 10) || 0; }
        }

        QtControls2.SpinBox {
            id: enhanceSaturationSpin
            readonly property string searchTerms: "saturation"
            readonly property bool applies: (imageEnhanceCheck.checked || settings.searching)

            Kirigami.FormData.label: i18n("Saturation:")
            from: -100
            to: 300
            stepSize: 5
            enabled: imageEnhanceCheck.checked
            textFromValue: function(value) { return value + "%"; }
            valueFromText: function(text) { return parseInt(text, 10) || 0; }
        }

        QtControls2.Label {
            readonly property bool applies: imageEnhanceCheck.checked
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("0% means no change on each slider. Rendered client-side; the cached image on disk is not modified.")
        }

        QtControls2.Label {
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Images decode to screen size. Inactive crossfade layers are released, and settings preview writes are deferred.")
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("On-screen overlay")
            Kirigami.FormData.isSection: true
        }

        QtControls2.CheckBox {
            id: attributionCheck
            readonly property string searchTerms: "attribution"

            Kirigami.FormData.label: i18n("Attribution:")
            text: i18n("Show overlay on desktop")
        }

        QtControls2.ComboBox {
            id: attributionCornerCombo
            readonly property string searchTerms: "attribution corner"
            readonly property bool applies: (attributionCheck.checked || settings.searching)

            Kirigami.FormData.label: i18n("Attribution corner:")
            textRole: "label"
            valueRole: "value"
            enabled: attributionCheck.checked
            model: [{
                "label": i18n("Bottom left"),
                "value": "bottom-left"
            }, {
                "label": i18n("Bottom right"),
                "value": "bottom-right"
            }, {
                "label": i18n("Top left"),
                "value": "top-left"
            }, {
                "label": i18n("Top right"),
                "value": "top-right"
            }]
        }

        QtControls2.SpinBox {
            id: attributionHideSpin
            readonly property string searchTerms: "auto hide sec"
            readonly property bool applies: (attributionCheck.checked || settings.searching)

            Kirigami.FormData.label: i18n("Auto-hide (sec):")
            from: 0
            to: 120
            enabled: attributionCheck.checked
        }

        QtControls2.SpinBox {
            id: attributionScaleSpin
            readonly property string searchTerms: "font scale"
            readonly property bool applies: (attributionCheck.checked || settings.searching)

            Kirigami.FormData.label: i18n("Font scale (%):")
            from: 70
            to: 150
            enabled: attributionCheck.checked
        }

        QtControls2.CheckBox {
            id: statusBannerCheck
            readonly property string searchTerms: "desktop banner"

            Kirigami.FormData.label: i18n("Desktop banner:")
            text: i18n("Show status messages on the wallpaper")
        }
    }

}
