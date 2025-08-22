import Foundation

enum Duration {
    static var red = 1
    static var yellow = 2
    static var green = 10
    static var leftTurn = 5
}

class LightState: CustomStringConvertible {
    static var red: LightState { LightState(light: .red, duration: Duration.red) }
    static var yellow: LightState { LightState(light: .yellow, duration: Duration.yellow) }
    static var green: LightState { LightState(light: .green, duration: Duration.green) }
    static var leftTurn: LightState { LightState(light: .leftTurn, duration: Duration.leftTurn) }

    private(set) var light: Light
    private(set) var duration: Int
    private(set) var elapsed: Int = 0

    init(light: Light, duration: Int) {
        self.light = light
        self.duration = duration
    }

    func tick() {
        self.elapsed += 1
        self.duration -= 1
    }

    func transition(to: LightState) {
        self.light = to.light
        self.duration = to.duration
        self.elapsed = 0
    }

    var isComplete: Bool {
        return self.duration <= 0
    }

    var justTurnedRed: Bool {
        return self.light == .red && self.duration == 0
    }

    var description: String {
        return "\(self.light) (\(self.duration),\(self.elapsed))"
    }
}

enum Light: CustomStringConvertible {
    case red
    case yellow
    case green
    case leftTurn

    var description: String {
        switch self {
        case .red:
            return "🔴"
        case .yellow:
            return "🟡"
        case .green:
            return "🟢"
        case .leftTurn:
            return "⬅️"
        }
    }
}

enum Emergency {
    case inactive
    case active
    case lastTick
}

class Intersection {
    private(set) var northSouth: LightState
    private(set) var northEast: LightState
    private(set) var southNorth: LightState
    private(set) var southWest: LightState
    private(set) var eastWest: LightState
    private(set) var eastSouth: LightState
    private(set) var westEast: LightState
    private(set) var westNorth: LightState

    var allLights: [LightState] {
        return [northSouth, northEast, southNorth, southWest, eastWest, eastSouth, westEast, westNorth]
    }

    private var emergencyOverride: Int = -1

    var isEmergency: Bool {
        return self.emergencyOverride > 0
    }

    private func checkEmergencyStatus() -> Emergency {
        if self.emergencyOverride > 0 {
            return .active
        } else if self.emergencyOverride == 0 {
            self.emergencyOverride -= 1
            return .lastTick
        } else {
            return .inactive
        }
    }

    init() {
        self.northSouth = .red
        self.northEast = .red
        self.southNorth = .red
        self.southWest = .red
        self.eastWest = .red
        self.eastSouth = .red
        self.westEast = .red
        self.westNorth = .red
    }

    private func red(lightState: LightState) -> LightState {
        if lightState.light != .red {
            return .red
        }
        return lightState
    }

    func emergency(ticks: Int) {
        print("💥💥 New Emergency \(ticks) 💥💥")
        self.northSouth = self.red(lightState: self.northSouth)
        self.northEast = self.red(lightState: self.northEast)
        self.southNorth = self.red(lightState: self.southNorth)
        self.southWest = self.red(lightState: self.southWest)
        self.eastWest = self.red(lightState: self.eastWest)
        self.eastSouth = self.red(lightState: self.eastSouth)
        self.westEast = self.red(lightState: self.westEast)
        self.westNorth = self.red(lightState: self.westNorth)
        self.emergencyOverride = ticks
    }

    func normal() {
        print("🚦 Normal operation")
        self.emergencyOverride = 0
    }

    func next() {
        self.northSouth.tick()
        self.northEast.tick()
        self.southNorth.tick()
        self.southWest.tick()
        self.eastWest.tick()
        self.eastSouth.tick()
        self.westEast.tick()
        self.westNorth.tick()

        guard self.checkEmergencyStatus() != .active else {
            self.emergencyOverride -= 1
            return
        }

        // Everyone is red
        if self.allLights.allSatisfy({ $0.light == .red }) {

            // Red duration has completed, we are ready to change
            if self.allLights.allSatisfy({ $0.isComplete }) {
                let north = self.northSouth.elapsed + self.northEast.elapsed
                let south = self.southNorth.elapsed + self.southWest.elapsed
                let east = self.eastWest.elapsed + self.eastSouth.elapsed
                let west = self.westEast.elapsed + self.westNorth.elapsed

                // Check which direction has waited the longest
                let (northSouth, eastWest) = {
                    if max(north, south) == max(east, west) {
                        return (north + south, east + west)
                    } else {
                        return (max(north, south), max(east, west))
                    }
                }()
                
                if northSouth < eastWest {
                    if east < west {
                        self.westEast = .green
                        self.westNorth = .leftTurn
                    } else {
                        self.eastWest = .green
                        self.eastSouth = .leftTurn
                    }
                } else {
                    if north < south {
                        self.southNorth = .green
                        self.southWest = .leftTurn
                    } else {
                        self.northSouth = .green
                        self.northEast = .leftTurn
                    }
                }
            }
            return
        }

        // Ready for transition
        let readyToTransition = self.allLights.filter { $0.isComplete }

        let toYellow = readyToTransition.filter { $0.light == .green || $0.light == .leftTurn }
        let toRed = readyToTransition.filter { $0.light == .yellow }

        // Green to yellow
        toYellow.forEach { $0.transition(to: .yellow) }

        // Yellow to red
        toRed.forEach { $0.transition(to: .red) }

        // Turn signal triggering transitions
        if self.northEast.justTurnedRed && self.northSouth.light == .green && self.southNorth.light == .red {
            self.southNorth.transition(to: .green)
        }

        if self.southWest.justTurnedRed && self.southNorth.light == .green && self.northSouth.light == .red {
            self.northSouth.transition(to: .green)
        }

        if self.eastSouth.justTurnedRed && self.eastWest.light == .green && self.westEast.light == .red {
            self.westEast.transition(to: .green)
        }

        if self.westNorth.justTurnedRed && self.westEast.light == .green && self.eastWest.light == .red {
            self.eastWest.transition(to: .green)
        }

        // Trigger opposite left turn signal
        if self.northSouth.justTurnedRed && self.southNorth.light == .green && self.southWest.light == .red {
            self.southWest.transition(to: .leftTurn)
        }

        if self.southNorth.justTurnedRed && self.northSouth.light == .green && self.northEast.light == .red {
            self.northEast.transition(to: .leftTurn)
        }

        if self.eastWest.justTurnedRed && self.westEast.light == .green && self.westNorth.light == .red {
            self.westNorth.transition(to: .leftTurn)
        }

        if self.westEast.justTurnedRed && self.eastWest.light == .green && self.eastSouth.light == .red {
            self.eastSouth.transition(to: .leftTurn)
        }

    }

    func output() -> String {
        let status = self.checkEmergencyStatus() == .inactive ? "" : " (EMERGENCY)"
        return "| NS: \(self.northSouth) \(self.northEast) | SN: \(self.southNorth) \(self.southWest) | EW: \(self.eastWest) \(self.eastSouth) | WE: \(self.westEast) \(self.westNorth)\(status)"
    }
}

let intersection = Intersection()
let ticks = 250
for tick in 0..<ticks {
    intersection.next()
    print("Tick \(tick): \(intersection.output())")
    if Int.random(in: 0...30) == 0 {
        intersection.emergency(ticks: 10)
    }
    if intersection.isEmergency && Int.random(in: 0...15) == 0 {
        intersection.normal()
    }
}
