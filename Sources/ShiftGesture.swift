struct ShiftGesture {
    private var pressed: (key: Int64, time: UInt64)?
    private var firstRelease: UInt64?
    private let maximumHold: UInt64 = 250_000_000
    private let maximumGap: UInt64 = 360_000_000

    mutating func reset() {
        pressed = nil
        firstRelease = nil
    }

    mutating func shift(key: Int64, down: Bool, timestamp: UInt64) -> Bool {
        if down {
            guard pressed == nil else {
                reset()
                return false
            }
            pressed = (key, timestamp)
            return false
        }
        guard let press = pressed, press.key == key,
              timestamp >= press.time, timestamp - press.time <= maximumHold else {
            reset()
            return false
        }
        pressed = nil
        if let firstRelease, press.time >= firstRelease, press.time - firstRelease <= maximumGap {
            reset()
            return true
        }
        firstRelease = timestamp
        return false
    }
}
