// The shadow a piece of the bar casts on whatever is behind it: soft, falling down and a little to the right, as
// the bar's light comes from the upper left. Used as a layer effect: layer.enabled: true; layer.effect: CastShadow {}
import QtQuick
import QtQuick.Effects

MultiEffect { shadowEnabled: true; shadowColor: "#00040c"; shadowOpacity: 0.9; shadowBlur: 0.4; shadowVerticalOffset: 2.2; shadowHorizontalOffset: 0.6 }
