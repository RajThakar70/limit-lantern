import Foundation
import IOKit.ps

enum Power {
    /// On battery, or the user asked the Mac to save power.
    static var isSaving: Bool {
        if ProcessInfo.processInfo.isLowPowerModeEnabled { return true }
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let source = IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue()
        else { return false }
        return source as String == kIOPSBatteryPowerValue
    }
}
