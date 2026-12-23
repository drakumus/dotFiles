// An opacity fade that runs on the render thread (it keeps moving while the dash is busy) and is started by
// hand: `go(to, ms, easing)` fades the target from wherever it is. Started by hand on purpose: as a Behavior
// whose duration depends on state, the fade can fire before its own duration has updated.
import QtQuick

OpacityAnimator {
    function go(toValue, ms, ease) {
        stop(); from = target.opacity; to = toValue; duration = ms; easing.type = ease ?? Easing.OutCubic; start()
    }
}
