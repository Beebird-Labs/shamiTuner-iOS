/*
 * Copyright (c) 2016 Chris Stoffel
 *
 */

import AudioKit
import SoundpipeAudioKit
import AudioToolbox
import Foundation
import AudioKitEX
import Tonic

protocol TunerDelegate {
    func tunerTimerFired(frequency: Double, note: Note, distance: Double, amplitude: Double)
}

struct TunerData {
    var pitch: Float = 0.0
    var amplitude: Float = 0.0
    var frequency: Float = 0.0
    var noteNameWithSharps = "-"
    var noteNameWithFlats = "-"
}

class Tuner: NSObject {
    static let shared = Tuner()
    var delegate: TunerDelegate?
    //
    let engine = AudioEngine()
    let initialDevice: Device
    //
    let mic: AudioEngine.InputNode
    let tappableNodeA: Fader
    let tappableNodeB: Fader
    let tappableNodeC: Fader
    let silence: Fader
    var tracker: PitchTap!
    var lastUpdateTime = Date.distantPast
    
    override init() {
        guard let input = engine.input else { fatalError() }
        
        guard let device = engine.inputDevice else { fatalError() }
        
        initialDevice = device
        
        mic = input
        tappableNodeA = Fader(mic)
        tappableNodeB = Fader(tappableNodeA)
        tappableNodeC = Fader(tappableNodeB)
        silence = Fader(tappableNodeC, gain: 0)
        engine.output = silence
        super.init()
        
        tracker = PitchTap(mic) { pitch, amp in
            DispatchQueue.main.async {
                self.update(pitch[0], amp[0])
            }
        }
        start()
    }

    func start() {
        do {
            try engine.start()
        } catch {
            print(error)
        }
        tracker.start()
    }
    
    func stop() {
        tracker.stop()
        engine.stop()
    }
    
    func update(_ pitch: AUValue, _ amp: AUValue) {
        let timeSinceLast = Date.now.timeIntervalSince(lastUpdateTime)
        if (timeSinceLast < 0.25) {
            return
        }
        lastUpdateTime = Date.now
        
        // Reduces sensitivity to background noise to prevent random / fluctuating data.
        guard amp > 0.1 else {
            self.delegate?.tunerTimerFired(frequency: 0, note: Note.from(letter: .C, accidental: .flat, octave: 3), distance: -1000,
                                           amplitude: 0)
            return
        }
        
        let frequency = Double(pitch)
        let amplitude = Double(amp)
        
        let note = Note.closestTo(frequency: frequency)
        let distance = frequency - note.frequency
        
        /* Call the delegate. */
        self.delegate?.tunerTimerFired(frequency: frequency, note: note, distance: distance,
                                       amplitude: amplitude)
    }
}

